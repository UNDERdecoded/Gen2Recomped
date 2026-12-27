-- e3ds12: which cells are trees and how each one stands, as Emerald 3DS dev
-- 3410f93's voxel_tree.c (its author's code, LICENSE-PORT.md + his personal
-- permission): the General's trees, a secondary tileset's own (Dewford's
-- small one, Mossdeep's and Fallarbor's 2x2, Mossdeep's and Birth Island's
-- 3x3), the General's trees drawn on another ground (Fortree's jungle,
-- Route 111's road grass, Route 112's volcanic soil, a wood's way in, Mt
-- Chimney's ash, Ever Grande), Jagged Pass's large trees, Fortree's secret
-- base shrub, long grass and the secret base tree.  The art is the 128x256
-- tree sheet (lib/Trees.lua) at gen_voxel_trees.py's places.
--
-- `full` false keeps the b198c08 trees (the six pictures an older bake
-- fetched): only the General's trees and Dewford's small one.
--
-- Builder supplies the drawing through E (TreeArt.cell):
--   E.sec               the map's secondary tileset name ("gTileset_Fortree")
--   E.full              the whole 3410f93 sheet is there
--   E.block(x, y)       metatile id or nil off the map
--   E.lift(x, y)        the cell's relief lift and shift (tiles)
--   E.rock(x, y)        "cliff" / "shelf" / nil: VoxelRegions_RoleAt
--   E.ground(x, y, u0, v0, u1, v1, decal)   the trunk's ground plate, at the
--                       cell's own lift (decal: just over the water)
--   E.card(v, lift, shift, kind)  a crown card: v = 4 corners {x, h, z, u, v}
--                       (h over base + lift, z before shift), kind "large" |
--                       "small" | "huge" | "grass" for its light

local TreeArt = {}

local SECONDARY_ID = 0x200
TreeArt.SMALL, TreeArt.GRASS, TreeArt.HUGE = 4, 5, 6
local SMALL, GRASS, HUGE = 4, 5, 6
local DIM, HEIGHT = 128, 256
TreeArt.DIM, TreeArt.HEIGHT = DIM, HEIGHT
local function U(px) return px / DIM end
local function Vv(py) return py / HEIGHT end
local floor = math.floor

local DEWFORD, FORTREE, MAUVILLE = "gTileset_Dewford", "gTileset_Fortree", "gTileset_Mauville"
local LAVARIDGE, RUSTBORO, LILYCOVE = "gTileset_Lavaridge", "gTileset_Rustboro", "gTileset_Lilycove"
local EVERGRANDE, BFOW = "gTileset_EverGrande", "gTileset_BattleFrontierOutsideWest"
local MOSSDEEP, FALLARBOR = "gTileset_Mossdeep", "gTileset_Fallarbor"

local function set(list) local t = {} for _, v in ipairs(list) do t[v] = true end return t end

-- Fortree's houses, decks and bridges in the treetops: every cell of the wood
local function fortreeWood(m)
  return (m >= 0x224 and m <= 0x226) or (m >= 0x22B and m <= 0x22F) or (m >= 0x233 and m <= 0x237)
      or (m >= 0x23B and m <= 0x23F) or m == 0x243 or (m >= 0x245 and m <= 0x247) or m == 0x256 or m == 0x257
end

local TRUNK_JUNGLE, TRUNK_GRASS_ROAD, TRUNK_VOLCAN, TRUNK_GENERAL, TRUNK_ACCESS, TRUNK_ASH, TRUNK_EVERGRANDE = 0, 1, 2, 3, 4, 5, 6
local TRUNKS = { [0] = { 48, 48 }, { 80, 16 }, { 64, 32 }, { 48, 32 }, { 112, 32 }, { 112, 128 }, { 112, 144 } }

