-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS MONTAGE "MEANWHILE..." (cpcred1; docs/colosseum/CPLUS_INTRO.md "Post-credits"): THE SHOTS.
-- Same shot contract as the opening cinematic (CpiShots: { id, name, dur, run(S, lt, dt) } filling S.cam / S.sky / S.env /
-- S.set / S.glass / S.actors / S.ribbons / S.grade / S.card / S.shake), drawn by the cinematic's own player (CpCredits).
-- The montage: the AERIE's backers - the overseas buyers behind the Collector and Captain VANE - send their capture drones
-- after the legendaries the post-game holds (LQ04-LQ16: each later turns up as a SHADOW in a villain's hands at that same
-- place). One CAPTURE BEAT per place: the legendary at rest -> drones -> lattice beams -> the STASIS LATTICE closes -> a white
-- flash -> it is winched up a light column. Normal colours (not Shadow yet). Location cards, grouped pacing, then the six
-- ORRE legendaries Wes already holds on the backers' holo table, and the AERIE II rising: TO BE CONTINUED.
-- The legendaries are the player's own disc battle models by species index at run time (nothing from the disc here).
-- Original code. -- cpcred1
-- cpwreck3 (user 2026-12-26: the dogs move to the opening; "more polish more detail ... variations in capture animations";
-- "have the enemies attack them in different ways have the pokemon faint and then play the capture animations"): every beat
-- is now FIGHT -> FAINT -> CAPTURE (CpcBeat: varied hunter attacks + capture devices + cameras, clips by motion-table role),
-- on real terrain + set dressing (CpcWorld). The beasts' beats left the montage: their params stay in M.BEASTS for the
-- opening (M.beastShot(id) / M.beat(params)). THE ORRE SIX -> THE MANIFEST (the sixteen in their pods). Cards get a plate.

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set2 = require("src.colosseum.plus.intro.CpiSet2")
local Beat = require("src.colosseum.plus.intro.CpcBeat") -- cpwreck3
local World = require("src.colosseum.plus.intro.CpcWorld") -- cpwreck3
local M = {}
local sin, cos, pi, min, max, abs = math.sin, math.cos, math.pi, math.min, math.max, math.abs
local ramp, smoother = Cam.ramp, Cam.smoother

-- species by the disc's index (Gen 3 rows are the disc's internal order: REGIROCK 401 .. DEOXYS 410), on-screen heights (u)
M.SPECIES = {
  groudon = { 405, 34 }, kyogre = { 404, 30 }, latias = { 407, 15 }, latios = { 408, 16 }, lugia = { 249, 36 },
  regirock = { 401, 22 }, regice = { 402, 22 }, registeel = { 403, 22 }, rayquaza = { 406, 42 }, jirachi = { 409, 8 },
  deoxys = { 410, 20 }, celebi = { 251, 8 }, hooh = { 250, 34 },
  articuno = { 144, 8 }, zapdos = { 145, 8 }, moltres = { 146, 8 }, entei = { 244, 7 }, raikou = { 243, 7 }, suicune = { 245, 7 },
  houndoom = { 229, 9 }, skarmory = { 227, 10 }, tyranitar = { 248, 13 }, -- cpwreck3: the hunters' Shadow Pokemon (drawn dark violet)
}
M.HUNTERS = { houndoom = true, skarmory = true, tyranitar = true } -- cpwreck3
M.SOUND = { zap = 0x41, clank = 0x44, chime = 0x3CA }

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function rotY(a, pos, k)
  k = k or 1
  local c, s = cos(a) * k, sin(a) * k
  return { c, 0, -s, pos and pos[1] or 0, 0, k, 0, pos and pos[2] or 0, s, 0, c, pos and pos[3] or 0, 0, 0, 0, 1 }
end
local function scaleAt(pos, k) return { k, 0, 0, pos[1], 0, k, 0, pos[2], 0, 0, k, pos[3], 0, 0, 0, 1 } end
local function fwdOf(a) return { sin(a), 0, cos(a) } end
local function fadeIO(lt, d, a, b) return 1 - min(ramp(lt, 0, a or 0.35), 1 - ramp(lt, d - (b or 0.35), d)) end

