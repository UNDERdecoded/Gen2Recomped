-- tools/adventure_red/voxel/setpiece_patterns.lua
-- Phase 4 of Adventure Red Voxel: the SET-PIECE PATTERNS, measured from how
-- Adventure Red's own tree metatiles tile together on every imported outdoor
-- map (tile ids from src/import/adventure_red_3d/TileLabels.lua).  Source of
-- truth; tools/adventure_red/voxel/gen_setpieces.lua copies it into
-- mods/DRAMATIC_SHAPE/data/adventure_red/setpieces.lua beside the model files it builds.
--
-- WHAT WAS MEASURED (2D art and the six imported outdoor maps):
--   * A tree is 2 cells wide and 3 tall: a TOP row (crown tip), a MIDDLE row
--     (the widest part of the crown) and a BOTTOM row (crown base, trunk).
--   * Trees in a column overlap by one row: the bottom row of one tree is the
--     top row of the next (9/10 = trunk of the tree behind + tip of the tree
--     in front).  Column reads 19/20, 27/28, 9/10, 27/28, ..., 35/36.
--   * So the MIDDLE row names the tree exactly once: 27/28 in the open,
--     773/789 and 775/781 where a tree stands behind a house roof (Pallet).
--   * Top-row variants: 19/20 (over grass), 9/10 (over the tree behind),
--     16/24, 42/43, 32/33 (over the staggered row behind).  Bottom-row
--     variants: 35/36 (trunk on grass), 9/10, 32/33, 35/33.
--   * 768 / 783 (and 433 / 434) are house ROOF with a crown edge drawn on it:
--     they stay with the house and are never claimed.  777 / 780 are roof
--     eaves, not trees, and match no pattern.
--   * Bushes (17, 18, 41) are single-cell round crowns stacked with a one-row
--     period; 26 is the stump under the lowest one.
--
-- PATTERN FORMAT (read by mods/DRAMATIC_SHAPE/lib/AdventureRedSetPieces.lua):
--   match  = { {dx, dy, {ids}}, ... }  cells relative to the anchor; every one
--            must hold one of its ids (a cell off the analysed range fails)
--   claim  = { {dx, dy, {ids}}, ... }  cells the placement takes from the
--            volume/cylinder passes when they hold one of the ids and no
--            earlier placement took them (scan order: north to south, west
--            to east, patterns in list order)
--   origin = {dx, dy}                  the model footprint's NW cell
--   model  = name of models/<name>.setpiece.lua
local TREE = { 9, 10, 16, 19, 20, 24, 27, 28, 32, 33, 35, 36, 42, 43,
               773, 775, 781, 789 }
