-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 135: THE SPIRAL STAIRS' TRANSITION (dungeon submodule 0x0F) FRAME BY FRAME.
--
-- The stair test 0x08084A40 (attributes 0x26 / 0x38 / 0x39 / 0x5E / 0x5F with
-- a 0x30 + n tile one row off) keeps that second tile in +0xB0A (`strh`
-- 0x08084AD0) and for 0x5E / 0x5F sets the submodule `movs r4, #n`
-- (0x08084C5E) with the step index +0x9E8 cleared. The dungeon dispatch's table
-- (the literal of 0x08070758) gives that submodule 0x08071178: every frame it
-- moves Link on the stairs (0x0809DDF4) and runs one step from the table at
-- the literal of 0x0807118E (20 steps, by +0x9E8):
--    0      one frame
--    1      the countdown +0xB0C = `movs r0, #n` 0x0806E194 when +0xB0A & 4,
--           else 0x0806E1BC; ResetTransitionProps (0x0806D93C: the filter's
--           counter +0xCF8 and direction +0xCFA cleared, its end +0xCFC =
--           `movs r0, #n` 0x0806D958)
--    2      while the countdown is at most `cmp r0, #n` (0x0806E1E2) the
--           palette filter 0x08130FF8 runs, twice while +0xCF8 is not 0; the
--           countdown goes down to 0; the filter's end (+0xCF8 reaching
--           +0xCFC) flips the direction and advances the step
--    3-5    one frame each
--    6      the room load (0x08070A24 -> 0x0806C620: +0xCF8 = `movs r0, #n`
--           0x0806C68A, +0xCFC 0, +0xCFA the other direction)
--    7-10   one frame each (7 puts Link in the new room)
--    11-14  one filter step and one frame each
--    15     the filter twice a frame until it ends
--    16     the walk-out countdown `movs r0, #n` 0x08071108
--    17     counts it down; at 0 the second count `movs r0, #n` 0x0806E43A
--           when +0xB0A & 4, else 0x0806E44C
--    18     counts that down
--    19     one frame, the submodule ends
-- The table is checked at import: 20 Thumb routines, and each read site
-- inside the step it belongs to.
-- The filter (the second direction counts +0xCF8 down from the load's value to
-- +0xCFC) darkens the palettes by +0xCF8 out of the end value.
--
-- Found: the port loaded the destination at once and gave Link back control
-- the next frame, so holding up / down on Agahnim's Tower C0's stair went
-- C0 -> D0 -> C0 every 13 frames. Now the stair starts this module: Link and
-- the room are held, the screen darkens over the filter's steps, the room
-- loads at step 6 (the port's own load and landing) and lightens, and Link
-- is free again after step 19 -- 206 / 210 frames a stair.
--
-- OURS: Link's own steps on the stairs (0x0809DDF4 / 0x0809E034) are not
-- followed (he stands, then stands at the port's landing); the filter's
-- per-colour bit steps are drawn as a black veil of +0xCF8 / end over the
-- whole screen, the HUD included.

local bit = require("bit")
local band = bit.band

local M = { NAME = "stair135" }

M.SITES = {
  b0aStore = 0x08084AD0, subMovs = 0x08084C5E,
  dispLit = 0x08070758, tabLit = 0x0807118E,
  cdBit = 0x0806E194, cdOther = 0x0806E1BC, filtCmp = 0x0806E1E2,
  endMovs = 0x0806D958, loadMovs = 0x0806C68A,
  walkMovs = 0x08071108, walkBit = 0x0806E43A, walkOther = 0x0806E44C,
}
-- the steps whose sites are read: each site lies inside that step's routine
-- (the routine starts at most WITHIN bytes before it)
M.SITE_STEP = { { "cdBit", 1 }, { "cdOther", 1 }, { "filtCmp", 2 }, { "walkMovs", 16 }, { "walkBit", 17 }, { "walkOther", 17 } }
M.WITHIN, M.NSTEPS = 0x80, 20
M.DISPATCH = 0x08071178
M.LOAD_STEP, M.LAST_STEP = 6, 19

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, mask, op)
  local h = rom:u16(off(a))
  if band(h, mask) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local MOVS, CMP = 0x2000, 0x2800

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local ok, t = true, {}
  local function need(v) if v == nil then ok = false end return v end
  -- the submodule number and the dispatch's entry for it
  t.sub = need(imm8(rom, S.subMovs, 0xF800, MOVS))
  local disp = need(lit(rom, S.dispLit))
  if ok and disp then ok = band(rom:u32(off(disp) + t.sub * 4), 0xFFFFFFFE) == M.DISPATCH end
  -- the step table: NSTEPS Thumb routine pointers, then none; the read sites
  -- inside the steps named in SITE_STEP
  local tab = ok and need(lit(rom, S.tabLit))
  if ok and tab then
    local ent = {}
    for i = 0, M.NSTEPS do ent[i] = rom:u32(off(tab) + i * 4) end
    for i = 0, M.NSTEPS - 1 do
      if band(ent[i], 1) ~= 1 or ent[i] < 0x08000000 or ent[i] >= 0x08200000 then ok = false end
    end
    if ent[M.NSTEPS] >= 0x08000000 and ent[M.NSTEPS] < 0x08200000 then ok = false end
    for _, ss in ipairs(M.SITE_STEP) do
      local a, e = S[ss[1]], band(ent[ss[2]] or 0, 0xFFFFFFFE)
      if not (a and a >= e and a < e + M.WITHIN) then ok = false end
    end
  end
  -- the counts
  t.cdBit = need(imm8(rom, S.cdBit, 0xF800, MOVS))
  t.cdOther = need(imm8(rom, S.cdOther, 0xF800, MOVS))
  t.filtAt = need(imm8(rom, S.filtCmp, 0xFF00, CMP))
  t.filtEnd = need(imm8(rom, S.endMovs, 0xF800, MOVS))
  t.loadLevel = need(imm8(rom, S.loadMovs, 0xF800, MOVS))
  t.walk = need(imm8(rom, S.walkMovs, 0xF800, MOVS))
  t.walkBit = need(imm8(rom, S.walkBit, 0xF800, MOVS))
  t.walkOther = need(imm8(rom, S.walkOther, 0xF800, MOVS))
  ok = ok and (t.filtEnd or 0) > 0 and (t.loadLevel or 0) > 0 and (t.walk or 0) > 0
  if not ok then if check then check(false, "stair135: the spiral stairs' submodule") end return {} end
  if check then check(true, "stair135: the spiral stairs' submodule") end
  t.ok = true
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T
function M.on(game) return not M.disabled and T(game) ~= nil end

-- the palette filter 0x08130FF8: one call
local function filter(st)
  if st.cfa == 0 then
    st.cf8 = st.cf8 + 1
    if st.cf8 == st.cfc then st.cfa = 2; st.cf8 = 0; st.s = st.s + 1 end
  else
    if st.cf8 == st.cfc then st.cfa = 0; st.cf8 = 0; st.s = st.s + 1
    else st.cf8 = st.cf8 - 1 end
  end
end
M.filter = filter

-- a new module state for a stair whose second tile is `b0a`
function M.new(t, b0a)
  return { s = 0, t = 0, b0a = b0a or 0, b0c = 0, cf8 = 0, cfa = 0, cfc = t.filtEnd, n = 0 }
end

-- one frame of the submodule; returns "load" on the load's frame, "done" on
-- the last step's frame, else nil
function M.frame(t, st)
  local s = st.s
  st.n = st.n + 1
  local bitSet = band(st.b0a, 4) ~= 0
  if s == 0 then st.s = 1
  elseif s == 1 then
    st.b0c = bitSet and t.cdBit or t.cdOther
    st.cf8, st.cfa, st.cfc = 0, 0, t.filtEnd
    st.s = 2
  elseif s == 2 then
    if st.b0c <= t.filtAt then
      filter(st)
      if st.cf8 ~= 0 then filter(st) end
    end
    if st.b0c ~= 0 then st.b0c = st.b0c - 1 end
  elseif s >= 3 and s <= 5 then st.s = s + 1
  elseif s == M.LOAD_STEP then
    st.cf8, st.cfc, st.cfa = t.loadLevel, 0, 2
    st.s = 7
    return "load"
  elseif s >= 7 and s <= 10 then st.s = s + 1
  elseif s >= 11 and s <= 14 then filter(st); st.s = s + 1
  elseif s == 15 then filter(st); filter(st)
  elseif s == 16 then st.b0c = t.walk; st.s = 17
  elseif s == 17 then
    st.b0c = st.b0c - 1
    if st.b0c <= 0 then st.b0c = bitSet and t.walkBit or t.walkOther; st.s = 18 end
  elseif s == 18 then
    st.b0c = st.b0c - 1
    if st.b0c <= 0 then st.s = 19 end
  else
    st.s = 20
    return "done"
  end
  return nil
end

-- the veil's darkness (0..1) for a state
function M.darkness(t, st)
  if not st then return 0 end
  local s = st.s
  if s >= 3 and s <= M.LOAD_STEP then return 1 end
  if s <= 2 then return st.cfa == 0 and math.min(1, st.cf8 / t.filtEnd) or 1 end
  if s <= 15 and st.cfa == 2 then return math.min(1, st.cf8 / t.loadLevel) end
  return 0
end

-- frames a stair takes (no input), for the tests and the log
function M.length(t, b0a)
  local st = M.new(t, b0a)
  for i = 1, 4000 do
    if M.frame(t, st) == "done" then return i end
  end
  return nil
end

function M.install(G)
  if G.stair135Installed then return end
  G.stair135Installed = true
  local I = require("src.zelda.alttp.Interior")
  -- the stair test's second tile (+0xB0A), as I:staircase reads it
  local sc0 = I.staircase
  function I:staircase(lx, ly, dir)
    local target, at, lower = sc0(self, lx, ly, dir)
    self.stair135B0A = nil
    if target and (at == 0x5E or at == 0x5F) then
      local px = band(lx, 0x1F8) / 8
      local py = band(ly + (dir == "up" and 0 or 8), 0x1F8) / 8 + (dir == "down" and 2 or 0)
      local tab = self.lower and self.attrsLo or self.attrs
      self.stair135B0A = tab[(py + (dir == "down" and -1 or 1)) * 64 + px] or 0
    end
    return target, at, lower
  end
  -- a spiral stair starts the submodule instead of loading at once
  local srs0 = G.startRoomScroll
  function G:startRoomScroll(dir, leaves, stairRoom, ...)
    local inside = self.interior
    if stairRoom and not self.spiral135Load and (self.stairAt == 0x5E or self.stairAt == 0x5F) and M.on(self) and inside then
      local st = M.new(T(self), inside.stair135B0A)
      st.room, st.stairAt, st.stairLower, st.lowerBefore = stairRoom, self.stairAt, self.stairLower, inside.lower
      self.spiral135 = st
      self.spiral135Starts = (self.spiral135Starts or 0) + 1
      self.stairAt = nil
      return
    end
    return srs0(self, dir, leaves, stairRoom, ...)
  end
  -- the held frames
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    local st = self.spiral135
    if not st then return ur0(self, ...) end
    local inside = self.interior
    if not inside or not M.on(self) then self.spiral135 = nil return ur0(self, ...) end
    if st.n == 0 then st.toLower = inside.lower; inside.lower = st.lowerBefore end
    local lk = self.link
    lk.moving = false
    local r = M.frame(T(self), st)
    if r == "load" then
      self.stairAt, self.stairLower, self.landLower = st.stairAt, st.stairLower, nil
      self.spiral135Load = true
      local ok, e = pcall(srs0, self, nil, false, st.room)
      self.spiral135Load = nil
      if not ok then self.spiral135 = nil error(e) end
      inside.lower = st.toLower or false
      if self.landLower ~= nil then inside.lower = self.landLower; self.landLower = nil end
      self.spiral135Loads = (self.spiral135Loads or 0) + 1
    elseif r == "done" then
      self.spiral135 = nil
      self.spiral135Done = (self.spiral135Done or 0) + 1
    end
    return
  end
  -- the filter's veil
  local dr0 = G.draw
  function G:draw(...)
    local r = dr0(self, ...)
    local st = self.spiral135
    if st and not self.headless and M.on(self) and not (M.noVeil and M.noVeil(self)) then   -- r136: Stair136 draws the palette filter instead
      local d = M.darkness(T(self), st)
      if d > 0 then
        love.graphics.setColor(0, 0, 0, d)
        love.graphics.rectangle("fill", -4096, -4096, 8192, 8192)
        love.graphics.setColor(1, 1, 1, 1)
      end
    end
    return r
  end
end

return M
