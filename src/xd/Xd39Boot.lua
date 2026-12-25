-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE BOOT SEQUENCE BEFORE THE TITLE (-- xd39o9, XD-OPENING r9; cache 30, no bump). No game data here.
-- MEASURED on the running game (Dolphin power-on capture, kit xd/open1 frames/b7b, 60 video frames a second; docs/xd/PLAN.md
-- "Round 39 r9"): the health warning (waits for a button, then ~10 frames out) -> black 10 -> the Nintendo logo (cache 30's
-- logo_nintendo, a 640 x 480 C4 picture: fade in 30, hold 100, fade out 30) -> black 90 -> the TPC movie (tpc_logo, 75 THP
-- frames at 29.97; its own white end and fade) -> black 80 -> the GS movie (gs_logo, 130 frames) -> black ~145 -> the title
-- (XdTitle, its own fade in).
-- NOT PORTED: the health warning. Its picture is in no named fsys entry, no other disc file and not start.dol's text (kit
-- tools/fst9.py, the fsys listing): it needs a find in start.dol's data + an import (no bump this round), so the port opens on
-- black. A cache without the pictures / movies (<= 29) skips the missing steps.
-- The game's boot cannot be skipped (xd39o11, Dolphin): A / START / a tap do nothing unless M.SKIP (env XD_BOOTSKIP=1).
-- Harness runs skip the boot (env STEPS set, as every kit driver does, or XD_NOBOOT=1) so their title timings stay as they were.

local M = {}
M.__index = M

M.HZ = 60
-- { kind, frames [, fade in, fade out] }; frames nil = the movie's own length
M.STEPS = {
  { "black", 10 },
  { "logo", 160, 30, 30 },
  { "black", 90 },
  { "movie", nil, archive = 2009, name = "tpc_logo" },
  { "black", 80 },
  { "movie", nil, archive = 2010, name = "gs_logo" },
  { "black", 145 },
}
M.stats = { logo = false, movies = 0, skipped = false }

-- (pure) whether the boot runs: off for harness runs and with XD_NOBOOT
function M.enabled(getenv)
  getenv = getenv or os.getenv
  if getenv("XD_BOOT") == "1" then return true end -- a harness filming the boot
  if getenv("XD_NOBOOT") == "1" or getenv("STEPS") then return false end
  return true
end

-- (pure) the logo's brightness at frame f of its step (fade in a, hold, fade out b over n frames)
function M.logoAlpha(f, n, a, b)
  if f < 0 or f >= n then return 0 end
  if a > 0 and f < a then return f / a end
  if b > 0 and f >= n - b then return (n - f) / b end
  return 1
end

function M.new(opts)
  local self = setmetatable({ opts = opts or {}, cache = opts and opts.cache, i = 1, f = 0, mode = "front" }, M)
  self.screen = self
  local okR, r30 = pcall(function() return require("src.xd.Xd30Import").load(self.cache) end)
  local lg = okR and r30 and r30.logos and r30.logos.logo_nintendo
  if lg and love and love.graphics then
    pcall(function()
      local s = self.cache:read(lg.file)
      local rgba, w, h = require("src.xd.XdGtx").decode(s)
      if rgba then
        self.logo = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
        self.logo:setFilter("linear", "linear")
        M.stats.logo = true
      end
    end)
  end
  local okD, doc = pcall(function() return require("src.xd.Xd22MovieImport").load(self.cache) end)
  self.movies = okD and type(doc) == "table" and doc.movies or {}
  self:_enter()
  return self
end

function M:step() return M.STEPS[self.i] end

function M:_enter()
  local s = self:step()
  self.f = 0
  if not s then return end
  if s[1] == "logo" and not self.logo then return self:_next() end
  if s[1] == "movie" then
    local rec = self.movies[s.archive]
    if not rec or rec.name ~= s.name then return self:_next() end
    local ok, mv = pcall(require("src.colosseum.front.ThpMovie").open, self.cache, rec, {})
    if not (ok and mv) then return self:_next() end
    mv.pos = mv.h.first + (rec.dataAt or 0)
    self.mv = mv
    M.stats.movies = M.stats.movies + 1
  end
end

function M:_next()
  if self.mv then pcall(self.mv.stop, self.mv); self.mv = nil end
  self.i = self.i + 1
  if self.i > #M.STEPS then return self:finish() end
  return self:_enter()
end

function M:finish()
  if self.done then return end
  self.done = true
  if self.mv then pcall(self.mv.stop, self.mv); self.mv = nil end
  if self.opts.done then self.opts.done() end
end

function M:update(dt)
  if self.done then return end
  dt = math.min(dt or 0, 0.1)
  local s = self:step()
  if not s then return self:finish() end
  if s[1] == "movie" then
    if self.mv then
      local ok, ended = pcall(self.mv.update, self.mv, dt)
      if not ok or ended then return self:_next() end
    end
    return
  end
  self.f = self.f + dt * M.HZ
  if self.f >= s[2] then return self:_next() end
end

function M:skip()
  M.stats.skipped = true
  self:finish()
end

-- xd39o11: the GAME's rule (Dolphin power-on movies m11b / m11c: START held at the Nintendo logo and in the TPC movie, A mashed
-- over the logo in b7b) - no button skips the boot logos. M.SKIP = true (or env XD_BOOTSKIP=1) brings the old port skip back.
M.SKIP = (os and os.getenv and os.getenv("XD_BOOTSKIP") == "1") or false -- xd39o11
function M:keypressed(key)
  if M.SKIP and (key == "return" or key == "kpenter" or key == "space" or key == "z") then self:skip() end -- xd39o11: M.SKIP
end
function M:gamepadpressed(_, b) if M.SKIP and (b == "a" or b == "start") then self:skip() end end -- xd39o11: M.SKIP
function M:touchpressed() if M.SKIP then self:skip() end end -- xd39o11: M.SKIP
function M:mousepressed(_, _, b) if M.SKIP and b == 1 then self:skip() end end -- xd39o11: M.SKIP

function M:draw()
  local g = love.graphics
  local w, h = g.getDimensions()
  g.clear(0, 0, 0, 1)
  local s = self:step()
  if not s or self.done then return end
  local k = math.min(w / 640, h / 480)
  local ox, oy = (w - 640 * k) / 2, (h - 480 * k) / 2
  if s[1] == "logo" and self.logo then
    local a = M.logoAlpha(self.f, s[2], s[3], s[4])
    g.setColor(a, a, a, 1) -- a fade through black (the picture is drawn on black)
    local lw, lh = self.logo:getDimensions()
    g.draw(self.logo, ox, oy, 0, 640 * k / lw, 480 * k / lh)
  elseif s[1] == "movie" and self.mv and self.mv.image then
    g.setColor(1, 1, 1, 1)
    self.mv:draw(ox, oy, 640 * k, 480 * k)
  end
  g.setColor(1, 1, 1, 1)
end

function M:quit()
  if self.mv then pcall(self.mv.stop, self.mv); self.mv = nil end
  if self.logo then self.logo:release(); self.logo = nil end
end

return M