local BUSH = { 17, 18, 41 }
local FLOWER = { 4, 49 }
local FLOWER_EDGE = {}
for dy = -1, 1 do for dx = -1, 1 do
  if dx ~= 0 or dy ~= 0 then FLOWER_EDGE[#FLOWER_EDGE + 1] = { dx, dy, FLOWER } end
end end
local DOOR_CENTER = { 178, 749 }   -- the Pokemon Center's door: art id, engine override
local DOOR_LAB = { 753, 742 }      -- Oak's lab door: art id, engine override
local DOOR = { 457, 741, 71 }   -- Pallet's house door: the art id and the engine's door override (71: Viridian's copy)
-- THE FLOOR UNDER A CLAIMED CELL is plain meadow, never what happens to lie
-- next to the tree: the commonest flat tile nearby was TALL GRASS (11, 12,
-- 54) beside the route trees, plus flowers, shore and sand, so the claimed
-- cells grew patches of encounter-grass art that read as walkable ground
-- the player could step into among the crowns.  These are the Phase 1
-- `grass` labels minus tall grass (src/import/adventure_red_3d/TileLabels.lua);
-- the test asserts the list is a subset of them.
-- (nor 89, the grass under a cliff's foot: its brown line ran across the ground under a whole wood)
local FLOOR = { 1, 2, 3, 5, 6, 13, 14, 21, 22, 23, 29, 30, 31, 37, 38, 39,
                769, 770, 771, 772 }
-- INTERIOR FLOORS (Phase 12c), from the Phase 12a interior labels of primary 02D4BB4: the wood a
-- claimed cell is painted with, and the rug the TV stands on.  The C74 additions are Red's room's
-- own floor tiles (secondary ids; only the patterns limited to that pair use them).
local WOOD = { 1, 2, 3, 7, 9, 10, 11, 15, 21, 120, 121, 122, 123, 128, 129, 130, 136, 138 }
local WOOD_C74 = { 651, 653, 661, 668, 669 }
for _, id in ipairs(WOOD) do WOOD_C74[#WOOD_C74 + 1] = id end
local RUG_C74 = { 18, 19, 20, 137, 291, 292, 293, 294, 295, 299, 300, 301, 307, 308, 309, 311, 654, 662 }
-- ==== THE WHOLE WORLD (2026-12-26): objects by their own pixels, see setpiece_variants.lua ====
local VAR = dofile('tools/adventure_red/voxel/setpiece_variants.lua')
local function ids(name, sec)
  local o = {}
  for _, i in ipairs(VAR[name].all or {}) do o[#o + 1] = i end
  if sec then for _, i in ipairs(VAR[name][sec] or {}) do o[#o + 1] = i end end
  return o
end
-- one pattern per secondary tileset that has variants of its own, then one for everybody else.  cells = { {dx, dy, variant}, ... },
-- extra = more claimed cells { {dx, dy, {names}} } (what a neighbour's crown may already have taken)
local function each(list, base, cells, extra)
  local secs, seen = {}, {}
  local function note(n) for k in pairs(VAR[n]) do if k ~= 'all' and not seen[k] then seen[k] = true; secs[#secs + 1] = k end end end
  for _, c in ipairs(cells) do note(c[3]) end
  for _, c in ipairs(extra or {}) do for _, n in ipairs(c[3]) do note(n) end end
  table.sort(secs); secs[#secs + 1] = false
  for _, sec in ipairs(secs) do
    local q = {}
    for k, v in pairs(base) do q[k] = v end
    q.secondary, q.match, q.claim = sec and { sec } or nil, {}, {}
    local whole = true
    for _, c in ipairs(cells) do
      local l = ids(c[3], sec); if #l == 0 then whole = false end
      q.match[#q.match + 1] = { c[1], c[2], l }; q.claim[#q.claim + 1] = { c[1], c[2], l }
    end
    for _, c in ipairs(extra or {}) do
      local l = {}; for _, n in ipairs(c[3]) do for _, i in ipairs(ids(n, sec)) do l[#l + 1] = i end end
      q.claim[#q.claim + 1] = { c[1], c[2], l }
    end
    if whole then list[#list + 1] = q end
  end
end
-- a building: rows of ids, the door cell named by its id (never matched: the engine swaps door tiles)
local function block(name, model, rows, door)
  local q = { name = name, model = model, match = {}, claim = {}, origin = { 0, 0 } }
  for r, row in ipairs(rows) do for c, id in ipairs(row) do
    if id ~= 0 then
      q.claim[#q.claim + 1] = { c - 1, r - 1, id == door and { id, unpack(door == 157 and { 749, 741, 736 } or { 741, 742, 749 }) } or { id } }
      if id ~= door then q.match[#q.match + 1] = { c - 1, r - 1, { id } } end
    end
  end end
  return q
end
-- THE SECOND OUTDOOR PRIMARY (08C7BF4: the later towns, routes and islands, 58 maps). Until now it had no model at all.
local world2 = {}
do
  world2[1] = block('house', 'house2', { { 299, 300, 301, 302 }, { 307, 308, 309, 310 }, { 315, 316, 317, 318 }, { 323, 324, 325, 326 }, { 331, 214, 333, 334 } }, 214)
  world2[2] = block('center', 'center2', { { 123, 124, 124, 124, 125 }, { 131, 132, 132, 132, 133 }, { 139, 140, 140, 140, 141 }, { 147, 148, 149, 150, 151 }, { 155, 156, 157, 158, 159 } }, 157)
  world2[3] = block('martroof', 'martroof2', { { 164, 165, 166, 167 }, { 172, 173, 174, 175 }, { 180, 181, 182, 183 }, { 188, 189, 190, 191 } }, 189)
  -- the same buildings where a tree, a path or the sea is drawn into their roof's corners, and a house with no door on its front
  local function also(q, alts)
    for _, a in ipairs(alts) do for _, k in ipairs({ 'match', 'claim' }) do for _, c in ipairs(q[k]) do
      if c[1] == a[1] and c[2] == a[2] then local ids = {}; for _, id in ipairs(c[3]) do ids[#ids + 1] = id end
        for i = 3, #a do ids[#ids + 1] = a[i] end; c[3] = ids end
    end end end
    return q
  end
  local roof = { { 0, 0, 416, 451, 509 }, { 1, 0, 417, 452, 510 }, { 2, 0, 418 }, { 3, 0, 419 }, { 0, 1, 420 }, { 3, 1, 421 } }
  also(world2[1], roof)
  also(world2[2], { { 0, 0, 437, 352 }, { 4, 0, 438, 353 }, { 0, 2, 354 }, { 4, 2, 362 }, { 0, 3, 360 }, { 4, 3, 361 } })
  also(world2[3], { { 0, 0, 432 }, { 3, 0, 433 }, { 0, 1, 856 }, { 3, 1, 857 } })
  world2[4] = also(block('house', 'house2_shut', { { 299, 300, 301, 302 }, { 307, 308, 309, 310 }, { 315, 316, 317, 318 }, { 323, 324, 325, 326 }, { 331, 333, 333, 334 } }), roof)
  -- (the shut house goes first: the one with a door does not look at its door's cell, so it took these houses too and left the window to
  -- the volume pass, which stood it up as a box before the wall)
  table.insert(world2, 1, table.remove(world2, 4))
  -- a cliff only two wide and two high is no cliff but a big round rock
  table.insert(world2, 1, { name = 'mound', model = 'mound_cliff', anyFloor = true, origin = { 0, 0 }, match = { { 0, 0, { 5 } }, { 1, 0, { 7 } }, { 0, 1, { 21 } }, { 1, 1, { 23 } } },
                            claim = { { 0, 0, { 5 } }, { 1, 0, { 7 } }, { 0, 1, { 21 } }, { 1, 1, { 23 } } } })
  local top, bot = { 'con_tl', 'con_tr', 'con_bl', 'con_br' }, { 'con_bl', 'con_br', 'con_tl', 'con_tr' }
  each(world2, { name = 'tree', model = 'conifer', origin = { 0, 0 } }, { { 0, 0, 'con_ml' }, { 1, 0, 'con_mr' } },
       { { 0, -1, top }, { 1, -1, top }, { 0, 1, bot }, { 1, 1, bot } })
  -- the trees full of fruit on Grapefruit Island: the same tree by its own two middle tiles, looked for first
  for i = #world2, 1, -1 do local q = world2[i]
    if q.name == 'tree' and q.secondary and q.secondary[1] == '02D504C' then
      local f = {}; for k, v in pairs(q) do f[k] = v end
      local l, r = { 649, 665 }, { 651, 667 }
      f.model, f.match = 'conifer_fruit', { { 0, 0, l }, { 1, 0, r } }
      f.claim = { { 0, 0, l }, { 1, 0, r } }; for c = 3, #q.claim do f.claim[c] = q.claim[c] end
      table.insert(world2, i, f)
    end
  end
  each(world2, { name = 'bush', model = 'cypress', origin = { 0, 0 } }, { { 0, 0, 'cyp_top' } }, { { 0, 1, { 'cyp_foot' } } })
  each(world2, { name = 'palm', model = 'palm', anyFloor = true, origin = { 0, 0 } },
       { { 0, 0, 'palm_tl' }, { 1, 0, 'palm_tr' }, { 0, 1, 'palm_ml' }, { 1, 1, 'palm_mr' }, { 0, 2, 'palm_bl' }, { 1, 2, 'palm_br' } })
  each(world2, { name = 'searock', model = 'searock', water = true, anyFloor = true, origin = { 0, 0 } }, { { 0, 0, 'sea_tl' }, { 1, 0, 'sea_tr' }, { 0, 1, 'sea_bl' }, { 1, 1, 'sea_br' } })
  each(world2, { name = 'mound', model = 'mound', anyFloor = true, origin = { 0, 0 } }, { { 0, 0, 'mnd_tl' }, { 1, 0, 'mnd_tr' }, { 0, 1, 'mnd_bl' }, { 1, 1, 'mnd_br' } })
  each(world2, { name = 'boulder', model = 'boulder2', anyFloor = true, origin = { 0, 0 } }, { { 0, 0, 'boulder8' } })
  local function one(name, cells)
    local q = { name = name, model = name .. '2', anyFloor = true, match = cells, claim = cells, origin = { 0, 0 } }
    world2[#world2 + 1] = q
  end
  -- the post fence, one model per arrangement of posts (the ids are the first primary's 364..388, matched by picture)
  for _, f in ipairs({ { 'fence_ew', { 40, 41, 42, 358, 398, 408, 410 } }, { 'fence_w', { 48, 49, 359, 367 } }, { 'fence_e', { 50, 57 } },
                       { 'fence_cw', { 56 } }, { 'fence_ce', { 58 } } }) do
    world2[#world2 + 1] = { name = 'fence', model = f[1], match = { { 0, 0, f[2] } }, claim = { { 0, 0, f[2] } }, origin = { 0, 0 } }
  end
  -- flowers grow on the ground, also where the map lets nobody walk
  world2[#world2 + 1] = { name = 'flowers', flat = true, shut = true, match = { { 0, 0, { 126, 127 } } }, claim = { { 0, 0, { 126, 127 } } }, origin = { 0, 0 } }
  -- a beach the map lets nobody walk on is a beach all the same, not a block of sand (Kinnow's south shore)
  world2[#world2 + 1] = { name = 'sand', flat = true, shut = true, upright = true, match = { { 0, 0, { 169 } } }, claim = { { 0, 0, { 169 } } }, origin = { 0, 0 } }
  -- a whirlpool lies in the sea: blocked, it used to stand up as a white-streaked block
  world2[#world2 + 1] = { name = 'whirlpool', flat = 'water', match = { { 0, 0, { 134, 135, 142, 143, 163, 387, 388, 395, 396 } } }, claim = { { 0, 0, { 134, 135, 142, 143, 163, 387, 388, 395, 396 } } }, origin = { 0, 0 } }
  one('mailbox', { { 0, 0, { 215 } }, { 0, 1, { 223 } } })
  world2[#world2].home = 2
  -- the wooden sign: between two houses (Kinkan Island) the volume pass made it, the boulder and the grass behind it one green lump
  world2[#world2 + 1] = { name = 'woodsign', model = 'woodsign', anyFloor = true, home = 2, match = { { 0, 0, { 46 } }, { 0, 1, { 54 } } }, claim = { { 0, 0, { 46 } }, { 0, 1, { 54 } } }, origin = { 0, 0 } }
  one('stairs', { { 0, 0, { 232 } }, { 1, 0, { 233 } }, { 2, 0, { 234 } } })
  one('plaque', { { 0, 0, { 332 } } })
  -- these are all drawn standing on grass (2): it stays under them.  Deep in a wood there is no ground near to copy, and they took the
  -- map's commonest, the sand of the shore.
  -- (a palm's drawing says which: these have grass in their corners, those sand)
  local palm = {}
  for _, id in ipairs({ 83, 84, 91, 92, 96, 97, 99, 100, 107, 108, 109, 110, 303, 311, 335, 381, 389 }) do palm[id] = 2 end
  for _, id in ipairs({ 314, 322, 363, 364, 365, 366 }) do palm[id] = 169 end ; palm[442], palm[443] = 59, 59   -- (the last two: a crown over the grass at a ledge's rim)
  for _, q in ipairs(world2) do
    if (q.name == 'tree' or q.name == 'bush' or q.name == 'fence') and not (q.secondary and q.secondary[1] == '02D4E24') then q.home = 2
    elseif q.name == 'palm' then q.home = palm end
  end
end
local rooms = {}
each(rooms, { name = 'plant', model = 'plant', anyFloor = true, origin = { 0, 0 } }, { { 0, 0, 'plant_top' }, { 0, 1, 'plant_pot' } })
for _, q in ipairs(rooms) do if q.secondary and q.secondary[1] == '02D4ECC' then q.under = { [680] = 650, [681] = 651 } end end   -- (before a machine)
do local c = { { 0, 0, { 682, 648 } }, { 0, 1, { 656 } } }; rooms[#rooms + 1] = { name = 'plant', model = 'plant', anyFloor = true, secondary = { '02D4ECC' }, match = c, claim = c, origin = { 0, 0 } } end   -- (free-standing in the big building)
-- THINGS OF ONE SECONDARY TILESET, wherever it is used (caves, the pink wood, the snow, the graveyard)
local shared = {}
local function thing(sec, name, model, cells, o)
  local q = { name = name, model = model, secondary = { sec }, anyFloor = true, match = {}, claim = {}, origin = { 0, 0 } }
  for k, v in pairs(o or {}) do q[k] = v end
  for _, c in ipairs(cells) do
    if not c.loose then q.match[#q.match + 1] = { c[1], c[2], c[3] } end
    q.claim[#q.claim + 1] = { c[1], c[2], c[3] }
  end
  shared[#shared + 1] = q
end
-- pink cherry trees: 3 x 3 drawn, one row shared with the next tree down.  They stand on meadow only: with any floor beside them
-- allowed, Mandarin Island's rows took the fringe of the path and its cliffs for their ground (grey stripes, a brown patch)
do
  local T3 = { { 784, 787, 790, 795, 798, 803, 828, 856, 859, 800, 844 }, { 785, 788, 796, 804, 829, 857, 860, 801, 813 }, { 786, 789, 791, 797, 805, 830, 858, 861, 802, 846 } }
  thing('02D4B0C', 'tree', 'cherry', { { 0, 0, { 793 } }, { -1, 0, { 836, 792, 819 } }, { 1, 0, { 838, 794, 818 } },
    { -1, -1, T3[1], loose = 1 }, { 0, -1, T3[2], loose = 1 }, { 1, -1, T3[3], loose = 1 },
    { -1, 1, T3[1], loose = 1 }, { 0, 1, T3[2], loose = 1 }, { 1, 1, T3[3], loose = 1 } }, { origin = { -1, 0 }, anyFloor = false })
end
-- the same tree in autumn red
do
  local T3 = { { 641, 644, 652, 660, 666, 657 }, { 642, 645, 653, 661, 667, 658 }, { 643, 646, 654, 662, 659 } }
  thing('02D5004', 'tree', 'autumn', { { 0, 0, { 650 } }, { -1, 0, { 649 } }, { 1, 0, { 651 } },
    { -1, -1, T3[1], loose = 1 }, { 0, -1, T3[2], loose = 1 }, { 1, -1, T3[3], loose = 1 },
    { -1, 1, T3[1], loose = 1 }, { 0, 1, T3[2], loose = 1 }, { 1, 1, T3[3], loose = 1 } }, { origin = { -1, 0 } })
end
-- trees on a town's paving (Saffron, Pewter): one pair of cells per tree, the row between two trees shared
do
  thing('02D4ADC', 'tree', 'tree_slate', { { 0, 0, { 753, 796 } }, { 1, 0, { 754 } }, { 0, -1, { 752, 781, 797 }, loose = 1 }, { 1, -1, { 751, 783 }, loose = 1 },
    { 0, 1, { 779, 781, 797 }, loose = 1 }, { 1, 1, { 780, 783 }, loose = 1 } }, { home = 710 })
  thing('02D4ADC', 'bush', 'bush', { { 0, 0, { 755, 786 } }, { 0, 1, { 785 }, loose = 1 } }, { home = 710 })
  -- the same red mailbox in front of the houses there
  thing('02D4ADC', 'mailbox', 'mailbox', { { 0, 0, { 719 } }, { 0, 1, { 718 } } }, { home = 710 })
  thing('02D4ADC', 'mailbox', 'mailbox2', { { 0, 0, { 827 } }, { 0, 1, { 828 } } }, { home = 710 })
  thing('02D4B9C', 'mailbox', 'mailbox', { { 0, 0, { 843 } }, { 0, 1, { 842 } } }, { home = 650 })
  -- Pewter's slate-roofed house
  for _, d in ipairs({ { 'house_slate2', { 829 } }, { 'house_slate', { 681, 71, 214, 457, 736, 741, 742, 749 } } }) do
    local c = {}
    for y, row in ipairs({ { { 648, 652, 788 }, { 649, 654 }, { 650, 660 }, { 651, 662 } }, { { 656, 790, 799 }, 657, 658, 659 }, { 664, 665, 666, 667 }, { 672, 673, 674, 675 }, { 680, 0, 682, 683 } }) do
      for x, id in ipairs(row) do c[#c + 1] = id == 0 and { 1, 4, d[2] } or { x - 1, y - 1, type(id) == 'table' and id or { id }, loose = y == 1 and 1 or nil } end
    end
    thing('02D4ADC', 'house', d[1], c, { home = 710 })
  end
  -- single trees whose cells are drawn differently from the common ones: over tall grass, on Vermilion's paving; and a bush by the water
  thing('02D4AF4', 'tree', 'tree', { { 0, 0, { 772 } }, { 1, 0, { 774 } }, { 0, 1, { 35, 9 }, loose = 1 }, { 1, 1, { 36, 10 }, loose = 1 } }, { home = 1 })
  thing('02D4AF4', 'bush', 'bush', { { 0, 0, { 656 } } }, { home = 1 })
  thing('02D4B24', 'tree', 'tree', { { 0, 0, { 734 } }, { 1, 0, { 735 } }, { 0, -1, { 726 }, loose = 1 }, { 1, -1, { 727 }, loose = 1 }, { 0, 1, { 9, 35 }, loose = 1 }, { 1, 1, { 10, 36 }, loose = 1 } },
    { home = { [726] = 713, [727] = 713, [734] = 1, [735] = 1, [9] = 1, [10] = 1, [35] = 1, [36] = 1 } })
  -- Fuchsia's and the Safari Zone's: a trunk drawn against the cliff's foot, and the right half beside a fold of the map
  local l, r = { 9, 16, 19, 32, 35, 42 }, { 10, 20, 24, 33, 36, 43, 761 }
  for _, c in ipairs({ { { 667 }, { 668 } }, { { 27 }, { 760 } } }) do
    thing('02D4B54', 'tree', 'tree', { { 0, 0, c[1] }, { 1, 0, c[2] }, { 0, -1, l, loose = 1 }, { 1, -1, r, loose = 1 }, { 0, 1, l, loose = 1 }, { 1, 1, r, loose = 1 } }, { home = 1 })
  end
  local up, down = { { 832, 852 }, { 772, 844 } }, { { 848, 852 }, { 849, 844 } }
  thing('02D4B9C', 'tree', 'tree_paved', { { 0, 0, { 840 } }, { 1, 0, { 841 } }, { 0, -1, up[1], loose = 1 }, { 1, -1, up[2], loose = 1 },
    { 0, 1, down[1], loose = 1 }, { 1, 1, down[2], loose = 1 } }, { home = 650 })
end
-- SAFFRON'S BLUE RAILINGS: arches from the front, and the same ones end-on along a cell's side.  `home` = what each is drawn standing on
for _, r in ipairs({ { 'rail_arch', { [685] = 650, [663] = 1, [671] = 649, [679] = 651, [708] = 1 } },
                     { 'rail_arch_ld', { [684] = 650, [710] = 1 } }, { 'rail_arch_rd', { [686] = 650, [693] = 1 } },
                     { 'rail_arch_lu', { [700] = 650 } }, { 'rail_arch_ru', { [702] = 650, [709] = 1 } },
                     { 'rail_l', { [692] = 650, [703] = 642 } }, { 'rail_l_top', { [675] = 650, [648] = 642 } }, { 'rail_l_end', { [687] = 650 } },
                     { 'rail_r', { [694] = 650, [701] = 1 } }, { 'rail_r_top', { [683] = 650, [640] = 642, [711] = 1 } }, { 'rail_r_end', { [695] = 650 } } }) do
  local ids = {}; for id in pairs(r[2]) do ids[#ids + 1] = id end; table.sort(ids)
  thing('02D4B9C', 'fence', r[1], { { 0, 0, ids } }, { home = r[2] })
end
-- the dark grid's crystal flames, and its glowing vines, which are drawn on the ground
thing('08A873C', 'flame', 'flame', { { 0, 0, { 704, 727, 754 } }, { 0, -1, { 696, 719, 746 }, loose = 1 } })
thing('08A873C', 'vines', nil, { { 0, 0, { 744, 745, 752, 753, 760, 761, 734, 735, 742, 743, 750, 751, 668, 669, 676, 677, 684, 685 } } }, { flat = true })
-- crystals: the big 2 x 2 clusters and the small ones
thing('02D4E54', 'crystal', 'crystal_big', { { 0, 0, { 664, 666, 676, 671 } }, { 1, 0, { 665, 667, 677, 695 } }, { 0, 1, { 672, 674 } }, { 1, 1, { 673, 675 } } })
thing('02D4E54', 'crystal', 'crystal', { { 0, 0, { 655, 663 } } })
-- graves: the stone over its step; the slivers of it on the cells beside are floor again
do
  local side = { 643, 645, 651, 653, 659, 660, 705, 706, 707, 712 }
  thing('02D4EFC', 'grave', 'grave', { { 0, 0, { 644 } }, { 0, 1, { 652 } }, { -1, 0, side, loose = 1 }, { 1, 0, side, loose = 1 }, { -1, 1, side, loose = 1 }, { 1, 1, side, loose = 1 } })
  thing('02D4B0C', 'grave', 'grave_out', { { 0, 0, { 687, 757, 822 } }, { 0, 1, { 695 } } })
end
-- STEPS between two floors of a cave: each drawing with its two orange rails (north to south), and the sideways ones
for _, r in ipairs({ { '02D4E0C', { 693, 694, 695, 701, 702, 703 } }, { '02D4E24', { 789, 804, 791, 755, 756, 757, 762, 763, 764, 784, 785, 792 } },
                     { '02D4BFC', { 690, 691, 692 } }, { '02D4E54', { 698, 699, 700 } }, { '02D4D94', { 850, 851, 852 } },
                     { '02D4FEC', { 693, 694, 695, 701, 702, 703 } } }) do
  thing(r[1], 'steps', nil, { { 0, 0, r[2] } }, { bank = { steps = 'ns' } })
end
for _, r in ipairs({ { '02D4E0C', { 699, 700, 222 } }, { '02D4E54', { 704, 705 } }, { '02D4D94', { 856 } } }) do
  thing(r[1], 'steps_side', nil, { { 0, 0, r[2] } }, { bank = { steps = 'we' } })
end
-- the dream world floats in black: the void and the blue rim of its floor lie flat, nothing there is a wall
do
  local flat = {}
  for id = 648, 710 do
    local solid = { [654] = 1, [655] = 1, [658] = 1, [662] = 1, [663] = 1, [668] = 1, [669] = 1, [670] = 1, [671] = 1, [675] = 1, [676] = 1, [683] = 1, [684] = 1, [691] = 1, [692] = 1 }
    if not solid[id] then flat[#flat + 1] = id end
  end
  for _, id in ipairs({ 720, 722, 728, 730, 731, 732, 736, 737, 738 }) do flat[#flat + 1] = id end
  -- the cyber grids float the same way: their empty space, pools of light and falling sparks are a backdrop far below
  thing('08A873C', 'void', nil, { { 0, 0, { 651, 652, 656, 657, 658, 659, 660, 661, 662, 663, 664, 665, 666, 667, 670, 671, 672, 673, 674, 675, 681, 682,
    709, 710, 715, 717, 718, 721, 722, 723 } } }, { flat = true })
  thing('08A0A44', 'void', nil, { { 0, 0, flat } }, { flat = true })
end
-- lava lies in its bed
thing('02D4FEC', 'lava', nil, { { 0, 0, { 647, 649, 666, 667, 668, 674, 676, 682, 684 } } }, { flat = true })
-- loose rocks, each cave in its own stone
for _, r in ipairs({ { '02D4E54', 'boulder_crystal', { 656, 669 } }, { '02D4FEC', 'boulder_fire', { 670, 675 } }, { '02D4E0C', 'boulder_tunnel', { 654, 655, 662, 663 } },
                     { '02D5034', 'boulder_moss', { 671, 679, 720 } }, { '02D4E24', 'boulder_snow', { 704, 719, 745, 747, 772, 782, 783, 793, 796 } },
                     { '02D4E24', 'boulder_ice', { 787, 788, 802 } }, { '02D4D94', 'boulder_teal', { 845, 846 } }, { '02D4DC4', 'boulder_wood', { 679 } },
                     { '02D4B6C', 'boulder_dark', { 696 } } }) do   -- Cinnabar's black rocks (729, on the hill: see `mesa`)
  thing(r[1], 'boulder', r[2], { { 0, 0, r[3] } })
end
-- Mount Moon's green stalagmites, the tall (a tip on the cell above) before the short
thing('02D4BFC', 'stalagmite', 'stalagmite_tall', { { 0, 0, { 666, 668, 696 } }, { 0, -1, { 663, 667, 697 }, loose = 1 } })
thing('02D4BFC', 'stalagmite', 'stalagmite', { { 0, 0, { 659, 684, 688, 695, 703, 704 } } })
-- the laboratory's round posts, whose feet are drawn on the grass before it: grass (the model has its own)
thing('02D4B6C', 'remnant', nil, { { 0, 0, { 697, 698, 701, 702 } } }, { home = 1 })
-- firs under snow
do
  local a, b = { 700, 717, 128, 708 }, { 701, 718, 129, 710 }
  thing('02D4E24', 'tree', 'conifer_snow', { { 0, 0, { 708 } }, { 1, 0, { 710 } }, { 0, -1, a, loose = 1 }, { 1, -1, b, loose = 1 }, { 0, 1, a, loose = 1 }, { 1, 1, b, loose = 1 } })
end
-- FURNITURE every house shares: the table under its checked cloth, the stools, the Gym's round rocks
local function room(name, model, cells) rooms[#rooms + 1] = { name = name, model = model, anyFloor = true, match = cells, claim = cells, origin = { 0, 0 } } end
-- RED'S BED IN OTHER ROOMS: the same drawing over other floors (ship cabins, the red inn, the light-floored bedrooms); the model is re-dressed
for _, b in ipairs({ { '02D4D94', 'bed_cabin', { { 672 }, { 674 }, { 675 }, { 680 }, { 682 }, { 684 } } },
                     { '02D4F44', 'bed_inn', { { 691 }, { 692 }, { 693 }, { 699 }, { 700 }, { 701 } } },
                     { '02D4C74', 'bed_light', { { 680 }, { 652 }, { 682, 688 }, { 675, 689 }, { 676 }, { 677 } } } }) do
  local cells = {}
  for i, ids in ipairs(b[3]) do cells[i] = { (i - 1) % 3, math.floor((i - 1) / 3), ids } end
  room('bed', b[2], cells); rooms[#rooms].secondary = { b[1] }
end
room('table', 'table', { { 0, 0, { 72 } }, { 1, 0, { 73 } }, { 0, 1, { 80 } }, { 1, 1, { 81 } } })
room('table', 'longtable', { { 0, 0, { 72 } }, { 1, 0, { 73 } }, { 0, 1, { 197 } }, { 1, 1, { 199 } }, { 0, 2, { 197 } }, { 1, 2, { 199 } }, { 0, 3, { 197 } }, { 1, 3, { 199 } },
  { 0, 4, { 197 } }, { 1, 4, { 199 } }, { 0, 5, { 80 } }, { 1, 5, { 81 } } })
room('stool', 'stool', { { 0, 0, { 35, 66, 208 } } })
room('stool', 'stool_blue', { { 0, 0, { 75 } } })
rooms[#rooms + 1] = { name = 'stool', model = 'stool_yellow', secondary = { '02D4F44' }, anyFloor = true, match = { { 0, 0, { 653 } } }, claim = { { 0, 0, { 653 } } }, origin = { 0, 0 } }   -- (Grapefruit's motel)
rooms[#rooms + 1] = { name = 'stool', model = 'stool_red', secondary = { '02D4F44' }, anyFloor = true, match = { { 0, 0, { 677, 678 } } }, claim = { { 0, 0, { 677, 678 } } }, origin = { 0, 0 } }   -- (the same inns' red ones)
room('boulder', 'boulder_gym', { { 0, 0, { 597, 605, 619, 620 } } })
local T = {
  version = 1,
  -- keyed by the PRIMARY tileset hex, like gen3_palings' `primaries`: both
  -- imported pairs (02D4AAC, 02D4B24) are built on primary 02D4A94, and the
  -- secondary ids (773..789) simply never occur on the pair that lacks them
  primaries = {
    ["02D4A94"] = {
      floor = FLOOR,
      setpieces = {
        { name = "tree", model = "tree",
          match = { { 0, 0, { 27, 773, 775 } }, { 1, 0, { 28, 789, 781 } } },
          claim = { { 0, -1, TREE }, { 1, -1, TREE },
                    { 0, 0, TREE }, { 1, 0, TREE },
                    { 0, 1, TREE }, { 1, 1, TREE } },
          origin = { 0, 0 } },
        -- VIRIDIAN'S CROWN PAIR 739 / 740 (pair 02D4AC4): the middle row of a tree whose crown is drawn without its tip
        -- (the row of trees under the north mountain).  Left alone they stood as a dark hedge bar; on the Pallet pairs
        -- the same ids are wall, so the pattern is limited to this pair.
        { name = "tree", model = "tree", secondary = { "02D4AC4" },
          match = { { 0, 0, { 739 } }, { 1, 0, { 740 } } },
          claim = { { 0, -1, TREE }, { 1, -1, TREE },
                    { 0, 0, { 739 } }, { 1, 0, { 740 } },
                    { 0, 1, TREE }, { 1, 1, TREE } },
          origin = { 0, 0 } },
        { name = "bush", model = "bush",
          match = { { 0, 0, BUSH } },
          claim = { { 0, 0, BUSH }, { 0, 1, { 26 } } },
          origin = { 0, 0 } },
        -- PALLET'S HOUSES (Phase 7): a 4 x 4 block of metatiles, the roof's north
        -- tip 433/434 over three rows 440..443 / 448..451 / 456..459 (the last
        -- is the facade with the door at 457).  The roof art is a PLAN view of a
        -- hipped roof; the model keeps the wall on the north edge of the door row.
        -- Anchor = the tip's west cell 433; the model's footprint is the whole block.
        { name = "house", model = "house",
          match = { { 0, 0, { 433 } }, { 1, 0, { 434 } },
                    { -1, 1, { 440 } }, { 0, 1, { 441 } }, { 1, 1, { 442 } }, { 2, 1, { 443 } },
                    { -1, 2, { 448 } }, { 0, 2, { 449 } }, { 1, 2, { 450 } }, { 2, 2, { 451 } },
                    { -1, 3, { 456 } }, { 0, 3, DOOR }, { 1, 3, { 458 } }, { 2, 3, { 459 } } },
          -- the roof's top corners (777/780, or 768/783 where a tree crown edge
          -- is drawn on them) belong to the house; the door cell is 457 in the
          -- art but the engine answers 741 on three of the four
          claim = { { -1, 0, { 777, 768, 732 } }, { 0, 0, { 433 } }, { 1, 0, { 434 } }, { 2, 0, { 780, 783, 717 } },
                    { -1, 1, { 440 } }, { 0, 1, { 441 } }, { 1, 1, { 442 } }, { 2, 1, { 443 } },
                    { -1, 2, { 448 } }, { 0, 2, { 449 } }, { 1, 2, { 450 } }, { 2, 2, { 451 } },
                    { -1, 3, { 456 } }, { 0, 3, DOOR }, { 1, 3, { 458 } }, { 2, 3, { 459 } } },
          origin = { -1, 0 } },
        -- VIRIDIAN FOREST TREES (pair 02D4DC4): 3 x 2 cells, top row 643 640 644 (or 648..650 / 651..653 over a different
        -- backdrop), base row 656 657 658.  Left to the generic pass they came out as lumpy cylinders.
        { name = "foresttree", model = "foresttree", anyFloor = true, secondary = { "02D4DC4" },
          match = { { 0, 0, { 643, 648, 651 } }, { 1, 0, { 640, 649, 652 } }, { 2, 0, { 644, 650, 653 } },
                    { 0, 1, { 656 } }, { 1, 1, { 657 } }, { 2, 1, { 658 } } },
          claim = { { 0, 0, { 643, 648, 651 } }, { 1, 0, { 640, 649, 652 } }, { 2, 0, { 644, 650, 653 } },
                    { 0, 1, { 656 } }, { 1, 1, { 657 } }, { 2, 1, { 658 } },
                    -- the row its trunk and shade are drawn on: blocked, so it used to stand as a teal kerb round the wood
                    { 0, 2, { 664, 680, 681 } }, { 1, 2, { 665 } }, { 2, 2, { 666, 680, 681 } } },
          origin = { 0, 0 } },
        -- VIRIDIAN'S GREEN FLAT-ROOF BUILDINGS (secondary 02D4AC4): roof 704..707 / 712..715 in plan view over the
        -- facade 720..723 and 728 71 730 731.  The row above (709 710 711 716, or 701 673 674 672 where a path
        -- runs above) is the roof's 3 px top edge on ground and is claimed with it.  Anchor = the roof's NW cell.
        { name = "greenroof", model = "greenroof", secondary = { "02D4AC4" },
          match = { { 0, 0, { 704 } }, { 1, 0, { 705 } }, { 2, 0, { 706 } }, { 3, 0, { 707 } },
                    { 0, 1, { 712 } }, { 1, 1, { 713 } }, { 2, 1, { 714 } }, { 3, 1, { 715 } },
                    { 0, 2, { 720 } }, { 1, 2, { 721 } }, { 2, 2, { 722 } }, { 3, 2, { 723 } },
                    { 0, 3, { 728 } }, { 1, 3, { 71 } }, { 2, 3, { 730 } }, { 3, 3, { 731 } } },
          claim = { { 0, -1, { 709, 701 } }, { 1, -1, { 710, 673 } }, { 2, -1, { 711, 674 } }, { 3, -1, { 716, 672 } },
                    { 0, 0, { 704 } }, { 1, 0, { 705 } }, { 2, 0, { 706 } }, { 3, 0, { 707 } },
                    { 0, 1, { 712 } }, { 1, 1, { 713 } }, { 2, 1, { 714 } }, { 3, 1, { 715 } },
                    { 0, 2, { 720 } }, { 1, 2, { 721 } }, { 2, 2, { 722 } }, { 3, 2, { 723 } },
                    { 0, 3, { 728 } }, { 1, 3, { 71 } }, { 2, 3, { 730 } }, { 3, 3, { 731 } } },
          origin = { 0, 0 } },
        -- THE VIRIDIAN GYM (grounds map MAP_G05_N06, secondary 02D4AC4): a 7 x 5 block, an octagonal roof in plan view
        -- (its top row holds the rooftop bush 749/747 and the sign 745) over the grey and blue facade band with the door.
        -- The two corner cells of the top row are plain ground and stay out of the match.  Anchor = the block's NW cell.
        { name = "gymhall", model = "gymhall", secondary = { "02D4AC4" },
          match = { { 1, 0, { 436 } }, { 2, 0, { 437 } }, { 3, 0, { 749 } }, { 4, 0, { 747 } }, { 5, 0, { 745 } },
                    { 0, 1, { 444 } }, { 1, 1, { 445 } }, { 2, 1, { 446 } }, { 3, 1, { 447 } }, { 4, 1, { 464 } },
                    { 5, 1, { 465 } }, { 6, 1, { 466 } }, { 0, 2, { 452 } }, { 1, 2, { 453 } }, { 2, 2, { 454 } },
                    { 3, 2, { 455 } }, { 4, 2, { 472 } }, { 5, 2, { 473 } }, { 6, 2, { 474 } }, { 0, 3, { 460 } },
                    { 1, 3, { 461 } }, { 2, 3, { 462 } }, { 3, 3, { 463 } }, { 4, 3, { 471 } }, { 5, 3, { 467 } },
                    { 6, 3, { 476 } }, { 0, 4, { 468 } }, { 1, 4, { 469 } }, { 2, 4, { 470 } }, { 3, 4, { 475 } },
                    { 4, 4, { 477 } }, { 5, 4, { 478 } }, { 6, 4, { 479 } } },
          claim = { { 1, 0, { 436 } }, { 2, 0, { 437 } }, { 3, 0, { 749 } }, { 4, 0, { 747 } }, { 5, 0, { 745 } },
                    { 0, 1, { 444 } }, { 1, 1, { 445 } }, { 2, 1, { 446 } }, { 3, 1, { 447 } }, { 4, 1, { 464 } },
                    { 5, 1, { 465 } }, { 6, 1, { 466 } }, { 0, 2, { 452 } }, { 1, 2, { 453 } }, { 2, 2, { 454 } },
                    { 3, 2, { 455 } }, { 4, 2, { 472 } }, { 5, 2, { 473 } }, { 6, 2, { 474 } }, { 0, 3, { 460 } },
                    { 1, 3, { 461 } }, { 2, 3, { 462 } }, { 3, 3, { 463 } }, { 4, 3, { 471 } }, { 5, 3, { 467 } },
                    { 6, 3, { 476 } }, { 0, 4, { 468 } }, { 1, 4, { 469 } }, { 2, 4, { 470 } }, { 3, 4, { 475 } },
                    { 4, 4, { 477 } }, { 5, 4, { 478 } }, { 6, 4, { 479 } } },
          origin = { 0, 0 } },
        -- THE POKE MART (Viridian): a blue roof in plan view (156 143 138 151 / 139..142) over the facade
        -- (147..150) and the glass door row (155 8 157 158), standing as the same box as the green roofs.
        { name = "martroof", model = "martroof",
          match = { { 0, 0, { 156 } }, { 1, 0, { 143 } }, { 2, 0, { 138 } }, { 3, 0, { 151 } },
                    { 0, 1, { 139 } }, { 1, 1, { 140 } }, { 2, 1, { 141 } }, { 3, 1, { 142 } },
                    { 0, 2, { 147 } }, { 1, 2, { 148 } }, { 2, 2, { 149 } }, { 3, 2, { 150 } },
                    { 0, 3, { 155 } }, { 1, 3, { 8 } }, { 2, 3, { 157 } }, { 3, 3, { 158 } } },
          claim = { { 0, 0, { 156 } }, { 1, 0, { 143 } }, { 2, 0, { 138 } }, { 3, 0, { 151 } },
                    { 0, 1, { 139 } }, { 1, 1, { 140 } }, { 2, 1, { 141 } }, { 3, 1, { 142 } },
                    { 0, 2, { 147 } }, { 1, 2, { 148 } }, { 2, 2, { 149 } }, { 3, 2, { 150 } },
                    { 0, 3, { 155 } }, { 1, 3, { 8 } }, { 2, 3, { 157 } }, { 3, 3, { 158 } } },
          origin = { 0, 0 } },
        -- THE POKEMON CENTER (Phase 8): the 5 x 5 orange building (primary-tileset
        -- tiles 144..180, so it stands in every town that uses this primary).
        -- Anchor = its NW cell 144.  The door cell is 178 in the art; the engine
        -- answers 749.  A flat roof over a grey facade; the wall stands on the north
        -- edge of the door row.
        { name = "center", model = "center",
          match = {
                    { 0, 0, { 144, 736 } }, { 1, 0, { 159, 737 } }, { 2, 0, { 159, 737 } }, { 3, 0, { 159, 737 } },
                    { 4, 0, { 146, 738 } }, { 0, 1, { 152 } }, { 1, 1, { 153 } }, { 2, 1, { 153 } },
                    { 3, 1, { 153 } }, { 4, 1, { 154 } }, { 0, 2, { 160 } }, { 1, 2, { 161 } },
                    { 2, 2, { 162 } }, { 3, 2, { 163 } }, { 4, 2, { 164 } }, { 0, 3, { 168 } },
                    { 1, 3, { 169 } }, { 2, 3, { 170 } }, { 3, 3, { 171 } }, { 4, 3, { 172 } },
                    { 0, 4, { 176 } }, { 1, 4, { 177 } }, { 2, 4, DOOR_CENTER }, { 3, 4, { 179 } },
                    { 4, 4, { 180 } } },
          claim = {
                    { 0, 0, { 144, 736 } }, { 1, 0, { 159, 737 } }, { 2, 0, { 159, 737 } }, { 3, 0, { 159, 737 } },
                    { 4, 0, { 146, 738 } }, { 0, 1, { 152 } }, { 1, 1, { 153 } }, { 2, 1, { 153 } },
                    { 3, 1, { 153 } }, { 4, 1, { 154 } }, { 0, 2, { 160 } }, { 1, 2, { 161 } },
                    { 2, 2, { 162 } }, { 3, 2, { 163 } }, { 4, 2, { 164 } }, { 0, 3, { 168 } },
                    { 1, 3, { 169 } }, { 2, 3, { 170 } }, { 3, 3, { 171 } }, { 4, 3, { 172 } },
                    { 0, 4, { 176 } }, { 1, 4, { 177 } }, { 2, 4, DOOR_CENTER }, { 3, 4, { 179 } },
                    { 4, 4, { 180 } } },
          origin = { 0, 0 } },
        -- OAK'S LAB (Phase 8): 7 x 5, tiles 720..757 (secondary tileset).  Anchor =
        -- its NW cell 720.  The door cell is 753 in the art; the engine answers 742.
        -- A hipped roof over a grey facade, like the houses.
        { name = "lab", model = "lab",
          match = {
                    { 0, 0, { 720 } }, { 1, 0, { 721 } }, { 2, 0, { 722 } }, { 3, 0, { 722 } },
                    { 4, 0, { 722 } }, { 5, 0, { 723 } }, { 6, 0, { 724 } }, { 0, 1, { 728 } },
                    { 1, 1, { 729 } }, { 2, 1, { 730 } }, { 3, 1, { 730 } }, { 4, 1, { 730 } },
                    { 5, 1, { 731 } }, { 6, 1, { 732 } }, { 0, 2, { 736 } }, { 1, 2, { 737 } },
                    { 2, 2, { 738 } }, { 3, 2, { 738 } }, { 4, 2, { 738 } }, { 5, 2, { 739 } },
                    { 6, 2, { 740 } }, { 0, 3, { 744 } }, { 1, 3, { 745 } }, { 2, 3, { 746 } },
                    { 3, 3, { 750 } }, { 4, 3, { 750 } }, { 5, 3, { 747 } }, { 6, 3, { 748 } },
                    { 0, 4, { 752 } }, { 1, 4, DOOR_LAB }, { 2, 4, { 754 } }, { 3, 4, { 755 } },
                    { 4, 4, { 757 } }, { 5, 4, { 757 } }, { 6, 4, { 756 } } },
          claim = {
                    { 0, 0, { 720 } }, { 1, 0, { 721 } }, { 2, 0, { 722 } }, { 3, 0, { 722 } },
                    { 4, 0, { 722 } }, { 5, 0, { 723 } }, { 6, 0, { 724 } }, { 0, 1, { 728 } },
                    { 1, 1, { 729 } }, { 2, 1, { 730 } }, { 3, 1, { 730 } }, { 4, 1, { 730 } },
                    { 5, 1, { 731 } }, { 6, 1, { 732 } }, { 0, 2, { 736 } }, { 1, 2, { 737 } },
                    { 2, 2, { 738 } }, { 3, 2, { 738 } }, { 4, 2, { 738 } }, { 5, 2, { 739 } },
                    { 6, 2, { 740 } }, { 0, 3, { 744 } }, { 1, 3, { 745 } }, { 2, 3, { 746 } },
                    { 3, 3, { 750 } }, { 4, 3, { 750 } }, { 5, 3, { 747 } }, { 6, 3, { 748 } },
                    { 0, 4, { 752 } }, { 1, 4, DOOR_LAB }, { 2, 4, { 754 } }, { 3, 4, { 755 } },
                    { 4, 4, { 757 } }, { 5, 4, { 757 } }, { 6, 4, { 756 } } },
          origin = { 0, 0 } },
        -- BOULDERS (Phase 9): the one-cell brown rocks 48 (on sand), 56 (on grass)
        -- and 725.  Their floor is whatever lies beside them (`anyFloor`), since 48
        -- sits on sand.
        { name = "boulder", model = "boulder", anyFloor = true,
          match = { { 0, 0, { 48, 56, 725 } } },
          claim = { { 0, 0, { 48, 56, 725 } } },
          origin = { 0, 0 } },
        -- SEAFOAM'S SNOW AND CINNABAR'S VOLCANO: hills drawn as contour lines with ground between them (`hills`: AdventureRedSetPieces.hills; the
        -- first pattern carries the tiles, the others belong to it).  Open air only: the caves under them share the tiles.
        { name = "hills", secondary = { "02D4E24" }, hills = { flat = { 671, 672, 673, 680, 681, 690, 651, 657, 667, 674, 682, 683, 712, 713, 714, 715, 716, 720, 722, 723, 724, 725, 728, 729, 730, 731, 732, 733, 767, 755, 756, 757, 719, 745, 747, 704, 787, 788, 0, 780 }, line = { 734, 736, 738, 740, 742, 744, 746, 748, 750, 751, 752, 753, 754, 726, 727, 758 }, steps = { 762, 763, 764 }, step = 16, west = { 736, 744, 740, 734, 750, 752 }, east = { 738, 746, 748, 742, 751, 754 }, south = { 752, 753, 754, 758, 762, 763, 764 } }, always = true, bank = { lift = 0, mesa = 16 },
          match = { { 0, 0, { 671, 672, 673, 680, 681, 690, 651, 657, 667, 674, 682, 683, 712, 713, 714, 715, 716, 720, 722, 723, 724, 725, 728, 729, 730, 731, 732, 733, 767, 755, 756, 757, 734, 736, 738, 740, 742, 744, 746, 748, 750, 751, 752, 753, 754, 726, 727, 780 } } }, claim = { { 0, 0, { 671, 672, 673, 680, 681, 690, 651, 657, 667, 674, 682, 683, 712, 713, 714, 715, 716, 720, 722, 723, 724, 725, 728, 729, 730, 731, 732, 733, 767, 755, 756, 757, 734, 736, 738, 740, 742, 744, 746, 748, 750, 751, 752, 753, 754, 726, 727, 780 } } }, origin = { 0, 0 } },
        { name = "hills", secondary = { "02D4E24" }, hills = true, always = true, blank = true, bank = { lift = 0, mesa = 16, mt = 671 },
          match = { { 0, 0, { 0 } } }, claim = { { 0, 0, { 0 } } }, origin = { 0, 0 } },
        { name = "hills", secondary = { "02D4E24" }, hills = true, always = true, bank = { lift = 0, mesa = 16 },   -- (the grass along the shore)
          match = { { 0, 0, { 89 } } }, claim = { { 0, 0, { 89 } } }, origin = { 0, 0 } },
        { name = "hills", secondary = { "02D4E24" }, hills = true, bank = { steps = 'ns' },
          match = { { 0, 0, { 762, 763, 764 } } }, claim = { { 0, 0, { 762, 763, 764 } } }, origin = { 0, 0 } },
        { name = "hillrock", secondary = { "02D4E24" }, hills = true, rock = true, model = "boulder_snow", bank = { lift = 0, mesa = 16, mt = 671 },
          match = { { 0, 0, { 719, 745, 747, 704 } } }, claim = { { 0, 0, { 719, 745, 747, 704 } } }, origin = { 0, 0 } },
        { name = "hillrock", secondary = { "02D4E24" }, hills = true, rock = true, model = "boulder_ice", bank = { lift = 0, mesa = 16, mt = 651 },
          match = { { 0, 0, { 787, 788 } } }, claim = { { 0, 0, { 787, 788 } } }, origin = { 0, 0 } },
        { name = "cavehole", secondary = { "02D4E24" }, hills = true, rock = true, model = "cavehole_snow", bank = { lift = 0, mesa = 16, mouth = true },
          match = { { 0, 0, { 758 } } }, claim = { { 0, 0, { 758 } } }, origin = { 0, 0 } },
        { name = "hills", secondary = { "02D4B6C" }, hills = { flat = { 713, 79, 688 }, line = { 699, 700, 709, 710, 711, 712, 714, 715, 716, 717, 719, 720, 721, 722, 727, 718 }, steps = { 724, 725, 726 }, step = 10, top = 120, count = true }, bank = { lift = 0, mesa = 10 },
          match = { { 0, 0, { 713, 79, 699, 700, 709, 710, 711, 712, 714, 715, 716, 717, 719, 720, 721, 722, 727 } } }, claim = { { 0, 0, { 713, 79, 699, 700, 709, 710, 711, 712, 714, 715, 716, 717, 719, 720, 721, 722, 727 } } }, origin = { 0, 0 } },
        { name = "hills", secondary = { "02D4B6C" }, hills = true, bank = { steps = 'ns' },
          match = { { 0, 0, { 724, 725, 726 } } }, claim = { { 0, 0, { 724, 725, 726 } } }, origin = { 0, 0 } },
        { name = "hillrock", secondary = { "02D4B6C" }, hills = true, rock = true, model = "boulder_dark", bank = { lift = 0, mesa = 10, mt = 713 },
          match = { { 0, 0, { 688 } } }, claim = { { 0, 0, { 688 } } }, origin = { 0, 0 } },
        { name = "cavehole", secondary = { "02D4B6C" }, hills = true, rock = true, model = "cavehole", bank = { lift = 0, mesa = 10, mouth = true },
          match = { { 0, 0, { 718 } } }, claim = { { 0, 0, { 718 } } }, origin = { 0, 0 } },
        -- A CAVE MOUTH in the brown cliffs: an arch of rock with its passage (a model standing in the bank; see `mouth` in the stand pass)
        { name = "cavemouth", bank = { lift = 0, mesa = 24, mouth = true }, rock = true, model = "cavemouth",
          match = { { 0, 0, { 288 } }, { 1, 0, { 289 } }, { 2, 0, { 290 } }, { 0, 1, { 296 } }, { 1, 1, { 297 } }, { 2, 1, { 298 } } },
          claim = { { 0, 0, { 288 } }, { 1, 0, { 289 } }, { 2, 0, { 290 } }, { 0, 1, { 296 } }, { 1, 1, { 297 } }, { 2, 1, { 298 } } },
          origin = { 0, 0 } },
        -- CLIFF BANKS (Phase 9): the brown ridge tiles are the SLANTED GROUND that
        -- carries a lower terrace up to a higher one (or a low crest between two
        -- level grounds).  No model: AdventureRedSetPieces builds each cell as a
        -- sloped surface whose edges take the floor height beside it, wearing the
        -- tile's own art from above.  329 east-west; 320 322 north-south; 312 314
        -- 315 316 328 330 ends and corners.  Left alone: the tree-on-cliff pieces
        -- (323 324 294 331), the steps (307..309) and 300.  `lift` is the crest
        -- height where both sides are level.
        -- NOT ON VIRIDIAN'S PAIR (secondary 02D4AC4): there the same ids are the mountain's rock, which the
        -- generic mountainside pass steps up course by course; as banks they came out as torn sloped scraps.
        -- VIRIDIAN'S MOUNTAIN (pair 02D4AC4): the same ridge tiles plus the mesa's own (321 the rock top, 313, 292 293
        -- 301 the corners and slopes, 77 the boulder-on-rock).  A wide mass of them stands as a PLATEAU (`mesa`, see
        -- AdventureRedSetPieces: the inside level at 24, the rim cell a one-cell slope); a one-cell ridge stays a crest.
        { name = "mesa", bank = { lift = 7, mesa = 24 }, secondary = { "02D4AC4" },
          match = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 321, 313, 292, 293, 301, 332, 305, 295, 194, 202, 203 } } },
          claim = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 321, 313, 292, 293, 301, 332, 305, 295, 194, 202, 203 } } },
          origin = { 0, 0 } },
        -- CINNABAR'S BROWN HILL is the same plateau; the black rocks lying on it (729) stand on its top (`rock`: a model on a bank cell)
        { name = "mesa", bank = { lift = 7, mesa = 24 }, secondary = { "02D4B6C" },
          match = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 321, 313, 292, 293, 301, 332 } } }, claim = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 321, 313, 292, 293, 301, 332 } } }, origin = { 0, 0 } },
        { name = "mesa", bank = { lift = 7, mesa = 24, mt = 321 }, rock = true, model = "boulder_dark", secondary = { "02D4B6C" },
          match = { { 0, 0, { 729 } } }, claim = { { 0, 0, { 729 } } }, origin = { 0, 0 } },
        { name = "bank", bank = { lift = 7 }, secondary = { "02D4AAC", "02D4B24", "02D4DC4" },
          match = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 194, 202, 203 } } },
          claim = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 300, 194, 202, 203 } } },
          origin = { 0, 0 } },
        -- A RIDGE ONE CELL WIDE in every other town and route: the drawn border between two floors of one level.  The volume pass stood it up
        -- as a wall two and three storeys high, with the stone stairs crossing it at its foot; it is the low crest it is on Route 1.  (`thin`:
        -- not where two cells of rock lie side by side both ways -- that is a mountain, and keeps its courses.)
        -- (`mass`: where it IS a mountain it is built in terraces, one for each contour line drawn; `top`: tiles never a ridge)
        { name = "bank", bank = { lift = 7, mesa = 24 }, thin = { [77] = true }, mass = true, top = { [321] = true, [313] = true },
          match = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 332, 300, 292, 293, 301, 295, 305, 321, 313 } } }, claim = { { 0, 0, { 329, 320, 322, 312, 314, 315, 316, 328, 330, 323, 324, 294, 331, 332, 300, 292, 293, 301, 295, 305, 321, 313 } } }, origin = { 0, 0 } },
        -- (a mountain's round shoulder over the sea; the same two tiles are the top of a sea rock, so only with rock below them)
        { name = "bank", bank = { lift = 7, mesa = 24 }, thin = { [329] = true, [320] = true, [322] = true, [312] = true, [314] = true, [315] = true, [316] = true, [328] = true, [330] = true, [323] = true, [324] = true, [294] = true, [331] = true, [332] = true, [300] = true, [292] = true, [293] = true, [301] = true, [295] = true, [305] = true, [321] = true, [313] = true, [77] = true, [278] = true, [279] = true }, wet = { [278] = 321, [279] = 321 }, mass = true, top = { [321] = true, [313] = true },
          match = { { 0, 0, { 278, 279 } }, { 0, 1, { 312, 313, 314, 320, 321, 322 } } }, claim = { { 0, 0, { 278, 279 } } }, origin = { 0, 0 } },
        -- the loose rocks on a mountain
        { name = "mesarock", bank = { lift = 7, mesa = 24, mt = 321 }, rock = true, model = "boulder",
          match = { { 0, 0, { 77 } } }, claim = { { 0, 0, { 77 } } }, origin = { 0, 0 } },
        -- ...and a sign standing on it
        { name = "mesarock", bank = { lift = 7, mesa = 24, mt = 321 }, rock = true, model = "plaque",
          match = { { 0, 0, { 88 } }, { 0, 1, { 321 } } }, claim = { { 0, 0, { 88 } } }, origin = { 0, 0 } },
        -- HOP LEDGES: the south-facing brown lip, modelled in Blender (a rounded crest,
        -- grass half rising to it, brown face falling to the ground, ends tapering).
        -- 187 west end, 201 middle, 188 east end; one cell each.
        { name = "ledge_w", model = "ledge_w", anyFloor = true,
          match = { { 0, 0, { 187 } } }, claim = { { 0, 0, { 187 } } }, origin = { 0, 0 } },
        { name = "ledge_m", model = "ledge_m", anyFloor = true,
          match = { { 0, 0, { 201 } } }, claim = { { 0, 0, { 201 } } }, origin = { 0, 0 } },
        { name = "ledge_e", model = "ledge_e", anyFloor = true,
          match = { { 0, 0, { 188 } } }, claim = { { 0, 0, { 188 } } }, origin = { 0, 0 } },
        -- MAILBOX (user: "a post box has its 2D layout laid out"): 97 (the box) over 96
        -- (the post).  The census gave 97 an upright 16 px box wearing the whole tile on
        -- every face and 96 a FLAT tile, so the post lay on the ground.  A Blender model
        -- (box on a post, the art on its front) replaces both.
        { name = "mailbox", model = "mailbox", anyFloor = true,
          match = { { 0, 0, { 97 } }, { 0, 1, { 96 } } },
          claim = { { 0, 0, { 97 } }, { 0, 1, { 96 } } }, origin = { 0, 0 } },
        -- FLOWER BEDS STOOD UP (user: "the flowers are broken near the lab's poles"): a
        -- flower cell (4 / 49) on a blocked strip beside the cliffs was built as an
        -- upright box with the flower art stretched down its sides.  Only where it was
        -- built upright (`upright`), it becomes sloped ground like the ridge beside it.
        -- PALE LAWN AND THE GRASS UNDER A CLIFF lie on the ground, also where nobody may walk (they stood up as green blocks)
        { name = "lawn", flat = true, shut = true, upright = true, open = true,
          match = { { 0, 0, { 21, 22, 23, 29, 30, 31, 37, 38, 39, 89 } } }, claim = { { 0, 0, { 21, 22, 23, 29, 30, 31, 37, 38, 39, 89 } } }, origin = { 0, 0 } },
        { name = "tallgrass", flat = true, like = true, shut = true, upright = true,
          match = { { 0, 0, { 54 } } }, claim = { { 0, 0, { 54 } } }, origin = { 0, 0 } },
        { name = "lawn", flat = true, dry = { 1, 2, 3, 4, 49 }, match = { { 0, 0, { -1 } } }, claim = { { 0, 0, { -1 } } }, origin = { 0, 0 } },
        { name = "bank", bank = { lift = 0 }, upright = true,
          match = { { 0, 0, { 4, 49 } } }, claim = { { 0, 0, { 4, 49 } } }, origin = { 0, 0 } },
        -- STONE STAIRS through a ridge (307 rail | 308 steps | 309 rail), and the metal
        -- PLAQUE sign (88): the census built the plaque as a 64 px column (floating in the
        -- air beside Oak's lab) and the stairs as blocks.  Blender models replace both.
        { name = "stairs", model = "stairs", anyFloor = true,
          match = { { 0, 0, { 307 } }, { 1, 0, { 308 } }, { 2, 0, { 309 } } },
          claim = { { 0, 0, { 307 } }, { 1, 0, { 308 } }, { 2, 0, { 309 } } }, origin = { 0, 0 } },
        -- (and flights of any other width, cell by cell: see STONE STEPS ON A HILL)
        { name = "steps", bank = { lift = 0, steps = "ns" }, anyFloor = true,
          match = { { 0, 0, { 307, 308, 309 } } }, claim = { { 0, 0, { 307, 308, 309 } } }, origin = { 0, 0 } },
        { name = "plaque", model = "plaque", anyFloor = true,
          match = { { 0, 0, { 88 } } }, claim = { { 0, 0, { 88 } } }, origin = { 0, 0 } },
        -- HALF A TREE CUT BY THE MAP EDGE: the border patch tiles 27/28 by
        -- the ring's own parity, so a 27 in a map's last column can meet a 27
        -- across the edge and match no tree.  Swept AFTER every other
        -- pattern (`remnant`), claimed with no model: the cell is painted as
        -- ground and the ring tree beside it stands over it.
        { name = "remnant", remnant = true,
          match = { { 0, 0, TREE } },
          claim = { { 0, 0, TREE } },
          origin = { 0, 0 } },
      },
    },
    ["08C7BF4"] = { floor = { 2, 17, 55, 59, 145, 169 }, setpieces = world2 },
    -- ==== INTERIORS (Phase 12c) ====================================================
    -- Furniture of Adventure Red's house and Pokemon Center rooms.  Primary 02D4BB4 is
    -- shared by four tileset pairs; a pattern that names ids >= 640 (a secondary's)
    -- carries `secondary`, so it fires only on the pair that gives those ids that art.
    -- The floor under a claimed cell is the flat tile beside it, from a list:
    -- the wood (`floor`), the rug under the TV, or N09's pale tiles (`anyFloor`).  Run BEFORE the 12b interior pass, which skips
    -- every cell a pattern took.
    ["02D4BB4"] = {
      setpieces = {
        -- POTTED PLANT: a round shrub (82 / 61, or 146 where the wall is behind it) over a
        -- purple pot (60 / 34); N09 draws its own shrubs (726 727 746 747) over the pot 734
        { name = "plant", model = "plant", anyFloor = true,
          match = { { 0, 0, { 82, 61, 146 } }, { 0, 1, { 60, 34 } } },
          claim = { { 0, 0, { 82, 61, 146 } }, { 0, 1, { 60, 34 } } }, origin = { 0, 0 } },
        { name = "plant", model = "plant", anyFloor = true, secondary = { "02D4BE4" },
          match = { { 0, 0, { 726, 727, 746, 747 } }, { 0, 1, { 734, 735 } } },   -- 735: the same pot against pale floor (Viridian)
          claim = { { 0, 0, { 726, 727, 746, 747 } }, { 0, 1, { 734, 735 } } }, origin = { 0, 0 } },
        -- THE POKE MART'S GLASS DISPLAY CASES (G05_N03, secondary 02D4BCC): 2 wide x 3 high, the lid on top.  The
        -- right-hand case is cut by the map edge, so its left half (the column 670 / 678 / 686) stands alone.
        { name = "showcase", model = "showcase", floor = { 641, 642, 643, 644, 648 }, secondary = { "02D4BCC" },
          match = { { 0, 0, { 670 } }, { 1, 0, { 671 } }, { 0, 1, { 678 } }, { 1, 1, { 679 } }, { 0, 2, { 686 } }, { 1, 2, { 687 } } },
          claim = { { 0, 0, { 670 } }, { 1, 0, { 671 } }, { 0, 1, { 678 } }, { 1, 1, { 679 } }, { 0, 2, { 686 } }, { 1, 2, { 687 } } },
          origin = { 0, 0 } },
        { name = "showcase_half", model = "showcase_half", floor = { 641, 642, 643, 644, 648 }, secondary = { "02D4BCC" },
          match = { { 0, 0, { 670 } }, { 0, 1, { 678 } }, { 0, 2, { 686 } } },
          claim = { { 0, 0, { 670 } }, { 0, 1, { 678 } }, { 0, 2, { 686 } } },
          origin = { 0, 0 } },
        -- THE MART'S COUNTERS (G05_N03, secondary 02D4BCC): the long glass-topped counter (cardboard box end 699, glass 681 682
        -- over the yellow base 688 689 690), the clerk's unit at its end (register 669 over the body 677 over the foot 685) and
        -- the low glass case in the room (680 682 over 688 690).  They stand as low boxes; the generic counter pass drew
        -- them as grey slabs with a raised slab at the register.
        { name = "martcounter", model = "martcounter", floor = { 641, 642, 643, 644, 648 }, secondary = { "02D4BCC" },
          match = { { 0, 0, { 699 } }, { 1, 0, { 681 } }, { 2, 0, { 682 } }, { 0, 1, { 688 } }, { 1, 1, { 689 } }, { 2, 1, { 690 } } },
          claim = { { 0, 0, { 699 } }, { 1, 0, { 681 } }, { 2, 0, { 682 } }, { 0, 1, { 688 } }, { 1, 1, { 689 } }, { 2, 1, { 690 } } },
          origin = { 0, 0 } },
        { name = "martregister", model = "martregister", floor = { 641, 642, 643, 644, 648 }, secondary = { "02D4BCC" },
          match = { { 0, 0, { 669 } }, { 0, 1, { 677 } }, { 0, 2, { 685 } } },
          claim = { { 0, 0, { 669 } }, { 0, 1, { 677 } }, { 0, 2, { 685 } } },
          origin = { 0, 0 } },
        { name = "martcase", model = "martcase", floor = { 641, 642, 643, 644, 648 }, secondary = { "02D4BCC" },
          match = { { 0, 0, { 680 } }, { 1, 0, { 682 } }, { 0, 1, { 688 } }, { 1, 1, { 690 } } },
          claim = { { 0, 0, { 680 } }, { 1, 0, { 682 } }, { 0, 1, { 688 } }, { 1, 1, { 690 } } },
          origin = { 0, 0 } },
        -- OAK'S LAB (N03): its shrubs (124 on the pale floor, 134 on the teal wall) over its pots (132, 133),
        -- stacked down the east wall.  The floor here is the pale secondary tiles, so any flat tile will do.
        { name = "plant", model = "plant", anyFloor = true,
          match = { { 0, 0, { 124, 134 } }, { 0, 1, { 132, 133 } } },
          claim = { { 0, 0, { 124, 134 } }, { 0, 1, { 132, 133 } } }, origin = { 0, 0 } },
        -- N09's pot at (0,4) has plain floor (750) where its shrub should be: the model stands on
        -- it with the shrub over that floor cell (claimed with it, painted as floor)
        { name = "plant", model = "plant", anyFloor = true, secondary = { "02D4BE4" },
          match = { { 0, 0, { 734 } }, { 0, -1, { 750 } } },
          claim = { { 0, -1, { 750 } }, { 0, 0, { 734 } } }, origin = { 0, -1 } },
        -- RED'S HOUSE STAIRS UP (N00): a flight seen from the side, climbing east along the wall
        { name = "stair_up", model = "stair_up", floor = WOOD,
          match = { { 0, 0, { 46 } }, { 1, 0, { 47 } }, { 0, 1, { 54 } }, { 1, 1, { 55 } },
                    { 0, 2, { 62 } }, { 1, 2, { 63 } } },
          claim = { { 0, 0, { 46 } }, { 1, 0, { 47 } }, { 0, 1, { 54 } }, { 1, 1, { 55 } },
                    { 0, 2, { 62 } }, { 1, 2, { 63 } } }, origin = { 0, 0 } },
        -- THE STAIRWELL IN RED'S ROOM (N01): the way down, a red curb round the steps
        { name = "stairwell", model = "stairwell", floor = WOOD,
          match = { { 0, 0, { 30 } }, { 1, 0, { 31 } }, { 0, 1, { 38 } }, { 1, 1, { 39 } } },
          claim = { { 0, 0, { 30 } }, { 1, 0, { 31 } }, { 0, 1, { 38 } }, { 1, 1, { 39 } } }, origin = { 0, 0 } },
        -- THE TV ON THE RUG (N01): its top 655 / 663 is placed by a map script over the rug
        { name = "tv", model = "tv", floor = RUG_C74, secondary = { "02D4C74" },
          match = { { 0, 0, { 655 } }, { 1, 0, { 663 } }, { 0, 1, { 646 } }, { 1, 1, { 647 } } },
          claim = { { 0, 0, { 655 } }, { 1, 0, { 663 } }, { 0, 1, { 646 } }, { 1, 1, { 647 } } }, origin = { 0, 0 } },
        -- RED'S PC (N01): the blue laptop on the desk's left end, 650 over 664
        { name = "pc", model = "pc", floor = WOOD_C74, secondary = { "02D4C74" },
          match = { { 0, 0, { 650 } }, { 0, 1, { 664 } } },
          claim = { { 0, 0, { 650 } }, { 0, 1, { 664 } } }, origin = { 0, 0 } },
        -- THE POKEMON CENTER STAIRS (N09, 5 x 5): a flight climbing north between two red rails with white
        -- end caps (12e); the 25 cells are claimed and painted as floor under the model
        (function()
          local rows = { { 656, 657, 657, 657, 658 }, { 680, 665, 665, 665, 681 }, { 680, 665, 665, 665, 681 },
                         { 664, 665, 665, 665, 666 }, { 672, 673, 673, 673, 674 } }
          local cells = {}
          for r, row in ipairs(rows) do
            for c, id in ipairs(row) do cells[#cells + 1] = { c - 1, r - 1, { id } } end
          end
          return { name = "pcstairs", model = "pcstairs", anyFloor = true, secondary = { "02D4BE4" },
                   match = cells, claim = cells, origin = { 0, 0 },
                   -- the player climbs it: nine treads over z 5..77, 30 px in all (see the model in params.json)
                   walk = { z0 = 5, z1 = 77, steps = 9, rise = 32 },
                   -- THE FLOOR THE STAIRS LEAD TO: the half of the room north of the booth, reachable only by them.
                   -- Cell rectangles { x0, y0, x1, y1 } relative to the model's NW cell; the booth's and the window
                   -- wall's slabs and the booth's side pillars stay on the lobby floor as the cliff between the two.
                   upper = { rise = 32, rects = { { 0, -12, 4, -1 }, { 5, -12, 10, -2 }, { 11, -12, 16, 0 } } } }
        end)(),
        -- THE TABLES WITH FOUR STOOLS ROUND THEM (N09, two: top 724/725 over its legs 732/733), and the terminal at
        -- the counter's end (monitor 753 over keypad 752) (12e); the stools beside the TVs stay as they are
        -- (the table's far edge is drawn in the two floor tiles 716/717 above its top, so the model claims them too)
        { name = "pctable", model = "pctable", floor = { 641, 642 }, secondary = { "02D4BE4" },
          match = { { 0, -1, { 716 } }, { 1, -1, { 717 } }, { 0, 0, { 724 } }, { 1, 0, { 725 } }, { 0, 1, { 732 } }, { 1, 1, { 733 } } },
          claim = { { 0, -1, { 716 } }, { 1, -1, { 717 } }, { 0, 0, { 724 } }, { 1, 0, { 725 } }, { 0, 1, { 732 } }, { 1, 1, { 733 } } },
          origin = { 0, -1 } },
        { name = "pcterm", model = "pcterm", floor = { 641, 642 }, secondary = { "02D4BE4" },
          match = { { 0, 0, { 753 } }, { 0, 1, { 752 } } },
          claim = { { 0, 0, { 753 } }, { 0, 1, { 752 } } }, origin = { 0, 0 } },
        -- THE POKEMON CENTER (N09): the healing machine (2 x 3, in the nurse's booth) and the blue PC
        -- desk with its laptop (2 x 2)
        { name = "healer", model = "healer", anyFloor = true, secondary = { "02D4BE4" },
          match = { { 0, 0, { 684 } }, { 1, 0, { 685 } }, { 0, 1, { 682 } }, { 1, 1, { 683 } },
                    { 0, 2, { 690 } }, { 1, 2, { 692 } } },
          claim = { { 0, 0, { 684 } }, { 1, 0, { 685 } }, { 0, 1, { 682 } }, { 1, 1, { 683 } },
                    { 0, 2, { 690 } }, { 1, 2, { 692 } } }, origin = { 0, 0 } },
        { name = "pcdesk", model = "pcdesk", anyFloor = true, secondary = { "02D4BE4" },
          match = { { 0, 0, { 758 } }, { 1, 0, { 766 } }, { 0, 1, { 762 } }, { 1, 1, { 764 } } },
          claim = { { 0, 0, { 758 } }, { 1, 0, { 766 } }, { 0, 1, { 762 } }, { 1, 1, { 764 } } }, origin = { 0, 0 } },
        -- RED'S BED (N01): armchair-like frame 651..653 over 659..661; the corner cells are floor (678 / 679: Hayden's two beds, side by side)
        { name = "bed", model = "bed", floor = WOOD_C74, secondary = { "02D4C74" },
          match = { { 0, 0, { 651 } }, { 1, 0, { 652 } }, { 2, 0, { 653, 678 } },
                    { 0, 1, { 659 } }, { 1, 1, { 660 } }, { 2, 1, { 661, 679 } } },
          claim = { { 0, 0, { 651 } }, { 1, 0, { 652 } }, { 2, 0, { 653, 678 } },
                    { 0, 1, { 659 } }, { 1, 1, { 660 } }, { 2, 1, { 661, 679 } } }, origin = { 0, 0 } },
      },
    },
  },
  -- tree-labelled ids that are deliberately left to another pass (the test
  -- asserts every OTHER tree/bush/trunk cell on every map is claimed)
  unclaimed = { [768] = "house roof under a crown edge", [783] = "house roof under a crown edge",
                [777] = "roof eave", [780] = "roof eave" },
}
-- every other room's potted plants, after the hand-measured patterns above
-- A SECONDARY TILE NUMBER MEANS SOMETHING ELSE IN EVERY TOWN: 725 is a boulder in Pallet and plain snow on the snowy route, where it stood
-- boulders all over the lake shore. The tree, boulder and remnant patterns above were measured in Pallet: their numbers from 640 up hold
-- there only, and everybody else gets the same pattern without them.
do
  local l, out = T.primaries["02D4A94"].setpieces, {}
  local function strip(cells)
    local r = {}
    for _, c in ipairs(cells or {}) do
      local k = {}; for _, id in ipairs(c[3]) do if id < 640 then k[#k + 1] = id end end
      if #k > 0 then r[#r + 1] = { c[1], c[2], k } end
    end
    return r
  end
  for _, q in ipairs(l) do
    if not q.secondary and (q.name == 'tree' or q.name == 'boulder' or q.name == 'remnant') then
      local a, b = {}, {}
      for k, v in pairs(q) do a[k] = v; b[k] = v end
      if q.name == 'boulder' then
        for _, k in ipairs({ 'match', 'claim' }) do local ids = { 57, 64 }; for _, id in ipairs(q[k][1][3]) do ids[#ids + 1] = id end; a[k] = { { 0, 0, ids } }; b[k] = a[k] end
      end
      a.secondary = { '02D4AAC' }; b.match, b.claim = strip(b.match), strip(b.claim)
      out[#out + 1] = a; out[#out + 1] = b
    else out[#out + 1] = q end
  end
  -- a row of trees along the water's edge: their tips are drawn on the shore above (175 181), their bodies are cells of their own
  table.insert(out, 1, { name = 'tree', model = 'tree', origin = { 0, 0 }, home = 1, match = { { 0, 0, { 182 } }, { 1, 0, { 183 } } },
    claim = { { 0, 0, { 182 } }, { 1, 0, { 183 } }, { 0, 1, { 9, 35 } }, { 1, 1, { 10, 36 } } } })
  T.primaries["02D4A94"].setpieces = out
end
-- THE SAME GYM IN THE OTHER NINE CITIES: four rows 444..479 of the primary's own art under a roof edge that differs from
-- town to town (claimed where it is there; the scene copy MAP_G01_N112 is cut off above it).
do
  local grid = { { 444, 445, 446, 447, 464, 465, 466 }, { 452, 453, 454, 455, 472, 473, 474 }, { 460, 461, 462, 463, 471, 467, 476 }, { 468, 469, 470, 475, 477, 478, 479 } }
  local q = { name = 'gymhall', model = 'gymhall', match = {}, claim = {}, origin = { 0, -1 },
              avoid = { { 3, -1, { 749 } } } }   -- (Viridian's has its own pattern above: matched twice, two Gyms stood in one place)
  for i, ids in ipairs({ { 436, 480, 658 }, { 437, 481, 666 }, { 429, 486, 671 }, { 438, 482, 669 }, { 439, 483, 670 } }) do q.claim[i] = { i, -1, ids } end
  for r, row in ipairs(grid) do for c, id in ipairs(row) do
    -- (its door is swapped while the story keeps it shut: 887 in Saffron)
    if id ~= 475 then q.match[#q.match + 1] = { c - 1, r - 1, { id } } end
    q.claim[#q.claim + 1] = { c - 1, r - 1, id == 475 and { 475, 887 } or { id } }
  end end
  local l = T.primaries['02D4A94'].setpieces; l[#l + 1] = q
end
-- Rind Island's marsh (the cyborgs' nest): mud and reeds nobody walks on, but ground, not a wall round the footbridge
thing('02D4B54', 'marsh', nil, { { 0, 0, { 688, 689, 690, 695, 696, 697, 698, 704, 705, 706, 712, 723, 780, 781 } } }, { flat = true })
for _, r in ipairs({ { '02D4B24', 679 }, { '02D4B54', 747 }, { '08A873C', 680 }, { '08A873C', 688 } }) do
  thing(r[1], 'boulder', r[1] == '02D4B24' and 'boulder_a' or r[1] == '02D4B54' and 'boulder_b' or 'boulder_c', { { 0, 0, { r[2] } } })
end
-- THE GATEHOUSES at the edge of nearly every town: ends and a middle that repeats (models: gen_setpieces.lua, GATEHOUSES)
do
  local function pat(name, match, claim, origin) return { name = name, model = name, match = match, claim = claim, origin = origin or { 0, 0 } } end
  local PLINTH = { 357, 339, 340, 359, 349, 350, 660, 662, 422, 423, 290, 291, 292 }
  -- east-west.  p = columns left to right, each { row, ids }; `m` marks the cells that must be there
  local function side(l, name, cols, need)
    local match, claim = {}, {}
    for x, col in ipairs(cols) do for y, ids in ipairs(col) do
      ids = type(ids) == 'table' and ids or { ids }
      if #ids > 0 then claim[#claim + 1] = { x - 1, y - 1, ids } end
      if need[x] and need[x][y] then match[#match + 1] = { x - 1, y - 1, ids } end
    end end
    table.insert(l, 1, pat(name, match, claim))
  end
  local a, b = T.primaries['02D4A94'].setpieces, world2
  local five = { true, true, true, true, true }
  side(a, 'gate_m', { { 338, 337, 257, 263, 345, PLINTH } }, { five })
  side(a, 'gate_w', { { {}, {}, 353, 351, 347, 349 }, { { 251, 687 }, 259, 256, 284, 336, PLINTH }, { 360, 368, 257, 263, 345, PLINTH } }, { nil, { nil, nil, true, true, true }, five })
  side(a, 'gate_e', { { 361, 369, 257, 263, 345, PLINTH }, { { 252, 762 }, 260, 258, 285, 344, PLINTH }, { {}, {}, 356, 354, 348, 350 } }, { five, { nil, nil, true, true, true } })
  side(b, 'gate2_m', { { 273, 281, 289, 297, 305, PLINTH } }, { five })
  side(b, 'gate2_w', { { {}, 250, 264, 272, 280, 290 }, { 243, 251, 259, 296, 304, PLINTH }, { 244, 260, 289, 297, 305, PLINTH } }, { nil, five, five })
  side(b, 'gate2_e', { { 245, 261, 289, 297, 305, PLINTH }, { 246, 254, 262, 298, 306, PLINTH }, { {}, 255, 278, 286, 235, 292 } }, { five, five })
  -- north-south: anchored on the first of the four building columns, the plinth's column to its left
  local EDGE = { 243, 244, 267, 268, 275, 276, 236, 282, 656, 657, 664, 665, 706, 707, 708, 709, 716, 717, 710, 711 }
  local function long(name, rows, first, need, l, edge)
    local match, claim = {}, {}
    for r, row in ipairs(rows) do
      for c, ids in ipairs(row) do ids = type(ids) == 'table' and ids or { ids }
        if #ids > 0 then claim[#claim + 1] = { c - 1, first + r - 1, ids } end
        if need[r] and (c == 2 or c == 3) then match[#match + 1] = { c - 1, first + r - 1, ids } end end
      claim[#claim + 1] = { -1, first + r - 1, edge or EDGE }; claim[#claim + 1] = { 4, first + r - 1, edge or EDGE }
    end
    table.insert(l or a, 1, pat(name, match, claim, { -1, first }))
  end
  local L, Rr = { 225, 362 }, { 235, 363 }
  long('gate_ns', { { L, 226, 234, Rr } }, 0, { true })
  long('gate_ns', { { { 259, 362 }, 368, 369, { 260, 363 } } }, 0, { true })          -- the longer front has one row more
  a[1].match[#a[1].match + 1] = { 1, 2, { 263 } }
  long('gate_n', { { 251, 360, 361, 252 }, { L, 226, 234, Rr } }, 0, { true, true })
  long('gate_s', { { { 259, 362, 256 }, { 368, 257 }, { 369, 257 }, { 260, 363, 258 } }, { { 256, 284 }, { 257, 263 }, { 257, 263 }, { 258, 285 } }, { 264, 265, 265, 266 }, { 283, 272, 273, 274 }, { { 718 }, 280, 281, 261 } }, 0, { true, true, true })
  local E2 = { 250, 255, 258, 263, 270, 271, 274, 279, 282 }
  long('gate2_ns', { { 251, 252, 253, 254 } }, 0, { true }, b, E2)
  long('gate2_n', { { 243, 244, 245, 246 }, { 251, 252, 253, 254 } }, 0, { true, true }, b, E2)
  long('gate2_s', { { 251, 260, 261, 254 }, { 259, 289, { 289, 70 }, 262 }, { 267, 268, 268, 269 }, { 275, 276, 277, 270 }, { { 283 }, 284, 285, { 283 } } }, 0, { true, true, true }, b, E2)
end
-- SIDE LEDGES AND LEDGE CORNERS (201 and its ends are above); and the department store's escalators
do
  local a = T.primaries['02D4A94'].setpieces
  for _, l in ipairs({ { 'ledge_side', 194 }, { 'ledge_top', 186 }, { 'ledge_outer', 202 }, { 'ledge_inner', 203 }, { 'ledge_innerw', 204 }, { 'ledge_sidew', 192 }, { 'ledge_outerw', 200 } }) do
    local c = { { 0, 0, { l[2] } } }
    table.insert(a, 1, { name = 'ledge', model = l[1], anyFloor = true, match = c, claim = c, origin = { 0, 0 } })
  end
  -- ROCK STAIRS ACROSS A RIDGE (190 191 top rail, 198 199 214 222 steps, 206 207 bottom rail): they climb sideways, from the ground on one
  -- side to the ground on the other.  The volume pass stood each one up as a square block.
  for _, mesa in ipairs({ true, false }) do
    local c = { { 0, 0, { 190, 198, 206, 214, 191, 199, 207, 222 } } }
    table.insert(a, 1, { name = 'sidestair', bank = { lift = 0, side = true, mesa = mesa and 24 or nil }, secondary = mesa and { '02D4AC4' } or nil, match = c, claim = c, origin = { 0, 0 } })
  end
  -- a stair or a cave mouth cut into the MIDDLE of a plateau lies on the plateau, not in a pit
  local pit = { lift = 7, mesa = 24 }
  local function inset(match, claim) table.insert(a, 1, { name = 'mesa', bank = pit, secondary = { '02D4AC4' }, match = match, claim = claim, origin = { 0, 0 } }) end
  local three = { { 0, 0, { 307 } }, { 1, 0, { 308 } }, { 2, 0, { 309 } } }
  inset({ three[1], three[2], three[3], { 1, 1, { 321 } } }, three)
  inset({ three[1], three[2], three[3], { 1, 1, { 308 } }, { 1, 2, { 321 } } }, three)
  inset({ { 0, 0, { 678 } }, { 1, 0, { 679 } }, { 1, 1, { 687 } }, { 0, 1, { 321 } } }, { { 0, 0, { 678 } }, { 1, 0, { 679 } }, { 2, 0, { 686 } }, { 1, 1, { 687 } } })
  -- plain grass nobody may walk on (the strip behind a ledge) is still grass: enclosed, the volume pass stood it up as a green cube
  -- ...and so is any other plain grass the map shuts in, on every map of both tilesets (`shut`: only where one cannot walk, at the
  -- level of the ground beside it, so a grassy terrace keeps its height)
  for _, l in ipairs({ { a, { 1, 2, 3, 34 } }, { world2, { 1, 2, 3, 55, 59, 8, 9, 10, 11, 12, 16, 17, 18, 24, 25, 26 } } }) do
    local g = { { 0, 0, l[2] } }
    l[1][#l[1] + 1] = { name = 'lawn', flat = true, shut = true, upright = true, open = true, remnant = true, match = g, claim = g, origin = { 0, 0 } }
  end
  -- CENTERS, MARTS AND SHOPS IN THE OTHER TOWNS: the same building where that town's street or trees are drawn into its top row
  local function where(name, secondary, alts)
    for _, q in ipairs(a) do if q.name == name and not q.town then
      local n = { name = name, model = q.model, secondary = secondary, match = {}, claim = {}, origin = q.origin, town = true }
      for _, k in ipairs({ 'match', 'claim' }) do for i, c in ipairs(q[k]) do
        local ids = {}; for _, id in ipairs(c[3]) do ids[#ids + 1] = id end
        for _, x in ipairs(alts) do if x[1] == c[1] and x[2] == c[2] then for j = 3, #x do ids[#ids + 1] = x[j] end end end
        n[k][i] = { c[1], c[2], ids }
      end end
      table.insert(a, 1, n); return
    end end
    error(name)
  end
  -- Pewter's and Saffron's Centers and Marts: every edge cell is drawn on the town's paving
  local function edges(l) local o = {}; for y, r in ipairs(l) do for x, id in ipairs(r) do if id ~= 0 then o[#o + 1] = { x - 1, y - 1, id } end end end; return o end
  where('center', { '02D4ADC' }, edges({ { 757, 758, 758, 758, 759 }, { 760, 0, 0, 0, 761 }, { 768, 0, 0, 0, 769 }, { 762, 0, 0, 0, 765 }, { 770, 771, 0, 772, 773 } })); a[1].home = 710
  where('center', { '02D4B9C' }, edges({ { 846, 847, 847, 847, 855 }, { 854, 0, 0, 0, 783 }, { 850, 0, 0, 0, 851 }, { 856, 0, 0, 0, 858 }, { 864, 865, 0, 866, 857 } })); a[1].home = 650
  where('center', { '02D4B0C', '02D4B3C' }, { { 1, 0, 145 }, { 2, 0, 145 }, { 3, 0, 145 }, { 4, 0, 655 } })
  where('center', { '02D4B24' }, { { 0, 0, 676 }, { 1, 0, 677 }, { 2, 0, 677 }, { 3, 0, 677 }, { 4, 0, 678 } })
  where('center', { '02D4B54' }, { { 0, 0, 672 }, { 1, 0, 673 }, { 2, 0, 673 }, { 3, 0, 673 }, { 4, 0, 674 } })
  where('center', { '02D4B6C' }, { { 0, 0, 664 }, { 1, 0, 672 }, { 2, 0, 671 }, { 3, 0, 672 } })
  where('martroof', { '02D4ADC' }, edges({ { 778, 0, 0, 767 }, { 776, 0, 0, 777 }, { 763, 0, 0, 764 }, { 774, 0, 775, 766 } })); a[1].home = 710
  where('martroof', { '02D4B9C' }, edges({ { 873, 0, 0, 870 }, { 869, 0, 0, 862 }, { 868, 0, 0, 863 }, { 867, 0, 872, 871 } })); a[1].home = 650
  where('martroof', { '02D4B24' }, { { 0, 0, 695 }, { 3, 0, 700 } })
  where('greenroof', { '02D4AC4' }, { { 0, 3, 775 }, { 1, 3, 729 } })
  -- PALLET'S HOUSE IN THE OTHER TOWNS: the same roof with that town's own street drawn into its corners, and one with a window
  -- where the door would be
  do
    local h
    for _, q in ipairs(a) do if q.name == 'house' and q.model == 'house' then h = q; break end end
    -- (`home`: the paving under it, where both its lower corners are drawn on that paving; the plain ones stay with the house on grass)
    local function town(secondary, alts, model, home)
      local q = { name = 'house', model = model, secondary = secondary, match = {}, claim = {}, origin = h.origin, home = home }
      for _, k in ipairs({ 'match', 'claim' }) do for i, c in ipairs(h[k]) do
        local ids = {}; for _, id in ipairs(c[3]) do ids[#ids + 1] = id end
        for _, x in ipairs(alts) do if x[1] == c[1] and x[2] == c[2] then if home and c[2] == 3 then ids = {} end; for j = 3, #x do ids[#ids + 1] = x[j] end end end
        if c[1] == 0 and c[2] == 3 then ids = model == 'house_shut' and { 458 } or ids end
        q[k][i] = { c[1], c[2], ids }
      end end
      table.insert(a, 1, q)
    end
    for _, m in ipairs({ 'house', 'house_shut' }) do
      for _, home in ipairs({ false, 650 }) do town({ '02D4B9C' }, { { -1, 0, 833 }, { 2, 0, 834 }, { -1, 2, 829 }, { 2, 2, 835 }, { -1, 3, 837 }, { 2, 3, 836 } }, m, home or nil) end
      town({ '02D4ADC' }, { { -1, 0, 742 }, { 2, 0, 756 }, { -1, 2, 747 }, { 2, 2, 749 }, { -1, 3, 748 }, { 2, 3, 750 } }, m)
    end
    town(nil, { { -1, 0, 432 }, { 2, 0, 435 } }, 'house_shut')
  end
  local function whole(name, rows)
    local c = {}
    for y, row in ipairs(rows) do for x, id in ipairs(row) do c[#c + 1] = { x - 1, y - 1, { id } } end end
    rooms[#rooms + 1] = { name = 'escalator', model = name, anyFloor = true, secondary = { '02D4ECC' }, match = c, claim = c, origin = { 0, 0 } }
  end
  -- the smashed stones on the burgled museum's floor: small heaps, not upright logs
  rooms[#rooms + 1] = { name = 'rubble', model = 'rubble', anyFloor = true, secondary = { '02D4C2C' }, match = { { 0, 0, { 767, 759 } } }, claim = { { 0, 0, { 767, 759 } } }, origin = { 0, 0 } }
  -- the ruin's bare floor, where the map lets nobody walk: blank slabs stood up out of it
  local ruin = { { 0, 0, { 641, 649 } } }
  rooms[#rooms + 1] = { name = 'lawn', flat = true, shut = true, upright = true, open = true, remnant = true, secondary = { '02D4ECC' }, match = ruin, claim = ruin, origin = { 0, 0 } }
  -- the grey sea rocks of the first tileset (one with a white face, one round), in the water and not on a block of it; and the brown
  -- one on a frozen sea
  for i, r in ipairs({ { 317, 318, 325, 326 }, { 278, 279, 286, 287 } }) do
    local c = { { 0, 0, { r[1] } }, { 1, 0, { r[2] } }, { 0, 1, { r[3] } }, { 1, 1, { r[4] } } }
    table.insert(a, 1, { name = 'searock', model = 'searock_grey' .. i, water = true, match = c, claim = c, origin = { 0, 0 } })
  end
  -- a street laid in the room tileset, under a tall building: it took the building's height
  local street = { { 0, 0, { 720, 721, 728, 729, 363 } } }
  rooms[#rooms + 1] = { name = 'street', flat = true, tread = true, upright = true, open = true, secondary = { '02D4B9C' }, match = street, claim = street, origin = { 0, 0 } }
  whole('escal_up', { { 142, 142, 202 }, { 141, 209, 210 }, { 758, 757, 55 }, { 766, 765, 63 } })
  whole('escal_down', { { 736, 737 }, { 744, 745 } })
end
for _, q in ipairs(shared) do
  -- (before the catch-all `remnant`, which is swept last anyway)
  for _, k in ipairs({ "02D4A94", "08C7BF4", "02D4BB4" }) do
    if k ~= "02D4BB4" or q.secondary[1] == '02D4EFC' or q.secondary[1] == '08A0A44' then local l = T.primaries[k].setpieces; l[#l + 1] = q end
  end
end
-- THE LOWER HALF OF AN EXIT MAT (26, 27, 28: the edge of the room, half black) lies level with the floor. The volume pass raised it into
-- a wall wearing the mat's stripes, so every door mat hung in pieces under the room (and the black below it, where another room follows). Only the rooms with no `interiors` list need it.
rooms[#rooms + 1] = { name = 'matfoot', anyFloor = true, flat = true, shut = true, origin = { 0, 0 }, match = { { 0, 0, { 26, 27, 28 } } }, claim = { { 0, 0, { 26, 27, 28 } }, { 0, 1, { 8 } }, { 0, 2, { 8 } } },
  secondary = { '02D4B84', '02D4C2C', '02D4C44', '02D4C5C', '02D4CA4', '02D4CEC', '02D4D04', '02D4D1C', '02D4D34', '02D4D4C', '02D4D64', '02D4D7C', '02D4D94', '02D4E6C', '02D4E9C', '02D4EB4', '02D4ECC', '02D4EFC', '02D4F14', '02D4F2C', '02D4F44', '02D4F5C', '02D4F74', '02D4F8C', '02D4FA4', '02D5034', '02D50C4', '08A0A44' } }
-- THE STATUES beside gym doors and in halls: ears / body / plinth stacked in three rows (two for the museum's). The first list is the
-- top cell in its variants (the art behind the ears differs)
for _, r in ipairs({
  { '02D4CA4', 'ca4', { 667, 647 }, 655, 663 }, { '02D4CBC', 'cbc', { 657, 658 }, { 665, 666 }, 673 }, { '02D4CEC', 'cec', { 698 }, 697, 696 },
  { '02D4D04', 'd04', { 647, 654 }, { 645, 655 }, 653 }, { '02D4D04', 'd04b', { 689 }, 682, 690 }, { '02D4D1C', 'd1c', { 720, 723 }, 721, 722 },
  { '02D4D34', 'd34', { 696 }, 697, 698 }, { '02D4D4C', 'd4c', { 701 }, 700, 699 }, { '02D4D64', 'd64', { 658 }, 657, 665 },
  { '02D4D7C', 'd7c', { 657, 666 }, 656, 664 }, { '02D4E84', 'e84', { 647, 709 }, { 646, 710 }, 645 }, { '02D50C4', '0c4', { 724 }, 723, 731 },
  { '02D4CBC', 'bust', { 659 }, 667, 673 }, { '02D4CBC', 'bust2', { 660 }, 668, 673 },
  { '02D4F2C', 'eared', { 720 }, 676 }, { '02D4F2C', 'eared2', { 670, 672, 674 }, 680 },
}) do
  local g = {}
  for i = 3, #r do g[#g + 1] = { 0, i - 3, type(r[i]) == 'table' and r[i] or { r[i] } } end
  table.insert(rooms, 1, { name = 'statue', model = 'statue_' .. r[2], anyFloor = true, secondary = { r[1] }, match = g, claim = g, origin = { 0, #g - 1 } })
end
-- the same for the mats at the SIDE doors of the gate houses between routes and towns: their outer column hangs over the black
local side = { { 0, 0, { 649, 657, 665, 652, 660, 668 } } }
rooms[#rooms + 1] = { name = 'matfoot', anyFloor = true, flat = true, shut = true, origin = { 0, 0 }, match = side, claim = side, secondary = { '02D4E84' } }
-- the ship's corridors and cabins: the near side of a room is only a thin trim on the floor's edge; standing up as a wall it hid the cabins' mats
local trim = { { 0, 0, { 645, 646, 649, 659, 660 } } }
rooms[#rooms + 1] = { name = 'matfoot', anyFloor = true, flat = true, shut = true, origin = { 0, 0 }, match = trim, claim = trim, secondary = { '02D4D94' } }
-- the gate houses' floor squares lie flat behind the counters too, where nobody walks
rooms[#rooms + 1] = { name = 'floor', flat = true, shut = true, upright = true, open = true, remnant = true, secondary = { '02D4E84' },
                      match = { { 0, 0, { 641, 642 } } }, claim = { { 0, 0, { 641, 642 } } }, origin = { 0, 0 } }
-- the staircases of the gate houses' two floors, and the ship's
for _, r in ipairs({ { '02D4E84', 'stair_gate', { { 694, 695 }, { 697, 55 }, { 698, 63 } } }, { '02D4D94', 'stair_ship', { { 670, 671 }, { 678, 679 }, { 686, 687 } } } }) do
  local q = block('stair_up', r[2], r[3]); q.secondary, q.anyFloor = { r[1] }, true
  if r[1] == '02D4E84' then q.claim[#q.claim + 1] = { 1, -1, { 696 } } end
  table.insert(rooms, 1, q)
end
-- VIRIDIAN'S GREEN-ROOFED HOUSE on the second primary, four wide or six; its top row is the roof's edge on the ground behind
for _, r in ipairs({ { 'greenroof2', 214 }, { 'greenroof2_shut', 832 }, { 'greenroof2_wide', 214, 1 }, { 'greenroof2_wide_shut', 832, 1 } }) do
  local w, d = r[3], r[2]
  local q = block('greenroof', r[1], w and { { 704, 705, 706, 706, 706, 707 }, { 712, 713, 714, 714, 714, 715 }, { 804, 721, 722, 722, 722, 806 }, { 812, d, 730, 729, 730, 814 } }
                                      or { { 704, 705, 706, 707 }, { 712, 713, 714, 715 }, { 804, 721, 722, 806 }, { 812, d, 730, 814 } })
  q.secondary, q.home = { '02D4AC4' }, 2
  for x = 0, w and 5 or 3 do q.claim[#q.claim + 1] = { x, -1, { 796, 797, 798, 799, 800, 801, 802, 803, 815, 818, 819, 820, 821 } } end
  world2[#world2 + 1] = q
end
-- the Gym's sign stood as a pillar as high as whatever rose behind it
table.insert(T.primaries['02D4A94'].setpieces, 1, { name = 'gymsign', model = 'gymsign', anyFloor = true, match = { { 0, 0, { 215 } }, { 0, 1, { 223 } } },
                                                   claim = { { 0, 0, { 215 } }, { 0, 1, { 223 } } }, origin = { 0, 0 } })
-- (it and the mailbox are drawn on grass; beside a road they took the road's edge for their floor)
for _, q in ipairs(T.primaries['02D4A94'].setpieces) do if not q.home and (q.name == 'gymsign' or q.name == 'mailbox') then q.home = 1 end end
-- CELADON'S OWN BUILDINGS (secondary 02D4B3C, on either outdoor primary)
do
  local function rows(from, w, h, swap) local o = {}; for y = 0, h - 1 do o[y + 1] = {}; for x = 0, w - 1 do local id = from + y * 8 + x; o[y + 1][x + 1] = swap[id] or id end end return o end
  local flats = { { 641, 642, 643, 644, 646, 642, 643, 644, 645 }, { 649, 650, 651, 652, 654, 650, 651, 652, 653 }, { 657, 658, 659, 660, 662, 658, 659, 660, 661 },
                  { 665, 666, 667, 668, 670, 666, 667, 668, 669 }, { 673, 674, 675, 676, 678, 674, 71, 676, 677 } }
  local list = { block('flats', 'flats_one', { { 797, 798, 806, 799, 807 }, { 812, 650, 651, 652, 813 }, { 820, 658, 659, 660, 821 }, { 828, 666, 667, 668, 829 }, { 811, 674, 675, 676, 805 } }),
                 block('flats', 'flats', flats, 71), block('hotel', 'hotel', rows(680, 6, 7, { [732] = 8 }), 8), block('hotel', 'hotel2', rows(680, 6, 7, { [728] = 837, [732] = 189, [733] = 831 }), 189), block('arcade', 'arcade', rows(744, 7, 5, { [779] = 8 }), 8),
                 block('arcade', 'arcade_small', { { 734, 745, 749, 750 }, { 760, 761, 765, 766 }, { 768, 769, 773, 774 }, { 776, 777, 777, 782 } }) }
  for _, k in ipairs({ 'match', 'claim' }) do for _, c in ipairs(list[2][k]) do if c[3][1] == 643 and c[1] == 6 then c[3] = { 643, 656 } end end end
  -- (the hotel's top edge has the street or the grass behind it)
  local top = { { 680, 845 }, { 681, 846 }, { 682, 847 }, { 683, 853 }, { 684 }, { 685, 854, 855 } }
  for _, q in ipairs(list) do if q.name == 'hotel' then
    for i = #q.match, 1, -1 do if q.match[i][2] == 0 then table.remove(q.match, i) end end
    for _, c in ipairs(q.claim) do if c[2] == 0 then c[3] = top[c[1] + 1] end end
  end end
  for _, q in ipairs(list) do q.secondary, q.anyFloor = { '02D4B3C' }, true; for _, l in ipairs({ T.primaries['02D4A94'].setpieces, world2 }) do table.insert(l, 1, q) end end
end
-- CITRON ISLAND'S SUMMIT (secondary 02D4FEC): the night sky, its stars and the red moon are blocked cells like the rock; joined to it
-- they made one mass with the sky painted over all of it. The sky lies behind the hill, and the slope below the ledge falls away
-- from the walker: neither rises. The terraces
-- are drawn from the front with their edges in the picture, so they lie as drawn too.
for _, r in ipairs({ { { 728, 729, 730, 736, 737, 738, 744, 745, 746, 752, 753, 754, 734, 735, 643,
                          651, 652, 650, 653, 654, 659, 704, 712, 672, 673, 690, 691, 692, 698, 700 } } }) do
  local c = { { 0, 0, r[1] } }
  table.insert(T.primaries['02D4A94'].setpieces, 1, { name = 'sky', flat = true, shut = true, anyFloor = true, secondary = { '02D4FEC' }, rows = { MAP_G16_N04 = r[2] or 0 }, match = c, claim = c, origin = { 0, 0 } })
end
-- THE POKEMON CENTER (02D4BE4): its cushions, the balcony over the nurse's booth, and the narrow flight of the smaller ones
do
  local function one(name, id) local c = { { 0, 0, { id } } }; rooms[#rooms + 1] = { name = 'stool', model = name, floor = { 641, 642 }, secondary = { '02D4BE4' }, match = c, claim = c, origin = { 0, 0 } } end
  one('pccushion_blue', 748); one('pccushion_yellow', 749)
  local rows = { { 694, 695, 695, 695, 695, 695, 695, 704 }, { 686, 703, 687, 703, 687, 703, 687, 705 }, { 686, 643, 644, 698, 699, 643, 644, 705 }, { 686, 659, 0, 0, 652, 651, 647, 706, 695, 695, 695, 695, 695 },
                 { 0, 0, 0, 0, 0, 0, 0, 703, 687, 703, 687, 703, 687 }, { 0, 0, 0, 0, 0, 0, 0, 643, 755, 756, 644, 643, 644 }, { 0, 0, 0, 0, 0, 0, 0, 0, 652, 651 } }
  local c = {}; for y, r in ipairs(rows) do for x, id in ipairs(r) do if id ~= 0 then c[#c + 1] = { x - 1, y - 1, { id } } end end end
  rooms[#rooms + 1] = { name = 'balcony', model = 'pcbalcony', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = c, claim = c, origin = { 0, 0 } }
  local function block(rows, sets) local o = {}; for y, r in ipairs(rows) do for x, id in ipairs(r) do o[#o + 1] = { x - 1, y - 1, sets and sets[id] or { id } } end end; return o end
  c = { { 0, 0, { 754 } } }
  rooms[#rooms + 1] = { name = 'pcterm', model = 'pccounterend', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = { { 0, 0, { 754 } }, { 0, 1, { 753 } } }, claim = c, origin = { 0, 0 } }
  rooms[#rooms + 1] = { name = 'pcterm', model = 'pccounterend', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = { { 0, 0, { 647 } }, { 0, 1, { 754 } } }, claim = { { 0, 0, { 647 } } }, origin = { 0, 0 } }
  c = block({ { 656, 657, 657, 658 }, { 680, 665, 665, 681 }, { 680, 665, 665, 681 }, { 664, 665, 665, 666 }, { 672, 673, 673, 674 } })
  rooms[#rooms + 1] = { name = 'pcstairs', model = 'pcstairs_four', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = c, claim = c, origin = { 0, 0 }, walk = { z0 = 5, z1 = 77, steps = 9, rise = 32 },
                        upper = { rise = 32, rects = { { 0, -15, 3, -1 }, { 4, -15, 16, 0 } } } }
  local glass, w1, w2 = { 687, 703 }, { 643, 644, 768, 769, 770 }, { 651, 652, 746, 776, 777, 778 }
  local long = {}
  for x = 0, 12 do long[#long + 1] = { x, 0, { 695 } }; long[#long + 1] = { x, 1, glass }; long[#long + 1] = { x, 2, w1 }; long[#long + 1] = { x, 3, w2 } end
  local three = block({ { 768, 769, 770 }, { 776, 777, 778 }, { 784, 785, 786 }, { 792, 793, 794 } })
  rooms[#rooms + 1] = { name = 'balcony', model = 'pcbalcony_long', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = long, claim = long, origin = { 0, 0 } }
  rooms[#rooms + 1] = { name = 'pcmachine', model = 'pcmachine', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = three, claim = three, origin = { 0, 0 } }
  c = {}; for y, r in ipairs({ { 0, 363, 0 }, { 680, 665, 681 }, { 680, 665, 681 }, { 664, 665, 666 }, { 672, 673, 674 } }) do for x, id in ipairs(r) do if id ~= 0 then c[#c + 1] = { x - 1, y - 1, { id } } end end end
  rooms[#rooms + 1] = { name = 'pcstairs', model = 'pcstairs_slim', anyFloor = true, home = 641, secondary = { '02D4BE4' }, match = c, claim = c, origin = { 0, 0 }, walk = { z0 = 16, z1 = 76, steps = 6, rise = 16 } }
end
-- PRISON BARS (02D4ECC): a front of posts, the same with a side row behind it, and the side rows
do
  local FOOT = { 888, 891, 914 }
  local function bars(model, match, claim, home) rooms[#rooms + 1] = { name = 'jailbars', model = model, anyFloor = true, home = home or 641, secondary = { '02D4ECC' }, match = match, claim = claim or match, origin = { 0, 0 } } end
  bars('jail_corner', { { 0, 0, { 912 } }, { 0, 1, FOOT } })
  bars('jail_front', { { 0, 0, { 883 } }, { 0, 1, FOOT } }, nil, 649)
  bars('jail_front', { { 0, 0, { 880 } }, { 0, 1, FOOT } })
  bars('jail_side', { { 0, 0, { 915 } } }); bars('jail_side', { { 0, 0, { 913 } } }, nil, 649)
  bars('jail_row', { { 0, -1, { 888 } }, { 0, 0, { 888 } } }, { { 0, 0, { 888 } } })
end
-- THE BIG TABLES, cell by cell (tables.lua)
do
  local tb = dofile('tools/adventure_red/voxel/tables.lua')
  local secs = {}; for sec in pairs(tb.white) do secs[#secs + 1] = sec end; table.sort(secs)
  for _, sec in ipairs(secs) do
    local ids = {}; for id in pairs(tb.white[sec]) do ids[#ids + 1] = id end; table.sort(ids)
    for _, id in ipairs(ids) do
      local c = { { 0, 0, { id } } }
      rooms[#rooms + 1] = { name = 'bigtable', model = 'table_' .. sec:sub(-3):lower() .. '_' .. id, anyFloor = true, home = 'walk', secondary = { sec }, match = c, claim = c, origin = { 0, 0 } }
    end
  end
  for _, d in ipairs(tb.desk) do
    rooms[#rooms + 1] = { name = 'labdesk', model = 'desk_c8c_' .. d[1], anyFloor = true, home = 122, secondary = { '02D4C8C' }, match = { { 0, 0, { d[1] } }, { 0, 1, { d[2] } } }, claim = { { 0, 0, { d[1] } } }, origin = { 0, 0 } }
  end
end
-- KANTO'S ONE-OFF BUILDINGS (buildings.lua): the drawing's own tiles, or what a town draws there instead (`edge`: seen on the maps, see
-- building_edges.lua)
do
  local dir = 'tools/adventure_red/voxel/'
  local edges = dofile(dir .. 'building_edges.lua')
  for n, b in ipairs(dofile(dir .. 'buildings.lua').list) do
    for _, key in ipairs({ '02D4A94', '08C7BF4' }) do
      local q = { name = 'townhouse', model = b.name, secondary = { b.secondary }, anyFloor = true, water = b.water, match = {}, claim = {}, origin = { 0, 0 }, home = b.home, rowHome = b.rowHome }
      for y, row in ipairs(b.win) do for x, id in ipairs(row) do if id ~= 0 then
        local ids = { id }; for _, e in ipairs((edges[n] or {})[y * 100 + x] or {}) do ids[#ids + 1] = e end
        q.match[#q.match + 1] = { x - 1, y - 1, ids }; q.claim[#q.claim + 1] = { x - 1, y - 1, ids }
      end end end
      table.insert(T.primaries[key].setpieces, 1, q)
    end
  end
end
-- laptops, servers, cabinets, crates (furniture.lua): before the tables, which would take the cells under them
do local l = dofile('tools/adventure_red/voxel/furniture.lua').patterns(); for i = #l, 1, -1 do table.insert(rooms, 1, l[i]) end end
for _, q in ipairs(dofile('tools/adventure_red/voxel/furniture.lua').late()) do rooms[#rooms + 1] = q end
for _, q in ipairs(rooms) do local l = T.primaries["02D4BB4"].setpieces; l[#l + 1] = q end
-- THE SAME MOUNTAINS IN THE LATER SHEET (08C7BF4), and the red, the teal and the snowy rock of its secondaries: terraces, ridges and loose rocks
-- as on the first sheet (which tiles are flat rock, steps ...: `rockSheet` in AdventureRedSetPieces.lua)
do
  local brown = { 5, 6, 7, 13, 14, 15, 21, 22, 23, 27, 28, 32, 33, 34, 35, 171, 179, 240, 241, 293, 294, 312, 313, 320, 321, 328, 329, 336, 337, 434, 435, 459, 460, 467, 468, 502, 503 }
  local red = { 730, 731, 732, 733, 734, 736, 737, 738, 739, 740, 741, 742, 744, 745, 747, 748, 752, 753 }
  local teal = { 818, 819, 820, 821, 822, 823, 826, 827, 828, 829, 830, 834, 835, 836, 837, 838, 839, 840 }
  local hull = { 842, 843, 871, 873, 875, 879, 880, 881, 882, 888, 890, 894 }      -- (the wreck on the sea bed)
  local snow = { 726, 727, 736, 738, 744, 746, 752, 753, 754, 705, 707, 828, 830, 832, 840, 671, 672, 673, 680, 681, 690, 759, 810, 811 }
  local function add(primary, sec, sets, rocks, top)
    local ids, thin, tops = {}, {}, {}
    for _, l in ipairs(sets) do for _, id in ipairs(l) do ids[#ids + 1] = id; thin[id] = true end end
    for _, id in ipairs(top) do tops[id] = true end
    for _, r in ipairs(rocks) do for _, id in ipairs(r[1]) do thin[id] = true end end
    local c, l = { { 0, 0, ids } }, T.primaries[primary].setpieces
    for _, r in ipairs(rocks) do
      local rc = { { 0, 0, r[1] } }
      table.insert(l, 1, { name = 'mesarock', bank = { lift = 7, mesa = 24, mt = r[2] }, rock = true, model = r[3], secondary = sec, match = rc, claim = rc, origin = { 0, 0 } })
    end
    l[#l + 1] = { name = 'bank', bank = { lift = 7, mesa = 24 }, secondary = sec, thin = thin, mass = true, top = tops, match = c, claim = c, origin = { 0, 0 } }
  end
  local n = '08C7BF4'
  add(n, { '02D4B6C' }, { brown, red }, { { { 735 }, 739, 'boulder_dark' }, { { 31 }, 14, 'boulder2' } }, { 14, 739 })
  add(n, { '02D4D94' }, { brown, teal, hull }, { { { 846 }, 827, 'boulder_teal' } }, { 14, 827, 871, 875, 879 })
  add('02D4A94', { '02D4D94' }, { teal }, { { { 846 }, 827, 'boulder_teal' } }, { 827 })
  add(n, { '02D4E24' }, { brown, snow }, { { { 704 }, 671, 'boulder_snow' }, { { 31 }, 14, 'boulder2' } }, { 14, 671, 672, 673, 680, 681, 690, 759, 810, 811 })
  add(n, nil, { brown }, { { { 31 }, 14, 'boulder2' } }, { 14 })
  local function mouth(model, sec, i)
    local c = { { 0, 0, { i } }, { 1, 0, { i + 1 } }, { 2, 0, { i + 2 } }, { 0, 1, { i + 8 } }, { 1, 1, { i + 9 } }, { 2, 1, { i + 10 } } }
    table.insert(T.primaries[n].setpieces, 1, { name = 'cavemouth', bank = { lift = 0, mesa = 24, mouth = true }, rock = true, model = model, secondary = sec, match = c, claim = c, origin = { 0, 0 } })
  end
  mouth('cavemouth2', nil, 61); mouth('cavemouth_red', { '02D4B6C' }, 749)
  local st = dofile('tools/adventure_red/voxel/furniture.lua').stones(); for i = #st, 1, -1 do table.insert(T.primaries[n].setpieces, 1, st[i]) end
end
-- plain grass is tile 1 of the first outdoor sheet and tile 2 of the second: what both share stood on a strip of garbled tiles there
do
  local l = T.primaries['08C7BF4'].setpieces
  for i, q in ipairs(l) do if q.home == 1 then local c = {}; for k, v in pairs(q) do c[k] = v end; c.home = 2; l[i] = c end end
end
-- THE LINER'S DECK: the whole drawing is one model standing in the sea, and people walk 40 px over it
do
  local c = { { 0, 8, { 408 } }, { 17, 0, { 787 } }, { 18, 0, { 788 } }, { 19, 0, { 788 } }, { 20, 0, { 788 } }, { 21, 0, { 788 } }, { 22, 0, { 788 } }, { 23, 0, { 788 } }, { 7, 1, { 755 } }, { 8, 1, { 757, 808 } }, { 9, 1, { 757, 809 } }, { 10, 1, { 757, 808 } }, { 11, 1, { 757, 809 } }, { 12, 1, { 757 } }, { 13, 1, { 757 } }, { 14, 1, { 757 } }, { 15, 1, { 757 } }, { 16, 1, { 786 } }, { 17, 1, { 785 } }, { 18, 1, { 789 } }, { 19, 1, { 792 } }, { 20, 1, { 792 } }, { 21, 1, { 792 } }, { 22, 1, { 792 } }, { 23, 1, { 792 } }, { 4, 2, { 750 } }, { 5, 2, { 751 } }, { 6, 2, { 753 } }, { 7, 2, { 754 } }, { 8, 2, { 756, 802 } }, { 9, 2, { 756, 803 } }, { 10, 2, { 756, 810 } }, { 11, 2, { 756, 811 } }, { 12, 2, { 756, 812 } }, { 13, 2, { 756, 813 } }, { 14, 2, { 756 } }, { 15, 2, { 795 } }, { 16, 2, { 784 } }, { 17, 2, { 782 } }, { 18, 2, { 791 } }, { 19, 2, { 794 } }, { 20, 2, { 794 } }, { 21, 2, { 794 } }, { 22, 2, { 794 } }, { 23, 2, { 794 } }, { 2, 3, { 745 } }, { 3, 3, { 746 } }, { 4, 3, { 748 } }, { 5, 3, { 749 } }, { 6, 3, { 752 } }, { 7, 3, { 718 } }, { 8, 3, { 718, 802 } }, { 9, 3, { 718, 803 } }, { 10, 3, { 718, 814 } }, { 11, 3, { 718, 814 } }, { 12, 3, { 718, 810 } }, { 13, 3, { 718, 811 } }, { 14, 3, { 718, 814 } }, { 15, 3, { 783 } }, { 16, 3, { 781 } }, { 17, 3, { 782 } }, { 18, 3, { 791 } }, { 19, 3, { 113 } }, { 20, 3, { 113 } }, { 21, 3, { 113 } }, { 22, 3, { 113 } }, { 23, 3, { 113 } }, { 1, 4, { 742 } }, { 2, 4, { 744 } }, { 3, 4, { 743 } }, { 4, 4, { 747 } }, { 5, 4, { 718 } }, { 6, 4, { 718 } }, { 7, 4, { 718 } }, { 8, 4, { 718, 810 } }, { 9, 4, { 718, 811 } }, { 10, 4, { 718, 814 } }, { 11, 4, { 718 } }, { 12, 4, { 718, 814 } }, { 13, 4, { 718, 814 } }, { 14, 4, { 718, 814 } }, { 15, 4, { 797 } }, { 16, 4, { 781 } }, { 17, 4, { 782 } }, { 18, 4, { 791 } }, { 19, 4, { 113 } }, { 20, 4, { 113 } }, { 21, 4, { 113 } }, { 22, 4, { 113 } }, { 23, 4, { 113 } }, { 1, 5, { 741 } }, { 2, 5, { 718 } }, { 3, 5, { 718 } }, { 4, 5, { 718 } }, { 5, 5, { 718 } }, { 6, 5, { 718 } }, { 7, 5, { 718 } }, { 8, 5, { 718, 814 } }, { 9, 5, { 718, 814 } }, { 10, 5, { 718, 814 } }, { 11, 5, { 718 } }, { 12, 5, { 718 } }, { 13, 5, { 718 } }, { 14, 5, { 718 } }, { 15, 5, { 798 } }, { 16, 5, { 781 } }, { 17, 5, { 782 } }, { 18, 5, { 791 } }, { 19, 5, { 113 } }, { 20, 5, { 113 } }, { 21, 5, { 113 } }, { 22, 5, { 113 } }, { 23, 5, { 113 } }, { 1, 6, { 739 } }, { 2, 6, { 718 } }, { 3, 6, { 718 } }, { 4, 6, { 718 } }, { 5, 6, { 718 } }, { 6, 6, { 718 } }, { 7, 6, { 718 } }, { 8, 6, { 718 } }, { 9, 6, { 718 } }, { 10, 6, { 718 } }, { 11, 6, { 718 } }, { 12, 6, { 718 } }, { 13, 6, { 718 } }, { 14, 6, { 718 } }, { 15, 6, { 799 } }, { 16, 6, { 781 } }, { 17, 6, { 782 } }, { 18, 6, { 790 } }, { 19, 6, { 793 } }, { 20, 6, { 793 } }, { 21, 6, { 793 } }, { 22, 6, { 793 } }, { 23, 6, { 793 } }, { 1, 7, { 738 } }, { 2, 7, { 737 } }, { 3, 7, { 735 } }, { 4, 7, { 718 } }, { 5, 7, { 718 } }, { 6, 7, { 718 } }, { 7, 7, { 718 } }, { 8, 7, { 718 } }, { 9, 7, { 718 } }, { 10, 7, { 718 } }, { 11, 7, { 718 } }, { 12, 7, { 718 } }, { 13, 7, { 718 } }, { 14, 7, { 718 } }, { 15, 7, { 796 } }, { 16, 7, { 778 } }, { 17, 7, { 780 } }, { 18, 7, { 779 } }, { 19, 7, { 779 } }, { 20, 7, { 779 } }, { 21, 7, { 779 } }, { 22, 7, { 779 } }, { 23, 7, { 779 } }, { 1, 8, { 769 } }, { 2, 8, { 736 } }, { 3, 8, { 734 } }, { 4, 8, { 732 } }, { 5, 8, { 733 } }, { 6, 8, { 718 } }, { 7, 8, { 718 } }, { 8, 8, { 718 } }, { 9, 8, { 718, 804 } }, { 10, 8, { 718, 805 } }, { 11, 8, { 718 } }, { 12, 8, { 718 } }, { 13, 8, { 718, 804 } }, { 14, 8, { 718, 805 } }, { 15, 8, { 775 } }, { 16, 8, { 774 } }, { 17, 8, { 776 } }, { 18, 8, { 801 } }, { 19, 8, { 801 } }, { 20, 8, { 801 } }, { 21, 8, { 801 } }, { 22, 8, { 801 } }, { 23, 8, { 801 } }, { 2, 9, { 768 } }, { 3, 9, { 767 } }, { 4, 9, { 731 } }, { 5, 9, { 730 } }, { 6, 9, { 729 } }, { 7, 9, { 718 } }, { 8, 9, { 718 } }, { 9, 9, { 718, 802 } }, { 10, 9, { 718, 803 } }, { 11, 9, { 718, 815 } }, { 12, 9, { 718, 805 } }, { 13, 9, { 718, 802 } }, { 14, 9, { 718, 803 } }, { 15, 9, { 770 } }, { 16, 9, { 772 } }, { 17, 9, { 773 } }, { 18, 9, { 773 } }, { 19, 9, { 773 } }, { 20, 9, { 773 } }, { 21, 9, { 773 } }, { 22, 9, { 773 } }, { 23, 9, { 773 } }, { 2, 10, { 724 } }, { 3, 10, { 766 } }, { 4, 10, { 765 } }, { 5, 10, { 763 } }, { 6, 10, { 728 } }, { 7, 10, { 726 } }, { 8, 10, { 727 } }, { 9, 10, { 727, 806 } }, { 10, 10, { 727, 807 } }, { 11, 10, { 727, 806 } }, { 12, 10, { 727, 807 } }, { 13, 10, { 727, 806 } }, { 14, 10, { 727, 807 } }, { 15, 10, { 800 } }, { 16, 10, { 800 } }, { 17, 10, { 800 } }, { 18, 10, { 800 } }, { 19, 10, { 800 } }, { 20, 10, { 800 } }, { 21, 10, { 800 } }, { 22, 10, { 800 } }, { 23, 10, { 800 } }, { 3, 11, { 725 } }, { 4, 11, { 764 } }, { 5, 11, { 762 } }, { 6, 11, { 761 } }, { 7, 11, { 759 } }, { 8, 11, { 723 } }, { 9, 11, { 723 } }, { 10, 11, { 723 } }, { 11, 11, { 723 } }, { 12, 11, { 723 } }, { 13, 11, { 723 } }, { 14, 11, { 723 } }, { 15, 11, { 723 } }, { 16, 11, { 723 } }, { 17, 11, { 723 } }, { 18, 11, { 723 } }, { 19, 11, { 723 } }, { 20, 11, { 723 } }, { 21, 11, { 723 } }, { 22, 11, { 723 } }, { 23, 11, { 723 } }, { 3, 12, { 724 } }, { 4, 12, { 722 } }, { 5, 12, { 722 } }, { 6, 12, { 760 } }, { 7, 12, { 758 } }, { 8, 12, { 719 } }, { 9, 12, { 719 } }, { 10, 12, { 719 } }, { 11, 12, { 719 } }, { 12, 12, { 719 } }, { 13, 12, { 719 } }, { 14, 12, { 719 } }, { 15, 12, { 719 } }, { 16, 12, { 719 } }, { 17, 12, { 719 } }, { 18, 12, { 719 } }, { 19, 12, { 719 } }, { 20, 12, { 719 } }, { 21, 12, { 719 } }, { 22, 12, { 719 } }, { 23, 12, { 719 } }, { 4, 13, { 725 } }, { 5, 13, { 722 } }, { 6, 13, { 722 } }, { 7, 13, { 722 } }, { 8, 13, { 723 } }, { 9, 13, { 723 } }, { 10, 13, { 723 } }, { 11, 13, { 723 } }, { 12, 13, { 723 } }, { 13, 13, { 723 } }, { 14, 13, { 723 } }, { 15, 13, { 723 } }, { 16, 13, { 723 } }, { 17, 13, { 723 } }, { 18, 13, { 723 } }, { 19, 13, { 723 } }, { 20, 13, { 723 } }, { 21, 13, { 723 } }, { 22, 13, { 723 } }, { 23, 13, { 723 } }, { 4, 14, { 724 } }, { 5, 14, { 722 } }, { 6, 14, { 722 } }, { 7, 14, { 722 } }, { 8, 14, { 723 } }, { 9, 14, { 801 } }, { 10, 14, { 723 } }, { 11, 14, { 801 } }, { 12, 14, { 723 } }, { 13, 14, { 801 } }, { 14, 14, { 723 } }, { 15, 14, { 801 } }, { 16, 14, { 723 } }, { 17, 14, { 801 } }, { 18, 14, { 723 } }, { 19, 14, { 801 } }, { 20, 14, { 723 } }, { 21, 14, { 801 } }, { 22, 14, { 723 } }, { 23, 14, { 801 } }, { 5, 15, { 725 } }, { 6, 15, { 722 } }, { 7, 15, { 722 } }, { 8, 15, { 723 } }, { 9, 15, { 723 } }, { 10, 15, { 723 } }, { 11, 15, { 723 } }, { 12, 15, { 723 } }, { 13, 15, { 723 } }, { 14, 15, { 723 } }, { 15, 15, { 723 } }, { 16, 15, { 723 } }, { 17, 15, { 723 } }, { 18, 15, { 723 } }, { 19, 15, { 723 } }, { 20, 15, { 723 } }, { 21, 15, { 723 } }, { 22, 15, { 723 } }, { 23, 15, { 723 } }, { 5, 16, { 724 } }, { 6, 16, { 722 } }, { 7, 16, { 722 } }, { 8, 16, { 723 } }, { 9, 16, { 723 } }, { 10, 16, { 723 } }, { 11, 16, { 723 } }, { 12, 16, { 723 } }, { 13, 16, { 723 } }, { 14, 16, { 723 } }, { 15, 16, { 723 } }, { 16, 16, { 723 } }, { 17, 16, { 723 } }, { 18, 16, { 723 } }, { 19, 16, { 723 } }, { 20, 16, { 723 } }, { 21, 16, { 723 } }, { 22, 16, { 723 } }, { 23, 16, { 723 } } }
  table.insert(T.primaries['02D4A94'].setpieces, 1, { name = 'shipdeck', model = 'shipdeck', water = 'deep', level = 40, anyFloor = true, secondary = { '02D4D94' }, match = { { 17, 0, { 787 } }, { 9, 8, { 804 } }, { 15, 3, { 783 } }, { 0, 8, { 408 } }, { 3, 12, { 724 } } }, claim = c, origin = { 0, 0 } })
  table.insert(T.primaries['02D4A94'].setpieces, 1, { name = 'shipdeck', model = 'shipdeck_bare', water = 'deep', level = 40, anyFloor = true, secondary = { '02D4D94' }, match = { { 17, 0, { 787 } }, { 9, 8, { 718 } }, { 15, 3, { 783 } }, { 0, 8, { 408 } }, { 3, 12, { 724 } } }, claim = c, origin = { 0, 0 } })
  local sh = { { 0, 0, { 408, 409, 417 } } }; table.insert(T.primaries['02D4A94'].setpieces, { name = 'seashadow', model = 'nothing', water = 'deep', anyFloor = true, secondary = { '02D4D94' }, match = sh, claim = sh, origin = { 0, 0 } })
end
-- THE POOLS in the big building (02D4ECC) and their rims: water in the floor
do
  local ids = {}; for id = 818, 860 do ids[#ids + 1] = id end; ids[#ids + 1] = 892
  local c = { { 0, 0, ids } }
  table.insert(T.primaries['02D4BB4'].setpieces, 1, { name = 'pool', flat = true, shut = true, anyFloor = true, secondary = { '02D4ECC' }, match = c, claim = c, origin = { 0, 0 } })
end
return T
