-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 149: THE HOOKSHOT'S WALL-HIT SOUNDS (R14 = +0x1784).
--
-- Traced: Ancilla1F_Hookshot's turn (0x0811CE24..0x0811CE50, Hook100) with
-- the hook going out (+0xE1F == 0): the speeds negated, then with no hookable
-- bit (+0x1784 & `movs r2, #3` 0x0811CE4A) the wall-hit ancilla (0x080AC1E0,
-- 6) and a sound through the ancilla pan wrapper 0x080C19F8: +0x1784 &
-- `movs r0, #0x30` (0x0811CE98) -> `movs r1, #9` (0x0811CEA2), else `movs
-- r1, #0x71` (0x0811CECE). +0x1784 is what the TileDetect handlers of the
-- hook's two points OR in: the indoor table at the literal of 0x080A04F2
-- and the outdoor one at the literal of 0x080A05EA; e.g. 0x080A07B0 ORs the
-- point's bit (+0x974) and 0x080A0974 the bit << 4.
-- Found: the port turned the hook at a wall silently (r147 / r148 OURS: "the
-- port's tile test has no R14 bits").
-- Now: the import runs every attribute's handler (both tables, point bits 1
-- and 2) in FrontRun and keeps the +0x1784 bits; at a wall turn (Tools.lua's
-- hookWalls) the two points' attributes give R14 and the sound starts at the
-- hook's spot (Pan141).
-- OURS: the wall-hit spark ancilla (0x080AC1E0 type 6) is not drawn.

local bit = require("bit")
local band = bit.band

local M = { NAME = "hook149" }

M.SITES = {
  lit1784 = 0x0811CE7E, mask3 = 0x0811CE4A, mask30 = 0x0811CE98, id9 = 0x0811CEA2, id71 = 0x0811CECE,
  call9 = 0x0811CEA4, call71 = 0x0811CED0, wrap = 0x080C19F8, sparkCall = 0x0811CE92, spark = 0x080AC1E0,
  inLit = 0x080A04F2, owLit = 0x080A05EA, owTest = 0x080A05A8, owAttr = 0x080691D8,
}
local B = 0x03002230

-- one handler (indoor: called directly with the attribute at +0x96C; outdoor: through the outdoor test with the
-- attribute hooked in, as Solid119) with the point bit pb: +0x1784 after
local function runOne(romStr, fn, at, pb, outdoor, S)
  local A = M.SITES
  if not S then S = require("src.zelda.alttp.FrontRun").new(romStr) end
  local r = S.r
  S.w16(B + 0x974, pb)
  S.w16(B + 0x96C, at)
  S.w16(B + 0x1784, 0)
  S.w8(B + 0x1811, 0)
  if outdoor then
    S.hooks[A.owAttr] = function() r[0] = at; r[15] = r[14] - r[14] % 2; return true end
    pcall(S.call, A.owTest + 1, S.steps + 200000)
  else
    pcall(S.call, fn, S.steps + 200000)
  end
  return S.r16(B + 0x1784), S
end
M.runOne = runOne

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
  local S = M.SITES
  local t = {}
  t.id9 = imm8(rom, S.id9, 0xFF00, 0x2100)
  t.id71 = imm8(rom, S.id71, 0xFF00, 0x2100)
  t.metal = imm8(rom, S.mask30, 0xFF00, 0x2000)
  t.hookable = imm8(rom, S.mask3, 0xFF00, 0x2200)
  local inTab, owTab = lit(rom, S.inLit), lit(rom, S.owLit)
  local ok = lit(rom, S.lit1784) == 0x1784 and t.id9 and t.id71 and t.metal and t.hookable
    and blTarget(rom, S.call9) == S.wrap and blTarget(rom, S.call71) == S.wrap and blTarget(rom, S.sparkCall) == S.spark
    and inTab and owTab and inTab >= 0x08000000 and owTab >= 0x08000000 and rom:u16(S.owTest - 0x08000000) == 0xB500
  if ok then
    t.inR14, t.owR14 = {}, {}
    local lowIn, highIn, nOw = 0, 0, 0
    local FR = require("src.zelda.alttp.FrontRun")
    local Si, So = FR.new(rom.data), FR.new(rom.data)
    for at = 0, 255 do
      local fn = rom:u32(inTab - 0x08000000 + at * 4)
      if fn >= 0x08000000 and fn < 0x08400000 then
        local v1, v2 = runOne(rom.data, fn, at, 1, false, Si), runOne(rom.data, fn, at, 2, false, Si)
        if v1 ~= 0 or v2 ~= 0 then t.inR14[at] = { v1, v2 } end
        if band(v1, t.hookable) ~= 0 then lowIn = lowIn + 1 end
        if band(v1, t.metal) ~= 0 then highIn = highIn + 1 end
      end
      local o1, o2 = runOne(rom.data, nil, at, 1, true, So), runOne(rom.data, nil, at, 2, true, So)
      if o1 ~= 0 or o2 ~= 0 then t.owR14[at] = { o1, o2 }; nOw = nOw + 1 end
    end
    -- relations: both classes exist indoors (hookable and the 0x30 class); point 2's bits are point 1's doubled
    ok = lowIn > 0 and highIn > 0
    for _, v in pairs(t.inR14) do if v[2] ~= v[1] * 2 then ok = false end end
    for _, v in pairs(t.owR14) do if v[2] ~= v[1] * 2 then ok = false end end
    t.nIn, t.nOw = lowIn + highIn, nOw
  end
  if check then check(ok == true, "hook149: the hookshot's wall-hit sounds (the +0x1784 literal, masks, ids, pan / spark calls checked; every attribute's TileDetect handler run, both tables)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- R14 for the hook's two points' attributes (indoors or out)
function M.r14(t, ats, indoor)
  local tab = indoor and t.inR14 or t.owR14
  local v = 0
  for i = 1, 2 do
    local e = ats and ats[i] and tab[ats[i]]
    if e then v = bit.bor(v, e[i]) end
  end
  return v
end

-- the sound for a wall turn: nil when the hook grabs (R14 & 3)
function M.sound(t, r14)
  if band(r14, t.hookable) ~= 0 then return nil end
  return band(r14, t.metal) ~= 0 and t.id9 or t.id71
end

function M.install(G)
  if G.hook149Installed then return end
  G.hook149Installed = true
  local up0 = G.update
  function G:update(...)
    local t = not M.disabled and T(self)
    local w0 = self.hookWalls or 0
    local r = up0(self, ...)
    if t and (self.hookWalls or 0) > w0 and self.anc then
      for _, a in ipairs(self.anc) do
        if a.kind == "hook" and a.step == 1 and a.ats56 and not a.hit149 then
          a.hit149 = true
          local r14 = M.r14(t, a.ats56, self.interior ~= nil)
          local id = M.sound(t, r14)
          self.hook149Last = { r14 = r14, id = id, ats = { a.ats56[1], a.ats56[2] } }
          if id then
            local Sfx = require("src.zelda.alttp.Sfx")
            local P = require("src.zelda.alttp.Pan141")
            pcall(Sfx.start, self, id, "hookWall", P.spot(self, a.x, a.y))
            self.hook149Sounds = (self.hook149Sounds or 0) + 1
          end
        end
      end
    end
    return r
  end
end

return M
