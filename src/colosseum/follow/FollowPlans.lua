-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 1): EACH SPECIES' BODY PLAN - an ORIGINAL table (no disc data): how a species gets
-- about, one letter per national dex number, and which species swim. FollowGait turns the letter into motion on the
-- model's own skeleton (FollowRig finds the legs, spine and tail at run time):
--   b  BIPED     two legs swing, a little waddle (no legs found: a waddle and a bob)
--   q  QUADRUPED four legs in a trot (diagonal pairs); no legs found: a bound (pitch rock + bob)
--   m  MULTI     six / eight legs (bugs, crabs) in alternating sets; a scuttle bob without legs
--   s  SERPENT   the spine and tail undulate sideways, on the ground
--   f  FISH      swims through the air a little over the ground (on land as in water), the body undulates
--   h  HOVER     floats (ghosts, magnets, gas, psychic floaters): a slow bob, a lean into the move
--   w  WINGED    flies (birds, bats, bugs with wings): higher, the idle's wing beat faster on the move
--   l  BLOB      slides / crawls (slimes, larvae, shells, seals on land): squash and stretch
--   j  HOPPER    bounces along (Spoink, Jigglypuff, Shellder)
-- The battle models stand on y = 0 or hover (the census: COLOSSEUM_PLUS.md 32.1); h / w / f keep their hover.

local P = {}

-- national dex 1..386, ten per string
P.CODES = table.concat({
  "qqqbbbbbbl", "lwllwwwwqq", "wwssbbbbqq", "bqqbbbqqjj", "wwbbbmmbwl", -- 1-50
  "lbqbbbbqqj", "bbbbbbbbbh", "hhhhbbqqqb", "hhbbbllllj", "hhhbsbbmmj", -- 51-100
  "jlbbbbbbhh", "qbbbbffffj", "jbbbbbbqfs", "llqqqqhllm", "bwbwwwssbb", -- 101-150
  "hqqqqbbbbb", "jsjwwwmmwf", "fbbjbwbbqb", "bbbbbbhhhb", "jbwbbqqwbh", -- 151-200
  "hlqhhswsbb", "fblbbbbllq", "qmflbhbqqf", "qqhqbbbbbb", "bbqqqbhbww", -- 201-250
  "hbbbbbbqbb", "qqqqllwlwq", "bbbbbwwwwb", "bbmwbbqbbm", "whbbbbbjlq", -- 251-300 (FOLLOW r4: 287 SLAKOTH crawls on four - its idle lies flat)
  "qbbqqbbbqq", "bbbbbllfff", "fqqqjbbqww", "bbwwbshhff", "mmhhllmbfs", -- 301-350
  "hbhbhbqhql", "bhllllffff", "bqqhhmbbbw", "wfbfhb", -- 351-386
})

-- species that SWIM (SURF: they swim behind Wes; DIVE: they swim along under the sea): the water species and the
-- strong swimmers (an original list)
P.SWIM = {}
for _, d in ipairs({ 7, 8, 9, 54, 55, 60, 61, 62, 72, 73, 79, 80, 86, 87, 90, 91, 98, 99, 116, 117, 118, 119, 120, 121,
  129, 130, 131, 134, 138, 139, 140, 141, 147, 148, 158, 159, 160, 170, 171, 183, 184, 186, 194, 195, 199, 211, 222, 223,
  224, 226, 230, 245, 258, 259, 260, 270, 271, 272, 278, 279, 283, 318, 319, 320, 321, 339, 340, 341, 342, 349, 350, 363,
  364, 365, 366, 367, 368, 369, 370, 382, 384 }) do P.SWIM[d] = true end

