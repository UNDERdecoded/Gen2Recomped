-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ INTERIORS round 1: the INTERIOR DRESSING KIT (COLOSSEUM_PLUS.md 17.14).
--
-- What the disc's interiors do (studied from the field's own camera, yaw 0 / pitch 0.85 / distance 80, in
-- M3_houseA/B, M1_houseB/C, M1_shop, M1_pc, M3_pc, M3_shop, M2_houseA, M2_shop, M4_kanpo, M4_houseA, M4_shop,
-- S1_shop - kit scratch_claude/colosseum/interiors1):
--   * SMALL rooms: 80-100 u wide, 65-80 u deep, walls 20-27 u; the room fills the screen from the doorway.
--   * The NORTH wall carries the room's main run (kitchen counter + stove + fridge, shop shelves, the heal
--     counter, a bed with its head to the wall, a TV); above it shelves of bottles / plates, a lit window,
--     pictures, a wall fan, lamps. Everything on it faces SOUTH - the camera.
--   * Side walls carry bookcases, wardrobes, dressers, lockers and crates, their fronts turned INTO the room
--     (west wall: front east; east wall: front west) - the camera sees them at an angle, never their backs.
--   * The middle holds one or two FLOOR GROUPS (a rug with a low table, a table with a cloth and chairs, a
--     display stand) left and right of the walk from the door, which stays clear.
--   * Corners: potted plants, vases, crates / drums (the Under), bins.
--   * Shops and centres: the clerk / nurse stands BEHIND a counter against the north wall, facing south.
--   * Light: warm, bright, baked in; lamps and lit windows add the accents.
--
-- The kit: STYLES (one per kind of room and town look) name the pieces for each SLOT; M.layout(room, spec) turns
-- a style into ordinary `props` for the room's bounds, keeping the doorway walk, the NPC spots and the porch free,
-- turning each piece only by the wall it stands on (every `furnish.*` piece faces +z at f = 0, CAMERA RULE).
-- Pure: it returns entity lists; assets/Dress applies them to the room records at content load.

local M = {}
M.stats = { layouts = 0, placed = 0, dropped = 0 }

