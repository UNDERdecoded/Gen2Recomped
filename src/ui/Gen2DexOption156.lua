-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 POKEDEX OPTION SCREEN FROM THE CARTRIDGE'S OWN RUN (round 156).
--
-- field.gen2RomTables.dexOption156 (src/import/Gen2Screens156.lua) holds the
-- screen `Pokedex` shows after SELECT, one whole frame per cursor row (the
-- row's description printed by Pokedex_DisplayModeDescription), with and
-- without the UNOWN MODE row (ENGINE_UNOWN_DEX), the arrow's cell per row
-- and Pokedex_BlinkArrowCursor's two codes.  Input is Pokedex_UpdateOption
-- Screen's: UP / DOWN (Pokedex_MoveArrowCursor, no wrap), A picks the row
-- (NEW / OLD / A to Z set the mode and go back to the listing; UNOWN opens
-- the Unown mode), B goes back.  The arrow blinks on the counter the
-- cartridge keeps: lit while bit 3 of (frames since the screen opened, + 1)
-- is clear.
-- Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local tableOf, codesOf = Ppu.tableOf, Ppu.codes

local M = {}
M.__index = M

function M.tables(game)
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.dexOption156
  if type(T) ~= "table" or T.error or type(T.sets) ~= "table" or type(T.pool) ~= "table" then return nil end
  return T
end

-- opts.unown (the UNOWN row), opts.onPick(row 0-3), opts.onBack()
function M.new(game, opts)
  local T = M.tables(game)
  if not T then return nil end
  local set = tableOf(T.sets, opts.unown and "unown" or "plain") or tableOf(T.sets, "plain")
  if type(set) ~= "table" then return nil end
  local self = setmetatable({ game = game, T = T, set = set, row = 0, t = 0, opts = opts, isOpaque = true }, M)
  self.rows = 0
  while tableOf(set.frames, self.rows) do self.rows = self.rows + 1 end
  return self
end

function M:update()
  local input = self.game.input
  self.t = self.t + 1
  local function beep() pcall(require("src.core.Sound").play, self.game.data, "Press_AB") end
  if input:wasPressed("up") and self.row > 0 then
    self.row = self.row - 1
  elseif input:wasPressed("down") and self.row < self.rows - 1 then
    self.row = self.row + 1
  elseif input:wasPressed("a") then
    beep()
    self.game.stack:pop()
    if self.opts.onPick then self.opts.onPick(self.row) end
  elseif input:wasPressed("b") then
    beep()
    self.game.stack:pop()
    if self.opts.onBack then self.opts.onBack() end
  end
end

function M:draw()
  local T, set = self.T, self.set
  local F = tableOf(set.frames, self.row)
  if type(F) ~= "table" then return end
  local on = math.floor((self.t + 1) / 8) % 2 == 0
  local cell = tonumber(tableOf(set.arrow, self.row))
  local key = self.row .. (on and "+" or "-")
  local img = Ppu.image(self, key, function()
    local btm, wtm = codesOf(F.bg.tm), codesOf(F.win.tm)
    if cell and not on then
      local L = cell >= 1000 and wtm or btm
      L[cell % 1000] = tonumber(T.arrowOff) or 0x7F
    end
    local oam = {}
    local h = F.oam or ""
    for n = 0, #h / 8 - 1 do
      local y = tonumber(h:sub(n * 8 + 1, n * 8 + 2), 16)
      if y > 0 and y < 160 then
        oam[#oam + 1] = { y, tonumber(h:sub(n * 8 + 3, n * 8 + 4), 16), tonumber(h:sub(n * 8 + 5, n * 8 + 6), 16),
          tonumber(h:sub(n * 8 + 7, n * 8 + 8), 16) }
      end
    end
    return Ppu.render({
      bg = { tm = btm, at = codesOf(F.bg.at), cols = 32 }, win = { tm = wtm, at = codesOf(F.win.at), cols = 20 },
      tiles = T.tiles, pool = T.pool, bgp = F.bgp, obp = F.obp, oam = oam,
      scx = tonumber(F.scx) or 0, scy = tonumber(F.scy) or 0, wx = tonumber(F.wx) or 167, wy = tonumber(F.wy) or 144,
      lcdc = tonumber(T.lcdc) or 0xE3 })
  end)
  if not img then return end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0)
  pcall(require("src.render.PaletteFX").markTrueColor, 0, 0, 160, 144)
end

return M
