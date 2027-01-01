-- tools/test_adventure_red_setpieces.lua  (headless; POKEPORT_DATA_DIR = the Adventure Red import)
-- Phase 4 of Adventure Red Voxel: the set-piece engine (lib/AdventureRedSetPieces.lua)
-- against the LOCAL profile (data/adventure_red/setpieces.lua + models/, written by
-- tools/adventure_red/voxel/gen_setpieces.lua) and every imported outdoor map:
--   * placement counts per map, measured once and asserted (body anchors; the
--     ring of border blocks the voxel build also models is counted apart);
--   * no cell is claimed twice;
--   * every tree / trunk / bush cell on every map is claimed (bar the listed
--     roof-overlap ids);
--   * every model is valid: each triangle's texels in ONE 8x8 tile of ONE
--     metatile, every texel's metatile placed on an imported map, the model's
--     footprint inside its pattern's claim box.
-- MEASURE=1 prints the counts instead of asserting them.
package.path = './?.lua;./?/init.lua;' .. package.path
local GEN = assert(os.getenv('POKEPORT_DATA_DIR'), 'set POKEPORT_DATA_DIR'):gsub('\\', '/')
local MEASURE = os.getenv('MEASURE') == '1'
local maps = dofile(GEN .. '/maps.lua')
local layouts = dofile(GEN .. '/map_layouts.lua')
local labels = dofile('src/import/adventure_red_3d/TileLabels.lua')
local source = dofile('tools/adventure_red/voxel/setpiece_patterns.lua')
local PROFILE = 'mods/DRAMATIC_SHAPE/data/adventure_red/'
local prof = dofile(PROFILE .. 'setpieces.lua')
local SP = assert(loadfile('mods/DRAMATIC_SHAPE/lib/AdventureRedSetPieces.lua'))({})

local checks, fails = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then fails = fails + 1; print('FAIL ' .. msg) end
end

-- measured 2026-10-13 from the six imported outdoor maps (MEASURE=1):
-- body anchors per pattern, and the ring of border blocks round each map
local EXPECT = {
  MAP_G03_N00 = { tree = 148, bush = 10, remnant = 1, ring = 276, house = 4, center = 1, lab = 1, boulder = 8, bank = 149, mailbox = 2, stairs = 2, plaque = 2 },
  MAP_G03_N19 = { tree = 241, bush = 0, remnant = 1, ring = 270, boulder = 2, bank = 35, plaque = 2 },
  MAP_G03_N67 = { tree = 36, bush = 0, remnant = 0, ring = 0, boulder = 0, bank = 0 },
  MAP_G04_N04 = { tree = 59, bush = 0, remnant = 0, ring = 186, boulder = 0, bank = 15 },
  MAP_G04_N05 = { tree = 74, bush = 0, remnant = 0, ring = 174, boulder = 2, bank = 7, plaque = 1 },
  MAP_G04_N06 = { tree = 282, bush = 4, remnant = 0, ring = 276, boulder = 0, bank = 6 },
}
local RING = 6 -- cells: Structures' 12-tile ring

-- the generated profile is the source's copy
check(type(prof.primaries) == 'table', 'profile has primaries')
for hex, p in pairs(source.primaries) do
  local g = prof.primaries[hex]
  check(g and #g.setpieces == #p.setpieces, 'profile matches source for primary ' .. hex
        .. ' (re-run tools/adventure_red/voxel/gen_setpieces.lua)')
  if g then
    for i, s in ipairs(p.setpieces) do
      check(g.setpieces[i] and g.setpieces[i].name == s.name and g.setpieces[i].model == s.model,
            'profile pattern ' .. i .. ' is ' .. s.name)
    end
  end
end

