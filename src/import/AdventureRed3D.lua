-- ADVENTURE RED'S 3D TABLES, MADE FROM THE PLAYER'S OWN IMPORT.
--
-- The shape mod (mods/DRAMATIC_SHAPE) asks three tables what a drawing is:
--   gen3_maps               which map wears which tilesets, indoors or out
--   gen3_behaviour_classes  what the cartridge says a tile does
--   gen3_metatiles          what each tile's own pixels look like
-- They come from the ROM, so they are written into the import cache
-- (data/generated/adventure_red_3d/) instead of shipping with the game.
--
-- ONLY THE MAPS BELOW.  The rest of the world is shaped by the hand-made set
-- pieces (data/adventure_red/setpieces.lua), which were tuned on top of
-- exactly these tables; more maps here would change what they stand on.

local Logger = require("src.core.Logger")

local M = {}

M.DIR = "data/generated/adventure_red_3d/"
local SHA1 = "b787edeb95f8b606ff33caaab3b257f24db6825c"

local MAPS = {
  "MAP_G01_N00", "MAP_G03_N00", "MAP_G03_N01", "MAP_G03_N19", "MAP_G03_N20",
  "MAP_G03_N41", "MAP_G03_N67", "MAP_G04_N00", "MAP_G04_N01", "MAP_G04_N02",
  "MAP_G04_N03", "MAP_G04_N04", "MAP_G04_N05", "MAP_G04_N06", "MAP_G04_N07",
  "MAP_G04_N08", "MAP_G04_N09", "MAP_G05_N00", "MAP_G05_N01", "MAP_G05_N02",
  "MAP_G05_N03", "MAP_G05_N06", "MAP_G05_N07", "MAP_G05_N08", "MAP_G05_N11",
}
-- the opening's maps, which are named and lit by hand
local HAND = {
  MAP_G03_N00 = { name = "PrologueGarden", kind = "route", lighting = "evening" },
  MAP_G04_N00 = { name = "NameEntryInterior" },
  MAP_G04_N01 = { name = "QuestionnaireInterior" },
  MAP_G04_N04 = { name = "OpeningInterior" },
  MAP_G04_N05 = { name = "StoryOutdoor", kind = "route", lighting = "evening" },
  MAP_G04_N06 = { name = "PalletRoute", kind = "route", lighting = "evening" },
}