local function smallTrunkGround(sec, m)
  if sec == FORTREE and m == 0x253 then return TRUNK_JUNGLE end
  if sec == FORTREE and (m == 0x22A or fortreeWood(m)) then return TRUNK_GENERAL end
  if sec == MAUVILLE and m == 0x226 then return TRUNK_GRASS_ROAD end
  if (sec == RUSTBORO and m == 0x307) or (sec == LAVARIDGE and m == 0x201) then return TRUNK_ACCESS end
  if sec == LAVARIDGE and (m == 0x218 or m == 0x21A or m == 0x3B8 or m == 0x203) then return TRUNK_VOLCAN end
  if sec == LAVARIDGE and (m == 0x2CC or m == 0x2CD) then return TRUNK_ASH end
  if sec == EVERGRANDE and m == 0x26A then return TRUNK_EVERGRANDE end
  return -1
end

-- Jagged Pass's large trees: 0-3, ashen (true) or green
local LAVA_LARGE = {
  [0x2C0] = { 0, true }, [0x2C2] = { 0, true }, [0x2CE] = { 0, true },
  [0x2C1] = { 1, true }, [0x2C3] = { 1, true }, [0x2CF] = { 1, true },
  [0x2C8] = { 2, true }, [0x2CA] = { 2, true }, [0x2B6] = { 2, true }, [0x2BF] = { 2, true },
  [0x2C9] = { 3, true }, [0x2CB] = { 3, true }, [0x2B7] = { 3, true }, [0x2BE] = { 3, true },
  [0x2D8] = { 0, false }, [0x2DA] = { 0, false }, [0x2E4] = { 0, false },
  [0x2D9] = { 1, false }, [0x2DB] = { 1, false }, [0x2E5] = { 1, false },
  [0x2E0] = { 2, false }, [0x2E2] = { 2, false }, [0x2D6] = { 2, false },
  [0x2E1] = { 3, false }, [0x2E3] = { 3, false }, [0x2D7] = { 3, false },
}
local function lavaridgeLargePart(sec, m)
  if sec ~= LAVARIDGE then return -1 end
  local e = LAVA_LARGE[m]
  if not e then return -1, true end
  return e[1], e[2]
end

-- a 3x3 tree's trunk row: its slice of the crown (texels), or nil; the art
local HUGE_MOSSDEEP, HUGE_BIRTH = 1, 2
local BIRTH_SLICE = { [0x338] = 0, [0x339] = 16, [0x33A] = 32, [0x33B] = -8, [0x33F] = -8, [0x33C] = 8,
                      [0x33D] = 24, [0x33E] = 40, [0x350] = 40 }
local function hugeSlice(sec, m)
  if sec == MOSSDEEP and m >= 0x312 and m <= 0x314 then return (m - 0x312) * 16, HUGE_MOSSDEEP end
  if sec == DEWFORD and BIRTH_SLICE[m] then return BIRTH_SLICE[m], HUGE_BIRTH end
  return nil
end

local SHRUB = { [0x270] = 0, [0x271] = 1, [0x272] = 2, [0x278] = 3 }
local function shrubColumn(sec, m)
  if sec ~= FORTREE then return -1 end
  return SHRUB[m] or -1
end

local OWN_GRASS, OWN_SHALLOWS, OWN_SOIL, OWN_ASH, OWN_SAND = 0, 1, 2, 3, 4
local OWN_MOSSDEEP = {
  [0x322] = { 2, OWN_GRASS }, [0x326] = { 2, OWN_GRASS }, [0x355] = { 2, OWN_GRASS },
  [0x323] = { 3, OWN_GRASS }, [0x327] = { 3, OWN_GRASS }, [0x356] = { 3, OWN_GRASS },
  [0x2F8] = { 2, OWN_SHALLOWS }, [0x324] = { 2, OWN_SHALLOWS },
  [0x2F9] = { 3, OWN_SHALLOWS }, [0x325] = { 3, OWN_SHALLOWS },
  [0x310] = { 2, OWN_SAND }, [0x311] = { 3, OWN_SAND },
}
local OWN_FALLARBOR = {
  [0x20E] = { 2, OWN_SOIL }, [0x26C] = { 2, OWN_SOIL }, [0x273] = { 2, OWN_SOIL }, [0x2CA] = { 2, OWN_SOIL }, [0x2CF] = { 2, OWN_SOIL },
  [0x20F] = { 3, OWN_SOIL }, [0x26B] = { 3, OWN_SOIL }, [0x274] = { 3, OWN_SOIL }, [0x2CB] = { 3, OWN_SOIL }, [0x2CE] = { 3, OWN_SOIL },
  [0x20C] = { 2, OWN_ASH }, [0x26E] = { 2, OWN_ASH }, [0x275] = { 2, OWN_ASH },
  [0x20D] = { 3, OWN_ASH }, [0x26D] = { 3, OWN_ASH }, [0x276] = { 3, OWN_ASH },
}
local function ownLargePart(sec, m)
  local e = (sec == MOSSDEEP and OWN_MOSSDEEP[m]) or (sec == FALLARBOR and OWN_FALLARBOR[m]) or nil
  if not e then return -1, -1 end
  return e[1], e[2]
