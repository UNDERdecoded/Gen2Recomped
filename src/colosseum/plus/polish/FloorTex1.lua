-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ FLOOR TEXTURES round 1 (user: "audit all original area floor textures for textures that dont blend well and
-- look like theyre repeating squares of the texture"). -- cpfloor1
--
-- An assembled room lays one small disc picture (a texel rectangle of an atlas, BY REFERENCE, hm/HmDress) once per tile,
-- 20 - 64 u wide: the rectangle is a crop, so its edges do not meet and every tile shows the same stains. Here the GROUND
-- triangles of the dressed parts (HmGround.dressParts, the last step) get a larger picture instead, made at run time on
-- the GPU from the player's own cache when the room loads, and laid by WORLD position with the repeat wrap:
--
--   "mix"  (sand, earth, rock, grass, snow, concrete, cobbles): the rectangle is cut into overlapping six-sided pieces,
--          each from another place of it and flipped at random, blended with their contrast kept. The result wraps, spans
--          240 u or more, and holds no tile edge. Floor, tiers, patches and trails of one picture share one sheet, so
--          they run into each other without a line.
--   "keep" (plates, paving, boards, parquet: pictures with straight joints): every tile stays where it is, whole; only
--          the crop's edges are blended into the neighbour's and the wide stains evened out.
--
-- plus a broad, soft shade over all of it in the vertex colours (never repeats). It costs one bake per ground picture when
-- a room loads and NOTHING per frame: the same single texture read as before, so phones and the classic look gain it too.
-- Walls, rock skins, signs and disc rooms are never touched. M.ON = false: every room as before.

local M = {}
M.ON = true
M.SHADE = 0.075       -- the broad shade: +- this share of the brightness ("mix"; "keep" takes M.SHADE_KEEP)
M.SHADE_KEEP = 0.045
-- (a share under a half cut every picture into the same little pebbles, in rows)
M.CELL = 0.62     -- a piece's reach as a share of the tile's shorter side
M.LINE = 1.35         -- a picture whose strongest straight joint is over this (x its mean step) keeps its tiles
M.NY = 0.55           -- a triangle this level is ground
M.stats = { bakes = 0, tris = 0, parts = 0, ms = 0, fails = 0 }
local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt

-- pictures the straight-joint rule reads wrongly, "room:material:x,y,w,h" -> { mode?, trim = { l, t, r, b } (shares of the
-- crop to leave out: a border line caught in it) , cell? , flat? }
M.PICTURES = {
  ["M4_subway_B1:14:66,66,60,60"] = { mode = "mix" },                       -- grimy deck plate: stains, no joint
  ["M2_out:7:2,436,124,124"] = { mode = "mix" },                            -- stained concrete: a dark side, no joint
  ["M3_out:1:262,262,118,118"] = { mode = "mix" },                          -- worn lawn
  ["M2_out:7:356,724,246,188"] = { mode = "mix", trim = { 0.02, 0.08, 0.02, 0.08 } },  -- red rock: a pale lip at its joint
  ["M3_cave_1F_1:2:4,132,248,180"] = { mode = "mix", trim = { 0.04, 0.05, 0.04, 0.05 } }, -- moss: a bright line round it
  ["M4_subway_B1:10:2,2,60,252"] = { mode = "mix", flipOnly = "y" },         -- boards seen along the grain
  ["S1_shop_1F:1:564,623,91,135"] = { mode = "keep", ways = {}, tone = 0.09 }, -- cpfloor2: riveted plates in straight rows (gym2_yard)
  ["M1_out:1:193,256,253,160"] = { mode = "keep", ways = {} },              -- cpfloor2: fine paving blocks: moved pieces broke their courses
  ["M1_out:1:196,260,248,152"] = { mode = "keep", ways = {} },
  ["M3_shrine_1F:1:2,2,124,124"] = { mode = "keep", ways = { fx = true, fy = true } }, -- mossy flagstones (cpfloor2: their moss turned from stone to stone)
  ["M3_out:1:0,64,256,64"] = { mode = "mix", trim = { 0.03, 0.05, 0.03, 0.05 } }, -- lawn: a dark hedge line at its side
  ["D2_out:3:600,540,300,160"] = { mode = "mix", trim = { 0.03, 0.03, 0.03, 0.06 } }, -- meadow: a black joint at its foot
  ["D4_out_2:17:0,0,256,256"] = { mode = "keep" },
  ["M1_out:1:192,128,256,128"] = { mode = "mix", trim = { 0.04, 0.03, 0.04, 0.03 } }, -- cobbles: the gutter's shade
  ["M1_out:1:193,128,253,128"] = { mode = "mix", trim = { 0.04, 0.03, 0.04, 0.03 } },
  ["M1_out:1:196,132,250,120"] = { mode = "mix", trim = { 0.03, 0.02, 0.03, 0.02 } },
  ["M3_out:1:514,458,124,308"] = { mode = "keep" },                         -- mossy boards
  ["M3_out:1:388,134,70,250"] = { mode = "keep" },
  ["M3_out:1:386,514,52,52"] = { mode = "off" },                            -- an emblem: shown once
}
-- ground pictures never laid as a field: named surfaces left as they are
local SKIP = { rock = true, bank = true, steel = true, rail = true, emblem = true, sign = true, gauge = true, foam = true, hex = true }

function M.key(s) return ("%s:%s:%s"):format(tostring(s.room), tostring(s.mat), table.concat(s.px or {}, ",")) end

-- ---- pure helpers -------------------------------------------------------------------------------------------
-- cpfloor2: a scrambled hash (the old one was linear in i and j: neighbouring pieces stepped through the picture evenly)
local hash = require("src.colosseum.plus.polish.FloorTex2").hash
local hashN = hash
M.hash = hash
M.VARY = true         -- cpfloor2: tiled floors: each tile mirrored / moved where its joints allow it
M.TONE = 0.05         -- cpfloor2: and its brightness within +- half of this
local function vn(x, z, s)
  local i, j = floor(x), floor(z)
  local a, b = x - i, z - j
  a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
  local p, q = hash(i, j, s), hash(i + 1, j, s)
  local r, t = hash(i, j + 1, s), hash(i + 1, j + 1, s)
  return (p + (q - p) * a) + ((r + (t - r) * a) - (p + (q - p) * a)) * b
end
-- the broad shade at a world point -> k (about -1 .. 1), warm (about -1 .. 1)
function M.shade(x, z)
  return (vn(x / 128 + 7.3, z / 128 - 3.1, 11) - 0.5) * 1.5 + (vn(x / 47, z / 47, 23) - 0.5) * 0.7, (vn(x / 190, z / 170, 37) - 0.5) * 2
end

-- the sheet for a picture: its world size, its pixels, its lattice. rw, rh = the rectangle in texels (of the image in
-- use); tu, tv = the world size of one tile; cap = the largest side a sheet may have
function M.plan(mode, rw, rh, tu, tv, cap, npot)
  local dens = max(rw / tu, rh / tv)       -- pixels per unit at the picture's own sharpness
  local span = 240
  local W, V
  if mode == "keep" then
    W, V = tu * max(2, math.ceil(span / 2 / tu)), tv * max(2, math.ceil(span / 2 / tv))
    -- cpfloor2: twice as many tiles where they still fit whole (each is laid its own way now)
    if npot and M.VARY and floor(W / tu + 0.5) * 2 * rw <= min(cap, 1280) then W = W * 2 end
    if npot and M.VARY and floor(V / tv + 0.5) * 2 * rh <= min(cap, 1280) then V = V * 2 end
  else W, V = max(span, tu * 3), max(span, tv * 3) end
  local function px(w)
    local want = w * dens
    local n = 256
    while n < want * 0.86 and n < cap do n = n * 2 end
    return n
  end
  local N, K = px(W), px(V)
  if mode ~= "keep" then -- (a sheet with pixels to spare covers more ground instead)
    W, V = max(W, N / dens), max(V, K / dens)
  end
  local p = { W = W, V = V, N = N, K = K, mode = mode, tu = tu, tv = tv }
  if mode == "keep" then
    p.cu, p.cv = floor(W / tu + 0.5), floor(V / tv + 0.5)
    -- (whole tiles texel for texel where the GPU repeats any size: nothing resampled, the joints stay crisp)
    local n, k = p.cu * floor(rw + 0.5), p.cv * floor(rh + 0.5)
    if npot and n <= cap and k <= cap then p.N, p.K = n, k end
  else
    local c = min(tu, tv) * M.CELL
    p.nc = max(3, floor(W / c + 0.5))
    p.nr = max(4, floor(V / (c * 0.8660254) / 2 + 0.5) * 2) -- an even number of rows: the lattice closes on itself
    p.cw, p.ch = W / p.nc, V / p.nr
  end
  return p
end

-- the straight joints of a picture: L(x, y) -> luminance -> the strongest SIGNED line step over the mean step
function M.lineScore(L, w, h)
  local function axis(n, m, at)
    local mean, best = 0, 0
    for a = 1, n - 1 do
      local s, t = 0, 0
      for b = 0, m - 1 do local d = at(a, b) - at(a - 1, b); s = s + d; t = t + abs(d) end
      mean = mean + t / m; best = max(best, abs(s / m))
    end
    return best / max(1e-4, mean / max(1, n - 1))
  end
  return max(axis(w, h, L), axis(h, w, function(a, b) return L(b, a) end))
end

-- does the picture carry its own joint along its edges? (at(a, b): a runs across the edge) -> the crop IS one plate: its
-- edges need no blending (blended, half its joint would fade). A line within `rim` of either side counts
function M.edgeJoint(at, n, m, rim)
  local mean, best = 0, 0
  local k = max(1, floor(n * (rim or 0.07) + 0.5))
  for a = 1, n - 1 do
    local s, t = 0, 0
    for b = 0, m - 1 do local d = at(a, b) - at(a - 1, b); s = s + d; t = t + abs(d) end
    mean = mean + t / m
    if a <= k or a >= n - k then best = max(best, abs(s / m)) end
  end
  return best / max(1e-4, mean / max(1, n - 1)) > 2.5
end

-- cpfloor2: the ways a tiled picture may be laid without breaking its joints: the picture (its grain, wide stains left out)
-- compared with itself mirrored / moved by a whole part of its side (1/2 .. 1/8). The joints are most of what correlates:
-- over M.SAME they still meet -> { fx, fy (booleans), sx = { shares }, sy = { shares } }
M.SAME = 0.5
function M.ways(L, w, h)
  local hp, s2 = {}, 0
  local B = max(3, floor(min(w, h) / 10))
  -- (minus the mean of a wide cross: the stains go, lines stay)
  for y = 0, h - 1 do for x = 0, w - 1 do
    local s, n = 0, 0
    for d = -B, B, 2 do s = s + L((x + d) % w, y) + L(x, (y + d) % h); n = n + 2 end
    hp[y * w + x] = L(x, y) - s / n
  end end
  for k = 0, w * h - 1 do s2 = s2 + hp[k] ^ 2 end
  if s2 < 1e-9 then return { sx = { 0 }, sy = { 0 } } end
  local function same(at)
    local best = 0
    for oy = -1, 1 do for ox = -1, 1 do -- (a texel's play)
      local s = 0
      for y = 0, h - 1 do for x = 0, w - 1 do local a, b = at(x, y); s = s + hp[y * w + x] * hp[((b + oy) % h) * w + (a + ox) % w] end end
      best = max(best, s / s2)
    end end
    return best
  end
  local r = { sx = { 0 }, sy = { 0 } }
  r.fx = same(function(x, y) return w - 1 - x, y end) > M.SAME
  r.fy = same(function(x, y) return x, h - 1 - y end) > M.SAME
  for _, ax in ipairs({ "sx", "sy" }) do
    for _, n in ipairs({ 8, 6, 5, 4, 3, 2 }) do
      local all = true
      if same(function(x, y) if ax == "sx" then return x + floor(w / n + 0.5), y end return x, y + floor(h / n + 0.5) end) <= M.SAME then all = false end
      if all then for m = 1, n - 1 do r[ax][m + 1] = m / n end; break end
    end
  end
  return r
end

-- one triangle's tile frame for "keep": p = { x, z, fa, fb } x 3 (fa, fb = the shares of the rectangle, fb up it)
-- -> the tile's origin ox, oz or nil (turned, stretched or mirrored: left alone)
function M.tileOrigin(p1, p2, p3, tu, tv)
  local ax, az, bx, bz = p2[1] - p1[1], p2[2] - p1[2], p3[1] - p1[1], p3[2] - p1[2]
  local det = ax * bz - az * bx
  if abs(det) < 1e-6 then return nil end
  local function grad(k)
    local da, db = p2[k] - p1[k], p3[k] - p1[k]
    return (da * bz - db * az) / det, (db * ax - da * bx) / det
  end
  local ux, uz = grad(3)
  local vx, vz = grad(4)
  if abs(ux * tu - 1) > 0.06 or abs(vz * tv - 1) > 0.06 or abs(uz * tv) > 0.06 or abs(vx * tu) > 0.06 then return nil end
  return p1[1] - p1[3] * tu, p1[2] - p1[4] * tv
end

-- ---- the bake (GPU) -----------------------------------------------------------------------------------------
local VERT = [[
varying LOVE_HIGHP_OR_MEDIUMP vec2 fp;
vec4 position(mat4 transform_projection, vec4 vertex_position) { fp = VertexTexCoord.xy; return transform_projection * vertex_position; }
]]
local HEAD = [[
varying LOVE_HIGHP_OR_MEDIUMP vec2 fp;
uniform Image low;                       // the picture's wide shade (8 x 8)
uniform vec3 mean;
uniform float flat_;                     // how much of that wide shade is evened out
vec3 pic(Image t, vec2 u) { vec3 c = Texel(t, u).rgb; return c - (Texel(low, u).rgb - mean) * flat_; }
]]
local MIX = HEAD .. [[
uniform Image rnd;                       // one texel a lattice point: place x, place y, flips
uniform LOVE_HIGHP_OR_MEDIUMP vec2 grid; // lattice columns, rows
uniform LOVE_HIGHP_OR_MEDIUMP vec2 reach; // one lattice step as a share of the picture
uniform LOVE_HIGHP_OR_MEDIUMP vec2 waves; // the lattice's waves across / down the sheet
uniform LOVE_HIGHP_OR_MEDIUMP vec2 side; // the picture's sides (u)
uniform float tilt;                      // how far a piece may be turned (radians, both ways together)
uniform vec2 flips;                      // may the pieces flip left-right / up-down
vec3 piece(Image t, LOVE_HIGHP_OR_MEDIUMP vec2 id, LOVE_HIGHP_OR_MEDIUMP vec2 q) {
  LOVE_HIGHP_OR_MEDIUMP vec2 at = vec2(id.x + 0.5 * id.y, id.y);
  LOVE_HIGHP_OR_MEDIUMP vec2 d = (q - at) * reach;       // from the piece's middle, in shares of the picture
  LOVE_HIGHP_OR_MEDIUMP float turn = floor(id.y / grid.y);
  LOVE_HIGHP_OR_MEDIUMP vec2 w = vec2(mod(id.x + 0.5 * grid.y * turn, grid.x), id.y - turn * grid.y);
  vec4 r = Texel(rnd, (w + 0.5) / grid);
  vec2 f = vec2(1.0 - 2.0 * step(0.5, fract(r.b * 2.0)) * flips.x, 1.0 - 2.0 * step(0.5, r.b) * flips.y);
  // tilted a little (in units, not in shares: nothing is sheared); its heart stays inside the crop, and what little of it
  // runs past the edge reads the picture back from there
  float a = (fract(r.b * 4.0) - 0.5) * tilt;
  LOVE_HIGHP_OR_MEDIUMP vec2 u = d * side * f;
  u = vec2(u.x * cos(a) - u.y * sin(a), u.x * sin(a) + u.y * cos(a)) / side + vec2(0.5) + (r.rg * 2.0 - 1.0) * max(vec2(0.0), vec2(0.5) - reach * 0.7);
  return pic(t, clamp(1.0 - abs(mod(u, 2.0) - 1.0), 0.004, 0.996));
}
vec4 effect(vec4 color, Image t, vec2 tc, vec2 sc) {
  LOVE_HIGHP_OR_MEDIUMP vec2 q = fp * grid;              // columns, rows
  // the pieces stand on a wavering lattice (whole waves across the sheet, so it still closes): no even rows
  LOVE_HIGHP_OR_MEDIUMP vec2 a = 6.2831853 * fp;
  LOVE_HIGHP_OR_MEDIUMP vec2 l = q + vec2(0.3 * sin(a.y * waves.y + 1.3 * sin(a.x * 2.0)) + 0.1 * sin(a.x * waves.x * 3.0 + a.y) + 0.05 * sin(a.y * waves.y * 7.0 + a.x * 3.0),
    0.3 * sin(a.x * waves.x + 1.7 * sin(a.y * 2.0)) + 0.1 * sin(a.y * waves.y * 3.0 - a.x) + 0.05 * sin(a.x * waves.x * 7.0 - a.y * 2.0));
  LOVE_HIGHP_OR_MEDIUMP vec2 s = vec2(l.x - 0.5 * l.y, l.y);
  LOVE_HIGHP_OR_MEDIUMP vec2 b = floor(s);
  vec2 f = s - b;
  float up = step(1.0, f.x + f.y);
  vec3 w = mix(vec3(1.0 - f.x - f.y, f.x, f.y), vec3(f.x + f.y - 1.0, 1.0 - f.y, 1.0 - f.x), up);
  vec3 c1 = piece(t, b + vec2(up), q), c2 = piece(t, b + vec2(1.0, 0.0), q), c3 = piece(t, b + vec2(0.0, 1.0), q);
  w = max(vec3(0.0001), w);
  w /= max(w.x, max(w.y, w.z));           // (the strongest = 1: high powers keep their precision on a phone)
  w = w * w; w = w * w; w = w * w;        // ^ 8: a narrow seam - a wide one reads as smeared
  w /= (w.x + w.y + w.z);
  vec3 c = mean + ((c1 - mean) * w.x + (c2 - mean) * w.y + (c3 - mean) * w.z) / sqrt(dot(w, w));
  return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]
local KEEP = HEAD .. [[
uniform LOVE_HIGHP_OR_MEDIUMP vec2 tiles; // tiles across, down
uniform vec2 band;                        // the share of a tile over which its edges meet the neighbour's
uniform Image turn;                       // cpfloor2: one texel a tile: mirrored x / y (r, g), moved along x / y (b, a) - only ways that keep the joints
uniform float tone;                       // cpfloor2: how far one tile's brightness may stand from the next one's
vec4 effect(vec4 color, Image t, vec2 tc, vec2 sc) {
  LOVE_HIGHP_OR_MEDIUMP vec2 q = fp * tiles;
  vec2 f = q - floor(q);
  f = clamp(vec2(f.x, 1.0 - f.y), 0.002, 0.998);
  vec4 w = Texel(turn, (floor(q) + 0.5) / tiles);
  f = mix(f, vec2(1.0) - f, step(0.5, w.rg));
  f = clamp(fract(f + floor(w.ba * 255.0 + 0.5) / 240.0), 0.002, 0.998);
  vec2 e = 0.5 * (vec2(1.0) - smoothstep(vec2(0.0), max(band, vec2(0.0001)), min(f, 1.0 - f))) * step(0.0005, band);
  vec3 c = mix(mix(pic(t, f), pic(t, vec2(1.0 - f.x, f.y)), e.x), mix(pic(t, vec2(f.x, 1.0 - f.y)), pic(t, vec2(1.0) - f), e.x), e.y);
  vec2 id = floor(q);
  c *= 1.0 + tone * (fract(sin(dot(id, vec2(12.9898, 78.233))) * 437.585) - 0.5);
  return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]
local shaders = {}
local function shader(mode)
  if shaders[mode] == nil then
    local ok, sh = pcall(love.graphics.newShader, mode == "keep" and KEEP or MIX, VERT)
    shaders[mode] = ok and sh or false
    if not ok then M.lastError = tostring(sh); pcall(function() require("src.core.Logger").warn("floor pictures: %s shader: %s", mode, tostring(sh)) end) end
  end
  return shaders[mode] or nil
end
local function send(sh, k, v) if sh:hasUniform(k) then sh:send(k, v) end end

local function cap()
  local phone = false
  pcall(function() phone = require("src.colosseum.render.gfx.Gfx").caps().phone and true or false end)
  local lim = 2048
  pcall(function() lim = love.graphics.getSystemLimits().texturesize end)
  return min(phone and 1024 or 2048, lim)
end

-- the ground sheet of a resolved surface S (hm/HmDress.resolve) -> { name, plan } or nil; kept in the room's TexCache
-- (released with it) under a 32-letter name of its own, so CmdlMesh, the material kinds and the relief maps read it as
-- any other texture
function M.sheet(f, S, key)
  local tc = f and f.texCache
  if not (tc and tc.images and S and S.px) then return nil end
  local over = M.PICTURES[key] or {}
  if over.mode == "off" then return nil end
  M.made = M.made or setmetatable({}, { __mode = "k" })
  local made = M.made[tc] or {}
  M.made[tc] = made
  local id = ("%s|%.2f"):format(key, S.tile)
  if made[id] ~= nil then local m = made[id]; if m and tc.images[m.name] then return m elseif m == false then return nil end end
  made[id] = false
  local img = tc:get(S.tex)
  if not img then return nil end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local iw, ih = img:getDimensions()
  local tr = over.trim or { 0, 0, 0, 0 }
  local rx, ry = (S.px[1] + S.px[3] * tr[1] + 0.5) * iw / S.tw, (S.px[2] + S.px[4] * tr[2] + 0.5) * ih / S.th
  local rw, rh = (S.px[3] * (1 - tr[1] - tr[3]) - 1) * iw / S.tw, (S.px[4] * (1 - tr[2] - tr[4]) - 1) * ih / S.th
  if rw < 6 or rh < 6 then return nil end
  local tu, tv = S.tile * (1 - tr[1] - tr[3]), S.tile / max(0.05, S.aspect) * (1 - tr[2] - tr[4])
  local trash = {}
  local function own(o) trash[#trash + 1] = o; return o end
  local ok, res = pcall(function()
    g.push("all"); g.reset()
    local okIn, r = pcall(function()
      -- 1. the crop alone, at the sharpness the sheet can hold
      local C = cap()
      local mode0 = over.mode
      local npot = g.getSupported().fullnpot and true or false
      local pl = M.plan(mode0 or "mix", rw, rh, tu, tv, C, npot)
      local cw, ch = max(4, min(1024, floor(min(rw, tu * pl.N / pl.W) + 0.5))), max(4, min(1024, floor(min(rh, tv * pl.K / pl.V) + 0.5)))
      local crop = own(g.newCanvas(cw, ch, { dpiscale = 1 }))
      crop:setFilter("linear", "linear"); crop:setWrap("clamp", "clamp")
      g.setCanvas(crop); g.setBlendMode("replace", "premultiplied")
      g.draw(img, own(g.newQuad(rx, ry, rw, rh, iw, ih)), 0, 0, 0, cw / rw, ch / rh)
      g.setCanvas()
      -- 2. its mean, its wide shade (8 x 8), its joints: read back once
      local d = own(crop:newImageData())
      local step = max(1, floor(max(cw, ch) / 128))
      local lw, lh = floor(cw / step), floor(ch / step)
      local lum, sum, cnt = {}, { 0, 0, 0 }, 0
      local bl = {}
      for k = 0, 63 do bl[k] = { 0, 0, 0, 0 } end
      for y = 0, lh - 1 do for x = 0, lw - 1 do
        local r1, g1, b1 = d:getPixel(x * step, y * step)
        lum[y * lw + x] = 0.299 * r1 + 0.587 * g1 + 0.114 * b1
        sum[1], sum[2], sum[3], cnt = sum[1] + r1, sum[2] + g1, sum[3] + b1, cnt + 1
        local q = bl[min(7, floor(y * 8 / lh)) * 8 + min(7, floor(x * 8 / lw))]
        q[1], q[2], q[3], q[4] = q[1] + r1, q[2] + g1, q[3] + b1, q[4] + 1
      end end
      local mean = { sum[1] / cnt, sum[2] / cnt, sum[3] / cnt }
      local line = M.lineScore(function(x, y) return lum[y * lw + x] end, lw, lh)
      local mode = mode0 or (line > M.LINE and "keep" or "mix")
      if mode ~= (mode0 or "mix") then pl = M.plan(mode, rw, rh, tu, tv, C, npot) end
      local lowD = own(love.image.newImageData(8, 8))
      for k = 0, 63 do
        -- (a "keep" picture's own joints and marks stay: only what is wider than a quarter of the tile is evened)
        local x, y, n, a = k % 8, floor(k / 8), 0, { 0, 0, 0 }
        local rr = mode == "keep" and 3 or 1
        for yy = max(0, y - rr), min(7, y + rr) do for xx = max(0, x - rr), min(7, x + rr) do
          local q = bl[yy * 8 + xx]
          a[1], a[2], a[3], n = a[1] + q[1], a[2] + q[2], a[3] + q[3], n + q[4]
        end end
        n = max(1, n)
        lowD:setPixel(x, y, min(1, a[1] / n), min(1, a[2] / n), min(1, a[3] / n), 1)
      end
      local flatK = over.flat or 0.6
      local band = over.band
      local ways -- cpfloor2
      if mode == "keep" then
        -- stains are faint and wide; a strong wide pattern (a checkerboard, a painted sign) is the design: left whole
        local s2 = 0
        for k = 0, 63 do local q = bl[k]; local n = max(1, q[4]); s2 = s2 + ((0.299 * q[1] + 0.587 * q[2] + 0.114 * q[3]) / n - (0.299 * mean[1] + 0.587 * mean[2] + 0.114 * mean[3])) ^ 2 end
        flatK = over.flat or 0.5 * max(0, min(1, 2 - sqrt(s2 / 64) / 0.035))
        local L = function(x, y) return lum[y * lw + x] end
        band = band or { M.edgeJoint(L, lw, lh) and 0 or 0.03, M.edgeJoint(function(a, b) return L(b, a) end, lh, lw) and 0 or 0.03 }
      end
      local low = own(g.newImage(lowD)); low:setFilter("linear", "linear"); low:setWrap("clamp", "clamp")
      -- 3. the sheet
      local sh = shader(mode)
      if not sh then error(M.lastError or "no shader") end
      local out = own(g.newCanvas(pl.N, pl.K, { dpiscale = 1 }))
      send(sh, "low", low); send(sh, "mean", mean); send(sh, "flat_", flatK)
      if mode == "keep" then
        send(sh, "tiles", { pl.cu, pl.cv }); send(sh, "band", band)
        -- cpfloor2: each tile laid another way where the joints allow it, and each a shade of its own
        local wd = own(love.image.newImageData(pl.cu, pl.cv))
        local on = M.VARY and over.vary ~= false
        if on and over.ways then ways = { fx = over.ways.fx, fy = over.ways.fy, sx = over.ways.sx or { 0 }, sy = over.ways.sy or { 0 } }
        elseif on then
          -- (at most 64 texels a side: enough for the joints, a few ms)
          local k = max(1, math.ceil(max(lw, lh) / 64))
          local aw, ah = floor(lw / k), floor(lh / k)
          ways = M.ways(function(x, y) local s = 0; for b = 0, k - 1 do for a = 0, k - 1 do s = s + lum[(y * k + b) * lw + x * k + a] end end; return s / (k * k) end, aw, ah)
        end
        local W = ways or { sx = { 0 }, sy = { 0 } }
        for j = 0, pl.cv - 1 do for i = 0, pl.cu - 1 do
          local function pick(l, s) return floor(l[1 + floor(hashN(i, j, s) * 0.9999 * #l)] * 240 + 0.5) / 255 end
          wd:setPixel(i, j, W.fx and hashN(i, j, 41) > 0.5 and 1 or 0, W.fy and hashN(i, j, 43) > 0.5 and 1 or 0, pick(W.sx, 47), pick(W.sy, 53))
        end end
        local wi = own(g.newImage(wd)); wi:setFilter("nearest", "nearest"); wi:setWrap("clamp", "clamp")
        send(sh, "turn", wi); send(sh, "tone", on and (over.tone or M.TONE) or 0)
      else
        local rd = own(love.image.newImageData(pl.nc, pl.nr))
        for j = 0, pl.nr - 1 do for i = 0, pl.nc - 1 do rd:setPixel(i, j, hash(i, j, 3), hash(i, j, 5), hash(i, j, 9), 1) end end
        local ri = own(g.newImage(rd)); ri:setFilter("nearest", "nearest"); ri:setWrap("clamp", "clamp")
        local fo = over.flipOnly
        send(sh, "rnd", ri); send(sh, "grid", { pl.nc, pl.nr }); send(sh, "reach", { pl.cw / tu, pl.ch / tv })
        send(sh, "side", { tu, tv }); send(sh, "tilt", over.tilt or (fo and 0 or 0.7))
        send(sh, "waves", { max(1, floor(pl.nc / 5.5 + 0.5)), max(1, floor(pl.nr / 5.5 + 0.5)) })
        send(sh, "flips", { (not fo or fo == "x") and 1 or 0, (not fo or fo == "y") and 1 or 0 })
      end
      local quad = own(g.newMesh({ { 0, 0, 0, 0 }, { pl.N, 0, 1, 0 }, { pl.N, pl.K, 1, 1 }, { 0, pl.K, 0, 1 } }, "fan", "static"))
      quad:setTexture(crop)
      g.setCanvas(out); g.setShader(sh); g.draw(quad); g.setShader(); g.setCanvas()
      -- 4. an Image, not the canvas: mipmaps, and it survives a phone's lost graphics context
      local od = own(out:newImageData())
      local im = g.newImage(od, { mipmaps = true })
      return { img = im, plan = pl, line = line, mode = mode, info = ("%s line %.2f flat %.2f band %s"):format(mode, line, flatK, band and (band[1] .. "/" .. band[2]) or "-") .. (ways and (" ways %s%s x%d y%d"):format(ways.fx and "X" or "-", ways.fy and "Y" or "-", #ways.sx, #ways.sy) or "") }
    end)
    g.pop()
    if not okIn then error(r, 0) end
    return r
  end)
  for i = #trash, 1, -1 do pcall(trash[i].release, trash[i]) end
  if not ok then
    M.stats.fails = M.stats.fails + 1; M.lastError = tostring(res)
    pcall(function() require("src.core.Logger").warn("floor pictures: %s: %s", key, tostring(res)) end)
    return nil
  end
  local im, pl = res.img, res.plan
  im:setFilter("linear", "linear"); pcall(im.setMipmapFilter, im, "linear"); im:setWrap("repeat", "repeat")
  pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
  local name = love.data.encode("string", "hex", love.data.hash("md5", ("cpfloor1|%s|%dx%d|%d"):format(id, pl.N, pl.K, iw)))
  tc.images[name] = im
  tc.bytes = (tc.bytes or 0) + pl.N * pl.K * 4 * 4 / 3
  local rec = { name = name, plan = pl, mode = res.mode, line = res.line, info = res.info, ms = (love.timer.getTime() - t0) * 1000 }
  made[id] = rec
  M.stats.bakes = M.stats.bakes + 1; M.stats.ms = M.stats.ms + rec.ms
  return rec
end

-- ---- the parts ------------------------------------------------------------------------------------------------
-- the ground surfaces of a room's record: { { S, key, name } ... }, by texture
local function surfacesOf(f, def, resolve)
  local list, seen = {}, {}
  local function add(s, name)
    if type(s) ~= "table" or not s.room or SKIP[name] then return end
    local S = resolve(f, s)
    if not S then return end
    local k = M.key(s) .. "|" .. tostring(S.tile)
    if seen[k] then return end
    seen[k] = true
    list[#list + 1] = { S = S, key = M.key(s), name = name, mirror = s.mirror }
  end
  local d = def.dress or {}
  add(d.floor, "floor"); add(d.plate, "plate")
  local rel = def._relief and def._relief.relief or (def.polish and def.polish.relief)
  for _, set in ipairs({ def.terrain and def.terrain.surfaces or {}, def.polish and def.polish.surfaces or {}, type(rel) == "table" and rel.surfaces or {} }) do
    local names = {}
    for n in pairs(set) do names[#names + 1] = n end
    table.sort(names)
    for _, n in ipairs(names) do add(set[n], n) end
  end
  if def.sculpt and type(def.sculpt.coverTex) == "table" then add(def.sculpt.coverTex, "cover") end
  return list
end
M.surfacesOf = surfacesOf

-- ---- straight cuts between two grounds --------------------------------------------------------------------------
-- terrain paths (a strip of constant width) and low plates (a rectangle 0.6 u high) of a "mix" picture ended in a ruler
-- line on the grass / sand under them. They are drawn as soft ground instead: the same course and size, an uneven
-- outline, faded over a few units; so are the terrain's ground cover blobs (they ended in 5 u steps). Tiled paving keeps
-- its edge.
M.PLATE_H = 1.2   -- plates up to this height are ground cover (higher ones are platforms: left as they are)
M.CELL_U = 5     -- the soft ground's grid (u)
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end

-- signed distances (u; < 0 inside) and the ground height there
function M.pathDist(p, x, z)
  local best, by, hw = 1e9, 0, (p.w or 20) / 2
  local y0 = (p.y or 0) + (p.lift or 0.16)
  for i = 1, #p.pts - 1 do
    local a, b = p.pts[i], p.pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local L2 = dx * dx + dz * dz
    if L2 > 0.25 then
      local t = max(0, min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / L2))
      local d = sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
      if d < best then best = d; local ya, yb = a[3] or y0, b[3] or y0; by = ya + (yb - ya) * t end
    end
  end
  return best - hw, by
end
function M.plateDist(p, x, z)
  local cx, cz, hx, hz = (p[1] + p[3]) / 2, (p[2] + p[4]) / 2, abs(p[3] - p[1]) / 2, abs(p[4] - p[2]) / 2
  local r = min(22, 0.45 * min(hx, hz))
  local qx, qz = abs(x - cx) - hx + r, abs(z - cz) - hz + r
  return sqrt(max(0, qx) ^ 2 + max(0, qz) ^ 2) + min(0, max(qx, qz)) - r, min(p[5] or 0.6, 0.2)
end
-- a soft ground over the box, dist(x, z) -> d, y; amp = how uneven the outline is (u), fade = the faded band (u)
function M.softVerts(S, box, dist, amp, fade, tint, seed)
  local C, v, n = M.CELL_U, {}, 0
  local u, w = (S.rect[1] + S.rect[2]) / 2, (S.rect[3] + S.rect[4]) / 2 -- (M.extend lays the sheet by world position)
  local i0, i1 = floor((box[1] - fade - amp) / C), floor((box[3] + fade + amp) / C)
  local j0, j1 = floor((box[2] - fade - amp) / C), floor((box[4] + fade + amp) / C)
  local memo = {}
  local function at(i, j)
    local k = (j - j0) * (i1 - i0 + 2) + i - i0
    local m = memo[k]
    if not m then
      local x, z = i * C, j * C
      local d, y = dist(x, z)
      d = d + (vn(x / 27, z / 27, seed) - 0.5) * 2 * amp + (vn(x / 9, z / 9, seed + 5) - 0.5) * amp * 0.7
      m = { x, y, z, floor(255 * smooth(0.5 - d / fade) + 0.5) }
      memo[k] = m
    end
    return m
  end
  for j = j0, j1 do for i = i0, i1 do
    local a, b, c, d = at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)
    if a[4] + b[4] + c[4] + d[4] > 0 then
      -- (the diagonal joins the two corners closer in opacity: no saw teeth along the outline)
      local list = abs(a[4] - c[4]) <= abs(b[4] - d[4]) and { a, d, c, a, c, b } or { a, d, b, b, d, c }
      for _, q in ipairs(list) do
        v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = q[1], q[2], q[3], u, w
        v[n + 6], v[n + 7], v[n + 8], v[n + 9] = tint[1], tint[2], tint[3], q[4]
        v[n + 10], v[n + 11], v[n + 12] = 0, 1, 0
        n = n + 12
      end
    end
  end end
  return v
end

-- HmGround.dressParts (one "-- cpfloor1" line): hm/HmDress.build and town/TownTerrain.extend, the soft grounds taken out
-- of the record while they run and added after them
function M.build(f, def, build, terrain, sheetOf)
  local soft, plates, paths, blobs = {}, nil, nil, nil
  if M.ON and def and def.dress and def.floorTex == false then sheetOf = nil
  elseif M.ON and def and def.dress then
    pcall(function()
      local D = require("src.colosseum.plus.hm.HmDress")
      local sh = sheetOf or M.sheet
      local function mix(s)
        if type(s) ~= "table" or not s.room then return nil end
        local S = D.resolve(f, s)
        local r = S and sh(f, S, M.key(s))
        return r and r.mode == "mix" and S or nil
      end
      local base = mix(def.dress.floor)
      local S = base and def.dress.plate and mix(def.dress.plate)
      if S and type(def.plates) == "table" then
        local rest = {}
        for i, p in ipairs(def.plates) do
          local sx, sz = abs(p[3] - p[1]), abs(p[4] - p[2])
          if (p[5] or 0.6) <= M.PLATE_H and min(sx, sz) >= 14 then
            local amp = min(5, min(sx, sz) * 0.12)
            soft[#soft + 1] = { S = S, name = "plate", verts = M.softVerts(S, p, function(x, z) return M.plateDist(p, x, z) end, amp, 9, { 212, 212, 212 }, 40 + i) }
          else rest[#rest + 1] = p end
        end
        if #rest < #def.plates then plates = { def.plates, rest } end
      end
      local ps = def.terrain and def.terrain.paths
      if base and type(ps) == "table" then
        local rest = {}
        for i, p in ipairs(ps) do
          local rec = def.terrain.surfaces and def.terrain.surfaces[p.s or "paving"]
          local PS = not SKIP[p.s or ""] and type(p.pts) == "table" and #p.pts > 1 and p.soft ~= false and mix(rec)
          if PS then
            local b = { 1e9, 1e9, -1e9, -1e9 }
            local hw = (p.w or 20) / 2
            for _, q in ipairs(p.pts) do b[1], b[2], b[3], b[4] = min(b[1], q[1] - hw), min(b[2], q[2] - hw), max(b[3], q[1] + hw), max(b[4], q[2] + hw) end
            soft[#soft + 1] = { S = PS, name = p.s or "paving", verts = M.softVerts(PS, b, function(x, z) return M.pathDist(p, x, z) end, min(6, hw * 0.4), min(7, hw * 0.7), p.tint or { 236, 236, 236 }, 70 + i) }
          else rest[#rest + 1] = p end
        end
        if #rest < #ps then paths = { ps, rest } end
      end
      -- ground cover blobs: drawn in whole 5 u cells (a stair-stepped outline); a sunk-lava room clips its own
      local bs = def.terrain and def.terrain.patches
      if base and type(bs) == "table" and (tonumber(def.terrain.sink) or 0) <= 0 then
        local rest = {}
        local heightAt = require("src.colosseum.plus.town.TownTerrain").heightAt
        for i, p in ipairs(bs) do
          local rec = def.terrain.surfaces and def.terrain.surfaces[p.s or "ash"]
          local PS = not SKIP[p.s or ""] and p.x and p.z and (p.r or 0) >= 3 and not p.clip and p.soft ~= false and mix(rec)
          if PS then
            local r, y = p.r, (p.y or 0) + (p.lift or 0.12)
            local lev = (p.y or 0) > 0.3 and p.y or nil
            soft[#soft + 1] = { S = PS, name = p.s or "ash", verts = M.softVerts(PS, { p.x - r, p.z - r, p.x + r, p.z + r }, function(x, z)
              if lev and abs(heightAt(def, x, z) - lev) > 0.5 then return 1e3, y end -- (never past its own tier's edge)
              return sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - r * 0.8, y
            end, r * 0.2, min(9, max(3, r * 0.45)), p.tint or { 236, 236, 236 }, 110 + i) }
          else rest[#rest + 1] = p end
        end
        if #rest < #bs then blobs = { bs, rest } end
      end
    end)
  end
  if plates then def.plates = plates[2] end
  local ok, parts, tris, why = pcall(build, f, def)
  if plates then def.plates = plates[1] end
  if not ok then error(parts, 0) end
  if parts and def.terrain then
    if paths then def.terrain.paths = paths[2] end
    if blobs then def.terrain.patches = blobs[2] end
    local okT, pT = pcall(terrain, f, def, parts)
    if paths then def.terrain.paths = paths[1] end
    if blobs then def.terrain.patches = blobs[1] end
    if not okT then error(pT, 0) end
    parts = pT
  end
  if parts then
    for _, s in ipairs(soft) do
      if #s.verts > 0 then parts[#parts + 1] = { verts = s.verts, tex = s.S.tex, surface = "polish_soft_" .. s.name, translucent = true }; tris = (tris or 0) + #s.verts / 36 end
    end
  end
  M.stats.soft = (M.stats.soft or 0) + #soft
  return parts, tris, why
end

-- HmGround.dressParts (one "-- cpfloor1" line, last): the ground triangles onto their sheets; the rest as it was.
-- sheetOf (tests) stands in for M.sheet
function M.extend(f, def, parts, sheetOf)
  if not M.ON or type(parts) ~= "table" or type(def) ~= "table" or not def.dress or def.floorTex == false then return parts end
  local t0 = (love and love.timer) and love.timer.getTime() or os.clock()
  local surf = surfacesOf(f, def, require("src.colosseum.plus.hm.HmDress").resolve)
  local byTex = {}
  for _, q in ipairs(surf) do byTex[q.S.tex] = byTex[q.S.tex] or {}; local l = byTex[q.S.tex]; l[#l + 1] = q end
  local ranks
  pcall(function() ranks = require("src.colosseum.plus.zfight.ZBias").ranks(parts) end) -- (a split part keeps its layer)
  local x0, z0 = def.x0 or 0, def.z0 or 0
  sheetOf = sheetOf or M.sheet
  local out, moved = {}, 0
  local E = 1e-4
  for pi, p in ipairs(parts) do
    local cand = p.verts and byTex[p.tex]
    local sname = tostring(p.surface or "")
    if not cand or sname == "wall" or sname == "band" or sname == "trim" or sname:find("rock") or sname:find("rail") or sname:find("curb") then
      out[#out + 1] = p
    else
      local v = p.verts
      local keep, kn = {}, 0
      local into = {} -- [surface] = { v, n }
      for t = 0, #v - 36, 36 do
        local best
        local ux, uy, uz = v[t + 13] - v[t + 1], v[t + 14] - v[t + 2], v[t + 15] - v[t + 3]
        local wx, wy, wz = v[t + 25] - v[t + 1], v[t + 26] - v[t + 2], v[t + 27] - v[t + 3]
        local nx, ny, nz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
        local l = sqrt(nx * nx + ny * ny + nz * nz)
        if l > 1e-9 and abs(ny) / l >= M.NY then
          local cu, cv = (v[t + 4] + v[t + 16] + v[t + 28]) / 3, (v[t + 5] + v[t + 17] + v[t + 29]) / 3
          local area = 1e9
          for _, q in ipairs(cand) do
            local r = q.S.rect
            if cu >= r[1] - E and cu <= r[2] + E and cv >= r[3] - E and cv <= r[4] + E then
              local a = (r[2] - r[1]) * (r[4] - r[3])
              if a < area - 1e-9 then best, area = q, a end
            end
          end
        end
        local done = false
        if best then
          if best.sheet == nil then best.sheet = sheetOf(f, best.S, best.key) or false end
          local sh = best.sheet
          if sh then
            local pl, r = sh.plan, best.S.rect
            local U, V = {}, {}
            if sh.mode == "keep" then
              if not best.mirror then
                local q = {}
                for k = 0, 2 do
                  local o = t + k * 12
                  q[k + 1] = { v[o + 1], v[o + 3], (v[o + 4] - r[1]) / (r[2] - r[1]), (r[4] - v[o + 5]) / (r[4] - r[3]) }
                end
                local ox, oz = M.tileOrigin(q[1], q[2], q[3], pl.tu, pl.tv)
                if ox then
                  local i, j = floor((ox - x0) / pl.tu + 0.5), floor((oz - z0) / pl.tv + 0.5)
                  i, j = i % pl.cu, j % pl.cv
                  for k = 1, 3 do U[k], V[k] = (i + q[k][3]) / pl.cu, (j + q[k][4]) / pl.cv end
                  done = true
                end
              end
            else
              for k = 0, 2 do local o = t + k * 12; U[k + 1], V[k + 1] = (v[o + 1] - x0) / pl.W, (v[o + 3] - z0) / pl.V end
              done = true
            end
            if done then
              local b = into[best]
              if not b then b = { v = {}, n = 0 }; into[best] = b; into[#into + 1] = best end
              local bv, n = b.v, b.n
              local amp = sh.mode == "keep" and M.SHADE_KEEP or M.SHADE
              for k = 0, 2 do
                local o = t + k * 12
                local s, w = M.shade(v[o + 1], v[o + 3])
                local kk = 1 + amp * s
                bv[n + 1], bv[n + 2], bv[n + 3], bv[n + 4], bv[n + 5] = v[o + 1], v[o + 2], v[o + 3], U[k + 1], V[k + 1]
                bv[n + 6] = max(0, min(255, floor(v[o + 6] * kk * (1 + 0.018 * w) + 0.5)))
                bv[n + 7] = max(0, min(255, floor(v[o + 7] * kk + 0.5)))
                bv[n + 8] = max(0, min(255, floor(v[o + 8] * kk * (1 - 0.03 * w) + 0.5)))
                bv[n + 9], bv[n + 10], bv[n + 11], bv[n + 12] = v[o + 9], v[o + 10], v[o + 11], v[o + 12]
                n = n + 12
              end
              b.n = n
              moved = moved + 1
            end
          end
        end
        if not done then for k = 1, 36 do keep[kn + k] = v[t + k] end; kn = kn + 36 end
      end
      if #into == 0 then out[#out + 1] = p
      else
        local rank = p.zRank or (ranks and ranks[pi])
        if kn > 0 then
          local q = {}
          for k, x in pairs(p) do q[k] = x end
          q.verts, q.zRank = keep, rank
          out[#out + 1] = q
        end
        for _, best in ipairs(into) do
          local q = {}
          for k, x in pairs(p) do q[k] = x end
          q.verts, q.zRank, q.tex, q.wrap, q.floorTex = into[best].v, rank, best.sheet.name, 1, best.key
          out[#out + 1] = q
        end
        M.stats.parts = M.stats.parts + 1
      end
    end
  end
  M.stats.tris = M.stats.tris + moved
  M.last = { tris = moved, ms = (((love and love.timer) and love.timer.getTime() or os.clock()) - t0) * 1000, surfaces = surf }
  return out
end

return M
