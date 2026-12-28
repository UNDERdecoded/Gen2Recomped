-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro6): THE BEASTS. The user: "We should move the legendary dogs to the pre game
-- cutscene ... variations in capture animations" and "have the enemies attack them in different ways have the pokemon
-- faint and then play the capture animations". Three shots in ACT 1 (after Mew is reeled in, before the glacier), each
-- FIGHT -> FAINT -> CAPTURE, each with its own place, its own attack and its own capture device; normal colours:
--   1.4a RAIKOU, THE STORM PLAIN   - a drone volley (it shoots one down), an EMP pulse; TETHER BEAMS lift it away
--   1.4b ENTEI, THE CALDERA RIDGE  - an ambush cage it burns through, suppression mortars; a HEAVY CAGE slams down
--   1.4c SUICUNE, THE MIST LAKE    - sonic buoys (it answers with a geyser), the pulses converge; a STASIS FIELD freezes
--                                    the lake and closes an ice dome over it
-- The beasts are the player's own disc battle models (CpIntro.BEASTS, loaded one per frame while 1.1-1.4 play) and use
-- their own clips (roar, attack, hurt, faint: M.CLIPS). Raikou's and Entei's faint clips roll them onto their sides (the
-- post-credits "looks sideways" bug), so those faints stop at their upright part (FAINT_CAP) and the body sinks instead;
-- Suicune's faint settles on its belly, upright.
-- Terrain, cages, buoys and effects are built in code (original shapes); drones / lattice / beams are CpiSet2's.
-- Original code. -- cpintro6
-- cpintro7 (coordinator on the intro6 sheets): each beat 4.8 -> 6.8 s so the fight, the faint and the capture each read;
-- a fight is a sequence of clips (M.SEQ: roar, attack, a second roar, a second attack) with a second exchange per beast;
-- ENTEI is shown free and attacking first (it blows up a launcher) before the ambush cage; SUICUNE stands on real water
-- (CpiWater: sky / sun / aura reflection, its own mirrored reflection, ripples from its paws, the buoys and the geyser),
-- a dawn sky behind it for contrast, its aura light and northern-wind streamers, the mist kept to the far banks;
-- the places come from CpiBeastLand (smooth ground with painted colours, boulders, grass clumps, trees / pines, basalt
-- columns, lava pools, reeds, two distance rings), built one part per prebuild step.

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Set2 = require("src.colosseum.plus.intro.CpiSet2")
local Land = require("src.colosseum.plus.intro.CpiBeastLand") -- cpintro7
local Water = require("src.colosseum.plus.intro.CpiWater") -- cpintro7
local Anime = require("src.colosseum.plus.intro.CpiAnime") -- cpintro9
local okFol8, Fol8 = pcall(require, "src.colosseum.plus.intro.CpcFoliage") -- cpworld8: leaf-card trees (require only)
if not okFol8 or type(Fol8) ~= "table" then Fol8 = nil end
local okCraft8, Craft8 = pcall(require, "src.colosseum.plus.intro.CpiCraft") -- cpworld8: the detailed hunter drone (require only)
if not okCraft8 or type(Craft8) ~= "table" then Craft8 = nil end
local M = {}
local sin, cos, pi, rad, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.rad, math.min, math.max, math.abs, math.sqrt
local ramp = Cam.ramp
local C = Set.C

M.DUR = 6.8 -- cpintro7: was 4.8 (rushed)
-- the beat (seconds): fight until HURT, hurt until FAINT, the faint settles by DOWN, the capture from CAP
M.HURT, M.FAINT, M.DOWN, M.CAP = 3.5, 4.2, 5.0, 4.9 -- cpintro7: was 2.0 / 2.65 / 3.4 / 3.3
-- cpintro7: the fight as clip segments { from, clip key, rate, once } (the last one started before HURT plays)
M.SEQ = {
  raikou = { { 0, "roar", 1.0, true }, { 0.9, "attack", 1.15 }, { 2.25, "roar", 1.1, true }, { 2.8, "attack", 1.3 } },
  entei = { { 0, "roar", 1.0, true }, { 0.6, "attack", 1.1 }, { 2.3, "roar", 1.2, true }, { 2.85, "attack", 1.35 } },
  suicune = { { 0, "roar", 1.0, true }, { 1.0, "attack", 1.05 }, { 2.4, "roar", 1.0, true }, { 2.9, "attack", 1.2 } },
}
-- each model's clips (measured, kit sheets beast_clips*.jpg / beast_faint.jpg): Suicune has no second attack clip, so its
-- hurt / faint sit one lower
M.CLIPS = { raikou = { roar = 2, attack = 3, hurt = 5, faint = 6 }, entei = { roar = 2, attack = 3, hurt = 5, faint = 6 },
  suicune = { roar = 2, attack = 3, hurt = 4, faint = 5 } }
