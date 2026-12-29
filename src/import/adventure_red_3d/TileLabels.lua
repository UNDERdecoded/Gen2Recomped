-- Every PLACED outdoor metatile, labelled by what
-- its pixel art looks like, with the
-- voxel treatment the mod gives that kind of thing.  Visual judgement only: no
-- Emerald or FireRed table, id or value is read.
-- Keyed by tileset pair, then metatile id: { kind=, treatment=, note= }.
local TREAT = {
  signpost = "signpost", fence_post = "posts", fence_rail = "posts",
  tree_canopy = "canopy", tree_trunk = "cylinder", bush = "canopy",
  roof = "roof", wall = "wall", door = "wall", window = "wall",
  ledge = "ledge", cliff = "cliff", rock = "prop", water = "water",
  shore = "water", sand = "ground", path = "ground", grass = "ground",
  flower = "flat", prop = "prop",
  -- Phase 12a interiors
  back_wall = "low_wall", wall_furniture = "front_block", stairs = "stairs", tv = "object",
  bed = "bed_model", plant = "plant_model", counter = "counter_model", machine = "machine_model",
  furniture = "prop_block", floor = "ground", rug = "flat", mat = "flat", void = "void",
}
local out = {}
local function pair(key, groups)
  local t = {}
  for _, g in ipairs(groups) do
    local kind, ids, note = g[1], g[2], g[3]
    for _, id in ipairs(ids) do
      assert(not t[id], key .. " id " .. id .. " labelled twice")
      t[id] = { kind = kind, treatment = TREAT[kind], note = note or "" }
    end
  end
  out[key] = t
end

-- Pallet, garden, forest, Route 1 / Viridian strips (206 tiles).
pair("TILESET_02D4A94_02D4AAC", {
  { "grass",       { 1, 2, 3, 5, 6, 13, 14, 21, 22, 23, 29, 30, 31, 37, 38, 39, 89, 769, 770, 771, 772 } },
  { "grass",       { 11, 12, 54 }, "TALL GRASS (wild encounters, behaviour 0x02): drawn as dark round leaves, NOT trees; 54 is the patch interior, 11/12 its edges" },
  { "flower",      { 4, 49 }, "white / red flowers; 49 role was misread, renders flat" },
  { "signpost",    { 7, 15, 88 }, "7 = sign head over 15 (board on post); 88 = metal plaque" },
  { "tree_canopy", { 9, 10, 16, 19, 20, 24, 27, 28, 32, 33, 35, 36, 42, 43,
                     768, 773, 775, 777, 780, 781, 783, 789 }, "forest / lone tree art" },
  { "bush",        { 17, 18, 41 }, "single-cell round bushes, not parts of 2x2 trees" },
  { "tree_trunk",  { 26 }, "trunk base of a lone round tree" },
  { "rock",        { 48, 56, 317, 318, 325, 326, 725 }, "boulders" },
  { "cliff",       { 65, 278, 279, 286, 287, 294, 300, 312, 314, 315, 316, 320, 322,
                     328, 329, 330, 331 } },
  { "cliff",       { 323, 324 }, "cliff with a tree overlapping" },
  { "shore",       { 81, 104, 105, 106, 112, 114, 120, 122, 376, 377, 378, 384, 385, 386, 392,
                     393, 396, 397 } },
  { "water",       { 113 } },
  { "sand",        { 82, 84, 85, 86, 91, 92, 93, 94, 100, 101, 102, 107, 108, 109, 110, 111,
                     115, 116, 117, 118, 119, 123, 124, 125, 400, 401 } },
  { "prop",        { 96, 97 }, "red mailbox, orange drum" },
  { "roof",        { 144, 146, 152, 153, 154, 159, 160, 161, 162, 163, 164, 169, 170, 171,
                     433, 434, 440, 441, 442, 443, 448, 449, 720, 721, 722, 723, 724,
                     728, 729, 730, 731, 732, 736 }, "orange centre roofs, green house/gym roofs" },
  { "wall",        { 168, 172, 176, 177, 179, 180, 308, 450, 451, 737, 738, 739, 740, 744, 746,
                     748, 750, 752, 754, 756, 757 } },
  { "door",        { 178, 307, 309, 456, 459 } },
  { "window",      { 457, 458, 745, 747, 753, 755 } },
  { "ledge",       { 187, 188, 201 } },
  { "fence_post",  { 364, 365, 366, 367, 372, 373, 374, 388 }, "posts only; no rail art" },
  { "fence_post",  { 380, 381 }, "fence posts with tree canopy behind" },
})