-- ==== the places (sky, light, ground, dressing) ===============================================================================
local SUN_LOW = Cam.norm({ 0.6, -0.2, -0.75 })
local SUN_HIGH = Cam.norm({ -0.3, -0.8, 0.4 })
local function P(t) return t end
M.PLACES = {
  caldera = P{ card = "SUNSCAR CALDERA", sub = "ORRE - THE DEEP DESERT", ground = { 0.16, 0.1, 0.09 }, rock = { 0.24, 0.15, 0.12 }, glow = { 1.0, 0.36, 0.08 },
    sky = { zenith = { 0.12, 0.04, 0.05 }, horizon = { 0.85, 0.28, 0.1 }, sunCol = { 1.0, 0.45, 0.2 }, cloudLit = { 0.9, 0.38, 0.2 }, cloudDark = { 0.2, 0.08, 0.08 }, cloudY = 900, cirrus = 0.3, desert = 1, sandA = { 0.5, 0.2, 0.12 }, sandB = { 0.12, 0.05, 0.05 } },
    env = { sunDir = SUN_LOW, sunCol = { 1.0, 0.5, 0.25 }, ambTop = { 0.3, 0.14, 0.12 }, ambBot = { 0.5, 0.18, 0.06 }, fogCol = { 0.45, 0.14, 0.06 }, fogDen = 0.0016 },
    fx = "embers", grade = { lift = { 0.04, 0.0, 0.0 }, gain = { 1.08, 0.92, 0.82 }, sat = 1.15 } },
  deep = P{ card = "SALTWIND DEEP", sub = "BENEATH THE COVE", ground = { 0.05, 0.12, 0.16 }, rock = { 0.08, 0.16, 0.2 }, glow = { 0.2, 0.7, 1.0 },
    sky = { zenith = { 0.0, 0.03, 0.07 }, horizon = { 0.02, 0.16, 0.26 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.3, 0.6, 0.8 }, ambTop = { 0.1, 0.3, 0.45 }, ambBot = { 0.02, 0.06, 0.1 }, fogCol = { 0.02, 0.14, 0.22 }, fogDen = 0.0045 },
    fx = "bubbles", grade = { lift = { 0.0, 0.02, 0.05 }, gain = { 0.82, 1.0, 1.12 }, sat = 1.05 } },
  isles = P{ card = "SALTWIND ISLES", sub = "THE LIGHTHOUSE ISLE - THE WRECK REEF", ground = { 0.04, 0.1, 0.18 }, rock = { 0.14, 0.14, 0.16 }, glow = { 1.0, 0.92, 0.7 },
    sky = { zenith = { 0.02, 0.03, 0.08 }, horizon = { 0.12, 0.16, 0.3 }, sunCol = { 0.4, 0.45, 0.6 }, cloudLit = { 0.4, 0.45, 0.6 }, cloudDark = { 0.05, 0.06, 0.1 }, cloudY = 700, night = 1, cirrus = 0.5 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.52, 0.6, 0.84 }, ambTop = { 0.2, 0.26, 0.44 }, ambBot = { 0.05, 0.08, 0.14 }, fogCol = { 0.08, 0.12, 0.22 }, fogDen = 0.0011 }, -- cpworld1: a brighter moon (LATIAS / LATIOS read dark on phones)
    fx = "spray", sea = true, mirror = true, grade = { lift = { 0.01, 0.02, 0.05 }, gain = { 1.02, 1.08, 1.2 }, sat = 0.95 } },
  shoals = P{ card = "THE WHIRL SHOALS", sub = "BEYOND THE ISLES", ground = { 0.04, 0.08, 0.1 }, rock = { 0.12, 0.13, 0.15 }, glow = { 0.8, 0.9, 1.0 },
    sky = { zenith = { 0.04, 0.05, 0.07 }, horizon = { 0.16, 0.19, 0.24 }, sunCol = { 0.3, 0.32, 0.36 }, cloudLit = { 0.35, 0.37, 0.42 }, cloudDark = { 0.05, 0.05, 0.07 }, cloudY = 260, cloudK = 0.002, cirrus = 0.1 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.45, 0.5, 0.6 }, ambTop = { 0.2, 0.22, 0.28 }, ambBot = { 0.05, 0.07, 0.09 }, fogCol = { 0.12, 0.14, 0.17 }, fogDen = 0.0018 },
    fx = "rain", sea = true, mirror = true, storm = true, grade = { lift = { 0.01, 0.01, 0.02 }, gain = { 0.92, 0.96, 1.04 }, sat = 0.75 } },
  vaults = P{ card = "THE THREE VAULTS", sub = "ROCK VAULT - ICE VAULT - RUSTGATE DEEP LAB", ground = { 0.13, 0.11, 0.1 }, rock = { 0.2, 0.18, 0.16 }, glow = { 1.0, 0.78, 0.35 },
    sky = { zenith = { 0.01, 0.01, 0.01 }, horizon = { 0.03, 0.025, 0.02 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.52, 0.47, 0.4 }, ambTop = { 0.32, 0.27, 0.23 }, ambBot = { 0.14, 0.12, 0.1 }, fogCol --[[ cpworld4: lifted (the capture end frames) ]] = { 0.05, 0.04, 0.03 }, fogDen = 0.0022 }, -- cpworld1: the hunters' floodlights light the vaults (read on phones)
    fx = "dust", cave = true, grade = { lift = { 0.03, 0.025, 0.02 }, gain = { 1.12, 1.04, 0.95 }, sat = 0.9 } },
  spire = P{ card = "HIGHMESA SPIRE", sub = "ABOVE THE CLOUDS", ground = { 0.32, 0.24, 0.2 }, rock = { 0.42, 0.32, 0.26 }, glow = { 0.6, 1.0, 0.7 },
    sky = { zenith = { 0.1, 0.16, 0.36 }, horizon = { 1.0, 0.6, 0.34 }, sunCol = { 1.0, 0.65, 0.38 }, cloudLit = { 1.0, 0.72, 0.52 }, cloudDark = { 0.32, 0.26, 0.42 }, cloudY = -500, cloudK = 0.0009, cirrus = 0.8 },
    env = { sunDir = SUN_LOW, sunCol = { 1.1, 0.76, 0.5 }, ambTop = { 0.4, 0.45, 0.6 }, ambBot = { 0.4, 0.3, 0.28 }, fogCol = { 0.9, 0.6, 0.45 }, fogDen = 0.0004 },
    fx = "wind", grade = { lift = { 0.02, 0.01, 0.03 }, gain = { 1.05, 0.98, 0.94 }, sat = 1.12 } },
  observatory = P{ card = "THE MESA OBSERVATORY", sub = "WATCHTOWER MESA - THE WISHING NIGHT", ground = { 0.18, 0.15, 0.16 }, rock = { 0.6, 0.6, 0.66 }, glow = { 1.0, 0.95, 0.6 },
    sky = { zenith = { 0.0, 0.01, 0.05 }, horizon = { 0.08, 0.1, 0.22 }, sunCol = { 0.3, 0.32, 0.5 }, cloudY = 1e6, night = 1, cirrus = 0 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.46, 0.49, 0.72 }, ambTop = { 0.17, 0.19, 0.32 }, ambBot = { 0.07, 0.06, 0.08 }, fogCol --[[ cpworld4: lifted (JIRACHI mid-beat) ]] = { 0.05, 0.06, 0.12 }, fogDen = 0.0006 },
    fx = "stars", grade = { lift = { 0.0, 0.01, 0.04 }, gain = { 0.95, 0.97, 1.1 }, sat = 1.0 } },
  starfall = P{ card = "STARFALL BASIN", sub = "ORRE - THE IMPACT SITE", ground = { 0.2, 0.17, 0.16 }, rock = { 0.3, 0.27, 0.26 }, glow = { 0.9, 0.3, 1.0 },
    sky = { zenith = { 0.01, 0.0, 0.04 }, horizon = { 0.2, 0.1, 0.3 }, sunCol = { 0.5, 0.3, 0.6 }, cloudY = 1e6, night = 1, cirrus = 0.3, desert = 1, sandA = { 0.3, 0.22, 0.3 }, sandB = { 0.08, 0.05, 0.1 } },
    env = { sunDir = SUN_LOW, sunCol = { 0.8, 0.62, 0.98 }, ambTop = { 0.33, 0.25, 0.45 }, ambBot = { 0.16, 0.11, 0.14 }, fogCol --[[ cpworld4: lifted (DEOXYS) ]] = { 0.14, 0.09, 0.2 }, fogDen = 0.0008 }, -- cpworld1: more readable (DEOXYS's crater was a purple murk)
    fx = "meteors", grade = { lift = { 0.03, 0.02, 0.05 }, gain = { 1.08, 1.0, 1.12 }, sat = 1.05 } },
  grove = P{ waterfall = true, card = "THE TIME GROVE", sub = "UNDER THE RELIC FOREST", ground = { 0.08, 0.14, 0.06 }, rock = { 0.2, 0.14, 0.09 }, glow = { 0.6, 1.0, 0.5 }, leaves = true, -- cpworld2: falling leaves; cpworld4: waterfall = the falls' spray + mist (placeFx)

    sky = { zenith = { 0.02, 0.06, 0.03 }, horizon = { 0.1, 0.2, 0.1 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.6, 0.9, 0.5 }, ambTop = { 0.2, 0.32, 0.16 }, ambBot = { 0.06, 0.08, 0.04 }, fogCol = { 0.1, 0.2, 0.1 }, fogDen = 0.0028 },
    fx = "motes", trees = true, grade = { lift = { 0.0, 0.02, 0.0 }, gain = { 0.95, 1.08, 0.9 }, sat = 1.1 } },
  summit = P{ card = "MT. BATTLE SUMMIT", sub = "ORRE - AT FIRST LIGHT", ground = { 0.36, 0.3, 0.26 }, rock = { 0.46, 0.4, 0.34 }, glow = { 1.0, 0.85, 0.4 },
    sky = { zenith = { 0.22, 0.36, 0.66 }, horizon = { 1.0, 0.78, 0.5 }, sunCol = { 1.0, 0.82, 0.55 }, cloudLit = { 1.0, 0.88, 0.75 }, cloudDark = { 0.45, 0.45, 0.6 }, cloudY = -300, cloudK = 0.0011, cirrus = 0.7 },
    env = { sunDir = SUN_LOW, sunCol = { 1.15, 0.95, 0.7 }, ambTop = { 0.45, 0.5, 0.65 }, ambBot = { 0.45, 0.36, 0.3 }, fogCol = { 1.0, 0.8, 0.6 }, fogDen = 0.0003 },
    fx = "feathers", grade = { lift = { 0.02, 0.015, 0.0 }, gain = { 1.08, 1.0, 0.9 }, sat = 1.15 } },
  -- cpwreck2 (user 2026-12-26: "the birds and the beasts should have their own capture scenes animated"): the THREE CROWNS (the
  -- birds, one sweep) and the ROAMING LANDS (the beasts) - far beyond Orre, across the sea: other birds / beasts of their kind
  -- (the ones of Orre are the player's: I5 / LQ02-03 / the disc's Shadow beasts), so nothing contradicts C+'s own captures
  rime = P{ card = "THE RIMEFROST CROWN", sub = "THE THREE CROWNS - FAR NORTH, BEYOND THE SEA", ground = { 0.62, 0.68, 0.76 }, rock = { 0.36, 0.42, 0.52 }, glow = { 0.6, 0.9, 1.0 },
    sky = { zenith = { 0.12, 0.2, 0.36 }, horizon = { 0.7, 0.8, 0.92 }, sunCol = { 0.85, 0.9, 1.0 }, cloudLit = { 0.9, 0.94, 1.0 }, cloudDark = { 0.4, 0.46, 0.58 }, cloudY = -200, cloudK = 0.0012, cirrus = 0.6 },
    env = { sunDir = SUN_LOW, sunCol = { 0.9, 0.95, 1.1 }, ambTop = { 0.45, 0.52, 0.66 }, ambBot = { 0.4, 0.44, 0.5 }, fogCol = { 0.7, 0.78, 0.9 }, fogDen = 0.0012 },
    fx = "snow", peaks = true, grade = { lift = { 0.0, 0.01, 0.03 }, gain = { 0.78, 0.84, 0.95 }, sat = 1.0, bloom = 0.4, thresh = 0.88 } }, -- cpwreck3: (r3) less glare; cpwreck4: softer bloom (still white-out)
  thunder = P{ card = "THE THUNDERHEAD CROWN", sub = "THE THREE CROWNS - THE STORM RIDGE", ground = { 0.2, 0.2, 0.24 }, rock = { 0.3, 0.3, 0.34 }, glow = { 1.0, 0.92, 0.3 },
    sky = { zenith = { 0.04, 0.04, 0.07 }, horizon = { 0.2, 0.2, 0.26 }, sunCol = { 0.35, 0.35, 0.4 }, cloudLit = { 0.42, 0.42, 0.5 }, cloudDark = { 0.06, 0.06, 0.09 }, cloudY = 220, cloudK = 0.002, cirrus = 0.2 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.64, 0.66, 0.74 }, ambTop = { 0.28, 0.28, 0.36 }, ambBot = { 0.1, 0.1, 0.12 }, fogCol = { 0.12, 0.12, 0.16 }, fogDen = 0.0016 }, -- cpworld4: lifted (the ZAPDOS chase)
    fx = "rain", storm = true, peaks = true, grade = { lift = { 0.015, 0.015, 0.025 }, gain = { 1.0, 1.0, 1.08 }, sat = 0.86 } },
  emberrim = P{ card = "THE EMBER CROWN", sub = "THE THREE CROWNS - THE FIRE RIM", ground = { 0.14, 0.08, 0.07 }, rock = { 0.26, 0.14, 0.1 }, glow = { 1.0, 0.45, 0.1 },
    sky = { zenith = { 0.1, 0.03, 0.04 }, horizon = { 0.95, 0.4, 0.14 }, sunCol = { 1.0, 0.5, 0.2 }, cloudLit = { 1.0, 0.5, 0.25 }, cloudDark = { 0.22, 0.08, 0.06 }, cloudY = -150, cloudK = 0.0011, cirrus = 0.4 },
    env = { sunDir = SUN_LOW, sunCol = { 1.1, 0.55, 0.25 }, ambTop = { 0.32, 0.16, 0.12 }, ambBot = { 0.55, 0.2, 0.06 }, fogCol = { 0.5, 0.18, 0.06 }, fogDen = 0.0012 },
    fx = "embers", peaks = true, grade = { lift = { 0.04, 0.0, 0.0 }, gain = { 1.1, 0.92, 0.8 }, sat = 1.15 } },
  steppe = P{ card = "THE STORMPLAIN", sub = "THE ROAMING LANDS - ACROSS THE SEA", ground = { 0.3, 0.32, 0.16 }, rock = { 0.34, 0.3, 0.26 }, glow = { 1.0, 0.95, 0.4 },
    sky = { zenith = { 0.08, 0.08, 0.16 }, horizon = { 0.5, 0.42, 0.5 }, sunCol = { 0.7, 0.6, 0.6 }, cloudLit = { 0.7, 0.6, 0.66 }, cloudDark = { 0.14, 0.12, 0.2 }, cloudY = 300, cloudK = 0.0016, cirrus = 0.3 },
    env = { sunDir = SUN_LOW, sunCol = { 0.8, 0.7, 0.7 }, ambTop = { 0.28, 0.26, 0.36 }, ambBot = { 0.2, 0.2, 0.1 }, fogCol = { 0.36, 0.3, 0.36 }, fogDen = 0.0009 },
    fx = "wind", storm = true, grade = { lift = { 0.01, 0.01, 0.03 }, gain = { 1.0, 0.98, 1.02 }, sat = 0.95 } },
  ashen = P{ card = "THE ASHEN STEPPE", sub = "THE ROAMING LANDS - THE OLD FIRE", ground = { 0.16, 0.14, 0.13 }, rock = { 0.22, 0.18, 0.16 }, glow = { 1.0, 0.4, 0.12 },
    sky = { zenith = { 0.05, 0.03, 0.03 }, horizon = { 0.42, 0.2, 0.12 }, sunCol = { 0.8, 0.36, 0.2 }, cloudLit = { 0.6, 0.3, 0.2 }, cloudDark = { 0.1, 0.06, 0.06 }, cloudY = 400, cirrus = 0.2, night = 0.5 },
    env = { sunDir = SUN_LOW, sunCol = { 0.9, 0.45, 0.25 }, ambTop = { 0.18, 0.12, 0.12 }, ambBot = { 0.3, 0.12, 0.06 }, fogCol = { 0.22, 0.1, 0.06 }, fogDen = 0.0018 },
    fx = "embers", grade = { lift = { 0.03, 0.0, 0.0 }, gain = { 1.08, 0.92, 0.84 }, sat = 1.05 } },
  mirrorlake = P{ card = "THE MIRRORLAKE", sub = "THE ROAMING LANDS - THE NORTH WIND'S SPRING", ground = { 0.06, 0.12, 0.18 }, rock = { 0.2, 0.24, 0.3 }, glow = { 0.5, 0.9, 1.0 },
    sky = { zenith = { 0.02, 0.04, 0.12 }, horizon = { 0.2, 0.32, 0.46 }, sunCol = { 0.5, 0.6, 0.8 }, cloudLit = { 0.5, 0.6, 0.76 }, cloudDark = { 0.06, 0.08, 0.14 }, cloudY = 500, night = 0.7, cirrus = 0.4 },
    env = { sunDir = SUN_HIGH, sunCol = { 0.5, 0.62, 0.85 }, ambTop = { 0.16, 0.24, 0.38 }, ambBot = { 0.04, 0.08, 0.12 }, fogCol = { 0.14, 0.22, 0.32 }, fogDen = 0.0016 },
    fx = "mist", sea = true, mirror = true, grade = { lift = { 0.0, 0.02, 0.05 }, gain = { 0.88, 1.0, 1.12 }, sat = 0.95 } },
}

