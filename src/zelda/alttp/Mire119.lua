-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 119: THE OPENED MISERY MIRE'S BG1 TILES.
--
-- Round 118 checked the opened entrances' last tiles against each area's
-- event overlay (Overworld_LoadEventOverlay's routine, the table at
-- 0x153C04[area]) on BG2 only: the Mire's routine also writes its inner
-- tiles into the area's BG1 map (0x02020000, the 128 x 128 area map next to
-- BG2's 0x02018000), and the port drew none of them.
--
-- Here each entrance area's overlay routine is run at import (Pile106's
-- runThumb, as OwEvents118) and its BG1 stores are kept as cells (x, y in
-- 8 px units of the area, the map word): data.t.mire119.bg1[area]. Turtle
-- Rock's and Skull Woods' routines write no BG1 (checked: an empty list).
-- At run time they go on the area's BG1 maps when the area is loaded with its
-- event bit set -- the same moment OwEvents applies the opened tiles
-- (Overworld_LoadEventOverlay runs on the area's load; the opening's own
-- animation draws no BG1 tile on the GBA either: its run leaves BG1 empty).

local bit = require("bit")
local band, bnot = bit.band, bit.bnot

local M = { NAME = "mire119" }

M.A = { bg1 = 0x02020000, bg2 = 0x02018000, size = 0x8000 }

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end

-- the overlay routine's stores, split by map: { bg1 cells }, { bg2 cells }
function M.stores(rom, area)
  local E = require("src.zelda.alttp.OwEvents118")
  local fn = rom:u32(E.A.overlayFns + area * 4)
  if not fn or fn < 0x08000000 then return nil end
  local all = require("src.zelda.alttp.Pile106").runThumb(rom, band(fn, bnot(1)) - 0x08000000, 4096)
  if not all then return nil end
  local C = require("src.zelda.alttp.Castle44")
  local b1, b2 = {}, {}
  for _, s in ipairs(all) do
    local into, base
    if s[1] >= M.A.bg1 and s[1] < M.A.bg1 + M.A.size then into, base = b1, M.A.bg1
    elseif s[1] >= M.A.bg2 and s[1] < M.A.bg2 + M.A.size then into, base = b2, M.A.bg2 end
    if into then
      local cx, cy = C.cellOf((s[1] - base) / 2)
      into[#into + 1] = { cx, cy, s[2] }
    end
  end
  return b1, b2
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local E = require("src.zelda.alttp.OwEvents118")
  local t = { bg1 = {}, areas = {} }
  local ok, any = true, 0
  for _, name in ipairs({ "mire", "tr", "skull" }) do
    local s = E.SITES[name].area
    local area = imm8(rom, s[1], s[2])
    if not area then ok = false break end
    local b1, b2 = M.stores(rom, area)
    if not b1 then ok = false break end
    t.areas[name] = area
    -- each BG1 cell is one of the overlay's own BG2 cells (its inner tiles copied)
    local onBg2 = {}
    for _, c in ipairs(b2) do onBg2[c[1] * 256 + c[2]] = true end
    for _, c in ipairs(b1) do ok = ok and onBg2[c[1] * 256 + c[2]] == true end
    if #b1 > 0 then t.bg1[area] = b1; any = any + 1 end
  end
  ok = ok and any >= 1 and t.bg1[t.areas.mire] ~= nil and #t.bg1[t.areas.mire] % 4 == 0
  if not ok then check(false, "mire119: the entrance overlays' BG1 tiles") return {} end
  check(true, "mire119: the entrance overlays' BG1 tiles")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.mire119 end
M.T = T

local function cellsOf(t, area)
  return t.bg1 and (t.bg1[area] or t.bg1[tostring(area)])
end

-- one BG1 cell of the world (data.mapPatch on the screen's BG1 map)
local function setCell(game, world, x, y, word)
  local O = require("src.zelda.alttp.Overworld")
  local screen = O.screenAt(world, x, y)
  if not screen then return false end
  local n = game.data:mapNumber("bg1", screen)
  if not n then return false end
  game.data.mapPatch = game.data.mapPatch or {}
  local p = game.data.mapPatch[n] or {}
  game.data.mapPatch[n] = p
  p[O.cellIndex((x % 512) / 8, (y % 512) / 8)] = word
  if game.view and game.view.screens then game.view.screens[screen] = nil end
  return true
end

-- the area's opened-entrance BG1 tiles, when its event bit is set
function M.apply(game)
  local t = T(game)
  local o = game.data.t and game.data.t.owev118
  if not (t and o and game.area and game.link) or game.link.world ~= "dw" then return false end
  local parent = game.area.parent
  local cells = cellsOf(t, parent)
  if not cells then return false end
  local spec
  for _, k in ipairs({ "mire", "tr", "skull" }) do if o[k] and o[k].area == parent then spec = o[k] end end
  if not spec then return false end
  local ev = game.progress and game.progress.owEvents
  if band((ev and ev[tostring(parent)]) or 0, spec.bit or 0) == 0 then return false end
  local n = 0
  for _, c in ipairs(cells) do
    if setCell(game, "dw", game.area.x + c[1] * 8, game.area.y + c[2] * 8, c[3]) then n = n + 1 end
  end
  game.mire119Applied = (game.mire119Applied or 0) + 1
  game.mire119Cells = n
  return n > 0
end

function M.install(G)
  if G.mire119Installed then return end
  G.mire119Installed = true
  local owFrame = G.escapeOwFrame
  if not owFrame then return end
  -- OwEvents' area-load pass sets eventsApplied; the BG1 copy goes on with it
  function G:escapeOwFrame(inp)
    local before = self.eventsApplied
    local r = owFrame(self, inp)
    if not M.disabled and self.eventsApplied ~= nil and self.eventsApplied ~= before then M.apply(self) end
    return r
  end
end

return M
