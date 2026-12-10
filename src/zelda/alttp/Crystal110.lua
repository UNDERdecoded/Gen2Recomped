-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 110: THE CRYSTAL MAIDEN'S POLYHEDRAL CRYSTAL.
--
-- Ending27 drew the maiden's crystal as an outline and ran state 2 with the
-- SNES numbers. The GBA (traced with the r110 kit):
--
--   * CrystalCutscene_Initialize (0x081271C8) ends in the polyhedral setup
--     0x081272B0: config1 (+0x1B0A, 8.8) = 0x9C00 (`movs r0, #0x9c; lsls #8`),
--     the model (+0x1B0C) = 0 (`movs r4, #0`: Poly107's model 0, the
--     octahedron), a (+0x1B0E) = 0x1000 (`movs r0, #0x80; lsls #5`), the
--     base x / y = 0x20; the crystal's colours kCrystalMaiden_Pal (`ldr r1,
--     =0x0818096C`, 8 words) go to BG row 7; the blend (BLDCNT `=0x3048`:
--     BG3 first target, OBJ / backdrop second -- the crystal lies over the
--     maiden), coefficients 0x0F / 0x0F (0x081271EA).
--   * Sprite_AB_CrystalMaiden (0x080FD6FC) runs the polyhedral thread
--     (0x08125874) every frame, then CrystalMaiden_RunCutscene (0x080FDA84):
--     b (+0x1B10) += 0xC0 (`adds r0, #0xc0`) and the state (table
--     0x0817A9C8). State 2 (0x080FD7BC): while config1 > 0x5FF (`ldr r0,
--     =0x5FF`) config1 -= 0x60 (`subs r0, #0x60`), the sparkles while config1
--     >= 0x4000 (`ldr r1, =0x3FFF0000`); then config1 = 0, state 3.
--   * The faces: Poly107's raster (shade without the config shift: model 0,
--     0x08125808), drawn with kCrystalMaiden_Pal.
--
-- Every number is read at import ({} -> Ending27's outline and SNES steps).
-- OURS: the crystal BG's place (kCrystal_Tab0's map word, BG3's scroll) is
-- not traced: the 64 x 64 bitmap is centred on the maiden (its model centre
-- (33, 32) on her x + 8, y + 8); the 15 / 15 blend is drawn as an add of
-- 15/16 of the crystal; the sparkles are still only counted.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "crystal110" }

