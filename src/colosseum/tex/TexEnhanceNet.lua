-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE BUILT-IN TEXTURE UPSCALER (texture round 1): a trained super-resolution
-- CNN run as GLSL fragment passes inside LOVE. No downloads, no external
-- program, desktop and phone GPUs (GLSL 3 / GLES 3: array canvases, MRT).
--
-- Network: realesr-animevideov3 from Real-ESRGAN (BSD-3-Clause, Copyright
-- (c) 2021 Xintao Wang; the weights and the full notice are in
-- TexEnhanceWeights.lua). SRVGGNetCompact: conv 3->64 + PReLU, 16 x (conv
-- 64->64 + PReLU), conv 64->48, pixel shuffle x4, + the nearest-upsampled
-- input. 2x = the 4x result halved with ncnn's bicubic (exactly what the
-- realesrgan-ncnn-vulkan x2 model does: its x2 / x3 / x4 files hold the same
-- weights).
--
-- GPU layout:
--   * activations: two rgba16f ARRAY canvases (ping-pong), one layer per 4
--     channels (16 layers = 64 channels), at the tile's low resolution;
--   * weights: one rgba32f image, 576 x 284. Row = one output block (4
--     channels) of one layer; texel (ib * 9 + tap) * 4 + c = column c of the
--     mat4 that maps input block ib at that tap to the output block;
--   * biases + PReLU slopes: a 2 x 284 rgba32f image, same rows;
--   * a pass writes K output blocks at once (MRT; K = 8 on desktop, 4 where
--     the GPU has fewer draw buffers);
--   * the image is cut into tiles (TILE px + a MARGIN of real neighbouring
--     pixels on each side, the image edge extended by the texture's own wrap
--     mode: repeat / mirror for tiling textures - seamless - clamp otherwise).
--     The convolutions zero-pad at the tile canvas edge, like ncnn.
--
-- Pure helpers (fp16 decode, weight packing, tile plan) work without LOVE,
-- for the tests.

local Net = {}

Net.SCALE = 4
Net.TILE = 192
Net.MARGIN = 10
Net.BLOCKS = 16

-- IEEE half -> number
function Net.half(h)
  local s = h >= 0x8000 and -1 or 1
  local e = math.floor(h / 1024) % 32
  local m = h % 1024
  if e == 0 then return s * m * 2 ^ -24 end
  if e == 31 then return m == 0 and s * math.huge or 0 / 0 end
  return s * (1 + m / 1024) * 2 ^ (e - 15)
end

local function f32(b, i)
  local b1, b2, b3, b4 = b:byte(i, i + 3)
  local s = b4 >= 128 and -1 or 1
  local e = (b4 % 128) * 2 + math.floor(b3 / 128)
  local m = (b3 % 128) * 65536 + b2 * 256 + b1
  if e == 0 then return s * m * 2 ^ -149 end
  if e == 255 then return m == 0 and s * math.huge or 0 / 0 end
  return s * (1 + m / 8388608) * 2 ^ (e - 127)
end
Net.f32 = f32