end

local OWN_GROUND = {
  [MOSSDEEP] = { [0x2F0] = 0x19E, [0x2F1] = 0x19E, [0x2F8] = 0x19E, [0x2F9] = 0x19E, [0x324] = 0x19E, [0x325] = 0x19E,
                 [0x31A] = 0x001, [0x31B] = 0x001, [0x31C] = 0x07C, [0x31D] = 0x07C, [0x31E] = 0x002, [0x31F] = 0x002,
                 [0x308] = 0x121, [0x309] = 0x121,
                 [0x302] = 0x001, [0x303] = 0x001, [0x304] = 0x001, [0x30A] = 0x001, [0x30B] = 0x001, [0x30C] = 0x001,
                 [0x2F2] = 0x170, [0x2F3] = 0x170, [0x2F4] = 0x170, [0x2FB] = 0x002, [0x301] = 0x002, [0x305] = 0x002,
                 [0x2FA] = 0x0D3, [0x2FC] = 0x0D4 },
  [DEWFORD] = { [0x328] = 0x170, [0x329] = 0x170, [0x32A] = 0x170, [0x330] = 0x002, [0x331] = 0x002, [0x332] = 0x002,
                [0x32B] = 0x001, [0x32C] = 0x001, [0x32D] = 0x001, [0x340] = 0x001,
                [0x333] = 0x001, [0x334] = 0x001, [0x335] = 0x001, [0x348] = 0x001,
                [0x32E] = 0x1D0, [0x32F] = 0x1D2, [0x336] = 0x1E0, [0x337] = 0x1E2 },
  [FALLARBOR] = { [0x204] = 0x218, [0x205] = 0x218, [0x206] = 0x279, [0x207] = 0x279, [0x214] = 0x271, [0x215] = 0x271,
                  [0x2C2] = 0x269, [0x2C3] = 0x269, [0x2CC] = 0x170, [0x2CD] = 0x170 },
}

-- b198c08's General ids (the old sheet), and 3410f93's additions
local LARGE_OLD = { [0x1D4] = 0, [0x1D6] = 0, [0x1D5] = 1, [0x1D7] = 1,
                    [0x1DC] = 2, [0x1DE] = 2, [0x1E4] = 2, [0x1E6] = 2,
                    [0x1DD] = 3, [0x1DF] = 3, [0x1E5] = 3, [0x1E7] = 3,
                    [0x1EC] = 2, [0x1ED] = 3, [0x1F3] = 2, [0x1F2] = 3, [0x1FC] = 0, [0x1FD] = 1,
                    [0x016] = SMALL, [0x017] = SMALL, [0x0C6] = SMALL, [0x0C7] = SMALL, [0x1F4] = SMALL, [0x1F5] = SMALL }
local LARGE_NEW = { [0x01E] = 0, [0x01F] = 1, [0x026] = 2, [0x036] = 2, [0x027] = 3, [0x037] = 3, [0x015] = GRASS }

