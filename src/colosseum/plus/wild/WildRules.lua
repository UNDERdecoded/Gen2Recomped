-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WILDMON round 1: POKeMON IN THE FIELD - the RULES (pure; COLOSSEUM_PLUS.md 33).
--
-- Visible wild POKeMON walk / swim / fly in the + wild areas, spawned from each area's own encounter tables
-- (road biome tables, + room zones, SURF water, the seabed's regions), and CLAIMED POKeMON (people's pets and
-- partners) walk the towns and camps. Everything here is pure (tests): which areas spawn, how many, which body
-- plan a species moves with, what it does near Wes, the random-encounter rate kept beside visible spawns.
-- Species are the disc's species numbers BY REFERENCE (as every + encounter table); the lists are original design.

local M = {}

-- ---- per area -------------------------------------------------------------------------------------------------
M.CAP = 6               -- hard cap of wild field POKeMON per room
M.CAP_PHONE = 4         -- ... on a phone (Platform / PHONE emulation)
M.CLAIMED_CAP = 5       -- claimed POKeMON per room
M.ZONE_AREA = 200 * 200 -- one visible POKeMON per this much zone floor (room units^2), at least 1 per zone
M.ROAD_TARGET = 5       -- around Wes on a road segment (round 2: 4 -> 5; the phone cap stays 4)
M.RING = { 150, 430 }   -- road spawns: this far from Wes (u)
M.DESPAWN = 640         -- farther than this from Wes: gone (it respawns out of view)
M.NEAR_DOOR = 40        -- never spawn / wander this near a door or a trigger
M.NEAR_WES = 70         -- never spawn this near Wes

