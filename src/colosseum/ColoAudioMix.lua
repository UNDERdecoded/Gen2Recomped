-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE OPTIONS HUB'S SOUND ROWS THAT NEED THE MIXER (graphics round 3):
--
--   POKEMON CRIES  a separate cry bus. A cry is an ordinary sound id in the
--                  game (the species row's +0x0E, played through the sound
--                  call 0x80166A28; Round30Import keeps every species' id
--                  as doc.cry). ColosseumAudio.play is wrapped: an id that is
--                  some species' cry plays at the cry volume instead of the
--                  SOUND EFFECTS volume. Everything else is untouched.
--   SOUND MONO     the game's own STEREO / MONO option. The port's effects
--                  are already rendered mono (one channel, centred); the
--                  music is 32 kHz stereo chunks (MusicThread) queued on one
--                  source: ColosseumMusic.mixHook (one "-- gfx" hook line in
--                  its queue()) folds each chunk to (L + R) / 2 on both
--                  channels before it is queued.
--
-- Plain Lua apart from the SoundData calls; mixMono / cryIds are pure so the
-- tests can run them on invented data.

local M = {}

M.stats = { cries = 0, monoChunks = 0, monoMs = 0 }

local function opt(id)
  local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
  if not ok then return nil end
  return S.get(S.load(), id)
end

-- ---- the cry bus -----------------------------------------------------------------------------

-- the set of sound ids that are cries: { [id] = true } from a Round30Import doc
function M.cryIds(doc)
  local set, n = {}, 0
  for _, id in pairs(type(doc) == "table" and type(doc.cry) == "table" and doc.cry or {}) do
    if type(id) == "number" and not set[id] then set[id] = true; n = n + 1 end
  end
  return set, n
end

local cryCache = setmetatable({}, { __mode = "k" })
local lastCache
function M.isCry(id, cache)
  cache = cache or lastCache
  if type(id) ~= "number" or not cache then return false end
  local set = cryCache[cache]
  if set == nil then
    set = false
    local okI, I = pcall(require, "src.colosseum.Round30Import")
    if okI and I and I.PATH and cache.loadLua then
      local ok, d = pcall(cache.loadLua, cache, I.PATH)
      if ok and type(d) == "table" then set = M.cryIds(d) end
    end
    cryCache[cache] = set
  end
  return set and set[id] == true or false
end
function M._setCries(cache, set) cryCache[cache] = set; lastCache = cache end -- tests

-- the bus volume for a sound id: the cry volume / the effects volume (x the base)
function M.volumeFor(id, base, cache)
  base = base or 0.8
  if M.isCry(id, cache) then return base * (opt("cryVol") or 1), true end
  return base * (opt("sfxVol") or 1), false
end

-- ---- mono --------------------------------------------------------------------------------------

-- fold interleaved stereo samples to mono in place: an array-like with get(i)
-- / set(i, v) over 0 .. 2n-1 (pure; the SoundData / FFI paths below use it)
function M.mixMono(get, set, frames)
  for i = 0, frames - 1 do
    local l, r = get(2 * i), get(2 * i + 1)
    local m = (l + r) * 0.5
    set(2 * i, m)
    set(2 * i + 1, m)
  end
  return frames
end

-- a stereo SoundData chunk -> the same chunk folded to mono (both channels)
function M.monoChunk(sd)
  if not (sd and sd.getChannelCount and sd:getChannelCount() == 2) then return sd end
  local t0 = love.timer and love.timer.getTime() or 0
  local frames = sd:getSampleCount()
  local okF, ffi = pcall(require, "ffi")
  if okF and sd.getFFIPointer and sd:getBitDepth() == 16 and jit and jit.status and jit.status() then
    local p = ffi.cast("int16_t*", sd:getFFIPointer())
    for i = 0, frames - 1 do
      local m = math.floor((p[2 * i] + p[2 * i + 1]) / 2)
      p[2 * i], p[2 * i + 1] = m, m
    end
  else
    for i = 0, frames - 1 do
      local m = (sd:getSample(i, 1) + sd:getSample(i, 2)) * 0.5
      sd:setSample(i, 1, m)
      sd:setSample(i, 2, m)
    end
  end
  M.stats.monoChunks = M.stats.monoChunks + 1
  if love.timer then M.stats.monoMs = M.stats.monoMs + (love.timer.getTime() - t0) * 1000 end
  return sd
end

-- ---- install (once; Gfx.install / ColoOptionsSettings.apply) -----------------------------------
function M.install()
  if M._installed then return end
  M._installed = true
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  if okA and A then
    local oAttach, oPlay, oSetVolume = A.attach, A.play, A.setVolume
    A.attach = function(cache, ...)
      if cache then lastCache = cache end
      return oAttach(cache, ...)
    end
    -- the bus volume for this one call; A.VOLUME stays the effects volume
    A.play = function(id, cache, ...)
      if cache then lastCache = cache end
      if not M.isCry(id, cache) then return oPlay(id, cache, ...) end
      local keep = A.VOLUME
      local okS, S = pcall(require, "src.colosseum.ColoOptionsSettings")
      local base = okS and S.base and S.base.sfx or 0.8
      A.VOLUME = base * (opt("cryVol") or 1)
      M.stats.cries = M.stats.cries + 1
      local ok, r1, r2 = pcall(oPlay, id, cache, ...)
      A.VOLUME = keep
      if not ok then error(r1, 0) end
      return r1, r2
    end
    A.setVolume = function(id, v, ...)
      if not M.isCry(id) then return oSetVolume(id, v, ...) end
      local keep = A.VOLUME
      local okS, S = pcall(require, "src.colosseum.ColoOptionsSettings")
      A.VOLUME = (okS and S.base and S.base.sfx or 0.8) * (opt("cryVol") or 1)
      local ok, r = pcall(oSetVolume, id, v, ...)
      A.VOLUME = keep
      if not ok then error(r, 0) end
      return r
    end
  end
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if okM and Mu then
    Mu.mixHook = function(sd)
      if opt("soundMode") ~= "mono" then return sd end
      local ok, r = pcall(M.monoChunk, sd)
      return ok and r or sd
    end
  end
end

return M
