-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 112: r111's overlay leftovers, traced with the r112 kit.
--
-- 1. THE CREDITS' OVERLAY SCROLL. The VBlank copy (0x080685E0..) writes the
--    BG registers by module: for the ending (module 0x1A, outdoors: the
--    default branch 0x0806896C) BG3 = (+0x95C, +0x95E) (`=0x95C` at
--    0x0806899E) -- the same overlay registers as in play. The ending's own
--    scroll routine (0x080BAE8C, its parallax at 0x080BAEE0 and the drift /
--    0x9C / room 0x181 cases at 0x080BB048..) keeps its numbers in +0x950 /
--    +0x956 (`=0x956` at 0x080BB0BA), which only the bitmap-mode branch
--    (DISPCNT & 4, 0x08068626) shows -- never in the credits. So a scene's
--    overlay starts at BG2's scroll (the area load 0x08130C48) and moves only
--    by its caller's tweaks (0x080B8620): with the scene counter R > 0x3F
--    (`cmp r3, #0x3f` 0x080B867E), R even and R & 3 == 2 (`movs #3; cmp #2`):
--      scene room `=0x1018` (0x080B86DC, the Lost Woods): V + 1 when BG2 moved
--        vertically this frame, H + 1 when it moved horizontally;
--      scene room `=0x1008` (0x080B8750, Death Mountain): H - 1 when BG2 moved
--        horizontally.
--    Area & 0x3F == 0x1B (`cmp r0, #0x1b` 0x080BB124): V = 0x610 (`movs #0xc2;
--    lsls #3`). r111 had the play parallax / drift there.
-- 2. THE CASTLE'S VERTICAL CLAMP (Overworld_OperateCameraScroll 0x08071A46):
--    after a vertical parallax step (the overlay not 0x97 / 0x9D, the camera
--    moved), in area & 0x3F == 0x1B (the castle 0x1B, the pyramid 0x5B) the
--    overlay's V is kept in [0x610 (`movs #0xc2; lsls #3` 0x08071A4E),
--    `=0x6BF` + 1] (0x08071A5C).
--
-- OURS: the port's world / scene coordinates are the GBA's scroll values (the
-- credits' scene table and the overworld camera), so the numbers are used as
-- they are.

local bit = require("bit")
local band = bit.band

local M = { NAME = "overlay112" }

M.IMM = {
  rMin = { 0x080B867E, 0x2B00 }, mask = { 0x080B86E2, 0x2200 }, want = { 0x080B86E6, 0x2A00 },
  mask2 = { 0x080B8756, 0x2000 }, want2 = { 0x080B875A, 0x2800 },
  cArea = { 0x080BB124, 0x2800 }, cV = { 0x080BB12C, 0x2000 },
  pArea = { 0x08071A46, 0x2800 }, pV = { 0x08071A4E, 0x2100 },
}
M.WORD = {
  incV = { 0x080B86FA, 0x3001 }, incH = { 0x080B870A, 0x3001 }, decH = { 0x080B876A, 0x3801 },
  cSh = { 0x080BB12E, 0x00C0 }, pSh = { 0x08071A50, 0x00C9 },
}
M.LIT = { lw = 0x080B86DC, dm = 0x080B8750, hiV = 0x08071A5C, vbl = 0x0806899E, endV = 0x080BB0BA, endH = 0x080B8764 }

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local v, ok = {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); ok = ok and v[k] ~= nil end
  for _, s in pairs(M.WORD) do ok = ok and rom:u16(off(s[1])) == s[2] end
  local L = {}
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); ok = ok and L[k] ~= nil end
  if not ok then check(false, "overlay112: the credits' overlay tweaks / the castle clamp (code)") return {} end
  local t = {
    rMin = v.rMin, mask = v.mask, want = v.want, lwRoom = L.lw, dmRoom = L.dm,
    castleArea = v.cArea, castleMask = 0x3F, creditsV = v.cV * 8, clampLo = v.pV * 8, clampHi = L.hiV + 1,
  }
  -- the credits' tweaks go to the registers the VBlank copy shows (the play
  -- overlay's), the ending's parallax to another pair
  ok = v.mask == v.mask2 and v.want == v.want2 and v.cArea == v.pArea and L.vbl == L.endH
       and L.endV ~= L.endH and L.endV ~= L.endH + 2 and t.clampLo < t.clampHi and t.creditsV == t.clampLo
       and band(L.lw, 0xFF00) == band(L.dm, 0xFF00) and true or false
  check(ok, "overlay112: the credits' overlay registers / tweaks and the castle clamp")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.lwRoom and t
end
M.T = T

-- ------------------------------------------------------------ the castle clamp
function M.clamp(t, y) return math.min(t.clampHi, math.max(t.clampLo, y)) end

function M.castle(t, area) return band(area or -1, t.castleMask) == t.castleArea end

-- ------------------------------------------------------------ the credits
-- one frame of a scene's overlay: st (x, y, cx, cy) after the scene's step to
-- (sx, sy) at counter R in the scene whose room is `room` and area `area`
function M.sceneStep(t, st, sx, sy, R, room, area)
  local movedV, movedH = sy ~= st.cy, sx ~= st.cx
  st.cx, st.cy = sx, sy
  if R > t.rMin and band(R, 1) == 0 and band(R, t.mask) == t.want then
    if room == t.lwRoom then
      if movedV then st.y = st.y + 1 end
      if movedH then st.x = st.x + 1 end
    elseif room == t.dmRoom then
      if movedH then st.x = st.x - 1 end
    end
  end
  if area and M.castle(t, area) then st.y = t.creditsV end
end

function M.install(G)
  if G.overlay112Installed then return end
  G.overlay112Installed = true
  local O111 = require("src.zelda.alttp.Overlay111")
  -- 1. the credits
  local ss0 = O111.sceneStep
  O111.sceneStep = function(game, e, ...)
    local t = T(game)
    if M.disabled or not t then return ss0(game, e, ...) end
    local st = O111.sceneState(game, e)
    local s = e and e.s104
    if not (st and s) then return end
    local E27 = require("src.zelda.alttp.Ending27")
    local d = game.data.t.d26
    local tb = d and d[E27.NAME]
    local room = tb and tb.endTab1 and tb.endTab1[(e.scene or 0) + 1]
    local area = s.screen and game.ow and game.ow:parent(s.screen) or nil
    M.sceneStep(t, st, s.sx, s.sy, e.R or 0, room, area)
    game.ov112Scenes = (game.ov112Scenes or 0) + 1
  end
  -- 2. the castle clamp (the vertical parallax path only)
  local step0 = O111.step
  O111.step = function(t111, st, dx, dy, cx, cy, room, ...)
    local r = step0(t111, st, dx, dy, cx, cy, room, ...)
    local g = O111.lastGame112
    local t = g and T(g)
    if t and not M.disabled and dy ~= 0 and st.area and not O111.has(t111.fog, st.ov) and M.castle(t, st.area) then
      local y = M.clamp(t, st.y)
      if y ~= st.y then st.y = y; g.ov112Clamps = (g.ov112Clamps or 0) + 1 end
    end
    return r
  end
  local fr0 = O111.frame
  O111.frame = function(game, ...)
    O111.lastGame112 = game
    return fr0(game, ...)
  end
end

return M
