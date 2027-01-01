-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD'S MUSIC (round 15).
--
-- request(id, fadeMs, vol): native 104 (the music call, 0x80165A44): the
-- game's sound id -> colosseum_music.lua's row (SongImport) -> the song
-- file (colosseum_sound/songs/<file>.son) + the MusyX song id + group ->
-- the group's bank (.bnk) -> MusicEngine (MusyXSong + MusyXSynth) in a
-- love.thread, chunks of 32 kHz stereo queued on one QueueableSource. The
-- same id again only changes the volume (the town's music carries on into
-- its houses); an effect row (flags 0x40) stops the music and plays the
-- effect (ColosseumAudio); a silent song (null_bgm) is rendered like any
-- other. fadeMs fades the new song in; vol is 0..127 (255 = full).
-- volume(v, ms): native 109, the music's volume to v / 127 over ms.
-- update(): from ColosseumAudio.update (every field frame): queues ready
-- chunks, pings the thread, runs the fades. No thread -> the engine runs
-- here with a per-frame budget.

local SoundImport = require("src.colosseum.SoundImport")
local SongImport = require("src.colosseum.SongImport")

local M = {}

M.INDEX = SongImport.PATH
M.MASTER = 0.75
M.FRAMES = 2048          -- per chunk (64 ms)
M.AHEAD = 6              -- chunks the thread renders ahead
M.BUFFERS = 8            -- the source's queue
M.PRINT_CAP = 200
M.ENABLED = true
M.THREADED = true
M.RESTART_DEAD = true -- pt_c2: a song whose thread left (no ping during a long load / an error) starts again (request + the exit message)
M.MAIN_BUDGET_MS = 4     -- the fallback's render budget per frame
M.FX_STOPS_MUSIC = false -- story62: an effect row asked for as music never stopped the song in the game (true = the old port rule)

M.stats = { requests = 0, plays = 0, same = 0, fx = 0, failed = 0, chunks = 0, renderMs = 0, maxChunkMs = 0, underruns = 0, queued = 0, prepMs = nil }
M.log = {}

local cacheRef, doc, docTried, soundDoc
local thread, inC, outC, engine
local source
local banksSent = {}
local cur = nil   -- { id, file, song, group, gen }
local gen = 0
local vol, volFrom, volTo, volT, volMs = 1, 1, 1, 0, 0
local fadeIn, fadeT = 0, 0
local printed = 0

