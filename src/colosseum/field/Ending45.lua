-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45: THE ENDING CREDITS (staffroll), over field/Warp24's native 95 (wrapped).
--
-- FROM THE GAME: D4_casino_colo's last function (after EVICE) ends with native 95 to a floor
-- that has no room: its floor row (common_rel) names no script, only NATIVE functions, and its
-- Pre is the DOL function that opens movie/staffroll.thp (0x801E189C) and requests the credits
-- song (0x80165A20 (song, 0, 0x7F)); 0x800361C0 / 927 / 0x4C9 on the USA disc. Round45Import
-- finds that floor, function and song by shape (no address or id is kept in this file).
-- The port: native 95 to that floor plays the movie full screen over the field (video.openMovie,
-- the cache copy made by Round45Import) with the song requested as the Pre does.
-- RECONSTRUCTED / NOT DONE: the floor's native Main / Post (0x80035F64 / 0x80035F34: what the
-- game shows after the credits) are not read; after the movie the screen stays black and the
-- field's input is held (f.ended45 = true).
--
-- No game data here.

local M = {}
M.ENABLED = true
M.stats = { started = 0, frames = 0, done = 0, failed = 0 }

local function doc(f)
  if not f then return nil end
  if f._r45 == nil then f._r45 = require("src.colosseum.Round45Import").load(f.cache) or false end
  return f._r45 or nil
end

function M.start(f)
  local d = doc(f)
  local rec = d and d.movies and d.movies.staffroll
  if not rec then M.stats.failed = M.stats.failed + 1; return false end
  local okV, V = pcall(require, "src.colosseum.video")
  local mv
  if okV and V.openMovie then local ok, m = pcall(V.openMovie, f.cache, rec, {}); mv = ok and m or nil end
  if not mv then
    local ok, m = pcall(require("src.colosseum.front.ThpMovie").open, f.cache, rec, {})
    mv = ok and m or nil
  end
  if not mv then M.stats.failed = M.stats.failed + 1; return false end
  if d.ending and d.ending.song then
    pcall(function() require("src.colosseum.ColosseumMusic").request(d.ending.song, 0, 127, f.cache) end)
  end
  f.ending45 = { movie = mv, t = 0 }
  M.stats.started = M.stats.started + 1
  M.hook(f)
  return true
end

-- the field instance's update / draw / keys go to the credits while they run
function M.hook(f)
  if f._ending45hook then return end
  f._ending45hook = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local oUpdate, oDraw, oKey = f.update or F.update, f.draw or F.draw, f.keypressed or F.keypressed
  f.update = function(self, dt, ...)
    local e = self.ending45
    if not e then return oUpdate(self, dt, ...) end
    e.t = e.t + dt
    if not e.done then
      local ok, done = pcall(e.movie.update, e.movie, dt)
      M.stats.frames = M.stats.frames + 1
      if not ok or done then
        e.done = true; self.ended45 = true; M.stats.done = M.stats.done + 1
        pcall(e.movie.stop, e.movie)
      end
    end
  end
  f.draw = function(self, ...)
    local e = self.ending45
    if not e then return oDraw(self, ...) end
    local g = love.graphics
    g.clear(0, 0, 0, 1)
    if not e.done then
      local w, h = g.getDimensions()
      pcall(e.movie.draw, e.movie, 0, 0, w, h)
    end
  end
  f.keypressed = function(self, ...)
    if self.ending45 then return end
    return oKey(self, ...)
  end
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local ok, W = pcall(require, "src.colosseum.field.Warp24")
  if not (ok and W.change) then return end
  M.installed = true
  local oChange = W.change
  W.change = function(f, rid, entry, ...)
    local d = doc(f)
    if d and d.ending and rid == d.ending.floor and not (f and f.ending45) then
      if M.start(f) then return true end
    end
    return oChange(f, rid, entry, ...)
  end
end

return M