-- ---- surfaces: the room's floor / walls from a DISC INTERIOR'S atlas, by reference (hm/HmDress records) ----------
M.SURFACES = {
  -- Agate: M3_houseA_1F's own parquet, pale plaster, the zig-zag wainscot band, plank trim
  agate_home = {
    floor = { room = "M3_houseA_1F", mat = 1, px = { 0, 0, 256, 128 }, tile = 28 },
    wall = { room = "M3_houseA_1F", mat = 1, px = { 0, 128, 256, 128 }, tile = 34 },
    band = { room = "M3_houseA_1F", mat = 1, px = { 0, 256, 256, 128 }, tile = 20, h = 9 },
    trim = { room = "M3_houseA_1F", mat = 1, px = { 256, 256, 64, 128 }, tile = 10 },
    plate = { room = "M3_houseA_1F", mat = 1, px = { 0, 384, 128, 128 }, tile = 18 },
  },
  -- Pyrite / the Under: the Under's dark tiled floor (M4_kanpo_1F), Pyrite's rusty yellow wall plates and brown
  -- riveted strip (M2_houseA_1F's atlas)
  scrap_home = {
    floor = { room = "M4_kanpo_1F", mat = 21, px = { 512, 128, 128, 128 }, tile = 20 },
    wall = { room = "M2_houseA_1F", mat = 2, px = { 320, 64, 192, 192 }, tile = 26 },
    band = { room = "M2_houseA_1F", mat = 2, px = { 0, 256, 256, 64 }, tile = 28, h = 7 },
    trim = { room = "M2_houseA_1F", mat = 2, px = { 0, 256, 256, 64 }, tile = 28 },
  },
}
-- (the other looks reuse assets/Buildings' presets: home_phenac, pc, mart, home_pyrite, home_wood)

-- ---- styles ------------------------------------------------------------------------------------------------
-- slots: north = { west, centre, east } (floor pieces against the north wall), high = { west, centre, east, lamps }
-- ({ piece, y }), west / east = side-wall pieces (front into the room), floor = { west, east } (groups beside the
-- walk), corners = { sw, se, nw, ne }, host = { piece, inside, mat? } (a counter the clerk stands behind:
-- `inside` = the clerk's depth from the counter's back, < 0 = behind a desk; `mat` = an unsolid strip at its front),
-- size = { w, d, wallH }, surface = preset name.
local function H(piece, y) return { piece = piece, y = y } end
M.STYLES = {
  agate_home = {
    size = { w = 100, d = 70, wallH = 22 }, surface = "agate_home",
    north = { west = { "furnish.agate_kitchen_b" }, centre = { "furnish.tv_flat" }, east = { "furnish.agate_bed" } },
    high = { west = H("furnish.agate_wall_shelf_b", 13.9), centre = H("signage.lit_panel", 9), east = H("furnish.picture_torchic", 11),
      lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "furnish.agate_side_table" }, east = { "furnish.dresser" },
    floor = { west = "furnish.agate_table_cloth", east = "furnish.table_rug_gold" },
    corners = { sw = "furnish.potted_plant", se = "interiors.vase_green" },
  },
  -- the Day-Care: Della's front room (a desk she stands behind, a waiting corner, the family's kitchen and bed)
  agate_daycare = {
    size = { w = 104, d = 72, wallH = 22 }, surface = "agate_home",
    host = { piece = "interiors.reception_desk", inside = -5 },
    north = { west = { "furnish.agate_kitchen" }, east = { "furnish.agate_bed", "furnish.agate_side_table" } },
    high = { west = H("furnish.agate_wall_shelf", 13.8), centre = H("signage.lit_panel", 10), east = H("furnish.picture_torchic", 11),
      lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "interiors.chair_wood" }, east = { "furnish.dresser" },
    floor = { west = "furnish.agate_table_cloth", east = "furnish.table_rug_gold" },
    corners = { sw = "furnish.potted_plant", se = "furnish.potted_plant" },
  },
  -- the herb keeper / a healer's cottage: jars, a kitchen, tubes of tonics
  agate_herbs = {
    size = { w = 96, d = 68, wallH = 22 }, surface = "agate_home",
    north = { west = { "furnish.agate_kitchen" }, centre = { "furnish.tv_flat" }, east = { "furnish.agate_bed" } },
    high = { west = H("furnish.agate_wall_shelf", 13.8), east = H("furnish.picture_torchic", 11), lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "furnish.agate_chair" }, east = { "furnish.glass_tube", "furnish.glass_tube" },
    floor = { west = "furnish.agate_table_cloth", east = "furnish.agate_side_table" },
    corners = { sw = "furnish.bonsai", se = "furnish.potted_plant" },
  },
  phenac_home = {
    size = { w = 100, d = 70, wallH = 22 }, surface = "home_phenac",
    north = { west = { "interiors.kitchen_counter" }, centre = { "interiors.tv_set" }, east = { "interiors.bed_teal" } },
    high = { west = H("interiors.bottle_shelf", 15.8), centre = H("signage.lit_panel", 10), east = H("furnish.picture_red", 11),
      lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "furnish.wardrobe" }, east = { "interiors.vase_green" },
    floor = { west = "furnish.table_rug_gold", east = "interiors.armchair" },
    corners = { sw = "furnish.potted_plant", se = "interiors.vase_red" },
  },
  pyrite_home = {
    size = { w = 100, d = 70, wallH = 22 }, surface = "scrap_home",
    north = { west = { "interiors.kitchen_counter" }, centre = { "interiors.desk" }, east = { "furnish.bed_purple_bin" } },
    high = { west = H("interiors.bottle_shelf", 15.8), centre = H("signage.poster", 12), east = H("interiors.wall_fan_copper", 13),
      lamps = { H("furnish.wall_sconce", 10) } },
    west = { "furnish.locker" }, east = { "interiors.crate_tower" },
    floor = { west = "interiors.table_stools", east = "interiors.armchair" },
    corners = { sw = "furnish.bonsai", se = "interiors.barrel_crate" },
  },
  -- tinker / scrap / depot rooms: work benches and junk
  scrap_room = {
    size = { w = 100, d = 70, wallH = 22 }, surface = "scrap_home",
    north = { west = { "interiors.desk_b" }, centre = { "interiors.crate_stack_small" }, east = { "furnish.bed_purple_bin" } },
    high = { west = H("signage.poster", 12), centre = H("signage.wall_terminal", 9), east = H("interiors.wall_fan_copper", 13),
      lamps = { H("furnish.wall_sconce", 10) } },
    west = { "furnish.locker" }, east = { "furnish.under_drums" },
    floor = { west = "furnish.junk_heap", east = "interiors.table_dark" },
    corners = { sw = "furnish.trash_bin", se = "furnish.under_crates" },
  },
  -- a boss's office (the road's enemy outposts): the boss behind his desk, screens, lockers, crates
  boss_office = {
    size = { w = 100, d = 70, wallH = 22 }, surface = "scrap_home",
    host = { piece = "interiors.desk", inside = -5 },
    north = { west = { "furnish.locker" }, east = { "interiors.crate_stack_small", "interiors.barrels_crate" } },
    high = { west = H("signage.poster", 12), centre = H("signage.screen_green", 10), east = H("signage.wall_terminal", 9),
      lamps = { H("furnish.wall_sconce", 10), H("furnish.wall_sconce", 10) } },
    west = { "interiors.crate_tower" }, east = { "furnish.under_drums" },
    floor = { west = "interiors.table_stools", east = "furnish.junk_heap" },
    corners = { sw = "furnish.under_crate_stack", se = "furnish.trash_bin" },
  },
  -- POKeMON centre / rest house: the nurse behind the heal counter, a PC terminal, a waiting table
  pc = {
    size = { w = 104, d = 74, wallH = 23 }, surface = "pc",
    host = { piece = "furnish.pc_counter_white", inside = 19, mat = 8 },
    north = { west = { "furnish.dresser" }, east = { "furnish.pc_terminal" } },
    high = { west = H("furnish.picture_torchic", 11), centre = H("furnish.pc_sign", 19), east = H("signage.lit_panel", 10),
      lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "interiors.locker" }, east = { "furnish.pc_chair", "furnish.pc_chair" },
    floor = { east = "furnish.pc_table" },
    corners = { sw = "furnish.potted_plant", se = "furnish.potted_plant" },
  },
  pc_agate = {
    size = { w = 104, d = 74, wallH = 23 }, surface = "agate_home",
    host = { piece = "furnish.pc_counter_wood", inside = 15 },
    north = { west = { "furnish.dresser" }, east = { "furnish.pc_terminal" } },
    high = { west = H("furnish.picture_torchic", 11), east = H("signage.lit_panel", 10), lamps = { H("lights.wall_lamp_round", 15) } },
    west = { "furnish.agate_side_table" }, east = { "furnish.pc_chair", "furnish.pc_chair" },
    floor = { east = "furnish.pc_table", west = "furnish.agate_table_cloth" },
    corners = { sw = "furnish.potted_plant", se = "furnish.bonsai" },
  },
  -- marts: shelves along the north wall, display stands either side of the walk, the clerk behind a counter
  mart = {
    size = { w = 118, d = 74, wallH = 23 }, surface = "mart",
    host = { piece = "interiors.reception_desk", inside = -5 },
    north = { west = { "furnish.mart_shelf_wood" }, east = { "furnish.mart_shelf_wood" } },
    high = { centre = H("signage.lit_panel", 12), lamps = { H("lights.wall_lamp_round", 17), H("lights.wall_lamp_round", 17) } },
    west = { "furnish.mart_case_pyrite" }, east = { "interiors.crate_stack_small" },
    floor = { west = "furnish.mart_stand_white_a", east = "furnish.mart_stand_white_b" },
    corners = { sw = "furnish.potted_plant", se = "furnish.potted_plant" },
  },
  mart_wood = {
    size = { w = 118, d = 74, wallH = 23 }, surface = "agate_home",
    host = { piece = "interiors.reception_desk", inside = -5 },
    north = { west = { "furnish.mart_shelf_wood" }, east = { "furnish.mart_shelf_wood" } },
    high = { centre = H("signage.lit_panel", 12), lamps = { H("lights.wall_lamp_round", 17), H("lights.wall_lamp_round", 17) } },
    west = { "furnish.agate_side_table" }, east = { "interiors.barrel_crate" },
    floor = { west = "furnish.mart_stand_wood", east = "furnish.mart_stand_wood" },
    corners = { sw = "furnish.potted_plant", se = "interiors.vase_green" },
  },
  mart_scrap = {
    size = { w = 118, d = 74, wallH = 23 }, surface = "scrap_home",
    host = { piece = "furnish.mart_counter_pyrite", inside = 14 },
    north = { west = { "interiors.crate_stack_small", "interiors.barrels_crate" }, east = { "furnish.mart_case_pyrite" } },
    high = { west = H("signage.poster", 12), east = H("interiors.wall_fan_copper", 13), lamps = { H("furnish.wall_sconce", 10) } },
    west = { "furnish.locker" }, east = { "furnish.under_drums" },
    floor = { west = "furnish.mart_stand_under", east = "furnish.junk_heap" },
    corners = { sw = "furnish.trash_bin", se = "furnish.under_crate_stack" },
  },
}
-- town look -> style per room kind (assets/Dress `furnish = { look = "agate", kind = "home" }`)
M.LOOKS = {
  agate = { home = "agate_home", pc = "pc_agate", mart = "mart_wood", herbs = "agate_herbs" },
  phenac = { home = "phenac_home", pc = "pc", mart = "mart" },
  gateon = { home = "agate_home", pc = "pc", mart = "mart" },
  realgam = { home = "phenac_home", pc = "pc", mart = "mart" },
  pyrite = { home = "pyrite_home", pc = "pc", mart = "mart_scrap" },
  outskirt = { home = "agate_home", pc = "pc_agate", mart = "mart_scrap" },
  under = { home = "scrap_room", pc = "pc", mart = "mart_scrap" },
  snagem = { home = "scrap_room", pc = "pc", mart = "mart_scrap" },
}
function M.styleFor(look, kind)
  local l = M.LOOKS[look or ""]
  return l and l[kind or "home"] or nil