-- bytes (the decoded DATA) + the layer list -> { {cin, cout, w = {...}, b = {...}, a = {...}|nil} }
-- w is flat [out][in][ky][kx], 1-based.
function Net.parse(bytes, layers)
  local out, o = {}, 1
  local ok, ffi = pcall(require, "ffi")
  for _, L in ipairs(layers) do
    local n = L.cout * L.cin * 9
    local w = {}
    if ok then
      local p = ffi.cast("const uint16_t*", ffi.cast("const char*", bytes) + (o - 1))
      for i = 0, n - 1 do w[i + 1] = Net.half(p[i]) end
    else
      for i = 0, n - 1 do
        local lo, hi = bytes:byte(o + 2 * i, o + 2 * i + 1)
        w[i + 1] = Net.half(hi * 256 + lo)
      end
    end
    o = o + 2 * n
    local b, a = {}, nil
    for i = 1, L.cout do b[i] = f32(bytes, o); o = o + 4 end
    if L.prelu then
      a = {}
      for i = 1, L.cout do a[i] = f32(bytes, o); o = o + 4 end
    end
    out[#out + 1] = { cin = L.cin, cout = L.cout, w = w, b = b, a = a }
  end
  return out, o - 1
end

-- weight of output channel oc, input channel ic, tap t (0..8 = ky * 3 + kx), all 0-based
local function wAt(L, oc, ic, t)
  if ic >= L.cin or oc >= L.cout then return 0 end
  return L.w[((oc * L.cin + ic) * 9 + t) + 1]
end
Net.wAt = wAt

-- The packing: rows per layer (ceil(cout / 4)); returns rowOf[layer] (0-based first row), total rows
function Net.rows(net)
  local rowOf, r = {}, 0
  for i, L in ipairs(net) do rowOf[i] = r; r = r + math.ceil(L.cout / 4) end
  return rowOf, r
end

-- texel (x, y) of the weight image: returns r, g, b, a (pure; used by build + tests)
function Net.weightTexel(L, ob, ib, t, c)
  return wAt(L, ob * 4, ib * 4 + c, t), wAt(L, ob * 4 + 1, ib * 4 + c, t),
         wAt(L, ob * 4 + 2, ib * 4 + c, t), wAt(L, ob * 4 + 3, ib * 4 + c, t)
end

-- tiles covering w x h: { {x, y, w, h} } (pure)
function Net.tiles(w, h, tile)
  tile = tile or Net.TILE
  local out = {}
  local y = 0
  local guard = 0
  while y < h do
    local x = 0
    local th = math.min(tile, h - y)
    while x < w do
      local tw = math.min(tile, w - x)
      out[#out + 1] = { x = x, y = y, w = tw, h = th }
      x = x + tw
      guard = guard + 1
      if guard > 100000 then error("tile plan: too many tiles") end
    end
    y = y + th
  end
  return out
end

-- multiply-accumulates per input pixel (for the time estimate)
function Net.macsPerPixel(net)
  local n = 0
  for _, L in ipairs(net) do n = n + L.cin * L.cout * 9 end
  return n
end

-- ---- GPU ------------------------------------------------------------------------------------

local CONV = [[
#define K %d
#define NIN %d
uniform ArrayImage act;
uniform Image wts;
uniform Image bia;
uniform float row0;
uniform vec2 size;
uniform vec2 texSize;
uniform vec2 wSize;
uniform vec2 bSize;
uniform float prelu;
const vec2 offs[9] = vec2[9](vec2(-1.0, -1.0), vec2(0.0, -1.0), vec2(1.0, -1.0),
                             vec2(-1.0, 0.0), vec2(0.0, 0.0), vec2(1.0, 0.0),
                             vec2(-1.0, 1.0), vec2(0.0, 1.0), vec2(1.0, 1.0));
void effect()
{
    vec2 p = floor(love_PixelCoord.xy);
    vec4 acc[K];
    for (int k = 0; k < K; k++) {
        acc[k] = Texel(bia, vec2(0.5 / bSize.x, (row0 + float(k) + 0.5) / bSize.y));
    }
    for (int t = 0; t < 9; t++) {
        vec2 q = p + offs[t];
        if (q.x < 0.0 || q.y < 0.0 || q.x >= size.x || q.y >= size.y) { continue; }
        vec2 uv = (q + 0.5) / texSize;
        for (int ib = 0; ib < NIN; ib++) {
            vec4 x = Texel(act, vec3(uv, float(ib)));
            float wx = (float(ib * 9 + t) * 4.0 + 0.5) / wSize.x;
            float dx = 1.0 / wSize.x;
            for (int k = 0; k < K; k++) {
                float wy = (row0 + float(k) + 0.5) / wSize.y;
                acc[k] += Texel(wts, vec2(wx, wy)) * x.x + Texel(wts, vec2(wx + dx, wy)) * x.y
                        + Texel(wts, vec2(wx + 2.0 * dx, wy)) * x.z + Texel(wts, vec2(wx + 3.0 * dx, wy)) * x.w;
            }
        }
    }
    for (int k = 0; k < K; k++) {
        vec4 a = acc[k];
        if (prelu > 0.5) {
            vec4 s = Texel(bia, vec2(1.5 / bSize.x, (row0 + float(k) + 0.5) / bSize.y));
            a = max(a, 0.0) + s * min(a, 0.0);
        }
        acc[k] = a;
    }
    // GLSL ES 3.00: fragment outputs only by constant index (texture round 2)
%s
}
]]

-- pixel shuffle (x4) of the last layer's 12 blocks + the nearest-upsampled input, clamped
local SHUFFLE = [[
uniform ArrayImage act;
uniform Image src;
uniform vec2 texSize;
uniform vec2 margin;
uniform vec2 origin;
uniform float clampOut;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 p = floor(screen) - origin;
    vec2 lr = floor(p / 4.0);
    vec2 sub = p - lr * 4.0;
    vec2 q = (lr + margin + 0.5) / texSize;
    float s = sub.y * 4.0 + sub.x;
    vec3 o;
    for (int c = 0; c < 3; c++) {
        float ch = float(c) * 16.0 + s;
        float blk = floor(ch / 4.0);
        vec4 v = Texel(act, vec3(q, blk));
        float comp = ch - blk * 4.0;
        o[c] = comp < 0.5 ? v.x : (comp < 1.5 ? v.y : (comp < 2.5 ? v.z : v.w));
    }
    vec3 base = Texel(src, q).rgb;
    vec3 r = o + base;
    return vec4(clampOut > 0.5 ? clamp(r, 0.0, 1.0) : r, 1.0);
}
]]

-- the input tile in layer 0 (rgb, w = 0)
local TOLAYER = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return vec4(Texel(tex, uv).rgb, 0.0);
}
]]

