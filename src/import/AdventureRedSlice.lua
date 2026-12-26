-- The first native Adventure Red import is deliberately a story slice, not a
-- claim that the whole hack is FireRed-compatible.  This module is the single
-- boundary shared by the extractor, the generated-cache validator, and tests.

local AdventureRedSlice = {}

-- Original first-time/no-saga-skip opening, before S08023F0's first flag
-- mutation. Read from SaveBlock1.flags on the verified cartridge, not from
-- the retail manifest's ResetAllMapFlags list. The reference observed 251
-- set flags: 0406..04FF and 0838. Opening actors 0400..0405 remain visible.
-- See tests/fixtures/adventure_red/boot_state.json for capture provenance.
function AdventureRedSlice.bootState()
  local flags = {}
  for id = 0x0406, 0x04FF do flags[#flags + 1] = ('FLAG_G3_%04X'):format(id) end
  flags[#flags + 1] = 'FLAG_G3_0838'
  return {flags=flags, romSha1='b787edeb95f8b606ff33caaab3b257f24db6825c',
    source='Original cartridge SaveBlock1.flags; first-time opening before S08023F0 flag writes',
    confidence='reference-observed'}
end

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for key, item in pairs(value) do out[key] = copy(item) end
  return out
end

local function sortedUnique(values, key)
  local seen, out = {}, {}
  for _, value in ipairs(values or {}) do
    local id = key and key(value) or value
    if id ~= nil and not seen[id] then
      seen[id] = true
      out[#out + 1] = value
    end
  end
  table.sort(out, function(a, b)
    local aa = key and key(a) or a
    local bb = key and key(b) or b
    return tostring(aa) < tostring(bb)
  end)
  return out
end

local function orderedUnique(values, key)
  local seen, out = {}, {}
  for _, value in ipairs(values or {}) do
    local id = key and key(value) or value
    if id ~= nil and not seen[id] then
      seen[id] = true
      out[#out + 1] = value
    end
  end
  return out
end

local function label(address)
  return ("S%07X"):format(address)
end

local function textKey(offset)
  return ("TEXT_%06X"):format(offset)
end

-- Task 1's six-map inventory is kept here as a small, ROM-derived boundary.
-- The report remains the evidence source; this copy lets a native import run
-- without depending on an untracked work/ file being present at runtime.
local OPENING_INVENTORY = {
  source = "tools/adventure_red_opening_probe.py / opening inventory",
  map_ids = require("src.import.AdventureRedMaps").mapIds,
  layout_ids = require("src.import.AdventureRedMaps").layoutIds,
  species_ids = {
    1, 4, 17, 21, 33, 39, 52, 60, 61, 63, 77, 83, 97, 104,
    118, 144, 145, 146, 151, 250, 273, 289, 324,
    -- Chapter 2 scripts and wild tables
    2, 7, 16, 19, 29, 32, 54, 64, 67, 72, 84, 113,
    3, 15, 24, 115, 130, 148, -- Viridian Forest
    -- Chapters 3-5 scripts and wild tables (Phase 22 draft; assertComplete decides)
    5, 10, 11, 13, 14, 23, 25, 50, 56, 79, 95, 98, 116, 119, 120, 129, 147,
    405, 773, 853, 1082, 1334,
    -- Chapters 6-7, Bonus 1/2 scripts, trainers and wild tables (Phase 23 draft; assertComplete decides)
    20, 22, 27, 35, 37, 41, 42, 43, 44, 46, 58, 69, 74, 81, 88, 100, 109, 111, 112, 121,
    215, 848, 849, 1207, 1328, 1329,
  },
  -- The patched cartridge assigns the first Rocket battle to row zero.
  trainer_ids = { 0, 1, 225, 226, 227, 522, 2, 3, 4, 5, 6, 8, 9, 10, 11,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 32, 33 },
  overworld_gfx_ids = {
    0, 8, 17, 19, 20, 22, 23, 24, 25, 26, 27, 28, 30, 32, 35,
    40, 49, 50, 55, 56, 58, 60, 71, 83, 84, 85, 88, 90, 92,
    108, 110, 111, 112, 115, 120, 124, 125, 126, 128, 129, 130,
    131, 132, 133, 138, 140,
  },
  required_scene_assets = {
    { name = "red", kind = "story-cast" },
    { name = "green", kind = "story-cast" },
    { name = "blue", kind = "story-cast" },
    { name = "silver", kind = "story-cast" },
    { name = "yellow", kind = "story-cast" },
    { name = "wicked_woman", kind = "story-cast" },
    { name = "deoxys_entity_two", kind = "story-cast" },
    { name = "lorelei", kind = "story-cast" },
    { name = "professor_oak", kind = "story-cast" },
    { name = "mayla", kind = "story-cast" },
    { name = "kelly", kind = "story-cast" },
    { name = "team_rocket", kind = "story-cast" },
    { name = "mew", kind = "story-cast" },
    { name = "nidorino", kind = "story-cast" },
    { name = "poliwhirl", kind = "story-cast" },
    { name = "opening_scene_1", kind = "scene" },
    { name = "opening_scene_2", kind = "scene" },
    { name = "opening_scene_3", kind = "scene" },
  },
  checkpoint = {
    label = "green_mew_checkpoint",
    map_id = "MAP_G04_N06",
    story_flag = "ADVENTURE_RED_GREEN_MEW_COMPLETE",
    evidence_text = {
      "Grunt: I’m looking for the Phantom Pokémon so get lost!",
      "Mew: Meewww!",
      "That’s the Phantom Pokémon!!",
    },
    confidence = "validated-shape",
  },
}

-- The first native import now carries the complete ten-years-ago handoff:
-- Pallet Town's bedroom/interior/town plus the garden/forest maps used by the
-- Poliwag attack and the five-years-later Chapter 1 opening. Keeping these
-- ids here makes extraction and the runtime boundary agree.
local AdventureRedMaps = require("src.import.AdventureRedMaps")
local PROLOGUE_MAP_IDS = AdventureRedMaps.mapIds
local PROLOGUE_LAYOUT_IDS = AdventureRedMaps.layoutIds
local PROLOGUE_GFX_IDS = {
  0, 1, 2, 17, 24, 26, 27, 28, 30, 32, 35, 40, 55, 56, 58, 60, 71,
  83, 84, 85, 88, 90, 108, 110, 115, 120, 124, 125, 126, 128,
  129, 131, 132, 133, 138, 7, 19, 31, 54, 64, 73, 76, 94, 111,
  117, 118, 122, 130, 134,
  16, 18, 34, 41, 47, 48, 68, 72, 96, 116, -- Chapter 2 (Viridian, Route 1)
  11, 13, 20, 22, 23, 25, 29, 33, 39, 42, 49, 51, 52, 53, 62, 66, 69, 75, 80, 81, 86, 87, 91, 92, 95, 98, 105, 136, 137, 139, 140, 141, 143, 147, -- Chapters 3-5
  14, 21, 43, 44, 45, 50, 57, 61, 65, 97, 99, 100, 113, 121, 123, 144, 145, 146, 148, 149, 150, 151, -- Chapters 6-7, Bonus 1/2 (plain ids)
  389, 394, 397, 399, 400, 401, 402, 403, 404, 405, 406, 407, 512, 513, 514, 517, 519, 555, 779, 812, -- bank-offset ids (Phase 23 draft)
}
local PROLOGUE_SCENE_ASSETS = {
  { name = "red", kind = "story-cast" },
  { name = "green", kind = "story-cast" },
  { name = "blue", kind = "story-cast" },
  { name = "silver", kind = "story-cast" },
  { name = "yellow", kind = "story-cast" },
  { name = "wicked_woman", kind = "story-cast" },
  { name = "deoxys_entity_two", kind = "story-cast" },
  { name = "lorelei", kind = "story-cast" },
  { name = "professor_oak", kind = "story-cast" },
  { name = "mayla", kind = "story-cast" },
  { name = "kelly", kind = "story-cast" },
  { name = "team_rocket", kind = "story-cast" },
  { name = "mew", kind = "story-cast" },
  { name = "nidorino", kind = "story-cast" },
  { name = "poliwhirl", kind = "story-cast" },
}
local PROLOGUE_ANCHORS = {
  opening = "Prologue",
  room = "Mayla: Young man, put that",
  -- The ROM probe prints the raw $FD $01 pair as {P01}; the Gen 3
  -- extractor decodes that pair to the runtime token {PLAYER}.
  interior = "{PLAYER}: Hmm",
  checkpoint = "Pallet Town",
}

-- The checked-in slice must remain usable without the developer's temporary
-- work/ inventory. These are the ROM-derived roots and text pointers for the
-- six-map prologue/handoff boundary; the generated cache contains the
-- corresponding Sxxx and TEXT_xxx records.
local PROLOGUE_SCRIPT_ROOTS = {
  8397808, 8399152, 8399487, 8399938, 8399992, 8400062, 8400157, 8400255,
  8400270, 8400285, 8400300, 8400310, 8400325, 8400340, 8400801, 8400811,
  8401089, 8401212, 8401414, 8401593, 8402394, 8402422, 8402482, 8402541,
  8402639, 8402702, 8402733, 8402760, 8402785, 8402805, 8405314, 8405333,
  8405656, 8405686, 8405696, 8405938, 8405993, 8406274, 8406393, 8406440,
  8406662, 8406694, 8427827, 8427916, 8427925, 8427943, 8427983, 8428001,
  8428019, 8428037, 8428081, 8429436, 8429466, 8433067, 8437981, 8438449,
  8438650, 8439097, 8457552, 8457599, 8476396, 8482407, 8482429, 8482607,
  8482618, 8482629, 8482669, 8604984, 8605345, 8818541, 8822906, 8822927,
  8822933, 9043662, 9044229, 9044420, 9044546, 9046007, 9046037, 9046404,
  9046414, 9914611, 9917779, 9917791, 9917803, 9917809, 9917821, 9917827,
  9950160, 9950245, 10197447, 10248233, 10248548, 10248738, 10270634, 10310641,
  10310662, 10310668, 10310691, 10310715, 10341522, 10439034, 10439315, 21075472,
  21128592, 21128611, 21128630, 21134131, 21158153, 21176467, 21176649, 21176686,
  21176723, 21176760, 21176797, 21176834, 21226836, 21235951, 21239804, 21295931,
  21337157, 21337216, 21394966, 21408468, 21589107, 21601145, 21601149, 21613820,
  21909664, 21909683, 21909702, 21909835, 21910618, 21930836, 21936900, 21937474,
  21937486, 21938451, 21938597, 21938904, 21944064, 21944745, 21944823, 21948048,
  21948125, 21948320, 21949639, 21950306, 24133602, 24133636, 24133665, 24133731,
  24133737, 24181348, 24181739, 24181761, 24189065, 24190101, 24190153, 24190530,
  24192541, 24192854, 24193428, 24206297, 24254457, 24255638, 24255669, 24334122,
  24346758, 24347838, 24361448, 24361537,
}
local PROLOGUE_TEXT_POINTERS = {
  8399092, 8399574, 8399948, 8400002, 8400072, 8400529, 8400821, 8400974,
  8401018, 8401224, 8402649, 8402712, 8402743, 8402770, 8402795, 8402815,
  8405559, 8405706, 8405823, 8406196, 8406284, 8406450, 8406888, 8407670,
  8408848, 8430730, 8482778, 8482812, 8818585, 9045556, 9046132, 9046439,
  21944873, 24134596, 24189174, 24190166, 24349969, 24350308, 24352978, 24353011,
}

local function filteredPrologueInventory()
  local source = AdventureRedSlice.openingInventory()
  local selected = {}
  for _, id in ipairs(PROLOGUE_MAP_IDS) do selected[id] = true end
  local out = {
    id = "adventure_red_prologue",
    phase = "prologue",
    source = source.source,
    rom_sha1 = source.rom_sha1,
    map_ids = {},
    layout_ids = copy(PROLOGUE_LAYOUT_IDS),
    script_roots = copy(PROLOGUE_SCRIPT_ROOTS),
    text_pointers = copy(PROLOGUE_TEXT_POINTERS),
    -- Trainer battle rows are part of the same first-chapter slice.  Keeping
    -- the ROM's five opening trainer indexes here lets the Gen 3 trainer-art
    -- stage decode their portraits from the patched cartridge; dropping them
    -- left the battle logic and party data present but every trainer intro
    -- picture nil.
    species_ids = copy(source.species_ids or {}),
    trainer_ids = copy(source.trainer_ids or {}),
    overworld_gfx_ids = copy(PROLOGUE_GFX_IDS),
    required_scene_assets = copy(PROLOGUE_SCENE_ASSETS),
    checkpoint = {
      label = "chapter1_garden_handoff",
      map_id = "MAP_G04_N05",
      story_flag = "FLAG_G3_0021",
      evidence_text = { "Poliwag:", "five years later" },
      confidence = "original-cartridge-route-observed",
    },
    story_anchors = copy(PROLOGUE_ANCHORS),
    player = {
      role = "default_outfit_with_story_phase_routing",
      walk_gfx_id = 7,
      walk_gfx_table = 0x39FDB0,
      walk_gfx_info = 0x3A4564,
      walk_images = 0x3A0188,
      walk_palette = 0x35B968,
      ten_years_ago_walk_gfx_id = 127,
      bike_gfx_id = 1,
      surf_gfx_id = 2,
      source = "ROM:gObjectEventGraphicsInfoPointers@0x39FDB0[7] default outfit; expanded[127] ten-years-ago; [1..2] movement",
      excluded_npc_gfx_ids = { 17, 85 },
      questionnaire_role = "SPRITE_ADVENTURE_RED",
      ten_years_ago_role = "SPRITE_ADVENTURE_RED_CHILD",
      ten_years_ago_phase = "prologue_ten_years_ago",
    },
  }
  local selectedRoots = {}
  for _, map in ipairs(source.map_ids or {}) do
    local id = type(map) == "table" and map.id or map
    if selected[id] then out.map_ids[#out.map_ids + 1] = copy(map) end
  end
  for _, root in ipairs(source.script_roots or {}) do
    local keep = false
    for _, id in ipairs((type(root) == "table" and root.map_ids) or {}) do
      if selected[id] then keep = true break end
    end
    if keep then
      out.script_roots[#out.script_roots + 1] = copy(root)
      local address = type(root) == "table" and root.address or root
      if address then selectedRoots[address] = true end
    end
  end
  for _, pointer in ipairs(source.text_pointers or {}) do
    local sourceAddress = type(pointer) == "table" and pointer.source_address
    local text = type(pointer) == "table" and pointer.text
    local isAnchor = false
    if type(text) == "string" then
      for _, anchor in pairs(PROLOGUE_ANCHORS) do
        if text:find(anchor, 1, true) then isAnchor = true break end
      end
    end
    if sourceAddress and (selectedRoots[sourceAddress] or isAnchor) then
      out.text_pointers[#out.text_pointers + 1] = copy(pointer)
    end
  end
  return out
end

local function buildAssets(inventory)
  local out = {}
  for _, asset in ipairs(inventory.required_scene_assets or {}) do
    local record = copy(asset)
    out[#out + 1] = record
  end
  for _, id in ipairs(inventory.overworld_gfx_ids or {}) do
    out[#out + 1] = {
      name = ("overworld_gfx_%03d"):format(id),
      kind = "overworld",
      id = id,
    }
  end
  for _, id in ipairs(inventory.species_ids or {}) do
    out[#out + 1] = { name = "species_" .. tostring(id), kind = "species", id = id }
  end
  for _, id in ipairs(inventory.trainer_ids or {}) do
    out[#out + 1] = { name = "trainer_" .. tostring(id), kind = "trainer", id = id }
  end
  return out
end

function AdventureRedSlice.fromInventory(inventory)
  assert(type(inventory) == "table", "Adventure Red opening inventory is required")
  local config = {
    id = inventory.id or "adventure_red_opening",
    phase = inventory.phase,
    source = copy(inventory.source),
    romSha1 = inventory.rom_sha1,
    mapIds = {},
    layoutIds = orderedUnique(inventory.layout_ids),
    scriptLabels = {},
    textKeys = {},
    speciesIds = orderedUnique(inventory.species_ids),
    trainerIds = orderedUnique(inventory.trainer_ids),
    overworldGfxIds = orderedUnique(inventory.overworld_gfx_ids),
    requiredAssets = buildAssets(inventory),
    checkpoint = copy(inventory.checkpoint),
    storyAnchors = copy(inventory.story_anchors),
    player = copy(inventory.player),
    confidence = copy(inventory.confidence),
  }
  for _, map in ipairs(inventory.map_ids or {}) do
    if type(map) == "table" then
      config.mapIds[#config.mapIds + 1] = map.id
    else
      config.mapIds[#config.mapIds + 1] = map
    end
  end
  config.mapIds = orderedUnique(config.mapIds)
  for _, root in ipairs(inventory.script_roots or {}) do
    local address = type(root) == "table" and root.address or root
    if type(address) == "number" then config.scriptLabels[#config.scriptLabels + 1] = label(address) end
  end
  for _, pointer in ipairs(inventory.text_pointers or {}) do
    local offset = type(pointer) == "table" and pointer.offset or pointer
    if type(offset) == "number" then config.textKeys[#config.textKeys + 1] = textKey(offset) end
  end
  if config.checkpoint then
    config.checkpoint.mapId = config.checkpoint.mapId or config.checkpoint.map_id
    config.checkpoint.storyFlag = config.checkpoint.storyFlag
      or config.checkpoint.story_flag
  end
  config.scriptLabels = sortedUnique(config.scriptLabels)
  config.textKeys = sortedUnique(config.textKeys)
  return config
end

function AdventureRedSlice.openingInventory()
  return copy(OPENING_INVENTORY)
end

function AdventureRedSlice.opening()
  return AdventureRedSlice.fromInventory(OPENING_INVENTORY)
end

function AdventureRedSlice.prologueInventory()
  return filteredPrologueInventory()
end

function AdventureRedSlice.prologue()
  return AdventureRedSlice.fromInventory(filteredPrologueInventory())
end

function AdventureRedSlice.fromMetadata(metadata)
  assert(type(metadata) == "table", "Adventure Red slice metadata is required")
  local config = {
    id = metadata.id or "adventure_red_opening",
    phase = metadata.phase,
    source = metadata.source,
    romSha1 = metadata.romSha1,
    mapIds = copy(metadata.mapIds or {}),
    layoutIds = copy(metadata.layoutIds or {}),
    scriptLabels = copy(metadata.scriptLabels or {}),
    textKeys = copy(metadata.textKeys or {}),
    speciesIds = copy(metadata.speciesIds or {}),
    trainerIds = copy(metadata.trainerIds or {}),
    overworldGfxIds = copy(metadata.overworldGfxIds or {}),
    requiredAssets = copy(metadata.requiredAssets or {}),
    checkpoint = copy(metadata.checkpoint),
    storyAnchors = copy(metadata.storyAnchors),
    player = copy(metadata.player),
  }
  return config
end

function AdventureRedSlice.isRequired(config, category, key)
  local values = config and config[category]
  if type(values) ~= "table" then return false end
  if category == "requiredAssets" then
    for _, asset in ipairs(values) do
      if asset == key or (type(asset) == "table" and
          (asset.name == key or asset.path == key or asset.id == key)) then
        return true
      end
    end
    return false
  end
  for _, value in ipairs(values) do
    if value == key then return true end
  end
  return false
end

local function hasIndex(records, id)
  for _, record in pairs(records or {}) do
    if type(record) == "table" and tonumber(record.index) == tonumber(id) then
      return true
    end
  end
  return false
end

local function assetExists(data, path)
  local root = data and data._adventureRedAssetRoot or os.getenv("POKEPORT_ASSET_DIR")
  if type(root) == "string" and root ~= "" then
    local file = io.open(root .. "/" .. path, "rb")
    if file then file:close(); return true end
    return false
  end
  if love and love.filesystem and love.filesystem.getInfo then
    if love.filesystem.getInfo("assets/generated/" .. path, "file") ~= nil then
      return true
    end
    local ok, CacheFs = pcall(require, "src.import.CacheFs")
    if ok and CacheFs then
      local saved = CacheFs.prefix
      CacheFs.prefix = "adventure_red/"
      local exists = CacheFs.exists("assets/generated/" .. path)
      CacheFs.prefix = saved
      return exists
    end
  end
  return false
end

function AdventureRedSlice.assertComplete(data, config)
  assert(type(data) == "table", "Adventure Red data table is required")
  assert(type(config) == "table", "Adventure Red slice config is required")
  local missing = {}
  local function need(ok, message)
    if not ok then missing[#missing + 1] = message end
  end
  for _, id in ipairs(config.mapIds or {}) do
    local map = data.maps and data.maps[id]
    need(map ~= nil, "map " .. tostring(id))
    local layoutId = map and map.layoutId
    if layoutId then need(data.map_layouts and data.map_layouts[layoutId] ~= nil,
      "layout " .. tostring(layoutId) .. " for " .. tostring(id)) end
    if map and map.tileset then
      need(data.tilesets and data.tilesets[map.tileset] ~= nil,
        "tileset pair " .. tostring(map.tileset) .. " for " .. tostring(id))
    end
  end
  for _, id in ipairs(config.layoutIds or {}) do
    need(data.map_layouts and data.map_layouts[id] ~= nil, "layout " .. tostring(id))
  end
  for _, script in ipairs(config.scriptLabels or {}) do
    need(data.map_scripts and data.map_scripts.scripts
      and data.map_scripts.scripts[script] ~= nil, "script " .. script)
  end
  for _, key in ipairs(config.textKeys or {}) do
    need(data.text and data.text[key] ~= nil, "text " .. key)
  end
  for name, anchor in pairs(config.storyAnchors or {}) do
    local found = false
    for _, value in pairs(data.text or {}) do
      if type(value) == "string" and value:find(anchor, 1, true) then
        found = true
        break
      end
    end
    need(found, "story anchor " .. tostring(name) .. " (" .. tostring(anchor) .. ")")
  end
  for _, id in ipairs(config.speciesIds or {}) do
    need(hasIndex(data.pokemon, id), "species " .. tostring(id))
  end
  for _, id in ipairs(config.trainerIds or {}) do
    need(hasIndex(data.trainers, id), "trainer " .. tostring(id))
  end
  for _, asset in ipairs(config.requiredAssets or {}) do
    if asset.kind == "overworld" then
      local key = ("SPRITE_G3_%03d"):format(asset.id)
      local sprite = data.sprites and data.sprites[key]
      need(sprite ~= nil and type(sprite.image) == "string"
        and assetExists(data, sprite.image:gsub("^assets/generated/", "")),
        "overworld gfx " .. tostring(asset.id))
    elseif asset.kind == "species" then
      local found
      for _, record in pairs(data.pokemon or {}) do
        if type(record) == "table" and tonumber(record.index) == tonumber(asset.id) then
          found = record
          break
        end
      end
      need(found and found.spriteFront and found.spriteBack
        and assetExists(data, found.spriteFront:gsub("^assets/generated/", ""))
        and assetExists(data, found.spriteBack:gsub("^assets/generated/", "")),
        "species asset " .. tostring(asset.id))
    elseif asset.kind == "trainer" then
      local found
      for _, record in pairs(data.trainers or {}) do
        if type(record) == "table" and tonumber(record.index) == tonumber(asset.id) then
          found = record
          break
        end
      end
      need(found and found.pic and assetExists(data,
        found.pic:gsub("^assets/generated/", "")),
        "trainer asset " .. tostring(asset.id))
    elseif asset.path then
      need(assetExists(data, asset.path), "asset " .. asset.path)
    elseif asset.kind == "story-cast" or asset.kind == "scene" then
      local boundary = data.constants and (data.constants.adventure_red_prologue
        or data.constants.adventure_red_opening)
      need(boundary and boundary.sceneAssets
        and boundary.sceneAssets[asset.name] ~= nil,
        "scene asset " .. tostring(asset.name))
    end
  end
  if #missing > 0 then
    return nil, "Adventure Red " .. tostring(config.phase or "opening")
      .. " slice missing: " .. table.concat(missing, ", "), missing
  end
  return true
end

function AdventureRedSlice.sync(config, extractor)
  if not config or not extractor then return config end
  local pool = extractor._scriptPool
  if pool and pool.scripts then
    local labels = {}
    for script in pairs(pool.scripts) do labels[#labels + 1] = script end
    config.scriptLabels = sortedUnique(labels)
  end
  if extractor._text then
    local keys = {}
    for key in pairs(extractor._text) do keys[#keys + 1] = key end
    config.textKeys = sortedUnique(keys)
  end
  return config
end

function AdventureRedSlice.metadata(config)
  local counts = {}
  for _, key in ipairs({"mapIds", "layoutIds", "scriptLabels", "textKeys",
                         "speciesIds", "trainerIds", "overworldGfxIds",
                         "requiredAssets"}) do
    counts[key] = #(config[key] or {})
  end
  local sceneAssets = {}
  for _, asset in ipairs(config.requiredAssets or {}) do
    if asset.kind == "story-cast" or asset.kind == "scene" then
      sceneAssets[asset.name] = { kind = asset.kind, path = asset.path }
    end
  end
  return {
    id = config.id or "adventure_red_opening",
    phase = config.phase,
    cachePrefix = "adventure_red/",
    source = config.source,
    romSha1 = config.romSha1,
    counts = counts,
    mapIds = copy(config.mapIds),
    layoutIds = copy(config.layoutIds),
    scriptLabels = copy(config.scriptLabels),
    textKeys = copy(config.textKeys),
    speciesIds = copy(config.speciesIds),
    trainerIds = copy(config.trainerIds),
    overworldGfxIds = copy(config.overworldGfxIds),
    requiredAssets = copy(config.requiredAssets),
    checkpoint = copy(config.checkpoint),
    storyAnchors = copy(config.storyAnchors),
    player = copy(config.player),
    sceneAssets = sceneAssets,
  }
end

return AdventureRedSlice