M.CLIP = M.CLIPS.raikou
-- the faint clip's last phase shown: Raikou's and Entei's faints roll onto their sides after ~0.7 (the montage's
-- "looks sideways" frame), so they stop at 0.62, slumped but upright, and the body sinks the rest of the way; Suicune's
-- faint ends low on its belly, upright, and plays through
M.FAINT_CAP = { raikou = 0.62, entei = 0.62, suicune = 1.0 }
M.SINK = { raikou = 1.6, entei = 1.4, suicune = 0 }
M.H = { raikou = 12, entei = 15, suicune = 11 } -- (Raikou's bind-pose box is short for its posed body: drawn smaller to match)

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function smooth01(e0, e1, x) local t = min(1, max(0, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end

-- the beast's spec for local time lt: the clip by the beat, phases held so every frame is chosen (never a stray pose)
function M.pose(who, lt, cfg)
  local CL = M.CLIPS[who] or M.CLIP
  local s ={ who = who, pos = { 0, 0, 0 }, fwd = cfg.fwd or { 0, 0, -1 }, shadow = 0, light = cfg.light, h = M.H[who], pin = true }
  local seq = cfg.seq or M.SEQ[who] -- cpintro7: the fight's clip segments
  if seq and lt < M.HURT then
    local cur = seq[1]
    for _, sg in ipairs(seq) do if lt >= sg[1] then cur = sg end end
    s.clip, s.rate, s.once = CL[cur[2]], cur[3], cur[4]
  elseif lt < (cfg.roarEnd or 0.9) then s.clip, s.rate = CL.roar, 1.0
  elseif lt < M.HURT then s.clip, s.rate = CL.attack, 1.15
  elseif lt < M.FAINT then s.clip, s.hold = CL.hurt, min(1, (lt - M.HURT) / (M.FAINT - M.HURT))
  else
    s.clip = CL.faint
    s.hold = min(M.FAINT_CAP[who] or 1, (lt - M.FAINT) / (M.DOWN - M.FAINT))
    if M.FAINT5 ~= false then -- cptrail5 (USER: "some of the faint animations don't fully play through"): the capped faints froze
      -- mid-fall at 62 % of the window; the phase now spans the WHOLE window and eases out into its last shown frame
      local q = min(1, max(0, (lt - M.FAINT) / (M.DOWN - M.FAINT)))
      s.hold = (M.FAINT_CAP[who] or 1) * (1 - (1 - q) * (1 - q))
    end
    if M.GROUND == false then s.pos[2] = -(M.SINK[who] or 0) * smooth01(M.FAINT, M.DOWN, lt) end -- cpintro11: grounded on the posed paws now (the sink buried them)
  end
  M.action(s, who, lt, cfg, seq)
  if M.GROUND ~= false then -- cpintro11 (the user: "Raikou looks like he's floating"): CpIntro grounds the lowest posed vertex on pos;
    s.ground = true -- pos sits on the terrain under the beast's (slid) spot
    if cfg.land then s.pos[2] = s.pos[2] + cfg.land(s.pos[1], s.pos[3]) end
  end
  return s
end

-- cpintro9 (the user: "Add custom animations to make the cutscenes more detailed and actiony like a live action anime"):
-- the beasts' custom layer over their clips (CpiRig bone ops + body moves, original data): every ROAR rears (the fore
-- body rises about the spine pivot, the head throws back), every ATTACK lunges (a crouching wind-up, a thrust forward
-- with a lean, the follow-through), the tail whips through the fight; the captors' hit at HURT is a recoil and a skid
-- back with the head snapped round; the tethers draw it back to its mark. Direction (cfg.S): a speed ramp through the
-- fight, a slow-mo beat before the hit, hit-stop + an inverted impact frame + a crash-zoom smear on it, dust kicked up on
-- the lunges and the skid. Upright throughout (no roll; the faint keeps cpintro7's cap).
M.ACT = { rear = 0.30, head = 0.34, wind = 0.16, thrust = 3.4, lean = 0.15, skid = 4.5, recoil = 0.16 }
M.FLOW = { suicune = { rib = 0.12, cape = 0.42, capeFlut = 0.04 } } -- cpintro11: ribbon whip amplitude (rad at the root), cape lift, cape flutter
-- cpchase1a: fight shot id -> its chase shot id (CpiChase.install): a fight whose chase played hard-cuts in (no fade-in from
-- black, no second name card - the chase showed it)
M.CHASED = {}
-- cpintro12: only when the shot that just ended WAS that chase (S.prevId, set by CpIntro on a shot change); a fight played
-- on its own (harness `only`, a replay starting there) keeps its fade-in and card
function M.hardCut(id, S) local c = M.CHASED[id]; return c ~= nil and S ~= nil and S.prevId == c end -- cpintro12
local function fadeIn(id, lt, S) if M.hardCut(id, S) then return 0 end; return 1 - ramp(lt, 0, 0.35) end -- cpchase1a; cpintro12: S
local function cardA(id, a, S) if M.hardCut(id, S) then return 0 end; return a end -- cpchase1a; cpintro12: S
function M.action(s, who, lt, cfg, seq)
  if Anime.OFF then return s end
  local A = M.ACT
  local f = Cam.norm(s.fwd)
  local H = M.H[who] or 12
  local lean, slide, liftY, fx = 0, 0, 0, {}
  local S = cfg.S
  if seq and lt < M.HURT then
    for i, sg in ipairs(seq) do
      local u = lt - sg[1]
      local nxt = seq[i + 1] and seq[i + 1][1] or M.HURT
      if u >= 0 and lt < nxt then
        if sg[2] == "roar" then
          local k = sin(min(1, u / 0.75) * pi)
          fx[#fx + 1] = { "bend", "spine", -A.rear * k, { 1, 0, 0 } }
          fx[#fx + 1] = { "bend", "head", -A.head * k, { 1, 0, 0 } }
          liftY = 0.05 * H * k
        else
          local wind = smooth01(0, 0.2, u) * (1 - smooth01(0.2, 0.3, u))
          local strike = smooth01(0.2, 0.34, u) * (1 - smooth01(0.65, 1.2, u))
          lean = -0.08 * wind + A.lean * strike
          slide = -1.2 * wind + A.thrust * strike
          fx[#fx + 1] = { "bend", "spine", A.wind * wind, { 1, 0, 0 } }
          fx[#fx + 1] = { "bend", "head", 0.18 * strike - 0.1 * wind, { 1, 0, 0 } }
          if S then Anime.hit(S, who .. "_lunge" .. i, lt, sg[1] + 0.24, { kick = 0.7, lines = 0.16, at = { f[1] * 6, 7, f[3] * 6 },
            dust = { pos = { f[1] * 4, 0, f[3] * 4 }, n = S.low and 10 or 22, col = cfg.dust } }) end
        end
      end
    end
    fx[#fx + 1] = { "whip", "tail", 0.32, lt * 8 }
  elseif lt >= M.HURT then
    local u = lt - M.HURT
    local k = 1 - (1 - min(1, u / 0.45)) ^ 3
    slide = -A.skid * k * (1 - smooth01(M.CAP, M.CAP + 0.9, lt))
    lean = -A.recoil * sin(min(1, u / 0.6) * pi)
    if u < 0.8 then fx[#fx + 1] = { "bend", "head", -0.45 * math.exp(-u * 5) * sin(min(1, u / 0.12) * pi * 0.5), { 0.3, 0, 1 } } end
  end
  local FL = M.FLOW[who] -- cpintro11: ribbons whip (a travelling wave: livelier on the lunges, a lash on the hit, limp in the
  if FL then           -- faint) and the cape lifts on the rears (CpiRig.quad ribbonL / ribbonR / cape; no-ops where absent)
    local amp, rate, capeK = FL.rib, 5, 0
    if seq and lt < M.HURT then
      for i, sg in ipairs(seq) do
        local u = lt - sg[1]
        local nxt = seq[i + 1] and seq[i + 1][1] or M.HURT
        if u >= 0 and lt < nxt then
          if sg[2] == "roar" then capeK = sin(min(1, u / 0.75) * pi); amp = amp * (1 + 0.6 * capeK)
          else local st = smooth01(0.2, 0.34, u) * (1 - smooth01(0.65, 1.2, u)); amp = amp * (1 + 1.2 * st); rate = 5 + 5 * st end
        end
      end
    elseif lt < M.FAINT then local u = lt - M.HURT; amp = amp * (1 + 2.2 * math.exp(-u * 3)); rate = 8
    else amp = amp * (0.6 - 0.4 * smooth01(M.FAINT, M.DOWN, lt)); rate = 3 end
    fx[#fx + 1] = { "whip", "ribbonL", amp, lt * rate, { 1, 0, 0 } }
    fx[#fx + 1] = { "whip", "ribbonR", amp, lt * rate + 1.3, { 1, 0, 0 } }
    if capeK > 0 then -- (a third at the root, the rest at mid-chain: the cape curls up rather than standing as a fin)
      fx[#fx + 1] = { "bend", "cape", FL.cape * capeK * 0.3, { 1, 0, 0 } }
      fx[#fx + 1] = { "bend", "capeTip", FL.cape * capeK * 0.5, { 1, 0, 0 } }
    end
    fx[#fx + 1] = { "whip", "cape", FL.capeFlut * (0.4 + capeK), lt * 7, { 0, 1, 0 } }
  end
  if S then
    Anime.slow(S, lt, { { 0.6, 2.0, 1.3 }, { M.HURT - 0.35, M.HURT, 0.45 } }) -- (net: about the same length)
    Anime.hit(S, who .. "_hurt", lt, M.HURT, { stop = 0.09, invert = 0.05, flash = 0.22, kick = 2.2, lines = 0.32, zoom = 0.07,
      at = { 0, H * 0.6, 0 }, dust = { pos = { -f[1] * 2, 0, -f[3] * 2 }, n = S.low and 16 or 34, col = cfg.dust, spread = 9 } })
  end
  if slide ~= 0 then s.pos = { s.pos[1] + f[1] * slide, s.pos[2], s.pos[3] + f[3] * slide } end
  if M.GROUND == false then s.pos[2] = s.pos[2] + liftY end -- cpintro11: the rear bends about the hips; lifting pos floated the hind paws
  if lean ~= 0 then s.up = Cam.norm({ f[1] * lean, 1, f[3] * lean }) end
  s.fx = fx
  return s
end

-- ---- terrain ------------------------------------------------------------------------------------------------------------------
local function hash(x, z) local s = sin(x * 127.1 + z * 311.7) * 43758.5453; return s - math.floor(s) end
local function vnoise(x, z)
  local xi, zi = math.floor(x), math.floor(z)
  local fx, fz = x - xi, z - zi
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b, c, d = hash(xi, zi), hash(xi + 1, zi), hash(xi, zi + 1), hash(xi + 1, zi + 1)
  return a + (b - a) * fx + (c - a) * fz + (a - b - c + d) * fx * fz
end
local function fbm(x, z, n) local s, a = 0, 0.5; for _ = 1, n do s = s + a * vnoise(x, z); x, z = x * 2.03 + 7.1, z * 2.03 + 3.3; a = a * 0.5 end; return s end
M.vnoise, M.fbm = vnoise, fbm

M.LAND = {
  storm = { size = 520, h = function(x, z) local d = sqrt(x * x + z * z); return (fbm(x * 0.006, z * 0.006, 4) - 0.45) * 60 * smooth01(40, 200, d) + (fbm(x * 0.035, z * 0.035, 2) - 0.5) * 5.0 * smooth01(28, 70, d) -- cpintro7: + hummocks (cpintro8: 3.5 -> 5)
    + (fbm(x * 0.016 + 7, z * 0.016 - 3, 3) - 0.42) * 26 * smooth01(100, 175, d) + max(0, fbm(x * 0.05 - 2, z * 0.05 + 4, 2) - 0.55) * 9 * smooth01(26, 60, d) end, -- cpintro8: rolling knolls past the camera ring + low grassy rises (the plain read flat)
    col = function(y, n) local g = { 0.2 + 0.08 * n, 0.27 + 0.1 * n, 0.12 + 0.04 * n }; if y > 12 then g = { 0.32, 0.31, 0.28 } end; return g end },
  caldera = { size = 520, h = function(x, z) local d = sqrt(x * x + z * z); local ridge = max(0, 1 - abs(z + 40) / 160) * 70 * smooth01(60, 220, abs(x)); return ((fbm(x * 0.01, z * 0.01, 4) - 0.4) * 34 + ridge) * smooth01(36, 150, d) end,
    col = function(y, n) return { 0.11 + 0.06 * n, 0.09 + 0.04 * n, 0.09 + 0.04 * n } end },
  lake = { size = 560, h = function(x, z) local d = sqrt(x * x + z * z); return max(-24, (d - 165) * 0.3 + (fbm(x * 0.012, z * 0.012, 3) - 0.5) * 22 + max(0, d - 230) * 0.12) end, -- cpintro7: a deeper bed (the water reflects; the bed is clipped), steeper banks rising to hills
    col = function(y, n) if y < 1.5 then return { 0.18, 0.2, 0.17 } end; return { 0.16 + 0.06 * n, 0.24 + 0.08 * n, 0.18 + 0.05 * n } end },
}

-- cpintro7: the richer places (CpiBeastLand), in parts: ground / props / far (+ the lake's water disc)
M.PARTS = { "ground", "props", "far" }
function M.landPart(B, kind, part, low)
  local L = M.LAND[kind]
  B[kind] = B[kind] or { h = L.h }
  local P = B[kind]
  if part == "ground" then P.ground = Land.ground(kind, L, low)
    if kind == "lake" then P.water = Water.disc(250, low) end
  elseif part == "props" then P.props, P.glow, P.trees = Land.props(kind, L, low) -- cpworld8: + the trees (own mesh + spots)
  elseif part == "far" then P.far, P.farGlow = Land.far(kind, low) end
  P.done = (P.done or 0) + 1
  return P
end
function M.land(kind, low)
  local B = {}
  for _, part in ipairs(M.PARTS) do M.landPart(B, kind, part, low) end
  return B[kind]
end

function M.landOld(kind, low) -- (cpintro6's flat-shaded places, kept for comparison sheets)
  local L = M.LAND[kind]
  local g, glow, props = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local N = low and 26 or 44
  local S = L.size
  local function P(i, j) local x, z = -S + 2 * S * i / N, -S + 2 * S * j / N; return { x, L.h(x, z), z } end
  for i = 0, N - 1 do for j = 0, N - 1 do
    local a, b, c, d = P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)
    local n = hash(i, j)
    g:tri(a, d, c, L.col((a[2] + c[2]) * 0.5, n)); g:tri(a, c, b, L.col((a[2] + b[2]) * 0.5, hash(j, i)))
  end end
  -- boulders / basalt blocks / shore stones round the arena (never inside r 34: the beast and the camera's low pass)
  local nR = low and 14 or 30
  for k = 1, nR do
    local a = hash(k, 3.7) * 2 * pi
    local r = 60 + hash(k, 9.1) * 240
    local x, z = cos(a) * r, sin(a) * r
    local y = L.h(x, z)
    local s = 3 + hash(k, 1.3) * (kind == "caldera" and 12 or 8)
    local col = kind == "caldera" and { 0.08, 0.07, 0.07 } or (kind == "lake" and { 0.3, 0.33, 0.33 } or { 0.36, 0.35, 0.32 })
    if kind == "caldera" then props:cyl(x, z, s, s * 0.7, y - 2, y + s * 1.6, 6, col, 0, true)
    else props:sphere(x, y, z, s, 7, 4, col, 0, -0.3, pi / 2, 0.6) end
  end
  if kind == "storm" then -- tall grass tufts (thin blades) near the beast
    for k = 1, (low and 60 or 160) do
      local a, r = hash(k, 5.5) * 2 * pi, 22 + hash(k, 8.8) * 110
      local x, z = cos(a) * r, sin(a) * r
      local y = L.h(x, z)
      local hgt = 2 + hash(k, 2.2) * 3
      props:tri({ x - 0.5, y, z }, { x + 0.5, y, z }, { x + hash(k, 4) - 0.5, y + hgt, z + 0.3 }, { 0.32, 0.38, 0.16 })
    end
  elseif kind == "caldera" then -- lava cracks (emissive seams) and vents
    for k = 1, (low and 10 or 22) do
      local x, z = (hash(k, 1.1) - 0.5) * 420, (hash(k, 6.6) - 0.5) * 420
      if x * x + z * z > 30 * 30 then
        local a = hash(k, 2.4) * pi
        local px, pz = x, z
        for s = 1, 5 do
          local nx, nz = px + cos(a) * 14, pz + sin(a) * 14
          a = a + (hash(k, s) - 0.5) * 1.2
          local y0, y1 = L.h(px, pz) + 0.3, L.h(nx, nz) + 0.3
          local ox, oz = -sin(a) * 1.1, cos(a) * 1.1
          glow:quad({ px - ox, y0, pz - oz }, { nx - ox, y1, nz - oz }, { nx + ox, y1, nz + oz }, { px + ox, y0, pz + oz }, { 1.0, 0.38, 0.08 }, 1)
          px, pz = nx, nz
        end
      end
    end
    glow:cyl(0, 0, 33, 33, 0.05, 0.25, 32, { 0.9, 0.3, 0.05 }, 0.35) -- a scorched rim round the arena
  elseif kind == "lake" then -- reeds on the shore
    for k = 1, (low and 50 or 140) do
      local a, r = hash(k, 7.7) * 2 * pi, 150 + hash(k, 3.3) * 60
      local x, z = cos(a) * r, sin(a) * r
      local y = max(0, L.h(x, z))
      props:tri({ x - 0.3, y, z }, { x + 0.3, y, z }, { x + hash(k, 1) * 2 - 1, y + 5 + hash(k, 2) * 5, z }, { 0.25, 0.3, 0.18 })
    end
  end
  local water
  if kind == "lake" then local w = Gfx.geo(); w:cyl(0, 0, 230, 230, -0.2, 0, low and 40 or 72, { 0.06, 0.13, 0.17 }, 0.12, true); water = w:mesh() end
  return { ground = g:mesh(), glow = glow:mesh(), props = props:mesh(), water = water, h = L.h }
end

-- the heavy cage (Entei): a ring of bars between two collars, a domed top of ribs
function M.cage(low)
  local g, glow = Gfx.geo(), Gfx.geo()
  local n, R, H = low and 12 or 20, 13, 20
  for i = 0, n - 1 do
    local a = i / n * 2 * pi
    g:cyl(cos(a) * R, sin(a) * R, 0.55, 0.55, 0, H, 6, C.steel, 0)
  end
  g:torus(0, 0.6, 0, R, 1.1, 32, 6, C.gunmetal, 0)
  g:torus(0, H, 0, R, 1.1, 32, 6, C.gunmetal, 0)
  for i = 0, 5 do
    local a = i / 6 * pi
    for s = 0, 5 do -- the dome ribs, short straight runs
      local b0, b1 = s / 6 * pi, (s + 1) / 6 * pi
      local p0 = { cos(a) * R * cos(b0), H + sin(b0) * 7, sin(a) * R * cos(b0) }
      local p1 = { cos(a) * R * cos(b1), H + sin(b1) * 7, sin(a) * R * cos(b1) }
      require("src.colosseum.plus.intro.CpiSet6").beam(g, p0, p1, 0.5, C.gunmetal)
    end
  end
  glow:torus(0, H - 1.5, 0, R - 0.6, 0.35, 32, 4, C.red, 1)
  glow:torus(0, 2.0, 0, R - 0.6, 0.35, 32, 4, C.red, 1)
  return { body = g:mesh(), glow = glow:mesh() }
end

-- a sonic buoy (Suicune): a float, a mast, an emitter dish
function M.buoy(low)
  local g, glow = Gfx.geo(), Gfx.geo()
  g:sphere(0, 0, 0, 3.2, low and 10 or 16, 4, C.gunmetal, 0, -pi / 2, pi / 2, 0.55)
  g:cyl(0, 0, 3.4, 3.4, -0.3, 0.5, low and 10 or 16, C.gold, 0.2)
  g:cyl(0, 0, 0.5, 0.4, 0, 7, 6, C.steel, 0)
  g:sphere(0, 8, 0, 2.2, low and 8 or 12, 3, C.white, 0, -pi / 2, 0, 0.5)
  glow:sphere(0, 8.6, 0, 0.9, 8, 4, C.cyan, 1)
  return { body = g:mesh(), glow = glow:mesh() }
end

local function sets(S, kind)
  local A = S.sets
  A.beasts = A.beasts or {}
  local B = A.beasts
  if not (B[kind] and (B[kind].done or 0) >= #M.PARTS) then -- (one place per shot: no hitch for the other two) -- cpintro7: parts
    local have = B[kind] and B[kind].done or 0
    for i = have + 1, #M.PARTS do M.landPart(B, kind, M.PARTS[i], S.low) end
  end
  if kind == "caldera" and not B.cage then B.cage = M.cage(S.low) end
  if kind == "lake" and not B.buoy then B.buoy = M.buoy(S.low) end
  if not A.act1 then A.act1 = { drone = Set2.drone(S.low), lattice = Set2.lattice(S.low), beam = Set2.beam(S.low), petal = Set2.petal() } end
  return A.beasts, A.act1
end
-- one piece per call, ahead of the beast shots (CpIntro calls it once a frame after the beasts load); true when all built
M.PREBUILD = { "storm", "caldera", "lake" }
function M.prebuild(S) -- cpintro7: one PART per call (ground / props / far of each place), then the cage / buoy / act-1 set
  S.sets.beasts = S.sets.beasts or {}
  local B = S.sets.beasts
  for _, k in ipairs(M.PREBUILD) do
    local have = B[k] and B[k].done or 0
    if have < #M.PARTS then M.landPart(B, k, M.PARTS[have + 1], S.low); return false end
  end
  if not B.cage or not B.buoy then sets(S, "caldera"); sets(S, "lake"); return false end
  if M.folOn() and not B.fol8done then -- cpworld8: the leaf-card meshes, one a call (the atlas on the first)
    for _, id in ipairs(M.FOL8_IDS) do if not B["f8_" .. id] then B["f8_" .. id] = true; pcall(Fol8.mesh, id); return false end end
    B.fol8done = true
  end
  return true
end
-- cpworld8: THE LEAF-CARD TREES (USER: "Some landscapes still loook low poly"): every tree / bush spot CpiBeastLand lists is
-- drawn with CpcFoliage's grown trees (branches + alpha leaf cards, wind flutter, translucency) instead of the code cones /
-- sphere canopies, all at the mid tier (the low preset places fewer of them - CpiBeastLand's low counts; M.FOL8_FAR = true
-- -> far / low-distant spots as impostors past M.FOL8_NEAR_LOW). Without the foliage module, atlas or shader
-- the code trees draw as before. M.FOL8 = false -> the code trees.
M.FOL8 = true
M.FOL8_NEAR_LOW = 230
M.FOL8_CULL = 0.3 -- cos of the half-angle kept round the camera's heading (~73 deg: wide phone screens + fov 46 + tree size)
M.FOL8_IDS = { "fol5_pine_mid_a", "fol5_pine_mid_b", "fol5_oak_mid_a", "fol5_oak_mid_b", "fol5_bush_mid_a", "fol5_fern_mid_a" }
M.FOL8_H = { pine = 2.2, oak = 1.75, bush = 0.55, fern = 0.35 } -- the code tree's height per unit s; the grown meshes stand ~100 u
M.fol8 = { draws = 0, fallback = 0 }
function M.folOn() return M.FOL8 and Fol8 ~= nil and Fol8.available and Fol8.available() and Fol8.ON ~= false end
M.FOL8_FAR = false -- (the far impostor tier read as bare sticks through the beast places' fog: every spot draws the mid tier)
local function folId(t, low)
  local far = M.FOL8_FAR and (t.far or (low and t.sp ~= "bush" and t.sp ~= "fern" and (t[1] * t[1] + t[3] * t[3]) > M.FOL8_NEAR_LOW * M.FOL8_NEAR_LOW))
  if t.sp == "pine" then return far and "fol5_pine_far_a" or (t.rot > pi and "fol5_pine_mid_b" or "fol5_pine_mid_a") end
  if t.sp == "oak" then return far and "fol5_oak_far_a" or (t.rot > pi and "fol5_oak_mid_b" or "fol5_oak_mid_a") end
  if t.sp == "bush" then return "fol5_bush_mid_a" end
  return "fol5_fern_mid_a"
end
local function drawTrees8(R, L, t)
  local T = L.trees
  if not T or (not T.mesh and not (T.list and T.list[1])) then return end -- (the caldera has none)
  local low = R.low or (R.S and R.S.low)
  if M.folOn() and T.list and #T.list > 0 then
    local ok = true
    local cam = R.S and R.S.cam -- cpworld8: spots well behind / beside the camera are skipped (a cone test in xz)
    local ex, ez, fx, fz
    if cam and cam.eye and cam.at then
      ex, ez = cam.eye[1], cam.eye[3]
      local l = sqrt((cam.at[1] - ex) ^ 2 + (cam.at[3] - ez) ^ 2)
      if l > 1e-3 then fx, fz = (cam.at[1] - ex) / l, (cam.at[3] - ez) / l end
    end
    for _, tr in ipairs(T.list) do
      local vis = true
      if fx then
        local dx, dz = tr[1] - ex, tr[3] - ez
        local d = sqrt(dx * dx + dz * dz)
        vis = d < tr[4] * 2.5 or (dx * fx + dz * fz) > M.FOL8_CULL * d
      end
      local m = vis and Fol8.mesh(folId(tr, low))
      if not vis then M.fol8.culled = (M.fol8.culled or 0) + 1
      elseif m then
        local k = tr[4] * (M.FOL8_H[tr.sp] or 1.5) / 100
        local mdl = Cam.model({ tr[1], tr[2] - 0.4, tr[3] }, { sin(tr.rot), 0, cos(tr.rot) }, { 0, 1, 0 }, k)
        if Fol8.draw(R, m, mdl, t or 0) then M.fol8.draws = M.fol8.draws + 1 else ok = false; break end
      elseif tr.sp == "pine" or tr.sp == "oak" then ok = false; break end
    end
    if ok then return end
  end
  M.fol8.fallback = M.fol8.fallback + 1
  if T.mesh then R:lit(T.mesh) end -- (the code trees)
end
M.drawTrees8 = drawTrees8
local function drawLand(R, L, t)
  R:lit(L.ground); R:lit(L.props)
  drawTrees8(R, L, t) -- cpworld8
  if L.far then R:lit(L.far) end -- cpintro7
  if L.farGlow then R:lit(L.farGlow, nil, 1, 0.9) end
  if L.glow then R:lit(L.glow, nil, 1, 0.85) end
end
-- cpworld8: the beast beats' drones are CpiCraft's detailed hunter drone (the montage's; spinning rotors, blinking nav
-- lamps, a bank into its circle; scorched when downed) - Set2's code drone stays the fallback. DRONE8_K: Set2's spans
-- +-11, CpiCraft's +-6.8.
M.DRONE8 = true
M.DRONE8_K = 1.55
M.drone8 = { craft = 0, old = 0 }
local function drawDrone(R, A, pos, away, t, S, o8)
  if M.DRONE8 and Craft8 and Craft8.USE ~= false and S then
    o8 = o8 or {}
    local f = Cam.norm({ away[1], 0, away[3] })
    local up = { 0, 1, 0 }
    if o8.bank then up = Cam.norm({ o8.bank[1], 1, o8.bank[3] }) end
    local pose = { pos = pos, fwd = f, up = up, k = M.DRONE8_K * (o8.k or 1) }
    local ok, r = pcall(Craft8.draw, R, S, "drone", pose, { t = (t or 0) + (o8.seed or 0), glow = o8.dead and 0 or 1, tint = o8.dead and { 0.32, 0.28, 0.28 } or nil, blink = not o8.dead, spin = o8.dead and 0.3 or 1, crew = false })
    if ok and r ~= false then M.drone8.craft = M.drone8.craft + 1; return pose end
    if not ok then M.drone8.err = tostring(r) end
  end
  o8 = o8 or {} -- cpworld8: the fallback keeps the caller's scale / lean / scorch
  local m = Cam.model(pos, away, o8.bank and Cam.norm({ o8.bank[1], 1, o8.bank[3] }) or { 0, 1, 0 }, o8.k or 1)
  R:lit(A.drone.body, m, 1, 0, o8.dead and { 0.25, 0.2, 0.2 } or nil)
  if not o8.dead then R:lit(A.drone.glow, m, 1, 0.75 + 0.25 * sin(t * 13)) end
  M.drone8.old = M.drone8.old + 1
end
M.drawDrone8 = drawDrone
local function addGlass(fn) local g = love.graphics; g.setBlendMode("add"); fn(); g.setBlendMode("alpha") end
-- cpgait4: the CAPTURE SHELLS round the beasts centre on the beast's POSED body box (CpIntro spec.bodyBox ->
-- R.bodies[who] = { c, r } this frame, as Mew's lattice in CpiShots2 1.3 / 1.4) and grow so the whole body is inside
-- (never smaller than the authored size). M.SHELL = false: the old fixed centres (before sheets).
M.SHELL = true
function M.shellM(R, who, c0, sx, sy, sz)
  local bb = M.SHELL and R and R.bodies and R.bodies[who]
  if bb and bb.T == R.T then
    local c, r = bb.cm or bb.c, bb.r85 or bb.r -- (the robust box: stray joints don't swell it)
    local k = max(1, 1.05 * r / max(1e-3, min(sx, sy, sz)))
    M.shellStat = { who = who, c = c, r = r, rMax = bb.r, k = k } -- (harness log / tests)
    return Cam.mul4(Cam.model(c, { 0, 0, 1 }, { 0, 1, 0 }, 1), { sx * k, 0, 0, 0, 0, sy * k, 0, 0, 0, 0, sz * k, 0, 0, 0, 0, 1 }), c
  end
  return Cam.mul4(Cam.model(c0, { 0, 0, 1 }, { 0, 1, 0 }, 1), { sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, sz, 0, 0, 0, 0, 1 }), c0
end
-- cpgait4: the beast's posed body centre from the last draw (update-time targets: the tethers), else c0
function M.bodyC(S, who, c0)
  local bb = M.SHELL and S and S.bodies and S.bodies[who]
  if bb and S.bodyT and (S.bodyT - bb.T) < 0.25 then local c = bb.cm or bb.c; return { c[1], c[2], c[3] } end
  return c0
end
-- cpintro11: a soft CONTACT SHADOW under a grounded beast (three nested black discs, depth-tested, no depth write) at its
-- posed contact point (CpIntro: a.contactW, last frame), stretched along its facing; it thins out as the beast is lifted
local contactDisc
M.CONTACT = { a = 0.17, side = 0.34, len = 0.52 }
local function contactShadow(R, who, fwd, land, yBase)
  local a = R.actors and R.actors[who]
  local c = a and a.contactW
  if not c then return end
  if contactDisc == nil then local g = Gfx.geo(); g:cyl(0, 0, 1, 1, 0, 0.001, 28, { 0, 0, 0 }, 1, true); contactDisc = g:mesh() or false end
  if not contactDisc then return end
  local gy = yBase or (land and land(c[1], c[3]) or 0)
  local h = max(0, c[2] - gy)
  local fade = max(0, 1 - h / 9)
  if fade <= 0 then return end
  local H = M.H[who] or 12
  local sp = 1 + h * 0.06
  local base = Cam.model({ c[1], gy + 0.1, c[3] }, { fwd[1], 0, fwd[3] }, { 0, 1, 0 }, 1)
  local g = love.graphics
  local dm, dw = g.getDepthMode() -- (restored after: the glass pass keeps depth writes off)
  g.setDepthMode("lequal", false)
  for i, s in ipairs({ 1, 0.72, 0.46 }) do
    local sx, sz = H * M.CONTACT.side * s * sp, H * M.CONTACT.len * s * sp
    R:lit(contactDisc, Cam.mul4(base, { sx, 0, 0, 0, 0, 1, 0, 0, 0, 0, sz, 0, 0, 0, 0, 1 }), M.CONTACT.a * fade * (i == 1 and 0.8 or 1), 1)
  end
  if dm then g.setDepthMode(dm, dw) else g.setDepthMode("lequal", true) end
end
M.contactShadow = contactShadow
local function burst(S, p, n, col, sp, life, size, grav, add)
  for _ = 1, n do
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-sp, sp), rnd(0, sp * 1.2), rnd(-sp, sp) }, life = rnd(life * 0.6, life), size = rnd(size * 0.5, size),
      grow = 1.6, grav = grav or 30, drag = 1.2, col = col, add = add })
  end
end
-- a jagged bolt as ribbon points
local function bolt(a, b, n, jit)
  local pts = { a }
  for i = 1, n - 1 do
    local u = i / n
    pts[#pts + 1] = { a[1] + (b[1] - a[1]) * u + rnd(-jit, jit), a[2] + (b[2] - a[2]) * u + rnd(-jit, jit) * 0.5, a[3] + (b[3] - a[3]) * u + rnd(-jit, jit) }
  end
  pts[#pts + 1] = b
  return pts
end
local function circle(c, r, n, y)
  local pts = {}
  for i = 0, n do local a = i / n * 2 * pi; pts[#pts + 1] = { c[1] + cos(a) * r, (y or c[2]), c[3] + sin(a) * r } end
  return pts
end

function M.install(Sh, shots, H)
  for k, v in pairs(M.H) do Sh.H[k] = v end
  local SOUND = H.SOUND
  local snd = function(S, k, g) if S.sound and SOUND[k] then S.sound(SOUND[k], g) end end
  local SKY_STORM = { zenith = { 0.07, 0.08, 0.11 }, horizon = { 0.26, 0.28, 0.32 }, sunCol = { 0.15, 0.16, 0.2 }, cloudY = 1e6, cirrus = 0 }
  local SKY_CALDERA = { zenith = { 0.06, 0.04, 0.06 }, horizon = { 0.55, 0.2, 0.1 }, sunCol = { 0.6, 0.25, 0.1 }, cloudY = 1e6, cirrus = 0.3 }
  local SKY_LAKE = { zenith = { 0.1, 0.16, 0.3 }, horizon = { 0.55, 0.62, 0.7 }, sunCol = { 0.9, 0.8, 0.7 }, cloudY = 1e6, cirrus = 0.5 }
  local SUN_LOW = Cam.norm({ -0.4, -0.25, 0.88 })

  -- ===== 1.4a RAIKOU, THE STORM PLAIN ===================================================================================
  shots["1.4a"] = { name = "THE STORM PLAIN", dur = M.DUR, beasts = true, run = function(S, lt, dt)
    local B, A = sets(S, "storm")
    local m = S.mem
    local L = B.storm
    -- the camera: low, circling through the rain; closer for the faint, up and back for the tether lift
    local a = rad(205) + lt * 0.12 -- cpintro7: the longer beat (was 0.16 / 70 - 18 * ramp(1.6, 3.2))
    local r = 70 - 18 * ramp(lt, 2.0, 4.4) + 22 * ramp(lt, M.CAP, M.DUR)
    S.cam = { eye = { cos(a) * r, 9 + 10 * ramp(lt, M.CAP, M.DUR), sin(a) * r }, at = { 0, 9 + 6 * ramp(lt, M.CAP, M.DUR), 0 }, fov = 44, roll = sin(lt * 0.9) * 1.5 }
    -- lightning: a strike every ~1.3 s somewhere on the plain (flash, a point light, the bolt)
    local flash = 0
    if lt - (m.strike or -9) > 1.3 then m.strike = lt; m.bpos = { rnd(-260, 260), 0, rnd(80, 300) }; m.bpts = bolt({ m.bpos[1] + rnd(-30, 30), 260, m.bpos[3] }, { m.bpos[1], L.h(m.bpos[1], m.bpos[3]), m.bpos[3] }, 12, 14); snd(S, "lattice", 0.3) end
    flash = max(0, 1 - (lt - m.strike) / 0.25)
    S.sky = { zenith = SKY_STORM.zenith, horizon = Cam.lerp3(SKY_STORM.horizon, { 0.7, 0.72, 0.8 }, flash * 0.6), sunCol = SKY_STORM.sunCol, cloudY = 1e6, cirrus = 0, sunDir = SUN_LOW }
    flash = flash * 0.6
    S.env = H.envOut(Cam.norm({ 0.3, -0.9, 0.3 }), Cam.lerp3({ 0.45, 0.47, 0.55 }, { 1.2, 1.2, 1.4 }, flash), { 0.2, 0.22, 0.26 }, 0.0017, { 0.3, 0.33, 0.4 }, { 0.12, 0.13, 0.12 }) -- cpintro7: fog 0.0028 -> 0.0017 (the distance rings read)
    S.env.points = { { { m.bpos[1], 80, m.bpos[3] }, { 1.6 * flash, 1.6 * flash, 2.0 * flash } } }
    -- the drones: three circling at 26 u, firing a volley until HURT; Raikou's discharge (attack clip) downs one at 1.45
    local drones = {}
    for i = 1, 3 do
      local da = lt * 0.9 + i * 2 * pi / 3
      local dp = { cos(da) * 40, 24 + sin(lt * 2 + i) * 3, sin(da) * 40 }
      if i == 1 and lt > 1.45 then local u = min(1, (lt - 1.45) / 0.8); dp = { dp[1] * (1 + u * 0.4), dp[2] - 22 * u * u, dp[3] * (1 + u * 0.4) }; if not m.down and u >= 1 then m.down = true; burst(S, dp, S.low and 20 or 40, { 1, 0.7, 0.3, 0.9 }, 22, 0.8, 1.6, 40, true); snd(S, "blast", 0.7) end end
      if i == 2 and m.hit2 then dp = { dp[1], dp[2] - 4 * ramp(lt, m.hit2, m.hit2 + 0.4) + sin(lt * 17) * 0.6, dp[3] } end -- cpintro7: struck, it wobbles lower
      drones[i] = dp
    end
    -- cpintro7: the second exchange: Raikou's defiant roar (2.25) calls a bolt down on drone 2 (2.95): it sparks and smokes
    if lt >= 2.95 and not m.hit2 then
      m.hit2 = lt; snd(S, "zap"); snd(S, "boomFar", 0.6)
      m.callPts = bolt({ drones[2][1] + rnd(-10, 10), 240, drones[2][3] }, drones[2], 12, 9)
      burst(S, drones[2], S.low and 14 or 30, { 1.0, 0.9, 0.5, 1 }, 26, 0.5, 0.9, 30, true)
    end
    if m.hit2 and love.math.random() < dt * (S.low and 10 or 24) then -- the struck drone trails smoke and sparks
      Gfx.emit(S.pool, { pos = { drones[2][1], drones[2][2], drones[2][3] }, vel = { rnd(-3, 3), rnd(2, 6), rnd(-3, 3) }, life = 1.4, size = rnd(2, 3.5), grow = 2, col = { 0.1, 0.1, 0.11, 0.5 } })
      if love.math.random() < 0.3 then Gfx.emit(S.pool, { pos = { drones[2][1], drones[2][2], drones[2][3] }, vel = { rnd(-14, 14), rnd(-4, 10), rnd(-14, 14) }, life = 0.3, size = 0.4, stretch = 3, grav = 40, col = { 1, 0.8, 0.4, 1 }, add = true }) end
    end
    local ribbons = {}
    if lt < M.HURT then -- the volley: short darts from the drones to Raikou
      for i = 1, 3 do
        local ph = (lt * 3 + i * 0.33) % 1
        if not (i == 1 and lt > 1.45) and ph < 0.35 then
          local d = drones[i]
          local tgt = { rnd(-3, 3), 8 + rnd(-2, 3), rnd(-3, 3) }
          local u0, u1 = ph / 0.35, min(1, ph / 0.35 + 0.25)
          ribbons[#ribbons + 1] = { pts = { Cam.lerp3(d, tgt, u0), Cam.lerp3(d, tgt, u1) }, w = 0.7, col = { 1.0, 0.5, 0.3 }, a = 0.9 }
        end
      end
      if not m.v1 and lt > 0.3 then m.v1 = true; snd(S, "shot", 0.5) end
    end
    if lt > 1.3 and lt < 1.6 then -- Raikou's discharge to drone 1
      ribbons[#ribbons + 1] = { pts = bolt({ 0, 12, 0 }, drones[1], 8, 3), w = 1.4, col = { 1.0, 0.95, 0.5 }, a = 1 }
      ribbons[#ribbons + 1] = { pts = bolt({ 0, 12, 0 }, drones[1], 8, 4), w = 0.6, col = { 0.8, 0.9, 1.0 }, a = 0.8 }
      if not m.zap then m.zap = true; snd(S, "zap") end
    end
    if m.hit2 and lt < m.hit2 + 0.22 then -- cpintro7: the called bolt (sky -> drone 2), and a charge arc off Raikou's mane
      ribbons[#ribbons + 1] = { pts = m.callPts, w = 2.6, col = { 1.0, 0.97, 0.7 }, a = 1 - (lt - m.hit2) / 0.22 }
    end
    if lt > 2.3 and lt < 2.95 and love.math.random() < dt * 20 then
      ribbons[#ribbons + 1] = { pts = bolt({ rnd(-3, 3), 14, rnd(-3, 3) }, { rnd(-8, 8), 26 + rnd(0, 8), rnd(-8, 8) }, 5, 2), w = 0.7, col = { 1.0, 0.95, 0.55 }, a = 0.9 }
    end
    if lt >= M.HURT and not m.emp then -- the EMP pulse: a drone dives and bursts a ring at Raikou
      m.emp = lt; snd(S, "psywave", 0.7)
      for i = 1, S.low and 40 or 90 do local an = i / (S.low and 40 or 90) * 2 * pi
        Gfx.emit(S.pool, { pos = { 0, 6, 0 }, vel = { cos(an) * 90, rnd(-3, 3), sin(an) * 90 }, life = 0.6, size = 1.8, drag = 2, col = { 0.5, 0.8, 1.0, 0.5 }, add = true }) end
      burst(S, { 0, 9, 0 }, S.low and 14 or 30, { 0.8, 0.9, 1.0, 0.9 }, 14, 0.5, 0.8, 20, true)
    end
    local beast = M.pose("raikou", lt, { fwd = { 0.4, 0, -1 }, light = Cam.lerp3({ 0.75, 0.78, 0.9 }, { 1.3, 1.3, 1.5 }, flash), S = S, dust = { 0.34, 0.35, 0.3, 0.7 }, land = L.h }) -- cpintro9: S + dust (the action layer); cpintro11: + land (grounding)
    -- the capture: three tether beams lock on and lift it toward the dark (the third drone's place is taken by the ship's)
    local lift = 0
    if lt >= M.CAP then
      if not m.teth then m.teth = true; snd(S, "tractor", 0.6); snd(S, "lattice", 0.6) end
      lift = 7 * smooth01(M.CAP + 0.4, M.DUR, lt)
      beast.pos[2] = beast.pos[2] + lift
      local anchors = { drones[2], drones[3], { 0, 70, -10 } }
      for i, d in ipairs(anchors) do
        local on = ramp(lt, M.CAP + (i - 1) * 0.12, M.CAP + 0.25 + (i - 1) * 0.12)
        local tgt = M.bodyC(S, "raikou", { 0, 8 + lift, 0 }) -- cpgait4: the tethers lock on its posed body
        ribbons[#ribbons + 1] = { pts = { d, Cam.lerp3(d, tgt, on) }, w = 1.0, col = { 0.4, 0.95, 1.0 }, a = 0.95 }
        ribbons[#ribbons + 1] = { pts = { d, Cam.lerp3(d, tgt, on) }, w = 2.6, col = { 0.2, 0.6, 1.0 }, a = 0.25 + 0.15 * sin(lt * 30 + i) }
      end
    end
    S.ribbons = ribbons
    if m.bpts and flash > 0.05 then S.ribbons[#S.ribbons + 1] = { pts = m.bpts, w = 3.5, col = { 0.85, 0.9, 1.0 }, a = flash } end
    S.set = function(R)
      drawLand(R, L, S.T) -- cpworld8: + t (leaf flutter)
      contactShadow(R, "raikou", beast.fwd, L.h) -- cpintro11
      for i, d in ipairs(drones) do if d[2] > 2 then -- cpworld8: CpiCraft's drone, banked into its circle; drone 1 scorched once downed
        local inw = Cam.norm({ -d[1], 0, -d[3] })
        drawDrone(R, A, d, inw, S.T, S, { bank = { inw[1] * 0.28, 0, inw[3] * 0.28 }, dead = (i == 1 and lt > 1.45), seed = i * 1.7 })
      end end
    end
    S.glass = function(R) if lift > 0 then addGlass(function() R:lit(A.lattice, (M.shellM(R, "raikou", { 0, 8 + lift, 0 }, 13, 10, 13)), 0.35 * ramp(lt, M.CAP + 0.5, M.CAP + 0.9), 0.8) end) end end -- cpgait4: centred on its posed body, fully round it
    beast.bodyBox = true -- cpgait4
    S.actors = { beast }
    -- rain: long streaks, slanted, round the camera's view
    for _ = 1, (S.low and 4 or 10) do
      Gfx.emit(S.pool, { pos = { rnd(-90, 90), rnd(40, 70), rnd(-90, 90) }, vel = { 18, -170, 8 }, life = 0.45, size = rnd(0.12, 0.22), stretch = 14, col = { 0.7, 0.75, 0.85, 0.35 } })
    end
    if love.math.random() < dt * (S.low and 6 or 16) then -- cpintro7: torn grass and leaves blown across the plain, rain splashes round the beast
      Gfx.emit(S.pool, { pos = { rnd(-90, 40), rnd(1, 8), rnd(-70, 70) }, vel = { rnd(28, 45), rnd(-2, 4), rnd(-4, 4) }, life = 2.2, size = rnd(0.3, 0.55), stretch = 1.6, col = { 0.34, 0.38, 0.18, 0.9 } })
      local a2, r2 = rnd(0, 2 * pi), rnd(10, 40)
      Gfx.emit(S.pool, { pos = { cos(a2) * r2, L.h(cos(a2) * r2, sin(a2) * r2) + 0.3, sin(a2) * r2 }, vel = { 0, rnd(6, 10), 0 }, grav = 40, life = 0.3, size = 0.35, col = { 0.75, 0.8, 0.9, 0.5 } })
    end
    if lt > 1.0 and lt < 3.9 and love.math.random() < dt * 30 then -- static crawling over Raikou while it fights (cpintro7: to 3.9)
      Gfx.emit(S.pool, { pos = { rnd(-6, 6), rnd(4, 14), rnd(-6, 6) }, vel = { rnd(-8, 8), rnd(-2, 8), rnd(-8, 8) }, life = 0.2, size = 0.6, stretch = 4, col = { 1, 0.95, 0.5, 1 }, add = true })
    end
    S.shake = (m.emp and (1 - ramp(lt, m.emp, m.emp + 0.5)) * 0.8 or 0) + flash * 0.2
    S.grade = { bloom = 0.9, thresh = 0.7, lift = { 0.02, 0.02, 0.04 }, gain = { 0.95, 0.98, 1.06 }, sat = 0.9, vig = 0.55, flash = flash * 0.12,
      fade = fadeIn("1.4a", lt, S) + ramp(lt, M.DUR - 0.4, M.DUR) } -- cpchase1a: fadeIn; cpintro12: S
    S.card = { lines = { "RAIKOU" }, a = cardA("1.4a", ramp(lt, 0.4, 0.9) * (1 - ramp(lt, 2.0, 2.5)), S), small = true, low = true } -- cpintro7; cpchase1a: cardA; cpintro12: S
  end }

  -- ===== 1.4b ENTEI, THE CALDERA RIDGE ==================================================================================
  shots["1.4b"] = { name = "THE CALDERA RIDGE", dur = M.DUR, beasts = true, run = function(S, lt, dt)
    local B, A = sets(S, "caldera")
    local m = S.mem
    local L = B.caldera
    -- the camera: craning down off the ridge to a low three-quarter view, then up for the cage drop
    local k = ramp(lt, 0, 3.2, Cam.smooth) -- cpintro7: was 2.2
    local up = ramp(lt, M.CAP - 0.2, M.CAP + 0.4)
    S.cam = { eye = { Cam.lerp(-30, -36, k), Cam.lerp(40, 8, k) + 12 * up, Cam.lerp(-70, -40, k) }, at = { 0, 8 + 5 * up, 0 }, fov = 46 - 4 * k }
    S.sky = { zenith = SKY_CALDERA.zenith, horizon = SKY_CALDERA.horizon, sunCol = SKY_CALDERA.sunCol, cloudY = 1e6, cirrus = 0.3, sunDir = SUN_LOW }
    -- cpintro7: Entei is free first: from 0.6 it fights, at 1.0-1.4 a flame stream hits a captor turret on the slope, which
    -- blows up at 1.4; the ambush (the other three launchers) only comes at 2.0, and Entei burns out of it at 2.95
    local NET0, NET1, BURN = 2.0, 2.5, 2.95 -- (cpintro6: 0.5 / 1.0 / 1.45)
    local fire = (lt > BURN - 0.1 and lt < BURN + 0.55) and 1 or 0
    local stream = (lt > 1.0 and lt < 1.45) and 1 or 0
    S.env = H.envOut(Cam.norm({ -0.5, -0.5, 0.7 }), { 0.9, 0.45, 0.25 }, { 0.3, 0.1, 0.06 }, 0.0015, { 0.3, 0.16, 0.14 }, { 0.35, 0.12, 0.05 }) -- cpintro7: fog 0.0024 -> 0.0015
    local fl = max(fire, stream * 0.6, m.boom1 and max(0, 1 - (lt - m.boom1) / 0.6) or 0)
    S.env.points = { { { 0, 6, 0 }, { 1.3 * fl + 0.25, 0.48 * fl + 0.08, 0.12 * fl } } } -- cpintro8: 1.8 / .7 / .2 (Entei blown out yellow-white at the burn)
    -- (a captor turret on the slope 24 u ahead of Entei, on screen during the crane-down; the four launchers spring the net)
    local L1 = { 0.45 * 24, 0, -0.89 * 24 }; L1[2] = L.h(L1[1], L1[3]) + 2
    if m.boom1 then S.env.points[2] = { { L1[1], L1[2] + 6, L1[3] }, { 1.6 * max(0, 1 - (lt - m.boom1) / 1.2), 0.5 * max(0, 1 - (lt - m.boom1) / 1.2), 0.1 } } end
    if stream > 0 then -- the flame stream: fat additive puffs from Entei's jaws along the line to launcher 1
      for _ = 1, S.low and 3 or 7 do
        local u = rnd(0, 0.3)
        local from = { 4, 10, -6 }
        local dir = Cam.norm(Cam.sub(L1, from))
        Gfx.emit(S.pool, { pos = Cam.lerp3(from, L1, u), vel = Cam.add(Cam.scale(dir, rnd(90, 120)), { rnd(-6, 6), rnd(-4, 8), rnd(-6, 6) }), life = rnd(0.3, 0.45), size = rnd(1.8, 3.4), grow = 2.2, drag = 0.6, col = { 1.0, 0.5, 0.12, 0.75 }, add = true })
      end
      if not m.flame then m.flame = true; snd(S, "boom2", 0.45) end
    end
    if lt >= 1.4 and not m.boom1 then -- launcher 1 blows up: fireball, smoke, debris
      m.boom1 = lt; snd(S, "blast", 0.8)
      burst(S, L1, S.low and 24 or 60, { 1.0, 0.55, 0.15, 0.85 }, 28, 0.9, 3.0, -6, true)
      burst(S, L1, S.low and 10 or 24, { 0.12, 0.1, 0.1, 0.6 }, 12, 2.2, 6.0, -4)
      for _ = 1, S.low and 8 or 18 do Gfx.emit(S.pool, { pos = { L1[1], L1[2], L1[3] }, vel = { rnd(-40, 40), rnd(20, 60), rnd(-40, 40) }, life = rnd(0.8, 1.3), size = 0.6, stretch = 2.5, grav = 70, col = { 0.25, 0.25, 0.27, 1 } }) end
    end
    if m.boom1 and love.math.random() < dt * (S.low and 4 or 10) then -- the wreck burns
      Gfx.emit(S.pool, { pos = { L1[1] + rnd(-2, 2), L1[2], L1[3] + rnd(-2, 2) }, vel = { rnd(-2, 2), rnd(10, 18), rnd(-2, 2) }, life = 1.0, size = rnd(1.5, 3), grow = 1.6, col = { 1.0, 0.5, 0.15, 0.6 }, add = true })
      Gfx.emit(S.pool, { pos = { L1[1], L1[2] + 4, L1[3] }, vel = { 4, rnd(8, 14), 0 }, life = 2.5, size = rnd(4, 7), grow = 2, col = { 0.08, 0.07, 0.07, 0.4 } })
    end
    -- the ambush: the four launchers on the rocks fire nets at NET0; the first cage (the lattice) closes by NET1;
    -- Entei's fire (attack clip) bursts it at BURN (the lattice blows outward and fades)
    local cageK, cageS = 0, 12
    if lt > NET0 and lt < NET1 then cageK = ramp(lt, NET0, NET1); cageS = 30 - 18 * cageK end
    if lt >= NET1 and lt < BURN then cageK, cageS = 1, 12 end
    if lt >= BURN then cageK = 1 - ramp(lt, BURN, BURN + 0.45); cageS = 12 + 30 * ramp(lt, BURN, BURN + 0.45) end
    if lt > NET0 and not m.net then m.net = true; snd(S, "lockon", 0.5); snd(S, "lattice", 0.7) end
    if lt > BURN and not m.burn then
      m.burn = true; snd(S, "boom2", 0.8)
      for _ = 1, S.low and 36 or 80 do local an, el = rnd(0, 2 * pi), rnd(-0.2, 1.0) -- cpintro8: 120 at a .7 add whited the frame out at 3.5 s -> 80 deeper-red puffs at .42 + soot
        Gfx.emit(S.pool, { pos = { 0, 8, 0 }, vel = { cos(an) * 70 * cos(el), sin(el) * 60, sin(an) * 70 * cos(el) }, life = rnd(0.5, 1.0), size = rnd(2, 4), grow = 2, drag = 1.5, col = { 1.0, 0.38, 0.08, 0.42 }, add = true }) end
      for _ = 1, S.low and 10 or 24 do local an = rnd(0, 2 * pi)
        Gfx.emit(S.pool, { pos = { cos(an) * 6, rnd(4, 14), sin(an) * 6 }, vel = { cos(an) * rnd(14, 30), rnd(12, 26), sin(an) * rnd(14, 30) }, life = rnd(1.4, 2.2), size = rnd(3, 5), grow = 2.2, drag = 1.2, col = { 0.09, 0.06, 0.05, 0.5 } }) end
      for _ = 1, S.low and 16 or 40 do local an = rnd(0, 2 * pi) -- lattice shards
        Gfx.emit(S.pool, { pos = { cos(an) * 12, rnd(2, 20), sin(an) * 12 }, vel = { cos(an) * rnd(40, 80), rnd(10, 40), sin(an) * rnd(40, 80) }, life = rnd(0.6, 1.1), size = 0.7, stretch = 3, grav = 60, col = { 0.4, 0.9, 1.0, 1 }, add = true }) end
    end
    if fire == 1 and love.math.random() < dt * 60 then -- the flame column round Entei
      local an = rnd(0, 2 * pi)
      Gfx.emit(S.pool, { pos = { cos(an) * 4, 3, sin(an) * 4 }, vel = { cos(an) * 20, rnd(30, 60), sin(an) * 20 }, life = 0.6, size = rnd(2.5, 4.5), grow = 1.8, col = { 1.0, 0.42, 0.12, 0.4 }, add = true }) -- cpintro8: alpha .6 -> .4
    end
    -- the suppression mortars: white foam bursts on Entei through the hurt beat
    if lt >= M.HURT and lt < M.FAINT + 0.3 and lt - (m.mort or -1) > 0.28 then
      m.mort = lt; snd(S, "boomFar", 0.5)
      local mp = { rnd(-6, 6), rnd(4, 12), rnd(-6, 6) }
      burst(S, mp, S.low and 8 or 16, { 0.92, 0.95, 1.0, 0.45 }, 18, 0.7, 1.8, 10)
      burst(S, mp, S.low and 4 or 8, { 1.0, 0.8, 0.4, 0.9 }, 10, 0.25, 1.2, 0, true) -- the hit flash
    end
    -- the capture: a heavy cage drops from the ship and slams down; dust ring; its red seal lights
    local cy = 120
    if lt >= M.CAP then cy = 120 * (1 - smooth01(M.CAP, M.CAP + 0.55, lt) ^ 2) end
    if lt >= M.CAP + 0.55 and not m.slam then
      m.slam = lt; snd(S, "slam"); snd(S, "clank", 0.8)
      for i = 1, S.low and 30 or 70 do local an = i / (S.low and 30 or 70) * 2 * pi
        Gfx.emit(S.pool, { pos = { cos(an) * 14, 1, sin(an) * 14 }, vel = { cos(an) * 40, rnd(2, 10), sin(an) * 40 }, life = 1.2, size = rnd(3, 6), grow = 2, drag = 1.5, col = { 0.25, 0.2, 0.2, 0.45 } }) end
    end
    local beast = M.pose("entei", lt, { fwd = { 0.5, 0, -1 }, light = { 1.1, 0.8, 0.7 }, roarEnd = 0.6, S = S, dust = { 0.24, 0.2, 0.18, 0.75 }, land = L.h }) -- cpintro9: ash; cpintro11: + land
    beast.bodyBox = true -- cpgait4: the ambush lattice centres on its posed body
    S.actors = { beast }
    S.set = function(R)
      drawLand(R, L, S.T) -- cpworld8: + t
      contactShadow(R, "entei", beast.fwd, L.h) -- cpintro11
      for i = 0, 3 do -- the launchers on the rocks (cpworld8: CpiCraft drones perched, rotors idling)
        local la = i / 4 * 2 * pi + 0.6
        local p = { cos(la) * 46, L.h(cos(la) * 46, sin(la) * 46), sin(la) * 46 }
        drawDrone(R, A, { p[1], p[2] + 2, p[3] }, Cam.norm({ -p[1], 0, -p[3] }), S.T, S, { k = 0.8, seed = i * 2.3 })
      end
      if m.boom1 then -- cpintro7: the turret after Entei's flame: a scorched wreck on its side (cpworld8: drawDrone, dead)
        drawDrone(R, A, { L1[1], L1[2] - 1.2, L1[3] }, Cam.norm({ -L1[1], 0, -L1[3] }), S.T, S, { k = 0.7, dead = true, bank = { 3, 0, 0.67 } })
      else
        drawDrone(R, A, L1, Cam.norm({ -L1[1], 0, -L1[3] }), S.T, S, { k = 0.7, seed = 5 }) -- cpworld8
      end
      if lt >= M.CAP then
        local cm = Cam.model({ 0, cy, 0 }, { 0, 0, 1 }, { 0, 1, 0 }, 1)
        R:lit(B.cage.body, cm); R:lit(B.cage.glow, cm, 1, m.slam and (0.6 + 0.4 * sin(lt * 9)) or 0.2)
      end
    end
    S.glass = function(R) if cageK > 0.01 then addGlass(function() R:lit(A.lattice, (M.shellM(R, "entei", { 0, 9, 0 }, cageS, cageS * 0.8, cageS)), 0.5 * cageK, 0.9) end) end end -- cpgait4: centred on its posed body, fully round it
    -- the nets' flight lines (NET0-NET1; cpintro7: was 0.5-1.0)
    local ribbons = {}
    if lt > NET0 and lt < NET1 then
      for i = 0, 3 do local la = i / 4 * 2 * pi + 0.6; local p = { cos(la) * 46, 6, sin(la) * 46 }
        ribbons[#ribbons + 1] = { pts = { p, Cam.lerp3(p, M.bodyC(S, "entei", { 0, 9, 0 }), ramp(lt, NET0, NET0 + 0.4)) }, w = 0.5, col = { 0.4, 0.9, 1.0 }, a = 0.8 } end -- cpgait4: the nets fly at its posed body
    end
    if lt > NET1 and lt < BURN and love.math.random() < dt * 25 then -- the caged Entei's heat licks at the lattice
      local an = rnd(0, 2 * pi)
      Gfx.emit(S.pool, { pos = { cos(an) * 10, rnd(2, 14), sin(an) * 10 }, vel = { cos(an) * 6, rnd(4, 12), sin(an) * 6 }, life = 0.35, size = rnd(0.6, 1.2), col = { 1.0, 0.6, 0.2, 1 }, add = true })
    end
    S.ribbons = ribbons
    if love.math.random() < dt * (S.low and 12 or 28) then -- embers rising off the cracks
      Gfx.emit(S.pool, { pos = { rnd(-200, 200), rnd(0, 4), rnd(-200, 200) }, vel = { rnd(-3, 3), rnd(8, 20), rnd(-3, 3) }, life = 2.5, size = rnd(0.4, 0.9), col = { 1.0, 0.5, 0.15, 0.9 }, add = true })
    end
    if love.math.random() < dt * (S.low and 4 or 10) then -- cpintro7: steam vents on the slope (white plumes that bend in the wind) and falling ash
      local v = ({ { -70, 30 }, { 60, 80 }, { 90, -20 }, { -40, 110 } })[love.math.random(1, 4)]
      Gfx.emit(S.pool, { pos = { v[1] + rnd(-2, 2), L.h(v[1], v[2]) + 1, v[2] + rnd(-2, 2) }, vel = { rnd(2, 6), rnd(14, 22), rnd(-2, 2) }, life = 2.6, size = rnd(4, 7), grow = 2.4, col = { 0.6, 0.55, 0.52, 0.22 } })
      Gfx.emit(S.pool, { pos = { rnd(-60, 60), rnd(30, 50), rnd(-60, 60) }, vel = { rnd(2, 5), rnd(-6, -3), rnd(-1, 1) }, life = 6, size = rnd(0.25, 0.5), col = { 0.35, 0.33, 0.32, 0.8 } })
    end
    if love.math.random() < dt * (S.low and 3 or 7) then -- smoke drifting across
      Gfx.emit(S.pool, { pos = { rnd(-150, 150), rnd(10, 40), rnd(40, 200) }, vel = { 8, 3, 0 }, life = 4, size = rnd(18, 30), grow = 1.6, col = { 0.12, 0.08, 0.07, 0.3 } })
    end
    S.shake = (m.slam and (1 - ramp(lt, m.slam, m.slam + 0.6)) * 1.4 or 0) + (m.burn and fire * 0.4 or 0)
    S.grade = { bloom = 0.95, thresh = 0.68, lift = { 0.04, 0.01, 0.0 }, gain = { 1.08, 0.92, 0.85 }, sat = 1.05, vig = 0.55,
      fade = fadeIn("1.4b", lt, S) + ramp(lt, M.DUR - 0.4, M.DUR) } -- cpchase1a: fadeIn; cpintro12: S
    S.card = { lines = { "ENTEI" }, a = cardA("1.4b", ramp(lt, 0.3, 0.8) * (1 - ramp(lt, 1.7, 2.1)), S), small = true, low = true } -- cpintro7: gone before the ambush; cpchase1a: cardA; cpintro12: S
  end }

  -- ===== 1.4c SUICUNE, THE MIST LAKE ===================================================================================
  shots["1.4c"] = { name = "THE MIST LAKE", dur = M.DUR, beasts = true, run = function(S, lt, dt)
    -- cpintro7: rebuilt for contrast and real water: a dawn behind Suicune (warm horizon, its blue / violet body against
    -- it), Suicune STANDING ON the lake (its legend) with its mirrored reflection, its aura light reflected in the water,
    -- paw / geyser / buoy ripples, northern-wind streamers and diamond dust round it, the mist pushed back to the far
    -- banks; two exchanges (the geyser knocks buoy 2 over; an ice beam freezes buoy 4), the two buoys left converge,
    -- the faint, then the stasis field freezes the lake and the dome closes
    local B, A = sets(S, "lake")
    local m = S.mem
    local L = B.lake
    local k = ramp(lt, 0, M.DUR, Cam.smooth)
    local up = ramp(lt, M.CAP, M.DUR)
    local ang = rad(Cam.lerp(-40, -56, k))
    local rr = Cam.lerp(46, 31, ramp(lt, 0, 4.6, Cam.smooth)) + 12 * up
    S.cam = { eye = { cos(ang) * rr, 3.4 + 9 * up, sin(ang) * rr }, at = { 0, 6.5 + 2 * up, 0 }, fov = 40 }
    local SUN_L = Cam.norm({ 0.85, -0.1, -0.5 })
    S.sky = { zenith = { 0.07, 0.1, 0.22 }, horizon = { 0.78, 0.56, 0.48 }, sunCol = { 1.0, 0.72, 0.48 }, cloudY = 1e6, cirrus = 0.45, sunDir = SUN_L }
    S.env = H.envOut(SUN_L, { 0.95, 0.75, 0.6 }, { 0.44, 0.43, 0.34 }, 0.0016, { 0.3, 0.35, 0.32 }, { 0.13, 0.14, 0.11 }) -- cpintro8: fog .5,.42,.4 + sky-blue ambient read the hills lavender -> a warm green-gold haze, a leaf-green fill
    S.env.clipY = 0 -- the lake bed is never drawn: the water and the reflections stand there
    local aura = 1 - 0.7 * ramp(lt, M.HURT, M.DOWN) + 0.8 * ramp(lt, M.CAP, M.CAP + 0.6) * (1 - ramp(lt, M.DUR - 1, M.DUR))
    local AURA = { 0.3 * aura, 0.62 * aura, 0.85 * aura }
    S.env.points = { { { 0, 7, 0 }, AURA } }
    local bu = {}
    for i = 1, 4 do local ba = i / 4 * 2 * pi + 0.4; bu[i] = { cos(ba) * 52, 0.6 + sin(lt * 2 + i) * 0.4, sin(ba) * 52 } end
    local KNOCK, BEAM = 1.5, 3.05 -- buoy 2 thrown by the geyser; buoy 4 frozen by the ice beam
    local function buoyModel(i)
      if i == 2 and lt > KNOCK then -- tipped over, drifting, half sunk
        local u = ramp(lt, KNOCK, KNOCK + 0.8, Cam.easeOut)
        local p = { bu[2][1] * (1 + 0.25 * u), bu[2][2] - 2.2 * u, bu[2][3] * (1 + 0.25 * u) }
        return Cam.model(p, { 0, 0, 1 }, Cam.norm({ sin(u * 1.4), cos(u * 1.4), 0.1 }), 1)
      end
      return Cam.model(bu[i], { 0, 0, 1 }, { 0, 1, 0 }, 1)
    end
    -- ripples (the water shader's 4 rings): the newest events
    m.rings = m.rings or {}
    local function ring(x, z, amp) table.insert(m.rings, 1, { x, z, lt, amp }); m.rings[6] = nil end
    if lt - (m.paw or -9) > 0.85 and lt < M.DOWN then m.paw = lt; ring(rnd(-2, 2), rnd(-2, 2), 0.7) end
    if lt > 1.1 and not m.gey then m.gey = true; snd(S, "bubble", 0.6); ring(bu[2][1], bu[2][3], 1.4) end
    if lt < M.HURT and lt - (m.son2 or -9) > 0.5 then m.son2 = lt; local i = ({ 1, 3, 4 })[love.math.random(1, 3)]; if not (i == 4 and lt > BEAM) then ring(bu[i][1], bu[i][3], 0.45) end end
    if lt >= M.FAINT and not m.drop then m.drop = true; ring(0, 0, 1.6) end
    local rings = {}
    for i = 1, 4 do local q = m.rings[i]; if q then rings[i] = { q[1], q[2], lt - q[3], q[4] } end end
    -- the sonic pulses: rings out of the working buoys (fight), converging rings on Suicune (hurt)
    local ribbons = {}
    if lt < M.HURT then
      for i = 1, 4 do
        local dead = (i == 2 and lt > KNOCK) or (i == 4 and lt > BEAM)
        if not dead then
          local ph = (lt * 2 + i * 0.25) % 1
          ribbons[#ribbons + 1] = { pts = circle(bu[i], 4 + ph * 30, S.low and 14 or 24, 1.0), w = 0.5, col = { 0.6, 0.95, 1.0 }, a = 0.7 * (1 - ph) }
        end
      end
      if not m.son then m.son = true; snd(S, "alarm", 0.35) end
    elseif lt < M.FAINT + 0.4 then
      local ph = ((lt - M.HURT) * 2.5) % 1
      ribbons[#ribbons + 1] = { pts = circle({ 0, 1, 0 }, 52 * (1 - ph), S.low and 20 or 36, 1.2), w = 0.9, col = { 0.6, 0.95, 1.0 }, a = 0.9 }
      if not m.conv then m.conv = true; snd(S, "psywave", 0.7) end
      if love.math.random() < dt * 20 then burst(S, { rnd(-4, 4), rnd(5, 11), rnd(-4, 4) }, 3, { 0.7, 0.95, 1.0, 0.9 }, 8, 0.3, 0.8, 0, true) end -- the hits
    end
    if lt > 1.1 and lt < 1.9 and love.math.random() < dt * (S.low and 50 or 110) then -- Suicune's geyser (attack clip) at buoy 2
      local b = bu[2]
      Gfx.emit(S.pool, { pos = { b[1] + rnd(-2, 2), 0.5, b[3] + rnd(-2, 2) }, vel = { rnd(-6, 6), rnd(50, 80), rnd(-6, 6) }, grav = 70, life = 1.2, size = rnd(1.2, 2.4), grow = 1.4, col = { 0.85, 0.95, 1.0, 0.5 } })
    end
    -- the ice beam (second attack): a pale ribbon from Suicune to buoy 4, which grows a crust of ice and goes dark
    if lt > BEAM - 0.25 and lt < BEAM + 0.25 then
      local from = { -3, 9, -5 }
      ribbons[#ribbons + 1] = { pts = bolt(from, { bu[4][1], 5, bu[4][3] }, 10, 0.8), w = 1.6, col = { 0.75, 0.95, 1.0 }, a = 0.95 }
      ribbons[#ribbons + 1] = { pts = { from, { bu[4][1], 5, bu[4][3] } }, w = 4.0, col = { 0.4, 0.8, 1.0 }, a = 0.3 }
      if not m.beam then m.beam = true; snd(S, "lattice", 0.5); snd(S, "crack", 0.6) end
      if love.math.random() < dt * 40 then Gfx.emit(S.pool, { pos = { bu[4][1] + rnd(-3, 3), rnd(1, 8), bu[4][3] + rnd(-3, 3) }, vel = { rnd(-6, 6), rnd(2, 10), rnd(-6, 6) }, life = 0.6, size = rnd(0.4, 0.9), col = { 0.9, 0.98, 1.0, 1 }, add = true }) end
    end
    local frost4 = ramp(lt, BEAM, BEAM + 0.5)
    -- the capture: the stasis field freezes the lake outward from Suicune, then an ice dome closes over it
    local ice = lt >= M.CAP and smooth01(M.CAP, M.CAP + 0.9, lt) or 0
    local dome = lt >= M.CAP + 0.5 and smooth01(M.CAP + 0.5, M.DUR - 0.2, lt) or 0
    if lt >= M.CAP and not m.frz then m.frz = true; snd(S, "lattice", 0.8); snd(S, "crack", 0.8) end
    if ice > 0 and ice < 1 and love.math.random() < dt * 60 then
      local an = rnd(0, 2 * pi)
      Gfx.emit(S.pool, { pos = { cos(an) * 60 * ice, 1, sin(an) * 60 * ice }, vel = { 0, rnd(4, 10), 0 }, life = 0.8, size = rnd(0.5, 1.1), col = { 0.85, 0.97, 1.0, 0.9 }, add = true })
    end
    local beast = M.pose("suicune", lt, { fwd = { -0.6, 0, -1 }, light = { 1.08, 1.12, 1.22 }, S = S, dust = { 0.82, 0.9, 0.98, 0.55 } }) -- cpintro9: spray
    beast.bodyBox = true -- cpgait4: the freeze dome centres on its posed body (CpIntro skips the reflection's box)
    S.actors = ice < 0.5 and { Water.reflectSpec(beast, 0.5), beast } or { beast } -- the reflection first (the real one keeps the head anchor); none once the lake is ice
    local wat = { mesh = L.water, env = S.env, sky = S.sky, time = S.T or lt, deep = { 0.02, 0.07, 0.1 }, rings = rings,
      glowPos = { 0, 8, 0 }, glowCol = { 0.4 * aura, 0.8 * aura, 1.0 * aura }, alphaK = 0.78, low = S.low, ice = ice }
    -- cpworld8: a hunter SPOTTER DRONE hangs over the far water behind Suicune, its searchlight on the beast (CpiCraft's
    -- drone + beam; in the mirror as Set2's code drone at the same spot); it climbs away once the dome closes
    local dp8 = { -56 + sin(lt * 0.7) * 3, 30 + sin(lt * 1.9) * 1.2 + 14 * dome, 17 + cos(lt * 0.6) * 2 } -- (off to one side of Suicune, not over its head)
    local dIn8 = Cam.norm({ -dp8[1], 0, -dp8[3] })
    if ice < 0.5 and Craft8 and Craft8.beam and M.DRONE8 then
      pcall(Craft8.beam, S, "drone", { pos = dp8, fwd = dIn8, k = M.DRONE8_K }, { 0, 7, 0 }, { a = S.low and 0.07 or 0.09, spread = 0.12, n = S.low and 4 or 7, col = { 0.75, 0.9, 1.0 } })
    end
    S.set = function(R)
      Water.base(wat)
      Water.mirror(R, S.env, function(lit)
        lit(L.ground); lit(L.far); lit(L.props) -- cpworld8: the props reflect on the low preset too (cheap: one draw)
        if L.trees and L.trees.mesh then lit(L.trees.mesh) end -- cpworld8: the trees' reflection (code trees: the ripples hide the difference)
        for i = 1, 4 do lit(B.buoy.body, buoyModel(i)) end
        if M.DRONE8 then lit(A.drone.body, Cam.model(dp8, dIn8, { 0, 1, 0 }, 1)) end -- cpworld8: the spotter's reflection
      end)
      drawLand(R, L, S.T) -- cpworld8: + t
      if M.DRONE8 then drawDrone(R, A, dp8, dIn8, S.T, S, { seed = 3.1, bank = { dIn8[1] * 0.12, 0, dIn8[3] * 0.12 } }) end -- cpworld8
      for i = 1, 4 do
        local mb = buoyModel(i)
        local live = not ((i == 2 and lt > KNOCK) or (i == 4 and lt > BEAM))
        R:lit(B.buoy.body, mb, 1, 0, i == 4 and Cam.lerp3({ 1, 1, 1 }, { 1.6, 1.8, 2.0 }, frost4) or nil)
        R:lit(B.buoy.glow, mb, 1, live and (0.6 + 0.4 * sin(lt * 12 + i)) or 0.05)
      end
    end
    S.glass = function(R)
      Water.surface(wat)
      if ice < 0.5 then contactShadow(R, "suicune", beast.fwd, nil, 0) end -- cpintro11: its paws' darkening on the water (none on the ice)
      if frost4 > 0 then addGlass(function() -- the frost crust on buoy 4
        R:lit(A.lattice, Cam.mul4(Cam.model({ bu[4][1], 4, bu[4][3] }, { 0, 0, 1 }, { 0, 1, 0 }, 1), { 4.5, 0, 0, 0, 0, 5 * frost4, 0, 0, 0, 0, 4.5, 0, 0, 0, 0, 1 }), 0.45 * frost4, 0.8) end) end
      local ic = Cam.model({ 0, 0.15, 0 }, { 0, 0, 1 }, { 0, 1, 0 }, 1)
      if ice > 0 then R:lit(A.beam.column, Cam.mul4(ic, { 60 * ice, 0, 0, 0, 0, 0.3, 0, 0, 0, 0, 60 * ice, 0, 0, 0, 0, 1 }), 0.35, 0.45, { 0.75, 0.95, 1.0 }) end
      if dome > 0 then addGlass(function() -- cpgait4: the freeze dome round its posed body (x / z centred on it, grown to hold it; it still rises out of the lake)
        local bbS = M.SHELL and R.bodies and R.bodies.suicune
        local mD = Cam.mul4(Cam.model({ 0, 6, 0 }, { 0, 0, 1 }, { 0, 1, 0 }, 1), { 16, 0, 0, 0, 0, 13 * dome, 0, 0, 0, 0, 16, 0, 0, 0, 0, 1 })
        if bbS and bbS.T == R.T then
          local cS, rS = bbS.cm or bbS.c, bbS.r85 or bbS.r
          local rx, ry = max(16, 1.05 * rS), max(13, 1.05 * rS)
          local cyD = 6 + (cS[2] - 6) * dome
          mD = Cam.mul4(Cam.model({ cS[1], cyD, cS[3] }, { 0, 0, 1 }, { 0, 1, 0 }, 1), { rx, 0, 0, 0, 0, ry * dome, 0, 0, 0, 0, rx, 0, 0, 0, 0, 1 })
          M.shellStat = { who = "suicune", c = cS, r = rS, rMax = bbS.r, k = rx / 16 }
        end
        R:lit(A.lattice, mD, 0.55 * dome, 0.9) end) end
    end
    -- the northern wind: two streamers spiralling round Suicune (its own aura), fading as it faints
    if aura > 0.35 then
      for sIx = 0, 1 do
        local pts = {}
        for j = 0, (S.low and 8 or 14) do
          local u = j / (S.low and 8 or 14)
          local a2 = lt * 2.2 + sIx * pi - u * 2.4
          pts[#pts + 1] = { cos(a2) * (9 + 3 * u), 5 + 6 * u + sin(lt * 1.5 + u * 4 + sIx) * 1.5, sin(a2) * (9 + 3 * u) }
        end
        ribbons[#ribbons + 1] = { pts = pts, w = 1.1, col = { 0.7, 0.95, 1.0 }, a = 0.45 * min(1, aura) }
      end
    end
    S.ribbons = ribbons
    if love.math.random() < dt * (S.low and 10 or 26) * min(1, aura) then -- diamond dust round Suicune
      Gfx.emit(S.pool, { pos = { rnd(-12, 12), rnd(2, 16), rnd(-12, 12) }, vel = { rnd(-2, 2), rnd(-1, 2), rnd(-2, 2) }, life = 1.2, size = rnd(0.2, 0.45), col = { 0.85, 0.97, 1.0, 1 }, add = true })
    end
    if love.math.random() < dt * (S.low and 4 or 10) then -- mist banks drifting on the FAR water and banks only (Suicune stays clear)
      local an = rnd(-0.5, 2.6) -- the far side from the camera (the camera looks from about -0.85 rad)
      local r = rnd(95, 210)
      Gfx.emit(S.pool, { pos = { cos(an) * r, rnd(1, 7), sin(an) * r }, vel = { 5, 0.4, 0 }, life = 5, size = rnd(18, 32), grow = 1.4, col = { 0.86, 0.82, 0.84, 0.1 } })
    end
    S.shake = m.frz and (1 - ramp(lt, M.CAP, M.CAP + 0.5)) * 0.5 or 0
    S.grade = { bloom = 0.75, thresh = 0.74, lift = { 0.02, 0.03, 0.05 }, gain = { 1.0, 0.98, 1.03 }, sat = 1.06, vig = 0.55,
      fade = fadeIn("1.4c", lt, S) + ramp(lt, M.DUR - 0.4, M.DUR) } -- cpchase1a: fadeIn; cpintro12: S
    S.card = { lines = { "SUICUNE" }, a = cardA("1.4c", ramp(lt, 0.4, 0.9) * (1 - ramp(lt, 2.0, 2.5)), S), small = true, low = true } -- cpchase1a: cardA; cpintro12: S
  end }
end

return M