end

-- ---- geometry -----------------------------------------------------------------------------------------------
M.LANE = 12        -- half width of the walk kept clear from the doorway (the doorway is 32 u wide)
M.NPC_R = 9        -- an NPC's spot keeps this radius clear
M.WALL_GAP = 0.6   -- a piece's back stands this far off its wall

-- a piece's footprint (w along x, d along z, h) at f = 0 after its own yaw; nil for unknown / original models
function M.dims(ref)
  local okC, Catalog = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not okC then return nil end
  local def = Catalog.get(ref)
  if not (def and type(def.box) == "table") then return nil end
  local b = def.box
  local s = def.scale or 1
  local w, h, d = (b[4] - b[1]) * s, (b[5] - b[2]) * s, (b[6] - b[3]) * s
  local y = math.floor(((def.yaw or 0) % 180) / 90 + 0.5) % 2
  if y == 1 then w, d = d, w end
  return w, d, h, def
end

local function r1(v) return math.floor(v * 10 + 0.5) / 10 end

-- the layout: room = { x0, z0, x1, z1, npcs = { {x, z, id} }, keep = { {x0,z0,x1,z1} } }, style name or table
-- -> props (list), moves ({ [npc id] = { x, z, f } }), log (list of strings)
function M.layout(room, style, opts)
  opts = opts or {}
  local st = type(style) == "table" and style or M.STYLES[style]
  local log = {}
  if not st then return {}, {}, { "no style " .. tostring(style) } end
  M.stats.layouts = M.stats.layouts + 1
  local x0, z0, x1, z1 = room.x0, room.z0, room.x1, room.z1
  local W = x1 - x0
  local bay = W / 3
  local taken = {} -- footprints { x0, z0, x1, z1 }
  local props, moves = {}, {}
  local prefix = opts.prefix or "fn_"
  local n = 0
  -- reserved: the walk from the doorway to the room's middle, the NPCs' spots, explicit keeps
  local reserved = { { -M.LANE, (z0 + z1) / 2, M.LANE, z1 + 40 } }
  local host = st.host and opts.host
  for _, np in ipairs(room.npcs or {}) do
    if not (host and np.id == host) then reserved[#reserved + 1] = { np.x - M.NPC_R, np.z - M.NPC_R, np.x + M.NPC_R, np.z + M.NPC_R } end
  end
  for _, k in ipairs(room.keep or {}) do reserved[#reserved + 1] = k end
  local function overlaps(a, b) return a[1] < b[3] and a[3] > b[1] and a[2] < b[4] and a[4] > b[2] end
  local function free(fp, ignoreReserved)
    if fp[1] < x0 - 0.01 or fp[3] > x1 + 0.01 or fp[2] < z0 - 0.01 or fp[4] > z1 + 0.01 then return false end
    for _, t in ipairs(taken) do if overlaps(fp, t) then return false end end
    if not ignoreReserved then for _, r in ipairs(reserved) do if overlaps(fp, r) then return false end end end
    return true
  end
  local function add(ref, x, y, z, f, fp, extra)
    n = n + 1
    local e = { id = prefix .. n, piece = ref, x = r1(x), y = r1(y or 0), z = r1(z), f = f or 0 }
    for k, v in pairs(extra or {}) do e[k] = v end
    props[#props + 1] = e
    if fp then taken[#taken + 1] = fp end
    M.stats.placed = M.stats.placed + 1
    return e
  end
  local function drop(ref, why) M.stats.dropped = M.stats.dropped + 1; log[#log + 1] = ("dropped %s (%s)"):format(tostring(ref), why) end

  -- 1. the host's counter (north centre) and the host behind it. As on the disc (M1_pc / M3_pc / M2_shop / M3_shop:
  -- the nurse / clerk is an ordinary character row standing INSIDE or BEHIND the counter, no counter trigger plane;
  -- the talk reaches across the counter): the counter piece is drawn without collision, its SOLID BAND (from just
  -- in front of the host to the counter's front, less a floor mat) is a collision-only block of the room, and the
  -- host carries `across` = the talk distance from the band's front (assets/Counter: A from the front of the counter)
  local blocks = {}
  if host and st.host then
    local ref = st.host.piece
    local w, d = M.dims(ref)
    if w then
      local inside = st.host.inside or -5
      local back = inside < 0 and math.max(z0 + M.WALL_GAP, z0 + 4 - inside) or z0 + M.WALL_GAP
      local zc = back + d / 2
      local hz = back + inside
      local band0 = inside < 0 and back or hz + 4
      local front = back + d - (st.host.mat or 0)
      add(ref, 0, 0, zc, 0, { -w / 2, back, w / 2, back + d }, { coll = "none", counter = true })
      blocks[#blocks + 1] = { r1(-w / 2 + 1), r1(band0), r1(w / 2 - 1), r1(front) }
      moves[host] = { x = 0, z = r1(hz), f = 0, across = r1(front + 4.5 - hz + 4) }
    else drop(ref, "no dims") end
  end

  -- 2. the north wall: bays west / centre / east, pieces side by side
  local function northRun(list, bx0, bx1, align)
    if type(list) ~= "table" then return end
    local tot = 0
    local dims = {}
    for i, ref in ipairs(list) do local w, d = M.dims(ref); dims[i] = { w = w, d = d }; if w then tot = tot + w + 2 end end
    -- west: packed from the west wall eastwards; east: from the east wall westwards; centre: centred
    local cx = align == "west" and x0 + 1 or align == "east" and x1 - tot + 1 or (bx0 + bx1) / 2 - tot / 2 + 1
    for i, ref in ipairs(list) do
      local w, d = dims[i].w, dims[i].d
      if not w then drop(ref, "no dims") else
        local x, z = cx + w / 2, z0 + d / 2 + M.WALL_GAP
        local fp = { x - w / 2, z - d / 2, x + w / 2, z + d / 2 }
        if free(fp) then add(ref, x, 0, z, 0, fp) else drop(ref, "north wall taken") end
        cx = cx + w + 2
      end
    end
  end
  local nb = st.north or {}
  northRun(nb.west, x0, x0 + bay, "west")
  if not (host and st.host) then northRun(nb.centre, x0 + bay, x1 - bay, "centre") end
  northRun(nb.east, x1 - bay, x1, "east")

  -- 3. high on the north wall (shelves, windows, pictures, lamps): no floor footprint
  local hb = st.high or {}
  local function high(h, x)
    if type(h) ~= "table" then return end
    local w, d = M.dims(h.piece)
    if not w then drop(h.piece, "no dims"); return end
    add(h.piece, x, h.y or 12, z0 + d / 2 + 0.3, 0)
  end
  high(hb.west, x0 + bay / 2)
  high(hb.centre, 0)
  high(hb.east, x1 - bay / 2)
  for i, lp in ipairs(hb.lamps or {}) do
    -- lamps between the bays
    high(lp, (i % 2 == 1) and (x0 + bay) or (x1 - bay))
  end

  -- 4. side walls: fronts into the room (west wall f = 90, east wall f = 270); placed from the north end
  local function side(list, wallX, sign)
    local zc = z0 + 6
    for _, ref in ipairs(list or {}) do
      local w, d = M.dims(ref)
      if not w then drop(ref, "no dims") else
        -- turned: the piece's width runs along z, its depth along x
        local placed = false
        for _ = 1, 8 do
          local z = math.max(zc, z0 + 1) + w / 2
          local x = wallX + sign * (d / 2 + M.WALL_GAP)
          local fp = { x - d / 2, z - w / 2, x + d / 2, z + w / 2 }
          if z + w / 2 > z1 - 16 then break end -- (the south corners stay for the corner pieces)
          if free(fp) then add(ref, x, 0, z, sign > 0 and 90 or 270, fp); zc = z + w / 2 + 3; placed = true; break end
          zc = zc + 6
        end
        if not placed then drop(ref, "side wall taken") end
      end
    end
  end

  -- 5. floor groups beside the walk
  local fl = st.floor or {}
  local function floorGroup(ref, sign)
    if not ref then return end
    local w, d = M.dims(ref)
    if not w then drop(ref, "no dims"); return end
    local zc = (z0 + z1) / 2 + 4
    local x = sign * math.max(M.LANE + w / 2 + 3, W / 4)
    if math.abs(x) + w / 2 > W / 2 - 1 then x = sign * (W / 2 - 1 - w / 2) end
    for _, dx in ipairs({ 0, 6, -6, 12 }) do
      for _, dz in ipairs({ 0, -6, 6, -12, 12, -18 }) do
        local z, xx = zc + dz, x + sign * dx
        local fp = { xx - w / 2, z - d / 2, xx + w / 2, z + d / 2 }
        if free(fp) then add(ref, xx, 0, z, 0, fp); return end
      end
    end
    drop(ref, "floor taken")
  end
  floorGroup(fl.west, -1)
  floorGroup(fl.east, 1)
  -- (side walls after the floor groups: the room's centrepieces come first)
  side(st.west, x0, 1)
  side(st.east, x1, -1)

  -- 6. corners (south corners sit by the low south wall, still clear of the doorway)
  local cn = st.corners or {}
  local function corner(ref, cx, cz)
    if not ref then return end
    local w, d = M.dims(ref)
    if not w then drop(ref, "no dims"); return end
    local x = cx < 0 and x0 + w / 2 + 1 or x1 - w / 2 - 1
    local z = cz < 0 and z0 + d / 2 + 1 or z1 - d / 2 - 1
    local fp = { x - w / 2, z - d / 2, x + w / 2, z + d / 2 }
    if free(fp) then add(ref, x, 0, z, 0, fp) else drop(ref, "corner taken") end
  end
  corner(cn.sw, -1, 1); corner(cn.se, 1, 1); corner(cn.nw, -1, -1); corner(cn.ne, 1, -1)
  return props, moves, log, blocks
end

return M
