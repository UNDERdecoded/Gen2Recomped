-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 123: THE MAGNET TRAIN RIDE'S PICTURE, drawn the cartridge's
-- way from field.gen2RomTables.train123 (src/import/Gen2Parity123.lua).
--
-- What the cartridge does, frame by frame:
--   DrawMagnetTrain        a 32-wide background: every row its alternating
--                          tile pair (bushes, fence, track), then the train's
--                          lines over the top-left -- tile numbers into the
--                          VRAM the station map already loaded, i.e. the
--                          station's own tileset
--   SetMagnetTrainPals     the attribute fills (which BG palette per cell),
--                          coloured by the environment FirstRunThrough sets
--                          at the clock's time of day
--   UpdateLYOverrides      three scanline bands: the bushes scroll by the
--                          offset (doubled), the train band by the position
--   the jumptable          wait, move to `hold` one pixel a frame, wait, move
--                          to `final` two a frame, wait, the arrival sound;
--                          the player's sprite rides along (global X offset)
-- The player's own overworld sheet stands in for GetPlayerIcon's tiles
-- (stand / step, swapped every 8 frames).  Nothing here holds cartridge data.
local M = {}
M.__index = M
M.isOpaque = true

local function u8(v) return v % 256 end

local TOD = { MORN = "MORN", MORNING = "MORN", DAY = "DAY", NITE = "NITE", NIGHT = "NITE", EVE = "NITE",
  DARK = "DARK" }

-- the state machine alone (no drawing), so a test can run it
function M.machine(T, backward)
  local set = backward and T.backward or T.forward
  local s = {
    T = T, set = set, dir = set.dir, index = 0,
    offset = set.init, position = set.init, wait = set.init,
    globalX = 0, frames = 0, done = false,
  }
  s.scx = {}
  return s
end

local function next_(s) s.index = s.index + 1 end

-- one cartridge frame: the jumptable, then the LY overrides
function M.step(s)
  if s.done then return end
  local T = s.T
  local neg = u8(256 - s.dir)
  local i = s.index
  if i == 0 then
    next_(s)
    s.wait = T.wait or 0x80
  elseif i == 1 or i == 3 or i == 5 then
    if s.wait == 0 then next_(s) else s.wait = s.wait - 1 end
  elseif i == 2 or i == 4 then
    local limit = i == 2 and s.set.hold or s.set.final
    local step = (T.steps and T.steps[i == 2 and 1 or 2]) or (i == 2 and 1 or 2)
    if s.position == limit then
      next_(s)
      if i == 2 then s.wait = T.wait or 0x80 end
    else
      s.position = u8(s.position + neg * step)
      s.globalX = u8(s.globalX + s.dir * step)
    end
  elseif i == 6 then
    s.index = 0x80
    s.done = true
    s.arrived = true
  end
  -- UpdateLYOverrides
  for b, band in ipairs(T.bands or {}) do
    local v = band.src == "offset" and s.offset or s.position
    if band.double then v = u8(v * 2) end
    s.scx[b] = v
  end
  s.offset = u8(s.offset + (T.advance or 2) * s.dir)
  s.frames = s.frames + 1
end

-- the picture: a 256 x rows*8 image off the station tileset
local function bake(T, tileset, colorsFor)
  if not (love.image and love.image.newImageData and tileset and tileset.image) then return nil end
  local okI, Assets = pcall(require, "src.render.Assets")
  local src = okI and Assets.imageData and Assets.imageData(tileset.image) or nil
  if not src then return nil end
  local perRow = tonumber(tileset.tilesPerRow) or 16
  local W, H = (T.width or 32) * 8, (T.rows or 18) * 8
  local map = {}
  for r = 0, (T.rows or 18) - 1 do
    for c = 0, (T.width or 32) - 1 do
      local pair = T.pairs[r + 1] or {}
      map[r * 32 + c] = { tile = pair[(c % 2) + 1] or 0, pal = 0 }
    end
  end
  for _, line in ipairs(T.lines or {}) do
    for k, t in ipairs(line.tiles) do
      local cell = map[line.row * 32 + line.col + k - 1]
      if cell then cell.tile = t end
    end
  end
  for _, f in ipairs(T.attrs or {}) do
    for o = f.from, f.from + f.count - 1 do
      if map[o] then map[o].pal = f.pal end
    end
  end
  local out = love.image.newImageData(W, H)
  local sw, sh = src:getDimensions()
  for r = 0, (T.rows or 18) - 1 do
    for c = 0, (T.width or 32) - 1 do
      local cell = map[r * 32 + c]
      local colors = colorsFor(cell.pal)
      local tx, ty = (cell.tile % perRow) * 8, math.floor(cell.tile / perRow) * 8
      for y = 0, 7 do
        for x = 0, 7 do
          local rr, gg, bb, aa = 1, 1, 1, 1
          if tx + x < sw and ty + y < sh then rr, gg, bb, aa = src:getPixel(tx + x, ty + y) end
          if colors then
            local col = rr > 0.83 and colors[1] or rr > 0.5 and colors[2] or rr > 0.17 and colors[3] or colors[4]
            rr, gg, bb = col[1] / 255, col[2] / 255, col[3] / 255
          end
          out:setPixel(c * 8 + x, r * 8 + y, rr, gg, bb, 1)
        end
      end
    end
  end
  return love.graphics.newImage(out)
