-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE EVOLUTION SCENE'S CRIES (round 31), on top of field/Evo30's scene.
-- FROM CODE (0x80260910): the cry is the species row's +0x0E (0x8011E15C,
-- imported by Round30Import as doc.cry) played through the game's sound call
-- 0x80166A28 - an ordinary sound id (every species' cry has an effect row in
-- the sound table): the OLD species' cry right after line 0x4401 opens, the
-- run's first sound 0x3D3 once that cry has ended; the NEW species' cry
-- before line 0x43FF (evolved); the old one again before 0x4400 (stopped).
-- RECONSTRUCTED: "the cry has ended" = the rendered cry's length in frames,
-- counted from the run's start (the game polls the voice).

local E30 = require("src.colosseum.field.Evo30")

local M = {}
M.stats = { cries = 0, failed = 0, waited = 0 }

function M.cryOf(f, species)
  local d = E30.doc(f)
  return d and d.cry and d.cry[species] or nil
end

-- play a species' cry; returns its length in frames (0 when it did not play)
function M.cry(f, species)
  local id = M.cryOf(f, species)
  if not id then M.stats.failed = M.stats.failed + 1; return 0 end
  local A = require("src.colosseum.ColosseumAudio")
  local ok, played = pcall(A.play, id, f and f.cache)
  if not (ok and played) then M.stats.failed = M.stats.failed + 1; return 0 end
  M.stats.cries = M.stats.cries + 1
  local okE, rec = pcall(A.effect, id)
  local ms = okE and rec and rec.ms or 0
  return math.max(0, math.ceil(ms / 1000 * 60))
end

local function audio(fn, ...) local A = require("src.colosseum.ColosseumAudio"); pcall(A[fn], ...) end

-- the run's sounds with the cry: 0x3D3 waits for the cry's frames, 0x3D4 as round 30
function M.update(s, dt)
  if s.phase ~= "run" then return end
  local steps = math.max(1, math.floor(dt * 60 + 0.5))
  for _ = 1, steps do
    s.frame = s.frame + 1
    if not s.aAt and s.frame >= (s.cryFrames or 0) then
      s.aAt = s.frame; audio("play", E30.SND_A)
      if (s.cryFrames or 0) > 0 then M.stats.waited = M.stats.waited + 1 end
    end
    if s.aAt and not s.bAt and s.frame >= s.aAt + 60 + E30.GAP then s.bAt = s.frame; audio("play", E30.SND_B) end
    if s.frame >= E30.FRAMES then s:finish(false); return end
  end
end

function M.wrap(s)
  if not s or s._evo31 or M.DISABLE then return s end
  s._evo31 = true
  local start, finish, say = s.start, s.finish, s.say
  s.start = function(self)
    self.cryFrames = M.cry(self.f, self.m and self.m.species)
    return start(self)
  end
  s.update = M.update
  -- the closing lines: the new cry before DONE, the old cry before STOPPED
  s.say = function(self, id, codes, nextFn)
    if id == E30.MSG.DONE then M.cry(self.f, self.target)
    elseif id == E30.MSG.STOPPED then M.cry(self.f, self.m and self.m.species) end
    return say(self, id, codes, nextFn)
  end
  s.finish = finish
  return s
end

function M.install()
  if E30._evo31 then return end
  E30._evo31 = true
  local newScene = E30.newScene
  E30.newScene = function(...) return M.wrap(newScene(...)) end
end

return M
