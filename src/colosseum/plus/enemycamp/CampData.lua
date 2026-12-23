-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ENEMY CAMPS round 1 (COLOSSEUM_PLUS.md 47; user 2026-12-22: "Add enemy bases in the wild road areas that are enemy
-- outposts that have people to battle that are keeping a pokemon captive that you have to release using another pokemon to
-- break a cage that is containing it after released it joins your team").
--
-- PLAIN DATA + PURE HELPERS (no love.*, no field): the RUSTFANG RING's five poacher camps on the open roads, their layout
-- (palisade ring, gate toward the road, tower, tents, cargo, campfire, banners, the CAGE at the centre), their trainers
-- (LOOKOUT on the tower, GATE GUARD, PATROL, RING BOSS), their captive and the cage rule that decides which party POKeMON
-- can break it. Positions: road units. A camp stands at `z` along its road and `off` from the road's centre there (the
-- ROAD-HM convention); inside a camp everything is in CAMP-LOCAL units: u = outward from the road (the gate at u = -R),
-- v = along the road (+z). The camps are ENEMY CAMPS in code, data and tests ("outpost" is BUILD's word for the player's
-- bases); the game's words may say "enemy outpost" or "camp".
-- The faction (original): THE RUSTFANG RING - a poaching ring that cages rare POKeMON on the open roads and sells them to
-- the Collector's crawler (the Cipher remnant's buyer, doc 21); RINGHANDS (grunts) and a RING BOSS per camp.

