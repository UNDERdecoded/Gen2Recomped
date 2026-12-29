-- SaveConvert -- the runtime-facing entry point the launcher UI calls to
-- turn a vanilla battery save into this project's in-memory save table, and
-- back out to a raw .sav image.
--
-- Two codecs sit behind it, picked by the generation of the game the save
-- belongs to: GenSave for Gen1 (Red/Blue/Yellow) and Gen2Save for Gen2
-- (Gold/Silver).  Both battery images are 32768 bytes, so nothing upstream
-- can tell them apart -- routing has to be by version, and before this
-- split a Gold save was decoded with Gen1 offsets, which lost the day-care
-- pens and all sixteen badges outright (they live nowhere Gen1 has a field
-- for).  See src/save_convert/Gen2Save.lua's header.
--
-- This is the ONE place the engine, the tests and the CLI
-- (tools/save_convert/convert.lua) share: the codecs, the crosswalk
-- data loading, the merge over new-game defaults, and the version tag all
-- live here so every consumer behaves identically.
--
-- Pure Lua, no love.* dependency at require time: GenSave and the crosswalk
-- tables load through `require`, exactly how src/core/Data.lua pulls the
-- generated modules -- which resolves under both plain luajit (package.path
-- "./?.lua") for the headless CLI/tests and love.filesystem for a fused
-- build, with an OS-path fallback for odd working directories. `love` is only
-- ever referenced inside guarded fallbacks, so running under stock Lua never
-- touches it.
--
-- When a caller names the game a save belongs to, the generated tables come
-- out of that version's ROM cache through CacheFs instead: the launcher does
-- its importing before the cache is mounted onto the un-prefixed paths, so
-- require alone cannot see them there (#420).

local GenSave = require("src.save_convert.GenSave")
local Gen2Save = require("src.save_convert.Gen2Save")
local Gen3Save = require("src.save_convert.Gen3Save")
-- Platinum / HeartGold / SoulSilver and Black / White: 512 KiB DS flash
local Gen4Save = require("src.save_convert.Gen4Save")
local Gen5Save = require("src.save_convert.Gen5Save")
local NdsSave = require("src.save_convert.NdsSave")

local SaveConvert = {}

SaveConvert.SAVE_SIZE = GenSave.SAVE_SIZE

-- Gen 1 and Gen 2 batteries are both 32768 bytes, which is why routing has to
-- be by version rather than by size.  A Gen 3 battery is 131072, so for once
-- the size does distinguish it -- but only if the caller asks the codec rather
-- than the module-level constant, which is what this is for.
function SaveConvert.saveSizeFor(gameVersion)
  return (SaveConvert.codecFor(gameVersion) or GenSave).SAVE_SIZE
end

-- ------------------------------------------------------------------
-- Crosswalk data loading (cached).  Mirrors src/core/Data.lua: prefer
-- `require` (works headless via package.path and fused via love's package
-- searcher); fall back to love.filesystem.load, then a plain dofile, for
-- the rare case a host has an unusual cwd or module path.
-- ------------------------------------------------------------------

-- { require-module-path, os-relative-file-path } for each table the codec
-- needs.  pokemon/moves/items/maps come from the shared generated data;
-- charmap/event_flags are the save-convert-specific crosswalks.
local DATA_MODULES = {
  pokemon    = { "data.generated.pokemon",          "data/generated/pokemon.lua" },
  moves      = { "data.generated.moves",            "data/generated/moves.lua" },
  items      = { "data.generated.items",            "data/generated/items.lua" },
  maps       = { "data.generated.maps",             "data/generated/maps.lua" },
  charmap    = { "src.save_convert.data.charmap",   "src/save_convert/data/charmap.lua" },
  eventFlags = { "src.save_convert.data.event_flags", "src/save_convert/data/event_flags.lua" },
}

-- Gen2's text table is not Gen1's: it comes out of the ROM cache the same
-- way the other generated tables do (byte -> glyph, keyed by the byte's
-- decimal value as a string -- Gen2Save.setCharmap takes that shape).
local GEN2_CHARMAP = { "data.generated.charmap", "data/generated/charmap.lua" }

-- Gen 3 needs two more generated tables that no other codec has: the save
-- layout (sector shape, substructure orders and where every field sits inside
-- the blocks, all of it derived from the cartridge) and the same charmap the
-- text decoder uses.  Both come out of the ROM cache like everything else.
local GEN3_LAYOUT = { "data.generated.save_layout", "data/generated/save_layout.lua" }
local GEN3_CHARMAP = { "data.generated.charmap", "data/generated/charmap.lua" }
local gen3Key

-- field.lua carries the two Gen2-only tables the codec needs to import a
-- cartridge save's flags: EngineFlags' row -> (WRAM address, bit) rows, and
-- the wVisitedSpawns bit -> map pairing behind the FLY list.  It is optional:
-- a cache built before the extractor emitted them just decodes fewer flags.
local GEN2_FIELD = { "data.generated.field", "data/generated/field.lua" }

local function loadTable(requirePath, filePath)
  local ok, mod = pcall(require, requirePath)
  if ok and type(mod) == "table" then return mod end
  -- fused build with an unexpected module path: read straight off the
  -- mounted filesystem (love is a global here, only ever touched when it
  -- actually exists -- stock Lua never reaches this branch)
  if love and love.filesystem and love.filesystem.getInfo
     and love.filesystem.getInfo(filePath) then
    local chunk = love.filesystem.load(filePath)
    if chunk then
      local m = chunk()
      if type(m) == "table" then return m end
    end
  end
  local chunk = loadfile(filePath)
  if chunk then
    local m = chunk()
    if type(m) == "table" then return m end
  end
  return nil, ("cannot load save-convert data module %q (tried require %q and file %q)")
    :format(requirePath, requirePath, filePath)
end

-- The four generated tables live in one game's ROM cache, and the launcher
-- reaches this code before that cache is on the un-prefixed read path:
-- CacheFs.mountVersion only runs from main.lua's bootGame (after Play), and
-- Blue/Yellow keep their cache under GameVersion.cachePrefix.  So a bare
-- require sees Red's copy at best, and nothing at all in a fused portable
-- build (the game folder is only readable through CacheFs's PhysFS mount) --
-- read the tables out of the cache whenever the caller names the game the
-- save belongs to, and let the require path above cover everything else
-- (#420).
local function loadCacheTable(gameVersion, filePath)
  if not (gameVersion and love and love.filesystem) then return nil end
  if not filePath:match("^data/generated/") then return nil end
  local okc, CacheFs = pcall(require, "src.import.CacheFs")
  local okg, GameVersion = pcall(require, "src.core.GameVersion")
  if not (okc and okg and type(CacheFs) == "table") then return nil end
  local info = GameVersion.VERSIONS[gameVersion]
  if not info then return nil end
  -- CacheFs.prefix is launcher-owned global state (it points at whatever
  -- import last ran), so borrow it for this read and put it back.
  local saved = CacheFs.prefix
  CacheFs.prefix = info.cachePrefix
  local okr, bytes = pcall(CacheFs.read, filePath)
  CacheFs.prefix = saved
  if not (okr and type(bytes) == "string") then return nil end
  local chunk = loadstring(bytes, "@" .. info.cachePrefix .. filePath)
  if not chunk then return nil end
  local okx, mod = pcall(chunk)
  if okx and type(mod) == "table" then return mod end
  return nil
end

-- Crosswalk sets keyed by the game whose cache they came from ("*" for the
-- require-resolved set): Yellow's tables are not Red's, so one import must
-- never be handed the previous import's data (#420).
local crosswalks = {}   -- [key] = { pokemon=, moves=, items=, maps=, eventFlags= }
local charmapReady
local gen2CharmapKey

-- Which codec a save belongs to.  GameVersion is the single source of truth
-- for a version's generation; a caller that names no version at all falls
-- back to whatever version is currently selected, and Gen1 if even that is
-- unavailable (the headless CLI and the pure-Lua tests).
local function codecFor(gameVersion)
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  if not ok or type(GameVersion) ~= "table" then return GenSave end
  local id = gameVersion or GameVersion.get()
  local gen = GameVersion.generation(id)
  if gen == 5 then return Gen5Save end
  if gen == 4 then return Gen4Save end
  if gen == 3 then return Gen3Save end
  if gen == 2 then return Gen2Save end
  return GenSave
end
SaveConvert.codecFor = codecFor

local function isAdventureRed(gameVersion)
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  return ok and GameVersion.isAdventureRed(gameVersion)
end

local function ensureData(gameVersion)
  local key = gameVersion or "*"
  if not crosswalks[key] then
    local data = {}
    for name, spec in pairs(DATA_MODULES) do
      if name ~= "charmap" then
        local mod = loadCacheTable(gameVersion, spec[2])
        if not mod then
          local e
          mod, e = loadTable(spec[1], spec[2])
          if not mod then return nil, e end
        end
        data[name] = mod
      end
    end
    crosswalks[key] = data
  end
  -- THE DS CODECS read their text through the ROM font's charmap and need
  -- the badges, natures, trainers and map headers the cache carries; none of
  -- it is Gen 1's crosswalk, so it is loaded here per game.
  local ndsCodec = codecFor(gameVersion)
  if ndsCodec == Gen4Save or ndsCodec == Gen5Save then
    local set = crosswalks[key]
    for _, name in ipairs({ "constants", "font", "trainers", "field" }) do
      if set[name] == nil then
        local path = "data/generated/" .. name .. ".lua"
        set[name] = loadCacheTable(gameVersion, path)
          or loadTable("data.generated." .. name, path) or false
      end
    end
    for _, name in ipairs({ "constants", "font", "trainers", "field" }) do
      if set[name] == false then set[name] = nil end
    end
    return set
  end
  if codecFor(gameVersion) == Gen3Save then
    -- Same reason as Gen 2's charmap below: the codec keeps one module-level
    -- layout, so it is re-armed whenever the game changes.  A Gen 3 codec
    -- carrying another game's field offsets would read a save with confident,
    -- wrong numbers.
    if gen3Key ~= key then
      local layout = loadCacheTable(gameVersion, GEN3_LAYOUT[2])
                     or loadTable(GEN3_LAYOUT[1], GEN3_LAYOUT[2])
      if not layout then
        return nil, "this ROM cache has no Gen 3 save layout -- re-import the ROM"
      end
      -- Adventure Red caches created before Pokedex import support do not carry this
      -- part of the save layout.  The offsets are fixed by FireRed's own
      -- SaveBlock structs and are also emitted by the current extractor.  Fill
      -- them here as a compatibility bridge so an old app slot whose retained
      -- rawImport bytes need migration can be repaired before the user has
      -- re-imported the ROM; the next ROM import writes the same fields into
      -- data/generated/save_layout.lua permanently.
      if isAdventureRed(gameVersion) and type(layout.fields) == "table"
         and type(layout.fields.pokedex) ~= "table" then
        layout.fields.pokedex = {
          nationalMagic = 0x01B, owned = 0x028, seen = 0x05C,
          bytes = 0x34, count = 386, seen1 = 0x05F8, seen2 = 0x3A18,
        }
      end
      local Red = isAdventureRed(gameVersion) and require("src.save_convert.AdventureRedSave")
      if Red then layout = Red.layout(layout) end
      Gen3Save.setLayout(layout, layout.substructOrders, layout.fields, gameVersion)
      local cm = loadCacheTable(gameVersion, GEN3_CHARMAP[2])
                 or loadTable(GEN3_CHARMAP[1], GEN3_CHARMAP[2])
                 or Red and Red.charmap() or nil
      Gen3Save.setCharmap(cm)
      gen3Key = key
    end
    if isAdventureRed(gameVersion) and not crosswalks[key].constants then   -- where each town's healer is
      local path = "data/generated/constants.lua"
      crosswalks[key].constants = loadCacheTable(gameVersion, path) or loadTable("data.generated.constants", path) or {}
    end
    return crosswalks[key]
  end

  if codecFor(gameVersion) == Gen2Save then
    -- WHERE this game keeps its save (Crystal and Prism differ from Gold),
    -- re-armed on every call: the codec's layout is module-level state and
    -- the launcher can switch games between two imports.  Restored 2026-11-29
    -- (the call from 2ebdf2ce was lost in f5e48743).
    Gen2Save.setLayout(gameVersion or
      (pcall(require, "src.core.GameVersion")
       and require("src.core.GameVersion").get()) or nil)
    -- one game's charmap is not another's, and Gen2Save keeps a single
    -- module-level one, so re-arm it whenever the game changes
    if gen2CharmapKey ~= key then
      local cm = loadCacheTable(gameVersion, GEN2_CHARMAP[2])
      if not cm then
        local e
        cm, e = loadTable(GEN2_CHARMAP[1], GEN2_CHARMAP[2])
        if not cm then return nil, e end
      end
      Gen2Save.setCharmap(cm)
      gen2CharmapKey = key
    end
    if crosswalks[key].field == nil then
      crosswalks[key].field = loadCacheTable(gameVersion, GEN2_FIELD[2])
        or loadTable(GEN2_FIELD[1], GEN2_FIELD[2]) or false
    end
    return crosswalks[key]
  end
  if not charmapReady then
    local cm, err = loadTable(DATA_MODULES.charmap[1], DATA_MODULES.charmap[2])
    if not cm then return nil, err end
    GenSave.setCharmap(cm)
    charmapReady = true
  end
  return crosswalks[key]
end

-- Exposed for the CLI/tests so they can share the exact data set the codec
-- uses (and so a caller can pre-warm the cache).  gameVersion picks whose ROM
-- cache the generated tables come from.  Returns data, err.
function SaveConvert.loadData(gameVersion)
  return ensureData(gameVersion)
end

-- ------------------------------------------------------------------
-- new-game default skeleton the decoded fields merge on top of.  Carried
-- verbatim from tools/save_convert/convert.lua so the CLI and the runtime
-- produce a byte-identical save table for the same input.
-- ------------------------------------------------------------------

local function defaultsSave()
  return {
    meta = { format = "gen1_import", mods = {} },
    defeatedTrainers = {},
    repelSteps = 0,
    modData = {},
    options = {
      textSpeed = 3, animations = true, battleStyle = "shift",
      battleLayout = "og",
      ruleset = "gen1_faithful", musicVol = 7, sfxVol = 7, pikaVol = 7,
      musicFilter = 0,
      speed = 1, colors = "gbc", tilt = 0, gbcfx = 0,
      videoMode = "windowed", mods = {},
    },
  }
end

-- Where an import lands a player whose saved map could not be resolved (a
-- ROM cache built before the extractor started stamping Gen2 map group /
-- number onto every map).  Mirrors src/core/Data.lua's BOOT_DEFAULTS and its
-- Gen2 override, so the save is at least bootable until the ROM is
-- re-imported.
local FALLBACK_SPAWN = {
  [1] = { map = "REDS_HOUSE_2F", x = 3, y = 6 },
  [2] = { map = "PLAYERS_HOUSE2_F", x = 3, y = 3 },
  -- Gen 3 imports resolve their own map out of the save whenever the pair of
  -- bytes after the coordinates names one the extractor found, which is nearly
  -- always.  This is only where they land when it does not -- and it is an
  -- arbitrary landing spot, not a claim about where the game begins: the
  -- cartridge carries no names for individual maps, so they are identified by
  -- group and number and nothing else.
  [3] = { map = "MAP_G00_N00", x = 5, y = 5 },
  -- the DS games resolve the saved map header through the cache's maps;
  -- these are the bedrooms they begin in, for a header the cache lacks
  [4] = { map = "T01R0202", x = 4, y = 6 },
  [5] = { map = "Z391", x = 6, y = 6 },
}

-- Merge a GenSave.decode() result over the new-game defaults, exactly the
-- way convert.lua did, then stamp the requested version.  Keep the imported
-- SRAM image with the slot: Pokémon Red restores its saved current-map cache
-- before Continue, and an export needs that unmodeled data to remain bootable.
-- Decode warnings are only import diagnostics and do not belong in the slot.
local function mergeDefaults(decoded, version, generation)
  decoded.warnings = nil
  local save = defaultsSave()
  for k, v in pairs(decoded) do save[k] = v end
  if not save.player.map then
    local spawn = FALLBACK_SPAWN[generation or 1] or FALLBACK_SPAWN[1]
    save.player.map, save.player.x, save.player.y = spawn.map, spawn.x, spawn.y
  end
  save.lastHeal = { map = save.player.map, x = save.player.x, y = save.player.y }
  save.lastOutdoor = save.lastOutdoor or { id = save.player.map }
  if version ~= nil then
    save.meta = save.meta or {}
    save.meta.version = version
  end
  return save
end
SaveConvert.mergeDefaults = mergeDefaults

-- ------------------------------------------------------------------
-- Public API
-- ------------------------------------------------------------------

-- importSav(bytes, version, gameVersion) -> saveTable, err
-- bytes: the raw 32768-byte SRAM string. Validates size and the main-data
-- checksum, decodes through the codec for that game's generation, and returns
-- a save table fully merged over the new-game defaults and tagged with
-- `version`. gameVersion ("red"/"blue"/"yellow"/"gold"/"silver") names the game
-- the save is being imported for, which selects both the crosswalk tables and
-- the codec; omit it to take the currently selected version. On any failure
-- returns nil + a message (never raises).
function SaveConvert.importSav(bytes, version, gameVersion)
  if type(bytes) ~= "string" then
    return nil, "expected raw save bytes as a string"
  end
  local codec = codecFor(gameVersion)
  -- A DS save arrives in whatever wrapper its emulator writes (DeSmuME's
  -- .dsv footer, no$gba's header, a 1 MiB padded image); the codec reads the
  -- raw 512 KiB inside it.
  if codec == Gen4Save or codec == Gen5Save then
    local raw, why = NdsSave.unwrap(bytes)
    if not raw then return nil, why end
    bytes = raw
  end
  local want = SaveConvert.saveSizeFor(gameVersion)
  -- emulator RTC footers, padding and 64 KiB GBA flash images (SaveVariants)
  if #bytes ~= want and codec ~= Gen4Save and codec ~= Gen5Save then
    local raw = require("src.save_convert.SaveVariants").normalize(bytes, want,
      codec == Gen3Save and "gba" or "gb")
    if raw then bytes = raw end
  end
  if #bytes ~= want then
    return nil, ("save must be %d bytes, got %d"):format(want, #bytes)
  end
  local data, derr = ensureData(gameVersion)
  if not data then return nil, derr end

  local ok, decoded = pcall(codec.decode, bytes, data, gameVersion)
  if not ok then return nil, "decode failed: " .. tostring(decoded) end
  if isAdventureRed(gameVersion) then
    local Red = require("src.save_convert.AdventureRedSave")
    local okRed, why = pcall(function()
      local current = assert(Gen3Save.currentSlot(bytes))
      local blocks = assert(Gen3Save.readBlocks(bytes))
      Red.apply(decoded, Red.extra(bytes, current), Gen3Save.crosswalks(data), data,
        (Gen3Save.encryptionKey(blocks.block2) or 0) % 65536, Gen3Save)
    end)
    if not okRed then return nil, "decode failed: " .. tostring(why) end
  end

  -- checksum validation: decode records a warning rather than throwing (so it
  -- can still read a foreign/corrupt save), but for the runtime import path a
  -- bad checksum means the file is not a trustworthy save, so reject it.  A
  -- Gen1 image fed to the Gen2 codec (or the reverse) fails here, which is
  -- exactly the "you picked the wrong game's save" answer the launcher wants.
  -- A codec that knows it has only part of the save says so, and an import
  -- stops there.  Merging a partial decode over the new-game defaults would
  -- produce a save table that looks complete and is not -- which is the same
  -- failure as the Gold save that went through the Gen 1 codec, just quieter.
  if decoded.incomplete then
    return nil, ("this save reads, but " .. table.concat(decoded.incomplete, ", ")
                 .. " are not modelled for this generation yet, so importing "
                 .. "it would invent them")
  end

  for _, w in ipairs(decoded.warnings or {}) do
    if tostring(w):find("checksum") then
      return nil, "save data checksum invalid (" .. tostring(w) .. ")"
    end
  end

  local generation = 1
  if codec == Gen2Save then generation = 2 elseif codec == Gen3Save then generation = 3
  elseif codec == Gen4Save then generation = 4 elseif codec == Gen5Save then generation = 5 end
  return mergeDefaults(decoded, version, generation)
end

-- exportSav(saveTable, gameVersion) -> bytes, err
-- Encodes a save table back to the raw battery image for that generation --
-- 32768 bytes for Gen 1 and Gen 2, 128 KiB of flash for Gen 3. Template-aware:
-- if the table still carries the stashed import template (saveTable.rawImport)
-- the codec reproduces every unmodeled region from it; otherwise those regions
-- are zero-filled, which for every system this project does not model is the
-- state a cartridge is in before the player has touched it. gameVersion
-- selects the codec and crosswalk tables exactly as in importSav. On failure
-- returns nil + a message (never raises).
--
-- EVERY GENERATION WRITES FROM NOTHING NOW.  Gen 3 used to refuse without a
-- template, which made "export my playthrough" an option only a player who
-- had imported a real cartridge save could use; Gen3Save.blank builds the
-- container so that a playthrough begun in this port exports like any other.
function SaveConvert.exportSav(saveTable, gameVersion)
  if type(saveTable) ~= "table" then
    return nil, "expected a save table"
  end
  local data, derr = ensureData(gameVersion)
  if not data then return nil, derr end
  if isAdventureRed(gameVersion or saveTable.version) then
    local ok, bytes, lost = pcall(require("src.save_convert.AdventureRedSave").encode, saveTable, data, Gen3Save)
    if not ok then return nil, "encode failed: " .. tostring(bytes) end
    if lost and #lost > 0 then
      return nil, "These items do not fit in the cartridge's bag, so nothing was exported: " .. table.concat(lost, ", ")
    end
    return bytes
  end
  local ok, bytes = pcall(codecFor(gameVersion).encode, saveTable, data, nil,
  -- -- savexp3: a Gen 4 save written FROM SCRATCH (no imported cartridge image)
  -- needs the field's map objects (Gen4Save.writeMapObjects): the map headers
  -- and event lists are read for this export and not added to the shared
  -- crosswalk (gen4_events is large; the launcher reads them off the cache)
  if SaveConvert.SAVEXP3 ~= false and codecFor(gameVersion) == Gen4Save and type(saveTable.rawImport) ~= "string" then
    local extra = {}
    for _, name in ipairs({ "gen4_map_headers", "gen4_events" }) do
      local path = "data/generated/" .. name .. ".lua"
      extra[name] = loadCacheTable(gameVersion, path) or loadTable("data.generated." .. name, path) or nil
    end
    data = setmetatable(extra, { __index = data })
  end
  local ok, bytes, unwritable = pcall(codecFor(gameVersion).encode, saveTable, data, nil,
    gameVersion or saveTable.version)
  if not ok then return nil, "encode failed: " .. tostring(bytes) end
  if SaveConvert.SAVEXP2 == false then return bytes end -- savexp2: old single return
  return bytes, nil, SaveConvert.leftOutInfo(unwritable, data) -- savexp2
end

-- -- savexp2: what an export could not put on the cartridge, for the export
-- screen. Every codec's 2nd return names it (Gen 3/4/5 and now Gen 1/2 bags:
-- { what = "item", id, count, reason }; Gen 4/5 also a Pokemon past a box's
-- thirty slots as the mon itself) but exportSav dropped it, so a full pocket
-- lost items with nothing said. -> nil, or { itemsLeftOut = { { id, name,
-- count, reason } }, monsLeftOut = n, text = "..." }
function SaveConvert.leftOutInfo(unwritable, data)
  if type(unwritable) ~= "table" or #unwritable == 0 then return nil end
  local items, mons = {}, 0
  local defs = (data or {}).items or {}
  for _, row in ipairs(unwritable) do
    if type(row) == "table" and row.what == "item" then
      local def = defs[row.id]
      local name = type(def) == "table" and def.name or tostring(row.id)
      items[#items + 1] = { id = row.id, name = tostring(name), count = tonumber(row.count), reason = row.reason }
    elseif type(row) == "table" and row.what == nil and row.species then
      mons = mons + 1
    end
  end
  if #items == 0 and mons == 0 then return nil end
  local parts = {}
  for i, it in ipairs(items) do
    if i > 6 then parts[#parts + 1] = ("and %d more"):format(#items - 6) break end
    parts[#parts + 1] = it.count and ("%s x%d"):format(it.name, it.count) or it.name
  end
  local text = ""
  if #items > 0 then
    text = ("%d item%s did not fit in the cartridge's bag and stayed out: %s.")
      :format(#items, #items == 1 and "" or "s", table.concat(parts, ", "))
  end
  if mons > 0 then
    text = text .. (text ~= "" and " " or "")
      .. ("%d Pokemon did not fit in the boxes and stayed out."):format(mons)
  end
  return { itemsLeftOut = items, monsLeftOut = mons, text = text }
end

return SaveConvert