-- VoxelTree_Part: -1, a 2x2 quadrant (row*2+col), SMALL, GRASS or HUGE
function TreeArt.part(sec, m, full)
  if not m then return -1 end
  if m >= SECONDARY_ID then
    if sec == DEWFORD and (m == 0x23A or m == 0x243) then return SMALL end
    if not full then return -1 end
    local p = ownLargePart(sec, m)
    if p >= 0 then return p end
    p = lavaridgeLargePart(sec, m)
    if p >= 0 then return p end
    if hugeSlice(sec, m) then return HUGE end
    if shrubColumn(sec, m) >= 0 then return SMALL end
    if smallTrunkGround(sec, m) >= 0 then return SMALL end
    if sec == FORTREE and (m == 0x208 or (m >= 0x281 and m <= 0x283)) then return GRASS end
    return -1
  end
  local p = LARGE_OLD[m]
  if p == nil and full then p = LARGE_NEW[m] end
  return p == nil and -1 or p
end

-- the trunk lays its own ground (not in the shallows: the ground pass lays
-- the animated water there, the tree its roots over it as a decal)
function TreeArt.laysGround(sec, m, full)
  if not full or not m or m < SECONDARY_ID then return true end
  local p, kind = ownLargePart(sec, m)
  return not (p >= 0 and kind == OWN_SHALLOWS)
end

local GROUND_GENERAL = { [0x1C6] = 0x00D, [0x1C7] = 0x00D, [0x1CE] = 0x001, [0x1CF] = 0x001,
                         [0x00E] = 0x001, [0x00F] = 0x001, [0x040] = 0x001, [0x01D] = 0x002,
                         [0x025] = 0x00D, [0x02D] = 0x0A1, [0x035] = 0x170, [0x193] = 0x170, [0x0CE] = 0x091 }
local LAVA_GROUND = { [0x2D0] = 0x271, [0x2D1] = 0x271, [0x2DE] = 0x271, [0x2DF] = 0x271, [0x2C4] = 0x271,
                      [0x2D2] = 0x274, [0x2D3] = 0x274, [0x31A] = 0x274, [0x31B] = 0x274,
                      [0x2D4] = 0x278, [0x2E6] = 0x278, [0x2C5] = 0x278,
                      [0x2D5] = 0x27A, [0x2E7] = 0x27A, [0x2C7] = 0x27A,
                      [0x2DC] = 0x279, [0x2DD] = 0x279, [0x2C6] = 0x279 }
local FORTREE_CANOPY = set({ 0x244, 0x248, 0x249, 0x24A, 0x250, 0x251, 0x252, 0x241, 0x25C, 0x273,
                             0x279, 0x27A, 0x27B, 0x2D7, 0x2DF, 0x2E7, 0x316, 0x317 })

-- VoxelTree_GroundMetatile: the ground under a crown's top
function TreeArt.ground(sec, m, full)
  if m >= SECONDARY_ID then
    if sec == DEWFORD and m == 0x239 then return 0x124 end
    if not full then return m end
    local own = OWN_GROUND[sec] and OWN_GROUND[sec][m]
    if own then return own end
    if (sec == RUSTBORO and m == 0x2C0) or (sec == LILYCOVE and m == 0x277) then return 0x079 end
    if sec == LAVARIDGE and (m == 0x211 or m == 0x20B) then return m == 0x211 and 0x079 or 0x07D end
    if sec == LAVARIDGE and LAVA_GROUND[m] then return LAVA_GROUND[m] end
    if sec == BFOW and m == 0x3F8 then return 0x204 end
    if sec == MAUVILLE and m == 0x2C1 then return 0x205 end
    if sec == EVERGRANDE and m == 0x262 then return 0x222 end
    if sec == FORTREE and FORTREE_CANOPY[m] then return 0x001 end
    if sec == FORTREE and (m == 0x24B or m == 0x24C) then return 0x261 end
    return m
  end
  return GROUND_GENERAL[m] or m
end