-- cpwreck3 (user 2026-12-26: "do the rest of the legendaries too" - each its own beat): the pairs / trios split into places
-- of their own: LATIAS at THE LIGHTHOUSE ISLE, LATIOS at THE WRECK REEF; the REGIS one chamber after another (three vaults)
do
  local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end
  local P0 = M.PLACES
  P0.isles.card, P0.isles.sub = "THE LIGHTHOUSE ISLE", "SALTWIND ISLES - THE NORTH LIGHT"
  local reef = copy(P0.isles); reef.card, reef.sub = "THE WRECK REEF", "SALTWIND ISLES - WHERE THE FREIGHTER WENT DOWN"; reef.fx = "spray"; P0.reef = reef
  local rv = copy(P0.vaults); rv.card, rv.sub, rv.glow = "THE ROCK VAULT", "THE THREE VAULTS - I", { 1.0, 0.7, 0.35 }; P0.rockvault = rv
  local iv = copy(P0.vaults); iv.card, iv.sub, iv.glow = "THE ICE VAULT", "THE THREE VAULTS - II", { 0.5, 0.85, 1.0 }; iv.fx = "snow"
  iv.env = copy(P0.vaults.env); iv.env.sunCol = { 0.36, 0.44, 0.54 }; iv.env.ambTop = { 0.2, 0.27, 0.34 }; --[[ cpworld4: lifted ]] iv.env.fogCol = { 0.03, 0.05, 0.08 }; iv.grade = { lift = { 0.01, 0.02, 0.04 }, gain = { 1.0, 1.06, 1.14 }, sat = 0.9 }; P0.icevault = iv -- cpworld1: brighter (floodlights)
  local sv = copy(P0.vaults); sv.card, sv.sub, sv.glow = "RUSTGATE DEEP LAB", "THE THREE VAULTS - III", { 1.0, 0.55, 0.25 }; P0.steelvault = sv
end