end

-- game: the running game; T: train123; opts = { backward, tileset, tod,
-- sprite (a SpriteRenderer), onDone, sound(id), music(id) }
function M.new(game, T, opts)
  local self = setmetatable({}, M)
  opts = opts or {}
  self.game, self.T, self.opts = game, T, opts
  self.s = M.machine(T, opts.backward)
  for b in ipairs(T.bands or {}) do self.s.scx[b] = self.s.set.init end
  local tod = TOD[tostring(opts.tod or "DAY"):upper()] or "DAY"
  local pals = T.palettes and (T.palettes[tod] or T.palettes.DAY)
  local ok, img = pcall(bake, T, opts.tileset, function(p) return pals and pals[p + 1] end)
  self.image = ok and img or nil
  if not ok then require("src.core.Logger").warn("magnet train picture: %s", tostring(img)) end
  if self.image then
    local w, h = self.image:getDimensions()
    self.iw, self.ih = w, h
  end
  if opts.music then pcall(opts.music, T.music) end
  return self
end

function M:update()
  local s = self.s
  if s.done then return end
  M.step(s)
  -- a hard cap: the cartridge's own run is a few hundred frames
  if s.frames > 4000 then s.done = true end
  if s.done then
    if s.arrived and self.opts.sound and self.T.arrivedSfx then pcall(self.opts.sound, self.T.arrivedSfx) end
    if self.game.stack:top() == self then self.game.stack:pop() end
    if self.opts.onDone then self.opts.onDone() end
  end
end

function M:draw()
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.rectangle("fill", 0, 0, 160, 144)
  local s, T = self.s, self.T
  if self.image then
    local y0 = 0
    for b, band in ipairs(T.bands or {}) do
      local lines = math.min(band.lines or 0, 144 - y0)
      if lines > 0 then
        local scx = s.scx[b] or 0
        local first = math.min(self.iw - scx, 160)
        local srcY = y0 % self.ih
        g.draw(self.image, g.newQuad(scx, srcY, first, lines, self.iw, self.ih), 0, y0)
        if first < 160 then
          g.draw(self.image, g.newQuad(0, srcY, 160 - first, lines, self.iw, self.ih), first, y0)
        end
      end
      y0 = y0 + (band.lines or 0)
    end
  end
  -- the player: OAM x = init x + global x offset (8-bit), a 16x16 metasprite
  local sprite = self.opts.sprite
  if sprite and s.index >= 1 then
    local left = u8(s.set.playerX + s.globalX - 8) - 8
    if left > 160 then left = left - 256 end
    local top = (T.spriteY or 0x55) - 8 - 16
    local frame = (math.floor(s.frames / 8) % 2 == 0) and 0 or 3
    -- r124: the ROM's frameset timing and mirrored step (src/ui/Gen2TrainRider124.lua)
    local okR, f124, flip = pcall(function() return require("src.ui.Gen2TrainRider124").frame(self) end)
    if okR and f124 then frame = f124 else flip = nil end
    -- drawFixedFrame hangs a Gen 2 sheet 4 px up (cellYBias); undo it
    pcall(sprite.drawFixedFrame, sprite, left, top - (sprite.cellYBias or -4), 0, 0, frame, flip or nil)
  end
  g.setColor(1, 1, 1, 1)
end

return M