-- e3ds14: tall grass and the ground it grows on (voxel_tree.c kTufts,
-- VoxelTree_Tuft): the General's 00D on its grass, Lavaridge's on Jagged
-- Pass's soil, and the ash-covered grass (Route 113's on its ash, Jagged
-- Pass's on its soil), drawn as the General's tufts.  sec nil: any pair.
TreeArt.TUFTS = {                                                        -- e3ds14
  { sec = nil, metatile = 0x00D, floor = 0x001 },
  { sec = LAVARIDGE, metatile = 0x206, floor = 0x271 },
  { sec = FALLARBOR, metatile = 0x20A, floor = 0x218 },
  { sec = LAVARIDGE, metatile = 0x207, floor = 0x271 },
}
TreeArt.TUFT_SHAPE, TreeArt.TUFT_SHAPE_FLOOR = 0x00D, 0x001             -- e3ds14: what TuftClear reads
TreeArt.TUFT_HEIGHT, TreeArt.TUFT_ROWS = 0.375, 1                      -- e3ds14: voxel_tree.h
-- e3ds14: VoxelTree_Tuft: tuft index (0-based) and its floor, or -1
function TreeArt.tuft(sec, m)                                            -- e3ds14
  for i, t in ipairs(TreeArt.TUFTS) do
    if t.metatile == m and (t.sec == nil or t.sec == sec) then return i - 1, t.floor end
  end
  return -1
end

-- ------------------------------------------------------------------ art --

-- a 2x2 tree's art: crown x, y, row texels, ground x, y, foot, decal
local LARGE_TREE = { 0, 0, 18, 32, 0, 0.35, false }
local BASE_TREE = { 0, 64, 16, 96, 0, 0.66, false }
local BASE_TREE_OPEN = { 32, 64, 16, 96, 0, 0.66, false }
local SOIL_TREE = { 0, 0, 18, 64, 128, 0.35, false }
local ASH_TREE = { 0, 128, 18, 32, 128, 0.35, false }
local OWN_TREES = { [OWN_GRASS] = { 64, 64, 16, 64, 80, 1.15, false },
                    [OWN_SHALLOWS] = { 64, 64, 16, 96, 80, 0.95, true },
                    [OWN_SOIL] = { 96, 64, 16, 0, 80, 1.00, false },
                    [OWN_ASH] = { 96, 64, 16, 32, 80, 1.00, false },
                    [OWN_SAND] = { 64, 64, 16, 48, 176, 0.95, false } }

local function largeArtOf(sec, m, full)
  if full then
    if m >= SECONDARY_ID then
      local p, kind = ownLargePart(sec, m)
      if p >= 0 then return OWN_TREES[kind] end
    end
    local p, ash = lavaridgeLargePart(sec, m)
    if p >= 0 then return ash and ASH_TREE or SOIL_TREE end
    if m == 0x01E or m == 0x01F or m == 0x026 or m == 0x027 then return BASE_TREE end
    if m == 0x036 or m == 0x037 then return BASE_TREE_OPEN end
  end
  return LARGE_TREE
end

local function secondaryLarge(sec, m)
  return m >= SECONDARY_ID and (ownLargePart(sec, m) >= 0 or lavaridgeLargePart(sec, m) >= 0)
end
TreeArt.secondaryLarge = secondaryLarge

-- one row of a 2x2 crown over (x, y): row `row`, column `col` of a tree whose
-- trunk row is y - row + 1 (EmitCrownCard)
local function crownCard(E, art, x, y, col, row, steep, lift, shift)
  local u0 = U(art[1] + col * 16)
  local u1 = u0 + U(16)
  local v0 = Vv(art[2] + row * art[3])
  local v1 = v0 + Vv(art[3])
  local length = art[3] / 8
  local rise, run = 0.766044 * length, (steep and 0.4 or 0.642788) * length
  local baseH = -0.10
  local baseZ = y - row + 1.0 + art[6]
  local t = 1.0 - row * 0.5
  local b = t - 0.5
  E.card({ { x, baseH + t * rise, baseZ - t * run, u0, v0 }, { x + 1, baseH + t * rise, baseZ - t * run, u1, v0 },
           { x + 1, baseH + b * rise, baseZ - b * run, u1, v1 }, { x, baseH + b * rise, baseZ - b * run, u0, v1 } },
         lift, shift, "large", { x - col + 1, baseH, baseZ })        -- e3ds16: the tree's foot (CrownCard)