-- the floor painted under claimed cells: plain meadow only (Phase 1 `grass`
-- labels), never tall grass, flowers, shore or sand
for hex, p in pairs(source.primaries) do
  local g = prof.primaries[hex]
  if hex == '02D4BB4' then goto nextprimary end   -- the interiors: floors are per pattern (checked below)
  check(type(p.floor) == 'table' and #p.floor > 0, 'source states a floor for primary ' .. hex)
  check(g and type(g.floor) == 'table' and #g.floor == #(p.floor or {}), 'profile floor matches source')
  for _, id in ipairs(p.floor or {}) do
    -- (the second outdoor primary has no tile labels; its floors were read off the tile sheet: meadow, pale meadow, earth, sand)
    local ok = hex == '08C7BF4' and ({ [2] = 1, [17] = 1, [55] = 1, [59] = 1, [145] = 1, [169] = 1 })[id] ~= nil
    for _, pairKey in ipairs(hex == '02D4A94' and { 'TILESET_02D4A94_02D4AAC', 'TILESET_02D4A94_02D4B24' } or {}) do
      local e = labels[pairKey][id]
      if e then
        check(e.kind == 'grass' and id ~= 11 and id ~= 12 and id ~= 54,
              'floor id ' .. id .. ' is plain meadow in ' .. pairKey)
        ok = true
      end
    end
    check(ok, 'floor id ' .. id .. ' is a labelled tile')
  end
  ::nextprimary::
end

-- ---- the models ----
local placedIds = {}
local ids = {}
for id, m in pairs(maps) do
  if type(m) == 'table' and m.tileset and labels[m.tileset] and m.outdoor and not id:match('^MAP_G_%d+_N_%d+$') then
    ids[#ids + 1] = id
  end
end
table.sort(ids)
-- the whole cartridge is imported now; the voxel work covers the maps measured below, the rest wait for their wave
do local kept = {} for _, id in ipairs(ids) do if MEASURE or EXPECT[id] then kept[#kept + 1] = id end end ids = kept end
local function grid(m)
  local lay = layouts[m.layoutId]
  return (lay and lay.blocks) or m.blocks, (lay and lay.width) or m.width, (lay and lay.height) or m.height
end
for _, id in ipairs(ids) do
  local b = grid(maps[id])
  for i = 1, #b - 1, 2 do placedIds[(b:byte(i) + b:byte(i + 1) * 256) % 1024] = true end
end
-- every tile placed anywhere in the world, by primary and by secondary tileset
local placedBy = {}
for _, m in pairs(maps) do if type(m) == 'table' and m.tileset then
  local pri, sec = m.tileset:match('^TILESET_(%x+)_(%x+)$')
  local b = pri and grid(m)
  if b then
    placedBy[pri], placedBy[sec] = placedBy[pri] or {}, placedBy[sec] or {}
    for i = 1, #b - 1, 2 do local id = (b:byte(i) + b:byte(i + 1) * 256) % 1024; placedBy[id < 640 and pri or sec][id] = true end
  end
end end
local modelOf = {}
for hex, p in pairs(prof.primaries) do
  for _, pat in ipairs(p.setpieces) do if pat.model then
    local path = PROFILE .. 'models/' .. pat.model .. '.setpiece.lua'
    local okL, m = pcall(dofile, path)
    check(okL and type(m) == 'table', 'model loads: ' .. path)
    if okL and type(m) == 'table' then
      modelOf[pat.model] = m
      local ok, why = SP.validModel(m)
      check(ok, 'model ' .. pat.model .. ' valid (' .. tostring(why) .. ')')
      check(#m.tris > 0, 'model ' .. pat.model .. ' has triangles')
      local bad = nil
      local named = {}
      for _, q in ipairs(p.setpieces) do   -- every pattern that stands this model
        if q.model == pat.model then
          for _, mc in ipairs(q.match) do for _, id in ipairs(mc[3]) do named[id] = true end end
        end
      end
      for _, t in ipairs(m.tris) do
        for j = 1, 3 do 
          local id = t[j][4]
          local ok2 = placedIds[id] or named[id] or (id < 640 and (placedBy[hex] or {})[id])
          if hex ~= '02D4A94' or pat.secondary then ok2 = named[id] or (id < 640 and (placedBy[hex] or {})[id]) end
          for _, sec in ipairs(pat.secondary or {}) do ok2 = ok2 or (id >= 640 and (placedBy[sec] or {})[id]) end
          if not ok2 then bad = id end
        end
      end
      check(bad == nil, 'model ' .. pat.model .. ' texels on placed metatiles (bad ' .. tostring(bad) .. ')')
      -- footprint inside the claim box
      local minx, maxx, miny, maxy = 1e9, -1e9, 1e9, -1e9
      for _, c in ipairs(pat.claim) do
        minx, maxx = math.min(minx, c[1]), math.max(maxx, c[1])
        miny, maxy = math.min(miny, c[2]), math.max(maxy, c[2])
      end
      local o = pat.origin or { 0, 0 }
      check(o[1] >= minx and o[2] >= miny and o[1] + m.footprint.w - 1 <= maxx
            and o[2] + m.footprint.h - 1 <= maxy,
            'model ' .. pat.model .. ' footprint inside its claim box')
      -- geometry within the footprint's plan (a model may reach up, not out
      -- past the cells it claims, by more than one cell)
      local out = 0
      for _, t in ipairs(m.tris) do
        for j = 1, 3 do
          local x, z = t[j][1], t[j][3]
          if x < -16 or z < -16 or x > m.footprint.w * 16 + 16 or z > m.footprint.h * 16 + 16 then out = out + 1 end
        end
      end
      check(out == 0, 'model ' .. pat.model .. ' stays within a cell of its footprint')
    end
  end end
end

-- ---- placements per map ----
local TREE_KIND = { tree_canopy = true, tree_trunk = true, bush = true }
for _, id in ipairs(ids) do
  local m = maps[id]
  local blocks, W, H = grid(m)
  local border = {}
  if type(m.border) == 'string' and #m.border >= 8 then
    for i = 0, 3 do border[i + 1] = (m.border:byte(i * 2 + 1) + m.border:byte(i * 2 + 2) * 256) % 1024 end
  end
  -- the engine's view: the body, then the 2x2 border patch tiled outward
  -- the ring of border blocks, on every map that has a border patch (the
  -- INDOOR-typed scene MAP_G04_N04 included: its border is drawn too)
  local ring = #border == 4 and RING or 0
  local function metaAt(cx, cy)
    if cx < -ring or cy < -ring or cx >= W + ring or cy >= H + ring then return nil end
    if cx < 0 or cy < 0 or cx >= W or cy >= H then
      return border[(cy % 2) * 2 + (cx % 2) + 1]
    end
    local i = (cy * W + cx) * 2 + 1
    return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
  end
  local list = SP.patternsFor(m.tileset, prof)
  check(list ~= nil, id .. ' has set-piece patterns')
  if list then
    local placed = SP.find(list, metaAt, -ring, W + ring - 1, -ring, H + ring - 1)
    local n = { tree = 0, bush = 0, remnant = 0, ring = 0, house = 0, center = 0, lab = 0, boulder = 0, bank = 0, mailbox = 0, stairs = 0, plaque = 0 }
    local seen, dup = {}, 0
    for _, p in ipairs(placed) do
      local body = p.ax >= 0 and p.ay >= 0 and p.ax < W and p.ay < H
      if body then n[p.pattern.name] = (n[p.pattern.name] or 0) + 1 else n.ring = n.ring + 1 end
      for _, c in ipairs(p.cells) do
        local k = c[2] * 8192 + c[1]
        if seen[k] then dup = dup + 1 end
        seen[k] = true
      end
    end
    check(dup == 0, id .. ' no cell claimed twice (' .. dup .. ')')
    -- coverage over the body
    local lab = labels[m.tileset]
    local missed = {}
    for cy = 0, H - 1 do
      for cx = 0, W - 1 do
        local mt = metaAt(cx, cy)
        local e = lab[mt]
        local isHouse = (mt >= 433 and mt <= 459) or (mt >= 144 and mt <= 180) or (mt >= 720 and mt <= 757 and mt ~= 725) -- 725 is a boulder, not the lab
          or mt == 48 or mt == 56 or mt == 725
        if ((e and TREE_KIND[e.kind] and not prof.unclaimed[mt]) or isHouse) and not seen[cy * 8192 + cx] then
          missed[#missed + 1] = ('%d@%d,%d'):format(mt, cx, cy)
        end
      end
    end
    check(#missed == 0, id .. ' every tree cell claimed; missed ' .. #missed .. ': '
          .. table.concat(missed, ' ', 1, math.min(#missed, 12)))
    if MEASURE then
      print(('  %s = { tree = %d, bush = %d, remnant = %d, ring = %d, house = %d, center = %d, lab = %d, boulder = %d, bank = %d, mailbox = %d, stairs = %d, plaque = %d },'):format(
        id, n.tree, n.bush, n.remnant, n.ring, n.house, n.center, n.lab, n.boulder, n.bank, n.mailbox, n.stairs, n.plaque))
    else
      local e = EXPECT[id]
      check(e ~= nil, id .. ' has measured counts')
      if e then
        check(n.tree == e.tree and n.bush == e.bush and n.remnant == e.remnant and n.ring == e.ring
              and n.house == (e.house or 0) and n.center == (e.center or 0) and n.lab == (e.lab or 0)
              and n.boulder == (e.boulder or 0) and n.bank == (e.bank or 0) and n.mailbox == (e.mailbox or 0) and n.stairs == (e.stairs or 0) and n.plaque == (e.plaque or 0),
              ('%s counts tree %d/%d bush %d/%d remnant %d/%d ring %d/%d house %d/%d center %d/%d lab %d/%d boulder %d/%d'):format(
              id, n.tree, e.tree, n.bush, e.bush, n.remnant, e.remnant, n.ring, e.ring, n.house, e.house or 0,
              n.center, e.center or 0, n.lab, e.lab or 0, n.boulder, e.boulder or 0))
      end
    end
  end
end

local MESA_N01 = 293
-- ---- VIRIDIAN (pair 02D4AC4, which has no tile labels): the buildings and the mountain's rock ----
-- MAP_G03_N01: the green flat-roof buildings, the teal house (the Pallet house with Viridian's door 71 and roof
-- corners) and the Center (roof row 736..738) are stood as models, and the mountain's rock tiles are NOT banks
-- (the ridge pattern is limited to the Pallet pairs).
do
  local m = maps.MAP_G03_N01
  if m then
    local blocks, W, H = grid(m)
    local function metaAt(cx, cy)
      if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
      local i = (cy * W + cx) * 2 + 1
      return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
    end
    local list = SP.patternsFor(m.tileset, prof)
    check(list ~= nil, 'MAP_G03_N01 has set-piece patterns')
    local n = {}
    if list then
      for _, p in ipairs(SP.find(list, metaAt, 0, W - 1, 0, H - 1)) do
        local k = p.pattern.name
        if k == 'bank' and p.pattern.bank and p.pattern.bank.lift == 7 then k = 'ridge' end   -- Pallet's ridge pattern (not the flower bed)
        n[k] = (n[k] or 0) + 1
      end
    end
    if MEASURE then
      print(('  VIRIDIAN greenroof = %d, house = %d, center = %d, martroof = %d, ridge = %d, mesa = %d'):format(n.greenroof or 0, n.house or 0, n.center or 0, n.martroof or 0, n.ridge or 0, n.mesa or 0))
    else
      check((n.greenroof or 0) == 3, 'Viridian: three green-roof buildings (' .. tostring(n.greenroof) .. ')')
      check((n.house or 0) == 1, 'Viridian: the teal house stands as a house (' .. tostring(n.house) .. ')')
      check((n.center or 0) == 1, 'Viridian: the Center stands as the Center (' .. tostring(n.center) .. ')')
      check((n.martroof or 0) == 1, 'Viridian: the Mart stands as a Mart (' .. tostring(n.martroof) .. ')')
      check((n.ridge or 0) == 0, 'Viridian: its rock tiles are not Pallet ridge banks (' .. tostring(n.ridge) .. ')')
      check((n.mesa or 0) == MESA_N01, 'Viridian: mesa cells (' .. tostring(n.mesa) .. ')')
    end
  end
end

-- ---- VIRIDIAN FOREST (pair 02D4DC4): its own 3 x 2 tree stands as a model, no cell claimed twice ----
do
  local m = maps.MAP_G01_N00
  if m then
    local blocks, W, H = grid(m)
    local function metaAt(cx, cy)
      if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
      local i = (cy * W + cx) * 2 + 1
      return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
    end
    local list = SP.patternsFor(m.tileset, prof)
    check(list ~= nil, 'MAP_G01_N00 has set-piece patterns')
    local n, seen, dup = 0, {}, 0
    if list then
      for _, p in ipairs(SP.find(list, metaAt, 0, W - 1, 0, H - 1)) do
        if p.pattern.name == 'foresttree' then n = n + 1 end
        for _, c in ipairs(p.cells) do
          local k = c[2] * 8192 + c[1]
          if seen[k] then dup = dup + 1 end
          seen[k] = true
        end
      end
    end
    if MEASURE then print(('  FOREST foresttree = %d'):format(n)) else
      check(n >= 300, 'Viridian Forest: its trees stand as models (' .. n .. ')')
      check(dup == 0, 'Viridian Forest: no cell claimed twice (' .. dup .. ')')
    end
  end
end

-- ---- THE VIRIDIAN GYM'S GROUNDS (MAP_G05_N06, pair 02D4AC4): the Gym stands as a model ----
do
  local m = maps.MAP_G05_N06
  if m then
    local blocks, W, H = grid(m)
    local function metaAt(cx, cy)
      if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
      local i = (cy * W + cx) * 2 + 1
      return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
    end
    local list = SP.patternsFor(m.tileset, prof)
    check(list ~= nil, 'MAP_G05_N06 has set-piece patterns')
    local gyms, cells = 0, 0
    if list then
      for _, p in ipairs(SP.find(list, metaAt, 0, W - 1, 0, H - 1)) do
        if p.pattern.name == 'gymhall' then gyms = gyms + 1; cells = #p.cells end
      end
    end
    if MEASURE then print(('  GYM gymhall = %d (%d cells)'):format(gyms, cells)) else
      check(gyms == 1, 'Viridian Gym grounds: the Gym stands as a model (' .. gyms .. ')')
      check(cells == 33, 'Viridian Gym grounds: it claims its 33 cells (' .. cells .. ')')
    end
  end
  -- the north tree row of Viridian (crown pair 739 / 740) stands as trees
  local v = maps.MAP_G03_N01
  if v then
    local blocks, W, H = grid(v)
    local function metaAt(cx, cy)
      if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
      local i = (cy * W + cx) * 2 + 1
      return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
    end
    local list = SP.patternsFor(v.tileset, prof)
    local crown = 0
    if list then
      for _, p in ipairs(SP.find(list, metaAt, 0, W - 1, 0, H - 1)) do
        if p.pattern.name == 'tree' and p.pattern.match[1][3][1] == 739 then crown = crown + 1 end
      end
    end
    if not MEASURE then check(crown == 5, 'Viridian: the 739 / 740 crown pairs stand as trees (' .. crown .. ')') end
  end
end

-- the buildings the player reported broken: each stands as a model where the map draws it
for id, want in pairs({ MAP_G03_N06 = { flats = 2, hotel = 1, arcade = 2, gymhall = 1 }, MAP_G03_N48 = { hotel = 3 }, MAP_G03_N79 = { flats = 1 },
                        MAP_G03_N96 = { gate2_s = 1, greenroof = 3 }, MAP_G06_N29 = { gate2_s = 1, greenroof = 6 }, MAP_G03_N97 = { gate2_n = 1 } }) do
  local v = maps[id]
  local blocks, W, H = grid(v)
  local got = {}
  for _, p in ipairs(SP.find(SP.patternsFor(v.tileset, prof), function(cx, cy)
    if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
    local i = (cy * W + cx) * 2 + 1
    return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
  end, 0, W - 1, 0, H - 1)) do got[p.pattern.name] = (got[p.pattern.name] or 0) + 1 end
  for k, n in pairs(want) do check(got[k] == n, id .. ' ' .. k .. ' x' .. n .. ' (' .. tostring(got[k]) .. ')') end
end

-- ---- INTERIOR FURNITURE (Phase 12c): placements per interior map ----
-- Red's room: the TV's top (655 / 663) is placed over the rug by a map script, so it is added here
local SCRIPT = { MAP_G04_N01 = { ['6,4'] = 655, ['7,4'] = 663 } }
-- measured 2026-10-14 (MEASURE=1)
local EXPECT_INT = {
  MAP_G04_N00 = { plant = 4, stair_up = 1, stool = 3, table = 1 },
  MAP_G04_N01 = { bed = 1, furniture = 3, pc = 1, stairwell = 1, stool = 1, tv = 1 },
  MAP_G04_N02 = { plant = 4, stool = 4, table = 1 },
  MAP_G04_N03 = { cabinet = 1, furniture = 7, labdesk = 9, plant = 10, server = 1 },
  MAP_G04_N07 = { plant = 4, stool = 4, table = 1 },
  MAP_G04_N08 = { plant = 5, stool = 4, table = 1 },
  MAP_G04_N09 = { balcony = 1, healer = 1, pcdesk = 1, pcstairs = 1, pctable = 2, pcterm = 2, plant = 6, stool = 8 },
  -- Viridian: the Center is Pallet's layout and tileset (same furniture), the Mart's two display cases
  MAP_G05_N11 = { balcony = 1, healer = 1, pcdesk = 1, pcstairs = 1, pctable = 2, pcterm = 2, plant = 6, stool = 8 },
  MAP_G05_N03 = { showcase = 1, showcase_half = 1, martcounter = 1, martregister = 1, martcase = 1 },
  -- the Viridian Gym: Rhydon statues and busts
  MAP_G05_N01 = { statue = 14 },
}
local INT = { 'MAP_G04_N00', 'MAP_G04_N01', 'MAP_G04_N02', 'MAP_G04_N03', 'MAP_G04_N07', 'MAP_G04_N08', 'MAP_G04_N09', 'MAP_G05_N11', 'MAP_G05_N03', 'MAP_G05_N01' }
for _, id in ipairs(INT) do
  local m = maps[id]
  local blocks, W, H = grid(m)
  local function metaAt(cx, cy)
    if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
    local over = SCRIPT[id] and SCRIPT[id][cx .. ',' .. cy]
    if over then return over end
    local i = (cy * W + cx) * 2 + 1
    return (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
  end
  local list = SP.patternsFor(m.tileset, prof)
  check(list ~= nil, id .. ' has interior patterns')
  local placed = SP.find(list or {}, metaAt, 0, W - 1, 0, H - 1)
  local n, seen, dup = {}, {}, 0
  for _, p in ipairs(placed) do
    if #p.cells > 0 then n[p.pattern.name] = (n[p.pattern.name] or 0) + 1 end
    for _, c in ipairs(p.cells) do
      local k = c[2] * 8192 + c[1]
      if seen[k] then dup = dup + 1 end
      seen[k] = true
    end
  end
  check(dup == 0, id .. ' no interior cell claimed twice')
  local keys = {}
  for k in pairs(n) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = k .. ' = ' .. n[k] end
  if MEASURE then
    print(('  %s = { %s },'):format(id, table.concat(parts, ', ')))
  else
    local e = EXPECT_INT[id] or {}
    local same = true
    for k, v in pairs(e) do if n[k] ~= v then same = false end end
    for k, v in pairs(n) do if e[k] ~= v then same = false end end
    check(same, id .. ' furniture counts { ' .. table.concat(parts, ', ') .. ' }')
  end
end
-- a pattern that names a secondary tileset fires only on its own pair
do
  local ln = SP.patternsFor('TILESET_02D4BB4_02D4E84', prof)   -- N02 / N07 / N08: no secondary art is placed
  local names = {}
  for _, pat in ipairs(ln or {}) do names[pat.name] = (names[pat.name] or 0) + 1 end
  check(names.bed == nil and names.tv == nil, 'the bed and TV patterns are limited to their own pair')
  check((names.plant or 0) >= 2 and names.stair_up == 2 and names.table == 2 and (names.stool or 0) >= 2, 'the primary patterns (two tables: the usual one and the long one of Trovita) apply on every interior pair')
  local c74 = SP.patternsFor('TILESET_02D4BB4_02D4C74', prof)
  local got = {}
  for _, pat in ipairs(c74 or {}) do got[pat.name] = true end
  check(got.bed and got.tv and got.stairwell, 'the room pair has the bed, TV and stairwell')
end

-- THE EDITOR HAS THE LAST WORD: an override on any claimed cell releases its placement
do
  local placed = {
    { pattern = { name = 'tree' }, cells = { { 4, 4 }, { 5, 4 }, { 4, 5 } } },
    { pattern = { name = 'tree' }, cells = { { 9, 9 } } },
    { pattern = { name = 'bush' }, cells = { { 12, 3 } } },
  }
  local kept, n = SP.releaseEdited(placed, nil)
  check(#kept == 3 and n == 0, 'no edits: every placement stays')
  kept, n = SP.releaseEdited(placed, { voxelEdits = { ['5,4'] = { h = 32 } } })
  check(#kept == 2 and n == 1 and kept[1].cells[1][1] == 9, 'a cell override releases the whole placement')
  kept, n = SP.releaseEdited(placed, { voxelTileEdits = { ['19,19'] = { art = 'wall' } } })
  check(#kept == 2 and n == 1, 'a tile override (the SE tile of the cell) releases it')
  kept, n = SP.releaseEdited(placed, { voxelEdits = { ['0,0'] = {} } })
  check(#kept == 3, 'an override elsewhere releases nothing')
end


-- THE GYM'S ROOF HAS NO BACK BAND OF BACKGROUND ART, AND THE DISPLAY CASES LIE LOW (user play-tests 2026-10-18 / 2026-10-28).
-- The Gym roof's top rows hold what the GBA draws behind the building (a tree, the rooftop sign); they are stretched from one
-- clean roof row now: every roof triangle in the back band shares a single art row.  The Mart's glass cases are low boxes.
do
  local function load(name)
    local okL, m = pcall(dofile, PROFILE .. 'models/' .. name .. '.setpiece.lua')
    return okL and m or nil
  end
  local gym = load('gymhall')
  check(gym ~= nil, 'the gymhall model loads')
  if gym then
    -- a round hall under a dome
    local top = 0
    for _, t in ipairs(gym.tris) do for _, v in ipairs(t) do top = math.max(top, v[2]) end end
    check(top > 40, 'Gym: a dome, not a slab (' .. top .. ' high)')
  end
  for _, name in ipairs({ 'showcase', 'showcase_half', 'martcase', 'martcounter' }) do
    local m = load(name)
    local top = 0
    for _, t in ipairs(m and m.tris or {}) do for _, v in ipairs(t) do if v[2] > top then top = v[2] end end end
    check(m ~= nil and top > 0 and top <= 20, 'Mart ' .. name .. ' lies low (top ' .. top .. ' <= 20)')
  end
end

if fails == 0 then print(('ALL %d CHECKS PASSED'):format(checks)) else print(('%d of %d checks FAILED'):format(fails, checks)) end
