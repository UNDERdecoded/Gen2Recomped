-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro6): THE MUSIC AND SOUND CUES. Every id here is a row of the PLAYER'S OWN disc
-- sound table, played at run time (ColosseumMusic for songs, ColosseumAudio for effects); nothing of the disc is in the
-- repo. The songs were chosen from the disc's 79 song rows by their names, lengths and energy profiles (rendered in the
-- round's kit, docs/colosseum/CPLUS_INTRO.md 4). The effects are the battle moves' own sounds (the wzx_* sequences'
-- sound records), picked by what the move is (Psychic, Explosion, Shadow Rush, Reflect, ...).
--   M.SE      named effects (CpiShots.SOUND points its keys here)
--   M.CUES    per shot: { t = local seconds, song = id | stop = true | vol = 0..127, fade = ms, se = name, gain }
--   M.step(pl, shotId, t0, t1)   fires the cues with t0 < t <= t1 (t0 = -1 when the shot starts)
--   M.fade(ms) / M.stop()        skip fade / hand-over
-- Original code. -- cpintro6

local M = {}
M.OFF = false
M.stats = { songs = 0, se = 0, log = {} }

-- the effects: game sound ids (common_rel's sound table) by what they are
M.SE = {
  zap = 0x41,        -- a short electric zap (snd_se; round 2's pick)
  clank = 0x44,      -- a metal clank (snd_se; round 2's pick)
  whoosh = 0x77,     -- AEROBLAST's rush (2.7 s): a body tearing through the air
  rush = 0x96,       -- AEROBLAST's launch (19 voices, 2.5 s): the helix's take-off
  lockon = 0x169,    -- LOCK-ON's targeting chirp (1.0 s): the drones acquire Mew / the lab consoles
  lattice = 0x1ff,   -- THUNDER WAVE's hit crackle (2.5 s): the stasis lattice snapping shut
  tractor = 0x4aa,   -- ZAP CANNON's charge (3.0 s): the tractor column's hum
  psywave = 0x472,   -- PSYCHIC's hit (2.8 s): Mewtwo's psychic wave
  psycast = 0x443,   -- PSYCHIC / CONFUSION's cast (2.9 s): a telekinetic throw
  slam = 0x3ed,      -- EARTHQUAKE's strike (1.0 s): a pylon driven into the ice
  damper = 0x155,    -- DISABLE's cast (1.7 s): the damper field rising
  blast = 0x1a5,     -- SELFDESTRUCT's burst (1.2 s): a drone / console blowing up
  bubble = 0x143,    -- BUBBLE (3.2 s): the containment fluid
  aura = 0x47e,      -- a SHADOW POKeMON's aura (the battle's Shadow entry sound, 4.0 s): the conversion takes hold
  pump = 0x471,      -- FUTURE SIGHT's cast (2.2 s): the dark concentrate climbing the feed lines
  glare = 0x148,     -- MEAN LOOK (2.9 s): Mewtwo's red eye opens
  crack = 0x4a2,     -- ROCK SMASH's crack (0.4 s): the glass cracking
  shatter = 0x111,   -- ROCK SMASH's hit (1.4 s): the tubes bursting
  alarm = 0x219,     -- SCREECH (1.2 s): the alarm's wail
  barrier = 0x220,   -- REFLECT (3.6 s): Mewtwo's psychic barrier
  shot = 0x9f,       -- SIGNAL BEAM's hit (1.4 s): the guards' fire on the barrier
  darkbeam = 0x4b8,  -- SHADOW RUSH (2.8 s): the dark beam through the reactor core
  boom = 0x1ae,      -- EXPLOSION (3.5 s): the core, the split
  boom2 = 0x1a8,     -- EXPLOSION's second voice / SELFDESTRUCT's hit (1.7 s): the chain explosions
  boomFar = 0x1ce,   -- EXPLOSION's hit (2.1 s): a far blast
  rumble = 0x3ee,    -- EARTHQUAKE's hit (3.5 s): the hull groaning / the ground shaking
  shear = 0x1a4,     -- SELFDESTRUCT's long tail (3.2 s): the rotor ring tearing away
  clash = 0x1eb,     -- PSYCHO BOOST's hit (8 voices, 1.7 s): the helix's clashes
}

-- the songs (rows of the disc's music table; names from the disc's song files)
M.SONG = {
  mystery = 0x44b,   -- shinpi_song: soft and sparse (RMS 0.06-0.47) - Mew above the clouds, the sealed tubes
  hunt = 0x3fa,      -- ev_snatch_song: the snag-event theme, steady drive (0.75-0.98) - the capture
  wind = 0x22,       -- wind_atmos_loop_song: wind only - the glacier at night, the desert years later
  shadow = 0x46b,    -- ev_shadow_song: the Shadow-making event theme, climbing (0.70 -> 1.20) - the Aerie and the conversion
  berserk = 0x49f,   -- hyper_shiccho_song: the Hyper-mode sting - Mewtwo's red eye
  crisis = 0x4d3,    -- ev_kinpaku_song: "tension", flat-out (1.05-1.16 all through) - the breakout and the fall
  final = 0x496,     -- jyakira_song: the last boss's theme, the loudest and widest (peaks 1.59) - the helix and the split
  coda = 0x4bb,      -- end_ev_2_song: a 12 s ending piece that resolves - the title card
}

local S, G = M.SE, M.SONG
M.CUES = {
  ["1.1"] = { { t = 0, song = G.mystery, fade = 2500 }, { t = 1.3, se = "whoosh", gain = 0.45 }, { t = 4.6, se = "whoosh", gain = 0.35 } },
  ["1.2"] = { { t = 0, song = G.hunt, fade = 600 }, { t = 3.0, se = "lockon", gain = 0.7 } },
  ["1.3"] = { { t = 0.4, se = "lockon", gain = 0.5 } },
  ["1.4"] = { { t = 0.3, se = "tractor", gain = 0.55 } },
  ["1.5"] = { { t = 0, song = G.wind, fade = 900 } },
  ["1.6"] = { { t = 0, song = G.hunt, fade = 300 } },
  ["1.7"] = { { t = 0.2, se = "tractor", gain = 0.5 } },
  ["1.8"] = { { t = 0, song = G.mystery, fade = 1600, vol = 100 }, { t = 0.4, se = "bubble", gain = 0.45 } },
  ["2.1"] = { { t = 0, song = G.shadow, fade = 1500 } },
  ["2.2"] = { { t = 1.4, se = "lockon", gain = 0.3 }, { t = 3.6, se = "lockon", gain = 0.25 } },
  ["2.3"] = { { t = 0.5, se = "pump", gain = 0.6 }, { t = 0.9, se = "aura", gain = 0.7 }, { t = 2.7, se = "aura", gain = 0.85 }, { t = 4.4, se = "bubble", gain = 0.35 } },
  ["2.4"] = { { t = 0, song = G.berserk, fade = 150 }, { t = 0.25, se = "glare", gain = 0.85 } },
  ["2.5"] = { { t = 0.9, song = G.crisis, fade = 0 }, { t = 1.7, se = "alarm", gain = 0.45 }, { t = 3.7, se = "alarm", gain = 0.4 } },
  ["3.1"] = { { t = 0.3, se = "alarm", gain = 0.35 }, { t = 0.6, se = "barrier", gain = 0.8 }, { t = 2.6, se = "alarm", gain = 0.3 }, { t = 4.8, se = "alarm", gain = 0.3 } },
  ["3.2"] = { { t = 0.4, se = "alarm", gain = 0.3 } },
  ["3.3"] = { { t = 0.2, se = "rumble", gain = 0.8 }, { t = 3.4, se = "rumble", gain = 0.6 } },
  ["4.1"] = { { t = 0, song = G.final, fade = 300 }, { t = 0.3, se = "rush", gain = 0.6 } },
  ["4.2"] = { { t = 0.6, se = "whoosh", gain = 0.7 } },
  ["4.3"] = { { t = 0, vol = 40, fade = 1800 }, { t = 4.2, vol = 0, fade = 2000 } },
  ["4.4"] = { { t = 0, song = G.wind, fade = 1500 } },
  ["4.5"] = { { t = 0.4, song = G.coda, fade = 700, vol = 105 } },
}

-- cpintro12: THE CHASES' PERCUSSION. Each beast chase ducks the snag theme (vol 84) under a synthesized drum layer
-- (CpiDrums: groove on a tempo grid, a taiko on each camera cut, an impact on each hit, a taiko roll from the brake into
-- the hard cut); the fight that follows brings the song back up. cuts / hits / slow-mo windows = CpiChase's camera
-- set-ups, M.BEAT impacts and Anime.slow windows below 1x.
local Drums = require("src.colosseum.plus.intro.CpiDrums")
M.CHASE = {
  -- cpintro15: + the crew close-ups (CpiChase.CU: a cut in and a slow-mo window each; a taiko marks the drop)
  ["1.4a0"] = { dur = 10, bpm = 152, cuts = { 2.2, 3.0, 3.7, 5.0, 6.5, 8.2 }, hits = { 4.72, 7.05 }, slow = { { 3.0, 3.7 }, { 5.3, 5.7 }, { 6.75, 7.05 } }, brake = 9.0 },
  ["1.4b0"] = { dur = 10, bpm = 144, cuts = { 2.0, 2.85, 3.45, 4.75, 6.0, 7.5 }, hits = { 2.15, 2.6, 3.05, 4.25, 5.15 }, slow = { { 2.85, 3.45 }, { 3.55, 3.95 }, { 6.3, 6.5 } }, brake = 9.0 },
  ["1.4c0"] = { dur = 10, bpm = 156, cuts = { 2.0, 2.6, 3.6, 5.3, 6.6, 8.3 }, hits = { 3.1, 5.0, 5.9 }, slow = { { 2.0, 2.6 }, { 4.45, 4.85 } }, brake = 9.0 },
}
for id, spec in pairs(M.CHASE) do
  local list = { { t = 0, vol = 84, fade = 500 } }
  for _, c in ipairs(Drums.pattern(spec)) do list[#list + 1] = c end
  M.CUES[id] = list
end
for _, id in ipairs({ "1.4a", "1.4b", "1.4c" }) do M.CUES[id] = M.CUES[id] or { { t = 0, vol = 127, fade = 700 } } end

-- cpintro15: PER-EFFECT TRIMS. USER 2026-12-26: "A few of the game's own sound effects peak loud in Entei's chase." The
-- disc effects are mastered near full scale; stacked (three mortars inside 1 s, a flame over a clank) they summed to the
-- mix's full scale in 1.4b0 / 1.4b / 1.4a (kit cplus/intro15 mix0: 6 events > -0.5 dBFS, se layer 0.93-0.99). A gain per
-- effect id per shot (x the call's own gain) brings each one down where it stacks; CpIntro's shot sound and M.play both
-- go through M.trim. Effects not listed keep their gain.
M.TRIM = {
  ["1.4a0"] = { [0x9f] = 0.7, [0x77] = 0.8 }, -- (three dart shots inside 0.8 s)
  ["1.4c0"] = { [0x143] = 0.7, [0x77] = 0.85 }, -- (the buoy splashes stack)
  ["1.4a"] = { [0x472] = 0.55, [0x4aa] = 0.6, [0x1ff] = 0.6, [0x1a5] = 0.8, [0x1ce] = 0.75, [0x9f] = 0.85 },
  ["1.4b0"] = { [0x1ce] = 0.5, [0x44] = 0.6, [0x1a8] = 0.7, [0x1a5] = 0.7, [0x77] = 0.8, [0x9f] = 0.8, [0x96] = 0.85 },
  ["1.4b"] = { [0x1ce] = 0.5, [0x3ed] = 0.55, [0x44] = 0.6, [0x1a8] = 0.65, [0x1a5] = 0.7, [0x1ff] = 0.7 },
}
function M.trim(shotId, id, gain)
  local T = shotId and M.TRIM[shotId]
  local k = T and type(id) == "number" and T[id] or 1
  if k == 1 then return gain end
  return (type(gain) == "number" and gain or 1) * k
end

local function music() return require("src.colosseum.ColosseumMusic") end
local function cacheOf(pl) return pl and pl.pf and pl.pf.cache end

function M.play(pl, name, gain)
  local id = type(name) == "number" and name or S[name]
  if not id or M.OFF then return false end
  do local sh = pl and pl.shot and pl:shot(); gain = M.trim(sh and sh.id, id, gain) end -- cpintro15
  M.stats.se = M.stats.se + 1
  do local F5 = package.loaded["src.colosseum.plus.intro.CpcFx5"]; if F5 and F5.onFx then F5.emit("se", id, nil, gain) end end -- cptrail5: a cue's sound for a recorder (onFx nil in the game)
  local ok = pcall(function() require("src.colosseum.ColosseumAudio").play(id, cacheOf(pl), gain) end)
  return ok
end

local function fire(pl, c, shotId)
  local log = M.stats.log
  if c.song then
    M.stats.songs = M.stats.songs + 1
    pcall(function() music().request(c.song, c.fade or 0, c.vol or 127, cacheOf(pl)) end)
    if #log < 64 then log[#log + 1] = ("%s %.1f song 0x%x"):format(shotId, c.t, c.song) end
  elseif c.stop then
    pcall(function() music().stop() end)
  elseif c.vol then
    pcall(function() music().volume(c.vol, c.fade or 0) end)
    if #log < 64 then log[#log + 1] = ("%s %.1f vol %d"):format(shotId, c.t, c.vol) end
  end
  if c.se then
    M.play(pl, c.se, c.gain)
    if #log < 64 then log[#log + 1] = ("%s %.1f se %s"):format(shotId, c.t, c.se) end
  end
  if c.drum then M.stats.drums = (M.stats.drums or 0) + 1; Drums.play(c.drum, c.gain) end -- cpintro12 (counted, not logged: ~40 a chase)
end

function M.step(pl, shotId, t0, t1)
  if M.OFF then return end
  local list = M.CUES[shotId]
  if not list then return end
  for _, c in ipairs(list) do
    if c.t > t0 and c.t <= t1 then fire(pl, c, shotId) end
  end
end

-- an effect is mixed (MusyX) the first time it plays: 20-160 ms with the JIT off (phones). The cinematic renders its
-- effects ahead, one per frame from its first frame (the opening's black fade-in), so no shot hitches on a first sound.
function M.prewarmStep(pl)
  if M.OFF then return true end
  pcall(Drums.buildStep) -- cpintro12: the chases' drums built alongside, one a step (6 drums, well inside the effect queue)
  local q = pl.cueWarm
  if q == nil then
    q = {}
    local seen = {}
    for _, id in pairs(S) do if not seen[id] then seen[id] = true; q[#q + 1] = id end end
    table.sort(q)
    pl.cueWarm = q
  end
  local id = table.remove(q, 1)
  if not id then return true end
  pcall(function() require("src.colosseum.ColosseumAudio").prewarm({ id }, cacheOf(pl)) end)
  return #q == 0
end

function M.fade(ms) if not M.OFF then pcall(function() music().volume(0, ms or 600) end) end end
function M.stop() pcall(function() music().stop() end) end

-- tests: every cue names a known effect / a song id, in time order, inside its shot
function M.check(shots)
  local bad = {}
  for id, list in pairs(M.CUES) do
    local last = -1
    local dur = shots and shots[id] and shots[id].dur
    for _, c in ipairs(list) do
      if c.se and not S[c.se] then bad[#bad + 1] = id .. " se " .. tostring(c.se) end
      if c.drum and not Drums.DRUM[c.drum] then bad[#bad + 1] = id .. " drum " .. tostring(c.drum) end -- cpintro12
      if c.t < last then bad[#bad + 1] = id .. " order" end
      if dur and c.t >= dur then bad[#bad + 1] = id .. " late" end
      last = c.t
    end
  end
  return bad
end

return M