local M = {}
M.NS = "camp1"
M.R = 120              -- the palisade ring's radius (u)
M.GATE_HALF = 26       -- the gate's half opening along the ring (no palisade within this of the gate's middle)
M.PAL_LEN = 48         -- one palisade piece's length (lib_camp1_palisade)
M.SHADOW_KEY = "sh164" -- the one Shadow captive (FERNBRAKE's EEVEE): data/shadow/roster.lua, appended after sh163
M.MARK = "LIBERTY MARK"

-- the cage kinds: which party types break them (and the effect each type plays), the look / hint keys, the pieces
M.CAGES = {
  wood = { piece = "camp1.cage_wood", done = "camp1.cage_wood_done", name = "WOODEN PEN",
    types = { "FIRE", "GRASS", "FIGHTING", "ROCK" }, fx = { FIRE = "fire", GRASS = "leaf", FIGHTING = "impact", ROCK = "rock" }, sound = 0x44 },
  iron = { piece = "camp1.cage_iron", done = "camp1.cage_iron_done", name = "IRON CAGE",
    types = { "FIGHTING", "STEEL", "GROUND" }, fx = { FIGHTING = "impact", STEEL = "metal", GROUND = "dirt" }, sound = 0x44 },
  energy = { piece = "camp1.cage_energy", done = "camp1.cage_energy_done", name = "ENERGY LOCK",
    types = { "ELECTRIC", "GROUND" }, fx = { ELECTRIC = "spark", GROUND = "dirt" }, sound = 0x44 },
  ice = { piece = "camp1.cage_ice", done = "camp1.cage_ice_done", name = "ICE SEAL",
    types = { "FIRE" }, fx = { FIRE = "fire" }, sound = 0x44 },
}
-- what each type does to a cage (the line after the effect): key = cage .. "_" .. TYPE (text camp1.brk_<key>), else brk_<cage>
M.TYPE_IDS = { NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14, ICE = 15, DRAGON = 16, DARK = 17 }

-- the role's level offset from the party's top-three average (DayNight.scaleRaid's rule), + ALARM for an alerted camp
M.ROLE_ADD = { lookout = -3, guard = -2, patrol = -2, boss = 1 }
M.ALARM_BOSS = 2       -- the boss's team when the camp is on alert
M.ALARM_SIGHT = 1.6    -- the guard's / patrol's sight on alert

-- the five camps. y = the camp's flat (level ground; set from the land there, tests/colosseum_camp1_test.lua checks it
-- against the land without the flat). band = { lo, hi } for every level of the camp (trainers and captive).
M.CAMPS = {
  {
    id = "scrub", road = "plus:road_r2", z = 15600, off = 560, y = 94, look = "desert", title = "SCRUBLINE CAMP", roadName = "R2 THE WASH ROAD",
    cage = "wood", band = { 18, 60 },
    captive = { species = 58, name = "GROWLITHE", lv = -3, cry = 58 },
    boss = { name = "RING BOSS GARR", char = 78 },
    team = {
      lookout = { char = 41, mons = { 27, 21 } },          -- Sandshrew, Spearow
      guard = { char = 18, mons = { 287, 344 } },          -- Mightyena, Cacnea
      patrol = { char = 19, mons = { 109, 23 } },          -- Koffing, Ekans
      boss = { mons = { 24, 28, 229 } },                   -- Arbok, Sandslash, Houndoom
    },
    dress = "desert",
  },
  {
    id = "talus", road = "plus:road_r4", z = 11600, off = 440, y = 39, look = "mine", title = "TALUS CAMP", roadName = "R4 THE MINE ROAD",
    cage = "iron", band = { 24, 66 },
    captive = { species = 382, name = "ARON", lv = -3, cry = 382 },
    boss = { name = "RING BOSS VEDA", char = 93 },
    team = {
      lookout = { char = 41, mons = { 74, 41 } },          -- Geodude, Zubat
      guard = { char = 18, mons = { 66, 95 } },            -- Machop, Onix
      patrol = { char = 19, mons = { 81, 75 } },           -- Magnemite, Graveler
      boss = { mons = { 67, 227, 76 } },                   -- Machoke, Skarmory, Golem
    },
    dress = "mine",
  },
  {
    id = "fern", road = "plus:road_r5", z = 6000, off = 440, y = 91, look = "green", title = "FERNBRAKE CAMP", roadName = "R5 THE VALLEY ROAD",
    cage = "wood", band = { 28, 70 },
    captive = { species = 133, name = "EEVEE", shadow = "sh164", lv = 38, cry = 133 },  -- the one Shadow captive (roster sh164)
    boss = { name = "RING BOSS ORSA", char = 93 },
    team = {
      lookout = { char = 41, mons = { 163, 46 } },         -- Hoothoot, Paras
      guard = { char = 18, mons = { 168, 70 } },           -- Ariados, Weepinbell
      patrol = { char = 19, mons = { 56, 30 } },           -- Mankey, Nidorina
      boss = { mons = { 71, 57, 34 } },                    -- Victreebel, Primeape, Nidoking
    },
    dress = "green",
  },
  {
    id = "salt", road = "plus:road_r6", z = 12000, off = 700, y = -23, look = "salt", title = "SALTGLARE CAMP", roadName = "R6 THE LAB TRACK",
    cage = "energy", band = { 30, 72 },
    captive = { species = 25, name = "PIKACHU", lv = -2, cry = 25 },
    boss = { name = "RING BOSS BRAGE", char = 78 },
    team = {
      lookout = { char = 41, mons = { 100, 81 } },         -- Voltorb, Magnemite
      guard = { char = 18, mons = { 337, 109 } },          -- Electrike, Koffing
      patrol = { char = 19, mons = { 82, 88 } },           -- Magneton, Grimer
      boss = { mons = { 101, 338, 110 } },                 -- Electrode, Manectric, Weezing
    },
    dress = "salt",
  },
  {
    id = "rime", road = "plus:ice_road", z = 10000, off = -700, y = -34, look = "ice", title = "RIMEFANG CAMP", roadName = "R15 THE FROSTLINE ROAD",
    cage = "ice", band = { 40, 80 },
    captive = { species = 346, name = "SNORUNT", lv = -2, cry = 346 },
    boss = { name = "RING BOSS TORVIK", char = 78 },
    team = {
      lookout = { char = 41, mons = { 225, 220 } },        -- Delibird, Swinub
      guard = { char = 18, mons = { 215, 221 } },          -- Sneasel, Piloswine
      patrol = { char = 19, mons = { 124, 87 } },          -- Jynx, Dewgong
      boss = { mons = { 221, 91, 87 } },                   -- Piloswine, Cloyster, Dewgong
    },
    dress = "ice",
  },
}
M.BY_ID = {}
for _, c in ipairs(M.CAMPS) do M.BY_ID[c.id] = c end

-- ---- the layout (camp-local u / v; f = local facing, 0 = +v, 90 = +u: away from the road) ----------------------------
-- structures the road draws (st.decor) with their colliders (circles, r), in draw order
M.LAYOUT = {
  { "camp1.watchtower", -70, 66, 270, 1.0, coll = { { -9, -9, 3 }, { 9, -9, 3 }, { -9, 9, 3 }, { 9, 9, 3 } } }, -- (its four stilt legs; the lookout stands on the platform's front edge, u -78, between the front legs)
  { "camp1.tent", 34, 84, 180, 1.0, coll = { { 0, 6, 12 }, { 0, -8, 12 } } },
  { "camp1.tent", 34, -84, 0, 1.0, coll = { { 0, 6, 12 }, { 0, -8, 12 } } },
  { "original.camp_tent", 86, 50, 225, 1.1, coll = { { 0, 0, 12 } } },
  { "camp1.cargo", 88, -46, 300, 1.0, coll = { { 0, 0, 13 } } },
  { "camp1.rack", -34, -94, 0, 1.0, coll = { { 0, 0, 10 } } },
  { "original.campfire", -18, 46, 0, 1.0, coll = { { 0, 0, 6 } } },
  { "camp1.banner", -104, 34, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "camp1.banner", -104, -34, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "camp1.banner", 64, 26, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "camp1.banner", 64, -26, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "lights.barrel_lantern", -6, 70, 0, 1.0 },
  { "lights.barrel_lantern", 60, -60, 0, 1.0 },
  { "original3.lantern_post", -134, 30, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "original3.lantern_post", -134, -30, 270, 1.0, coll = { { 0, 0, 3 } } },
  { "pyrite.crates_low", -62, -76, 20, 0.9, coll = { { 0, 0, 9 } } },
  { "pyrite.barrel", 100, 12, 0, 1.0, coll = { { 0, 0, 5 } } },
  { "outskirt.drums_green_pair", 72, 72, 30, 1.0, coll = { { 0, 0, 7 } } },
  { "pg7.snare_stake", -84, -50, 60, 1.0 },
}
-- per biome: extra dressing inside / round the camp (the camp's place in its land)
M.DRESS = {
  desert = { { "desert.rock_pair_low", 150, 90, 20, 0.8 }, { "original3.dry_grass", -150, -70, 0, 1.0, solid = false }, { "desert.boulder_d", 160, -60, 40, 0.5 },
    { "original3.bones", 20, 102, 0, 0.8, solid = false }, { "original3.cactus_barrel", -160, 110, 0, 1.0 } },
  mine = { { "pyrite.barrel_group", 104, -12, 0, 0.7 }, { "legends.wagon", 150, 30, 70, 0.9 }, { "desert.rock_shards", -10, -104, 0, 0.8, solid = false },
    { "outskirt.wagon_wheel", -150, -80, 0, 0.9, solid = false }, { "desert.rock_split", 160, -90, 30, 0.6 } },
  green = { { "mt_battle.fern_cluster_a", -150, 80, 0, 1.0, solid = false }, { "original3.fallen_log", 150, -70, 40, 0.7 }, { "relic_forest.rock_moss_a", 160, 80, 0, 0.3 },
    { "mt_battle.fern_cluster_b", -20, 104, 0, 0.9, solid = false }, { "legends.hay_bales", 100, 20, 0, 0.7 } },
  salt = { { "under.metal_box", 104, -12, 0, 0.7 }, { "outskirt.drum_green", 100, 26, 0, 0.9 }, { "legends.relay_dish", 150, 70, 220, 0.8 },
    { "under.pipe_section", -150, -60, 30, 0.6, solid = false }, { "desert.stone_b", 160, -80, 0, 0.7 } },
  ice = { { "offroad1.snow_rock", 150, 80, 0, 0.8 }, { "offroad1.snow_pine", -160, 100, 0, 1.0 }, { "offroad1.snow_rock", 160, -90, 50, 0.6 },
    { "legends.crystal_cluster", -20, 104, 0, 0.3 }, { "offroad1.snow_pine", 170, -10, 0, 0.9 } },
}
M.CAGE_AT = { 14, 0 }     -- the cage's centre (local)
M.CAGE_FACE = 270         -- the cage's front faces the gate
M.GATE_AT = { -M.R, 0 }
M.CAMPFIRE_AT = { -18, 46 }
M.TOWER_AT = { -70, 66 }
M.TOWER_H = 34            -- the tower's platform (the lookout stands on it)
-- the people (local u, v, facing); the lookout's sweep; the patrol's beat; where the boss stands
M.PEOPLE = {
  lookout = { u = -70, v = 66, f = 270, sweep = { 240, 300, 20, 90 }, every = 3.2, sight = 230, cone = 30 }, -- (the gate's approach is watched one turn in four: a timed sneak)
  guard = { u = -96, v = -18, f = 270, sight = 80, look = { 240, 270, 300 } },
  patrol = { u = -50, v = -44, f = 90, sight = 70, pts = { { -50, -44 }, { 40, -44 }, { 40, 30 }, { 0, 32 } } },
  boss = { u = 52, v = 0, f = 270 },
  ladder = { u = -88, v = 66 },  -- the tower's ladder foot (A: climb up to the lookout, unseen = no alarm)
}

-- camp2: THE CAMP'S SCENE SHOTS (camp-local): the subject point `at` = { u, v, y over the ground }, the eye's direction from it
-- `dir` = { du, dv } (normalised at use), its distance and elevation. Every shot looks from INSIDE the ring toward the cage /
-- boss side or from above the palisade, and tests/colosseum_camp1_test.lua marches each line of sight against every structure
-- of the camp (the palisade ring, the tower, tents, cargo, banners, lanterns, the cage) - no eye inside a post, leg or tent.
M.SHOTS = {
  revealWide = { at = { -30, 0, 20 }, dir = { -1, 0 }, dist = 300, elev = 28 },
  cage = { at = { -6, 0, 10 }, dir = { -1, -0.15 }, dist = 60, elev = 14 },
  look = { at = { -78, 66, 40 }, dir = { 0.6, -0.8 }, dist = 90, elev = 10 },
  camp = { at = { -20, 0, 10 }, dir = { -1, 0 }, dist = 170, elev = 34 },
  boss = { at = { 52, 0, 12 }, dir = { -0.5, -0.87 }, dist = 80, elev = 14 },
  bossTwo = { at = { 43, 0, 10 }, dir = { -0.5, -0.87 }, dist = 78, elev = 12 },
  breakTwo = { at = { -8, 0, 8 }, dir = { -1, 0.12 }, dist = 78, elev = 16 },
  freed = { at = { -18, 0, 6 }, dir = { -1, -0.25 }, dist = 70, elev = 12 },
}
-- the camp's solids as the road's collision holds them (every circle EnemyCamp.build adds: the palisade ring, the gate posts, the
-- structures' circles, the dressing, the cage) - SceneCam's guard treats a road circle as solid up to ROAD_WALL_H (70 u), so a
-- shot's line must clear them in plan: { u, v, r, what }
function M.solids(withCage)
  local out = {}
  for _, q in ipairs(M.ringColliders(8)) do out[#out + 1] = { q[1], q[2], q[3], "palisade" } end
  for _, s in ipairs({ -1, 1 }) do out[#out + 1] = { M.GATE_AT[1], s * 21, 4, "gate post" } end
  for _, L in ipairs(M.LAYOUT) do for _, q in ipairs(L.coll or {}) do out[#out + 1] = { L[2] + q[1], L[3] + q[2], q[3], L[1] } end end
  if withCage ~= false then for _, q in ipairs(M.cageColliders()) do out[#out + 1] = { q[1], q[2], q[3], "cage" } end end
  return out
end
function M.dressSolids(kit)
  local out = {}
  for _, L in ipairs(M.DRESS[kit] or {}) do if L.solid ~= false then out[#out + 1] = { L[2], L[3], 8 * (L[5] or 1), L[1] } end end
  return out
end
-- the line of sight of a shot (pure): its plan line from the subject to the eye clears every circle -> true | false, what, u, v
function M.shotClear(sh, kit)
  local du, dv = sh.dir[1], sh.dir[2]
  local L = math.sqrt(du * du + dv * dv); du, dv = du / L, dv / L
  local ce = math.cos(math.rad(sh.elev))
  local sol = M.solids(true)
  for _, d in ipairs(M.dressSolids(kit)) do sol[#sol + 1] = d end
  for t = 4, sh.dist, 2 do
    local u, v = sh.at[1] + du * t * ce, sh.at[2] + dv * t * ce
    for _, b in ipairs(sol) do
      if (u - b[1]) ^ 2 + (v - b[2]) ^ 2 < (b[3] + 1) ^ 2 then return false, b[4], u, v end
    end
  end
  return true
end
-- ---- pure helpers ------------------------------------------------------------------------------------------------------
-- a camp's outward sign: +1 = the camp lies at +x of the road (u = +x)
function M.side(c) return (c.off or 0) >= 0 and 1 or -1 end
-- camp-local (u, v) -> road units (x, z); roadX = the road centre's x at the camp's z
function M.toRoad(c, roadX, u, v)
  local s = M.side(c)
  return roadX + (c.off or 0) + s * u, c.z + v
end
-- a local facing (0 = +v, 90 = +u) -> a road-unit facing (0 = +z, 90 = +x)
function M.faceToRoad(c, f)
  if M.side(c) > 0 then return f % 360 end
  return (360 - f) % 360
end
-- the palisade ring's pieces: { u, v, f } (f = local facing: the piece's front faces outward), the gate left open
function M.palisade()
  local out = {}
  local R = M.R
  local n = math.floor(2 * math.pi * R / M.PAL_LEN + 0.5)
  for i = 0, n - 1 do
    local a = (i + 0.5) / n * 2 * math.pi       -- angle from +u toward +v
    local u, v = math.cos(a) * R, math.sin(a) * R
    local gu, gv = M.GATE_AT[1], M.GATE_AT[2]
    if math.sqrt((u - gu) ^ 2 + (v - gv) ^ 2) > M.GATE_HALF + M.PAL_LEN / 2 - 6 then
      -- outward = (cos a, sin a) in (u, v); a local facing f has direction (sin f -> u, cos f -> v)
      local f = math.deg(math.atan2(math.cos(a), math.sin(a)))
      out[#out + 1] = { u = u, v = v, f = f % 360, a = a }
    end
  end
  return out
end
-- the ring's collider points (local): every `step` u round the ring, the gate left open
function M.ringColliders(step)
  step = step or 8
  local out = {}
  local R = M.R
  local n = math.floor(2 * math.pi * R / step)
  for i = 0, n - 1 do
    local a = i / n * 2 * math.pi
    local u, v = math.cos(a) * R, math.sin(a) * R
    if math.sqrt((u - M.GATE_AT[1]) ^ 2 + (v - M.GATE_AT[2]) ^ 2) > M.GATE_HALF then out[#out + 1] = { u, v, 6 } end
  end
  return out
end
-- the cage's colliders (local): its box as circles (the captive inside is not reached; A works from the front)
function M.cageColliders()
  local out = {}
  local cu, cv = M.CAGE_AT[1], M.CAGE_AT[2]
  for du = -12, 12, 8 do for dv = -10, 10, 10 do out[#out + 1] = { cu + du, cv + dv, 6 } end end
  return out
end

-- does a party member's type list break this cage? -> the matching type name or nil
function M.breaker(cageKind, types)
  local cg = M.CAGES[cageKind]
  if not (cg and types) then return nil end
  for _, name in ipairs(cg.types) do
    local id = M.TYPE_IDS[name]
    if id and (types[1] == id or types[2] == id) then return name end
  end
  return nil
end
-- the cage's needed types as words ("FIRE, GRASS, FIGHTING or ROCK")
function M.typeWords(cageKind)
  local t = (M.CAGES[cageKind] or {}).types or {}
  if #t == 1 then return t[1] end
  return table.concat(t, ", ", 1, #t - 1) .. " or " .. t[#t]
end
-- the party's eligible breakers: list of { index, member, type }; members fainted / eggs skipped (why = "fainted" if a
-- fainted one would have fit)
function M.candidates(cageKind, party, typesOf)
  local out, why = {}, nil
  for i, m in ipairs(party or {}) do
    if type(m) == "table" and not (m.egg or m.isEgg) then
      local t = typesOf(m.species)
      local hit = M.breaker(cageKind, t)
      if hit then
        if (m.hp or 1) <= 0 then why = "fainted" else out[#out + 1] = { index = i, member = m, type = hit } end
      end
    end
  end
  return out, why
end

-- the party's top-three average level (DayNight.partyLevel's rule)
function M.partyLevel(party)
  local lv = {}
  for _, m in ipairs(party or {}) do if type(m) == "table" and not (m.egg or m.isEgg) then lv[#lv + 1] = m.level or 1 end end
  table.sort(lv, function(a, b) return a > b end)
  local sum, k = 0, 0
  for i = 1, math.min(3, #lv) do sum = sum + lv[i]; k = k + 1 end
  return k > 0 and math.floor(sum / k + 0.5) or 20
end
-- a trainer's levels for a party level (role offsets, the camp's band, the alarm's extra for the boss)
function M.levelsFor(c, role, base, nmons, alarm)
  local add = (M.ROLE_ADD[role] or 0) + ((alarm and role == "boss") and M.ALARM_BOSS or 0)
  local lo, hi = c.band[1], c.band[2]
  local out = {}
  for i = 1, nmons do out[i] = math.max(lo, math.min(hi, base + add + ((role == "boss" and i == nmons) and 1 or 0))) end
  return out
end
-- the captive's level (a Shadow keeps its roster level)
function M.captiveLevel(c, base)
  local cp = c.captive
  if cp.shadow then return cp.lv end
  return math.max(c.band[1] - 4, math.min(c.band[2] - 6, base + (cp.lv or -3)))
end

-- flag names (ns camp1)
function M.flag(c, what) return ("%s_%s"):format(c.id, what) end -- e.g. "scrub_cleared"
function M.trainerId(c, role) return ("%s_%s"):format(c.id, role) end
function M.npcId(c, role) return ("camp1_%s_%s"):format(c.id, role) end

return M
