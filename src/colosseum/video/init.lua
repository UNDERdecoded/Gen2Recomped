-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- VIDEO: THE GAME'S MOVIES AND ITS TV SCREENS (tv round 1).
--
--   * openMovie(cache, rec, opts): the THP player front/FrontEnd looks for first.
--     It is front/ThpMovie (the one decoder: JPEG through LÖVE after restoring
--     the scan's byte stuffing, DSP-ADPCM audio into a QueueableSource, the
--     game's sound cues) with two additions: on phones / LOW it decodes at most
--     one picture a frame (opts.maxCatchUp, default 4 on desktop) and it can
--     draw into a Canvas (movie:toCanvas(canvas)) for a mesh to show.
--   * install(): the rooms' TV screens (video/TvScreen): a live 3D broadcast
--     rendered into a Canvas the screen's textures are swapped for, and native
--     171. The disc has NO movie for any TV: the five THP files are the boot
--     logos (tpc, gs_logo), the attract demo (autodemo01), the opening
--     (openingdemo) and the ending credits (staffroll).
--
-- Hooks ("-- tv"): ColosseumRuntime.boot (install), FieldImport (TvImport
-- collect / write).

local V = {}

V.MOVIES = { tpc = "boot logo", gs_logo = "boot logo", autodemo01 = "attract demo", openingdemo = "opening", staffroll = "ending credits" }

local function lowDevice()
  local os = love and love.system and love.system.getOS() or ""
  if os == "Android" or os == "iOS" then return true end
  local ok, eff = pcall(function() return require("src.colosseum.render.gfx.Gfx").eff() end)
  return ok and type(eff) == "table" and eff.preset == "low" or false
end

-- the front end's entry: same object and calls as front/ThpMovie.open
function V.openMovie(cache, rec, opts)
  local T = require("src.colosseum.front.ThpMovie")
  local mv, err = T.open(cache, rec, opts)
  if not mv then return nil, err end
  local cap = (opts and opts.maxCatchUp) or (lowDevice() and 1 or nil)
  if cap then
    -- ThpMovie:update catches up to 4 pictures a frame; a slow decoder shows fewer
    -- pictures instead (the clock and the audio keep going)
    local oUpdate = mv.update
    mv.update = function(self, dt)
      if self.done then return true end
      local behind = math.floor(self:clock() + dt * self.h.fps) - self.frame
      if behind > cap then
        -- skip whole frames without decoding them (their audio is lost: video-only movies only)
        if not self.h.audio then
          local skip = behind - cap
          for _ = 1, skip do
            if self.index >= self.h.frames then break end
            local s = self:read(self.pos, 4)
            if #s < 4 then break end
            local a, b, c, d = s:byte(1, 4)
            self.pos, self.size, self.index = self.pos + self.size, ((a * 256 + b) * 256 + c) * 256 + d, self.index + 1
            self.frame = self.frame + 1
          end
        end
      end
      return oUpdate(self, dt)
    end
  end
  function mv:toCanvas(canvas)
    if not (self.image and canvas) then return false end
    local g = love.graphics
    g.push("all")
    g.setCanvas(canvas)
    g.clear(0, 0, 0, 1)
    self:draw(0, 0, canvas:getWidth(), canvas:getHeight())
    g.pop()
    return true
  end
  return mv
end

function V.install(host)
  local ok, e = pcall(function() require("src.colosseum.video.TvScreen").install(host) end)
  if not ok then pcall(function() require("src.core.Logger").warn("colosseum tv: %s", tostring(e)) end) end
end

return V