M.CODE = {
  init = 0x081272B0,
  cfgLit = { 0x081272B4, 0x1B0A }, cfg = 0x081272BA, cfgShift = 0x081272BC,   -- movs r0, #0x9c; lsls r0, r0, #8
  model = 0x081272B8,                                                          -- movs r4, #0 (-> +0x1B0C)
  modelLit = { 0x081272EA, 0x1B0C },
  aImm = 0x081272F4, aShift = 0x081272F6,                                      -- movs r0, #0x80; lsls r0, r0, #5
  base = 0x081272DA,                                                           -- movs r1, #0x20
  palLit = { 0x0812722E, 0x0818096C },
  blendLit = { 0x081271DA, 0x3048 }, coef = 0x081271EA,                        -- movs r1, #0xf
  initCall = { 0x0812726A, 0x081272B0 },
  run = { 0x080FDA98, 0x1B10 }, bStep = 0x080FDA9E,                            -- adds r0, #0xc0
  st2 = 0x080FD7BC, st2Lit = { 0x080FD7C4, 0x1B0A }, minLit = 0x080FD7CA,    -- ldr r0, =0x5FF
  step = 0x080FD7D2,                                                           -- subs r0, #0x60
  sparkLit = 0x080FD7D8,                                                       -- ldr r1, =0x3FFF0000
  stTable = { 0x0817A9C8, 2 },
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end
local function lslImm(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0 then return nil end
  return rshift(band(h, 0x07C0), 6)
end
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = ldrLit(rom, C.cfgLit[1]) == C.cfgLit[2] and ldrLit(rom, C.modelLit[1]) == C.modelLit[2]
             and ldrLit(rom, C.palLit[1]) == C.palLit[2] and ldrLit(rom, C.blendLit[1]) == C.blendLit[2]
             and blTarget(rom, C.initCall[1]) == C.initCall[2] and ldrLit(rom, C.run[1]) == C.run[2]
             and ldrLit(rom, C.st2Lit[1]) == C.st2Lit[2]
             and rom:u32(off(C.stTable[1]) + C.stTable[2] * 4) == C.st2 + 1
  local c, cs = imm(rom, C.cfg, 0x2000), lslImm(rom, C.cfgShift)
  local a, as = imm(rom, C.aImm, 0x2000), lslImm(rom, C.aShift)
  t.model = imm(rom, C.model, 0x2000)
  t.base = imm(rom, C.base, 0x2000)
  t.coef = imm(rom, C.coef, 0x2000)
  t.bStep = imm(rom, C.bStep, 0x3000)
  t.step = imm(rom, C.step, 0x3800)
  t.min = ldrLit(rom, C.minLit)
  local sp = ldrLit(rom, C.sparkLit)
  ok = ok and c and cs and a and as and t.model and t.base and t.coef and t.bStep and t.step and t.min and sp and true or false
  if ok then
    t.cfg0 = c * 2 ^ cs
    t.a0 = a * 2 ^ as
    t.spark = rshift(sp, 16) + 1
    local p = off(C.palLit[2])
    t.pal = {}
    for i = 0, 7 do t.pal[i] = rom:u16(p + i * 2) end
    ok = t.cfg0 > t.min and t.step > 0 and t.spark > t.min and t.spark < t.cfg0
  end
  check(ok, "crystal110: the crystal maiden's polyhedral setup, rotation, zoom and colours")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.pal and t
end
M.T = T

-- CrystalMaiden_RunCutscene's poly part for one frame; true = state 2 handled here
function M.frame(game, a)
  local t = T(game)
  if not t or M.disabled then return false end
  if not a.cfg110 then a.cfg110, a.a110, a.b110 = t.cfg0, t.a0, 0 end
  a.b110 = band(a.b110 + t.bStep, 0xFFFF)
  if a.ai ~= 2 then return false end
  if a.cfg110 <= t.min then
    a.cfg110, a.poly, a.ai = 0, 0, 3
  else
    a.cfg110 = a.cfg110 - t.step
    if a.cfg110 >= t.spark then game.maidenSparkles = (game.maidenSparkles or 0) + 1 end
    a.poly = math.floor(a.cfg110 / 256)
  end
  a.E = (a.E or 0) + 1
  return true
end

local function rgb(c) return band(c, 31) / 31, band(rshift(c, 5), 31) / 31, band(rshift(c, 10), 31) / 31 end
function M.image(game, a)
  local t = T(game)
  local P = require("src.zelda.alttp.Poly107")
  local pt = P.T(game)
  if not (t and pt and pt.models[t.model]) then return nil end
  local key = a.a110 .. ":" .. a.b110 .. ":" .. a.cfg110
  local st = game.crystal110img
  if st and st.key == key then return st.im end
  st = st or {}
  local buf = P.raster(pt, t.model, a.a110, a.b110, a.cfg110)
  local img = st.data or love.image.newImageData(64, 64)
  st.data = img
  img:mapPixel(function() return 0, 0, 0, 0 end)
  for i, c in pairs(buf) do
    if c and c ~= 0 then
      local r, g, b = rgb(t.pal[c] or 0)
      img:setPixel(i % 64, math.floor(i / 64), r, g, b, 1)
    end
  end
  if st.im then st.im:replacePixels(img) else
    st.im = love.graphics.newImage(img)
    st.im:setFilter("nearest", "nearest")
  end
  st.key = key
  game.crystal110img = st
  return st.im
end

-- Ending27's draw hook: "pre" (before the maiden) skips the outline, "post" lays the crystal over her
function M.draw(game, a, sx, sy, when)
  local t = T(game)
  if not t or M.disabled or not a.cfg110 then return false end
  if when ~= "post" then return true end
  local ok, im = pcall(M.image, game, a)
  if not (ok and im) then return true end
  local lg = love.graphics
  local bm, am = lg.getBlendMode()
  lg.setBlendMode("add")
  local k = t.coef / 16
  lg.setColor(k, k, k, 1)
  lg.draw(im, sx + 8 - (t.base + 1), sy + 8 - t.base)
  lg.setColor(1, 1, 1, 1)
  lg.setBlendMode(bm, am)
  game.crystal110Draws = (game.crystal110Draws or 0) + 1
  return true
end

function M.install(G)
  if G.crystal110Installed then return end
  G.crystal110Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.update
  function E.update(self, a, lk)
    if a.type == E.MAIDEN and self.game and M.frame(self.game, a) then return end
    return up0(self, a, lk)
  end
  E.crystalDraw = M.draw
end

return M
