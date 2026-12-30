-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM: HEART OF ORRE CINEMATICS (cptrail7): THE CUTSCENES' OWN SOUND EFFECTS IN THE GAME. USER 2026-12-27: "Now go
-- through making more sounds for our animations and cutscenes and fit them to the animations effects etc like gunshots,
-- explosions, and more". The cutscene code reports each visible action through CpcFx5.emit (a craft fires, a shot lands,
-- a craft / drone blows up, a tether snaps, a legendary attacks / faints, a capture device closes / bursts / locks, the
-- winch lifts, lightning strikes, the mine's press slams / rocks fall / the cart lurches). This module turns each event
-- into one of the ORIGINAL synthesized effects in src/colosseum/plus/data/sfx/cp7_<name>.wav (made by
-- tools/colosseum_plus/assets/make_cine_sfx_cptrail7.py - oscillators + seeded noise, nothing recorded, nothing from a
-- disc) and plays it through LOVE's mixer at the game's own SFX volume (ColosseumAudio.VOLUME = the options' SFX slider;
-- silent when ColosseumAudio.ENABLED is false). The disc's own move sounds the cutscenes already play ("se" events) are
-- left alone (never doubled).
--   M.pick(kind, sub, size)       -> name, gain, pitch (nil when the event has no game sound)
--   M.play(kind, sub, pos, size)  plays it (false when off / no audio / unknown / rate-limited); nil-safe everywhere
--   M.prewarmStep()               loads the next effect file (true when all are loaded) - optional, files load lazily
--   M.EVENTS                      every (kind, sub) the cutscenes emit -> effect name (tests: each has a file)
-- Original code. -- cptrail7

local M = {}
M.OFF = false
M.DIR = "src/colosseum/plus/data/sfx/"
M.MIX = 0.55        -- (the cutscenes' music plays at the song's level; the effects sit just under the disc move sounds)
M.MAX_VOICES = 10   -- at most this many of our effects at once (a volley of shots + an explosion stays clean)
M.GAP = 0.05        -- (s) the same effect is not restarted inside this window
M.data, M.src = {}, {}
M.stats = { played = 0, skipped = 0, loaded = 0, err = nil }

M.NAMES = { "beam_hum", "cannon", "capture_lock", "cart", "charge", "darkshot", "debris", "explode_big", "explode_small",
  "flap", "freeze", "harpoon", "impact", "impact_heavy", "land", "laser", "lattice", "missile", "net_drop", "netgun",
  "pod_close", "press_slam", "psy_burst", "pulse", "roar", "rockfall", "rumble", "shatter", "snap", "spark", "steam",
  "tether_lock", "thud", "thunder", "torpedo", "volley", "whoosh", "winch" }

-- kind -> sub -> { effect, gain }; sub "*" = the kind's default
M.EVENTS = {
  fire = { missile = { "missile", 0.8 }, net = { "netgun", 0.8 }, nets = { "netgun", 0.75 }, harpoon = { "harpoon", 0.8 },
    torpedo = { "torpedo", 0.85 }, volley = { "volley", 0.6 }, ambush = { "volley", 0.6 }, laser = { "laser", 0.6 },
    charge = { "charge", 0.5 }, cannon = { "cannon", 0.9 }, pulse = { "pulse", 0.7 }, shadow = { "darkshot", 0.7 }, ["*"] = { "laser", 0.55 } },
  impact = { missile = { "explode_small", 0.8 }, torpedo = { "explode_small", 0.8 }, cannon = { "impact_heavy", 1.0 },
    harpoon = { "impact", 0.7 }, net = { "impact", 0.5 }, nets = { "impact", 0.55 }, pulse = { "impact", 0.6 },
    shadow = { "impact", 0.65 }, volley = { "impact", 0.6 }, ambush = { "impact", 0.6 }, ["*"] = { "impact", 0.6 } },
  explode = { craft = { "explode_big", 1.0 }, core = { "explode_big", 1.0 }, drone = { "explode_small", 0.85 },
    chain = { "explode_small", 0.8 }, far = { "explode_small", 0.55 }, ["*"] = { "explode_small", 0.8 } },
  snap = { ["*"] = { "snap", 0.8 } },
  flap = { ["*"] = { "flap", 0.5 } },
  land = { ["*"] = { "land", 0.75 } },
  roar = { ["*"] = { "roar", 0.75 } },        -- (sub = the species: its voice pitch)
  special = { ["*"] = { "psy_burst", 0.7 } },
  faint = { ["*"] = { "thud", 0.85 } },
  capture = { lattice = { "lattice", 0.7 }, struggle = { "lattice", 0.7 }, net = { "net_drop", 0.75 },
    tether = { "tether_lock", 0.7 }, pod = { "pod_close", 0.8 }, freeze = { "freeze", 0.75 }, ["*"] = { "lattice", 0.65 } },
  burst = { ["*"] = { "shatter", 0.85 } },
  lock = { ["*"] = { "capture_lock", 0.7 } },
  lift = { ["*"] = { "winch", 0.55 } },
  thunder = { ["*"] = { "thunder", 0.6 } },
  beam = { ["*"] = { "beam_hum", 0.4 } },
  whoosh = { ["*"] = { "whoosh", 0.55 } },
  mach = { press = { "press_slam", 0.8 }, cart = { "cart", 0.75 }, ["*"] = { "press_slam", 0.6 } },
  steam = { ["*"] = { "steam", 0.5 } },
  debris = { rock = { "rockfall", 0.8 }, timber = { "debris", 0.7 }, ["*"] = { "debris", 0.6 } },
  spark = { ["*"] = { "spark", 0.6 } },
  rumble = { ["*"] = { "rumble", 0.7 } },
}