-- Opening map (32 tiles).
pair("TILESET_02D4A94_02D4B24", {
  { "grass",       { 1, 2, 3 } },
  { "flower",      { 4 } },
  { "tree_canopy", { 9, 10, 19, 20, 27, 28, 35, 36 } },
  { "grass",       { 11, 12, 54 }, "TALL GRASS (wild encounters): see pair 02D4AAC" },
  { "bush",        { 17, 18 }, "single-cell round bushes, not parts of 2x2 trees" },
  { "tree_trunk",  { 26 }, "trunk base of a lone round tree" },
  { "ledge",       { 187, 188, 194, 201, 202, 203 }, "brown rim; 194 vertical, 202/203 corners" },
  { "shore",       { 229, 230, 231, 237, 245 } },
  { "water",       { 239, 246, 247 } },
})
-- ---------------------------------------------------------------------------------------------
-- Phase 12a: interiors.  Primary tileset 02D4BB4 (ids 0-639) is shared by four pairs, so its
-- labels are written once and copied into each pair; secondary ids (>= 640) differ per pair.
-- Labelled from the pixel art only; doubtful ones say so.
-- Target treatments are decided in Phase 12b.
local INT_PRIMARY = {
  { "back_wall",      { 4, 12, 17, 22, 23, 45, 104, 105, 112, 113, 139, 140, 147, 148 },
    "grey (4/12/17/22/23/45) or teal (104+) wallpaper rows 0-2; 12/22/23 have a blue skirting" },
  { "window",         { 5, 6, 13, 14, 58, 59, 87, 103 }, "window on the back wall" },
  { "void",           { 8, 26, 27, 28, 108 }, "black: outside the room; 26-28 carry a coloured top-edge sliver" },
  { "floor",          { 1, 2, 3, 7, 9, 10, 11, 15, 21, 120, 121, 122, 123, 128, 129, 130, 136, 138 }, "wood floor; 21 has a dark top shade" },
  { "rug",            { 18, 19, 20, 137, 291, 292, 293, 294, 295, 299, 300, 301, 307, 308, 309, 311 }, "red rug (18-20, 137) and green rug pieces (29x/30x/311)" },
  { "mat",            { 29, 37, 53 }, "pink door mat" },
  { "stairs",         { 30, 31, 38, 39, 46, 47, 54, 55, 62, 63 }, "red-banister stairs, several slopes" },
  { "wall_furniture", { 25, 32, 33, 43, 44, 48, 51, 52, 56, 57, 106, 107, 114, 115 },
    "25 dresser top, 32 fridge, 33 sink/stove, 43/44/106/107 grey cabinet or sofa on the wall, 48 green drawers, 51/52/114/115 bookshelf, 56/57 grey cabinet" },
  { "tv",             { 41, 42, 49, 50 }, "41/42 navy TV, 49/50 TV on a wooden cabinet" },
  { "plant",          { 34, 60, 61, 82, 124, 132, 133, 134, 146 }, "purple pot or green shrub" },
  { "furniture",      { 35, 40, 66 }, "red stool (35/66), green armchair (40)" },
  { "bed",            { 72, 73, 80, 81 }, "blue-plaid blanket (72/73) and yellow bed end (80/81)" },
  { "machine",        { 64, 65 }, "grey and red appliance; DOUBTFUL what it is" },
}
local function with_primary(secondary)
  local g = {}
  for _, x in ipairs(INT_PRIMARY) do g[#g + 1] = x end
  for _, x in ipairs(secondary) do g[#g + 1] = x end
  return g
end

-- N00 / N01: Red's house and room.
pair("TILESET_02D4BB4_02D4C74", with_primary({
  { "tv",             { 646, 647, 655, 663 },
    "TV on a cabinet: 655/663 its top (transparent backdrop), which a map script places at runtime over the rug" },
  { "back_wall",      { 649 } },
  { "machine",        { 650, 664 }, "650 blue console, 664 blue keyboard PC on a desk" },
  { "floor",          { 651, 653, 661, 668, 669 } },
  { "furniture",      { 652, 659, 660 }, "armchair / white cushion parts" },
  { "rug",            { 654, 662 } },
  { "wall_furniture", { 657 }, "dresser with drawers" },
}))

-- N02 / N07 / N08: houses (no secondary tile is placed).
pair("TILESET_02D4BB4_02D4E84", with_primary({}))

-- N03: blue-green room.
pair("TILESET_02D4BB4_02D4C8C", with_primary({
  { "rug",            { 640, 641, 642, 643, 644, 645, 646, 647, 648, 649, 650, 651, 652, 654, 656, 657, 658,
                        663, 670, 671, 682, 683, 684 }, "green and yellow rug pieces" },
  { "furniture",      { 653, 655, 664, 665, 674, 677, 701 }, "table on legs (653/655/674/677), white bench edge (664/665; DOUBTFUL), red stool 701" },
  { "back_wall",      { 659, 660, 661, 662, 699, 688, 689 }, "teal wall over a yellow skirting; 688/689 with the top of a glass display case in front (12b)" },
  { "floor",          { 666, 676, 696, 702 } },
  { "machine",        { 672, 673, 690, 691 }, "glass display case, upper half (white top, glass front); was window in 12a, corrected in 12b from the 2D shots" },
  { "machine",        { 680, 681, 704, 706, 687, 692, 698 }, "glass display case, lower half with its green base (680/681/704/706), cabinet 687, dark stove 692, PC 698" },
  { "tv",             { 693 }, "dark screen in a grey frame" },
  { "door",           { 686 }, "brown door on the teal wall" },
  { "wall_furniture", { 694, 695 }, "grey sofa on the wall" },
}))

-- N09: orange room with red counters.
pair("TILESET_02D4BB4_02D4BE4", with_primary({
  { "floor",          { 641, 642, 650, 653, 654, 655, 661, 662, 663, 668, 670, 678, 694, 695, 697, 704, 716, 717, 743, 750 } },
  { "back_wall",      { 643, 644, 651, 652 }, "orange wall, 651/652 with a red skirting" },
  { "counter",        { 647, 656, 657, 658, 659, 660, 664, 665, 666, 667, 669, 672, 673, 674, 675, 676, 677, 680, 681, 754, 758, 766 },
    "red counter and its teal front; 758/766 blue counter end; DOUBTFUL whether the red/teal band is a counter or a carpet" },
  { "machine",        { 682, 683, 684, 685, 690, 692, 752, 753, 762, 764 }, "healing machine, PC and monitor" },
  { "window",         { 687, 698, 699, 703, 755, 756 }, "blue glass panels; 755/756 the framed map on the wall" },
  { "door",           { 724, 725 }, "blue panel; DOUBTFUL, probably a door" },
  { "wall_furniture", { 686, 705, 706, 736, 737, 744, 745 }, "pillar (686/705/706), grey cabinet, bookshelf" },
  { "mat",            { 712, 713, 714, 715, 720, 721, 722, 723, 728, 729, 730, 731 }, "dark pad with a green ring" },
  { "plant",          { 726, 727, 734, 746, 747 } },
  { "furniture",      { 732, 733, 748, 749 }, "bench, basket" },
  { "rug",            { 740, 741, 742 } },
  { "void",           { 645, 646, 648, 688 }, "645/646/688 are half black, half floor" },
}))
-- G05_N03: the Poke Mart (Viridian), blue tile floor.  Labelled from the pixel art.
pair("TILESET_02D4BB4_02D4BCC", with_primary({
  { "floor",          { 641, 642, 643, 644, 648, 652, 662, 704 }, "blue diamond tile; 643/652/662 carry a faint shadow edge; 704 the diagonal wall band of the cut corner, which lies flat on the floor" },
  { "back_wall",      { 645, 653, 661 }, "cream wall over a blue skirting" },
  { "wall_furniture", { 647, 655, 658, 659, 666, 667, 674, 675 },
    "647/658/659 wall with a grey or yellow unit at its foot, 655 glass-door fridge, 666/667/674/675 the two goods shelves" },
  { "counter",        { 669, 677, 680, 681, 682, 685, 688, 689, 690, 699 },
    "glass-topped counter with its yellow base (688-690), register end (669/677), 685 grey base, 699 box on the counter" },
  { "machine",        { 670, 671, 678, 679, 686, 687 }, "tall glass display case, 2 wide x 3 high (top 670/671, middle 678/679, base 686/687)" },
  { "mat",            { 696, 697, 698 }, "red door mat" },
  { "void",           { 657, 664, 665, 673, 694, 701, 702 }, "the room's cut corners: half black or a diagonal wall band over floor" },
}))
-- G05_N01: the Viridian Gym, a dark navy floor with an orange and white Poke Ball inlaid.  Labelled from the pixel art
-- The statues (657..660, 665..668, 673) are stood as models by the set-piece patterns.
pair("TILESET_02D4BB4_02D4CBC", with_primary({
  { "floor",          { 641 }, "dark navy tile with a grid" },
  { "rug",            { 655, 656, 224, 678, 679, 685, 686, 687 }, "the inlaid Poke Ball (orange 655, white 656) and the red stair-landing at the top left" },
  { "mat",            { 682, 683, 684 }, "red door mat" },
  { "back_wall",      { 643, 648, 649, 651, 653, 654, 676, 677, 363 }, "grey wall with iron bars, its side pillars and the dark panel" },
  { "furniture",      { 657, 658, 659, 660, 665, 666, 667, 668, 673 }, "the Rhydon statues and their pedestals" },
}))
-- G25_N07 / N08: Trovita's passage and library, and the brown houses that share its tiles.  Labelled from the pixel art
pair("TILESET_02D4BB4_02D4F74", with_primary({
  { "floor",          { 641, 642, 644, 645, 646, 647, 648, 650, 651, 652, 660, 666, 679, 684, 699, 703, 706, 707, 708, 709, 710, 717, 718 }, "brown chequer and its patterned border" },
  { "rug",            { 653, 654, 655, 661, 663, 669, 670, 671 }, "green rug" },
  { "mat",            { 685, 686, 687 }, "red door mat" },
  { "back_wall",      { 649, 657, 363, 674, 675 }, "cream wall under a dark top (674/675 with a cabinet's first row at the foot), 657 with its skirting, 363 the dark doorway" },
  { "wall_furniture", { 643, 662, 680, 681, 694, 695, 676, 682, 683 }, "bookcases, against the wall (643/662) and free (694/695); glass-fronted cabinets" },
  { "plant",          { 656, 658, 659, 664, 665, 667, 668, 672, 678, 692, 693, 700, 701, 702, 704, 705 } },
  { "furniture",      { 677, 197, 199 }, "red stool, the long table's middle" },
}))
-- The hotels, inns and restaurants with a red carpet (twenty rooms of Kanto and the Orange Islands).  Labelled from the pixel art
-- The plants, tables, stools, beds, counters and shelves are stood as models by the set-piece patterns.
pair("TILESET_02D4BB4_02D4F44", with_primary({
  { "floor",          { 641, 649, 654, 655, 660, 661, 662 }, "red carpet; 649 in the wall's shadow; 654/655/660-662 with the far edge of a table or counter" },
  { "mat",            { 643, 644, 645 }, "red door mat" },
  { "rug",            { 674, 682, 698, 706, 709, 712 }, "pink mats at the foot of the stairs" },
  { "back_wall",      { 642, 650, 715, 716, 723, 724, 717, 719, 725, 727, 145, 153 }, "striped wall under a dark top and its skirting; 153 the bedrooms' green doors, 145 the lift's; 715/716/723/724 its ends; 717/719/725/727 beside the lift" },
  { "window",         { 663, 671, 718 }, "blue window; 718 the lift's lamp" },
  { "wall_furniture", { 675, 679, 683, 684, 685, 686, 687, 694, 695, 728, 729, 736, 737 }, "cooker, fridges, drinks machine, bookcases" },
  { "stairs",         { 656, 664, 665, 672, 673, 680, 681, 697, 702, 703, 704, 705, 708, 710, 711, 713, 721, 722 }, "red-banister stairs, up and down" },
  { "plant",          { 648, 651, 652, 666 } },
  { "furniture",      { 646, 647, 653, 657, 658, 659, 669, 670, 676, 677, 678, 688, 689, 690, 667, 668 }, "tables, stools, counters" },
  { "bed",            { 691, 692, 693, 699, 700, 701 } },
}))
return out