local function buffer()
  local parts = {}
  return {
    write = function(_, text) parts[#parts + 1] = text end,
    text = function() return table.concat(parts) end,
  }
end

local function owner(key) return key and key:sub(9) or "" end   -- "TILESET_02D4BB4"

local function mapsTable(c)
  local out = buffer()
  out:write("-- Adventure Red maps for the 3D mode, written by the import.\nreturn {\n")
  out:write(('  version = 1, game = "adventure_red",\n  rom_sha1 = %q,\n  maps = {\n'):format(SHA1))
  for _, id in ipairs(MAPS) do
    local map = c.maps[id]
    if map then
      local pair, hand = c.tilesets[map.tileset] or {}, HAND[id] or {}
      local outdoor = map.outdoor == true
      local p, s = owner(pair.primaryKey), owner(pair.secondaryKey)
      out:write(("    [%q] = {\n      name = %q, layout = %q,\n"):format(
        id, "AdventureRed_" .. (hand.name or id), "AdventureRed_Layout_" .. tostring(map.layoutId)))
      out:write(("      primary = %q, secondary = %q,\n      owners = { primary = %q, secondary = %q },\n")
        :format("adventure_red_P" .. p, "adventure_red_S" .. s, "P" .. p, "S" .. s))
      out:write(("      kind = %q, outdoor = %s, lighting = %q,\n      tileset = %q,\n    },\n"):format(
        hand.kind or (outdoor and "town" or "facility"), tostring(outdoor), hand.lighting or "day", map.tileset))
    end
  end
  out:write("  },\n}\n")
  return out:text()
end

-- The cache stores a tile's behaviour as one byte, after the importer has
-- renumbered it.  The class comes from the ROM's own value; the table is keyed
-- by the cache's byte, because that is what the renderer reads.
local function behaviourTable(c, rom)
  local names = require("src.import.adventure_red_3d.BehaviourNames")
  local labels = require("src.import.adventure_red_3d.TileLabels")
  local inPrimary = c.inPrimary
  local placed, primary, keys = {}, {}, {}
  for _, id in ipairs(MAPS) do
    local map = c.maps[id]
    local pair = map and c.tilesets[map.tileset]
    local layout = map and c.layouts[map.layoutId]
    local blocks = (layout and layout.blocks) or (map and map.blocks)
    if pair and blocks then
      for i = 1, #blocks - 1, 2 do
        local tile = (blocks:byte(i) + blocks:byte(i + 1) * 256) % 1024
        local own, index = pair.primaryKey, tile
        if tile >= inPrimary then own, index = pair.secondaryKey, tile - inPrimary end
        if own then
          if not placed[own] then placed[own] = {}; keys[#keys + 1] = own end
          placed[own][index] = true
        end
      end
    end
  end
  for _, pair in pairs(c.tilesets) do
    if type(pair) == "table" and pair.primaryKey then primary[pair.primaryKey] = true end
  end
  table.sort(keys)
  local classes, pins = {}, {}
  local function pin(own, tile, class)
    local key = (primary[own] and "adventure_red_P" or "adventure_red_S") .. owner(own)
    pins[key] = pins[key] or {}
    pins[key][tile] = class
  end
  for _, own in ipairs(keys) do
    local set = c.owners[own]
    if set and type(set.attributes) == "string" and set.address then
      local attributes = assert(rom:pointer(set.address + 0x14), own .. ": no attributes")
      for index = 0, math.floor(#set.attributes / 2) - 1 do
        if placed[own][index] then
          local byte = set.attributes:byte(index * 2 + 1)
          local raw = rom:u32(attributes + index * 4) % 512
          local class = names[raw] and names[raw].class
          if class and byte == 0 and raw ~= 0 then
            -- the importer had no number for this meaning: name the tile instead
            pin(own, index + (primary[own] and 0 or inPrimary), class)
          elseif class then
            classes[byte] = classes[byte] or class
          end
        end
      end
    end
  end
  -- FENCE POSTS stand on flat ground rather than being raised as boxes, and a
  -- pond's brown RIM keeps its own drawing instead of the water's surface.
  local RIM = { [104] = true, [105] = true, [106] = true, [112] = true, [114] = true, [120] = true }
  for pairKey, byId in pairs(labels) do
    local pair = c.pairsUsed[pairKey] and c.tilesets[pairKey]
    for tile, label in pairs(pair and byId or {}) do
      if label.kind == "fence_post" then
        local own = tile < inPrimary and pair.primaryKey or pair.secondaryKey
        if own then pin(own, tile, "fence") end
      elseif label.kind == "shore" and RIM[tile] and pair.primaryKey then
        pin(pair.primaryKey, tile, "ground")
      end
    end
  end
  local out = buffer()
  local function sorted(t)
    local list = {}
    for k in pairs(t) do list[#list + 1] = k end
    table.sort(list)
    return list
  end
  out:write("-- What Adventure Red's tiles do, written by the import.\nreturn {\n")
  out:write(('  version = 1, game = "adventure_red",\n  rom_sha1 = %q,\n  behaviour = {\n'):format(SHA1))
  for _, byte in ipairs(sorted(classes)) do out:write(("    [0x%02X] = %q,\n"):format(byte, classes[byte])) end
  out:write("  },\n  pins = {\n")
  for _, key in ipairs(sorted(pins)) do
    out:write(("    [%q] = {\n"):format(key))
    for _, tile in ipairs(sorted(pins[key])) do out:write(("      [%d] = %q,\n"):format(tile, pins[key][tile])) end
    out:write("    },\n")
  end
  out:write("  },\n}\n")
  return out:text(), classes
end

-- A LOVE that only remembers pixels: the shape library bakes its atlas through
-- setPixel and the reader takes it back with getPixel, so no window is needed
-- and nothing of the running game is touched.
local function pixelsOnly()
  local function object(t) return setmetatable(t, { __index = function() return function() end end }) end
  local function newImageData(w, h)
    local px = {}
    return object({
      getWidth = function() return w end, getHeight = function() return h end,
      getDimensions = function() return w, h end,
      setPixel = function(_, x, y, r, g, b, a) px[y * w + x] = { r, g, b, a } end,
      getPixel = function(_, x, y)
        local c = px[y * w + x]
        if not c then return 0, 0, 0, 0 end
        return c[1], c[2], c[3], c[4]
      end,
    })
  end
  return {
    image = { newImageData = newImageData },
    graphics = object({ newImage = function(data)
      return object({ getWidth = function() return data:getWidth() end, getHeight = function() return data:getHeight() end,
        getDimensions = function() return data:getDimensions() end })
    end }),
    timer = love and love.timer,
  }
end

-- A private copy of the shape mod's libraries, so nothing the running mod has
-- cached is read or changed.
local function shapeLibrary(c, tables, classes)
  local MOD = "mods/DRAMATIC_SHAPE/"
  local game = { data = { tilesets = c.tilesets, map_tilesets = c.owners, constants = c.constants, maps = {} } }
  local env = setmetatable({ love = pixelsOnly(), Game = game }, { __index = _G })
  -- tile bakers of our own, so the engine's picture cache is left alone
  local bakers = {}
  local renderer = { gen3SheetsFor = function(tileset, _, layout)
    local baker = bakers[tileset.id]
    if not baker then
      baker = require("src.render.Gen3Tiles").new({ primary = c.owners[tileset.primaryKey],
        secondary = tileset.secondaryKey and c.owners[tileset.secondaryKey] or nil }, layout)
      baker:setAnimFrame(0)
      bakers[tileset.id] = baker
    end
    return { tiles = baker }
  end }
  env.require = function(name)
    if name == "src.core.Game" then return game end
    if name == "src.render.TileRenderer" then return renderer end
    return require(name)
  end
  local V, modules, data = {}, {}, {}
  local function run(path)
    local chunk = assert(love.filesystem.load(MOD .. path))
    setfenv(chunk, env)
    return chunk(V)
  end
  function V.require(name)
    if modules[name] == nil then modules[name] = run("lib/" .. name .. ".lua") end
    return modules[name]
  end
  function V.optional(name)
    local ok, value = pcall(V.require, name)
    return ok and value or nil
  end
  function V.data(name)
    if data[name] == nil then
      if tables[name] then
        data[name] = tables[name]
      elseif name == "gen3_shapes" then
        -- Emerald's behaviour rows give way to this cartridge's own
        local copy = {}
        for k, v in pairs(run("data/gen3_shapes.lua")) do copy[k] = v end
        copy.behaviour, copy.adventure_red_behaviour = classes, true
        data[name] = copy
      elseif name == "gen3_palings" or name == "setpieces" then
        data[name] = run("data/adventure_red/" .. name .. ".lua")
      else
        data[name] = run("data/" .. name .. ".lua")
      end
    end
    return data[name]
  end
  return V
end

local function readCache()
  local CacheFs = require("src.import.CacheFs")
  local function read(name)
    local rel = "data/generated/" .. name .. ".lua"
    local chunk = assert(loadstring(assert(CacheFs.read(rel), rel .. " is missing"), "@" .. rel))
    return chunk()
  end
  local all = read("maps")
  local c = { maps = {}, pairsUsed = {}, tilesets = read("tilesets"), constants = read("constants"),
              owners = read("map_tilesets"), layouts = read("map_layouts") }
  for _, id in ipairs(MAPS) do
    c.maps[id] = all[id]
    if all[id] then c.pairsUsed[all[id].tileset] = true end
  end
  c.inPrimary = c.constants.gen3Layout.metatilesInPrimary
  -- strips that only show a neighbour's edge carry their blocks on the map
  for id, map in pairs(c.maps) do
    if map.layoutId and map.blocks and not c.layouts[map.layoutId] then
      local pair = c.tilesets[map.tileset] or {}
      local function hex(key) return key and tonumber(key:sub(9), 16) end
      c.layouts[map.layoutId] = { id = map.layoutId, width = map.width, height = map.height,
        blocks = map.blocks, border = map.border, collisionCells = map.collisionCells,
        elevationCells = map.elevationCells, primaryTileset = hex(pair.primaryKey),
        secondaryTileset = hex(pair.secondaryKey) }
    end
  end
  return c
end

-- One finished table's source, for the 3D mod; nil when this player has not imported Adventure Red.
function M.read(name)
  if not tostring(name):match("^gen3_[%w_]+$") then return nil end
  local CacheFs = require("src.import.CacheFs")
  local prefix = CacheFs.prefix
  CacheFs.prefix = require("src.core.GameVersion").cachePrefix("adventure_red")
  local ok, source = pcall(CacheFs.read, M.DIR .. name .. ".lua")
  CacheFs.prefix = prefix
  return ok and source or nil
end

-- The three tables as Lua source, by name.
function M.make(c, rom)
  local files = {}
  files.gen3_maps = mapsTable(c)
  local classes
  files.gen3_behaviour_classes, classes = behaviourTable(c, rom)
  local tables = {
    gen3_maps = assert(loadstring(files.gen3_maps))(),
    gen3_behaviour_classes = assert(loadstring(files.gen3_behaviour_classes))(),
    gen3_metatiles = { version = 1, roles = {} },
    gen3_terraces = { version = 1, maps = {} },
  }
  local V = shapeLibrary(c, tables, classes)
  local H = { V = V, tilesets = c.tilesets, constants = c.constants, layouts = c.layouts, mapRec = c.maps,
              g3maps = tables.gen3_maps, layoutNames = {}, layIdxByName = {}, outdoor = {},
              Map = require("src.world.Map"), Gen3 = V.require("Gen3"), inPrimary = c.inPrimary }
  for id, entry in pairs(tables.gen3_maps.maps) do
    H.layoutNames[c.maps[id].layoutId] = { name = entry.layout }
    H.layIdxByName[entry.layout] = c.maps[id].layoutId
    if entry.outdoor then H.outdoor[entry.name] = true end
  end
  local census = buffer()
  require("src.import.adventure_red_3d.Census")(H, census)
  local roles = buffer()
  require("src.import.adventure_red_3d.Roles")(H, assert(loadstring(census:text()))(), roles,
    "-- What Adventure Red's tiles look like, written by the import.\n",
    require("src.import.adventure_red_3d.TunedRoles"))
  files.gen3_metatiles = roles:text()
  return files
end

-- Called at the end of the import, with the cache prefix still set.  A failure
-- costs the 3D mode its detail, never the import.
function M.write(rom)
  if not love.filesystem.getInfo("mods/DRAMATIC_SHAPE/lib/Gen3.lua") then
    Logger.info("Adventure Red 3D tables: the 3D mod is not installed")
    return false
  end
  local GameVersion = require("src.core.GameVersion")
  local previous = GameVersion.get()
  local ok, err = pcall(function()
    GameVersion.set("adventure_red")
    local CacheFs = require("src.import.CacheFs")
    for name, source in pairs(M.make(readCache(), rom)) do
      assert(CacheFs.write(M.DIR .. name .. ".lua", source))
    end
  end)
  GameVersion.set(previous)
  if ok then Logger.info("Adventure Red 3D tables written")
  else Logger.warn("Adventure Red 3D tables not written: %s", tostring(err)) end
  return ok
end

return M