local function clamp(x, a, b) return x < a and a or (x > b and b or x) end

-- a legendary's voice pitch by species (a stable 0.78..1.22 from the name: big ones lower)
local LOW = { groudon = 0.72, kyogre = 0.74, rayquaza = 0.8, lugia = 0.82, regirock = 0.78, registeel = 0.8, regice = 0.84,
  hooh = 0.9, entei = 0.86, raikou = 0.92, suicune = 0.98, latias = 1.2, latios = 1.12, celebi = 1.28, jirachi = 1.3,
  mew = 1.32, mewtwo = 1.0, deoxys = 1.05, articuno = 1.15, zapdos = 1.08, moltres = 1.1 }
function M.pitchOf(sub)
  if type(sub) ~= "string" then return 1 end
  local p = LOW[sub:lower()]
  if p then return p end
  local h = 0
  for i = 1, #sub do h = (h * 31 + sub:byte(i)) % 997 end
  return 0.78 + (h % 45) / 100
end

function M.pick(kind, sub, size)
  if kind == "se" then return nil end -- (the disc's own cue sounds already play in the game)
  local T = M.EVENTS[kind]
  if not T then return nil end
  local e = (sub ~= nil and T[sub]) or T["*"]
  if not e then return nil end
  local gain = e[2] * clamp(0.75 + 0.25 * (tonumber(size) or 1), 0.6, 1.25)
  local pitch = 1
  if kind == "roar" or kind == "special" or kind == "faint" then pitch = M.pitchOf(sub) elseif kind == "flap" or kind == "land" then pitch = clamp(1.25 - 0.08 * (tonumber(size) or 1), 0.7, 1.3) end
  return e[1], clamp(gain, 0, 1), pitch
end

local function now() return (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock() end

function M.load(name)
  if M.data[name] ~= nil then return M.data[name] ~= false end
  local ok, sd = pcall(function() return love.sound.newSoundData(M.DIR .. "cp7_" .. name .. ".wav") end)
  if ok and sd then
    M.data[name] = sd
    local okS, src = pcall(function() return love.audio.newSource(sd, "static") end)
    M.src[name] = okS and src or nil
    M.stats.loaded = M.stats.loaded + 1
    return M.src[name] ~= nil
  end
  M.data[name] = false; M.stats.err = tostring(sd)
  return false
end

function M.prewarmStep()
  if M.OFF or not (love and love.sound and love.audio) then return true end
  for _, n in ipairs(M.NAMES) do if M.data[n] == nil then M.load(n); return false end end
  return true
end

local live, last = {}, {}
function M.play(kind, sub, pos, size)
  if M.OFF or not (love and love.sound and love.audio and love.audio.newSource) then return false end
  local name, gain, pitch = M.pick(kind, sub, size)
  if not name then return false end
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  if okA and type(A) == "table" and A.ENABLED == false then return false end
  local vol = ((okA and type(A) == "table" and tonumber(A.VOLUME)) or 0.8) * gain * (M.MIX or 1)
  if vol <= 0.001 then return false end
  local t = now()
  if last[name] and t - last[name] < M.GAP then M.stats.skipped = M.stats.skipped + 1; return false end
  for i = #live, 1, -1 do local c = live[i]; local okP, pl = pcall(c.isPlaying, c); if not okP or not pl then table.remove(live, i) end end
  if #live >= M.MAX_VOICES then M.stats.skipped = M.stats.skipped + 1; return false end
  if not M.load(name) then return false end
  local src = M.src[name]
  local ok = pcall(function()
    local c = src:clone(); c:setVolume(clamp(vol, 0, 1)); if pitch and pitch ~= 1 then c:setPitch(pitch) end; c:play()
    live[#live + 1] = c
  end)
  if ok then last[name] = t; M.stats.played = M.stats.played + 1 end
  return ok
end

function M.stop()
  for i = #live, 1, -1 do pcall(function() live[i]:stop() end); live[i] = nil end
end

return M