-- RANDOM ENCOUNTERS beside visible spawns (the user's question "replace or add?"): ADD, but fewer. In a room where
-- visible wild POKeMON are on, a random roll that would start a battle is KEPT with this chance (walk / grass /
-- sand / cave), so most battles are the ones Wes walks into. SURF and the seabed keep more (the swimmers are fewer and
-- harder to reach); FISHING is never touched. A room may set its own `wildmon = { random = n | { land, surf, dive } }`.
M.RANDOM = { land = 0.35, surf = 0.6, dive = 0.6, fish = 1 }

-- towns and camps: CLAIMED POKeMON only, never a wild one (disc room names / + room ids)
M.TOWNS = {
  M1_out = "Phenac City", M2_out = "Pyrite Town", M3_out = "Agate Village", M4_out = "The Under", S1_out = "Outskirt Stand",
  D2_out = "Mt. Battle", ["plus:hollowmere"] = "Hollowmere", ["plus:cinderstep"] = "Cinderstep",
  ["plus:driftwood_town"] = "Driftwood Isle", ["plus:i1_camp"] = "Dace's Camp", ["plus:e6_camp"] = "Windward Camp",
  ["plus:phenac_canal"] = "Canal Terrace", ["plus:pyrite_market"] = "Scrap Market", ["plus:agate_daycare"] = "Day-Care",
}

-- does this room get visible wild POKeMON? (def = the + room / overlay record or nil; name = room name)
function M.wildArea(name, def)
  if M.TOWNS[name] then return false end
  local w = type(def) == "table" and def.wildmon
  if w == false or (type(w) == "table" and w.off) then return false end
  if type(def) == "table" and def.town then return false end
  return true
end

-- the random-encounter keep chance for a wild start in a room with visible spawns
-- kind: "land" | "surf" | "dive" | "fish"
function M.randomKeep(kind, def)
  local w = type(def) == "table" and def.wildmon
  local r = type(w) == "table" and w.random
  if type(r) == "number" then return kind == "fish" and 1 or r end
  if type(r) == "table" and type(r[kind]) == "number" then return r[kind] end
  return M.RANDOM[kind] or 1
end

-- what kind of wild start a zone id is (PlusField.startWild's zoneId: "biome_*", "surf_*", "fish_*", a zone id)
function M.startKind(zoneId, underwater)
  local z = tostring(zoneId or "")
  if z:find("^fish_") then return "fish" end
  if z:find("^surf_") then return "surf" end
  if underwater then return "dive" end
  return "land"
end

-- how many wild POKeMON a set of zones holds (boxes with half sizes w / d), capped
function M.zoneTarget(zones, cap)
  local n = 0
  for _, z in ipairs(zones or {}) do
    local area = (2 * (z.w or 0)) * (2 * (z.d or 0))
    n = n + math.max(1, math.floor(area / M.ZONE_AREA + 0.5))
  end
  return math.min(cap or M.CAP, n)
end

-- ---- body plans (disc species numbers) -------------------------------------------------------------------------
local function set(t) local s = {} for _, v in ipairs(t) do s[v] = true end return s end
-- flyers: circle above their spot
M.FLY = set({ 12, 15, 16, 17, 18, 21, 22, 41, 42, 49, 149, 163, 164, 165, 169, 193, 198, 207, 227, 292, 294, 302, 304, 305,
  309, 310, 312, 333, 334, 359, 369, 386, 387 })
-- floaters: hover low and bob
M.HOVER = set({ 81, 82, 92, 93, 100, 101, 109, 110, 187, 189, 200, 201, 318, 319, 348, 349, 361, 377, 378, 385, 399, 411 })
-- water only (on land never spawned)
M.SWIM = set({ 72, 73, 90, 91, 116, 117, 118, 119, 120, 121, 129, 130, 131, 170, 171, 211, 222, 223, 224, 226, 230, 313, 314,
  323, 324, 325, 328, 329, 330, 331, 373, 374, 375, 381 })
-- fish that leap from the water now and then
M.LEAP = set({ 118, 119, 129, 223, 325, 330, 313 })
-- water2: how much of a swimmer lies under the water (a share of its height; the rest 0.42): TENTACOOL's arms, a LOTAD's leaf stays dry
M.SINK = { [72] = 0.60, [73] = 0.58, [295] = 0.16, [296] = 0.45, [297] = 0.45, [310] = 0.30, [309] = 0.24, [313] = 0.45, [314] = 0.5, [223] = 0.4, [129] = 0.45, [130] = 0.35, [131] = 0.3 }
function M.sinkOf(sp) return M.SINK[sp] or 0.42 end
M.HEAVY = set({ 313, 314 }) -- water2: a WAILMER is drawn 11 u tall, so the "over 16 u" rule never held it: it jumped 18 u and hung over the horizon. These only breach
-- shy: flee from Wes
M.SHY = set({ 10, 13, 25, 35, 37, 39, 43, 46, 50, 63, 113, 132, 133, 161, 177, 183, 191, 194, 231, 242, 288, 290, 295, 298,
  301, 306, 308, 315, 351, 354, 370, 392 })
-- aggressive: come at Wes
M.AGGRO = set({ 15, 21, 22, 23, 24, 33, 34, 56, 57, 58, 66, 67, 68, 98, 99, 111, 112, 123, 128, 130, 207, 215, 228, 229, 246,
  286, 287, 326, 327, 330, 331, 336, 337, 338, 376, 379, 380, 382, 383, 384, 397 })
-- sleepy / sessile: idle most of the time
M.IDLE = set({ 74, 79, 80, 91, 143, 185, 202, 213, 222, 320, 321, 364, 366, 373 })
-- hoppers (small bob while moving)
M.HOP = set({ 19, 29, 32, 60, 39, 161, 183, 194, 195, 288, 295, 315, 351, 352, 354, 370 })

-- the body plan a species moves with on a surface ("land" | "water" | "deep")
function M.plan(sp, surface)
  if surface == "deep" then return "dive" end
  if M.FLY[sp] then return "fly" end
  if M.HOVER[sp] then return surface == "water" and "hover" or "hover" end
  if surface == "water" then return "swim" end
  if M.HOP[sp] then return "hop" end
  return "walk"
end

-- may this species appear on this surface?
function M.fits(sp, surface)
  if surface == "land" then return not M.SWIM[sp] end
  return true -- water / deep: swimmers, flyers over water, floaters, and land species that swim (a table rolled them)
end

-- the temper near Wes: "shy" | "aggro" | "idle" | "calm"
function M.temper(sp)
  if M.SHY[sp] then return "shy" end
  if M.AGGRO[sp] then return "aggro" end
  if M.IDLE[sp] then return "idle" end
  return "calm"
end

-- the field height of a battle model of height mh (u): small ones grown to 11, big ones brought down to 26
M.H_MIN, M.H_MAX = 11, 26
M.W_MAX = 30 -- water2: u across
M.DEX_U = { [338] = 15 } -- water2: u: never lower than the dex height (Wes: 17 u for 1.7 m); the other ten of the re-measured ones are over theirs or lie
function M.scaleFor(mh)
  mh = (mh and mh > 0) and mh or 17
  local h = math.max(M.H_MIN, math.min(M.H_MAX, mh))
  return math.max(0.08, math.min(4, h / mh))
end

-- speeds (u / s)
M.SPEED = { walk = 20, hop = 22, fly = 34, hover = 14, swim = 18, dive = 16, flee = 27, approach = 36 } -- (a fleeing one is slower than Wes walking: it can be caught)
M.SHY_R = 70       -- a shy POKeMON runs once Wes is this near
M.SHY_SAFE = 150   -- ... until this far
M.FLEE_MAX = 2.5   -- s a shy one runs before it stops to look back (M.FLEE_REST s): Wes can catch up
M.FLEE_REST = 2.0
M.AGGRO_R = 120    -- an aggressive one comes at Wes from this near
M.TOUCH_R = 10     -- Wes this near (xz) = touched: the battle
M.TALK_R = 28      -- A reaches this far, in a 70 degree cone
M.TALK_CONE = 75 -- (the field's own TALK_ANGLE: a POKeMON the field would face is always ours to answer)
M.REPEL_KEEP = 110 -- under a REPEL a weaker POKeMON keeps this far from Wes (it never comes to battle)
M.LEASH = 140      -- a wanderer stays this near its spawn spot

-- what a POKeMON does about Wes at distance d (pure): "flee" | "approach" | "keep" | nil (its own business)
function M.react(temper, d, repelled, fleeing, resting)
  if repelled then return d < M.REPEL_KEEP and "keep" or nil end
  if temper == "shy" then
    if resting then return nil end
    if d < M.SHY_R or (fleeing and d < M.SHY_SAFE) then return "flee" end
    return nil
  end
  if temper == "aggro" and d < M.AGGRO_R then return "approach" end
  return nil
end

-- the REPEL rule for field POKeMON (Gen 3 rule as items/PlusItems.repels): weaker than the lead = stays away
function M.repelled(steps, level, lead) return (steps or 0) > 0 and lead ~= nil and (level or 1) < lead end

-- the phone cap (Platform.isMobile, the harness PHONE run)
function M.cap(phone) return phone and M.CAP_PHONE or M.CAP end

-- in view? a point projected by the camera's row-major view-projection (margin in NDC)
function M.inView(vp, x, y, z, margin)
  if type(vp) ~= "table" or #vp < 16 then return false end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.01 then return false end
  local m = 1 + (margin or 0.1)
  return math.abs(cx / cw) <= m and math.abs(cy / cw) <= m
end

-- a facing (degrees, the field's: 0 = +z, 90 = +x) toward (dx, dz)
function M.bearing(dx, dz) return math.deg(math.atan2(dx, dz)) % 360 end
-- turn `cur` toward `want` by at most `step` degrees
function M.turn(cur, want, step)
  local d = (want - cur + 540) % 360 - 180
  if math.abs(d) <= step then return want % 360 end
  return (cur + (d > 0 and step or -step)) % 360
end

-- is (x, z) in front of a facer (within reach r and the cone)?
function M.inFront(px, pz, facing, x, z, r, cone)
  local dx, dz = x - px, z - pz
  local d = math.sqrt(dx * dx + dz * dz)
  if d > (r or M.TALK_R) then return false, d end
  if d < 6 then return true, d end
  local diff = (M.bearing(dx, dz) - (facing or 0) + 540) % 360 - 180
  return math.abs(diff) <= (cone or M.TALK_CONE), d
end

-- ---- round 2 ----------------------------------------------------------------------------------------------------
-- AMBIENT POKeMON: life, never a battle (a WINGULL flock over the sea, ZUBAT under a cave's roof). Not rolled from a table,
-- not counted in the cap above (their own AMBIENT_CAP), A / touch never start anything.
M.AMBIENT_CAP = 3
M.AMBIENT = {
  sea = { species = { 309, 309, 309 }, h = 64, r = { 45, 85 }, ring = { 140, 460 } },  -- WINGULL over open water
  cave = { species = { 41, 41 }, h = 30, r = { 22, 40 }, ring = { 60, 220 } },         -- ZUBAT under the roof
}
-- the battle stage of a field / random battle on the seabed or under water: the disc has no underwater battle stage;
-- the closest is chosen by look (COLOSSEUM_PLUS.md 33.7) - set by WildField.STAGE_UNDERWATER's caller from here
M.STAGE_UNDERWATER = "M3_cave_1F_1_bf"
function M.stageFor(surface, stage, underwater)
  if surface == "deep" or underwater then return M.STAGE_UNDERWATER end
  return stage
end

-- a claimed FLYER lands by its owner when Wes comes this near, takes off again past LIFT_R
M.LAND_R = 110
M.LIFT_R = 170

-- the OBJECT HINT a claimed POKeMON offers (plus/ux's prompt / distance icon read it: WildField.interactables);
-- the same reach / cone as A (WildRules.inFront with TALK_R / TALK_CONE), so a prompt never lies
M.CLAIMED_HINT = { icon = "clue", talk = true, near = 30, prompt = true }

-- ---- round 3: life ---------------------------------------------------------------------------------------------------
-- SLEEPING: a land POKeMON may be asleep when it appears (a "Z" bubble over it); it wakes when Wes comes within WAKE_R
-- (an aggressive one sooner). Shy POKeMON never sleep - they are the watchful ones.
M.SLEEP_CHANCE = 0.25
M.WAKE_R = 55
function M.maySleep(temper, plan) return temper ~= "shy" and (plan == "walk" or plan == "hop") end
-- HERDS: these species appear in small groups (the first one leads, 1-2 more follow it about), inside the room's cap
M.HERD = set({ 19, 50, 56, 74, 77, 84, 111, 128, 179, 220, 231, 232, 286, 287, 351, 370 })
M.HERD_SIZE = { 2, 3 }
M.HERD_GAP = 34      -- a follower walks back to its leader past this (u)
M.STUCK = 10         -- blocked this many times in a row (no step between) and out of view: it is moved (respawned)
-- the PRELOAD (round 3): a room's possible field species are loaded while its fade-in is held black (at most PRELOAD_MAX s,
-- PRELOAD_FRAME_MS of loading a frame); a species not loaded yet is not spawned (queued instead)
M.PRELOAD_MAX = 3.0
M.PRELOAD_FRAME_MS = 45
M.PRELOAD_CAP = 18
-- the touch / A battle starts under a white flash (FLASH_IN s up, the battle's load at full white, FLASH_OUT s down)
M.FLASH_IN, M.FLASH_OUT = 0.22, 0.35
return M