-- a place's set (built once per montage, kept in the player's sets table)
local function buildPlace(id, PL, low, keep)
  local g, e = Gfx.geo(), Gfx.geo()
  local seg = low and 20 or 36
  if id == "holo" then
    g:cyl(0, 0, 300, 300, -2, 0, low and 16 or 32, { 0.03, 0.04, 0.05 }, 0, true)
    g:cyl(0, 0, 32, 34, 0, 2.5, low and 16 or 40, { 0.08, 0.1, 0.12 }, 0, true)
    e:torus(0, 2.6, 0, 30, 0.5, low and 24 or 48, 6, { 0.3, 0.85, 1.0 }, 1)
    e:torus(0, 2.6, 0, 22, 0.25, low and 24 or 48, 6, { 0.3, 0.85, 1.0 }, 1)
    do -- cpworld1: the carrier's hold round the pods - deck rings, curved ribbed walls, a catwalk, consoles, ceiling lamps, cable runs
      local nR = low and 12 or 20
      for k = 1, 3 do e:torus(0, 0.2, 0, 60 + k * 30, 0.35, low and 24 or 48, 4, { 0.2, 0.55, 0.8 }, 0.5) end -- deck guide rings
      for k = 0, nR - 1 do local a = k / nR * 2 * pi; local c, s = cos(a), sin(a) -- the ribs: up the wall and over
        g:box(-3, 0, 200, 3, 80, 206, { 0.16, 0.18, 0.22 }, 0, function(p) return { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c } end) -- (the manifest's eye starts at r 151: the hull stays well behind it)
        g:box(-3, 74, 150, 3, 80, 200, { 0.16, 0.18, 0.22 }, 0, function(p) return { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c } end)
        if k % 2 == 0 then e:box(-1.2, 20, 199, 1.2, 56, 199.6, { 0.3, 0.8, 1.0 }, 0.6, function(p) return { p[1] * c - p[3] * s, p[2], p[1] * s + p[3] * c } end) end
      end
      g:cyl(0, 0, 208, 208, 0, 80, low and 16 or 32, { 0.08, 0.09, 0.12 }, 0, false) -- the hull skin behind the ribs
      g:cyl(0, 0, 172, 172, 34, 36, low and 24 or 40, { 0.22, 0.24, 0.28 }, 0, false); g:cyl(0, 0, 186, 186, 34, 36, low and 24 or 40, { 0.22, 0.24, 0.28 }, 0, false) -- the catwalk ring
      g:cyl(0, 0, 172, 186, 35, 35.2, low and 24 or 40, { 0.18, 0.2, 0.24 }, 0, false)
      e:torus(0, 40, 0, 172, 0.3, low and 24 or 40, 3, { 1.0, 0.6, 0.2 }, 0.7) -- its hand rail (amber)
      for k = 0, (low and 3 or 6) do local a = k / (low and 3 or 6) * 2 * pi + 0.3; local x, z = cos(a) * 112, sin(a) * 112 -- consoles on the deck
        g:box(x - 6, 0, z - 4, x + 6, 10, z + 4, { 0.2, 0.22, 0.26 }, 0); e:box(x - 5, 10, z - 3, x + 5, 10.3, z + 3, { 0.3, 0.9, 1.0 }, 0.8) end
      for k = 0, (low and 4 or 8) do local a = k / (low and 4 or 8) * 2 * pi; e:cyl(cos(a) * 176, sin(a) * 176, 4, 4, 70, 72, 8, { 0.8, 0.9, 1.0 }, 0.9, true) end -- lamps under the rib tops
    end
    return { ground = g:mesh(), glow = e:mesh() }
  end
  local wld = World.build(id, low, keep) -- cpwreck3: real terrain + dressing (the old cones / boxes below stay only as a fallback)
  if wld then return { world = wld } end
  if PL.sea then g:cyl(0, 0, 1400, 1400, -1.5, -0.5, seg, PL.ground, 0, true)
  else g:cyl(0, 0, 900, 1100, -6, 0, seg, PL.ground, 0, true) end
  local n = low and 10 or 18
  love.math.setRandomSeed(#id * 977 + 13)
  for i = 1, n do -- outcrops / pillars / trunks ringing the stage
    local a = i / n * 2 * pi + rnd(-0.2, 0.2)
    local r = PL.cave and rnd(270, 360) or rnd(90, 220) -- (cave pillars stand well outside the camera's orbit: harness r3 had them filling the frame)
    local x, z = cos(a) * r, sin(a) * r
    local h = PL.cave and rnd(60, 140) or rnd(8, 46)
    local w = rnd(10, 26)
    if PL.trees then g:cyl(x, z, rnd(4, 7), rnd(3, 5), 0, rnd(80, 140), 8, PL.rock, 0, false)
    else g:box(x - w / 2, 0, z - w / 2, x + w / 2, h, z + w / 2, PL.rock, 0) end
  end
  -- the place's glowing marks (lava cracks, vault glyphs, grove roots ...): emissive
  for i = 1, (low and 8 or 14) do
    local a = i / 14 * 2 * pi
    local r = rnd(30, 70)
    e:box(cos(a) * r - 6, 0.1, sin(a) * r - 0.6, cos(a) * r + 6, 0.5, sin(a) * r + 0.6, PL.glow, 1)
  end
  if id == "observatory" then g:sphere(0, -10, -160, 90, seg, 10, { 0.62, 0.62, 0.68 }, 0, 0, pi / 2); e:torus(0, 0, -160, 90, 1.2, seg, 6, PL.glow, 1) end
  if id == "spire" then g:cyl(0, -140, 26, 18, -400, 220, seg, PL.rock, 0, true) end
  if id == "starfall" then g:box(-150, 0, -120, -134, 160, -104, { 0.5, 0.5, 0.55 }, 0); e:box(-149, 158, -119, -135, 164, -105, { 1, 0.2, 0.2 }, 1) end
  if id == "isles" then g:cyl(-160, -120, 12, 9, 0, 90, 10, { 0.85, 0.85, 0.8 }, 0, true); e:cyl(-160, -120, 10, 10, 90, 102, 10, PL.glow, 1, true) end
  if id == "vaults" then for k = -1, 1 do g:box(k * 70 - 18, 0, -20, k * 70 + 18, 8, 20, PL.rock, 0) end end
  if PL.peaks then -- cpwreck2: the crowns - a ring of tall far peaks (snow caps on the rime crown) + the bird's own crag
    for i = 1, (low and 7 or 12) do
      local a = i / (low and 7 or 12) * 2 * pi + rnd(-0.15, 0.15)
      local r, h, w = rnd(420, 620), rnd(160, 320), rnd(70, 120)
      local x, z = cos(a) * r, sin(a) * r
      g:cyl(x, z, w, 4, 0, h, low and 6 or 9, PL.rock, 0, false)
      if id == "rime" then g:cyl(x, z, w * 0.32, 2, h * 0.68, h + 1, low and 6 or 9, { 0.8, 0.84, 0.9 }, 0, false) end -- cpwreck4: caps dimmed
    end
    g:cyl(0, 0, 34, 18, -2, 22, low and 8 or 14, PL.rock, 0, true) -- the crag the bird perches above
  end
  if id == "steppe" then for i = 1, (low and 16 or 40) do local a, r = rnd(0, 2 * pi), rnd(40, 300); g:cyl(cos(a) * r, sin(a) * r, rnd(1.5, 3), 0.3, 0, rnd(4, 9), 5, { 0.42, 0.44, 0.2 }, 0, false) end end
  if id == "ashen" then for i = 1, (low and 6 or 12) do local a, r = rnd(0, 2 * pi), rnd(80, 260); g:cyl(cos(a) * r, sin(a) * r, rnd(3, 5), rnd(1.5, 3), 0, rnd(30, 70), 6, { 0.08, 0.06, 0.05 }, 0, true) end end -- burnt trunks
  if id == "mirrorlake" then g:cyl(0, 0, 26, 30, -1, 1.2, low and 12 or 24, { 0.2, 0.24, 0.3 }, 0, true) end -- the stone in the spring
  return { ground = g:mesh(), glow = e:mesh() }
end
-- cpworld4: SPREAD PREBUILD. The places used to build on their shot's first frame (a 25-80 ms hitch at a cut on a phone).
-- prebuildStep (CpCredits, once a frame) builds the list's places ahead, in list order, inside a coroutine that gives back
-- the frame after budgetMs (CpcWorld.tick). A shot that needs a place first finishes any build in flight, then its own.
local function finishPre(sets)
  local P = sets.cpcPre
  if not (P and P.co) then return end
  local Wd = World
  while P.co and coroutine.status(P.co) ~= "dead" do
    Wd._co = { th = P.co, deadline = math.huge }
    local okR, eR = coroutine.resume(P.co)
    Wd._co = nil
    if not okR then M.err = "prebuild: " .. tostring(eR); break end
  end
  P.co = nil
end
function M.prebuildStep(sets, list, low, budgetMs)
  if not (sets and list) then return true end
  sets.cpc = sets.cpc or {}
  local P = sets.cpcPre or { i = 1 }
  sets.cpcPre = P
  if P.done then return true end
  local t0 = love.timer.getTime()
  local deadline = t0 + (budgetMs or 5) / 1000
  while love.timer.getTime() < deadline do
    if not P.co then -- the next place the list needs that is not built yet
      local id, keep
      if not P.kit and (P.first or P.i > #list) and World.stepLoads then P.kit = true; if not sets.cpcKit3 then P.co = coroutine.create(function() World.kit(sets, low) end) end end -- cpcmod1: the captors' kit (launcher, carrier) right after the first place, spread the same way (it was built at the first beat's cut)
      while not P.co and P.i <= #list and not id do
        local s = list[P.i]; P.i = P.i + 1
        local pr = s and s.params
        local pid = pr and (pr.chasePlace or pr.place)
        if pid and M.PLACES[pid] and not sets.cpc[pid] then
          id = pid
          keep = s.keep or (pr.chaseOf and M.shots[pr.chaseOf] and M.shots[pr.chaseOf].keep)
        end
      end
      if not P.co then -- cpcmod1: (the kit's own coroutine)
      if not id then P.done = true; return true end
      P.id = id; P.first = true -- cpcmod1
      P.co = coroutine.create(function() M.place(sets, id, low, keep) end)
      end
    end
    World._co = { th = P.co, deadline = deadline }
    if World.stepLoads then World.stepLoads(true) end -- cpcmod1
    local okR, eR = coroutine.resume(P.co)
    World._co = nil
    if World.stepLoads then World.stepLoads(false) end -- cpcmod1
    if not okR then M.err = "prebuild: " .. tostring(eR); P.co = nil
    elseif coroutine.status(P.co) == "dead" then P.co = nil; M.stats = M.stats or {}; M.stats.prebuilt = (M.stats.prebuilt or 0) + 1 end
  end
  return false
end
function M.place(sets, id, low, keep) -- cpwreck3: keep = the beat camera's keep-out points { x, z, r }
  sets.cpc = sets.cpc or {}
  if sets.cpcPre and sets.cpcPre.co and coroutine.running() ~= sets.cpcPre.co then finishPre(sets) end -- cpworld4
  if not sets.cpc[id] then local ok, s = pcall(buildPlace, id, M.PLACES[id] or {}, low, keep); sets.cpc[id] = ok and s or {}; if not ok then M.err = tostring(s) end end
  return sets.cpc[id]
end

-- the capture kit (the AERIE's drones and stasis lattice - the opening cinematic's own pieces)
local function kit(sets, low)
  sets.cpcKit = sets.cpcKit or { drone = Set2.drone(low), lattice = Set2.lattice(low) }
  return sets.cpcKit
end

-- the place's weather / particles, per frame
local function placeFx(S, PL, dt, c, H)
  local pool, rate = S.pool, (S.low and 0.5 or 1)
  local function e(n, f) for _ = 1, math.floor(n * dt * rate + love.math.random()) do Gfx.emit(pool, f()) end end
  local fx = PL.fx
  if fx == "embers" then e(40, function() return { pos = { c[1] + rnd(-90, 90), rnd(0, 6), c[3] + rnd(-90, 90) }, vel = { rnd(-2, 2), rnd(8, 22), rnd(-2, 2) }, life = rnd(2, 4), size = rnd(0.3, 0.8), col = { 1, rnd(0.3, 0.6), 0.1, 0.9 }, add = true } end)
  elseif fx == "bubbles" then e(30, function() return { pos = { c[1] + rnd(-70, 70), rnd(0, 20), c[3] + rnd(-70, 70) }, vel = { 0, rnd(8, 16), 0 }, life = rnd(3, 5), size = rnd(0.3, 0.9), col = { 0.6, 0.9, 1.0, 0.5 }, add = true } end)
  elseif fx == "spray" then e(25, function() return { pos = { c[1] + rnd(-80, 80), 0, c[3] + rnd(-80, 80) }, vel = { rnd(-4, 4), rnd(6, 14), rnd(-4, 4) }, grav = 18, life = 1.6, size = rnd(0.5, 1.2), col = { 0.8, 0.9, 1.0, 0.35 } } end)
  elseif fx == "rain" then e(140, function() return { pos = { c[1] + rnd(-120, 120), rnd(60, 120), c[3] + rnd(-120, 120) }, vel = { -8, -140, 0 }, life = 0.9, size = rnd(0.12, 0.2), col = { 0.75, 0.8, 0.9, 0.5 } } end)
  elseif fx == "dust" then e(14, function() return { pos = { c[1] + rnd(-60, 60), rnd(2, 40), c[3] + rnd(-60, 60) }, vel = { rnd(-1, 1), rnd(-0.5, 0.5), rnd(-1, 1) }, life = rnd(3, 6), size = rnd(0.2, 0.5), col = { 1, 0.85, 0.6, 0.4 }, add = true } end)
  elseif fx == "wind" then e(30, function() return { pos = { c[1] - 140, c[2] + rnd(-40, 60), c[3] + rnd(-80, 80) }, vel = { rnd(110, 160), rnd(-4, 4), 0 }, life = 2.4, size = rnd(0.2, 0.4), grow = 1.5, col = { 1, 0.95, 0.9, 0.3 }, add = true } end)
  elseif fx == "stars" then e(18, function() return { pos = { c[1] + rnd(-40, 40), c[2] + rnd(0, 40), c[3] + rnd(-40, 40) }, vel = { 0, rnd(-1, 1), 0 }, life = rnd(1, 2.4), size = rnd(0.2, 0.6), col = { 1, 0.95, 0.6, 1 }, add = true } end)
  elseif fx == "meteors" then e(2.2, function() return { pos = { c[1] + rnd(-300, 300), 400, c[3] - 400 }, vel = { rnd(-60, 60), -260, rnd(60, 120) }, life = 1.6, size = rnd(1.2, 2.4), col = { 1, 0.6, 1, 1 }, add = true } end)
  elseif fx == "motes" then e(24, function() return { pos = { c[1] + rnd(-60, 60), rnd(0, 40), c[3] + rnd(-60, 60) }, vel = { rnd(-2, 2), rnd(1, 4), rnd(-2, 2) }, life = rnd(2.5, 4.5), size = rnd(0.25, 0.6), col = { 0.7, 1, 0.5, 0.9 }, add = true } end)
  elseif fx == "snow" then e(60, function() return { pos = { c[1] + rnd(-120, 120), c[2] + rnd(20, 90), c[3] + rnd(-120, 120) }, vel = { rnd(10, 30), rnd(-14, -6), rnd(-4, 4) }, life = rnd(2.5, 4), size = rnd(0.25, 0.6), col = { 0.95, 0.97, 1.0, 0.8 }, add = true } end) -- cpwreck2
  elseif fx == "mist" then e(8, function() return { pos = { c[1] + rnd(-90, 90), rnd(0, 6), c[3] + rnd(-90, 90) }, vel = { rnd(-3, 3), rnd(0.5, 2), rnd(-3, 3) }, life = rnd(3, 5), size = rnd(8, 16), grow = 3, col = { 0.7, 0.85, 1.0, 0.08 } } end) -- cpwreck2
  elseif fx == "feathers" then e(10, function() return { pos = { c[1] + rnd(-40, 40), c[2] + H + rnd(0, 20), c[3] + rnd(-40, 40) }, vel = { rnd(-6, 6), rnd(-6, -2), rnd(-6, 6) }, life = rnd(3, 5), size = rnd(0.5, 1.0), col = { 1, rnd(0.5, 0.9), 0.3, 0.9 }, add = true } end)
  end
  if PL.waterfall then -- cpworld4: the grove falls - spray off the landing, mist rolling over the pool, droplets off the lip
    local okF, L4 = pcall(require, "src.colosseum.plus.intro.CpcLand4")
    local F = okF and L4.FALL
    local st = okF and L4.stats.fall
    if F and st then
      local b, tp = st.base, st.top
      local function at(f, s) local x, z = L4.WP(f, s); return x, z end
      local dx, dz = F.dir[1], F.dir[2]
      e(26, function() local x, z = at(11 + rnd(-3, 3), rnd(-9, 9)); local v = rnd(4, 14); return { pos = { x, b + rnd(0, 3), z }, vel = { dx * v + rnd(-3, 3), rnd(8, 20), dz * v + rnd(-3, 3) }, grav = 22, life = rnd(0.9, 1.5), size = rnd(0.5, 1.1), col = { 0.9, 0.95, 1.0, 0.45 } } end)
      e(5, function() local x, z = at(11 + rnd(0, 16), rnd(-14, 14)); local v = rnd(2, 6); return { pos = { x, b + rnd(0, 5), z }, vel = { dx * v, rnd(1, 3), dz * v }, life = rnd(3, 5), size = rnd(8, 14), grow = 2.5, col = { 0.82, 0.9, 0.95, 0.09 } } end)
      e(6, function() local x, z = at(4, rnd(-12, 12)); local v = rnd(3, 8); return { pos = { x, tp, z }, vel = { dx * v, rnd(-2, 2), dz * v }, grav = 30, life = rnd(1.2, 2), size = rnd(0.25, 0.5), col = { 0.9, 0.96, 1.0, 0.6 } } end)
    end
  end
  if PL.leaves then -- cpworld2: leaves drifting down out of the canopy (dark greens / sun-lit yellow-greens, a sideways flutter)
    e(9, function() local g = rnd(0, 1); return { pos = { c[1] + rnd(-110, 110), c[2] + rnd(40, 90), c[3] + rnd(-110, 110) }, vel = { rnd(-5, 5) + 4, rnd(-7, -3), rnd(-5, 5) }, drag = 0.2,
      life = rnd(4, 6), size = rnd(0.45, 0.8), col = { 0.25 + g * 0.35, 0.42 + g * 0.25, 0.12, 0.95 } } end)
  end
end

-- ==== the CAPTURE BEAT =======================================================================================================
-- b = { id, place, subjects = { { name, at = {x,y,z}, face = radians, h? } }, dur, eye0, eye1, at?, fov?, roll? }
local function captureShot(b)
  local PL = M.PLACES[b.place]
  return { id = b.id, name = b.name or b.place, dur = b.dur, cast = b.subjects, run = function(S, lt, dt)
    local d = b.dur
    local u = lt / d
    local place = M.place(S.sets, b.place, S.low)
    local K = kit(S.sets, S.low)
    -- the group's centre (mid-height): the camera, drones, lattice and column key on it
    local c, H = { 0, 0, 0 }, 0
    for _, s in ipairs(b.subjects) do local h = s.h or M.SPECIES[s.name][2]; c = Cam.add(c, { s.at[1], s.at[2] + h * 0.5, s.at[3] }); H = max(H, h) end
    c = Cam.scale(c, 1 / #b.subjects)
    local spread = 0
    for _, s in ipairs(b.subjects) do spread = max(spread, abs(s.at[1] - c[1]), abs(s.at[3] - c[3])) end
    -- timing: rest 0-0.32, drones in 0.12-0.4, beams 0.34-0.62, lattice closes 0.4-0.62, flash 0.62, lift 0.68-1
    local tFlash = 0.62
    local close = ramp(u, 0.4, tFlash, smoother)
    local lift = ramp(u, 0.68, 1.0, Cam.easeIn) * (H * 1.6 + 30)
    local eu = smoother(u)
    local at = Cam.add(b.at or c, { 0, lift * 0.55, 0 })
    S.cam = { eye = Cam.lerp3(b.eye0, b.eye1, eu), at = at, fov = b.fov or Cam.lerp(46, 38, eu), roll = (b.roll or 0) * sin(u * pi) }
    S.sky = {}
    for k, v in pairs(PL.sky) do S.sky[k] = v end
    S.sky.sunDir = PL.env.sunDir
    local env = {}
    for k, v in pairs(PL.env) do env[k] = v end
    local pulse = 0.5 + 0.5 * sin(lt * 9)
    env.points = { { { c[1], c[2] + H, c[3] }, Cam.scale({ 0.3, 0.9, 1.0 }, 2.2 * close * (0.7 + 0.3 * pulse)) }, { { c[1], 2, c[3] }, Cam.scale(PL.glow, 1.4) } }
    S.env = env
    local flash = max(0, 1 - abs(u - tFlash) * d * 4) * 0.85
    if PL.storm and love.math.random() < dt * 0.7 then S.mem.bolt = 0.18 end
    if S.mem.bolt then S.mem.bolt = S.mem.bolt - dt; flash = max(flash, S.mem.bolt > 0 and 0.35 or 0); if S.mem.bolt <= 0 then S.mem.bolt = nil end end
    if u > 0.34 and not S.mem.zapped then S.mem.zapped = true; if S.sound then S.sound(M.SOUND.zap) end end
    if u > tFlash and not S.mem.flashed then S.mem.flashed = true; if S.sound then S.sound(M.SOUND.clank) end end
    S.shake = max(0, 1 - abs(u - tFlash) * d * 3) * 1.4
    S.grade = { bloom = 0.75, thresh = 0.72, lift = PL.grade.lift, gain = PL.grade.gain, sat = PL.grade.sat, vig = 0.5, grain = 0.03,
      flash = flash, fade = fadeIO(lt, d) }
    S.card = { lines = { PL.card }, sub = PL.sub, a = ramp(u, 0.08, 0.2) * (1 - ramp(u, 0.82, 0.95)), low = true, small = true }
    -- the actors (slowing to a stop as the lattice seals)
    S.actors = {}
    for _, s in ipairs(b.subjects) do
      local h = s.h or M.SPECIES[s.name][2]
      local spec = { who = s.name, pos = { s.at[1], s.at[2] + lift, s.at[3] }, fwd = fwdOf(s.face or 0), h = h, light = { 1.1, 1.1, 1.1 }, rate = 1 - close * 0.95 }
      -- cpwreck2: a beat may animate its legendary with its own disc clips - it lashes out at the drones (roar: the special
      -- attack clip) as the beams lock on, then reels (hurt: the flinch clip) and freezes as the lattice seals; a flyer bobs
      if s.bob then spec.pos[2] = spec.pos[2] + sin(lt * 2.4 + (s.face or 0)) * s.bob * (1 - close) end
      if s.turn then spec.fwd = fwdOf((s.face or 0) + s.turn * smoother(ramp(u, 0.1, 0.4))) end
      if s.hurt and u >= 0.44 then Beat.pose(spec, "damage", true); spec.rate = 0.9 * (1 - close * 0.92) -- cpwreck3: by ROLE (raw clip 7 laid RAIKOU on its side)
      elseif s.roar and u >= 0.2 then Beat.pose(spec, "special", true); spec.rate = 1.0 end
      S.actors[#S.actors + 1] = spec
    end
    -- three drones swoop in to a ring round the group
    local dIn = ramp(u, 0.12, 0.4, Cam.easeOut)
    local drones = {}
    for k = 1, 3 do
      local a = k / 3 * 2 * pi + lt * 0.6
      local r = Cam.lerp(260, H * 0.9 + spread + 26, dIn)
      drones[k] = { c[1] + cos(a) * r, c[2] + H * 0.55 + 12 + sin(lt * 2 + k) * 2 + lift * 0.9 + (1 - dIn) * 120, c[3] + sin(a) * r, a }
    end
    local beams = ramp(u, 0.34, 0.4) * (1 - ramp(u, 0.62, 0.7))
    S.ribbons = {}
    if beams > 0 then
      for k = 1, 3 do
        local dp = drones[k]
        local tgt = { c[1], c[2] + lift, c[3] }
        S.ribbons[#S.ribbons + 1] = { pts = { { dp[1], dp[2], dp[3] }, Cam.lerp3({ dp[1], dp[2], dp[3] }, tgt, 0.5), tgt }, w = 1.2 + pulse, col = { 0.45, 0.95, 1.0 }, a = beams }
      end
    end
    if u > 0.66 then -- the tractor column
      S.ribbons[#S.ribbons + 1] = { pts = { { c[1], 0, c[3] }, { c[1], c[2] + lift + H, c[3] }, { c[1], 900, c[3] } }, w = H * 0.6 + spread * 0.5 + 6, col = { 0.55, 0.9, 1.0 }, a = ramp(u, 0.66, 0.74) * 0.22 }
    end
    if u > 0.55 and u < 0.7 and love.math.random() < dt * 60 then -- sparks off the sealing lattice
      local a, y = rnd(0, 2 * pi), rnd(-1, 1)
      local rr = H * 0.75 + spread + 6
      Gfx.emit(S.pool, { pos = { c[1] + cos(a) * rr, c[2] + lift + y * rr, c[3] + sin(a) * rr }, vel = { cos(a) * 14, rnd(-4, 10), sin(a) * 14 }, drag = 2, life = 0.8, size = rnd(0.4, 0.9), col = { 0.6, 1, 1, 1 }, add = true })
    end
    placeFx(S, PL, dt, c, H)
    S.set = function(R)
      if place.ground then R:lit(place.ground, nil); R:lit(place.glow, nil, 1, 0.8 + 0.2 * sin(lt * 3)) end
      for k = 1, 3 do -- (CpiSet2.drone = { body, glow })
        local dp = drones[k]
        local m = rotY(-dp[4] + pi / 2, { dp[1], dp[2], dp[3] }, 2.2)
        R:lit(K.drone.body, m); R:lit(K.drone.glow, m, 1, 0.75 + 0.25 * sin(lt * 13 + k))
      end
    end
    if u > 0.4 then -- the lattice: huge and faint -> tight round the group, sealed and bright
      local rad = Cam.lerp(H * 3.2 + 60, H * 0.75 + spread + 6, close)
      S.glass = function(R)
        R:lit(K.lattice, Cam.mul4(scaleAt({ c[1], c[2] + lift, c[3] }, rad), rotY(lt * (1.6 - close))), (0.35 + 0.5 * close) * ramp(u, 0.4, 0.48), 1.2 + 1.5 * flash + 0.4 * pulse)
      end
    end
  end }
end

-- ==== the shots ==============================================================================================================
local shots = {}
M.shots = shots

-- 0 MEANWHILE: a black card; the cast loads one model per frame behind it (CpCredits)
shots.open = { id = "open", name = "MEANWHILE", dur = 3.4, run = function(S, lt, dt)
  S.cam = { eye = { 0, 40, 200 }, at = { 0, 40, 0 }, fov = 45 }
  S.sky = { zenith = { 0, 0, 0 }, horizon = { 0.01, 0.01, 0.02 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0, sunDir = SUN_HIGH }
  S.env = { sunDir = SUN_HIGH, sunCol = { 0, 0, 0 }, ambTop = { 0, 0, 0 }, ambBot = { 0, 0, 0 }, fogCol = { 0, 0, 0 }, fogDen = 0 }
  S.grade = { bloom = 0, vig = 0.6, grain = 0.03 }
  S.card = { lines = { "MEANWHILE..." }, a = ramp(lt, 0.4, 1.2) * (1 - ramp(lt, 2.5, 3.3)), sub = "far from the tower, the AERIE's backers move" }
end }

-- cpwreck3: FIGHT -> FAINT -> CAPTURE (CpcBeat). Each beat: its own hunter attacks (attack = { window 1, window 2 }), its own
-- capture device, its own camera path (eye offsets from the beat's rest centre at u = 0 .. 1) and the legendary's own element.
-- Devices: pod - groudon jirachi articuno | net - kyogre hooh | tether - latis rayquaza zapdos | struggle - lugia deoxys |
-- freeze - regis moltres | lattice - celebi. Attacks: shadow / cannon / ambush / volley / nets / pulse, mixed per beat.
local function faceTo(from, to) return math.atan2(to[1] - from[1], to[3] - from[3]) end
M.faceTo = faceTo
function M.beat(b) return Beat.build(b, M) end
M.lattice = function(sets, low) return kit(sets, low).lattice end
local O = { 0, 0, 0 }
shots.groudon = M.beat({ id = "groudon", place = "caldera", dur = 7.0, react = "lava", attack = { "shadow", "cannon" }, capture = "pod",
  subjects = { { name = "groudon", at = { 0, 0, 0 }, face = 0.5, elem = "quake", elem2 = "fire" } },
  shadows = { { name = "houndoom", at = { -46, 0, 52 }, face = faceTo({ -46, 0, 52 }, O), h = 11 }, { name = "tyranitar", at = { 52, 0, 40 }, face = faceTo({ 52, 0, 40 }, O), h = 15 } },
  cam = { { 0, { -150, 18, 150 }, 46 }, { 0.2, { -90, 22, 96 }, 42, 2 }, { 0.46, { -40, 12, 84 }, 40 }, { 0.62, { 54, 10, 70 }, 40, -2 }, { 1, { 96, 54, 120 }, 38 } } })
shots.kyogre = M.beat({ id = "kyogre", place = "deep", dur = 6.4, react = "water", attack = { "ambush", "volley" }, capture = "net", ship = false, groundY = 0,
  subjects = { { name = "kyogre", at = { 0, 20, 0 }, face = -0.8, fly = true, ground = 4, bob = 2, elem = "water" } },
  cam = { { 0, { -130, 10, 70 }, 46, -3 }, { 0.3, { -96, 16, 60 }, 42 }, { 0.5, { -80, 26, 90 }, 44 }, { 0.7, { 20, 4, 100 }, 44, 3 }, { 1, { 40, 0, 120 }, 44 } } }) -- (r3: the faint left the low frame)
shots.latias = M.beat({ id = "latias", place = "isles", dur = 6.0, react = "water", attack = { "nets", "volley" }, capture = "tether", groundY = 1,
  subjects = { { name = "latias", at = { 0, 26, 0 }, face = 0.9, fly = true, ground = 2, bob = 3, h = 18, elem = "psychic" } },
  launchers = { { -70, 50 }, { 80, 40 } },
  cam = { { 0, { -30, 12, 110 }, 44 }, { 0.25, { 20, 20, 76 }, 42, 2 }, { 0.48, { -34, 10, 64 }, 40 }, { 0.66, { -14, 26, 72 }, 42 }, { 1, { 0, 50, 110 }, 40 } } })
shots.latios = M.beat({ id = "latios", place = "reef", dur = 6.0, react = "water", attack = { "ambush", "pulse" }, capture = "pod", groundY = 1,
  subjects = { { name = "latios", at = { 0, 30, 0 }, face = -0.9, fly = true, ground = 2, bob = 3, h = 19, elem = "psychic", elem2 = "dragon" } },
  cam = { { 0, { 60, 16, 100 }, 44, -2 }, { 0.24, { 30, 26, 70 }, 42 }, { 0.48, { 46, 12, 60 }, 40 }, { 0.66, { -30, 20, 70 }, 42, 2 }, { 1, { -40, 50, 100 }, 40 } } })
shots.lugia = M.beat({ id = "lugia", place = "shoals", dur = 7.2, react = "water", attack = { "pulse", "cannon" }, capture = "struggle", groundY = 1,
  subjects = { { name = "lugia", at = { 0, 18, 0 }, face = 0.2, fly = true, ground = 3, bob = 2.5, elem = "aero" } },
  cam = { { 0, { 40, 4, 180 }, 46, 4 }, { 0.22, { 80, 16, 130 }, 42 }, { 0.46, { 30, 22, 126 }, 44, -3 }, { 0.68, { -50, 14, 96 }, 40 }, { 0.84, { -30, 24, 110 }, 38 }, { 1, { -10, 70, 160 }, 40 } } })
-- the three vaults, one chamber after another (each regi fought, fainted and captured on its own plinth)
shots.regirock = M.beat({ id = "regirock", place = "rockvault", dur = 5.4, react = "dust", attack = { "volley", "nets" }, capture = "freeze", ship = false, groundY = 8,
  subjects = { { name = "regirock", at = { 0, 8, 0 }, face = 0, h = 22, elem = "rock", elem2 = "hyper" } }, launchers = { { -40, 60 }, { 44, 56 } },
  cam = { { 0, { -70, 6, 110 }, 44 }, { 0.3, { -40, 12, 76 }, 42 }, { 0.5, { 30, 4, 70 }, 40 }, { 0.75, { 40, 20, 80 }, 40 }, { 1, { 0, 40, 110 }, 42 } } })
shots.regice = M.beat({ id = "regice", place = "icevault", dur = 5.4, react = "snow", attack = { "pulse", "volley" }, capture = "net", ship = false, groundY = 8,
  subjects = { { name = "regice", at = { 0, 8, 0 }, face = 0, h = 22, elem = "ice" } },
  cam = { { 0, { 60, 30, 100 }, 44, 2 }, { 0.3, { 30, 14, 70 }, 42 }, { 0.5, { -30, 8, 66 }, 40 }, { 0.75, { -20, 30, 76 }, 40 }, { 1, { 0, 50, 100 }, 42 } } })
shots.registeel = M.beat({ id = "registeel", place = "steelvault", dur = 5.6, react = "dust", attack = { "ambush", "nets" }, capture = "struggle", ship = false, groundY = 8,
  subjects = { { name = "registeel", at = { 0, 8, 0 }, face = 0, h = 22, elem = "hyper" } }, launchers = { { -46, 50 }, { 40, 60 } },
  cam = { { 0, { 0, 10, 120 }, 44 }, { 0.3, { -36, 14, 74 }, 42 }, { 0.5, { 30, 8, 66 }, 40, -2 }, { 0.72, { 24, 18, 64 }, 38 }, { 1, { 0, 44, 100 }, 42 } } })
shots.rayquaza = M.beat({ id = "rayquaza", place = "spire", dur = 7.0, react = "dust", attack = { "volley", "cannon" }, capture = "tether", groundY = 224, agents = false, -- cpwreck4: the tower top (no ground for agents under the cloud sea)
  subjects = { { name = "rayquaza", at = { 0, 250, -140 }, face = 1.2, fly = true, ground = 226, bob = 4, elem = "dragon" } },
  ship = { -90, 150, -40 }, shipScale = 1.5,
  cam = { { 0, { 200, 10, 120 }, 50, -5 }, { 0.25, { 150, 30, 90 }, 48 }, { 0.46, { 140, 20, 110 }, 48, 4 }, { 0.62, { 90, 40, 140 }, 46 }, { 1, { 130, 60, 170 }, 46 } } }) -- (r3: the long body left the old frames)
shots.jirachi = M.beat({ id = "jirachi", place = "observatory", dur = 6.0, react = "dust", attack = { "ambush", "nets" }, capture = "pod", groundY = 0, pullMax = 30, -- cpchase1b (extra a: the dark empty frame at u .46-.54)
  subjects = { { name = "jirachi", at = { 20, -4, 40 }, face = 2.6, fly = true, ground = -6, bob = 2, h = 50, devH = 12, elem = "star" } }, aim = { 0, 18, 0 }, -- (f1: its model's box is tall - h 8 drew a speck; r2: off the dome's face)
  launchers = { { -20, 50 }, { 50, -10 } },
  cam = { { 0, { 50, 14, -50 }, 44 }, { 0.3, { 30, 18, -36 }, 42 }, { 0.5, { -24, 8, -30 }, 40 }, { 0.7, { 30, 22, -40 }, 40 }, { 1, { 40, 40, -70 }, 42 } } })
shots.deoxys = M.beat({ id = "deoxys", place = "starfall", dur = 7.2, react = "dust", attack = { "shadow", "pulse" }, capture = "struggle", groundY = -40,
  subjects = { { name = "deoxys", at = { 0, -40, 40 }, face = 0.3, elem = "psyboost" } },
  shadows = { { name = "tyranitar", at = { -44, -40, 90 }, face = faceTo({ -44, 0, 90 }, { 0, 0, 40 }), h = 15 }, { name = "houndoom", at = { 46, -40, 84 }, face = faceTo({ 46, 0, 84 }, { 0, 0, 40 }), h = 11 } },
  cam = { { 0, { -90, 62, 120 }, 46, 4 }, { 0.24, { -60, 48, 96 }, 42 }, { 0.46, { 30, 30, 80 }, 40 }, { 0.7, { 50, 26, 70 }, 38, -3 }, { 0.84, { 20, 30, 80 }, 38 }, { 1, { 0, 70, 120 }, 42 } } }) -- (r2: the first eye sat under the crater's slope) cpworld1: the early eyes raised (they sat inside the crater wall: u .15 showed only purple ground)
shots.celebi = M.beat({ id = "celebi", place = "grove", dur = 6.0, react = "leaf", attack = { "nets", "volley" }, capture = "lattice", groundY = 0,
  subjects = { { name = "celebi", at = { 0, 8, 0 }, face = 0.3, fly = true, ground = 0, bob = 2, h = 18, elem = "leaf" } },
  launchers = { { -36, 40 }, { 40, 34 } },
  cam = { { 0, { 30, 8, 70 }, 44 }, { 0.3, { 10, 12, 50 }, 42 }, { 0.5, { -24, 6, 44 }, 40 }, { 0.7, { -10, 18, 52 }, 40 }, { 1, { 0, 34, 76 }, 42 } } })
shots.hooh = M.beat({ id = "hooh", place = "summit", dur = 7.0, react = "dust", attack = { "shadow", "pulse" }, capture = "net", groundY = 0,
  subjects = { { name = "hooh", at = { 0, 22, 0 }, face = -0.5, fly = true, ground = 0, bob = 3, elem = "sacred" } },
  shadows = { { name = "skarmory", at = { -50, 0, 50 }, face = faceTo({ -50, 0, 50 }, O), h = 12 }, { name = "tyranitar", at = { 56, 0, 36 }, face = faceTo({ 56, 0, 36 }, O), h = 15 } },
  cam = { { 0, { -60, 6, 170 }, 46, -3 }, { 0.24, { -100, 20, 120 }, 42 }, { 0.46, { -40, 10, 100 }, 40 }, { 0.64, { 40, 16, 96 }, 40, 2 }, { 1, { 80, 50, 140 }, 40 } } })

-- cpwreck2: THE THREE CROWNS (one sweep, each bird on its own peak: the camera keeps travelling left to right) and THE ROAMING
-- LANDS (the beasts, low and fast). Clips: 3 = the special attack (the roar), 7 = the flinch (CpiShots2's mew / mewtwo rows).
-- (harness r1: at h 14 / 11 the drones and the lattice swamped the birds and beasts - now drawn larger, the eyes pulled in)
M.placeFx = placeFx -- cpwreck3 (CpcBeat calls it)
-- cpwreck4 (user: "Add more details to the cutscenes"): each place's atmosphere for CpcBeat.extras - ground fog layers
-- (mist colour / alpha / height / drift) and light shafts down the sun line (colour / alpha / count / width)
M.ATMOS = {
  caldera = { mist = { 0.45, 0.24, 0.14 }, mistA = 0.08, drift = 6, shafts = { 1.0, 0.55, 0.25 }, shaftA = 0.045 },
  deep = { shafts = { 0.35, 0.75, 0.95 }, shaftA = 0.06, nShafts = 5, len = 300, w = 16 },
  isles = { mist = { 0.6, 0.7, 0.82 }, mistA = 0.05, mistH = 6, drift = 8 },
  reef = { mist = { 0.6, 0.7, 0.82 }, mistA = 0.05, mistH = 6, drift = 8 },
  shoals = { mist = { 0.55, 0.6, 0.66 }, mistA = 0.07, mistH = 8, drift = 14 },
  rockvault = { mist = { 0.4, 0.32, 0.24 }, mistA = 0.06, mistH = 5, shafts = { 1.0, 0.8, 0.5 }, shaftA = 0.05, nShafts = 3, len = 260 },
  icevault = { mist = { 0.6, 0.78, 0.9 }, mistA = 0.07, mistH = 5, shafts = { 0.6, 0.85, 1.0 }, shaftA = 0.05, nShafts = 3, len = 260 },
  steelvault = { mist = { 0.35, 0.35, 0.38 }, mistA = 0.05, mistH = 5, shafts = { 1.0, 0.6, 0.35 }, shaftA = 0.04, nShafts = 3, len = 260 },
  spire = { mist = { 0.9, 0.78, 0.74 }, mistA = 0.06, mistH = 14, drift = 10, shafts = { 1.0, 0.86, 0.7 }, shaftA = 0.04 },
  observatory = { mist = { 0.4, 0.4, 0.55 }, mistA = 0.05, mistH = 6 },
  starfall = { mist = { 0.45, 0.25, 0.55 }, mistA = 0.07, mistH = 8 },
  grove = { mist = { 0.4, 0.6, 0.4 }, mistA = 0.07, mistH = 8, shafts = { 0.75, 1.0, 0.6 }, shaftA = 0.06, nShafts = 5, w = 14 },
  summit = { mist = { 1.0, 0.82, 0.62 }, mistA = 0.05, mistH = 12, drift = 6, shafts = { 1.0, 0.85, 0.6 }, shaftA = 0.05 },
  rime = { mist = { 0.68, 0.74, 0.84 }, mistA = 0.07, mistH = 8, drift = 16, shafts = { 0.8, 0.9, 1.0 }, shaftA = 0.03 },
  thunder = { mist = { 0.24, 0.24, 0.3 }, mistA = 0.09, mistH = 10, drift = 18 },
  emberrim = { mist = { 0.4, 0.16, 0.08 }, mistA = 0.08, mistH = 8, drift = 4, shafts = { 1.0, 0.5, 0.2 }, shaftA = 0.04 },
  steppe = { mist = { 0.6, 0.6, 0.45 }, mistA = 0.04, mistH = 5, drift = 20, shafts = { 1.0, 0.95, 0.75 }, shaftA = 0.04 },
  ashen = { mist = { 0.26, 0.24, 0.22 }, mistA = 0.09, mistH = 10, drift = 5 },
  mirrorlake = { mist = { 0.66, 0.76, 0.88 }, mistA = 0.07, mistH = 4, drift = 3, shafts = { 0.8, 0.9, 1.0 }, shaftA = 0.04 },
}
-- cpwreck3: the birds, now three-stage beats too (each on its own crag above the terrain; it falls when it faints)
shots.articuno = M.beat({ id = "articuno", place = "rime", dur = 6.4, react = "snow", attack = { "ambush", "pulse" }, capture = "pod", groundY = 0,
  subjects = { { name = "articuno", at = { 0, 34, 0 }, face = 0.5, h = 24, fly = true, ground = 22, bob = 3, elem = "ice" } },
  cam = { { 0, { -96, 30, 90 }, 46, -3 }, { 0.25, { -60, 40, 64 }, 42 }, { 0.48, { -20, 26, 70 }, 40 }, { 0.66, { 40, 30, 66 }, 40, 2 }, { 1, { 60, 60, 100 }, 40 } } })
shots.zapdos = M.beat({ id = "zapdos", place = "thunder", dur = 6.4, react = "dust", attack = { "shadow", "nets" }, capture = "tether", groundY = 0,
  subjects = { { name = "zapdos", at = { 0, 34, 0 }, face = 0.2, h = 24, fly = true, ground = 20, bob = 3.5, elem = "thunder" } },
  shadows = { { name = "skarmory", at = { -40, 0, 46 }, face = faceTo({ -40, 0, 46 }, O), h = 12 } },
  launchers = { { 50, 40 }, { -10, 70 } }, aim = { 0, 12, 0 },
  cam = { { 0, { -70, 20, 100 }, 46, 4 }, { 0.26, { -30, 30, 76 }, 42 }, { 0.46, { 30, 18, 72 }, 40, -3 }, { 0.66, { 10, 40, 80 }, 42 }, { 1, { -20, 70, 110 }, 42 } } })
shots.moltres = M.beat({ id = "moltres", place = "emberrim", dur = 6.4, react = "lava", attack = { "volley", "cannon" }, capture = "freeze", groundY = 0,
  subjects = { { name = "moltres", at = { 0, 34, 0 }, face = -0.3, h = 24, fly = true, ground = 20, bob = 3, elem = "fire" } },
  cam = { { 0, { 10, 24, 110 }, 46 }, { 0.24, { 50, 34, 70 }, 42, -3 }, { 0.46, { 20, 22, 64 }, 40 }, { 0.64, { -40, 26, 70 }, 40 }, { 1, { -50, 56, 100 }, 42 } } })
-- cpwreck3: THE BEASTS moved to the opening (user 2026-12-26). Their beats stay here, buildable by id for CpIntro: M.beastShot("raikou").
M.BEASTS = {
  raikou = { id = "raikou", place = "steppe", dur = 6.4, react = "dust", attack = { "ambush", "volley" }, capture = "lattice", groundY = 0,
    subjects = { { name = "raikou", at = { 0, 0, 0 }, face = 1.4, h = 18, turn = -0.9, elem = "thunder" } },
    cam = { { 0, { 90, 10, 60 }, 46, 3 }, { 0.3, { 56, 14, 44 }, 42 }, { 0.5, { 20, 8, 56 }, 40 }, { 0.7, { -30, 16, 54 }, 40 }, { 1, { -40, 40, 80 }, 42 } } },
  entei = { id = "entei", place = "ashen", dur = 6.6, react = "ash", attack = { "shadow", "cannon" }, capture = "struggle", groundY = 0,
    subjects = { { name = "entei", at = { 0, 0, 0 }, face = -0.2, h = 18, elem = "fire" } },
    shadows = { { name = "houndoom", at = { -36, 0, 40 }, face = faceTo({ -36, 0, 40 }, O), h = 11 } },
    cam = { { 0, { 0, 10, 100 }, 46 }, { 0.24, { -30, 16, 64 }, 42 }, { 0.46, { 30, 8, 60 }, 40 }, { 0.7, { 40, 14, 54 }, 38 }, { 1, { 0, 40, 90 }, 42 } } },
  suicune = { id = "suicune", place = "mirrorlake", dur = 6.6, react = "water", attack = { "nets", "pulse" }, capture = "freeze", groundY = 1.2,
    subjects = { { name = "suicune", at = { 0, 1.2, 0 }, face = -1.2, h = 18, turn = 0.8, elem = "water" } },
    launchers = { { -60, 50 }, { 60, 60 } },
    cam = { { 0, { -90, 12, 40 }, 46, -3 }, { 0.3, { -56, 16, 36 }, 42 }, { 0.5, { -20, 8, 54 }, 40 }, { 0.7, { 30, 18, 50 }, 40 }, { 1, { 40, 44, 80 }, 42 } } },
}
function M.beastShot(id) local b = M.BEASTS[id]; return b and M.beat(b) or nil end

-- cpwreck3: THE MANIFEST - the carrier's hold: the sixteen in their pods, two rings of them turning past the camera
M.MANIFEST = { "groudon", "kyogre", "latias", "latios", "lugia", "regirock", "regice", "registeel", "rayquaza", "jirachi", "deoxys", "celebi", "hooh", "articuno", "zapdos", "moltres" }
-- cpcanim3: a body wider than its pod stuck out of the glass. Its posed box is measured once (CpCredits.measure, the shot's first
-- frame, still black); one that does not fit is drawn smaller and centred in its pod, the others stay as they were
function M.podFit(S, spec, mid, R, a)
  if M.PODFIT == false then return end
  local fit = S.mem.podFit or {}; S.mem.podFit = fit
  local q = fit[spec.who]
  local c, s = -cos(a), -sin(a) -- (the way it faces)
  if q == nil then
    local b = S.mem.bnd and S.mem.bnd[spec.who]
    local o = S.mem.podAt and S.mem.podAt[spec.who]
    if not (b and o) then
      S.mem.podAt = S.mem.podAt or {}
      S.mem.podAt[spec.who] = { spec.pos[1], spec.pos[2], spec.pos[3], c, s }
      spec.measure = true
      return
    end
    local pad = spec.h * 0.18
    local dx, dy, dz = b[4] - b[1] - 2 * pad, b[5] - b[2] - 2 * pad, b[6] - b[3] - 2 * pad
    local k = min(1, 0.85 * R / max(1e-3, 0.5 * math.sqrt(dx * dx + dy * dy + dz * dz) * 0.85))
    if k > 0.97 then q = false
    else
      local ox, oy, oz = (b[1] + b[4]) / 2 - o[1], (b[2] + b[5]) / 2 - o[2], (b[3] + b[6]) / 2 - o[3]
      q = { k = k, f = ox * o[4] + oz * o[5], y = oy, s = ox * o[5] - oz * o[4] }
    end
    fit[spec.who] = q
  end
  if q then
    local f, sd = q.f * q.k, q.s * q.k
    spec.pos[1], spec.pos[2], spec.pos[3] = mid[1] - (f * c + sd * s), mid[2] - q.y * q.k, mid[3] - (f * s - sd * c)
    spec.h = spec.h * q.k
  end
end
shots.manifest = { id = "manifest", name = "THE MANIFEST", dur = 5.4, run = function(S, lt, dt)
  local d = 5.4
  local u = lt / d
  local eu = smoother(u)
  S.cam = { eye = Cam.lerp3({ -20, 30, 150 }, { 30, 22, 96 }, eu), at = { 0, 14, 0 }, fov = 44, roll = 2 * (1 - eu) }
  S.sky = { zenith = { 0.0, 0.01, 0.02 }, horizon = { 0.01, 0.03, 0.05 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0, sunDir = SUN_HIGH }
  S.env = { sunDir = SUN_HIGH, sunCol = { 0.2, 0.3, 0.4 }, ambTop = { 0.1, 0.16, 0.22 }, ambBot = { 0.03, 0.05, 0.08 }, fogCol = { 0, 0.02, 0.04 }, fogDen = 0.0025,
    points = { { { 0, 30, 0 }, { 0.5, 1.4, 2.0 } }, { { 0, 2, 60 }, { 1.2, 0.6, 1.6 } } } }
  S.grade = { bloom = 0.85, thresh = 0.62, lift = { 0, 0.02, 0.05 }, gain = { 0.85, 1.0, 1.15 }, sat = 0.95, vig = 0.55, grain = 0.04, fade = fadeIO(lt, d, 0.4, 0.5) }
  local K = World.kit(S.sets, S.low)
  local holo = M.place(S.sets, "holo", S.low)
  S.actors = {}
  local podsO, podsG = {}, {}
  for i, nm in ipairs(M.MANIFEST) do
    local ringN = (i <= 8) and 0 or 1
    local a = ((i - 1) % 8) / 8 * 2 * pi + lt * (ringN == 0 and 0.22 or -0.16) + ringN * 0.39
    local r = ringN == 0 and 48 or 78
    local h = math.min(M.SPECIES[nm][2], ringN == 0 and 13 or 15)
    local pos = { cos(a) * r, 4, sin(a) * r }
    local R = h * 0.75 + 3
    local mid = { pos[1], pos[2] + h * 0.5, pos[3] }
    S.actors[#S.actors + 1] = { who = nm, pos = pos, fwd = { -cos(a), 0, -sin(a) }, h = h, light = { 0.5, 0.85, 1.2 }, rate = 0.08 }
    M.podFit(S, S.actors[#S.actors], mid, R, a) -- cpcanim3: the long ones (KYOGRE, RAYQUAZA) inside their pods
    podsO[#podsO + 1] = { mid, R }
    podsG[#podsG + 1] = { mid, R }
  end
  S.set = function(R)
    if holo.ground then R:lit(holo.ground, nil); R:lit(holo.glow, nil, 1, 0.8 + 0.2 * sin(lt * 4)) end
    for _, p in ipairs(podsO) do
      local m = { p[2], 0, 0, p[1][1], 0, p[2], 0, p[1][2], 0, 0, p[2], p[1][3], 0, 0, 0, 1 }
      if K.pod then R:lit(K.pod.topMetal, m); R:lit(K.pod.botMetal, m); R:lit(K.pod.lamps, m, 1, 0.7 + 0.3 * sin(lt * 6 + p[1][1])) end
    end
  end
  S.glass = function(R)
    for _, p in ipairs(podsG) do
      local m = { p[2], 0, 0, p[1][1], 0, p[2], 0, p[1][2], 0, 0, p[2], p[1][3], 0, 0, 0, 1 }
      if K.pod then R:lit(K.pod.top, m, 0.35, 0.5); R:lit(K.pod.bottom, m, 0.35, 0.5) end
    end
  end
  S.ribbons = {}
  if love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = { rnd(-80, 80), 1, rnd(-80, 80) }, vel = { 0, rnd(3, 8), 0 }, life = 1.6, size = rnd(0.15, 0.3), col = { 0.5, 0.9, 1, 0.9 }, add = true }) end
  S.card = { lines = { "THE MANIFEST" }, sub = "SIXTEEN - BOUND FOR THE AERIE II", a = ramp(u, 0.25, 0.4) * (1 - ramp(u, 0.88, 0.97)), low = true, small = true, plate = true }
end }

-- THE ORRE SIX (cpwreck2; out of the list since cpwreck3: the dogs moved to the opening, the birds have their own beats)
shots.orre6 = { id = "orre6", name = "THE ORRE SIX", dur = 4.6, run = function(S, lt, dt) -- cpwreck2: a short tie-in now (the six got their own beats)
  local d = 4.6
  local u = lt / d
  local eu = smoother(u)
  S.cam = { eye = Cam.lerp3({ 0, 34, 70 }, { 0, 24, 46 }, eu), at = { 0, 8, 0 }, fov = 42 }
  S.sky = { zenith = { 0.0, 0.01, 0.02 }, horizon = { 0.01, 0.03, 0.05 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0, sunDir = SUN_HIGH }
  S.env = { sunDir = SUN_HIGH, sunCol = { 0.1, 0.2, 0.3 }, ambTop = { 0.05, 0.12, 0.18 }, ambBot = { 0.02, 0.05, 0.08 }, fogCol = { 0, 0.02, 0.04 }, fogDen = 0.003,
    points = { { { 0, 4, 0 }, { 0.4, 1.4, 2.0 } } } }
  S.grade = { bloom = 0.9, thresh = 0.6, lift = { 0, 0.02, 0.05 }, gain = { 0.8, 1.0, 1.2 }, sat = 0.9, vig = 0.55, grain = 0.04, aberr = 0.002, fade = fadeIO(lt, d, 0.4, 0.5) }
  local K = M.place(S.sets, "holo", S.low)
  S.actors = {}
  local show = ramp(u, 0.06, 0.5)
  for i, nm in ipairs({ "articuno", "zapdos", "moltres", "entei", "raikou", "suicune" }) do
    local a = (i - 1) / 6 * 2 * pi + lt * 0.25
    local on = ramp(show, (i - 1) / 6, i / 6)
    if on > 0 then
      local flick = (love.math.random() < 0.04) and 0.5 or 1
      S.actors[#S.actors + 1] = { who = nm, pos = { cos(a) * 22, 4 + (1 - on) * 6, sin(a) * 22 }, fwd = fwdOf(lt * 0.8 + i), h = M.SPECIES[nm][2] * (0.6 + 0.4 * on),
        light = { 0.45 * flick, 0.95 * flick, 1.4 * flick } }
    end
  end
  S.set = function(R) if K.ground then R:lit(K.ground, nil); R:lit(K.glow, nil, 1, 0.8 + 0.2 * sin(lt * 4)) end end
  S.ribbons = { { pts = { { 0, 0, 0 }, { 0, 8, 0 }, { 0, 16, 0 } }, w = 60, col = { 0.3, 0.8, 1.0 }, a = 0.18 * show } }
  if love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = { rnd(-26, 26), 2, rnd(-26, 26) }, vel = { 0, rnd(3, 8), 0 }, life = 1.6, size = rnd(0.15, 0.3), col = { 0.5, 0.9, 1, 0.9 }, add = true }) end
  S.card = { lines = { "THE ORRE SIX" }, sub = "STILL WITH THE SNAG MACHINE BOY - FOR NOW", -- (harness r3: the six names ran under the ring; the holograms name them) -- cpwreck2
    a = ramp(u, 0.36, 0.5) * (1 - ramp(u, 0.9, 0.98)), low = true, small = true }
end }

-- THE AERIE II: the backers' next floating lab rises through the clouds with its cargo - TO BE CONTINUED
shots.aerie2 = { id = "aerie2", name = "THE AERIE II", dur = 9.0, run = function(S, lt, dt)
  local d = 9.0
  local u = lt / d
  local eu = smoother(u)
  local rise = Cam.lerp(-220, 60, ramp(u, 0, 0.75, Cam.easeOut))
  S.cam = { eye = Cam.lerp3({ -1250, 20, 1450 }, { -950, 240, 1100 }, eu), at = { 0, rise + 20 + 260 * ramp(u, 0.55, 0.75, smoother), 0 }, fov = 40, roll = -3 * (1 - eu) } -- (harness r3: the old 650 u eye sat on the hull; CpiShots 0.x orbits at 820) -- cpwreck2: the camera tilts up before the card, so the ship sinks to the lower third and TO BE CONTINUED reads clear of it
  S.sky = { zenith = { 0.03, 0.04, 0.1 }, horizon = { 0.5, 0.22, 0.24 }, sunCol = { 0.9, 0.4, 0.3 }, cloudLit = { 0.8, 0.45, 0.4 }, cloudDark = { 0.12, 0.1, 0.18 },
    cloudY = -60, cloudK = 0.0012, cirrus = 0.6, night = 0.4, sunDir = SUN_LOW }
  S.env = { sunDir = SUN_LOW, sunCol = { 0.9, 0.45, 0.35 }, ambTop = { 0.18, 0.18, 0.3 }, ambBot = { 0.2, 0.1, 0.12 }, fogCol = { 0.3, 0.15, 0.2 }, fogDen = 0.0003,
    points = { { { 0, rise - 30, 0 }, { 1.6, 0.4, 2.0 } } } }
  S.grade = { bloom = 0.85, thresh = 0.7, lift = { 0.02, 0.0, 0.03 }, gain = { 1.05, 0.92, 1.0 }, sat = 1.05, vig = 0.55, grain = 0.03, fade = fadeIO(lt, d, 0.5, 1.2) }
  local A = S.sets and S.sets.aerie
  local model = Cam.mul4(scaleAt({ 0, rise, 0 }, 1.0), rotY(lt * 0.05 + 0.4))
  S.set = function(R)
    if A then
      R:lit(A.hull, model, 1, 1, { 0.55, 0.5, 0.62 }); R:lit(A.belly, model, 1, 1, { 0.5, 0.45, 0.55 }); R:lit(A.trim, model)
      R:lit(A.lights, model, 1, 0.8 + 0.2 * sin(lt * 6))
      R:lit(A.glow, model, 1, 0.9 + 0.1 * sin(lt * 2.3), { 1.0, 0.3, 1.0 }) -- the procedure's violet: the cargo is being turned
      R:lit(A.ring, Cam.mul4(model, rotY(lt * 0.35)))
      R:lit(A.ring2, Cam.mul4(model, rotY(-lt * 0.6)))
    end
    local K = World.kit(S.sets, S.low) -- cpworld1: the escort - hunter drones circling the rising ship, running lamps on
    if K and K.drone then
      for i = 1, (S.low and 4 or 6) do
        local a = lt * 0.22 + i / (S.low and 4 or 6) * 2 * pi
        local p = { cos(a) * 430, rise + 40 + sin(lt * 0.7 + i) * 30 + (i % 2) * 70, sin(a) * 430 }
        local BeatD = require("src.colosseum.plus.intro.CpcBeat") -- cpworld2: the escort as CpiCraft's detailed drone (banking into the circle)
        if not (BeatD.craftOn() and BeatD.drawDrone(R, S, nil, { pos = p, fwd = { -sin(a), 0, cos(a) }, bank = { -cos(a) * 0.18, 0, -sin(a) * 0.18 }, k = 8, t = lt, seed = i })) then
          local m = rotY(-a, p, 8)
          R:lit(K.drone.body, m); R:lit(K.drone.glow, m, 1, 0.75 + 0.25 * sin(lt * 9 + i))
        end
      end
    end
  end
  if love.math.random() < dt * (S.low and 10 or 24) then -- cloud wisps torn off by the hull
    Gfx.emit(S.pool, { pos = { rnd(-200, 200), rise - rnd(20, 80), rnd(-200, 200) }, vel = { rnd(-6, 6), rnd(-20, -8), rnd(-6, 6) }, life = 3, size = rnd(14, 28), grow = 6, col = { 0.8, 0.6, 0.65, 0.12 } })
  end
  S.card = { lines = { "TO BE CONTINUED" }, a = ramp(u, 0.7, 0.82) * (1 - ramp(u, 0.95, 1.0)), plate = true } -- cpwreck3: plate
end }

-- cpwreck5: THE DELIVERY RECORD - after THE MANIFEST, a surveillance still of each of the sixteen in its REAL C+ room (CpcStills:
-- the room built by the game's own room code at run time, one per frame behind a static burst; drawn by its own draw2d)
shots.stills = require("src.colosseum.plus.intro.CpcStills").shot() -- cpwreck5
M.LIST = { "open", "groudon", "kyogre", "latias", "latios", "lugia", "articuno", "zapdos", "moltres", "regirock", "regice", "registeel", "rayquaza", "deoxys", "hooh", "jirachi", "celebi", "manifest", "stills", "aerie2" } -- cpworld5: JIRACHI + CELEBI last (the post-game gem chain needs the others' gems first; same shots, same total length); cpwreck2: + the birds; cpwreck3: the beasts -> the opening (M.BEASTS), orre6 -> manifest; cpwreck5: + stills
-- cpchase1b (user 2026-12-26: "Can we add a chase scene for all of them in anime live action style?" - all, full chases):
-- each legendary's beat now follows its own CHASE shot "<id>_chase" (CpcChase; the beat hard-cuts in from it)
do
  local okCh, Chase = pcall(require, "src.colosseum.plus.intro.CpcChase")
  if okCh and Chase then
    M.CHASES = {}
    local list = {}
    for _, id in ipairs(M.LIST) do
      local ch = shots[id] and Chase.CH[id] and Chase.build(id, shots[id], M)
      if ch then shots[ch.id] = ch; M.CHASES[id] = ch.id; list[#list + 1] = ch.id end
      list[#list + 1] = id
    end
    M.LIST = list
  else M.err = tostring(Chase) end
end
-- cpwreck3: the species the listed shots actually draw (CpCredits loads only these)
function M.castNames()
  local seen, out = {}, {}
  local function add(n) if n and not seen[n] and M.SPECIES[n] then seen[n] = true; out[#out + 1] = n end end
  for _, id in ipairs(M.LIST) do
    local s = shots[id]
    for _, c in ipairs(s and s.cast or {}) do add(c.name) end
    for _, c in ipairs(s and s.shadows or {}) do add(c.name) end
    if id == "manifest" then for _, n in ipairs(M.MANIFEST) do add(n) end end
  end
  table.sort(out)
  return out
end

function M.list()
  local out = {}
  for _, id in ipairs(M.LIST) do local s = shots[id]; if s then out[#out + 1] = s end end
  return out
end
function M.total() local t = 0; for _, s in ipairs(M.list()) do t = t + s.dur end; return t end

return M
