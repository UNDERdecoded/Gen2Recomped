-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-8 (-- xdcut8): the sound natives the scenes call that were only logged - 47.23 / 47.24 /
-- 47.25 / 47.27 / 47.31 - and 45.31 (a room object's clip, D6_fort_5F crane_move). Installed from XdCut1.install
-- after XdCut10. Env XDCUT8SND=0 = before (logged only / 45.31 missing).
-- FROM CODE (start.dol USA; class 47 = 0x801B959C, its table 0x8040BA58 for 16..33; class 45 = 0x801BA334, table
-- 0x8040BAA0; args: top(1) = the first argument = the LAST value pushed):
--   * 47.23 (song, t, volume) = 0x801C5BE0: the field's SONG change - t (an int) / 1000 -> seconds, the current song
--     faded (0x80183418) and the new one started (0x80184DFC); answers a byte. Scripts: D2_cloud_1 / 2 (arg song),
--     D1_labo_B2 (873, 0, 127).
--   * 47.24 (sound, t, ?) = 0x80183418 -> 0x80184BF0: the sound's row (r13-0x73FC, 12 bytes) checked, then
--     0x80185D98 = fade it out over t ms. D5_factory_1F (1372, 500, ...). Answers 1.
--   * 47.25 (sound, t, ?, volume) = 0x801836A0: 0x80183838 then 0x80183768 (r6 = 1) - 47.16's player
--     (0x80183744 -> 0x80183768) with a start: a sound with a fade-in. D1_labo_B1 / B2 (1471, 1000, 0, 127).
--   * 47.27 () = 0x80183168: a bare blr in the retail build (returns whatever r3 held) -> the port answers 0.
--   * 47.31 (sound) = 0x801831D0: while 0x80184C74(sound) == 2 (playing) wait a frame (0x801034E8) - wait for the
--     sound to end. D1_labo_B2 (873), D4_tower_1F_3 (27).
--   * 45.31 (object, clip, loop) = 0x801C93E8: the object's clip from frame 0.0 at rate 0.5 (r2-0x5630 / -0x562C),
--     its material clip the same, loop = arg 3 ~= 0; answers 1 - 45.19 (object, clip, frame, loop) with frame 0.
-- PORT: songs go to XdMusic (its stream rows), other ids to Xd19Audio's effect player. 47.24 fades the song when it
--   is the one playing, else stops the effect. 47.31 waits while Xd19Audio says the effect is still playing, capped
--   at M.WAIT_CAP seconds (RECONSTRUCTED cap: a lost sound never hangs a scene). 45.31 hands 45.19 (id, clip, 0, loop).

local M = { ON = os.getenv("XDCUT8SND") ~= "0" }
M.WAIT_CAP = 8
M.stats = { song = 0, fx = 0, fade = 0, waits = 0, clip31 = 0, miss = 0 }

local function top(n, k) return n and n.top and n.top(k) or nil end
local function num(n, k)
  local v = top(n, k)
  return v and type(v.v) == "number" and v.v or 0
end

-- pure: a script volume (0..127) -> 0..1
function M.gain(vol)
  local v = tonumber(vol) or 127
  if v <= 0 then return 0 end
  return math.min(1, v / 127)
end

-- play a sound id: a song row -> XdMusic, else an effect. Returns "song" / "fx" / nil
function M.playId(cache, id, vol)
  if not cache or not id or id <= 0 then return nil end
  local okM, played = pcall(require("src.xd.XdMusic").play, cache, id, vol)
  if okM and played then M.stats.song = M.stats.song + 1; return "song" end
  local okA, X19 = pcall(require, "src.xd.Xd19Audio")
  if okA and X19 and X19.play then
    local okP, r = pcall(X19.play, cache, id, M.gain(vol))
    if okP and r then M.stats.fx = M.stats.fx + 1; return "fx" end
  end
  M.stats.miss = M.stats.miss + 1
  return nil
end

-- an n.top-shaped view of other arguments (45.31 -> 45.19)
function M.args(list)
  return { top = function(k) return list[k] end }
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[47] = nat[47] or {}
  local c = nat[47]
  local cache = function() return s.f and s.f.cache end
  local log = function(line) if s.log then pcall(s.log, s, "xdcut8: " .. line) end end
  c[23] = function(_, _, n)
    local id, vol = math.floor(num(n, 1)), num(n, 3)
    local r = M.playId(cache(), id, vol)
    if r == "song" then s.song = id end
    log(("47.23 song %d t %d vol %d -> %s"):format(id, num(n, 2), vol, tostring(r)))
    return r and 1 or 0
  end
  c[24] = function(_, _, n)
    local id, ms = math.floor(num(n, 1)), num(n, 2)
    M.stats.fade = M.stats.fade + 1
    local XM = require("src.xd.XdMusic")
    local okS, st = pcall(XM.streamOf, cache(), id)
    if okS and st and s.song == id then pcall(XM.fadeOut, math.max(0, ms) / 1000); s.song = nil
    else pcall(function() require("src.xd.Xd19Audio").stop(id) end) end
    log(("47.24 fade %d over %d ms"):format(id, ms))
    return 1
  end
  c[25] = function(_, _, n)
    local id, vol = math.floor(num(n, 1)), num(n, 4)
    local r = M.playId(cache(), id, vol)
    if r == "song" then s.song = id end
    log(("47.25 sound %d t %d vol %d -> %s"):format(id, num(n, 2), vol, tostring(r)))
    return 1
  end
  c[27] = function() return 0 end -- CODE: a bare blr
  c[31] = function(_, th, n)
    local id = math.floor(num(n, 1))
    M.stats.waits = M.stats.waits + 1
    if not (s.wait and th) then return 0 end
    local A = require("src.colosseum.ColosseumAudio")
    return s:wait(th, "sound31", nil, function(w)
      w.t = (w.t or 0) + 1 / 60
      if w.t >= M.WAIT_CAP then return true end
      local okP, playing = pcall(function() return A.isPlaying and A.isPlaying(id) end)
      return not (okP and playing)
    end)
  end
  nat[45] = nat[45] or {}
  if not nat[45][31] then
    nat[45][31] = function(vm, th, n)
      local o19 = nat[45][19] -- looked up now: later installers wrap 45.19
      if not o19 then return 0 end
      M.stats.clip31 = M.stats.clip31 + 1
      local z = {}
      for k, v in pairs(top(n, 3) or {}) do z[k] = v end
      z.v = 0
      o19(vm, th, M.args({ top(n, 1), top(n, 2), z, top(n, 3) }))
      return 1
    end
  end
end

function M.install(XS)
  if XS._xdcut8snd then return end
  XS._xdcut8snd = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.summary()
  local t = M.stats
  return ("xdcut8 snd: song %d fx %d fade %d waits %d 45.31 %d miss %d"):format(t.song, t.fx, t.fade, t.waits, t.clip31, t.miss)
end

return M