local function now() return love and love.timer and love.timer.getTime() or os.clock() end
local function say(line)
  M.log[#M.log + 1] = line
  if printed < M.PRINT_CAP then printed = printed + 1; print("colosseum music: " .. line) end
end

function M.attach(cache)
  if cache and cache ~= cacheRef then
    cacheRef, doc, docTried, soundDoc = cache, nil, false, nil
    banksSent = {}
  end
end

function M.index()
  if doc ~= nil or docTried or not cacheRef then return doc or nil end
  docTried = true
  local ok, d = pcall(cacheRef.loadLua, cacheRef, M.INDEX)
  doc = ok and type(d) == "table" and d or nil
  local ok2, s = pcall(cacheRef.loadLua, cacheRef, SoundImport.PATH)
  soundDoc = ok2 and type(s) == "table" and s or nil
  return doc
end

local function startThread()
  if engine or thread then return true end
  if M.THREADED and love and love.thread and love.thread.newThread then
    -- the thread's code as a string (works with or without the game in love.filesystem)
    local code = love.filesystem and love.filesystem.read and love.filesystem.read("src/colosseum/MusicThread.lua")
    if not code and package.searchpath then
      local p = package.searchpath("src.colosseum.MusicThread", package.path)
      local f = p and io.open(p, "rb")
      if f then code = f:read("*a"); f:close() end
    end
    local ok, th = false, nil
    if code then ok, th = pcall(love.thread.newThread, code) end
    if ok and th then
      local tag = tostring(th):gsub("[^%w]", "")
      inC = love.thread.getChannel("colo_music_in_" .. tag)
      outC = love.thread.getChannel("colo_music_out_" .. tag)
      inC:clear(); outC:clear()
      -- the thread mirrors the main state's JIT (off on phones: measured that way)
      local jitOff = jit and jit.status and not jit.status() and "1" or "0"
      th:start("colo_music_in_" .. tag, "colo_music_out_" .. tag, M.FRAMES, M.AHEAD, jitOff, package.path)
      thread = th
      banksSent = {}
      say("thread started")
      return true
    end
  end
  engine = require("src.colosseum.MusicEngine").new()
  banksSent = {}
  say("no thread: rendering on the main thread")
  return true
end

local function send(msg)
  if engine then
    local ok, why = engine:handle(msg)
    if msg.cmd == "play" then M.stats.prepMs = engine.prepMs end
    if ok == false then say("engine: " .. tostring(why)) end
  elseif inC then inC:push(msg) end
end

local function ensureSource()
  if source or not (love and love.audio and love.audio.newQueueableSource) then return source end
  local ok, s = pcall(love.audio.newQueueableSource, 32000, 16, 2, M.BUFFERS)
  if ok and s and M.muffled then pcall(s.setFilter, s, { type = "lowpass", volume = 0.85, highgain = 0.10 }) end -- under1
  if ok then source = s end
  return source
end

local fresh = true
local function flush()
  if source then pcall(source.stop, source) end
  fresh = true
end

local function applyVolume()
  if not source then return end
  local f = fadeIn > 0 and math.min(1, fadeT / fadeIn) or 1
  source:setVolume(math.max(0, math.min(1, M.MASTER * vol * f)))
end

-- native 104
function M.request(id, fadeMs, v, cache)
  if cache then M.attach(cache) end
  M.stats.requests = M.stats.requests + 1
  local d = M.index()
  if not d then M.stats.failed = M.stats.failed + 1; say(("0x%x: no music index (re-import)"):format(id or -1)); return false, "no index" end
  local row = d.rows and d.rows[id]
  if not row then M.stats.failed = M.stats.failed + 1; say(("0x%x: no song row"):format(id or -1)); return false, "no row" end
  local target = (type(v) == "number" and v > 0) and math.min(1, v / 127) or 1
  if row.fx then
    M.stats.fx = M.stats.fx + 1
    if M.FX_STOPS_MUSIC then M.stop() end -- story62: 0x80165A44 with an effect row (byte 0 bit 0x40) and r6 = 1 (native 104) only plays it (0x80166A50): the music and its slot are left alone (native 105 replaces the ambient slot r13 - 0x5778 instead)
    say(("0x%x: an effect row (fx 0x%x) in the music's place"):format(id, row.id or 0))
    pcall(require("src.colosseum.ColosseumAudio").play, id, cacheRef)
    return true, "fx"
  end
  -- pt_c2 (user bug: no music in Miror B.'s hideout after loading a save, back only after a battle): the song's
  -- thread can be gone (it leaves after IDLE s without a ping - a long CONTINUE / room load - or on an error) while
  -- `cur` still names the song; the room's 104 of the SAME song then only "went on" in silence. Start it again.
  if cur and cur.id == id and M.RESTART_DEAD and not thread and not engine then
    M.stats.restarts = (M.stats.restarts or 0) + 1
    say(("0x%x: the song's thread is gone - starting it again"):format(id))
    cur = nil
  end
  if cur and cur.id == id then
    M.stats.same = M.stats.same + 1
    M.volume(v and target * 127 or 127, 300)
    say(("0x%x: %s goes on (volume %.2f)"):format(id, tostring(row.file), target))
    return true, "same"
  end
  if not row.file then M.stats.failed = M.stats.failed + 1; say(("0x%x: song %d has no file"):format(id, row.song or -1)); return false, "no file" end
  if not M.ENABLED then return false, "disabled" end
  local bankName = soundDoc and soundDoc.banks and soundDoc.banks[row.group]
  local brec = type(bankName) == "string" and soundDoc.banks[bankName]
  if not brec then M.stats.failed = M.stats.failed + 1; say(("0x%x: no bank for group %s"):format(id, tostring(row.group))); return false, "no bank" end
  local songBytes = cacheRef:read(SoundImport.DIR .. "songs/" .. row.file .. ".son")
  if not songBytes then M.stats.failed = M.stats.failed + 1; say(("0x%x: missing song file %s"):format(id, row.file)); return false, "no song" end
  startThread()
  if not banksSent[bankName] then
    local blob = cacheRef:read(brec.file)
    if not blob then M.stats.failed = M.stats.failed + 1; say("missing bank " .. tostring(brec.file)); return false, "no bank file" end
    send({ cmd = "bank", name = bankName, blob = blob })
    banksSent[bankName] = true
  end
  gen = gen + 1
  flush()
  send({ cmd = "play", gen = gen, bank = bankName, song = songBytes, songId = row.song, group = row.group, law = d.law })  -- r16: the synth's laws
  cur = { id = id, file = row.file, song = row.song, group = row.group, gen = gen, t0 = now() }
  vol, volMs = target, 0
  fadeIn, fadeT = math.max(0, (fadeMs or 0) / 1000), 0
  M.stats.plays = M.stats.plays + 1
  M.current, M.currentId = row.file, id
  say(("0x%x -> %s (song %d, group %d, volume %.2f, fade %d ms)"):format(id, row.file, row.song, row.group, target, fadeMs or 0))
  return true
end

-- native 109: the music's volume to v / 127 over ms
function M.volume(v, ms)
  if type(v) ~= "number" then return end
  volFrom, volTo, volT, volMs = vol, math.max(0, math.min(1, v / 127)), 0, math.max(0, (ms or 0) / 1000)
  if volMs == 0 then vol = volTo end
end

-- under1: the world below the water: the music as it sounds through it (OpenAL EFX; without it nothing changes)
function M.muffle(on)
  M.muffled = on and true or false
  if source and source.setFilter then
    if M.muffled then pcall(source.setFilter, source, { type = "lowpass", volume = 0.85, highgain = 0.10 }) else pcall(source.setFilter, source) end
  end
end
function M.stop()
  if cur then say(("stop %s"):format(tostring(cur.file))) end
  cur = nil
  gen = gen + 1
  send({ cmd = "stop" })
  flush()
  M.current, M.currentId = nil, nil
end

local function queue(sd, ms)
  local src = ensureSource()
  if not src then return false end
  if src:getFreeBufferCount() <= 0 then return false end
  if M.mixHook then sd = M.mixHook(sd) or sd end -- gfx: OPTIONS SOUND MONO (ColoAudioMix)
  src:queue(sd)
  M.stats.chunks = M.stats.chunks + 1
  M.stats.queued = M.stats.queued + 1
  M.stats.renderMs = M.stats.renderMs + (ms or 0)
  if (ms or 0) > M.stats.maxChunkMs then M.stats.maxChunkMs = ms end
  if not src:isPlaying() then
    if not fresh then M.stats.underruns = M.stats.underruns + 1 end
    fresh = false
    applyVolume()
    src:play()
  end
  return true
end

-- every frame (ColosseumAudio.update)
function M.update(dt)
  dt = dt or (love and love.timer and love.timer.getDelta()) or 0.016
  if volMs > 0 then
    volT = volT + dt
    local f = math.min(1, volT / volMs)
    vol = volFrom + (volTo - volFrom) * f
    if f >= 1 then volMs = 0 end
  end
  if fadeIn > 0 then fadeT = fadeT + dt end
  if thread then
    inC:push({ cmd = "ping" })
    local err = thread:getError()
    if err then say("thread error: " .. tostring(err)); thread = nil; engine = nil; return end
    local guard = 0
    while guard < 32 do
      guard = guard + 1
      local src = ensureSource()
      if src and src:getFreeBufferCount() <= 0 then break end
      local m = outC:pop()
      if m == nil then break end
      if m.kind == "chunk" then
        if cur and m.gen == cur.gen then queue(m.sd, m.ms) end
      elseif m.kind == "ack" then
        if m.cmd == "play" then
          M.stats.prepMs = m.prepMs
          say(("play ack: %s%s, samples ready in %.0f ms (%d decoded)"):format(m.ok and "ok" or "failed",
            m.why and (" " .. m.why) or "", m.prepMs or 0, m.decoded or 0))
        elseif not m.ok then say("thread: " .. tostring(m.cmd) .. " " .. tostring(m.why)) end
      elseif m.kind == "ended" then
        say("song ended")
        if cur and (m.gen == nil or m.gen == cur.gen) then M.endedId, M.endedCount = cur.id, (M.endedCount or 0) + 1 end -- front: the title waits for its music's end (0x801666bc)
      elseif m.kind == "error" or m.kind == "exit" then
        say("thread " .. m.kind .. ": " .. tostring(m.why))
        if m.kind == "exit" then
          thread = nil; banksSent = {}
          -- pt_c2: a song was playing when the thread left (no ping: a long load) - play it again at once
          if M.RESTART_DEAD and cur and m.why ~= "quit" then
            local again, v0 = cur, vol
            M.stats.restarts = (M.stats.restarts or 0) + 1
            say(("thread gone while 0x%x played: starting it again"):format(again.id or -1))
            cur = nil
            pcall(M.request, again.id, 0, nil, nil)
            vol, volMs = v0, 0
          end
          return
        end
      end
    end
  elseif engine and cur then
    local t0 = now()
    local guard = 0
    while guard < 8 and (now() - t0) * 1000 < M.MAIN_BUDGET_MS do
      guard = guard + 1
      local src = ensureSource()
      if not src or src:getFreeBufferCount() <= 0 then break end
      local sd, ms = engine:chunk(M.FRAMES)
      if not sd then break end
      queue(sd, ms)
    end
  end
  applyVolume()
end

-- harness view: the source's free buffers, playing, the chunks waiting
function M.debugState()
  return { free = source and source:getFreeBufferCount(), playing = source and source:isPlaying(),
    waiting = outC and outC:getCount(), threaded = thread ~= nil, volume = source and source:getVolume(),
    tell = source and source:tell("samples") }
end

-- the field closed: stop and let the thread go
function M.shutdown()
  M.stop()
  if inC then inC:push({ cmd = "quit" }) end
  thread, engine = nil, nil
  banksSent = {}
end

function M.summary()
  local s = M.stats
  if s.chunks > 0 then s.cpu = s.renderMs / (s.chunks * M.FRAMES / 32) * 100 end
  return ("music: requests %d plays %d same %d fx %d failed %d chunks %d (render %.1f ms total, max %.1f ms per %d frames) underruns %d current %s"):format(
    s.requests, s.plays, s.same, s.fx, s.failed, s.chunks, s.renderMs, s.maxChunkMs, M.FRAMES, s.underruns, tostring(M.current))
end

function M._reset()
  M.shutdown()
  cacheRef, doc, docTried, soundDoc = nil, nil, false, nil
  source, cur, gen = nil, nil, 0
  vol, volFrom, volTo, volT, volMs, fadeIn, fadeT = 1, 1, 1, 0, 0, 0, 0
  printed = 0
  M.log = {}
  M.stats = { requests = 0, plays = 0, same = 0, fx = 0, failed = 0, chunks = 0, renderMs = 0, maxChunkMs = 0, underruns = 0, queued = 0, prepMs = nil }
end

return M