-- FOLLOW r2: LEGS the skeleton's branches do not give (the audit, COLOSSEUM_PLUS.md 32.9): national dex ->
-- { joints = the model's joint count (another model of the species - its shiny one - is left alone), legs = { { hip, foot } } }
-- (1-based joint numbers of that model's skeleton; an original reading of the rig, no model data)
P.HIPS = {
  -- FOLLOW r3 (the audit's LEGS: a quadruped walks on four, a biped on two)
  [20] = { joints = 81, legs = { { 13, 15 }, { 24, 26 }, { 73, 76 }, { 77, 80 } } },    -- RATICATE: the front pair hang off the root
  [35] = { joints = 71, legs = { { 7, 12 }, { 15, 21 } } },                            -- CLEFAIRY: stubby feet under a round body
  [37] = { joints = 115, legs = { { 39, 46 }, { 49, 56 }, { 62, 70 }, { 73, 81 } } },  -- VULPIX
  [38] = { joints = 91, legs = { { 3, 12 }, { 14, 23 }, { 28, 33 }, { 35, 40 } } },    -- NINETALES: the front pair under the neck
  [262] = { joints = 125, legs = { { 23, 29 }, { 34, 40 }, { 50, 55 }, { 60, 65 } } }, -- MIGHTYENA: a stalking pose
  [310] = { joints = 50, legs = { { 15, 17 }, { 28, 30 }, { 38, 40 }, { 44, 46 } } },  -- MANECTRIC
  [312] = { joints = 60, legs = { { 8, 11 }, { 17, 20 } } },                           -- MINUN (as PLUSLE)
  [53] = { joints = 70, legs = { { 5, 7 }, { 11, 13 }, { 47, 49 }, { 54, 56 } } },      -- PERSIAN: the back pair lies sprawled
  [300] = { joints = 50, legs = { { 24, 26 }, { 27, 29 }, { 45, 47 }, { 48, 50 } } },   -- SKITTY: short legs read as toes
  [311] = { joints = 59, legs = { { 7, 10 }, { 16, 19 } } },                            -- PLUSLE's battle model (shiny)
  [153] = { joints = 86, legs = { { 4, 6 }, { 10, 12 }, { 17, 19 }, { 23, 25 } } },     -- fgait2: BAYLEEF: neck leaves were read as its front pair
  [214] = { joints = 102, legs = { { 62, 72 }, { 76, 86 } } },                          -- fgait2: HERACROSS: its whole trunk was read as a leg
  [143] = { joints = 77, legs = { { 50, 52 }, { 60, 62 } } },                           -- fgait3: SNORLAX lying: its jaw and an arm were read as legs
  [289] = { joints = 123, legs = { { 24, 26 }, { 13, 15 } } },                          -- fgait4: SLAKING lying on its side: its toes were read as its feet
  [220] = { joints = 94, legs = { { 19, 22 }, { 27, 30 }, { 8, 11 }, { 12, 15 } } },  -- fgait2: SWINUB: the outer feet (its rump was read as a leg)
  [386] = { joints = 112, legs = { { 10, 13 }, { 17, 20 } } },                          -- fgait2: DEOXYS: a tentacle was read as a leg
  [376] = { joints = 69, legs = { { 9, 12 }, { 21, 24 }, { 33, 35 }, { 45, 47 } } },    -- METAGROSS: four legs off the body
}

-- FOLLOW r3: quadrupeds whose battle model hides a leg (LINOONE's, TROPIUS's tucked under): they trot on three
P.FEWER_LEGS = { [264] = 3, [357] = 3 }

P.NAMES = { b = "biped", q = "quadruped", m = "multi-leg", s = "serpent", f = "fish", h = "hover", w = "winged", l = "blob",
  j = "hopper" }
P.AIRBORNE = { f = true, h = true, w = true } -- keep (some of) the battle model's hover

-- the plan letter of a national dex number ("b" when unknown)
function P.code(dex)
  dex = tonumber(dex)
  if not dex or dex < 1 or dex > #P.CODES then return "b" end
  return P.CODES:sub(dex, dex)
end

-- internal species index (the game's: 1..251, Hoenn 277..411) -> national dex, name (the + dex plan has both)
local byIndex
function P.national(index)
  if not byIndex then
    byIndex = {}
    local ok, plan = pcall(require, "src.colosseum.plus.data.encounters.dex_plan")
    if ok and type(plan) == "table" and type(plan.species) == "table" then
      for dex, s in pairs(plan.species) do if type(s) == "table" and s.index then byIndex[s.index] = { dex = dex, name = s.name } end end
    end
  end
  local e = byIndex[tonumber(index) or -1]
  if e then return e.dex, e.name end
  index = tonumber(index)
  if index and index >= 1 and index <= 251 then return index, nil end
  return nil, nil
end

-- the plan of an internal species index: letter, swims, national dex
function P.of(index)
  local dex = P.national(index)
  local c = P.code(dex)
  return c, dex ~= nil and P.SWIM[dex] == true, dex
end

return P