end

-- EmitSmallCell: a one-cell trunk with the whole crown standing on it; long
-- grass the same, its tuft over its floor
local function smallCell(E, x, y, m, part, rock, lift, shift)
  local sec = E.sec
  local grass = part == GRASS
  local ground = grass and -1 or (E.full and smallTrunkGround(sec, m) or -1)
  local dewford = not grass and m >= SECONDARY_ID and ground < 0
  local ash = ground == TRUNK_ASH
  local shrub = (grass or not E.full) and -1 or shrubColumn(sec, m)
  local cx = grass and 80 or dewford and 64 or ash and 96 or 32
  local cy = dewford and 0 or ash and 128 or 32
  local tx, ty
  if ground >= 0 then tx, ty = TRUNKS[ground][1], TRUNKS[ground][2] else tx, ty = cx + 16, cy end
  if shrub >= 0 then
    dewford = false
    cx, cy = shrub * 16, 224
    tx, ty = 64 + (shrub == 3 and 1 or shrub) * 16, 112
  end
  local rise, run = 1.532089, rock and 0.8 or 1.285575
  local baseH = -0.10
  local baseZ = y + (dewford and 0.975 or shrub >= 0 and 0.95 or 0.825)
  E.ground(x, y, U(tx), Vv(ty), U(tx + 16), Vv(ty + 16), false)
  E.card({ { x, baseH + rise, baseZ - run, U(cx), Vv(cy) }, { x + 1, baseH + rise, baseZ - run, U(cx + 16), Vv(cy) },
           { x + 1, baseH, baseZ, U(cx + 16), Vv(cy + 32) }, { x, baseH, baseZ, U(cx), Vv(cy + 32) } },
         lift, shift, grass and "grass" or "small", { x + 0.5, baseH, baseZ })   -- e3ds16: the foot
end

-- EmitHugeCell: a 3x3 tree's trunk-row cell, its column of the whole crown
local HUGE_ART = { [HUGE_MOSSDEEP] = { 0, 176, 48, 176, 0, 48 }, [HUGE_BIRTH] = { 80, 192, 0, 112, 8, 44 } }
local function hugeCell(E, x, y, m, rock, lift, shift)
  local slice, kind = hugeSlice(E.sec, m)
  local a = HUGE_ART[kind]
  local length = 3 * a[6] / 48
  local rise, run = 0.766044 * length, (rock and 0.4 or 0.642788) * length
  local baseZ = y + 0.75
  local c0, c1 = math.max(0, slice), math.min(48, slice + 16)
  local x0, x1 = x + (c0 - slice) / 16, x + (c1 - slice) / 16
  local u0, u1 = U(a[1] + c0), U(a[1] + c1)
  local v0, v1 = Vv(a[2]), Vv(a[2] + a[6])
  local gx = a[3] + a[5] + slice
  E.ground(x, y, U(gx), Vv(a[4]), U(gx + 16), Vv(a[4] + 16), false)
  E.card({ { x0, rise, baseZ - run, u0, v0 }, { x1, rise, baseZ - run, u1, v0 },
           { x1, 0, baseZ, u1, v1 }, { x0, 0, baseZ, u0, v1 } }, lift, shift, "huge",
         { x + (24 - slice) / 16, 0, baseZ })                        -- e3ds16: the foot, 24 texels in
end

-- EmitCell: the crown at (crownLift, crownShift), its trunk's; the ground at
-- the cell's own
local function emitCell(E, x, y, part, m, rock, crownLift, crownShift)
  if part == SMALL or part == GRASS then
    local lift, shift = E.lift(x, y)
    return smallCell(E, x, y, m, part, rock, lift, shift)
  end
  if part == HUGE then
    local lift, shift = E.lift(x, y)
    return hugeCell(E, x, y, m, rock, lift, shift)
  end
  local art = largeArtOf(E.sec, m, E.full)
  local col, row = part % 2, floor(part / 2)
  local u0, v0 = U(art[4] + col * 16), Vv(art[5] + row * 16)
  E.ground(x, y, u0, v0, u0 + U(16), v0 + Vv(16), art[7])
  crownCard(E, art, x, y, col, row, rock and E.full and secondaryLarge(E.sec, m), crownLift, crownShift)
