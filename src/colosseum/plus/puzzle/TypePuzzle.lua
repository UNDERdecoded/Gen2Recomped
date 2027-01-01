-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 14: the TYPE PUZZLE KIT (COLOSSEUM_PLUS.md 16.19; user request 2026-12-16: "puzzles that REQUIRE a
-- POKeMON of certain ELEMENTS (types) to solve, as part of the quests").
--
-- A field object that only a party POKeMON of a given TYPE can deal with: an ice wall a FIRE type melts, a gap a GRASS
-- type grows a vine bridge over, a generator an ELECTRIC type powers ... One obstacle kind for room / overlay files
-- (hm/HmObstacles' `obstacles` list, original data):
--
--   { id, kind = "type", thing = "<thing>", x, y?, z, f?, w?, d?, h?,
--     need = "FIRE" | { "FIRE", "DRAGON" }?   -- the type(s) asked for (default: the thing's own type)
--     move = true?                             -- RULE: the TYPE alone suffices (user: "a POKeMON of certain elements");
--                                              --       move = true also asks for a known move of that type
--     flag = "ns.name"?                        -- the solved state (saved in the + state; default tp.<room>_<id>)
--     opens = "<gate id>"?, act = { toggles, lifts, lights, turns, fans, ... }?   -- what solving it moves
--     ramp = { x0, z0, x1, z1, h0, h1, axis }? -- a `ramp` thing: the walkable slope it makes (assembled rooms)
--     item = <disc item id>?, n?              -- found when it is solved (a dug mound, a broken crate)
--     lend = true (default) | false            -- NO SOFT-LOCK: with no party POKeMON of the type, the ORRE RANGERS'
--                                              -- loan POKeMON (LOAN below) helps instead; false = optional content
--     look = "text key"?, when = cond? }
--
-- `thing` picks the behaviour (`how`), the model, the effect and the type:
--   block  a solid barrier across the way (w across, d deep) that goes once solved
--   gap    a pit / water / lava gap (w across, d along f) that blocks until solved; then a walkway lies over it
--   ramp   a level's face becomes climbable (vines, stone steps): a ramp joins the room's collision
--   power  a device that acts (lights, lifts, gates, GymMech14 tides ...) once solved; nothing blocks
-- The A press: the look line names the type ("A FIRE-type POKeMON could melt it."); then "Ask CHARMELEON for help?"
-- (one eligible member) or a choice of every eligible member + CANCEL. The chosen POKeMON steps out beside Wes (its
-- disc model by reference, hm/HmAnim), cries (field/Evo31), plays its ATTACK or SPECIAL motion row by the Gen 3 split of
-- its type, an original particle effect of the type plays, and the object changes state (saved).
-- Nothing here reads or writes disc data; the models are original, built from code (HmModels' builder).

local Models = require("src.colosseum.plus.hm.HmModels")
local K = Models.KINDS

local M = {}
M.stats = { built = 0, solved = 0, asked = 0, refused = 0, loans = 0, fx = 0 }
M.TYPES = { NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14, ICE = 15, DRAGON = 16, DARK = 17 }
M.TYPE_NAME = {}
for k, v in pairs(M.TYPES) do M.TYPE_NAME[v] = k end
-- Gen 3's physical types (the rest are special): which motion row the helper plays (ATTACK 2 / SPECIAL 4)
M.PHYSICAL = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true }
-- the ORRE RANGERS' loan POKeMON per type (disc species ids by reference; Gen 1-2 ids = their dex numbers)
M.LOAN = { FIRE = 58, WATER = 54, ELECTRIC = 25, GRASS = 152, ICE = 220, GROUND = 27, ROCK = 74, PSYCHIC = 63, GHOST = 92,
  FLYING = 16, FIGHTING = 66, STEEL = 81, POISON = 23, BUG = 167, DARK = 198, DRAGON = 147, NORMAL = 19 }

-- the things: type, behaviour, effect
M.THINGS = {
  ice_wall    = { type = "FIRE", how = "block", fx = "fire", w = 48, d = 12, h = 30 },
  brambles    = { type = "FIRE", how = "block", fx = "fire", w = 44, d = 14, h = 20 },
  snow_pile   = { type = "FIRE", how = "block", fx = "fire", w = 26, d = 26, h = 18 },
  brazier     = { type = "FIRE", how = "power", fx = "fire" },
  fire_wall   = { type = "WATER", how = "block", fx = "water", w = 44, d = 10, h = 24 },
  basin       = { type = "WATER", how = "power", fx = "water" },
  generator   = { type = "ELECTRIC", how = "power", fx = "spark" },
  vine_bridge = { type = "GRASS", how = "gap", fx = "leaf", w = 30, d = 48 },
  vine_ladder = { type = "GRASS", how = "ramp", fx = "leaf" },
  ice_walk    = { type = "ICE", how = "gap", fx = "frost", w = 32, d = 52, gap = "water" },
  sand_mound  = { type = "GROUND", how = "block", fx = "dirt", w = 36, d = 26, h = 16 },
  rubble      = { type = "ROCK", how = "block", fx = "rock", w = 44, d = 16, h = 30 },
  rock_step   = { type = "ROCK", how = "ramp", fx = "rock" },
  float_block = { type = "PSYCHIC", how = "gap", fx = "psy", w = 30, d = 30 },
  glyph       = { type = "PSYCHIC", how = "power", fx = "psy" },
  ghost_path  = { type = "GHOST", how = "gap", fx = "ghost", w = 28, d = 56 },
  sand_drift  = { type = "FLYING", how = "block", fx = "gust", w = 50, d = 20, h = 14 },
  rope_line   = { type = "FLYING", how = "gap", fx = "gust", w = 26, d = 56 },
  heavy_crate = { type = "FIGHTING", how = "block", fx = "impact", w = 30, d = 24, h = 26 },
  metal_plate = { type = "STEEL", how = "gap", fx = "metal", w = 30, d = 44 },
  rusted_lock = { type = "POISON", how = "block", fx = "acid", w = 40, d = 8, h = 28 },
  silk_bridge = { type = "BUG", how = "gap", fx = "silk", w = 26, d = 56 },
  shadow_door = { type = "DARK", how = "block", fx = "shadow", w = 36, d = 10, h = 34 },
  dragon_seal = { type = "DRAGON", how = "block", fx = "dragon", w = 44, d = 12, h = 40 },
  whirl       = { type = "WATER", how = "block", fx = "water", w = 44, d = 30, h = 92 }, -- deep1: an underwater whirlpool (drawn by deepsea/DeepSea; WHIRLPOOL or a WATER type calms it)
}
M.REACH = 15

local sin, cos, rad, sqrt = math.sin, math.cos, math.rad, math.sqrt
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ tp14: %s", s) end) end

-- ---- pure helpers (tested) -----------------------------------------------------------------------------------
function M.thing(def) return M.THINGS[def and def.thing or ""] end
-- the types a puzzle asks for: a list of type ids
function M.needs(def)
  local th = M.thing(def)
  local n = def.need or (th and th.type) or "NORMAL"
  if type(n) ~= "table" then n = { n } end
  local out = {}
  for _, t in ipairs(n) do
    local id = type(t) == "number" and t or M.TYPES[tostring(t):upper()]
    if id then out[#out + 1] = id end
  end
  return out
end
function M.typeName(id) return M.TYPE_NAME[id] or "???" end
-- the default solved flag of a room's puzzle
function M.flagOf(def, roomName)
  if def.flag then return def.flag end
  local r = tostring(roomName or "room"):gsub("[^%w_]", "_")
  if not r:match("^[%a_]") then r = "r" .. r end
  return ("tp.%s_%s"):format(r, tostring(def.id))
end
-- the footprint (axis box) of a puzzle: { x0, z0, x1, z1 }
function M.box(def)
  local th = M.thing(def) or {}
  local x, z = def.x or 0, def.z or 0
  if th.how == "power" or th.how == "ramp" then local r = def.r or 9; return { x - r, z - r, x + r, z + r } end
  local hw, hd = (def.w or th.w or 40) / 2, (def.d or th.d or 12) / 2
  local q = math.floor(((def.f or 0) % 360 + 45) / 90) % 2
  if q == 1 then hw, hd = hd, hw end
  return { x - hw, z - hd, x + hw, z + hd }
end
-- is a member eligible? types = { t1, t2 } of its species; moveTypes = the types of its known moves (or nil)
function M.eligible(def, member, types, moveTypes)
  if not member or (member.hp or 1) <= 0 then return false, "fainted" end
  local want = M.needs(def)
  local typeOk = false
  for _, t in ipairs(want) do if types and (types[1] == t or types[2] == t) then typeOk = true end end
  if not typeOk then return false, "type" end
  if def.move then
    local ok = false
    for _, mt in ipairs(moveTypes or {}) do for _, t in ipairs(want) do if mt == t then ok = true end end end
    if not ok then return false, "move" end
  end
  return true
end

-- ---- the party / data (field side) ---------------------------------------------------------------------------
local function battleData(f)
  local ok, d = pcall(function() return require("src.colosseum.battle.BattleApp").data(f) end)
  return ok and d or nil
end
function M.speciesTypes(f, sp)
  local d = battleData(f)
  local row = d and d.summary and d.summary.species and d.summary.species[sp]
  return row and row.t or nil
end
local function moveTypes(f, member)
  local d = battleData(f)
  local mv = d and d.battle and d.battle.moves
  local out = {}
  for _, x in ipairs(member.moves or {}) do
    local id = type(x) == "table" and (x.id or x[1]) or x
    local row = mv and mv[id]
    if row and row.type then out[#out + 1] = row.type end
  end
  return out
end
local function party(f)
  local shop = f and f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end
-- the eligible party members: list of { member, index }; why = the most telling refusal
function M.candidates(f, def, list)
  local out, why = {}, nil
  for i, m in ipairs(list or party(f)) do
    local types = M.speciesTypes(f, m.species)
    local ok, w = M.eligible(def, m, types, def.move and moveTypes(f, m) or nil)
    if def.knows and not m.egg and (m.hp or 1) > 0 then local okK, kn = pcall(require("src.colosseum.plus.hm.HmCore").knows, m, def.knows); if okK and kn then ok = true end end -- deep1: a POKeMON that knows the very move (WHIRLPOOL) will do, whatever its type
    if ok then out[#out + 1] = { member = m, index = i } elseif w == "fainted" or (w == "move" and why ~= "fainted") then
      -- (a fainted member of the right type says so; else the move rule)
      local t2 = types and M.eligible({ need = def.need, thing = def.thing }, { hp = 1 }, types)
      if t2 then why = w end
    end
  end
  return out, why
end
function M.loanMember(f, def)
  local want = M.needs(def)[1]
  local sp = M.LOAN[M.typeName(want)] or M.LOAN.NORMAL
  local name
  pcall(function() name = require("src.colosseum.field.Evo30").speciesName(f, sp) end)
  return { species = sp, pid = 0, name = (name and tostring(name)) or ("#" .. sp), hp = 1, loan = true }
end

-- ---- models (original geometry, registered into HmModels' kinds) ----------------------------------------------
M.PAL = {
  ice = { 186, 222, 238 }, iceHi = { 236, 248, 255 }, iceDark = { 120, 170, 200 },
  thorn = { 92, 70, 52 }, thornDark = { 64, 48, 36 }, leaf = { 96, 128, 64 }, leafHi = { 140, 170, 84 }, ash = { 70, 64, 60 },
  iron = { 84, 88, 96 }, ironDark = { 52, 54, 60 }, flame = { 255, 150, 48 }, flameHi = { 255, 224, 120 }, coal = { 58, 40, 34 },
  stone = { 176, 156, 128 }, stoneDark = { 120, 104, 86 }, water = { 70, 150, 176 }, sand = { 214, 182, 132 }, sandDark = { 176, 142, 98 },
  rock = { 150, 120, 98 }, rockDark = { 104, 82, 68 }, glow = { 255, 236, 150 }, psy = { 232, 120, 200 }, psyDark = { 150, 70, 140 },
  ghost = { 150, 120, 210 }, ghostDark = { 90, 70, 140 }, rope = { 196, 160, 104 }, wood = { 138, 104, 70 }, woodDark = { 96, 70, 48 },
  steel = { 168, 176, 186 }, rust = { 160, 82, 44 }, rustDark = { 110, 56, 32 }, acid = { 130, 200, 90 }, silk = { 238, 236, 226 },
  shadow = { 40, 34, 52 }, shadowGlyph = { 150, 90, 220 }, dragon = { 128, 120, 110 }, dragonGlyph = { 90, 200, 190 }, pit = { 22, 18, 16 },
  lava = { 230, 96, 30 }, spark = { 255, 236, 90 }, panel = { 96, 108, 96 },
}
local P = M.PAL
local box, prism = Models.box, Models.prism

-- a gap's own surface (pit / water / lava) over a w x d footprint, with rims
local function gapFloor(B, w, d, kind)
  if kind == "deck" then return end -- (a chasm between raised floors: the room's own depth shows)
  local c = (kind == "water" and P.water) or (kind == "lava" and P.lava) or P.pit
  box(B, 0, 0, -0.6, 0.25, w / 2, d / 2, c, 0, false)
  box(B, -w / 2 - 1, 0, 0, 1.2, 1, d / 2, P.stoneDark)
  box(B, w / 2 + 1, 0, 0, 1.2, 1, d / 2, P.stoneDark)
end
local function arg3(a, w, d, h) if type(a) == "table" then return a[1] or w, a[2] or d, a[3] or h, a end return w, d, h, {} end

-- FIRE: an ice wall (a faceted slab of blue-white ice with frost highlights) / its meltwater
K.tp_ice_wall = function(B, a)
  local w, d, h = arg3(a, 48, 12, 30)
  local n = math.max(3, math.floor(w / 10))
  for i = 1, n do
    local x = -w / 2 + (i - 0.5) * w / n
    local hh = h * (0.78 + 0.22 * sin(i * 2.1))
    box(B, x, (i % 2) * 1.2 - 0.6, 0, hh, w / n / 2 + 0.6, d / 2, (i % 3 == 0) and P.iceDark or P.ice, 0.05 * (i % 2 == 0 and 1 or -1))
    box(B, x - 1, d / 2 + 0.2, hh * 0.3, hh * 0.9, 0.6, 0.4, P.iceHi, 0, false)
  end
end
K.tp_ice_wall_done = function(B, a)
  local w, d = arg3(a, 48, 12, 30)
  box(B, 0, 0, 0, 0.4, w / 2 + 2, d / 2 + 4, P.water, 0, false)
  for i = 1, 4 do prism(B, -w / 3 + i * w / 6, (i % 2) * 3 - 1.5, 0, 1.6, 2.4, 1.2, P.iceHi, 6) end
end
-- FIRE: brambles (a thorny tangle) / an ash patch
K.tp_brambles = function(B, a)
  local w, d, h = arg3(a, 44, 14, 20)
  for i = 1, 9 do
    local x, z = -w / 2 + (i - 0.5) * w / 9, sin(i * 1.7) * d * 0.3
    prism(B, x, z, 0, h * (0.6 + 0.4 * ((i * 7) % 5) / 4), 5.5, 1.5, (i % 2 == 0) and P.thorn or P.thornDark, 5, i)
    prism(B, x + 2, z - 1, h * 0.35, h * 0.7, 3.5, 2.2, P.leaf, 5, i * 0.7)
  end
end
K.tp_brambles_done = function(B, a)
  local w, d = arg3(a, 44, 14, 20)
  box(B, 0, 0, 0, 0.35, w / 2, d / 2 + 2, P.ash, 0, false)
  for i = 1, 5 do prism(B, -w / 2 + i * w / 6, 0, 0, 2.2, 1.6, 0.6, P.coal, 5) end
end
-- FIRE: a snow pile (a heap that stops a slide) / melted to slush
K.tp_snow_pile = function(B, a)
  local w, d, h = arg3(a, 26, 26, 18)
  Models.blob(B, 0, 0, 0, w / 2, 5, 9, function(i) return i < 2 and P.iceHi or { 222, 234, 244 } end, (h * 2) / w, 0.12)
end
K.tp_snow_pile_done = function(B, a)
  local w, d = arg3(a, 26, 26, 18)
  box(B, 0, 0, 0, 0.35, w / 2, d / 2, P.water, 0, false)
  for i = 1, 3 do prism(B, (i - 2) * w / 4, sin(i) * 3, 0, 1.4, 2.4, 1, P.iceHi, 6) end
end
-- FIRE: a brazier (cold / lit)
local function brazier(B, lit)
  prism(B, 0, 0, 0, 3, 6, 5, P.ironDark, 8)
  prism(B, 0, 0, 3, 16, 2, 2, P.iron, 6)
  prism(B, 0, 0, 16, 20, 4, 8, P.iron, 8)
  if lit then
    prism(B, 0, 0, 19, 27, 6, 1.5, P.flame, 7)
    prism(B, 0, 0, 19, 24, 3.5, 1, P.flameHi, 7, 0.3)
  else prism(B, 0, 0, 19, 20.5, 6.5, 6, P.coal, 8) end
end
K.tp_brazier = function(B) brazier(B, false) end
K.tp_brazier_done = function(B) brazier(B, true) end
-- WATER: a wall of fire over an iron grate / the grate cooled, steaming
local function grate(B, w, d) box(B, 0, 0, 0, 1.4, w / 2, d / 2, P.ironDark); for i = -2, 2 do box(B, i * w / 6, 0, 1.4, 1.8, 0.7, d / 2, P.iron, 0, false) end end
K.tp_fire_wall = function(B, a)
  local w, d, h = arg3(a, 44, 10, 24)
  grate(B, w, d)
  for i = 1, 7 do
    local x = -w / 2 + (i - 0.5) * w / 7
    prism(B, x, 0, 1.4, h * (0.7 + 0.3 * sin(i * 1.3)), 4.6, 0.6, P.flame, 6, i)
    prism(B, x, 0.6, 1.4, h * 0.5, 3, 0.5, P.flameHi, 6, i + 0.5)
  end
end
K.tp_fire_wall_done = function(B, a) local w, d = arg3(a, 44, 10, 24); grate(B, w, d) end
-- WATER: a stone basin (dry / filled)
local function basin(B, full)
  prism(B, 0, 0, 0, 8, 12, 12, P.stone, 10)
  prism(B, 0, 0, 7.8, 8.6, 12.6, 12.6, P.stoneDark, 10)
  prism(B, 0, 0, full and 7.6 or 2, full and 8.2 or 2.4, 10.4, 10.4, full and P.water or P.sandDark, 10)
end
K.tp_basin = function(B) basin(B, false) end
K.tp_basin_done = function(B) basin(B, true) end
-- ELECTRIC: a generator (dead / humming: lamps lit, coils glowing)
local function generator(B, on)
  box(B, 0, 0, 0, 2, 13, 9, P.ironDark)
  box(B, 0, 0, 2, 18, 11, 7, P.panel)
  for i = -1, 1 do prism(B, i * 7, -7.5, 5, 15, 2.6, 2.6, on and P.spark or P.iron, 8) end
  box(B, 0, 7.4, 12, 16, 7, 0.4, P.ironDark, 0, false)
  for i = -1, 1 do box(B, i * 4, 7.7, 13, 15, 1.2, 0.3, on and { 90, 230, 110 } or { 170, 50, 40 }, 0, false) end
  box(B, 0, 0, 18, 20, 12, 8, P.iron)
end
K.tp_generator = function(B) generator(B, false) end
K.tp_generator_done = function(B) generator(B, true) end
-- GRASS: a seed bed at the gap's edge / a VINE BRIDGE over the gap
K.tp_vine_bridge = function(B, a)
  local w, d = arg3(a, 30, 48)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  prism(B, 0, -d / 2 - 6, 0, 3, 6, 5.5, P.woodDark, 8)
  prism(B, 0, -d / 2 - 6, 3, 4, 5, 5, P.sandDark, 8)
  prism(B, 0, -d / 2 - 6, 4, 7, 1, 0.4, P.leafHi, 5)
end
K.tp_vine_bridge_done = function(B, a)
  local w, d = arg3(a, 30, 48)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  local n = math.max(4, math.floor(d / 5))
  for i = 0, n - 1 do
    local z = -d / 2 + (i + 0.5) * d / n
    box(B, 0, z, 0.6, 1.8, w / 2 - 2, d / n / 2 - 0.4, (i % 2 == 0) and P.leaf or P.leafHi, 0.08 * sin(i * 1.9))
  end
  for s = -1, 1, 2 do box(B, s * (w / 2 - 1), 0, 1.8, 8, 0.8, d / 2, P.leaf) end
end
-- GRASS: a vine ladder up a level's face (a ramp of the def's own size, in local coordinates)
local function rampGeom(a) return a[1] or -10, a[2] or -20, a[3] or 10, a[4] or 20, a[5] or 0, a[6] or 30, a[7] == 1 end
K.tp_vine_ladder = function(B, a) prism(B, 0, 0, 0, 3, 6, 5.5, P.woodDark, 8); prism(B, 0, 0, 3, 6, 1, 0.4, P.leafHi, 5) end
K.tp_vine_ladder_done = function(B, a)
  local x0, z0, x1, z1, h0, h1, ax = rampGeom(a or {})
  local n = 7
  for k = 0, n - 1 do
    local t0, t1 = k / n, (k + 1) / n
    local hk = h0 + (h1 - h0) * (k + 0.5) / n
    local bx0, bz0, bx1, bz1 = x0, z0, x1, z1
    if ax then bx0, bx1 = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1 else bz0, bz1 = z0 + (z1 - z0) * t0, z0 + (z1 - z0) * t1 end
    box(B, (bx0 + bx1) / 2, (bz0 + bz1) / 2, math.max(0, hk - 2.5), hk, (bx1 - bx0) / 2, (bz1 - bz0) / 2, (k % 2 == 0) and P.leaf or P.leafHi)
  end
end
-- ICE: water in the gap / an ICE walkway frozen over it
K.tp_ice_walk = function(B, a) local w, d = arg3(a, 32, 52); gapFloor(B, w, d, "water") end
K.tp_ice_walk_done = function(B, a)
  local w, d = arg3(a, 32, 52)
  gapFloor(B, w + 6, d, "water")
  box(B, 0, 0, 0, 0.9, w / 2, d / 2, P.ice, 0, false)
  for i = 1, 5 do box(B, (i - 3) * w / 6, (i % 2) * 6 - 3, 0.9, 1.0, 0.7, d * 0.3, P.iceHi, 0.3, false) end
end
-- GROUND: a sand mound / a dug hollow
K.tp_sand_mound = function(B, a)
  local w, d, h = arg3(a, 36, 26, 16)
  Models.blob(B, 0, 0, 0, w / 2, 5, 9, function(i) return i < 2 and P.sand or P.sandDark end, (h * 2) / w, 0.08)
end
K.tp_sand_mound_done = function(B, a)
  local w = arg3(a, 36, 26, 16)
  for i = 0, 9 do local an = i / 10 * 2 * math.pi; prism(B, sin(an) * w * 0.4, cos(an) * w * 0.3, 0, 3, 4, 2, P.sand, 6) end
  box(B, 0, 0, 0, 0.3, w * 0.3, w * 0.2, P.sandDark, 0, false)
end
-- ROCK: a collapsed ceiling (a fallen beam over rubble) / the beam PROPPED on a stone pillar, the way open
K.tp_rubble = function(B, a)
  local w, d, h = arg3(a, 44, 16, 30)
  for i = 1, 8 do prism(B, -w / 2 + (i - 0.5) * w / 8, sin(i * 2.3) * d * 0.3, 0, h * (0.35 + 0.25 * ((i * 5) % 3)), 6, 2.5, (i % 2 == 0) and P.rock or P.rockDark, 6, i) end
  box(B, 0, 0, h * 0.55, h * 0.75, w / 2 + 4, 3, P.wood, 0.28)
end
K.tp_rubble_done = function(B, a)
  local w, d, h = arg3(a, 44, 16, 30)
  prism(B, -w / 2 - 2, 0, 0, h, 5, 4.5, P.stone, 7)
  prism(B, w / 2 + 2, 0, 0, h * 0.4, 6, 3, P.rockDark, 6)
  box(B, 0, 0, h, h + 4, w / 2 + 6, 3, P.wood)
end
-- ROCK: loose stones at a face / stone STEPS built up it
K.tp_rock_step = function(B) for i = 1, 4 do prism(B, (i - 2.5) * 5, sin(i) * 3, 0, 4 + i, 4, 2, P.rock, 6, i) end end
K.tp_rock_step_done = function(B, a)
  local x0, z0, x1, z1, h0, h1, ax = rampGeom(a or {})
  local n = 6
  for k = 0, n - 1 do
    local t0, t1 = k / n, (k + 1) / n
    local hk = h0 + (h1 - h0) * (k + 1) / n
    local bx0, bz0, bx1, bz1 = x0, z0, x1, z1
    if ax then bx0, bx1 = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1 else bz0, bz1 = z0 + (z1 - z0) * t0, z0 + (z1 - z0) * t1 end
    box(B, (bx0 + bx1) / 2, (bz0 + bz1) / 2, 0, hk, (bx1 - bx0) / 2, (bz1 - bz0) / 2, (k % 2 == 0) and P.stone or P.stoneDark)
  end
end
-- PSYCHIC: a carved block beside the gap (glyph faint) / the block set into the gap
K.tp_float_block = function(B, a)
  local w, d = arg3(a, 30, 30)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  box(B, -w / 2 - 14, 0, 0, 12, 10, 10, P.stone)
  box(B, -w / 2 - 14, 10.2, 3, 9, 4, 0.3, P.psyDark, 0, false)
end
K.tp_float_block_done = function(B, a)
  local w, d = arg3(a, 30, 30)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  box(B, 0, 0, -0.6, 0.9, w / 2 - 0.5, d / 2 - 0.5, P.stone)
  box(B, 0, 0, 0.9, 1.0, w / 4, d / 4, P.psy, 0, false)
end
-- PSYCHIC: a sealed glyph stone / the glyph awake (glowing)
local function glyph(B, on)
  box(B, 0, 0, 0, 26, 9, 4, P.stoneDark)
  box(B, 0, 0, 26, 28, 10, 5, P.stone)
  local c = on and P.psy or P.psyDark
  box(B, 0, 4.2, 8, 20, 1, 0.3, c, 0, false); box(B, 0, 4.2, 14, 15.5, 6, 0.3, c, 0, false)
  box(B, 0, 4.2, 9, 10.5, 4, 0.3, c, 0.7, false)
end
K.tp_glyph = function(B) glyph(B, false) end
K.tp_glyph_done = function(B) glyph(B, true) end
-- GHOST: a dark gap with a faint trace / a ghostly path of stones over it
K.tp_ghost_path = function(B, a)
  local w, d = arg3(a, 28, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  for i = 1, 3 do box(B, 0, -d / 2 + i * d / 4, 0.3, 0.45, 3, 3, P.ghostDark, 0.5, false) end
end
K.tp_ghost_path_done = function(B, a)
  local w, d = arg3(a, 28, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  local n = math.max(4, math.floor(d / 9))
  for i = 0, n - 1 do box(B, sin(i * 1.3) * 2, -d / 2 + (i + 0.5) * d / n, -0.4, 1.0, w / 2 - 2, d / n / 2 - 0.8, (i % 2 == 0) and P.ghost or P.ghostDark, 0.1 * sin(i)) end
end
-- FLYING: a sand drift heaped across the way / blown flat
K.tp_sand_drift = function(B, a)
  local w, d, h = arg3(a, 50, 20, 14)
  for i = 1, 6 do Models.blob(B, -w / 2 + (i - 0.5) * w / 6, 0, sin(i * 1.1) * 2, w / 9, 3, 7, function(r) return r < 2 and P.sand or P.sandDark end, h / (w / 9), 0.1) end
end
K.tp_sand_drift_done = function(B, a)
  local w, d = arg3(a, 50, 20, 14)
  box(B, 0, 0, 0, 0.6, w / 2, d / 2, P.sand, 0, false)
end
-- FLYING: a coiled rope on a post at the edge / a rope bridge over the gap
local function post(B, x, z, h) prism(B, x, z, 0, h, 1.6, 1.4, P.wood, 6) end
K.tp_rope_line = function(B, a)
  local w, d = arg3(a, 26, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  post(B, -w / 2 + 2, -d / 2 - 3, 14); post(B, w / 2 - 2, -d / 2 - 3, 14)
  prism(B, 0, -d / 2 - 6, 0, 4, 5, 5, P.rope, 10)
  post(B, -w / 2 + 2, d / 2 + 3, 14); post(B, w / 2 - 2, d / 2 + 3, 14)
end
K.tp_rope_line_done = function(B, a)
  local w, d = arg3(a, 26, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  for s = -1, 1, 2 do post(B, s * (w / 2 - 2), -d / 2 - 3, 14); post(B, s * (w / 2 - 2), d / 2 + 3, 14); box(B, s * (w / 2 - 2), 0, 12, 12.8, 0.4, d / 2 + 3, P.rope, 0, false) end
  local n = math.max(5, math.floor(d / 5))
  for i = 0, n - 1 do box(B, 0, -d / 2 + (i + 0.5) * d / n, 0.4, 1.4 - 0.5 * sin(i / (n - 1) * math.pi), w / 2 - 2, d / n / 2 - 0.5, P.wood) end
end
-- FIGHTING: a heavy banded crate / smashed planks
K.tp_heavy_crate = function(B, a)
  local w, d, h = arg3(a, 30, 24, 26)
  box(B, 0, 0, 0, h, w / 2, d / 2, P.wood)
  for _, y in ipairs({ 3, h - 4 }) do box(B, 0, 0, y, y + 2, w / 2 + 0.4, d / 2 + 0.4, P.ironDark) end
  box(B, 0, d / 2 + 0.3, h * 0.3, h * 0.7, 1, 0.3, P.ironDark, 0, false)
end
K.tp_heavy_crate_done = function(B, a)
  local w, d = arg3(a, 30, 24, 26)
  for i = 1, 7 do box(B, sin(i * 2.7) * w * 0.4, cos(i * 1.9) * d * 0.4, 0, 1.6, 7, 1.6, (i % 2 == 0) and P.wood or P.woodDark, i * 0.9) end
end
-- STEEL: a steel plate lying beside the gap / pulled across it
K.tp_metal_plate = function(B, a)
  local w, d = arg3(a, 30, 44)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  box(B, w / 2 + 14, 0, 0, 1.6, 9, d / 2 - 2, P.steel, 0)
  for i = -1, 1 do box(B, w / 2 + 14, i * d / 4, 1.6, 2.0, 8, 0.6, P.iron, 0, false) end
end
K.tp_metal_plate_done = function(B, a)
  local w, d = arg3(a, 30, 44)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  box(B, 0, 0, 0, 1.4, w / 2 + 2, d / 2 + 4, P.steel)
  for i = -2, 2 do box(B, 0, i * d / 5, 1.4, 1.8, w / 2, 0.6, P.iron, 0, false) end
end
-- POISON: a barred gate shut by a huge rusted lock / the bars corroded away
local function bars(B, w, h, n)
  for i = 0, n do box(B, -w / 2 + i * w / n, 0, 0, h, 0.9, 0.9, P.rustDark) end
  box(B, 0, 0, h - 2, h, w / 2, 1.2, P.rust); box(B, 0, 0, 2, 4, w / 2, 1.2, P.rust)
end
K.tp_rusted_lock = function(B, a)
  local w, d, h = arg3(a, 40, 8, 28)
  bars(B, w, h, 8)
  box(B, 0, 2, h * 0.4, h * 0.62, 4, 2, P.rust)
  prism(B, 0, 2, h * 0.62, h * 0.72, 3, 3, P.rustDark, 8)
end
K.tp_rusted_lock_done = function(B, a)
  local w = arg3(a, 40, 8, 28)
  for i = 0, 8 do box(B, -w / 2 + i * w / 8, 0, 0, 3 + (i % 3), 0.9, 0.9, P.rustDark) end
  box(B, 0, 4, 0, 0.5, 8, 4, P.acid, 0, false)
end
-- BUG: silk anchors at the edge / a woven SILK bridge
K.tp_silk_bridge = function(B, a)
  local w, d = arg3(a, 26, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  for s = -1, 1, 2 do prism(B, s * (w / 2 - 2), -d / 2 - 3, 0, 6, 2, 1.2, P.stoneDark, 6) end
end
K.tp_silk_bridge_done = function(B, a)
  local w, d = arg3(a, 26, 56)
  gapFloor(B, w, d, a and (a.gap or a[4]) or nil)
  for i = -3, 3 do box(B, i * (w / 7), 0, 0.6, 0.9, 0.35, d / 2 + 3, P.silk, 0, false) end
  local n = math.max(6, math.floor(d / 4))
  for i = 0, n do box(B, 0, -d / 2 + i * d / n, 0.5, 0.8, w / 2 - 1, 0.35, P.silk, 0, false) end
  for s = -1, 1, 2 do box(B, s * (w / 2 - 1), 0, 6, 6.4, 0.3, d / 2 + 3, P.silk, 0, false) end
end
-- DARK: a shadow-locked door (black stone, a violet sigil) / open (the stone sunk to a sill)
K.tp_shadow_door = function(B, a)
  local w, d, h = arg3(a, 36, 10, 34)
  box(B, 0, 0, 0, h, w / 2, d / 2, P.shadow)
  box(B, 0, d / 2 + 0.2, h * 0.3, h * 0.75, 1.2, 0.3, P.shadowGlyph, 0, false)
  box(B, 0, d / 2 + 0.2, h * 0.52, h * 0.56, w * 0.3, 0.3, P.shadowGlyph, 0, false)
  for s = -1, 1, 2 do box(B, s * (w / 2 + 3), 0, 0, h + 4, 3, d / 2 + 1, P.stoneDark) end
  box(B, 0, 0, h, h + 4, w / 2 + 6, d / 2 + 1, P.stoneDark)
end
K.tp_shadow_door_done = function(B, a)
  local w, d, h = arg3(a, 36, 10, 34)
  box(B, 0, 0, 0, 1, w / 2, d / 2, P.shadow, 0, false)
  for s = -1, 1, 2 do box(B, s * (w / 2 + 3), 0, 0, h + 4, 3, d / 2 + 1, P.stoneDark) end
  box(B, 0, 0, h, h + 4, w / 2 + 6, d / 2 + 1, P.stoneDark)
end
-- DRAGON: a seal gate carved with a coiled dragon / the gate risen into its lintel (a gap under it)
local function sealFrame(B, w, d, h)
  for s = -1, 1, 2 do prism(B, s * (w / 2 + 4), 0, 0, h + 6, 5, 4.5, P.stoneDark, 8) end
  box(B, 0, 0, h, h + 7, w / 2 + 8, d / 2 + 1, P.stone)
end
K.tp_dragon_seal = function(B, a)
  local w, d, h = arg3(a, 44, 12, 40)
  sealFrame(B, w, d, h)
  box(B, 0, 0, 0, h, w / 2, d / 2, P.dragon)
  for i = 0, 5 do local an = i / 6 * math.pi * 1.6; box(B, sin(an) * w * 0.22, d / 2 + 0.2, h * 0.5 + cos(an) * h * 0.25, h * 0.5 + cos(an) * h * 0.25 + 2.5, 2.4, 0.3, P.dragonGlyph, an, false) end
end
K.tp_dragon_seal_done = function(B, a) local w, d, h = arg3(a, 44, 12, 40); sealFrame(B, w, d, h) end
-- deep1: an underwater whirlpool: the scoured ring of sand under it (the funnel itself: deepsea/DeepSea) / the ring lying still
K.tp_whirl = function(B, a) local n = 16; for i = 0, n - 1 do local an = i / n * 2 * math.pi; box(B, sin(an) * 13, cos(an) * 13, 0, 1.4 + (i % 3) * 0.5, 3.2, 2.2, i % 2 == 0 and P.sand or P.sandDark, an) end end
K.tp_whirl_done = function(B, a) local n = 12; for i = 0, n - 1 do local an = i / n * 2 * math.pi; box(B, sin(an) * 14, cos(an) * 14, 0, 0.7 + (i % 3) * 0.3, 3.0, 2.4, P.sand, an) end end

function M.modelKind(o)
  if o.kind ~= "type" then return nil end
  local th = M.thing(o.def)
  if not th then return "sign" end
  return "tp_" .. o.def.thing .. (o.solved and "_done" or "")
end
-- the model's size arguments: { w, d, h, gap } for gaps / blocks; ramp things: the ramp in LOCAL coordinates
function M.actorArg(o)
  if o.kind ~= "type" then return nil end
  local d, th = o.def, M.thing(o.def) or {}
  if th.how == "ramp" and d.ramp then
    local r = d.ramp
    return { r[1] - d.x, r[2] - d.z, r[3] - d.x, r[4] - d.z, (r[5] or 0) - (d.y or 0), (r[6] or 30) - (d.y or 0), r.axis == "x" and 1 or 0 }
  end
  local a = { d.w or th.w or 40, d.d or th.d or 12, d.h or th.h or 24 }
  if th.how == "gap" then a[4] = d.deck and "deck" or d.gap or th.gap or "pit" end -- (in the array: HmModels keys its cache by it)
  return a
end
-- a ramp thing's actor stands unturned (its geometry is in room axes)
function M.actorYaw(o)
  local th = M.thing(o.def) or {}
  if th.how == "ramp" then return 0 end
  return nil
end

-- ---- state on the obstacle list (HmObstacles.build -> Puzzle14.build) --------------------------------------------
local function setColl(st, o)
  if not st.coll then return end
  local th = M.thing(o.def) or {}
  local blocks = not o.solved and (th.how == "block" or th.how == "gap")
  if th.how == "gap" and o.def.deck then blocks = false end -- (a chasm between raised floors: its edges hold Wes already)
  st.coll:setDyn("tp14_" .. o.id, blocks and M.box(o.def) or nil)
  -- a DECK gap: once solved, its walkway is a level at the puzzle's height (rope / vine / silk bridges over a chasm)
  if th.how == "gap" and o.def.deck and st.coll.levels then
    local have
    for i, q in ipairs(st.coll.levels) do if q.tp14 == o.id then have = i end end
    if o.solved and not have then
      local b = M.box(o.def)
      st.coll.levels[#st.coll.levels + 1] = { b[1], b[2], b[3], b[4], o.def.y or 0, tp14 = o.id }
    elseif not o.solved and have then table.remove(st.coll.levels, have) end
  end
  -- a solved RAMP thing joins the collision's ramps (assembled rooms)
  if th.how == "ramp" and o.def.ramp and st.coll.ramps then
    local r = o.def.ramp
    local have
    for i, q in ipairs(st.coll.ramps) do if q.tp14 == o.id then have = i end end
    if o.solved and not have then
      st.coll.ramps[#st.coll.ramps + 1] = { r[1], r[2], r[3], r[4], r[5] or 0, r[6] or 30, axis = r.axis or "z", tp14 = o.id }
    elseif not o.solved and have then table.remove(st.coll.ramps, have) end
  end
end
M.setColl = setColl

function M.build(st, session, f)
  for _, o in ipairs(st.list) do
    if o.kind == "type" then
      M.stats.built = M.stats.built + 1
      o.flagKey = M.flagOf(o.def, f.rec and f.rec.name)
      local ok, v = pcall(session.store.flag, session.store, o.flagKey)
      o.solved = ok and v or false
      o.p14box = M.box(o.def)
      if o.actor then o.actor.radius = require("src.colosseum.plus.puzzle.GymMech14").NO_PUSH(f) end -- (its collider is ours; a solved bridge is walked over)
      if o.solved then
        local Obst = require("src.colosseum.plus.hm.HmObstacles")
        Obst.refreshModel(st, o)
        M.applySolved(st, o, true)
      end
      setColl(st, o)
    end
  end
  st.tp14coll = st.coll
end

-- what a solved puzzle moves: its gate (`opens`), its act lists (HmObstacles.act + GymMech14), lamps
function M.applySolved(st, o, quiet)
  local d = o.def
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  if d.opens then
    local g = st.byId[d.opens]
    if g and g.kind == "gate" then g.bySwitch = true; Obst.setGate(st, g, true); if quiet and g.actor then g.actor.y = g.y - 24; g.actor.hidden = true end end
  end
  if d.act then
    pcall(Obst.act, st, d.act, true, true) -- (its "-- plus14" line runs GymMech14's lists too)
  end
end

function M.update(session, f, st, dt)
  -- a new collision object (the room re-entered after a battle): our colliders again
  if st.tp14coll ~= st.coll then
    st.tp14coll = st.coll
    for _, o in ipairs(st.list) do if o.kind == "type" then setColl(st, o) end end
  end
  -- the effect emitter while a helper is out
  local fx = M.fx
  if fx then
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    local a = Anim.cur
    if a ~= fx.anim then M.fx = nil
    elseif a.t >= Anim.HIT_AT and a.t <= Anim.DURATION then
      fx.acc = (fx.acc or 0) + dt
      local burst = not fx.burst
      fx.burst = true
      while fx.acc > 0.05 or burst do
        if not burst then fx.acc = fx.acc - 0.05 end
        M.emit(a, fx, burst)
        burst = false
      end
    end
  end
end

-- ---- the effect (particles into hm/HmAnim's list: the same draw over assembled and disc rooms) ------------------
M.FX = {
  fire = { c = { { 1, 0.55, 0.15 }, { 1, 0.85, 0.35 }, { 0.95, 0.3, 0.1 } }, up = 46, spread = 10, dust = true, s = 4, life = 0.9, n = 5 },
  water = { c = { { 0.45, 0.75, 0.95 }, { 0.8, 0.95, 1 } }, up = 70, spread = 36, grav = true, s = 2.6, life = 1.0, n = 6 },
  spark = { c = { { 1, 0.95, 0.4 }, { 1, 1, 0.85 } }, up = 50, spread = 80, grav = true, s = 2, life = 0.45, n = 7 },
  leaf = { c = { { 0.45, 0.7, 0.3 }, { 0.65, 0.85, 0.35 } }, up = 30, spread = 22, dust = true, s = 3.2, life = 1.1, n = 4, swirl = true },
  frost = { c = { { 0.75, 0.92, 1 }, { 1, 1, 1 } }, up = 14, spread = 40, dust = true, s = 3.4, life = 0.9, n = 5 },
  dirt = { c = { { 0.72, 0.55, 0.36 }, { 0.55, 0.4, 0.26 } }, up = 70, spread = 40, grav = true, s = 3, life = 1.0, n = 5 },
  rock = { c = { { 0.6, 0.5, 0.42 }, { 0.45, 0.36, 0.3 } }, up = 60, spread = 44, grav = true, s = 3.4, life = 1.0, n = 4 },
  psy = { c = { { 0.95, 0.5, 0.85 }, { 1, 0.75, 0.95 } }, up = 4, spread = 50, dust = true, s = 5, life = 0.8, n = 5, ring = true },
  ghost = { c = { { 0.6, 0.45, 0.9 }, { 0.35, 0.25, 0.6 } }, up = 18, spread = 12, dust = true, s = 5.5, life = 1.3, n = 3 },
  gust = { c = { { 0.95, 0.95, 0.92 }, { 0.85, 0.88, 0.9 } }, up = 6, spread = 12, dust = true, s = 4.5, life = 0.8, n = 5, along = 90 },
  impact = { c = { { 0.6, 0.45, 0.3 }, { 1, 1, 0.9 } }, up = 55, spread = 50, grav = true, s = 3, life = 0.8, n = 5 },
  metal = { c = { { 0.85, 0.88, 0.95 }, { 1, 0.95, 0.7 } }, up = 40, spread = 70, grav = true, s = 1.8, life = 0.5, n = 6 },
  acid = { c = { { 0.65, 0.85, 0.35 }, { 0.6, 0.35, 0.75 } }, up = 20, spread = 14, dust = true, s = 3.6, life = 1.2, n = 4 },
  silk = { c = { { 1, 1, 0.97 }, { 0.92, 0.92, 0.88 } }, up = 3, spread = 6, dust = true, s = 2.2, life = 1.0, n = 6, along = 70 },
  shadow = { c = { { 0.2, 0.15, 0.3 }, { 0.42, 0.25, 0.6 } }, up = 12, spread = 24, dust = true, s = 6, life = 1.2, n = 4 },
  dragon = { c = { { 0.5, 0.35, 0.95 }, { 0.35, 0.85, 0.8 } }, up = 34, spread = 20, dust = true, s = 4.5, life = 1.0, n = 5, swirl = true },
}
local seed = 0
local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
function M.emit(a, fx, burst)
  local spec = M.FX[fx.kind] or M.FX.rock
  local at = a.at or { 0, 0, 0 }
  local n = burst and spec.n * 4 or spec.n
  local fr = rad(fx.f or 0)
  for i = 1, n do
    local an = rnd() * 2 * math.pi
    local sp = spec.spread * (0.4 + rnd() * 0.6)
    local vx, vz = cos(an) * sp, sin(an) * sp
    if spec.along then vx, vz = sin(fr) * spec.along * (0.6 + rnd() * 0.6) + vx * 0.3, cos(fr) * spec.along * (0.6 + rnd() * 0.6) + vz * 0.3 end
    local c = spec.c[1 + math.floor(rnd() * #spec.c)]
    local p = { x = at[1] + (rnd() - 0.5) * (fx.w or 16), y = at[2] + 2 + rnd() * (fx.h or 10), z = at[3] + (rnd() - 0.5) * (fx.w or 16) * 0.5,
      vx = vx, vy = spec.up * (0.5 + rnd()), vz = vz, s = spec.s * (0.7 + rnd() * 0.6), c = c, life = spec.life * (0.7 + rnd() * 0.5), dust = spec.dust or nil }
    p.look = fx.kind -- cpfxp1: its own picture (fx/FieldFx.LOOK: flames, drops, leaves, crystals ...)
    if spec.ring then p.x, p.z, p.y = at[1], at[3], at[2] + 8 end
    if spec.swirl then p.vx, p.vz = p.vx * 0.4 + cos(an + 1.6) * 30, p.vz * 0.4 + sin(an + 1.6) * 30 end
    a.parts[#a.parts + 1] = p
  end
  if #a.parts > 400 then for _ = 1, #a.parts - 400 do table.remove(a.parts, 1) end end
  M.stats.fx = M.stats.fx + 1
end

-- start the helper's turn: model, cry, motion, effect
function M.startFx(f, member, o)
  local Anim = require("src.colosseum.plus.hm.HmAnim")
  local th = M.thing(o.def) or {}
  local want = M.needs(o.def)[1] or 0
  local kind = M.PHYSICAL[want] and "smash" or "flash"
  local at = { o.x, o.y or 0, o.z }
  local a = Anim.start(f, member, at, kind)
  a.hit = true -- (HmAnim's own rock chips / pulse are not ours: the type's effect replaces them)
  a.parts = {}
  local b = M.box(o.def)
  M.fx = { anim = a, kind = th.fx or "rock", f = o.def.f or 0, w = math.min(40, math.max(10, (b[3] - b[1]))), h = (o.def.h or th.h or 14) * 0.6 }
  pcall(function() if member and member.species then require("src.colosseum.field.Evo31").cry(f, member.species) end end)
  return a
end

-- ---- the A press: the + script of one puzzle (PlusScript runner, ns "hm") -------------------------------------------
local function words(content, key, v)
  local s = require("src.colosseum.plus.PlusContent").text(content, "tp", key, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  s = tostring(s or key)
  for k, x in pairs(v or {}) do s = s:gsub("{" .. k .. "}", tostring(x)) end
  return s
end
M.words = words

function M.script(session, f, st, o)
  if o.kind ~= "type" then return nil end
  local content = session.watcher.content
  return function(p)
    local d = o.def
    local th = M.thing(d) or { how = "block", fx = "rock" }
    local want = M.needs(d)
    local tname = M.typeName(want[1])
    if #want > 1 then local n = {}; for _, t in ipairs(want) do n[#n + 1] = M.typeName(t) end; tname = table.concat(n, " or ") end
    local vars = { type = tname }
    -- pitegg2 (player: "party was full, come back when you have space ... wasn't able to be picked up"): what was left in the dug-out
    -- pit waits there: until the flag `left` is set, A on it starts the same script again (it only ever ran once, right after the digging)
    if o.solved and d.solvedScript and d.left and not session.store:flag(d.left) then session._afterScript = d.solvedScript; return end
    if o.solved then p.say(d.doneLook or ("tp." .. d.thing .. "_done"), vars); return end
    p.say(d.look or ("tp." .. d.thing .. "_look"), vars)
    p.say(d.hint or ("tp." .. d.thing .. "_hint"), vars)
    M.stats.asked = M.stats.asked + 1
    local cands, why = M.candidates(f, d)
    local member
    if #cands == 1 then
      if not p.yesno("tp.ask_one", { mon = tostring(cands[1].member.name), type = tname }) then return end
      member = cands[1].member
    elseif #cands > 1 then
      local labels = {}
      for i, c in ipairs(cands) do labels[i] = tostring(c.member.name) end
      labels[#labels + 1] = words(content, "cancel")
      local i = p.choose and p.choose("tp.ask_many", labels, vars) or 1
      if not i or i > #cands then return end
      member = cands[i].member
    else
      M.stats.refused = M.stats.refused + 1
      if why == "fainted" then p.say("tp.none_fainted", vars) elseif why == "move" then p.say("tp.none_move", vars) else p.say("tp.none", vars) end
      if d.lend == false then return end
      -- NO SOFT-LOCK: the ORRE RANGERS' loan POKeMON of the type
      local loan = M.loanMember(f, d)
      if not p.yesno("tp.lend_ask", { mon = loan.name, type = tname }) then return end
      member = loan
      M.stats.loans = M.stats.loans + 1
    end
    local mon = tostring(member.name)
    p.say("tp.used", { mon = mon, type = tname })
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    M.startFx(f, member, o)
    p.wait(Anim.HIT_AT + 0.35)
    M.solve(session, st, o)
    p.wait(math.max(0.1, Anim.DURATION - Anim.HIT_AT - 0.2))
    p.say(d.solvedLine or ("tp." .. d.thing .. "_solved"), { mon = mon, type = tname })
    if member.loan then p.say("tp.lend_back", { mon = mon }) end
    if d.item then p.giveItem(d.item, d.n or 1) end
    if d.solvedScript then session._afterScript = d.solvedScript end -- pitegg1: what the puzzle was for happens at once (PlusBoot starts it when this one has ended)
  end
end

function M.solve(session, st, o)
  if o.solved then return false end
  o.solved = true
  M.stats.solved = M.stats.solved + 1
  pcall(session.store.setFlag, session.store, o.flagKey or M.flagOf(o.def, st.f and st.f.rec and st.f.rec.name), true)
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  Obst.refreshModel(st, o)
  setColl(st, o)
  M.applySolved(st, o, false)
  pcall(function() require("src.colosseum.ColosseumAudio").play(o.def.sound or 0x44, st.f and st.f.cache) end)
  log(("solved %s (%s, %s)"):format(o.id, tostring(o.def.thing), o.flagKey or "-"))
  return true
end

-- the content check of one puzzle (PlusContent's validator adds these errors)
function M.validate(e, err)
  if e.kind ~= "type" then return end
  if not M.THINGS[e.thing or ""] then err("thing", "a type-puzzle thing (" .. table.concat((function() local t = {} for k in pairs(M.THINGS) do t[#t + 1] = k end table.sort(t) return t end)(), ", ") .. ")") end
  if e.need ~= nil then
    local list = type(e.need) == "table" and e.need or { e.need }
    for _, t in ipairs(list) do if not (type(t) == "number" and M.TYPE_NAME[t]) and not M.TYPES[tostring(t):upper()] then err("need", "a type name (FIRE, WATER ...)") end end
  end
  local th = M.THINGS[e.thing or ""]
  if th and th.how == "ramp" and type(e.ramp) ~= "table" then err("ramp", "a ramp thing needs ramp = { x0, z0, x1, z1, h0, h1 }") end
end

return M