-- ncnn's bicubic (A = -0.75) at scale 0.5: taps 2x-1 .. 2x+2, weights -0.09375, 0.59375, 0.59375, -0.09375
local HALVE = [[
uniform vec2 srcSize;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 p = floor(screen) * 2.0;
    float w[4] = float[4](-0.09375, 0.59375, 0.59375, -0.09375);
    vec4 acc = vec4(0.0);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            vec2 q = clamp(p + vec2(float(i) - 1.0, float(j) - 1.0), vec2(0.0), srcSize - 1.0);
            acc += Texel(tex, (q + 0.5) / srcSize) * w[i] * w[j];
        }
    }
    return clamp(acc, 0.0, 1.0);
}
]]

-- texture round 6: the sources, for the GLES source checks (tests/colosseum_tex6_test.lua)
Net.SRC = { CONV = CONV, SHUFFLE = SHUFFLE, TOLAYER = TOLAYER, HALVE = HALVE }

local gpu = nil

-- the K output writes, one constant index each
function Net.outLines(K)
  local t = {}
  for k = 0, K - 1 do t[#t + 1] = ("    love_Canvases[%d] = acc[%d];"):format(k, k) end
  return table.concat(t, "\n")
end

-- texture round 2: every pass is GLSL 3 (array textures, MRT, array
-- constructors). Without the pragma LOVE compiles GLSL ES 1.00 on a GLES
-- context (phones, LOVE_GRAPHICS_USE_OPENGLES) and the conv pass fails.
-- texture round 6: TexCaps.glsl3 = the pragma + highp on GLES (the weight columns and texel
-- addresses are index maths; LOVE's GLES pixel stage defaults to mediump = fp16 on phones)
local function glsl3Shader(src)
  return love.graphics.newShader(require("src.colosseum.tex.TexCaps").glsl3(src))
end

function Net.supported()
  if not (love and love.graphics) then return false, "no graphics" end
  local ok, types = pcall(love.graphics.getTextureTypes)
  if not ok or not types or not types.array then return false, "no array textures" end
  local okF, f = pcall(love.graphics.getCanvasFormats)
  if not okF or not f or not f.rgba16f then return false, "no rgba16f canvases" end
  local okI, imf = pcall(love.graphics.getImageFormats)
  if not okI or not imf or not imf.rgba32f then return false, "no rgba32f images" end
  return true
end

-- the weight + bias ImageData (rgba32f) from the weights module (CPU only:
-- base64 decode, fp16 parse, packing; runs in the prewarm thread or inline)
function Net.weightData(W)
  local bytes = love.data.decode("string", "base64", (W.DATA:gsub("%s", "")))
  local net = Net.parse(bytes, W.LAYERS)
  local rowOf, rows = Net.rows(net)
  local WW = Net.BLOCKS * 9 * 4
  local wid = love.image.newImageData(WW, rows, "rgba32f")
  local bid = love.image.newImageData(2, rows, "rgba32f")
  for li, L in ipairs(net) do
    local nob, nib = math.ceil(L.cout / 4), math.ceil(L.cin / 4)
    for ob = 0, nob - 1 do
      local y = rowOf[li] + ob
      for ib = 0, nib - 1 do
        for t = 0, 8 do
          for c = 0, 3 do
            wid:setPixel((ib * 9 + t) * 4 + c, y, Net.weightTexel(L, ob, ib, t, c))
          end
        end
      end
      local function at(tab, i) return tab and tab[i] or 0 end
      bid:setPixel(0, y, at(L.b, ob * 4 + 1), at(L.b, ob * 4 + 2), at(L.b, ob * 4 + 3), at(L.b, ob * 4 + 4))
      bid:setPixel(1, y, at(L.a, ob * 4 + 1), at(L.a, ob * 4 + 2), at(L.a, ob * 4 + 3), at(L.a, ob * 4 + 4))
    end
  end
  return wid, bid
end

-- the layer shapes the passes need (no weights: cin, cout, a = PReLU or nil)
function Net.layerMeta(W)
  local out = {}
  for i, L in ipairs(W.LAYERS) do out[i] = { cin = L.cin, cout = L.cout, a = L.prelu and true or nil } end
  return out
end

-- texture round 3: the PREWARM. Round 2's first preview frame stalled about
-- 1.2 - 1.6 s in Net.init (base64 decode + fp16 parse + packing 160k texels
-- in Lua, on the main thread). The CPU part now runs in a LOVE thread started
-- early (TexEnhance.prewarm: when the OPTIONS graphics page or the ENHANCE
-- TEXTURES screen opens); the main thread only uploads the two images and
-- compiles the shaders, one step per frame (Net.initStep).
local PREWARM_THREAD = [[
local path, cpath, ch = ...
if path then package.path = path end
if cpath then package.cpath = cpath end
require("love.image")
require("love.data")
pcall(require, "love.filesystem")
local ok, err = pcall(function()
  local Net = require("src.colosseum.tex.TexEnhanceNet")
  local W = require("src.colosseum.tex.TexEnhanceWeights")
  local t0 = os.clock()
  local wid, bid = Net.weightData(W)
  ch:push({ wid = wid, bid = bid, cpu = os.clock() - t0 })
end)
if not ok then ch:push({ err = tostring(err) }) end
]]

local warm = nil -- { thread, ch, data, stage, t0 }
Net.warmStats = {}

function Net.prewarm()
  if gpu or warm then return true end
  if not (love and love.thread and love.graphics) then return false end
  local ok = Net.supported()
  if not ok then return false end
  local okT, th = pcall(love.thread.newThread, PREWARM_THREAD)
  if not okT then return false end
  warm = { ch = love.thread.newChannel(), stage = "thread", t0 = love.timer.getTime() }
  warm.thread = th
  th:start(package.path, package.cpath, warm.ch)
  Net.warmStats.started = warm.t0
  return true
end

-- the GPU side, one piece per call; returns gpu when ready, false while
-- preparing, nil + why on failure (the caller falls back to Net.init)
local function makeGpu(W, wid, bid, meta)
  local wImg = love.graphics.newImage(wid)
  local bImg = love.graphics.newImage(bid)
  wImg:setFilter("nearest", "nearest"); bImg:setFilter("nearest", "nearest")
  local rowOf, rows = Net.rows(meta)
  local lim = love.graphics.getSystemLimits()
  local K = (lim.multicanvas or 4) >= 8 and 8 or 4
  local shaders = {}
  local function conv(nin)
    local key = K .. "x" .. nin
    if not shaders[key] then shaders[key] = glsl3Shader(CONV:format(K, nin, Net.outLines(K))) end
    return shaders[key]
  end
  return {
    net = meta, rowOf = rowOf, rows = rows, wImg = wImg, bImg = bImg, K = K, conv = conv,
    shuffle = false, toLayer = false, halve = false, wSize = { Net.BLOCKS * 9 * 4, rows }, bSize = { 2, rows },
    macs = Net.macsPerPixel(meta), initSeconds = 0, arrays = {},
  }
end

function Net.initStep()
  if gpu then return gpu end
  if not warm then
    if not Net.prewarm() then return nil, "no prewarm" end
  end
  local t0 = love.timer.getTime()
  if warm.stage == "thread" then
    local m = warm.ch:pop()
    if not m then
      local e = warm.thread:getError()
      if e then warm = nil; return nil, e end
      return false
    end
    if m.err then warm = nil; return nil, m.err end
    local W = require("src.colosseum.tex.TexEnhanceWeights")
    warm.g = makeGpu(W, m.wid, m.bid, Net.layerMeta(W))
    m.wid:release(); m.bid:release()
    Net.warmStats.cpu = m.cpu
    warm.stage = "shaders"
    warm.left = { function(g) g.conv(1) end, function(g) g.conv(16) end,
      function(g) g.shuffle = glsl3Shader(SHUFFLE); g.toLayer = glsl3Shader(TOLAYER); g.halve = glsl3Shader(HALVE) end }
  elseif warm.stage == "shaders" then
    local f = table.remove(warm.left, 1)
    if f then f(warm.g) end
    if #warm.left == 0 then
      gpu = warm.g
      gpu.initSeconds = love.timer.getTime() - warm.t0
      Net.warmStats.ready = love.timer.getTime() - warm.t0
      warm = nil
    end
  end
  local ms = (love.timer.getTime() - t0) * 1000
  Net.warmStats.maxStepMs = math.max(Net.warmStats.maxStepMs or 0, ms)
  return gpu or false
end

function Net.warming() return warm ~= nil end

-- build the weight images + shaders now (blocking; round 1 / 2's path). A
-- prewarm in progress is finished instead of starting over.
function Net.init()
  if gpu then return gpu end
  local ok, why = Net.supported()
  if not ok then return nil, why end
  if warm then
    local guard = 0
    while true do
      local g, e = Net.initStep()
      if g then return g end
      if g == nil then break end -- failed: build inline below
      guard = guard + 1
      if guard > 200000 then break end
      if warm and warm.stage == "thread" then love.timer.sleep(0.001) end
    end
    warm = nil
  end
  local t0 = love.timer.getTime()
  local W = require("src.colosseum.tex.TexEnhanceWeights")
  local wid, bid = Net.weightData(W)
  local g = makeGpu(W, wid, bid, Net.layerMeta(W))
  g.shuffle, g.toLayer, g.halve = glsl3Shader(SHUFFLE), glsl3Shader(TOLAYER), glsl3Shader(HALVE)
  g.conv(1); g.conv(16)
  gpu = g
  gpu.initSeconds = love.timer.getTime() - t0
  Net.warmStats.inline = gpu.initSeconds
  return gpu
end

function Net.release()
  if not gpu then return end
  for _, a in pairs(gpu.arrays) do pcall(a[1].release, a[1]); pcall(a[2].release, a[2]) end
  gpu = nil
end

local function arrays(w, h)
  local key = w .. "x" .. h
  local a = gpu.arrays[key]
  if not a then
    -- keep at most a few sizes alive
    local n = 0
    for _ in pairs(gpu.arrays) do n = n + 1 end
    if n >= 3 then
      for k, v in pairs(gpu.arrays) do pcall(v[1].release, v[1]); pcall(v[2].release, v[2]); gpu.arrays[k] = nil end
    end
    -- texture round 6: dpiscale = 1 on every canvas (a phone's highdpi window: TexCaps)
    local o = { type = "array", format = "rgba16f", dpiscale = 1 }
    a = { love.graphics.newCanvas(w, h, Net.BLOCKS, o), love.graphics.newCanvas(w, h, Net.BLOCKS, o),
          love.graphics.newCanvas(w, h, { format = "rgba16f", dpiscale = 1 }) }
    for i = 1, 3 do a[i]:setFilter("nearest", "nearest") end
    gpu.arrays[key] = a
  end
  return a
end

-- one conv layer: from array `src` into array `dst`
local function runLayer(li, src, dst, w, h, tw, th)
  local g = love.graphics
  local L = gpu.net[li]
  local nib = math.ceil(L.cin / 4)
  local nob = math.ceil(L.cout / 4)
  local sh = gpu.conv(nib)
  sh:send("act", src)
  sh:send("wts", gpu.wImg)
  sh:send("bia", gpu.bImg)
  sh:send("size", { w, h })
  sh:send("texSize", { tw, th })
  sh:send("wSize", gpu.wSize)
  sh:send("bSize", gpu.bSize)
  sh:send("prelu", L.a and 1 or 0)
  g.setShader(sh)
  local K = gpu.K
  for ob0 = 0, nob - 1, K do
    local targets = {}
    for k = 0, K - 1 do
      -- a pass past the last block writes into spare layers (ignored)
      targets[#targets + 1] = { dst, layer = math.min(ob0 + k, Net.BLOCKS - 1) + 1 }
    end
    -- the same layer may not be bound twice: spare outputs go to distinct unused layers
    if ob0 + K > nob then
      local used = {}
      for k = 0, K - 1 do
        if ob0 + k < nob then used[ob0 + k] = true end
      end
      local spare = nob
      for k = 0, K - 1 do
        if ob0 + k >= nob then
          while used[spare] do spare = spare + 1 end
          targets[k + 1] = { dst, layer = spare + 1 }
          used[spare] = true
        end
      end
    end
    sh:send("row0", gpu.rowOf[li] + ob0)
    g.setCanvas(targets)
    g.rectangle("fill", 0, 0, w, h)
  end
  g.setCanvas()
end

-- src: an Image / Canvas (RGB in 0..1, sRGB values as the network was trained),
-- with its wrap mode set (repeat / mirroredrepeat = tiling, clamp = not).
-- Returns an rgba16f canvas of 4w x 4h (alpha 1) and the seconds spent (GPU
-- synced only by the caller's readback).
function Net.upscale4(src, w, h, opts)
  opts = opts or {}
  local G, why = Net.init()
  if not G then return nil, why end
  local g = love.graphics
  local out = love.graphics.newCanvas(w * 4, h * 4, { format = "rgba16f", dpiscale = 1 })
  local M = Net.MARGIN
  local okFilter = pcall(src.setFilter, src, "nearest", "nearest")
  local tile = opts.tile or Net.TILE
  local tiles = Net.tiles(w, h, tile)
  for ti, t in ipairs(tiles) do
    -- texture round 2: the graphics state is pushed per tile, so a caller may
    -- yield between tiles (opts.onTile: the light budget / the in-game preview)
    g.push("all")
    g.reset()
    local tw, th = t.w + 2 * M, t.h + 2 * M
    -- canvas sizes rounded up to 32 so the arrays are reused between textures
    local cw, ch = math.ceil(tw / 32) * 32, math.ceil(th / 32) * 32
    local A = arrays(cw, ch)
    -- the tile + margin, the image edge extended by the source's own wrap mode
    local quad = love.graphics.newQuad(t.x - M, t.y - M, tw, th, w, h)
    g.setCanvas(A[3])
    g.clear(0, 0, 0, 0)
    g.setBlendMode("replace", "premultiplied")
    g.setShader()
    g.draw(src, quad, 0, 0)
    g.setCanvas({ { A[1], layer = 1 } })
    g.setShader(G.toLayer)
    g.draw(A[3], 0, 0)
    g.setShader()
    local cur, nxt = A[1], A[2]
    for li = 1, #G.net do
      runLayer(li, cur, nxt, tw, th, cw, ch)
      cur, nxt = nxt, cur
      -- texture round 3: a light budget may yield between layers too (a phone
      -- GPU takes about 1/18 of a tile's time per layer); state is restored after
      if opts.onLayer and li < #G.net then
        g.pop() -- the caller's frame must not run under this tile's state
        local L = G.net[li]
        local r = opts.onLayer(li, ti, tw * th * L.cin * L.cout * 9)
        if r == "cancel" then out:release(); return nil, "cancelled" end
        g.push("all")
        g.reset()
        g.setBlendMode("replace", "premultiplied")
      end
    end
    g.setCanvas(out)
    g.setBlendMode("replace", "premultiplied")
    local sh = G.shuffle
    sh:send("act", cur)
    sh:send("src", A[3])
    sh:send("texSize", { cw, ch })
    sh:send("margin", { M, M })
    sh:send("origin", { t.x * 4, t.y * 4 })
    sh:send("clampOut", opts.noClamp and 0 or 1)
    g.setShader(sh)
    g.rectangle("fill", t.x * 4, t.y * 4, t.w * 4, t.h * 4)
    g.setShader()
    g.setCanvas()
    g.pop()
    if opts.onTile and ti < #tiles then
      if opts.onTile(ti, #tiles) == "cancel" then
        if okFilter and opts.restoreFilter then pcall(src.setFilter, src, opts.restoreFilter, opts.restoreFilter) end
        out:release()
        return nil, "cancelled"
      end
    end
  end
  if okFilter and opts.restoreFilter then pcall(src.setFilter, src, opts.restoreFilter, opts.restoreFilter) end
  return out
end

-- the ncnn bicubic halving (x4 -> x2)
function Net.halve(canvas)
  local G, why = Net.init()
  if not G then return nil, why end
  local g = love.graphics
  local w, h = canvas:getDimensions()
  local out = love.graphics.newCanvas(math.max(1, math.floor(w / 2)), math.max(1, math.floor(h / 2)), { format = "rgba16f", dpiscale = 1 })
  canvas:setFilter("nearest", "nearest")
  g.push("all")
  g.reset()
  g.setCanvas(out)
  g.setBlendMode("replace", "premultiplied")
  G.halve:send("srcSize", { w, h })
  g.setShader(G.halve)
  g.draw(canvas, 0, 0, 0, 0.5, 0.5)
  g.pop()
  return out
end

-- 2x or 4x (scale) of src (w x h): the canvas
function Net.upscale(src, w, h, scale, opts)
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.noClamp = scale ~= 4
  local c4, why = Net.upscale4(src, w, h, o)
  if not c4 then return nil, why end
  if scale == 4 then return c4 end
  local c2 = Net.halve(c4)
  c4:release()
  return c2
end

-- an rgba16f canvas -> rgba8 ImageData (PNG can only encode 8-bit data)
function Net.toImageData8(canvas)
  local g = love.graphics
  local w, h = canvas:getDimensions()
  local c8 = love.graphics.newCanvas(w, h, { format = "rgba8", dpiscale = 1 })
  g.push("all")
  g.reset()
  g.setCanvas(c8)
  g.setBlendMode("replace", "premultiplied")
  g.draw(canvas, 0, 0)
  g.pop()
  local d = c8:newImageData()
  c8:release()
  return d
end

function Net.info()
  local W = require("src.colosseum.tex.TexEnhanceWeights")
  return { name = W.NAME, scale = W.SCALE, layers = #W.LAYERS }
end

return Net
