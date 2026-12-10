-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 107: THE POLYHEDRAL TRIFORCE (the Triforce room and the staff roll).
--
-- Ending27 / Ending104 drew three flat golden triangles. The GBA keeps the
-- SNES polyhedral thread in software (traced with the r107 kit, py107):
--
--   * THE MODEL. Polyhedral_SetShapePointer 0x081258B8: poly_var1 =
--     (config1 >> 8) * 2 + 0x80 (config1 is 8.8 on the GBA, 0x03002230 +
--     0x1B0A), the model record from kPolyConfigs (`ldr r3, =0x081806A8`,
--     12 bytes: vertex count, face count, vertex / face pointers); model 1 is
--     the Triforce's triangular prism.
--   * THE ROTATION. 0x0812541C: sin / cos of poly_a / poly_b (8.8, the high
--     byte indexes kPolySinCos `ldr r3, =0x081804E8`, cos = +0x40), e0..e3 =
--     products >> 6. 0x081255B0: f0 = z cos_b - x sin_b, f1 = e0 z + cos_a y
--     + e2 x (16 bit), f2 = (e3 z - sin_a y + e1 x) >> 8 + var1; 0x08125904:
--     f0 / f2 and f1 / f2 by SWI 6 (truncated); x = f0 + base_x + 1, y =
--     base_y - f1 (bytes, base 32 / 32).
--   * THE FACES. 0x08125694: a face is drawn when the cross product
--     (0x081259B8) is > 0 (or < 0 reversed when its count has bit 0x80);
--     its colour 0x08125808: ((cross << (config1 >> 13) + 1) & 0xFFFF) >> 8
--     clamped to 1..7; the 4bpp pattern 0x08180628 (colour c = nibble c);
--     the scanline fill (the SNES rule: left / right edges stepped in 8.8
--     from the top vertex, pixels floor(x0)..floor(x1)) into a 64 x 64
--     bitmap shown by two 64 x 32 OBJs at (x - 8, y - 0x30) (0x08126420:
--     `subs r0, #8`, `subs r0, #0x30`; the third triangle h-flipped), OBJ
--     palette 5 = kPolyhedralPalette (`ldr r0, =0x0818072E`).
--   * THE TRIFORCE ROOM (TriforceRoom_HandlePoly, steps via 0x08180958):
--     init config1 0xFFFF, a 0xA000, b 0x6000 (0x08125F14); step 0 config1
--     += -0x248 (literal) down to <= 0x247 (literal 0x02470000) -> 0, step
--     1 / subsub + 1; step 1 a += 0xDB, b += 0x16D, until the text is gone
--     (subsub > 9: step 2, triangle 1's y speed 5); step 2 config1 += 0x100
--     up to 0x8000, then a += 0x1B6, b += 0x2DB until (b - 0xA00) & 0x7F00
--     > 0x5BFF and a - 0xB00 > 0xDBFF: a = b = 0, sound 0x0F, colour 7
--     white for 6 frames (step 3), subsub 11 -- Link walks up only now.
--     The three triangles (InitializeSceneSprite_TriforceRoomTriangle /
--     Intro_SpriteType_B_456, tables 0x08180900..0x08180940): start x / y,
--     speeds, accelerations (every 8th / 4th frame), contracting toward
--     the final x / y, the last y after triforce_ctr 0x1C0 frames.
--   * THE STAFF ROLL (Credits_InitializePolyhedral 0x08126A1C,
--     Credits_AnimateTheTriangles 0x08126CE0): config1 0, subtype 7 at
--     x / y 0x08180944 / 0x0818094A, a += 0x92, b += 0x1B6 a frame; in the
--     dispersal they accelerate apart (0x08180950 / 0x08180953) 80 frames.
--
-- Every number above is read at import (refused -> Ending27's triangles).
-- OURS: the exact GBA fill (0x08125A10) is the SNES rule; the triangle
-- speeds' 4-bit subpixel step is the SNES AnimateSceneSprite_MoveTriangle.

local bit = require("bit")
local band, bor, bxor, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.rshift, bit.lshift

local M = { NAME = "poly107" }

M.POOL = {   -- literal pool address -> the table it must hold
  sincos = { 0x081254C0, 0x081804E8 }, configs = { 0x081258F8, 0x081806A8 }, pattern = { 0x08125E9C, 0x08180628 },
  pal = { 0x08127194, 0x0818072E }, steps = { 0x08126C44, 0x08180958 },
  triX = { 0x0812672C, 0x08180900 }, triY = { 0x08126730, 0x08180906 }, triXv = { 0x08126734, 0x0818090C },
  triYv = { 0x08126738, 0x0818090F }, triXa = { 0x081267A0, 0x08180928 }, triYa = { 0x081267A4, 0x0818092B },
  triXf = { 0x08126824, 0x08180934 }, triYf = { 0x0812687C, 0x08180937 }, triYf2 = { 0x08127160, 0x08180940 },
  crX = { 0x08126914, 0x08180944 }, crY = { 0x08126918, 0x0818094A }, crXa = { 0x081269B4, 0x08180950 },
  crYa = { 0x081269B8, 0x08180953 },
  zoomStep = { 0x08126AB0 }, zoomEnd = { 0x08126AB4 }, s1b = { 0x08126B08 }, s2b = { 0x08126BF0 },
  s2bOff = { 0x08126BA4 }, s2bMin = { 0x08126BA8 }, s2aOff = { 0x08126BB0 }, s2aMin = { 0x08126BB4 },
}
M.IMM = {   -- Thumb immediates: { address, opcode high bits, register }
  s1a = { 0x08126AF0, 0x3000, 0 },        -- adds r0, #0xdb (step 1: a)
  s1sub = { 0x08126ACA, 0x2800, 0 },      -- cmp r0, #9 (the subsub test)
  s1yv = { 0x08126AD8, 0x2000, 1 },       -- movs r1, #5 (triangle 1's y speed)
  s2a = { 0x08126BDA, 0x2000, 2 },        -- movs r2, #0xdb (<< 1: step 2's a)
  s2cfg = { 0x08126B2C, 0x2000, 1 },      -- movs r1, #0x80 (<< 1: config1 + 0x100)
  sound = { 0x08126B80, 0x2000, 0 },      -- movs r0, #0xf (the sound)
  flash = { 0x08126B9A, 0x2000, 0 },      -- movs r0, #6 (colour 7 white for 6 frames)
  crB = { 0x08126D06, 0x2000, 6 },        -- movs r6, #0xdb (<< 1: the roll's b)
  crA = { 0x08126D18, 0x3000, 0 },        -- adds r0, #0x92 (the roll's a)
  oamX = { 0x08126484, 0x3800, 0 },       -- subs r0, #8
  oamY = { 0x081264A8, 0x3800, 0 },       -- subs r0, #0x30
}

local function off(a) return a - 0x08000000 end
local function imm(rom, spec)
  local h = rom:u16(off(spec[1]))
  if band(h, 0xF800) ~= spec[2] or band(rshift(h, 8), 7) ~= spec[3] then return nil end
  return band(h, 0xFF)
end
M.imm = imm
local function s8(v) v = band(v, 0xFF) return v >= 128 and v - 256 or v end
local function s16(v) v = band(v, 0xFFFF) return v >= 32768 and v - 65536 or v end
M.s8, M.s16 = s8, s16

function M.extract(rom, R, check)
  if not rom then return {} end
  local P = {}
  local ok = true
  for k, p in pairs(M.POOL) do
    local v = rom:u32(off(p[1]))
    if p[2] and v ~= p[2] then ok = false end
    P[k] = v
  end
  local I = {}
  for k, spec in pairs(M.IMM) do
    I[k] = imm(rom, spec)
    if not I[k] then ok = false end
  end
  local t
  if ok then
    t = { imm = I, zoomStep = s16(P.zoomStep), zoomEnd = rshift(P.zoomEnd, 16), s1b = P.s1b, s2b = P.s2b,
          s2bOff = band(P.s2bOff, 0xFFFF), s2bMin = P.s2bMin, s2aOff = P.s2aOff - 0x100000000, s2aMin = P.s2aMin }
    t.sincos = {}
    for i = 0, 319 do t.sincos[i] = rom:s8(off(P.sincos) + i) end
    t.models = {}
    for m = 0, 1 do
      local o = off(P.configs) + m * 12
      local nv, nf = rom:u8(o), rom:u8(o + 1)
      local vp, fp = rom:u32(o + 4), rom:u32(o + 8)
      local md = { vtx = {}, faces = {} }
      for i = 0, nv - 1 do md.vtx[i] = { rom:s8(off(vp) + i * 3), rom:s8(off(vp) + i * 3 + 1), rom:s8(off(vp) + i * 3 + 2) } end
      local q = off(fp)
      for _ = 1, nf do
        local c = rom:u8(q)
        local f = { n = band(c, 0x7F), two = band(c, 0x80) ~= 0, v = {} }
        for j = 1, f.n do f.v[j] = rom:u8(q + j) end
        f.cfg = rom:u8(q + f.n + 1)
        md.faces[#md.faces + 1] = f
        q = q + f.n + 2
      end
      t.models[m] = md
    end
    -- the colour patterns must be colour c in every nibble (the 4bpp raster)
    for c = 0, 7 do if rom:u32(off(P.pattern) + c * 4) ~= c * 0x11111111 then ok = false end end
    t.pal = rom:bytesU16(off(P.pal), 8)
    local function u16s(a, n) local r = {} for i = 0, n - 1 do r[i] = rom:u16(off(a) + i * 2) end return r end
    local function s8s(a, n) local r = {} for i = 0, n - 1 do r[i] = rom:s8(off(a) + i) end return r end
    local function u8s(a, n) local r = {} for i = 0, n - 1 do r[i] = rom:u8(off(a) + i) end return r end
    t.tri = { x = u16s(P.triX, 3), y = u16s(P.triY, 3), xv = s8s(P.triXv, 3), yv = s8s(P.triYv, 3),
              xa = s8s(P.triXa, 3), ya = s8s(P.triYa, 3), xf = u8s(P.triXf, 3), yf = u8s(P.triYf, 3), yf2 = u8s(P.triYf2, 3) }
    t.cr = { x = u16s(P.crX, 3), y = u16s(P.crY, 3), xa = s8s(P.crXa, 3), ya = s8s(P.crYa, 3) }
    local m1 = t.models[1]
    ok = ok and #t.models[0].faces == 8 and m1 and #m1.faces == 5 and m1.vtx[5] ~= nil
         and t.sincos[64] == 64 and t.sincos[0] == 0 and t.zoomEnd > 0 and t.zoomStep < 0
         and rom:u32(off(P.steps)) == 0x08126A71
  end
  check(ok, "poly107: the polyhedral thread (sin table, models, colours, the Triforce room's steps / triangles)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.models and t
end
M.T = T

-- ------------------------------------------------------------ the raster
-- the projected vertices of a model at (a, b, config1) -> xs, ys (bytes)
function M.project(t, model, a, b, cfg)
  local sc = t.sincos
  local ah, bh = band(rshift(a, 8), 0xFF), band(rshift(b, 8), 0xFF)
  local sa, ca, sb, cb = sc[ah], sc[ah + 64], sc[bh], sc[bh + 64]
  local e0 = math.floor(sa * sb / 64)
  local e1 = math.floor(ca * cb / 64)
  local e2 = math.floor(sa * cb / 64)
  local e3 = math.floor(ca * sb / 64)
  local var1 = band(rshift(cfg, 8), 0xFF) * 2 + 0x80
  local md = t.models[model]
  local xs, ys = {}, {}
  for i, v in pairs(md.vtx) do
    local z, y, x = v[1], v[2], v[3]
    local f0 = s16(z * cb - x * sb)
    local f1 = s16(e0 * z + ca * y + e2 * x)
    local f2 = s16(math.floor((e3 * z - sa * y + e1 * x) / 256) + var1)
    local q0, q1 = 0, 0
    if f2 ~= 0 then
      q0 = f0 / f2; q0 = q0 >= 0 and math.floor(q0) or math.ceil(q0)
      q1 = f1 / f2; q1 = q1 >= 0 and math.floor(q1) or math.ceil(q1)
    end
    xs[i] = band(q0 + 32 + 1, 0xFF)
    ys[i] = band(32 - q1, 0xFF)
  end
  return xs, ys
end

local function colourOf(cross, cfg, model)
  local t = model ~= 0 and rshift(band(cfg, 0xFFFF), 13) or 0
  local c = rshift(band(lshift(band(cross, 0xFFFF), t + 1), 0xFFFF), 8)
  if c == 0 then return 1 end
  return c > 7 and 7 or c
end
M.colourOf = colourOf

-- fill one face (pts = { x1, y1, x2, y2, ... } bytes) into buf[y * 64 + x]
local function fillFace(buf, pts, col)
  local n = #pts / 2
  if n < 3 then return end
  local P = { [0] = n * 2 }
  for i = 1, #pts do P[i] = pts[i] end
  local minIdx, minY = P[0], P[P[0]]
  local m = P[0] - 2
  while m > 0 do
    if P[m] < minY then minY, minIdx = P[m], m end
    m = m - 2
  end
  local s = { i0 = minIdx, i1 = minIdx, steps = rshift(P[0], 1), y0 = minY, y1 = minY,
              x0 = P[minIdx - 1], x1 = P[minIdx - 1] }
  local function setLeft()
    while true do
      s.steps = s.steps - 1
      if s.steps < 0 then return true end
      local i = s.i0 - 2
      if i == 0 then i = P[0] end
      if P[i] < s.y0 then return true end
      if P[i] ~= s.y0 then
        s.t0, s.xt0, s.i0 = P[i], P[i - 1], i
        local d = s.xt0 - s.x0
        local q = math.floor(lshift(band(math.abs(d), 0xFF), 8) / band(s.t0 - s.y0, 0xFF))
        s.f0 = bor(lshift(s.x0, 8), 0x80)
        s.st0 = d < 0 and -q or q
        return false
      end
      s.x0, s.i0 = P[i - 1], i
    end
  end
  local function setRight()
    while true do
      s.steps = s.steps - 1
      if s.steps < 0 then return true end
      local i = s.i1
      if i == P[0] then i = 0 end
      i = i + 2
      if P[i] < s.y1 then return true end
      if P[i] ~= s.y1 then
        s.t1, s.xt1, s.i1 = P[i], P[i - 1], i
        local d = s.xt1 - s.x1
        local q = math.floor(lshift(band(math.abs(d), 0xFF), 8) / band(s.t1 - s.y1, 0xFF))
        s.f1 = bor(lshift(s.x1, 8), 0x80)
        s.st1 = d < 0 and -q or q
        return false
      end
      s.x1, s.i1 = P[i - 1], i
    end
  end
  if setLeft() or setRight() then return end
  local y = minY
  for _ = 1, 256 do
    local xa, xb = rshift(s.f0, 8), rshift(s.f1, 8)
    if y >= 0 and y < 64 and xb >= xa then
      for x = math.max(0, xa), math.min(63, xb) do buf[y * 64 + x] = col end
    end
    y = y + 1
    if s.y0 == s.t0 then
      s.x0 = s.xt0
      if setLeft() then return end
    end
    s.y0 = s.y0 + 1
    if s.y1 == s.t1 then
      s.x1 = s.xt1
      if setRight() then return end
    end
    s.y1 = s.y1 + 1
    s.f0 = s.f0 + s.st0
    s.f1 = s.f1 + s.st1
  end
end
M.fillFace = fillFace

-- the 64 x 64 bitmap (colour indices 0..7) of a model
function M.raster(t, model, a, b, cfg)
  local xs, ys = M.project(t, model, a, b, cfg)
  local buf = {}
  for _, f in ipairs(t.models[model].faces) do
    local pts = {}
    for j = 1, f.n do pts[#pts + 1] = xs[f.v[j]] or 0; pts[#pts + 1] = ys[f.v[j]] or 0 end
    if #pts >= 6 then
      local cross = (pts[3] - pts[1]) * (pts[6] - pts[4]) - (pts[5] - pts[3]) * (pts[4] - pts[2])
      if cross > 0 then
        fillFace(buf, pts, colourOf(cross, cfg, model))
      elseif cross < 0 and f.two then
        local rv = {}
        for j = f.n, 1, -1 do rv[#rv + 1] = pts[j * 2 - 1]; rv[#rv + 1] = pts[j * 2] end
        fillFace(buf, rv, colourOf(-cross, cfg, model))
      end
    end
  end
  return buf
end

-- ------------------------------------------------------------ the triangles
local function moveTri(s)
  -- AnimateSceneSprite_MoveTriangle: 8.8 positions, the speed << 4
  if s.xv ~= 0 then s.x = s.x + s8(s.xv) * 16 end
  if s.yv ~= 0 then s.y = s.y + s8(s.yv) * 16 end
end
local function contract(s, xf, yf)
  local function v(cur, pos, fin)
    local nv = band(cur + (band(rshift(pos, 8), 0xFF) <= fin and 1 or -1), 0xFF)
    if nv == 0x11 then nv = 0x10 elseif nv == 0xEF then nv = 0xF0 end
    return nv
  end
  s.xv = v(s.xv, s.x, xf)
  s.yv = v(s.yv, s.y, yf)
end

function M.startRoom(game)
  local t = T(game)
  if not t then return nil end
  local p = { kind = "room", cfg = 0xFFFF, a = 0xA000, b = 0x6000, step = 0, subsub = 8, frame = 0,
              ctr = 0, timer = 0, flash = false, tri = {} }
  for k = 0, 2 do
    p.tri[k] = { x = t.tri.x[k] * 256, y = t.tri.y[k] * 256, xv = band(t.tri.xv[k], 0xFF), yv = band(t.tri.yv[k], 0xFF) }
  end
  game.poly107 = p
  game.poly107Starts = (game.poly107Starts or 0) + 1
  return p
end

function M.startRoll(game)
  local t = T(game)
  if not t then return nil end
  local p = { kind = "roll", cfg = 0, a = 0xA000, b = 0x6000, frame = 0, tri = {} }
  for k = 0, 2 do p.tri[k] = { x = t.cr.x[k] * 256, y = t.cr.y[k] * 256, xv = 0, yv = 0, st = 0 } end
  game.poly107 = p
  return p
end

-- one frame of TriforceRoom_HandlePoly + the three triangles
function M.roomFrame(game, p)
  local t = T(game)
  local I = t.imm
  local textUp = game.textBox ~= nil
  local sub0 = p.subsub
  if p.step == 0 then
    p.cfg = band(p.cfg + t.zoomStep, 0xFFFF)
    if p.cfg <= t.zoomEnd then p.cfg = 0; p.step = 1; p.subsub = p.subsub + 1 end
  end
  if p.step == 1 then
    if p.subsub > I.s1sub then p.step = 2; p.tri[1].yv = I.s1yv end
    p.b = band(p.b + t.s1b, 0xFFFF); p.a = band(p.a + I.s1a, 0xFFFF)
  elseif p.step == 2 then
    p.ctr = 0x1C0
    if p.cfg < 0x8000 then
      p.cfg = p.cfg + I.s2cfg * 2
      p.b = band(p.b + t.s2b, 0xFFFF); p.a = band(p.a + I.s2a * 2, 0xFFFF)
    elseif band(p.b + t.s2bOff, 0x7F00) > t.s2bMin and p.a + t.s2aOff > t.s2aMin then
      p.a, p.b = 0, 0
      p.subsub = p.subsub + 1
      p.step = 3
      p.flash, p.timer = true, I.flash
      local ok, S = pcall(require, "src.zelda.alttp.Sfx")
      if ok and S.start then pcall(S.start, game, I.sound, "poly107") end
      game.poly107Aligned = (game.poly107Aligned or 0) + 1
    else
      p.b = band(p.b + t.s2b, 0xFFFF); p.a = band(p.a + I.s2a * 2, 0xFFFF)
    end
  elseif p.step == 3 then
    p.timer = p.timer - 1
    if p.timer <= 0 then p.flash = false; p.step = 4 end
  end
  -- Intro_SpriteType_B_456 for the three triangles
  for k = 0, 2 do
    local s = p.tri[k]
    moveTri(s)
    if p.step == 0 then
      if band(p.frame, 7) == 0 then s.xv = band(s.xv + t.tri.xa[k], 0xFF) end
      if band(p.frame, 3) == 0 then s.yv = band(s.yv + t.tri.ya[k], 0xFF) end
    elseif p.step == 1 then
      s.xv, s.yv = 0, 0
    elseif p.step == 2 then
      if band(p.frame, 3) == 0 then contract(s, t.tri.xf[k], t.tri.yf[k]) end
      if t.tri.xf[k] == band(rshift(s.x, 8), 0xFF) then s.xv = 0 end
      if t.tri.yf[k] == band(rshift(s.y, 8), 0xFF) then s.yv = 0 end
    else
      if p.ctr == 0 then s.y = t.tri.yf2[k] * 256 + band(s.y, 0xFF) else p.ctr = p.ctr - 1 end
    end
  end
  -- Module19 case 9: the text rendered; once it is gone, subsub 10 (seen by step 1 next frame)
  if sub0 == 9 and p.subsub == 9 and not textUp then p.subsub = 10 end
  p.frame = p.frame + 1
end

-- one frame of Credits_AnimateTheTriangles (+ the dispersal's push)
function M.rollFrame(game, p, disperse)
  local t = T(game)
  p.b = band(p.b + t.imm.crB * 2, 0xFFFF)
  p.a = band(p.a + t.imm.crA, 0xFFFF)
  for k = 0, 2 do
    local s = p.tri[k]
    moveTri(s)
    if disperse and s.st ~= 80 then
      s.st = s.st + 1
      s.xv = band(s.xv + t.cr.xa[k], 0xFF)
      s.yv = band(s.yv + t.cr.ya[k], 0xFF)
    end
  end
  p.frame = p.frame + 1
end

-- ------------------------------------------------------------ drawing
local function rgb(c) return band(c, 31) / 31, band(rshift(c, 5), 31) / 31, band(rshift(c, 10), 31) / 31 end
function M.image(t, p)
  local key = p.a .. ":" .. p.b .. ":" .. p.cfg .. ":" .. tostring(p.flash)
  if p.imKey == key and p.im then return p.im end
  local buf = M.raster(t, 1, p.a, p.b, p.cfg)
  local img = p.imgData or love.image.newImageData(64, 64)
  p.imgData = img
  img:mapPixel(function() return 0, 0, 0, 0 end)
  for i, c in pairs(buf) do
    if c and c ~= 0 then
      local col = t.pal[c + 1] or 0
      if c == 7 and p.flash then col = 0x7FFF end
      local r, g, b = rgb(col)
      img:setPixel(i % 64, math.floor(i / 64), r, g, b, 1)
    end
  end
  if p.im then p.im:replacePixels(img) else
    p.im = love.graphics.newImage(img)
    p.im:setFilter("nearest", "nearest")
  end
  p.imKey = key
  return p.im
end

-- the three triangles on screen (the GBA's OBJ offsets)
function M.draw(game, p)
  local t = T(game)
  if not (t and p and love and love.graphics) then return false end
  local ok, im = pcall(M.image, t, p)
  if not ok or not im then return false end
  local lg = love.graphics
  lg.setColor(1, 1, 1, 1)
  for k = 0, 2 do
    local s = p.tri[k]
    local x = band(rshift(s.x, 8), 0xFFFF) - t.imm.oamX
    local y = band(rshift(s.y, 8), 0xFFFF) - t.imm.oamY
    if x >= 0x8000 then x = x - 0x10000 end
    if y >= 0x8000 then y = y - 0x10000 end
    if k == 2 then lg.draw(im, x + 64, y, 0, -1, 1) else lg.draw(im, x, y) end
  end
  game.poly107Draws = (game.poly107Draws or 0) + 1
  return true
end

-- ------------------------------------------------------------ install
M.ROOM = { approach = true, hold = true, white = true }
M.ROLL = { brighten = true, roll = true, stop = true, disperse = true }

function M.install(G)
  if G.poly107Installed then return end
  G.poly107Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.endingUpdate
  if up0 then
    function E.endingUpdate(game, ...)
      local e = game.ending27
      local t = not M.disabled and e and T(game)
      local p = game.poly107
      -- TriforceRoom_LinkApproachTriforce waits for the triangles (subsub 11)
      if t and p and p.kind == "room" and e.phase == "approach" and not game.textBox and p.subsub < 11 then
        game.frame = (game.frame or 0) + 1
        e.t = e.t + 1
        M.roomFrame(game, p)
        return
      end
      local r = up0(game, ...)
      e = game.ending27
      if not (t and e) then return r end
      if e.phase == "walkin" and e.t == 0 then
        -- the room's view: the GBA shows the SNES picture shifted by the triangles' own OBJ offsets
        -- (x - 8, y - 0x30): Link (120, 236) walks in from under the screen and stops under the Triforce
        game.cam = { x = t.imm.oamX, y = t.imm.oamY }
      end
      if M.ROOM[e.phase or ""] and e.scene == nil then
        p = game.poly107
        if not (p and p.kind == "room") then p = M.startRoom(game) end
        if p then M.roomFrame(game, p) end
      elseif M.ROLL[e.phase or ""] then
        p = game.poly107
        if not (p and p.kind == "roll") then p = M.startRoll(game) end
        if p then M.rollFrame(game, p, e.phase == "disperse") end
      elseif e.phase == "scene" or e.phase == "theend" or e.phase == "hang" then
        game.poly107 = nil
      end
      return r
    end
  end
  -- Ending27 / Ending104 ask E.polyDraw before their flat triangles
  E.polyDraw = function(game, where)
    if M.disabled or not T(game) then return false end
    local p = game.poly107
    if not p then return false end
    if where == "room" and p.kind ~= "room" then return false end
    if where == "roll" and p.kind ~= "roll" then return false end
    return M.draw(game, p)
  end
end

return M