end

-- part ^ 2 / part | 2 for 0..3
local function flipRow(p) return p >= 2 and p - 2 or p + 2 end

-- EmitMissingRow: the other row of a 2x2 tree whose half another metatile
-- draws over (a hedge, a roof, a fence); a tileset's own tree always adds its
-- crown row
local function missingRow(E, x, y, part, m, rock)
  if part == SMALL or part == GRASS or part == HUGE then return end
  local row = floor(part / 2)
  local other = row == 0 and y + 1 or y - 1
  local own = E.full and m >= SECONDARY_ID and ownLargePart(E.sec, m) >= 0
  local ob = E.block(x, other)
  if not own and (E.border or not ob) then return end   -- (the border: its own cells answer)
  local op = TreeArt.part(E.sec, ob, E.full)
  if op == flipRow(part) or (not E.full and op >= 0) then return end   -- (b198c08: any tree part)
  local lift, shift = E.lift(x, y)
  crownCard(E, largeArtOf(E.sec, m, E.full), x, other, part % 2, 1 - row,
            rock and E.full and secondaryLarge(E.sec, m), lift, shift)
end

-- AgainstRock: the crown stands up steeper against rock or higher ground
local function againstRock(E, x, y, lift)
  local part = TreeArt.part(E.sec, E.block(x, y), E.full)
  local large = part ~= SMALL and part ~= GRASS
  local function higher(yy)
    if yy < 0 or not E.block(x, yy) then return false end
    return (E.lift(x, yy)) > lift + 0.25
  end
  if part == HUGE then
    for dy = 1, 3 do
      if E.rock(x, y - dy) or higher(y - dy) then return true end
    end
    return false
  end
  if E.rock(x, y - 2) then return true end
  if E.full and large and E.rock(x, y - 1) then return true end
  if higher(y - 1) then return true end
  return E.full and large and higher(y - 2) or false
end
TreeArt.againstRock = againstRock

-- VoxelTree_EmitInstance for one cell whose part is `part` (>= 0)
function TreeArt.cell(E, x, y, m, part)
  local sec = E.sec
  local lift, shift = E.lift(x, y)
  local ty = y
  if (part == 0 or part == 1) and E.full and secondaryLarge(sec, m)
      and TreeArt.part(sec, E.block(x, y + 1), true) == part % 2 + 2 then
    ty = y + 1
  end
  local tyLift, tyShift = lift, shift
  if ty ~= y then tyLift, tyShift = E.lift(x, ty) end
  local rock
  if E.full then
    rock = againstRock(E, x, ty, tyLift)
    if part == HUGE then
      local slice = hugeSlice(sec, m)
      for other = x - floor((slice + 8) / 16), x + floor((47 - slice) / 16) do
        if other ~= x and E.block(other, y) then rock = rock or againstRock(E, other, y, lift) end
      end
    elseif part == 2 or part == 3 or ty ~= y then
      local other = part % 2 == 0 and x + 1 or x - 1
      if E.block(other, ty) then rock = rock or againstRock(E, other, ty, tyLift) end
    end
  else
    rock = part == SMALL and E.rock(x, y - 2) ~= nil   -- b198c08
  end
  emitCell(E, x, y, part, m, rock, tyLift, tyShift)
  missingRow(E, x, y, part, m, rock)
end

-- the belt past the map's edge: no relief, no rock (VoxelTree_EmitBorder)
function TreeArt.borderCell(E, x, y, m, part)
  local lift, shift = E.lift(x, y)                                   -- e3ds28: the crowns at the cell's belt level (3410f93 EmitCell(level, shift))
  emitCell(E, x, y, part, m, false, lift, shift)
  missingRow(E, x, y, part, m, false)
end

