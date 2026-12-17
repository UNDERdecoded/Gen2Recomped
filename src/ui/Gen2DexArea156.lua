-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 POKEDEX AREA SCREEN FROM THE CARTRIDGE'S OWN RUN (round 156).
--
-- field.gen2RomTables.dexArea156 (src/import/Gen2Screens156.lua): the
-- screen Pokedex_GetArea draws (JOHTO in the BG map, KANTO in the window
-- map, the header row with its name cells blanked), the nest icons' OAM per
-- species and region as Pokedex_GetArea.GetAndPlaceNest leaves them, and
-- the icon's tile.  This puts the name and the suffix in the header, shows
-- JOHTO (the window hidden by its hWY) or KANTO (hWY 0), and blinks the
-- icons the way .BlinkNestIcons does: every 16 frames, on while bit 4 of
-- the frame counter is set.  LEFT -> JOHTO; RIGHT -> KANTO once the player
-- is in the Hall of Fame (.right's STATUSFLAGS_HALL_OF_FAME test); A / B
-- leave.
-- Not drawn: the player / Fast Ship icon SELECT shows (HideNestsShowPlayer).
-- Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local tableOf, codesOf = Ppu.tableOf, Ppu.codes

local M = {}
M.__index = M

function M.tables(game)
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.dexArea156
  if type(T) ~= "table" or T.error or type(T.frame) ~= "table" or type(T.pool) ~= "table" then return nil end
  return T
end

function M.new(game, species)
  local T = M.tables(game)
  local def = T and game.data.pokemon[species]
  if not def then return nil end
  return setmetatable({ game = game, T = T, def = def, region = 0, t = 0, isOpaque = true }, M)
end

local function hallOfFame(game)
  local s = game.save or {}
  return (tonumber(s.hallOfFame) or 0) > 0 or (tonumber(s.hallOfFameCount) or 0) > 0
end

function M:update()
  local input = self.game.input
  self.t = self.t + 1
  if input:wasPressed("a") or input:wasPressed("b") then
    pcall(require("src.core.Sound").play, self.game.data, "Press_AB")
    self.game.stack:pop()
  elseif input:wasPressed("left") then
    self.region = 0
  elseif input:wasPressed("right") and hallOfFame(self.game) then
    self.region = 1
  end
end

function M:draw()
  local T = self.T
  local F = T.frame
  local on = math.floor(self.t / 16) % 2 == 1
  local key = self.region .. (on and "+" or "-")
  local img = Ppu.image(self, key, function()
    local btm, wtm = codesOf(F.bg.tm), codesOf(F.win.tm)
    -- the header: the name, then the suffix, from the header cell (on the
    -- shown map: JOHTO's BG row 0 / KANTO's window row 0)
    local H = T.header or {}
    local cs = require("src.render.Font").encode(self.def.name or "?")
    local suf = codesOf(H.suffix or "")
    local line = {}
    for i = 1, math.min(10, #cs) do line[#line + 1] = cs[i] end
    for i = 0, #(H.suffix or "") / 2 - 1 do line[#line + 1] = suf[i] end
    local c0 = tonumber(H.cell) or 1
    for i, v in ipairs(line) do
      if c0 + i - 1 < 20 then btm[c0 + i - 1] = v wtm[c0 + i - 1] = v end
    end
    local oam = {}
    if on then
      local N = tableOf(T.nests, tonumber(self.def.index) or 0)
      local h = N and tableOf(N, self.region) or ""
      local nest = T.nest or {}
      for n = 0, #h / 4 - 1 do
        oam[#oam + 1] = { tonumber(h:sub(n * 4 + 1, n * 4 + 2), 16), tonumber(h:sub(n * 4 + 3, n * 4 + 4), 16),
          tonumber(nest.tile) or 0x7F, tonumber(nest.attr) or 0 }
      end
    end
    return Ppu.render({
      bg = { tm = btm, at = codesOf(F.bg.at), cols = 32 }, win = { tm = wtm, at = codesOf(F.win.at), cols = 20 },
      tiles = T.tiles, pool = T.pool, bgp = F.bgp, obp = F.obp, oam = oam,
      scx = tonumber(F.scx) or 0, scy = tonumber(F.scy) or 0, wx = tonumber(F.wx) or 7,
      wy = self.region == 1 and (tonumber(T.wyKanto) or 0) or (tonumber(F.wy) or 144),
      lcdc = tonumber(T.lcdc) or 0xE3 })
  end)
  if not img then return end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0)
  pcall(require("src.render.PaletteFX").markTrueColor, 0, 0, 160, 144)
end

return M
