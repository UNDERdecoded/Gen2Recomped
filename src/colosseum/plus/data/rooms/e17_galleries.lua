-- COLOSSEUM+ UMBRAL round 2 room "plus:e17_galleries": THE UMBRAL WORKS, floor B2, room 5 of 8 - THE SETTLING GALLERIES
-- (chapter E17, COLOSSEUM_PLUS.md 21.3 / 21.4 P5). North of the tube ward. A maze of low SETTLING CHANNELS (waist-high
-- steel walls, so the north camera always sees Wes - the south-open rule) under a FOG OF CONCENTRATE (plus/umbral/
-- UmbralLook `fog`): only a LIGHT / RADIANT / IRIDESCENT LEAD lights a circle round Wes (LIGHT 40 u, RADIANT 70 u,
-- IRIDESCENT 92 u; nothing else 14 u - FLASH's plain light dies in the fog). DARK POOLS on some floors cost the party HP
-- (no block: a bright lead sees them and walks round). Three DEAD ENDS end in a DARKNESS WALL that folds Wes back to the
-- gallery mouth (a re-entry reset, never a soft-lock). DISTILLER KESTE at the mouth's west branch, DISTILLER BRAM in a
-- side channel off the middle (sight). THE ASSAY VAULT (north-west corner) is shut by a wall of darkness that only an
-- IRIDESCENT lead parts (optional; never needed). The exit (north, column 5) -> the CONTROL ROOM.
-- The maze is a 7 x 8 grid of 60 u cells (x -210..210, rows z -300..180; the south strip 180..210 is the mouth): a tree
-- of 55 passages (one way through, the rest branches). Original layout, built here from the passage list.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover2" }
local COLS, ROWS, CELL, X0, Z0, WH, TH = 7, 8, 60, -210, -300, 14, 10
-- the open passages "rc-rc" (row 0 = north, column 0 = west); every other cell side is a channel wall
local OPEN = {
  -- the way through: the mouth (7,3) -> the exit (0,5)
  "73-63", "63-62", "62-52", "52-51", "51-41", "41-31", "31-32", "32-33", "33-23", "23-13", "13-14", "14-24", "24-25", "25-15", "15-05",
  -- the east branch (dead end at 4,6: a darkness wall)
  "63-64", "64-65", "65-55", "55-56", "56-46",
  -- the middle branches
  "52-42", "42-43", "43-44", "44-54", "44-45", "43-53",
  -- the north-west: KESTE's cousin channels and the ASSAY VAULT (0,0)
  "31-21", "21-11", "11-10", "10-00", "21-22", "21-20", "20-30", "11-12", "12-02", "02-03", "03-04", "02-01",
  -- the north-east (dead end at 0,6: a darkness wall)
  "25-26", "26-16", "16-06", "26-36",
  -- BRAM's side channel
  "33-34", "34-35",
  -- the mouth row (dead end at 4,0: a darkness wall)
  "73-72", "72-71", "71-70", "70-60", "60-50", "50-40", "71-61", "73-74", "74-75", "75-76", "76-66",
}
local function cx(c) return X0 + CELL * c + CELL / 2 end
local function cz(r) return Z0 + CELL * r + CELL / 2 end
local function walls()
  local open = {}
  for _, p in ipairs(OPEN) do
    local a, b = p:match("^(%d%d)%-(%d%d)$")
    open[a .. "-" .. b], open[b .. "-" .. a] = true, true
  end
  local out = {}
  local h = TH / 2
  for r = 0, ROWS - 1 do
    for c = 0, COLS - 1 do
      local id = r .. c
      -- east side
      if c < COLS - 1 and not open[id .. "-" .. r .. (c + 1)] then
        local x = X0 + CELL * (c + 1)
        out[#out + 1] = { x - h, Z0 + CELL * r - h, x + h, Z0 + CELL * (r + 1) + h, WH }
      end
      -- south side (the last row's south side: the mouth wall with its gap at column 3)
      if r < ROWS - 1 and not open[id .. "-" .. (r + 1) .. c] then
        local z = Z0 + CELL * (r + 1)
        out[#out + 1] = { X0 + CELL * c - h, z - h, X0 + CELL * (c + 1) + h, z + h, WH }
      elseif r == ROWS - 1 and c ~= 3 then
        local z = Z0 + CELL * ROWS
        out[#out + 1] = { X0 + CELL * c - h, z - h, X0 + CELL * (c + 1) + h, z + h, WH }
      end
    end
  end
  return out
end
-- a dead end's darkness wall: the far side of a cell (the cloud) and the trigger just before it
local function deadEnd(r, c, side, id)
  local x, z = cx(c), cz(r)
  if side == "e" then return { id = id, x0 = x + 14, z0 = z - 26, x1 = x + 30, z1 = z + 26, h = 46 }, { id = "e17_" .. id .. "_at", x = x + 6, y = 0, z = z, w = 10, d = 40, script = "e17.deadend" } end
  if side == "w" then return { id = id, x0 = x - 30, z0 = z - 26, x1 = x - 14, z1 = z + 26, h = 46 }, { id = "e17_" .. id .. "_at", x = x - 6, y = 0, z = z, w = 10, d = 40, script = "e17.deadend" } end
  return { id = id, x0 = x - 26, z0 = z - 30, x1 = x + 26, z1 = z - 14, h = 46 }, { id = "e17_" .. id .. "_at", x = x, y = 0, z = z - 6, w = 40, d = 10, script = "e17.deadend" }
end
local cE, tE = deadEnd(4, 6, "n", "dark_e")
local cW, tW = deadEnd(4, 0, "n", "dark_w")
local cN, tN = deadEnd(0, 6, "n", "dark_n")
local NEVER = { flag = "e17.never_set" } -- (a darkness wall of a dead end never clears; the takeover drains the fog only)
local POOLS_DRAIN = { ["not"] = SECTION }
return {
  kind = "room",
  id = "plus:e17_galleries",
  base = "M1_houseA_1F",
  title = "SETTLING GALLERIES",
  -- 1 = in from the tube ward (the mouth, south); 2 = back from the control room (the exit cell, north)
  entries = { { 0, 0, 196, 180 }, { 120, 0, -262, 0 } },
  ground = {
    kind = "hall", x0 = -210, z0 = -300, x1 = 210, z1 = 214,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = walls(),
    clear = { 0.01, 0.0, 0.02 },
    light = { amb = { 0.17, 0.15, 0.22 }, inf = { { 0.3, 0.85, 0.4, 0.3, 0.28, 0.38 } },
      pts = { { -180, 40, -270, 0.75, 0.6, 0.9 }, { 120, 40, -270, 0.6, 0.3, 0.9 }, { 0, 40, 150, 0.6, 0.24, 0.9 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.55 } },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  umbral = {
    section = SECTION,
    -- P5: the fog (the lead's light) - drained once B2 is taken over
    fog = { clear = SECTION, radius = { [0] = 14, 40, 70, 92 },
      spots = { { cx(2), cz(7) - 10, 20 }, { cx(4), cz(3), 20 }, { cx(5), cz(0) - 12, 26 }, { -180, -270, 34, when = { flag = "e17.vault" } } } },
    -- DARK POOLS on the way (not a block; a bright lead walks round them)
    trenches = {
      { id = "pool1", x0 = cx(1) - 28, z0 = cz(5) - 26, x1 = cx(1) + 6, z1 = cz(5) + 26, flood = POOLS_DRAIN, block = false, hurt = 0.06, every = 1.6 },
      { id = "pool2", x0 = cx(2) - 26, z0 = cz(3) - 4, x1 = cx(2) + 26, z1 = cz(3) + 28, flood = POOLS_DRAIN, block = false, hurt = 0.06, every = 1.6 },
      { id = "pool3", x0 = cx(4) - 4, z0 = cz(1) - 28, x1 = cx(4) + 28, z1 = cz(1) + 28, flood = POOLS_DRAIN, block = false, hurt = 0.06, every = 1.6 },
      { id = "pool4", x0 = cx(3) - 28, z0 = cz(6) - 26, x1 = cx(3) + 4, z1 = cz(6) + 26, flood = POOLS_DRAIN, block = false, hurt = 0.06, every = 1.6 },
    },
    -- the darkness walls: three dead ends (never clear) and the ASSAY VAULT's (an IRIDESCENT lead parts it)
    clouds = {
      { id = cE.id, x0 = cE.x0, z0 = cE.z0, x1 = cE.x1, z1 = cE.z1, h = cE.h, clear = NEVER },
      { id = cW.id, x0 = cW.x0, z0 = cW.z0, x1 = cW.x1, z1 = cW.z1, h = cW.h, clear = NEVER },
      { id = cN.id, x0 = cN.x0, z0 = cN.z0, x1 = cN.x1, z1 = cN.z1, h = cN.h, clear = NEVER },
      { id = "vault_wall", x0 = -206, z0 = -250, x1 = -154, z1 = -230, h = 50, clear = { flag = "e17.vault" } },
    },
    tanks = {
      -- the ASSAY VAULT's sample (a small tank already gold: the Works' first purified batch)
      { id = "assay", x = -180, z = -284, r = 8, h = 34, level = 0.7, lit = { flag = "e17.vault" } },
    },
    glows = {
      { -180, 20, -270, 22, a = 0.5, lit = { flag = "e17.vault" } },
      { cx(2), 18, cz(7) - 10, 10, a = 0.5 }, { cx(4), 18, cz(3), 10, a = 0.5 }, { cx(5), 24, cz(0) - 14, 14, a = 0.4 },
    },
    stripes = { { -30, 178, 30, 182 }, { cx(5) - 28, -298, cx(5) + 28, -294 } },
    lamps = { { -206, 40, 100 }, { 206, 40, 100 }, { -206, 40, -120 }, { 206, 40, -120 }, { cx(5), 46, -298 } },
    grade = { a = 0.06, vignette = 0.6 },
  },
  obstacles = {
    { id = "e17_vault_case", kind = "sign", x = -196, y = 0, z = -276, f = 90, look = "e17.vault_case", piece = "signage.wall_terminal", when = { flag = "e17.vault" } },
  },
  npcs = {
    { id = "e17_keste", char = 29, x = cx(2) - 8, y = 0, z = cz(7) - 10, f = 90, trainer = "e17.keste", sight = 84, name = "e17.keste_name" },
    { id = "e17_bram", char = 29, x = cx(4) + 10, y = 0, z = cz(3), f = 270, trainer = "e17.bram", sight = 74, name = "e17.bram_name" },
  },
  triggers = {
    { id = "e17_galleries_in", x = 0, y = 0, z = 192, w = 40, d = 12, script = "e17.galleries" },
    tE, tW, tN,
    -- the vault: its darkness wall (from cell 1,0) and, once parted, the sample's case
    { id = "e17_vault_at", x = -180, y = 0, z = -220, w = 40, d = 10, script = "e17.vault" },
    { id = "e17_vault_take", x = -180, y = 0, z = -262, w = 30, d = 10, script = "e17.vault_take", when = { flag = "e17.vault" } },
  },
  props = {
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 50, z = 210, f = 180, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = cx(5), y = 56, z = -299, f = 0, solid = false },
  },
  doors = {
    { id = "to_ward", x = 0, y = 0, z = 236, r = 10, to = { room = "plus:e17_ward", entry = 2 } },
    { id = "to_control", x = cx(5), y = 0, z = -292, r = 10, to = { room = "plus:e17_control", entry = 1 },
      look = { room = "M4_out", set = 2, x = cx(5), y = 0, z = -298, f = 0 } }, -- polishC: a real door in the north wall (the disc's glass sliding door, hm/HmDoor; it opens - D1_out set 2 / 3 panels stay shut) - it was a warp under a red light bar
  },
}