-- where the light falls on a tree's crown (Builder's casters): centre and
-- radii of the ellipsoid it stands for, over base + lift
function TreeArt.caster(sec, m, part, x, y, full)
  if part == SMALL then return x + 0.5, 0.80, y + 0.35, 0.48, 0.62, 0.55 end
  if part == GRASS then return nil end
  if part == HUGE then
    local slice = hugeSlice(sec, m) or 16
    return x + (24 - slice) / 16, 1.30, y - 0.45, 1.45, 1.00, 1.20
  end
  if full and m >= SECONDARY_ID and ownLargePart(sec, m) >= 0 then
    return x - (part % 2) + 1, 0.90, y + 0.10, 0.95, 0.70, 0.75
  end
  return x - (part % 2) + 1, 0.95, y - floor(part / 2) + 0.65, 0.95, 0.67, 0.65
end

-- BrightenCrowns (ctr_voxel.c): the crowns 1.12 lighter, not the trunks
TreeArt.CROWNS = { { 0, 0, 32, 36 }, { 32, 32, 16, 32 }, { 64, 0, 16, 32 }, { 0, 64, 128, 32 },
                   { 0, 128, 32, 36 }, { 96, 128, 16, 32 }, { 0, 176, 48, 48 }, { 0, 224, 64, 32 },
                   { 80, 192, 48, 48 } }

-- gen_voxel_trees.py SOURCES: name, w, h, x, y
TreeArt.SOURCES = {
  { "tree_crown.png", 32, 36, 0, 0 }, { "tree_trunk.png", 32, 32, 32, 0 },
  { "tree_small_crown.png", 16, 32, 32, 32 }, { "tree_small_trunk.png", 16, 16, 48, 32 },
  { "tree_2_small_crown.png", 16, 32, 64, 0 }, { "tree_2_small_trunk.png", 16, 16, 80, 0 },
  { "tree_small_trunk_jungle.png", 16, 16, 48, 48 }, { "tree_small_trunk_grass_road.png", 16, 16, 80, 16 },
  { "tree_small_trunk_volcan.png", 16, 16, 64, 32 }, { "tree_crown_base_floor.png", 32, 32, 96, 0 },
  { "tree_crown_base.png", 32, 32, 0, 64 }, { "tree_crown_base_open.png", 32, 32, 32, 64 },
  { "tree_crown_mossdeep.png", 32, 32, 64, 64 }, { "tree_north_crown.png", 32, 32, 96, 64 },
  { "tree_base_mossdeep.png", 32, 16, 64, 96 }, { "tree_base_water_mossdeep.png", 32, 16, 96, 96 },
  { "tree_north_base_rock.png", 32, 16, 0, 96 }, { "tree_north_base_ash.png", 32, 16, 32, 96 },
  { "tall_grass.png", 16, 32, 80, 32 }, { "tall_grass_floor.png", 16, 16, 96, 32 },
  { "tree_small_trunk_access.png", 16, 16, 112, 32 },
  { "tree_crown_ash.png", 32, 36, 0, 128 }, { "tree_trunk_ash.png", 32, 32, 32, 128 },
  { "tree_trunk_soil.png", 32, 32, 64, 128 }, { "tree_small_crown_ash.png", 16, 32, 96, 128 },
  { "tree_small_trunk_ash.png", 16, 16, 112, 128 }, { "tree_small_trunk_evergrande.png", 16, 16, 112, 144 },
  { "tree_crown_mossdeep_large.png", 48, 48, 0, 176 }, { "tree_base_mossdeep_large.png", 48, 16, 48, 176 },
  { "tree_base_sand_mossdeep.png", 32, 16, 48, 192 },
  { "shrub_crown.png", 48, 32, 0, 224 }, { "shrub_crown_open.png", 16, 32, 48, 224 },
  { "shrub_floor.png", 48, 16, 64, 112 },
  { "tree_crown_birth_large.png", 48, 48, 80, 192 }, { "tree_base_birth_large.png", 64, 16, 0, 112 },
}
-- the six b198c08 fetched (an older bake's folder)
TreeArt.OLD = 6

return TreeArt
