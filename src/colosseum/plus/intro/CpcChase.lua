-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM: HEART OF ORRE - POST-CREDITS MONTAGE: THE CHASES (cpchase1b). The user (2026-12-26): "Can we add a chase scene
-- for all of them in anime live action style?" - all sixteen, FULL chases (~10 s each). Each legendary's capture is now
-- CHASE -> fight -> hurt -> faint -> capture: a chase shot ("<id>_chase", this file) plays right before its CpcBeat beat
-- and hard-cuts into it (the beat's fade-in and location card are dropped: params.chased; the card reads on the chase).
-- Per legendary (M.CH): a path through its own place (CpcWorld terrain, kept clear of the dressing: the path's keep-out
-- points join the beat's keep list before the place is built) ending on the beat's mark facing the beat's way; the
-- hunters' craft (CpiChase's hover-bikes / jet boats / gunships, CpiSet2 drones; subs = dark gunships) following it; and a
-- timeline of near-miss shots (nets, harpoons, missiles, torpedoes), grapple tethers it snaps, leaps, barrel rolls and its
-- COUNTER-ATTACK (its own attack clip + its element) that downs one craft. Moving cameras per cut (side tracking, front
-- dolly, pursuit, over a hunter's shoulder, a fixed pass with a whip pan, aerial), live-action anime accents (speed lines,
-- hit-stop, slow-mo near misses, crash zooms, flashes, handheld shake). Runners: a procedural biped stride over the idle clip
-- (CpiRig aim ops), grounded on their lowest posed vertex (spec.ground) + a contact shadow; fliers / swimmers: their idle
-- (flight) clip, banking into turns and pitching with the climb. Clips only by motion-table role (CpcBeat.pose).
-- Original code. -- cpchase1b

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local World = require("src.colosseum.plus.intro.CpcWorld")
local Beat = require("src.colosseum.plus.intro.CpcBeat")
local Gait = require("src.colosseum.plus.intro.CpcGait") -- cpgait1: the realistic run / walk (Gait.OFF = the old stride, before sheets)
local Clips = require("src.colosseum.plus.intro.CpcClips") -- cpgait2: authored walk / run / sprint clips (Gait.CLIPS = false = cpgait1's procedural gait)
local Fx5 = require("src.colosseum.plus.intro.CpcFx5") -- cptrail5: weapon / explosion events for a recorder's sound mix (onFx nil in the game)
-- cptrail7: the emit sites test Fx5.on() (a recorder hook OR the game's own effect player, CpcSfx7) - the game hears them too
local M = {}
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor
local ramp = Cam.ramp
M.OFF = false
M.stats = { kills = 0, shots = 0, snaps = 0, craft = 0, craftOld = 0 } -- cpworld1: craft = drawn by CpiCraft, craftOld = the old code-built path
-- cpworld1 (user 2026-12-26: "The ships chasing are still very primitive polish the models add more details"): the hunter craft
-- are drawn by the shared detailed set (CpiCraft, cpintro12; require only). M.CRAFT = false -> the old code-built vehicles.
M.CRAFT = true
local okCraft, Craft = pcall(require, "src.colosseum.plus.intro.CpiCraft")
if not okCraft or type(Craft) ~= "table" then Craft = nil end
local function craftOn() return Craft ~= nil and M.CRAFT and Craft.USE ~= false end
-- cpchase2: the crew close-up per chase (CpcClose: the craft fills the frame, its Cipher crew acting)
local okClose, Close = pcall(require, "src.colosseum.plus.intro.CpcClose")
if not okClose or type(Close) ~= "table" then Close = nil end
M.SE_WHOOSH, M.SE_LOCKON = 0x77, 0x169 -- cpchase2: the close-up's rush / the drone's lock-on chirp (game sound ids)

-- gaits for the runners: hz = strides / s at vfull (u/s), reach = leg swing
M.GAIT = { groudon = { hz = 1.4, vfull = 26, reach = 0.5 }, regirock = { hz = 1.4, vfull = 16, reach = 0.45 }, regice = { hz = 1.4, vfull = 16, reach = 0.45 },
  registeel = { hz = 1.5, vfull = 17, reach = 0.45 }, deoxys = { hz = 2.2, vfull = 40, reach = 0.8 } }
-- vehicle scale (the montage's bodies are cinematic: an agent stands 17 u)
M.VK = { bike = 4.2, boat = 3.4, gunship = 2.6, sub = 2.2, drone = 1.2 }
M.VSIZE = { bike = 22, boat = 28, gunship = 40, sub = 34, drone = 10 } -- (their half-length at that scale: cameras and the body keep clear)

-- the chases. kind run | fly (fliers / swimmers / floaters); P = { t, dx, dy, dz } offsets from the beat's mark (the last key
-- = the mark, ~0.7 s before the end: it is cornered); hunt = { { veh, lag s, side u, up u } }; ev = { { t, kind, ... } }:
-- shot (i, "net"|"harpoon"|"missile"|"torpedo"), tether (i, dur), counter (i), jump (dur, height), roll (dur);
-- cams = { { t, mode, D, h, fov, side, i | lead } } (modes side / front / chase / ots / pass / aerial)
M.CH = {
  groudon = { dur = 10, kind = "run",
    P = { { 0, -210, 0, -40 }, { 1.5, -170, 0, -120 }, { 3, -90, 0, -165 }, { 4.5, 10, 0, -150 }, { 6, 90, 0, -90 }, { 7.2, 110, 0, -10 }, { 8.2, 60, 0, 40 }, { 8.9, 15, 0, 15 }, { 9.3, 0, 0, 0 } },
    hunt = { { "bike", 0.8, 34 }, { "bike", 1.1, -36 }, { "gunship", 1.5, 10, 70 } },
    ev = { { 2.0, "shot", 3, "harpoon" }, { 3.3, "tether", 3, 1.3 }, { 5.5, "counter", 1 }, { 6.5, "jump", 0.75, 14 }, { 7.9, "shot", 2, "net" } },
    cams = { { 0, "front", 130, 18, 46, 1 }, { 1.6, "side", 120, 8, 40, 1 }, { 3.1, "ots", 50, 14, 44, 1, 3 }, { 4.6, "chase", 140, 40, 44, -1 }, { 5.3, "side", 95, 4, 42, -1 }, { 6.3, "pass", 70, 2, 50, 1, 0.5 }, { 7.6, "aerial", 150, 0, 44 }, { 8.6, "front", 120, 10, 42, 1 } } },
  kyogre = { dur = 10, kind = "fly", swim = true,
    P = { { 0, 180, 30, -160 }, { 1.6, 120, 50, -200 }, { 3.2, 20, 40, -190 }, { 4.8, -80, 25, -120 }, { 6.2, -120, 35, -20 }, { 7.4, -70, 30, 50 }, { 8.4, -20, 8, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "sub", 0.9, 30, 10 }, { "sub", 1.3, -30, 16 }, { "drone", 0.6, 14, 18 } },
    ev = { { 2.4, "shot", 1, "torpedo" }, { 4.1, "counter", 2 }, { 5.6, "shot", 1, "net" }, { 6.8, "counter", 3 }, { 8.0, "tether", 1, 1.0 } },
    cams = { { 0, "chase", 150, 30, 48, 1 }, { 1.7, "side", 120, 6, 44, -1 }, { 3.4, "ots", 70, 10, 46, 1, 1 }, { 4.6, "front", 140, 10, 44, 1 }, { 5.8, "pass", 110, 0, 50, -1, 0.6 }, { 7.0, "side", 110, -4, 42, 1 }, { 8.3, "front", 120, 8, 44, -1 } } },
  latias = { dur = 10, kind = "fly",
    P = { { 0, -220, 20, 60 }, { 1.4, -150, 14, -20 }, { 2.8, -60, 30, -80 }, { 4.2, 40, 12, -60 }, { 5.4, 90, 40, 10 }, { 6.6, 40, 18, 80 }, { 7.8, -30, 10, 50 }, { 8.7, -8, 4, 12 }, { 9.3, 0, 0, 0 } },
    hunt = { { "bike", 0.7, 16 }, { "bike", 1.0, -18 }, { "drone", 0.5, 0, 20 } },
    ev = { { 2.0, "shot", 1, "net" }, { 3.5, "roll", 0.6 }, { 4.4, "counter", 3 }, { 6.0, "shot", 2, "net" }, { 7.2, "counter", 2 } },
    cams = { { 0, "front", 110, 8, 46, 1 }, { 1.5, "side", 80, 4, 42, 1 }, { 2.9, "chase", 90, 20, 44, -1 }, { 4.0, "ots", 30, 6, 46, -1, 1 }, { 5.0, "aerial", 110, 0, 42 }, { 6.2, "pass", 50, 2, 52, 1, 0.5 }, { 7.4, "side", 70, 2, 44, -1 }, { 8.5, "front", 90, 8, 42, 1 } } },
  latios = { dur = 10, kind = "fly",
    P = { { 0, 200, 40, -40 }, { 1.5, 130, 20, -110 }, { 3, 30, 12, -140 }, { 4.4, -70, 30, -90 }, { 5.8, -110, 16, 0 }, { 7, -60, 24, 70 }, { 8.2, -10, 10, 40 }, { 9.3, 0, 0, 0 } },
    hunt = { { "boat", 0.9, 22 }, { "boat", 1.2, -24 }, { "gunship", 1.6, 0, 50 } },
    ev = { { 1.9, "shot", 1, "net" }, { 3.2, "tether", 3, 1.2 }, { 4.8, "counter", 1 }, { 6.1, "roll", 0.6 }, { 7.0, "counter", 2 } },
    cams = { { 0, "side", 100, 6, 44, -1 }, { 1.6, "ots", 36, 8, 46, 1, 1 }, { 2.9, "front", 110, 4, 42, -1 }, { 4.4, "side", 80, 10, 40, 1 }, { 5.6, "chase", 100, 30, 46, 1 }, { 6.8, "pass", 60, 2, 52, -1, 0.5 }, { 8.0, "front", 90, 6, 42, 1 } } },
  lugia = { dur = 10.5, kind = "fly",
    P = { { 0, -260, 70, -120 }, { 1.8, -170, 40, -200 }, { 3.6, -30, 24, -210 }, { 5.2, 90, 50, -150 }, { 6.6, 140, 30, -40 }, { 7.8, 80, 20, 50 }, { 8.8, 20, 8, 30 }, { 9.8, 0, 0, 0 } },
    hunt = { { "gunship", 1.0, 40, 20 }, { "gunship", 1.4, -44, 30 }, { "drone", 0.6, 20, 24 } },
    ev = { { 2.2, "shot", 1, "missile" }, { 3.0, "shot", 2, "missile" }, { 4.6, "counter", 1 }, { 6.2, "tether", 2, 1.2 }, { 7.6, "counter", 3 } },
    cams = { { 0, "aerial", 200, 0, 46 }, { 1.8, "side", 160, 10, 42, 1 }, { 3.4, "ots", 60, 20, 46, 1, 2 }, { 4.4, "front", 170, 10, 44, -1 }, { 5.8, "chase", 180, 40, 46, 1 }, { 7.2, "pass", 150, 4, 50, -1, 0.6 }, { 8.6, "side", 140, 6, 42, 1 } } },
  articuno = { dur = 10, kind = "fly",
    P = { { 0, -200, 80, 100 }, { 1.5, -140, 50, 20 }, { 3, -60, 40, -70 }, { 4.4, 40, 60, -90 }, { 5.8, 100, 40, -20 }, { 7, 70, 50, 60 }, { 8.2, 20, 40, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "drone", 0.5, 14, 8 }, { "drone", 0.8, -16, 4 }, { "gunship", 1.4, 0, 40 } },
    ev = { { 2.0, "shot", 3, "net" }, { 3.4, "counter", 1 }, { 4.8, "roll", 0.6 }, { 5.6, "shot", 3, "missile" }, { 6.8, "counter", 2 } },
    cams = { { 0, "front", 120, 10, 46, 1 }, { 1.6, "side", 90, 6, 42, -1 }, { 3.1, "ots", 50, 12, 46, 1, 1 }, { 4.4, "chase", 110, 26, 44, 1 }, { 5.5, "side", 80, 4, 40, 1 }, { 6.6, "pass", 60, 4, 52, -1, 0.5 }, { 8.0, "front", 100, 8, 42, -1 } } },
  zapdos = { dur = 10, kind = "fly",
    P = { { 0, 180, 90, 140 }, { 1.5, 120, 50, 60 }, { 3, 20, 40, -20 }, { 4.4, -80, 60, -60 }, { 5.8, -120, 40, 20 }, { 7, -60, 50, 80 }, { 8.2, -10, 40, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "gunship", 0.9, 30, 14 }, { "gunship", 1.3, -30, 24 }, { "drone", 0.5, 0, 12 } },
    ev = { { 1.8, "shot", 1, "missile" }, { 3.0, "counter", 3 }, { 4.2, "tether", 2, 1.3 }, { 5.7, "counter", 2 }, { 7.2, "shot", 1, "net" } },
    cams = { { 0, "side", 110, 10, 46, 1 }, { 1.6, "front", 120, 6, 44, -1 }, { 2.9, "pass", 60, 6, 52, 1, 0.4 }, { 4.0, "ots", 50, 14, 46, -1, 2 }, { 5.4, "side", 90, 4, 40, -1 }, { 6.8, "chase", 110, 30, 46, 1 }, { 8.1, "front", 100, 8, 42, 1 } } },
  moltres = { dur = 10, kind = "fly",
    P = { { 0, -160, 70, -180 }, { 1.5, -60, 40, -200 }, { 3, 40, 30, -140 }, { 4.4, 100, 50, -40 }, { 5.8, 60, 40, 60 }, { 7, -40, 50, 80 }, { 8.2, -20, 40, 20 }, { 9.3, 0, 0, 0 } },
    hunt = { { "drone", 0.6, 16, 10 }, { "gunship", 1.2, -30, 30 }, { "drone", 0.9, -12, 0 } },
    ev = { { 1.9, "shot", 2, "missile" }, { 3.2, "counter", 1 }, { 4.6, "shot", 2, "missile" }, { 5.6, "roll", 0.6 }, { 6.6, "counter", 3 } },
    cams = { { 0, "chase", 120, 30, 46, -1 }, { 1.5, "side", 90, 6, 42, 1 }, { 3.0, "front", 110, 4, 44, 1 }, { 4.3, "ots", 50, 12, 46, 1, 1 }, { 5.5, "aerial", 120, 0, 44 }, { 6.4, "side", 80, 4, 40, -1 }, { 7.8, "front", 100, 8, 42, -1 } } },
  regirock = { dur = 10.2, kind = "run", flipZ = true,
    P = { { 0, 0, 0, -60 }, { 1.6, -40, 0, -110 }, { 3.2, -110, 0, -80 }, { 4.8, -130, 0, 10 }, { 6.2, -80, 0, 90 }, { 7.4, 20, 0, 100 }, { 8.4, 60, 0, 50 }, { 9.1, 30, 0, 10 }, { 9.6, 0, 0, 0 } },
    hunt = { { "bike", 0.8, 20 }, { "bike", 1.1, -22 }, { "drone", 0.5, 0, 30 } },
    ev = { { 2.2, "shot", 1, "net" }, { 3.6, "counter", 2 }, { 5.0, "tether", 1, 1.2 }, { 6.8, "counter", 3 }, { 8.9, "jump", 0.6, 12 } },
    cams = { { 0, "front", 100, 10, 46, 1 }, { 1.8, "side", 80, 4, 42, -1 }, { 3.4, "ots", 40, 8, 46, 1, 1 }, { 4.8, "chase", 90, 30, 44, 1 }, { 6.0, "pass", 50, 2, 50, -1, 0.5 }, { 7.2, "side", 70, 6, 42, 1 }, { 8.4, "front", 90, 8, 44, -1 } } },
  regice = { dur = 10.2, kind = "run", flipZ = true,
    P = { { 0, 0, 0, -60 }, { 1.6, 40, 0, -110 }, { 3.2, 110, 0, -70 }, { 4.8, 120, 0, 20 }, { 6.2, 60, 0, 90 }, { 7.4, -40, 0, 90 }, { 8.4, -60, 0, 40 }, { 9.1, -25, 0, 10 }, { 9.6, 0, 0, 0 } },
    hunt = { { "bike", 0.7, -20 }, { "bike", 1.0, 22 }, { "drone", 0.5, 10, 26 } },
    ev = { { 2.0, "tether", 1, 1.4 }, { 3.4, "counter", 1 }, { 5.2, "shot", 2, "net" }, { 6.6, "counter", 3 }, { 8.9, "jump", 0.6, 12 } },
    cams = { { 0, "front", 90, 14, 46, 1 }, { 1.7, "ots", 40, 8, 46, -1, 1 }, { 3.2, "side", 80, 4, 42, 1 }, { 4.6, "front", 100, 6, 44, -1 }, { 6.0, "aerial", 100, 0, 44 }, { 7.0, "pass", 50, 2, 50, 1, 0.5 }, { 8.4, "side", 80, 8, 42, -1 } } },
  registeel = { dur = 10.2, kind = "run", flipZ = true,
    P = { { 0, 0, 0, -60 }, { 1.4, -60, 0, -90 }, { 2.8, -120, 0, -30 }, { 4.2, -100, 0, 60 }, { 5.6, -20, 0, 110 }, { 7, 70, 0, 80 }, { 8.2, 80, 0, 10 }, { 9.0, 30, 0, -10 }, { 9.6, 0, 0, 0 } },
    hunt = { { "drone", 0.5, 14, 24 }, { "bike", 0.9, 22 }, { "drone", 0.7, -14, 28 } },
    ev = { { 1.8, "shot", 2, "net" }, { 3.0, "counter", 1 }, { 4.6, "tether", 2, 1.3 }, { 6.4, "counter", 3 }, { 8.9, "jump", 0.6, 12 } },
    cams = { { 0, "front", 90, 12, 46, -1 }, { 1.6, "side", 90, 4, 44, 1 }, { 2.8, "ots", 40, 8, 46, 1, 2 }, { 4.2, "pass", 50, 2, 50, -1, 0.5 }, { 5.4, "chase", 90, 30, 44, 1 }, { 6.6, "side", 70, 4, 42, 1 }, { 8.2, "front", 90, 8, 44, -1 } } },
  rayquaza = { dur = 10.5, kind = "fly",
    P = { { 0, -300, 100, 200 }, { 1.6, -200, 40, 260 }, { 3.2, -40, 60, 280 }, { 4.8, 120, 20, 200 }, { 6.2, 220, 60, 60 }, { 7.4, 160, 30, -60 }, { 8.6, 60, 10, -30 }, { 9.8, 0, 0, 0 } },
    hunt = { { "gunship", 1.0, 50, 20 }, { "gunship", 1.4, -50, 30 }, { "gunship", 1.8, 0, 60 } },
    ev = { { 2.0, "shot", 1, "missile" }, { 3.4, "counter", 2 }, { 4.8, "tether", 3, 1.4 }, { 6.4, "roll", 0.7 }, { 7.4, "counter", 1 } },
    cams = { { 0, "aerial", 220, 0, 46 }, { 1.8, "side", 180, 10, 42, 1 }, { 3.2, "front", 200, 20, 44, -1 }, { 4.6, "ots", 80, 20, 46, 1, 3 }, { 6.0, "chase", 200, 40, 46, 1 }, { 7.2, "pass", 180, 10, 50, -1, 0.6 }, { 8.6, "side", 160, 6, 42, 1 } } },
  jirachi = { dur = 10, kind = "fly", camH = 14, camK = 0.55, -- (b4: a speck behind its drones: cameras closer, drones sized to its body)
    P = { { 0, -120, 30, -60 }, { 1.4, -80, 20, -110 }, { 2.8, -10, 26, -120 }, { 4.2, 60, 14, -80 }, { 5.6, 80, 24, 0 }, { 7, 40, 16, 60 }, { 8.2, 0, 10, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "drone", 0.5, 14, 6 }, { "drone", 0.7, -14, 10 }, { "drone", 1.0, 0, 16 } },
    ev = { { 1.8, "shot", 3, "net" }, { 3.0, "counter", 1 }, { 4.4, "roll", 0.6 }, { 5.6, "shot", 2, "net" }, { 6.8, "counter", 2 } },
    cams = { { 0, "front", 70, 6, 46, 1 }, { 1.5, "side", 55, 4, 42, -1 }, { 2.9, "ots", 26, 6, 46, 1, 3 }, { 4.2, "chase", 60, 14, 44, 1 }, { 5.4, "pass", 36, 2, 52, -1, 0.5 }, { 6.6, "aerial", 60, 0, 42, 1 }, { 8.0, "front", 60, 6, 44, -1 } } },
  deoxys = { dur = 10, kind = "run", scale = 0.6,
    P = { { 0, -200, 0, -100 }, { 1.3, -130, 0, -170 }, { 2.6, -20, 0, -190 }, { 3.9, 90, 0, -140 }, { 5.2, 140, 0, -40 }, { 6.4, 100, 0, 50 }, { 7.6, 20, 0, 80 }, { 8.6, -10, 0, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "bike", 0.7, 24 }, { "bike", 1.0, -24 }, { "gunship", 1.4, 0, 50 } },
    ev = { { 1.6, "shot", 3, "missile" }, { 2.8, "jump", 0.7, 22 }, { 3.8, "counter", 1 }, { 5.0, "tether", 3, 1.2 }, { 6.6, "counter", 2 }, { 7.6, "jump", 0.6, 16 } },
    cams = { { 0, "side", 80, 24, 46, 1 }, { 1.5, "front", 85, 20, 44, -1 }, { 2.6, "pass", 45, 18, 52, 1, 0.4 }, { 3.6, "side", 70, 22, 42, -1 }, { 4.8, "ots", 40, 16, 46, 1, 3 }, { 6.2, "chase", 80, 36, 44, 1 }, { 7.4, "front", 75, 20, 46, -1 }, { 8.6, "side", 70, 22, 42, 1 } } }, -- (b5: the crater's slopes hid it from low eyes)
  celebi = { dur = 10, kind = "fly",
    P = { { 0, 150, 20, -120 }, { 1.4, 90, 14, -160 }, { 2.8, 10, 22, -130 }, { 4.2, -70, 12, -60 }, { 5.6, -90, 20, 30 }, { 7, -30, 14, 80 }, { 8.2, 10, 8, 30 }, { 9.3, 0, 0, 0 } },
    hunt = { { "drone", 0.6, 14, 6 }, { "drone", 0.9, -14, 10 }, { "bike", 1.2, 0 } },
    ev = { { 1.9, "shot", 3, "net" }, { 3.1, "counter", 1 }, { 4.5, "roll", 0.6 }, { 5.8, "shot", 2, "net" }, { 6.9, "counter", 2 } },
    cams = { { 0, "side", 70, 6, 46, 1 }, { 1.5, "front", 70, 4, 44, -1 }, { 2.9, "ots", 30, 6, 46, 1, 3 }, { 4.2, "chase", 70, 16, 44, -1 }, { 5.4, "pass", 40, 2, 52, 1, 0.5 }, { 6.6, "side", 60, 4, 42, -1 }, { 8.0, "front", 70, 6, 44, 1 } } },
  hooh = { dur = 10.5, kind = "fly",
    P = { { 0, 250, 90, -150 }, { 1.6, 150, 60, -220 }, { 3.2, 10, 40, -230 }, { 4.8, -120, 70, -160 }, { 6.2, -180, 40, -30 }, { 7.4, -110, 50, 60 }, { 8.6, -30, 20, 30 }, { 9.8, 0, 0, 0 } },
    hunt = { { "gunship", 1.0, 40, 20 }, { "gunship", 1.4, -40, 30 }, { "drone", 0.6, 16, 16 } },
    ev = { { 2.0, "shot", 1, "missile" }, { 3.4, "counter", 2 }, { 4.8, "tether", 1, 1.2 }, { 6.4, "roll", 0.7 }, { 7.6, "counter", 1 } },
    cams = { { 0, "front", 190, 20, 46, -1 }, { 1.7, "side", 150, 10, 42, 1 }, { 3.2, "ots", 60, 20, 46, -1, 2 }, { 4.6, "aerial", 180, 0, 44 }, { 5.8, "chase", 170, 40, 46, 1 }, { 7.2, "pass", 150, 4, 50, 1, 0.6 }, { 8.6, "side", 140, 6, 42, -1 } } },
}

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function norm(v) local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-6 then return { 0, 0, 1 } end return { v[1] / l, v[2] / l, v[3] / l } end
local function cr(p0, p1, p2, p3, t) local t2, t3 = t * t, t * t * t; return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3) end
-- the path at t (absolute keys { t, x, y, z }; Catmull-Rom; straight before the first key; the last stretch decelerates)
local function at3(P, t)
  local n = #P
  if t <= P[1][1] then local a, b = P[1], P[2]; local u = (t - a[1]) / (b[1] - a[1]); return { a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u, a[4] + (b[4] - a[4]) * u } end
  if t >= P[n][1] then return { P[n][2], P[n][3], P[n][4] } end
  local i = 1
  while i < n - 1 and t > P[i + 1][1] do i = i + 1 end
  local a, b = P[i], P[i + 1]
  local u = (t - a[1]) / (b[1] - a[1])
  if i == n - 1 then u = 1 - (1 - u) * (1 - u) end
  local p, q = P[max(1, i - 1)], P[min(n, i + 2)]
  return { cr(p[2], a[2], b[2], q[2], u), cr(p[3], a[3], b[3], q[3], u), cr(p[4], a[4], b[4], q[4], u) }
end
M.at3 = at3

-- the craft (built once per player: CpiChase's own shapes + the montage kit's drone)
local function craft(S)
  S.sets.cpChase = S.sets.cpChase or {}
  local X = S.sets.cpChase
  if not X.done then
    local okC, CH = pcall(require, "src.colosseum.plus.intro.CpiChase")
    if okC and CH then
      local ok1, b = pcall(CH.bike, S.low); X.bike = ok1 and b or nil
      local ok2, o = pcall(CH.boat, S.low); X.boat = ok2 and o or nil
      local ok3, gs = pcall(CH.gunship, S.low); X.gunship = ok3 and gs or nil
    end
    X.done = true
  end
  return X
end

function M.build(id, beat, env)
  local C = M.CH[id]
  if not (C and beat and beat.params) then return nil end
  local b = beat.params
  local s1 = b.subjects[1]
  local E = s1.at
  local PL = env.PLACES[b.place] or {}
  local TT = World.TERRAIN[b.place]
  local wet = World.WATER[b.place] ~= nil or PL.sea
  local groundY = b.groundY or 0
  local function gAt(x, z) return TT and World.heightAt(TT, x, z) or groundY end
  local H = s1.h or (env.SPECIES[s1.name] and env.SPECIES[s1.name][2]) or 20
  local camH = C.camH or s1.devH or H
  local run = C.kind == "run"
  local d = C.dur
  local P = {}
  local sc, mz = C.scale or 1, C.flipZ and -1 or 1 -- (b4: the vault runs went through the door wall at -z; DEOXYS's ran up the crater rim)
  for _, k in ipairs(C.P) do P[#P + 1] = { k[1], E[1] + k[2] * sc, E[2] + k[3], E[3] + k[4] * sc * mz } end
  local tEnd = P[#P][1]
  local endF = { sin(s1.face or 0), 0, cos(s1.face or 0) }
  local G = M.GAIT[id] or { hz = 1.6, vfull = 24, reach = 0.5 }
  -- the path's keep-out points join the beat's (the place is built once, with both)
  if beat.keep then for t = 0, tEnd, 0.4 do local q = at3(P, t); beat.keep[#beat.keep + 1] = { q[1], q[3], 24 } end end
  b.chased = true -- the beat hard-cuts in from its chase (no fade-in, no second card)

  local function jumpAt(t)
    for _, e in ipairs(C.ev) do if e[2] == "jump" and t >= e[1] and t < e[1] + e[3] then local u = (t - e[1]) / e[3]; return e[4] * 4 * u * (1 - u), u end end
    return 0
  end
  -- the subject's state at t: pos, horizontal facing fh, full facing f (fliers pitch), speed, turn rate
  local function state(t)
    local p = at3(P, t)
    local p0, p1 = at3(P, t - 0.05), at3(P, t + 0.05)
    local v = { (p1[1] - p0[1]) / 0.1, (p1[2] - p0[2]) / 0.1, (p1[3] - p0[3]) / 0.1 }
    local sp = sqrt(v[1] * v[1] + v[3] * v[3])
    local k = min(1, sp / 8)
    local fh = norm({ v[1] / max(sp, 1e-3) * k + endF[1] * (1 - k), 0, v[3] / max(sp, 1e-3) * k + endF[3] * (1 - k) })
    if sp < 1e-3 then fh = endF end
    local jy = 0
    if run then
      p[2] = gAt(p[1], p[3])
      if t > tEnd - 0.9 then p[2] = p[2] + (E[2] - p[2]) * ramp(t, tEnd - 0.9, tEnd - 0.1) end -- (onto the plinth / the mark)
      jy = jumpAt(t)
      p[2] = p[2] + jy
    else
      local floorY = gAt(p[1], p[3]) + H * 0.3
      if wet and not C.swim then floorY = max(floorY, 2) end
      if t < tEnd - 0.5 then p[2] = max(p[2], floorY) end
    end
    local pitch = run and 0 or max(-0.5, min(0.5, (v[2] / max(sp, 1)) * 0.8)) * k
    local f = norm({ fh[1], pitch, fh[3] })
    local a0, a1 = at3(P, t - 0.15), at3(P, t + 0.15)
    local a00, a11 = at3(P, t - 0.2), at3(P, t + 0.2)
    local ax, az = norm({ a0[1] - a00[1], 0, a0[3] - a00[3] }), norm({ a11[1] - a1[1], 0, a11[3] - a1[3] })
    local turn = (az[1] * ax[3] - az[3] * ax[1]) / 0.3
    -- cpgait1: a runner turns its body ahead of the path (the facing leads ~0.2 s), the ground's slope, the accel, the climb
    local slope, acc = 0, 0
    if run and not Gait.OFF and sp > 1 then
      local pl = at3(P, t + 0.2)
      local ld = norm({ pl[1] - p[1], 0, pl[3] - p[3] })
      if (pl[1] - p[1]) ^ 2 + (pl[3] - p[3]) ^ 2 > 1 then fh = norm({ fh[1] * 0.6 + ld[1] * 0.4, 0, fh[3] * 0.6 + ld[3] * 0.4 }); f = fh end
      slope = Gait.slope(TT and gAt or nil, p, fh, max(4, H * 0.3))
      local q0, q1 = at3(P, t - 0.15), at3(P, t + 0.15)
      local qa, qb = at3(P, t - 0.2), at3(P, t + 0.2)
      local s0 = sqrt((q0[1] - qa[1]) ^ 2 + (q0[3] - qa[3]) ^ 2) / 0.05
      local s1 = sqrt((qb[1] - q1[1]) ^ 2 + (qb[3] - q1[3]) ^ 2) / 0.05
      acc = (s1 - s0) / 0.35
    end
    return { pos = p, fh = fh, f = f, sp = sp, k = min(1, sp / G.vfull), turn = turn, jy = jy, vy = v[2], slope = slope, acc = acc } -- cpgait1: + vy, slope, acc
  end
  -- craft i at t: position, facing, alive (downed craft fall burning)
  local kills = {}
  for _, e in ipairs(C.ev) do if e[2] == "counter" then kills[e[3]] = e[1] + 0.25 end end
  local function craftAt(i, t)
    local hv = C.hunt[i]
    local veh = hv[1]
    local tk = kills[i]
    local tt = (tk and t > tk) and tk or t
    local q = at3(P, tt - hv[2])
    local q2 = at3(P, tt - hv[2] + 0.05)
    local airborne = veh == "gunship" or veh == "drone" or veh == "sub"
    local f = norm({ q2[1] - q[1], airborne and (q2[2] - q[2]) * 0.5 or 0, q2[3] - q[3] })
    local fh = norm({ f[1], 0, f[3] })
    local sd = { fh[3], 0, -fh[1] }
    local fan = 1 + 1.2 * ramp(tt, tEnd - 2.0, tEnd)
    local pos = { q[1] + sd[1] * hv[3] * fan, 0, q[3] + sd[3] * hv[3] * fan }
    local gy = gAt(pos[1], pos[3])
    if airborne then pos[2] = max(q[2] + (hv[4] or 20), gy + 8) + sin(t * 2.6 + i) * 1.2
    else pos[2] = (wet and max(gy, 0) or gy) + (veh == "boat" and 0.3 or 2.5) + sin(t * 5 + i) * 0.3 end
    if veh == "sub" then pos[2] = max(gy + 6, q[2] + (hv[4] or 10)) end
    local up = norm({ sd[1] * 0.15 * sin(t * 1.7 + i), 1, sd[3] * 0.15 * sin(t * 1.7 + i) })
    if tk and t > tk then
      local dt2 = t - tk
      local v = Cam.scale(f, 34)
      pos = { pos[1] + v[1] * dt2, max(gy + 1, pos[2] + 8 * dt2 - 70 * dt2 * dt2), pos[3] + v[3] * dt2 }
      local spin = min(dt2, 1.2) * 6
      up = norm({ sd[1] * sin(spin), cos(spin), sd[3] * sin(spin) })
      return pos, f, up, false, veh
    end
    return pos, f, up, true, veh
  end

  local shot = { id = id .. "_chase", name = PL.card or b.place, dur = d, cast = b.subjects, chase = true, params = { chaseOf = id, chasePlace = b.place, subjects = b.subjects, groundY = groundY } } -- (chasePlace, not place: the beat tests key beats on params.place)
  shot.run = function(S, lt, dt)
    local mem = S.mem
    local place = env.place(S.sets, b.place, S.low, beat.keep)
    local K = World.kit(S.sets, S.low)
    local X = craft(S)
    local CGx = craftOn() and Craft.cgfx and Craft.cgfx() or nil -- cpcraft1: the frame's craft light list (lamps, flashes)
    if CGx then CGx.begin(S) end
    -- TIME: hit-stops (real seconds), slow motion into the near misses and counters
    local ts0 = mem.chTs or 1
    local real = (dt or 0) / max(ts0, 0.02)
    local ribbons = {}
    local flash, shake, lines, linesKind = 0, 0.3, 0, "h"
    local st = state(lt)
    local p, fh = st.pos, st.fh
    local sd = { fh[3], 0, -fh[1] }
    local c = { p[1], p[2] + camH * 0.45, p[3] }
    local SND = env.SOUND or {}
    -- the craft
    local crafts = {}
    for i = 1, #C.hunt do
      local q, f, up, alive, veh = craftAt(i, lt)
      local dv = Cam.sub(q, c) -- (b1: a sub sat inside KYOGRE) keep each craft clear of the body
      local dd = sqrt(dv[1] * dv[1] + dv[2] * dv[2] + dv[3] * dv[3])
      local minD = camH * 0.9 + (M.VSIZE[veh] or 20) * (C.camK or 1)
      if dd < minD then local dir = (dd > 1e-3) and Cam.scale(dv, 1 / dd) or { sd[1], 0, sd[3] }; q = Cam.add(c, Cam.scale(dir, minD)) end
      crafts[i] = { pos = q, f = f, up = up, alive = alive, veh = veh }
    end
    -- cpchase2: the crew close-up live? (its craft must still be flying)
    local cuE, cuU
    if Close and craftOn() then cuE, cuU = Close.at(id, lt) end
    local cuCr = cuE and crafts[cuE.i]
    if cuCr and not cuCr.alive then cuE, cuU, cuCr = nil, nil, nil end
    -- the subject
    local spec = { who = s1.name, pos = { p[1], p[2], p[3] }, fwd = st.f, h = H, light = { 1.1, 1.1, 1.1 }, rate = 1, ground = true, measure = true }
    local roll = max(-0.6, min(0.6, st.turn * (run and 0.08 or 0.35)))
    if run and not Gait.OFF then roll = Gait.bank(st.sp, st.turn, Gait.legLen(id, H), 0.18) end -- cpgait1: a centripetal lean, not a fixed share of the turn
    local role, once
    local slow = 1
    for ei, e in ipairs(C.ev) do
      local t0, kind = e[1], e[2]
      if kind == "roll" and lt >= t0 and lt < t0 + e[3] then roll = roll + 2 * pi * Cam.smoother(ramp(lt, t0, t0 + e[3])) end
      if kind == "shot" then -- a near miss: the projectile flies from craft i to beside the subject (where it will be)
        local cr0 = crafts[e[3]]
        local q = ramp(lt, t0, t0 + 0.45)
        if q > 0 and q < 1 then
          local tgtS = state(t0 + 0.45)
          local miss = (ei % 2 == 0 and 1 or -1) * (camH * 0.9 + 6)
          local tsd = { tgtS.fh[3], 0, -tgtS.fh[1] }
          local tgt = { tgtS.pos[1] + tsd[1] * miss, run and gAt(tgtS.pos[1] + tsd[1] * miss, tgtS.pos[3] + tsd[3] * miss) or tgtS.pos[2] + camH * 0.3, tgtS.pos[3] + tsd[3] * miss }
          local src = mem["src" .. ei] or { cr0.pos[1], cr0.pos[2] + 2, cr0.pos[3] }
          if not mem["src" .. ei] and Fx5.on() then Fx5.emit("fire", e[4], src, 1) end -- cptrail5: the shot leaves the craft
          mem["src" .. ei] = src
          if CGx and q < 0.16 then CGx.flash(S, src, (e[4] == "net" or e[4] == "torpedo") and { 1.2, 1.8, 2.4 } or { 2.6, 1.6, 0.7 }, 60 * (1 - q * 5), 3) end -- cpcraft1: the muzzle flash lights the craft and the ground
          local hd = Cam.lerp3(src, tgt, q)
          hd[2] = hd[2] + sin(q * pi) * 6
          local tail = Cam.lerp3(src, tgt, max(0, q - 0.12))
          local col = (e[4] == "net") and { 0.85, 0.95, 1.0 } or (e[4] == "torpedo") and { 0.6, 0.9, 1.0 } or { 1.0, 0.6, 0.25 }
          ribbons[#ribbons + 1] = { pts = { tail, Cam.lerp3(tail, hd, 0.5), hd }, w = (e[4] == "net") and 2.4 + 6 * q or 1.2, col = col, a = 0.9 }
          Gfx.emit(S.pool, { pos = hd, vel = { rnd(-2, 2), rnd(0, 3), rnd(-2, 2) }, life = (e[4] == "torpedo") and 1.2 or 0.7, size = rnd(1.0, 2.0), grow = 2, col = (e[4] == "torpedo") and { 0.8, 0.95, 1.0, 0.5 } or { 0.5, 0.5, 0.5, 0.45 } })
          if q > 0.55 then slow = min(slow, 0.4) end
        end
        if lt >= t0 + 0.45 and not mem["hit" .. ei] then
          mem["hit" .. ei] = true; M.stats.shots = M.stats.shots + 1
          local tgtS = state(t0 + 0.45)
          local miss = (ei % 2 == 0 and 1 or -1) * (camH * 0.9 + 6)
          local at = { tgtS.pos[1] + tgtS.fh[3] * miss, 0, tgtS.pos[3] - tgtS.fh[1] * miss }
          at[2] = run and gAt(at[1], at[3]) or tgtS.pos[2]
          if not run and wet and not C.swim then at[2] = 0 end
          Beat._react(S, (e[4] == "net" or e[4] == "torpedo") and (wet and "water" or b.react) or (b.react or "dust"), at, S.low and 14 or 30, 1)
          if e[4] ~= "net" then for _ = 1, (S.low and 14 or 28) do Gfx.emit(S.pool, { pos = { at[1], at[2] + 2, at[3] }, vel = { rnd(-30, 30), rnd(5, 40), rnd(-30, 30) }, drag = 2, life = rnd(0.3, 0.7), size = rnd(1, 2.6), grow = 1.5, col = { 1, rnd(0.4, 0.8), 0.15, 1 }, add = true }) end end
          mem.chFlash, mem.chLines, mem.chShake = 0.5, 0.8, 1.2
          if Fx5.on() then Fx5.emit("impact", e[4], at, 1) end -- cptrail5
          if S.sound and SND.zap then S.sound(SND.zap) end
        end
      elseif kind == "tether" then -- a grapple line from craft i onto the body; it fights it, the line snaps
        local cr0 = crafts[e[3]]
        if lt >= t0 and lt < t0 + e[4] and cr0.alive then
          local hook = { p[1] + rnd(-1, 1), p[2] + camH * 0.5, p[3] + rnd(-1, 1) }
          local mid = Cam.lerp3(cr0.pos, hook, 0.5); mid[2] = mid[2] - 3 * (1 - ramp(lt, t0, t0 + 0.3))
          ribbons[#ribbons + 1] = { pts = { cr0.pos, mid, hook }, w = 0.6, col = { 1.0, 0.3, 0.2 }, a = 0.95 }
          if lt < t0 + 0.3 then role, once = "damage", true end
          roll = roll + sin(lt * 14) * 0.12
        end
        if lt >= t0 + e[4] and not mem["snap" .. ei] then
          mem["snap" .. ei] = true; M.stats.snaps = M.stats.snaps + 1
          for _ = 1, (S.low and 16 or 32) do Gfx.emit(S.pool, { pos = { p[1], p[2] + camH * 0.5, p[3] }, vel = { rnd(-40, 40), rnd(-10, 40), rnd(-40, 40) }, drag = 2.5, life = rnd(0.2, 0.5), size = rnd(0.4, 1.0), col = { 1, 0.85, 0.4, 1 }, add = true }) end
          mem.chStop, mem.chFlash, mem.chLines = 0.06, 0.4, 1
          if Fx5.on() then Fx5.emit("snap", "tether", { p[1], p[2], p[3] }, 1) end -- cptrail5
          if S.sound and SND.clank then S.sound(SND.clank) end
        end
        if lt >= t0 + e[4] and lt < t0 + e[4] + 0.5 then role, once = "attack", true end
      elseif kind == "counter" then -- it turns on craft i: its own attack clip + its element; the craft goes down
        if lt >= t0 - 0.35 and lt < t0 + 0.5 then role, once = "special", true end
        local cr0 = crafts[e[3]]
        local q = ramp(lt, t0, t0 + 0.3)
        if lt >= t0 - 0.2 and lt < t0 then slow = min(slow, 0.35) end
        if q > 0 and q < 1 then
          local E2 = Beat.ELEM[s1.elem or "hyper"] or Beat.ELEM.hyper
          local src = { p[1] + st.f[1] * H * 0.4, p[2] + camH * 0.6, p[3] + st.f[3] * H * 0.4 }
          local dst = Cam.lerp3(src, cr0.pos, min(1, q * 1.6))
          local pts, n = { src }, 6
          for k = 1, n - 1 do local w = Cam.lerp3(src, dst, k / n); if E2.kind == "bolt" then w = Cam.add(w, { rnd(-4, 4), rnd(-4, 4), rnd(-4, 4) }) end; pts[#pts + 1] = w end
          pts[#pts + 1] = dst
          ribbons[#ribbons + 1] = { pts = pts, w = (E2.w or 3) * (E2.kind == "orbs" and 1.4 or 1), col = E2.col, a = 1 }
          ribbons[#ribbons + 1] = { pts = pts, w = (E2.w or 3) * 0.3, col = { 1, 1, 1 }, a = 0.9 }
          lines, linesKind = max(lines, 0.8), "radial"
        end
        if CGx and lt >= t0 + 0.25 and lt < t0 + 0.95 then local kq = 1 - (lt - t0 - 0.25) / 0.7; CGx.flash(S, cr0.pos, { 3.0 * kq, 1.5 * kq, 0.45 * kq }, 120 * kq + 20, 4) end -- cpcraft1: the fireball's light
        if lt >= t0 + 0.25 and not mem["kill" .. ei] then
          mem["kill" .. ei] = true; M.stats.kills = M.stats.kills + 1
          local bp = cr0.pos
          for _ = 1, (S.low and 24 or 50) do Gfx.emit(S.pool, { pos = { bp[1], bp[2], bp[3] }, vel = { rnd(-36, 36), rnd(-10, 40), rnd(-36, 36) }, drag = 1.6, life = rnd(0.4, 1.0), size = rnd(1.5, 4), grow = 1.8, col = { 1, rnd(0.4, 0.75), 0.15, 1 }, add = true }) end
          for _ = 1, (S.low and 8 or 16) do Gfx.emit(S.pool, { pos = { bp[1], bp[2], bp[3] }, vel = { rnd(-10, 10), rnd(4, 16), rnd(-10, 10) }, life = rnd(1.5, 2.6), size = rnd(3, 6), grow = 2.5, col = { 0.12, 0.11, 0.1, 0.5 } }) end
          mem.chStop, mem.chFlash, mem.chLines, mem.chShake, mem.chZoom = 0.08, 0.5, 1, 1.8, 0.22 -- (b2: 0.9 whited out LUGIA's grey sea)
          if Fx5.on() then Fx5.emit("explode", "craft", bp, 1.4) end -- cptrail5: the craft goes down in a fireball
          if S.sound and SND.clank then S.sound(SND.clank) end
        end
      end
    end
    -- the downed craft smoke and burn
    for i, cr0 in ipairs(crafts) do if not cr0.alive and love.math.random() < dt * (S.low and 12 or 26) then
      Gfx.emit(S.pool, { pos = Cam.add(cr0.pos, { rnd(-2, 2), 2, rnd(-2, 2) }), vel = { rnd(-2, 2), rnd(6, 12), rnd(-2, 2) }, life = 1.8, size = rnd(2, 4), grow = 3, col = { 0.1, 0.1, 0.1, 0.4 } })
      Gfx.emit(S.pool, { pos = Cam.add(cr0.pos, { rnd(-2, 2), 1, rnd(-2, 2) }), vel = { 0, rnd(4, 10), 0 }, life = 0.5, size = rnd(0.8, 1.6), col = { 1, 0.5, 0.1, 1 }, add = true }) end end
    -- the body: banking, the runners' stride, its clips by role
    local up = norm({ sd[1] * sin(roll), cos(roll), sd[3] * sin(roll) })
    spec.up = up
    if run and not Gait.OFF then -- cpgait1: the phase by distance (no skating), walk <-> run eased, knees / arms / sway / lean / slope
      if not mem.chG or not mem.chT or lt < mem.chT then mem.chT = 0; mem.chG = Gait.fresh(id, H, state(0).sp) end
      while mem.chT < lt do local h = min(1 / 60, lt - mem.chT); Gait.advance(mem.chG, h, state(mem.chT).sp, id, H); mem.chT = mem.chT + h end
      mem.chPh = mem.chG.ph
      local _, ju = jumpAt(lt)
      local fxG, bG = Clips.biped(id, mem.chG, H, { acc = st.acc, slope = st.slope, jump = (st.jy > 0) and ju or nil, turn = st.turn }) -- cpgait2: the authored clips (CpcGait's procedural gait where a species has none)
      if not M.OFF then spec.fx = fxG; spec.rigFix = id end
      spec.fwd, spec.up = Gait.frame(fh, roll + bG.roll, bG.pitch)
      spec.pos = { p[1] + sd[1] * bG.side, p[2] + bG.dy, p[3] + sd[3] * bG.side }
      if not M.OFF then -- cpcanim2: the placed feet (CpcAct) run this track; the leap keeps its own clip
        local ja = (st.jy > 0 and ju) and Gait.smooth(0, 0.14, ju) * (1 - Gait.smooth(0.86, 1, ju)) or 0
        spec.step = { x = p[1], y = p[2] - st.jy, z = p[3], face = math.atan2(fh[1], fh[3]), v = st.sp, jy = st.jy, w = 1 - ja, roll = roll - Gait.bank(st.sp, st.turn, Gait.legLen(id, H), 0.18), G = mem.chG }
      end
      M.gaitDbg = ("ph %.2f w %.2f u %.2f sp %.1f roll %.2f pitch %.2f slope %.2f acc %.1f H %.1f"):format(mem.chG.ph, mem.chG.w, mem.chG.u, st.sp, roll + bG.roll, bG.pitch, st.slope, st.acc, H) -- (harness log)
      local q = floor(mem.chPh * 2) -- (a foot strikes at each half cycle)
      if mem.chStep and q > mem.chStep and mem.chG.w > 0.3 and st.jy == 0 then
        Beat._react(S, b.react or "dust", { p[1], gAt(p[1], p[3]), p[3] }, S.low and 4 or 8, 1)
        if mem.chG.u > 0.5 then shake = max(shake, H > 25 and 0.9 or 0.4) end
      end
      mem.chStep = q
      if lt > tEnd - 0.6 then role = role or "idle" end
    elseif run then
      if not mem.chT or lt < mem.chT then mem.chT, mem.chPh = 0, 0 end
      while mem.chT < lt do local h = min(1 / 60, lt - mem.chT); local s2 = state(mem.chT); mem.chPh = mem.chPh + h * G.hz * (0.3 + 0.7 * min(1, s2.sp / G.vfull)); mem.chT = mem.chT + h end
      local w = st.k * (1 - (st.jy > 0 and 0.6 or 0))
      local a = 2 * pi * mem.chPh
      if w > 0.03 and not M.OFF then
        spec.fx = { { "aim", "legL", { 0, -1, sin(a) * G.reach }, w }, { "aim", "legR", { 0, -1, -sin(a) * G.reach }, w } }
      end
      local q = floor(mem.chPh * 2)
      if mem.chStep and q > mem.chStep and st.k > 0.25 and st.jy == 0 then
        Beat._react(S, b.react or "dust", { p[1], gAt(p[1], p[3]), p[3] }, S.low and 4 or 8, 1)
        if st.k > 0.6 then shake = max(shake, H > 25 and 0.9 or 0.4) end
      end
      mem.chStep = q
      if lt > tEnd - 0.6 then role = role or "idle" end
    else
      spec.rate = Gait.OFF and (1 + 0.4 * st.k) or Gait.flyRate(st.vy, st.sp, st.k) -- cpgait1: beats faster climbing, glides diving
      local wfx, wRate = Gait.wings(id, st.vy, st.sp, st.k, st.turn) -- cpgait3: wings folded back in a dive, spread in a glide (the inner wing dips in a turn)
      if wfx and #wfx > 0 and not M.OFF then spec.fx = wfx; spec.rigFix = id; spec.rate = spec.rate * wRate end
      if wet and not C.swim and p[2] < H * 1.6 and st.sp > 10 then -- the wake: spray off the sea under a low flyer
        for _ = 1, floor(50 * dt * (S.low and 0.5 or 1) + love.math.random()) do Gfx.emit(S.pool, { pos = { p[1] + rnd(-H, H) * 0.3, 0.4, p[3] + rnd(-H, H) * 0.3 }, vel = { -fh[1] * rnd(5, 20) + rnd(-8, 8), rnd(10, 26), -fh[3] * rnd(5, 20) + rnd(-8, 8) }, grav = 30, life = rnd(0.6, 1.1), size = rnd(1, 2.4), grow = 1.8, col = { 0.85, 0.92, 1.0, 0.45 } }) end
      end
      if C.swim and love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = Cam.add(p, { rnd(-6, 6), rnd(0, H * 0.6), rnd(-6, 6) }), vel = { 0, rnd(6, 14), 0 }, life = 2, size = rnd(0.4, 1.2), col = { 0.7, 0.9, 1.0, 0.6 }, add = true }) end
    end
    if role and role ~= "idle" then Beat.pose(spec, role, once) end
    S.actors = { spec }
    local foes = mem.foes or {}; mem.foes = foes -- cpcanim2: whom it looks at (CpcAct): the live craft
    local nF = 0
    for _, cr0 in ipairs(crafts) do if cr0.alive then nF = nF + 1; foes[nF] = cr0.pos end end
    for i = nF + 1, #foes do foes[i] = nil end
    S.foes = foes
    if cuE then -- cpchase2: the close-up plays slow (CpcClose.RATE); its rush (or a drone's lock-on chirp) once
      slow = min(slow, Close.RATE)
      if not mem.chCuSnd then mem.chCuSnd = true; if S.sound then S.sound(cuCr.veh == "drone" and M.SE_LOCKON or M.SE_WHOOSH, 0.35) end end
    end
    -- the hit-stop / slow motion
    local ts = slow
    if (mem.chStop or 0) > 0 then ts = 0.04; mem.chStop = mem.chStop - real end
    mem.chTs = ts
    S.timeScale = ts
    for _, k in ipairs({ "chFlash", "chLines" }) do if mem[k] then mem[k] = mem[k] - real * 4; if mem[k] <= 0 then mem[k] = nil end end end
    for _, k in ipairs({ "chShake", "chZoom" }) do if mem[k] then mem[k] = mem[k] * math.exp(-real * 5); if mem[k] < 0.01 then mem[k] = nil end end end
    flash = max(flash, mem.chFlash or 0)
    shake = max(shake, mem.chShake or 0)
    if mem.chLines then lines, linesKind = max(lines, mem.chLines), "radial" end
    -- CAMERA: the cut at lt, its moving eye
    local ci = 1
    for i, k in ipairs(C.cams) do if lt >= k[1] then ci = i end end
    local cut = C.cams[ci]
    local mode, D, hh, fov, side = cut[2], (cut[3] or 100) * (C.camK or 1), (cut[4] or 10) * (C.camK or 1), cut[5] or 44, cut[6] or 1
    local eye, at
    if mode == "side" then
      eye = { c[1] + sd[1] * D * side - fh[1] * D * 0.3, c[2] + hh, c[3] + sd[3] * D * side - fh[3] * D * 0.3 }; at = { c[1] + fh[1] * camH * 0.8, c[2], c[3] + fh[3] * camH * 0.8 }
      if st.k > 0.5 then lines = max(lines, 0.35 * st.k) end
    elseif mode == "front" then
      eye = { c[1] + fh[1] * D + sd[1] * D * 0.25 * side, c[2] + hh, c[3] + fh[3] * D + sd[3] * D * 0.25 * side }; at = c
    elseif mode == "chase" then
      eye = { c[1] - fh[1] * D + sd[1] * D * 0.2 * side, c[2] + hh, c[3] - fh[3] * D + sd[3] * D * 0.2 * side }; at = { c[1] + fh[1] * camH, c[2], c[3] + fh[3] * camH }
      if st.k > 0.5 then lines = max(lines, 0.3 * st.k) end
    elseif mode == "ots" then
      local cr0 = crafts[cut[7] or 1]
      if cr0 and cr0.alive then
        local hf = norm({ c[1] - cr0.pos[1], 0, c[3] - cr0.pos[3] })
        local hs = { hf[3], 0, -hf[1] }
        local vs = M.VSIZE[cr0.veh] or 20 -- (b1: the eye sat inside a bike - back off past the craft's own length)
        eye = { cr0.pos[1] - hf[1] * (D * 0.3 + vs * 1.6) + hs[1] * (D * 0.15 + vs * 0.9) * side, cr0.pos[2] + hh + vs * 0.7, cr0.pos[3] - hf[3] * (D * 0.3 + vs * 1.6) + hs[3] * (D * 0.15 + vs * 0.9) * side }; at = c -- (b2: a gunship filled the frame)
      else eye = { c[1] - fh[1] * D * 2, c[2] + hh, c[3] - fh[3] * D * 2 }; at = c end
    elseif mode == "pass" then -- a fixed camera beside where it will be: it whips past
      if mem.chPass ~= ci then
        local q = state(cut[1] + (cut[7] or 0.5))
        local qs = { q.fh[3], 0, -q.fh[1] }
        mem.chPass = ci
        mem.chPassEye = { q.pos[1] + qs[1] * D * side, q.pos[2] + camH * 0.3 + hh, q.pos[3] + qs[3] * D * side }
      end
      eye = mem.chPassEye; at = c
      local dv = Cam.sub(c, eye)
      local dd = sqrt(dv[1] * dv[1] + dv[3] * dv[3])
      if dd < D * 1.6 then lines, linesKind = max(lines, 0.6 * (1 - dd / (D * 1.6))), "h" end
    else -- aerial
      eye = { c[1] - fh[1] * D * 0.5, c[2] + D * 0.8, c[3] - fh[3] * D * 0.5 }; at = { c[1] + fh[1] * camH * 2, c[2], c[3] + fh[3] * camH * 2 }
    end
    if mode ~= "pass" then
      if mem.chCut ~= ci or not mem.chEye then mem.chEye, mem.chAt = eye, at
      else local kq = min(1, real * 7); mem.chEye = Cam.lerp3(mem.chEye, eye, kq); mem.chAt = Cam.lerp3(mem.chAt, at, min(1, real * 10)) end
      eye, at = mem.chEye, mem.chAt
    end
    mem.chCut = ci
    eye = { eye[1], max(eye[2], gAt(eye[1], eye[3]) + 3), eye[3] }
    if wet and not C.swim then eye[2] = max(eye[2], 2) end
    if mem.chZoom then fov = fov * (1 - mem.chZoom) end
    S.cam = { eye = eye, at = at, fov = fov, roll = (mode == "side" or mode == "chase") and max(-0.12, min(0.12, -roll * 0.3)) or 0 }
    local cuFace, cuAim -- cpchase2: the close-up's camera, locked to its craft (in the craft's model space)
    if cuE then
      local kQ = (cuCr.veh == "drone") and M.VK.drone * min(1.4, max(0.6, camH / 28)) or (M.VK[cuCr.veh] or 3)
      local okQ, camQ, faceQ, aimQ = pcall(Close.camera, S, cuCr.veh, { pos = cuCr.pos, fwd = cuCr.f, up = cuCr.up, k = kQ }, cuU, S.T or lt)
      if okQ and camQ then
        S.cam, cuFace, cuAim = camQ, faceQ, aimQ
        local gE = gAt(S.cam.eye[1], S.cam.eye[3]) + 3
        if S.cam.eye[2] < gE then S.cam.eye[2] = gE end
        shake = 0.2
        lines, linesKind = max(lines, 0.45), "radial"
        if cuCr.veh == "drone" then pcall(Craft.beam, S, "drone", { pos = cuCr.pos, fwd = cuCr.f, up = cuCr.up, k = kQ }, c, { a = 0.2, core = 0.35, pool = camH * 0.4 }) end
      else M.err = tostring(camQ) end
      mem.chEye = nil -- (the cut after it is hard)
    else mem.chCuSnd = nil end
    if mode ~= "pass" and not C.camH and not cuE then pcall(Beat.frame, S, { subjects = b.subjects, frameAim = 0.3 }, true, real) end -- (b1: KYOGRE cropped) the beat's letterbox guard (posed box: spec.measure; not JIRACHI: its box is far taller than the body) (cpchase2: not in the close-up)
    for _, cr0 in ipairs(crafts) do if cr0 ~= cuCr then -- (b4: a gunship crossed the lens on HO-OH's pass) keep the craft off the camera (cpchase2: not the close-up's own)
      local dv = Cam.sub(cr0.pos, S.cam.eye)
      local dd = sqrt(dv[1] * dv[1] + dv[2] * dv[2] + dv[3] * dv[3])
      local minE = (M.VSIZE[cr0.veh] or 20) * 2.2
      if dd < minE and dd > 1e-3 then cr0.pos = Cam.add(S.cam.eye, Cam.scale(dv, minE / dd)) end
    end end -- cpchase2: (+ the close-up guard's end)
    -- the sky, light, grade, card, weather
    S.sky = {}
    for k, v in pairs(PL.sky or {}) do S.sky[k] = v end
    S.sky.sunDir = PL.env and PL.env.sunDir
    local envT = {}
    for k, v in pairs(PL.env or {}) do envT[k] = v end
    envT.points = { { { E[1], groundY + 2, E[3] }, Cam.scale(PL.glow or { 1, 1, 1 }, 1.4) } }
    if cuFace then envT.points[#envT.points + 1] = cuFace end -- cpchase2: the controls' glow on the crew's faces
    S.env = envT
    if PL.storm and love.math.random() < dt * 1.2 then mem.chBolt = 0.14; local a, r = rnd(0, 2 * pi), rnd(140, 420); mem.chBoltAt = { c[1] + cos(a) * r, 0, c[3] + sin(a) * r }; mem.chBoltAt[2] = gAt(mem.chBoltAt[1], mem.chBoltAt[3]) end
    if mem.chBolt then
      mem.chBolt = mem.chBolt - dt; flash = max(flash, 0.25)
      local pts, top = {}, Cam.add(mem.chBoltAt, { rnd(-40, 40), 420, rnd(-40, 40) })
      for i = 0, 8 do local q = Cam.lerp3(top, mem.chBoltAt, i / 8); if i > 0 and i < 8 then q = Cam.add(q, { rnd(-14, 14), 0, rnd(-14, 14) }) end; pts[#pts + 1] = q end
      ribbons[#ribbons + 1] = { pts = pts, w = 2.6, col = { 0.85, 0.9, 1.0 }, a = 1 }
      if mem.chBolt <= 0 then mem.chBolt = nil end
    end
    S.shake = shake
    local g = PL.grade or {}
    S.grade = { bloom = g.bloom or 0.75, thresh = g.thresh or 0.72, lift = g.lift, gain = g.gain, sat = g.sat, vig = 0.55, grain = 0.03, flash = flash, fade = 1 - ramp(lt, 0, 0.35) }
    local cardA = ramp(lt, 0.4, 0.9) * (1 - ramp(lt, 3.2, 3.7))
    local cu0 = Close and Close.CU[id] and Close.CU[id].t0
    if cu0 and cu0 < 3.7 then cardA = cardA * (1 - ramp(lt, cu0 - 0.3, cu0)) end -- cpchase2: gone before the crew close-up
    S.card = { lines = { PL.card or "" }, sub = PL.sub, a = cardA, low = true, small = true, plate = true }
    if env.placeFx then env.placeFx(S, PL, dt, c, H) end
    S.anime = { lines = lines, kind = linesKind, col = (require("src.colosseum.plus.intro.CpcAnime").STYLE[id] or {}).line, center = cuAim or c, flash = 0, invert = false } -- cpchase2: (the close-up's lines centre on the crew)
    S.ribbons = ribbons
    local shipOff = b.ship
    if shipOff == nil then shipOff = PL.cave and false or { -60, H * 2 + 110, -170 } end
    mem.chPrev = mem.chPrev or {}
    for ci, cr0 in ipairs(crafts) do -- cpworld1: each craft's pose for CpiCraft (+z forward, the old meshes' scale) and its exhaust / wake / downwash
      local kC = (cr0.veh == "drone") and M.VK.drone * min(1.4, max(0.6, camH / 28)) or (M.VK[cr0.veh] or 3)
      cr0.pose = { pos = cr0.pos, fwd = cr0.f, up = cr0.up, k = kC }
      local prev = mem.chPrev[ci]; mem.chPrev[ci] = cr0.pos
      if craftOn() then
        local sp = 0
        if prev and (dt or 0) > 0 then local dv = Cam.sub(cr0.pos, prev); sp = min(400, sqrt(dv[1] * dv[1] + dv[2] * dv[2] + dv[3] * dv[3]) / dt) end
        local okF, eF = pcall(Craft.fx, S, cr0.veh, cr0.pose, dt, { speed = sp, water = wet and 0 or nil, dead = not cr0.alive })
        if not okF then M.err = tostring(eF) end
        if CGx and Craft.lights then -- cpcraft1: its real lamps (searchlights track the quarry; pools on the ground / sea)
          local okL, eL = pcall(Craft.lights, S, cr0.veh, cr0.pose, { t = lt, dead = not cr0.alive, aim = c, groundY = wet and 0 or gAt(cr0.pos[1], cr0.pos[3]), waterY = wet and 0 or nil }) -- (cpcraft2: + waterY = lamp glints on the sea)
          if not okL then M.err = tostring(eL) end
        end
      end
    end
    if CGx then pcall(CGx.commit, S) end -- cpcraft1: the nearest lamps -> the craft shader + their pools into S.env.points
    S.set = function(R)
      if place.ground then R:lit(place.ground, nil); if place.glow then R:lit(place.glow, nil, 1, 0.9) end end
      if place.world then
        require("src.colosseum.plus.intro.CpcGfx4").draw(R, S, place.world.ground) -- cpworld4: the reflective montage shader
        if place.world.glow then R:lit(place.world.glow, nil, 1, 0.85 + 0.15 * sin(lt * 2.2)) end
        if World.drawInst then pcall(World.drawInst, R, place.world, lt) end -- cpworld2: the nature kit's swaying trees
      end
      if run then pcall(Beat.contactShadows, R, S.actors, gAt(p[1], p[3])) end
      for ciD, cr0 in ipairs(crafts) do
        local v = cr0.veh
        local tint = (not cr0.alive) and { 0.3, 0.27, 0.27 } or nil
        local drawnC = false -- cpworld1: the detailed craft first (CpiCraft), the old meshes only if it can't draw
        if craftOn() then
          local crewO -- cpchase2: the close-up's crew acting; after it the trigger stays closed until the shot is away
          if cr0 == cuCr then crewO = Close.crew(v, cuE.act, cuU)
          elseif Close and Close.CU[id] and Close.CU[id].i == ciD and Close.after(id, lt) then crewO = { trigger = 1, lean = -0.2, [2] = { trigger = 1 } } end
          local okC, rC = pcall(Craft.draw, R, S, v, cr0.pose, { t = lt, glow = cr0.alive and 1 or 0, tint = tint, blink = true, spin = cr0.alive and 1 or 0, crew = crewO, variant = ciD, glass = (cr0 == cuCr) and Close.VIEW[v] and Close.VIEW[v].glass or nil }) -- cpchase2: + crew, variant (the close-up's canopy thinner)
          drawnC = okC and rC ~= false
          if not okC then M.err = tostring(rC) end
        end
        if drawnC then M.stats.craft = M.stats.craft + 1 else M.stats.craftOld = M.stats.craftOld + 1 end
        if drawnC then -- cpworld1: drawn above
        elseif v == "drone" and K.drone then
          local m = Cam.model(cr0.pos, { -cr0.f[1], -cr0.f[2], -cr0.f[3] }, cr0.up, M.VK.drone * min(1.4, max(0.6, camH / 28)))
          R:lit(K.drone.body, m, 1, nil, tint); if cr0.alive then R:lit(K.drone.glow, m, 1, 0.8) end
        else
          local V = X[(v == "sub") and "gunship" or v]
          if V and V.body then
            local m = Cam.model(cr0.pos, cr0.f, cr0.up, M.VK[v] or 3)
            R:lit(V.body, m, 1, 0, tint or (v == "sub" and { 0.45, 0.5, 0.55 } or nil))
            if V.glow and cr0.alive then R:lit(V.glow, m, 1, 1) end
          end
        end
      end
      if shipOff and K.ship then
        local q = ramp(lt, 0, d)
        local sp = Cam.add(E, Cam.add(shipOff, { -260 - 220 * (1 - q), 40 + 30 * (1 - q), -200 - 160 * (1 - q) }))
        local m = { 1.2, 0, 0, sp[1], 0, 1.2, 0, sp[2], 0, 0, 1.2, sp[3], 0, 0, 0, 1 }
        R:lit(K.ship.hull, m); R:lit(K.ship.trim, m); R:lit(K.ship.glow, m, 1, 0.9)
      end
    end
    S.glass = function(R)
      if place.world and (place.world.pool or place.world.fall) then local G4 = require("src.colosseum.plus.intro.CpcGfx4") -- cpworld4: the grove waterfall
        G4.draw(R, S, place.world.pool, nil, 0.82, nil, { water = true }); G4.draw(R, S, place.world.fall, nil, 0.9, nil, { fall = true }) end
      if place.world and place.world.water then
        require("src.colosseum.plus.intro.CpcGfx4").draw(R, S, place.world.water, nil, place.world.waterA or 0.8, nil, { water = true }) -- cpworld4: rippled, reflective water
        R:lit(place.world.glint, { 1, 0, 0, sin(lt * 0.3) * 30, 0, 1, 0, 0, 0, 0, 1, cos(lt * 0.23) * 20, 0, 0, 0, 1 }, 0.5 + 0.3 * sin(lt * 1.7), 1)
      end
    end
  end
  return shot
end

return M
