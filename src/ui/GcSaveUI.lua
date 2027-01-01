-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM / XD: THE LAUNCHER'S "Import save" / "Export save" FOR A GAMECUBE SAVE (-- gcsave2).
--
-- RomImporter's SAVE FILES buttons (and the sidebar's Import a Save / Export a Save tools) hand the
-- Colosseum and XD pages to this module instead of the cartridge .sav path:
--   IMPORT  a Dolphin .gci, a memory card image (.raw / .mcr, several saves on it) or a .gcs / .sav
--           (GameShark / MaxDrive) -> pick the save when the card holds several -> (Colosseum) pick
--           POKEMON COLOSSEUM or a COLOSSEUM+ slot -> confirm before replacing a save -> the port's
--           own save files (GcSavePort.import: each rewritten file is first kept as <name>.gcbak).
--   EXPORT  the port's save written over the GameCube save it came from (kept as gc_base.gci at
--           import; with none, the player picks a save of that game to write over) -> exports/
--           <the name Dolphin's GCI folder uses, e.g. 01-GXXE-PokemonXD.gci>; Android hands it to
--           the system "save as" picker.
-- The pickers are RomImporter's own (desktop dialog, Android / iOS document picker -> picked_save.sav,
-- the imports/saves/ inbox elsewhere); every Android / iOS pick comes back through
-- RomImporter:_importSave, which calls M.takePick.
--
-- The modal follows PlusLauncher's (mouse / touch, keys, pad). No love.* at load.

local M = {}

M.EXTS = { "gci", "raw", "mcr", "gcs", "sav" }
M.INBOX = "imports/saves"
M.EXPORT_DIR = "exports"
M.PLUS_SLOTS = 3

local function Port() return require("src.save_convert.GcSavePort") end
local function Save() return require("src.save_convert.GcSave") end

-- the filesystem every read / write goes through (tests swap it)
function M.fs() return M._fs or (love and love.filesystem) end

local function gameName(game) return game == "xd" and "POKEMON XD" or "POKEMON COLOSSEUM" end

-- "colo" / "xd" for the launcher's version id, or nil (any other game keeps the .sav path)
function M.gameOf(version)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if ok and GV then
    if GV.isXd and GV.isXd(version) then return "xd" end
    if GV.isColosseum and GV.isColosseum(version) then return "colo" end
    return nil
  end
  if version == "xd" then return "xd" elseif version == "colosseum" then return "colo" end
  return nil
end

local function exists(fs, path)
  if not (fs and path) then return false end
  if fs.getInfo then local ok, info = pcall(fs.getInfo, path, "file"); return ok and info ~= nil end
  local ok, s = pcall(fs.read, path)
  return ok and type(s) == "string"
end

-- does the port hold a save of this game under prefix?
function M.hasSave(game, fs, prefix)
  fs, prefix = fs or M.fs(), prefix or ""
  local F = Port().FILES[game]
  return exists(fs, prefix .. (game == "xd" and F.state or F.field))
end

-- where a save can go / come from: POKEMON COLOSSEUM, then the COLOSSEUM+ slots; XD has one place
function M.targets(game, fs)
  fs = fs or M.fs()
  if game == "xd" then return { { prefix = "", label = "POKEMON XD", used = M.hasSave("xd", fs, "") } } end
  local out = { { prefix = "", label = "POKEMON COLOSSEUM", used = M.hasSave("colo", fs, "") } }
  for n = 1, M.PLUS_SLOTS do
    local prefix = ("colosseum_plus/slot%d/"):format(n)
    out[#out + 1] = { prefix = prefix, label = ("HEART OF ORRE  SLOT %d"):format(n), used = M.hasSave("colo", fs, prefix), plus = n } -- cprename1
  end
  return out
end

-- can Export run at all (the SAVE FILES card's button)? cached for a second: it is asked every frame
function M.canExport(version)
  local game = M.gameOf(version)
  if not game then return false end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  M._can = M._can or {}
  local c = M._can[version]
  if c and now - c.t < 1 then return c.v end
  local v = false
  for _, t in ipairs(M.targets(game)) do if t.used then v = true; break end end
  M._can[version] = { t = now, v = v }
  return v
end

function M.hint(version, android)
  if android then return "Import or export a GameCube save (.gci / memory card) with the system file picker." end
  return "Import a Dolphin .gci or memory card save, or export one for Dolphin."
end

-- ---- species data from the imported cache (ability / gender on import, XD stats on export) -----------
local XD_STAT_KEYS = { "hp", "atk", "def", "spa", "spd", "spe" }

function M.speciesCtx(game)
  if M._ctx then return M._ctx(game) end
  local ctx = {}
  local okC, Cache = pcall(require, "src.colosseum.ColosseumCache")
  if not okC then return ctx end
  if game == "xd" then
    local ok, doc = pcall(function() return Cache.open("xd"):loadLua("data/generated/xd_battle4.lua") end)
    local sp = ok and type(doc) == "table" and doc.species or nil
    if sp then
      ctx.abilities = function(s) local r = sp[s]; return r and r.a or nil end
      ctx.genderRatio = function(s) local r = sp[s]; return r and r.r or nil end
      ctx.stats = function(m)
        local r = sp[m.species]
        if not (r and r.b) then return nil end
        local st = require("src.colosseum.battle.Battle20").statsFor(r.b, m.level or 5, m.nature, m.ivs, m.evs)
        local out = {}
        for i, k in ipairs(XD_STAT_KEYS) do out[i] = st[k] end
        return out
      end
    end
    -- gcsave4: full PP from the move rows; a purified member's own moves (DarkPokemon / Story decks, Xd21Story)
    local mv = ok and type(doc) == "table" and doc.moves or nil
    if mv then ctx.movePP = function(id) local r = mv[id]; return r and r.pp or nil end end -- gcsave4
    local dk = ok and type(doc) == "table" and doc.decks or nil
    if dk and dk.DarkPokemon and dk.Story then -- gcsave4
      ctx.ownMoves = function(sid) return require("src.xd.Xd21Story").ownMoves(dk.DarkPokemon, sid, dk.Story) end -- gcsave4
    end -- gcsave4
    -- gcsave9: a snag's "Snagged from" name = the snagging battle's foe trainer (XdBattle's deck row + common text: "NAPS")
    ctx.snagFrom = function(rec)
      local bid = type(rec) == "table" and tonumber(rec.battle)
      if not bid then return nil end
      local XB = require("src.xd.XdBattle")
      M._xdB = M._xdB or XB.data({ cache = Cache.open("xd") }) or false
      local d = M._xdB
      local row = d and d.xd.battles and d.xd.battles[bid]
      for _, s in ipairs(row and row.sides or {}) do
        if s.deck and s.deck > 0 then local t = XB.trainer(d, s.deck, s.trainer); return t and t.name ~= "?" and t.name ~= t.dbg and t.name or nil end
      end
      return nil
    end -- gcsave9
    -- gcsave3: story rows (the importer's xd_story3.lua, read from the disc's common_rel) + room ids (the index)
    pcall(function()
      local Story = require("src.save_convert.GcStory")
      local xc = Cache.open("xd")
      if xc:exists(Story.DOC) then ctx.story = Story.layout(xc:loadLua(Story.DOC)) end
      local idx = xc:loadLua(require("src.colosseum.ColosseumImport").INDEX)
      if type(idx) == "table" then ctx.rooms = Story.roomMaps(idx) end
      if ctx.rooms and xc:exists(Story.R23) then -- gcsave4: world-map unlocks + the map's destination rooms (area rooms)
        local r23 = xc:loadLua(Story.R23)
        ctx.unlocks = Story.unlocks(r23, ctx.rooms)
        Story.withDests(ctx.rooms, r23)
      end -- gcsave4
    end)
  else
    local cache = Cache.open("colosseum")
    local okS, sum = pcall(cache.loadLua, cache, "data/generated/colosseum_summary.lua")
    local rows = okS and type(sum) == "table" and sum.species or nil
    if rows then ctx.abilities = function(s) local r = rows[s]; return r and r.a or nil end end
    local okG, genders = pcall(function()
      local R41 = require("src.colosseum.Round41Import")
      return R41.genderMap(cache:loadLua(R41.PATH))
    end)
    if okG and type(genders) == "table" and next(genders) ~= nil then ctx.genderRatio = function(s) return genders[s] end end
    -- gcsave3: story rows (the importer's colosseum_story3.lua) + room ids (the index)
    pcall(function()
      local Story = require("src.save_convert.GcStory")
      if cache:exists(Story.DOCS.colo) then ctx.story = Story.layout(cache:loadLua(Story.DOCS.colo)) end
      local idx = cache:loadLua(require("src.colosseum.ColosseumImport").INDEX)
      if type(idx) == "table" then ctx.rooms = Story.roomMaps(idx) end
    end)
  end
  return ctx
end

-- ---- reading a picked file --------------------------------------------------------------------------
-- bytes of a picked path: a save-directory path (Android's picked_save.sav, the inbox) or an absolute one
function M.readSource(source)
  local fs = M.fs()
  if type(source) ~= "string" or source == "" then return nil end
  if fs and exists(fs, source) then
    local ok, s = pcall(fs.read, source)
    if ok and type(s) == "string" then return s end
  end
  local f = io.open(source, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function clock(sec)
  sec = math.floor(tonumber(sec) or 0)
  return ("%d:%02d"):format(math.floor(sec / 3600), math.floor(sec / 60) % 60)
end

-- the saves of one game in a file, each with a one-line description; or nil, why
function M.choicesFor(bytes, game)
  if type(bytes) ~= "string" or #bytes == 0 then return nil, "the picked file could not be read" end
  local list, why = Port().choices(bytes, game)
  if not list then
    -- the other game's save picked on this page: say where it goes
    local any = Save().read(bytes)
    if any and any[1] and any[1].game ~= game then
      return nil, ("this is a %s save: import it on the %s page"):format(gameName(any[1].game), any[1].game == "xd" and "XD" or "COLOSSEUM")
    end
    return nil, why
  end
  for i, c in ipairs(list) do
    local ok, r = pcall(Save().parse, c.data, game)
    if ok and r then
      c.trainer, c.seconds, c.partyCount = r.trainer and r.trainer.name, r.playSeconds, #(r.party or {})
      c.detail = ("%s   play time %s   party %d"):format(tostring(c.trainer or "?"), clock(r.playSeconds), c.partyCount)
    else
      c.empty = true
      c.detail = "no game saved here yet (or a damaged save)"
    end
    c.title = (#list > 1 and ("SAVE %d: "):format(i) or "") .. tostring(c.label)
  end
  return list
end

-- ---- the modal ---------------------------------------------------------------------------------------
local function notice(imp, version, ok, text, dir)
  imp.saveNotice = imp.saveNotice or {}
  imp.saveNotice[version] = { ok = ok, text = text, dir = dir }
  if M._can then M._can[version] = nil end
end

function M.close(imp) imp._gcSave = nil end

-- the first step after a pick: several saves -> "pick"; then the target / confirm steps
local function afterChoice(imp, m)
  if m.choice.empty then
    notice(imp, m.version, false, "That memory card slot holds no game save (save once in the game first).")
    return M.close(imp)
  end
  local t = M.targets(m.game)
  if #t > 1 then m.targetList, m.state, m.sel = t, "target", 1; return end
  m.target = t[1]
  if m.target.used then m.state, m.sel = "confirm", 2; return end
  return M.runImport(imp, m)
end

-- open the import flow on the bytes of a picked file
function M.importBytes(imp, version, bytes, srcName)
  local game = M.gameOf(version)
  if not game then return false end
  local list, why = M.choicesFor(bytes, game)
  if not list then notice(imp, version, false, "Could not import: " .. tostring(why) .. "."); return true end
  local m = { mode = "import", version = version, game = game, choices = list, src = srcName, sel = 1 }
  imp._gcSave = m
  if #list > 1 then m.state = "pick"; return true end
  m.choice = list[1]
  afterChoice(imp, m)
  return true
end

local function summaryText(game, sum, target)
  local who = sum.trainer and sum.trainer.name or "the"
  local where = target and target.plus and (" into HEART OF ORRE slot %d"):format(target.plus) or "" -- cprename1
  -- gcsave3: say what came over (story / room) and what stayed
  local kept = sum.kept or { "story progress", "map position", "PC items", "options" }
  local came = ""
  if sum.story then came = came .. (", story %d"):format(sum.story) end
  if sum.room then came = came .. (", room %s"):format(tostring(sum.room)) end
  if sum.plusRoom then came = came .. " (CONTINUE goes back into the HEART OF ORRE area)" -- gcsave9 -- cprename1
  elseif sum.plusLeft then came = came .. " (saved outside the HEART OF ORRE area: CONTINUE opens that room)" end -- gcsave9 -- cprename1
  local keptTxt = #kept > 1 and (table.concat(kept, ", ", 1, #kept - 1) .. " and " .. kept[#kept]) or (kept[1] or "")
  keptTxt = keptTxt:gsub("^%l", string.upper)
  return ("Imported %s's %s save%s: party %d, boxes %d, bag %d kinds%s. %s stay as in the launcher's save (a .gcbak copy of each replaced file is kept).")
    :format(tostring(who), gameName(game), where, sum.party or 0, sum.boxed or 0, sum.items or 0, came, keptTxt)
end

function M.runImport(imp, m)
  local fs = M.fs()
  local prefix = m.target and m.target.prefix or ""
  if prefix ~= "" and fs.createDirectory then pcall(fs.createDirectory, prefix:sub(1, -2)) end
  local ctx = M.speciesCtx(m.game)
  local sum, why = Port().import(m.choice, fs, prefix, ctx)
  M.close(imp)
  if not sum then notice(imp, m.version, false, "Could not import: " .. tostring(why) .. "."); return false end
  pcall(function() -- ach3: an imported save's achievements carry the casual mark
    local card = fs.load(prefix .. Port().FILES[m.game].card)()
    require("src.achievements.GcHost").imported(m.game == "xd" and "xd" or prefix ~= "" and "cplus" or "colosseum", card.tid)
  end)
  notice(imp, m.version, true, summaryText(m.game, sum, m.target))
  M.lastImport = { version = m.version, prefix = prefix, sum = sum }
  return true
end

-- ---- export -------------------------------------------------------------------------------------------
function M.chooseExport(imp, version, deps)
  local game = M.gameOf(version)
  if not game then return false end
  local list = {}
  for _, t in ipairs(M.targets(game)) do if t.used then list[#list + 1] = t end end
  if #list == 0 then
    notice(imp, version, false, ("There is no %s save in the launcher yet: play and save first, or import one."):format(gameName(game)))
    return true
  end
  local m = { mode = "export", version = version, game = game, deps = deps, sel = 1 }
  imp._gcSave = m
  if #list > 1 then m.targetList, m.state = list, "source"; return true end
  m.target = list[1]
  M.prepareExport(imp, m)
  return true
end

-- the base save the export is written over: the slot's own gc_base.gci, then the vanilla page's
local function findBase(game, fs, prefix, baseBytes)
  local P = Port()
  local base, why = P.baseFor(game, fs, prefix, baseBytes)
  if not base and not baseBytes and prefix ~= "" then base, why = P.baseFor(game, fs, "", nil) end
  return base, why
end

function M.prepareExport(imp, m, baseBytes)
  local fs = M.fs()
  local base, why = findBase(m.game, fs, m.target.prefix, baseBytes)
  if not base then
    if baseBytes then
      M.close(imp)
      notice(imp, m.version, false, "Could not use that file as a base: " .. tostring(why) .. ".")
      return false
    end
    m.state, m.sel = "base", 1
    return true
  end
  -- a base the player picked is kept as this save's export base from now on
  if baseBytes then pcall(fs.write, m.target.prefix .. Port().FILES[m.game].base, require("src.save_convert.GcMemCard").buildGci(base.entry, base.data)) end
  local ctx = M.speciesCtx(m.game)
  local opts = { base = base, abilities = ctx.abilities, genderRatio = ctx.genderRatio, stats = ctx.stats, story = ctx.story, rooms = ctx.rooms } -- gcsave3: story + room
  opts.movePP, opts.ownMoves, opts.unlocks = ctx.movePP, ctx.ownMoves, ctx.unlocks -- gcsave4: PP, purified members' moves, world-map unlocks
  local gci, fname, skipped = Port().export(m.game, fs, m.target.prefix, opts)
  if not gci then M.close(imp); notice(imp, m.version, false, "Could not export: " .. tostring(fname) .. "."); return false end
  m.gci, m.fname, m.skipped = gci, fname, skipped or {}
  if exists(fs, M.EXPORT_DIR .. "/" .. fname) and not (imp.android or imp.ios) then m.state, m.sel = "overwrite", 2; return true end
  return M.finishExport(imp, m)
end

function M.finishExport(imp, m)
  local fs = M.fs()
  M.close(imp)
  if fs.createDirectory then pcall(fs.createDirectory, M.EXPORT_DIR) end
  local rel = M.EXPORT_DIR .. "/" .. m.fname
  local ok = pcall(fs.write, rel, m.gci)
  if not ok then notice(imp, m.version, false, "Could not write " .. rel .. "."); return false end
  local skippedText = ""
  if #m.skipped > 0 then
    skippedText = (" %d POKeMON a GameCube save can't hold stayed out (%s)."):format(#m.skipped, table.concat(m.skipped, "; "))
  end
  M.lastExport = { version = m.version, rel = rel, fname = m.fname, bytes = #m.gci, skipped = m.skipped }
  local deps = m.deps or {}
  if imp.android then
    -- the system "save as" picker (GameActivity copies pending_export.sav to where the player picks)
    local staged = pcall(fs.write, "pending_export.sav", m.gci)
    imp.androidPendingExportVersion = m.version
    if staged and deps.createFile and deps.createFile(m.fname) then
      imp.pickPending, imp.pickTimer = true, 0
      notice(imp, m.version, true, "Pick where to save " .. m.fname .. " (copy it into Dolphin's GC/USA/Card A folder, or your emulator's memory card folder)." .. skippedText)
    else
      imp.androidPendingExportVersion = nil
      notice(imp, m.version, true, "Exported inside the app folder as " .. rel .. " (picker unavailable)." .. skippedText)
    end
    return true
  end
  local dir = (fs.getSaveDirectory and fs.getSaveDirectory() or "") .. "/" .. M.EXPORT_DIR
  notice(imp, m.version, true, ("Exported to %s/%s. For Dolphin: copy it into Dolphin's GC/USA/Card A folder (GCI folder mode) in place of the old file, or import it with Tools > Memory Card Manager.%s")
    :format(dir, m.fname, skippedText), dir)
  return true
end

-- ---- picks ---------------------------------------------------------------------------------------------
-- a file the player picked (desktop path, or the Android / iOS pick RomImporter:_importSave passes on):
-- the import flow, or the base an export waits for. Returns true when taken.
function M.takePick(imp, version, source)
  local game = M.gameOf(version)
  if not game then return false end
  local bytes = M.readSource(source)
  local pend = imp._gcPending
  imp._gcPending = nil
  if pend and pend.kind == "exportBase" and pend.version == version then
    if not bytes then notice(imp, version, false, "The picked file could not be read."); return true end
    local m = pend.m
    m.deps = m.deps or pend.deps
    imp._gcSave = m
    M.prepareExport(imp, m, bytes)
    return true
  end
  if not bytes then notice(imp, version, false, "The picked file could not be read."); return true end
  M.importBytes(imp, version, bytes, source)
  return true
end

-- a GameCube save waiting in the inbox (no-picker platforms)
function M.inboxFile(skip)
  local fs = M.fs()
  if not (fs and fs.getDirectoryItems) then return nil end
  for _, name in ipairs(fs.getDirectoryItems(M.INBOX) or {}) do
    local path = M.INBOX .. "/" .. name
    local ext = name:lower():match("%.(%w+)$")
    if ext and ext ~= "sav" and not (skip and skip[path]) then
      for _, e in ipairs(M.EXTS) do if e == ext then return path end end
    end
  end
  return nil
end

-- open a picker for a GameCube save; purpose = "import" or "exportBase". deps = RomImporter's helpers
-- { pickFile(kind), chooseFileByExt(exts, name) }
function M.openPicker(imp, version, deps, purpose, m)
  deps = deps or {}
  if purpose == "exportBase" then imp._gcPending = { kind = "exportBase", version = version, m = m, deps = deps } end
  if imp.ios or imp.android then
    if imp.ios then imp.iosPendingKind, imp.iosPendingVersion = "sav", version
    else imp.androidPendingVersion = version end
    if deps.pickFile and deps.pickFile("sav") then
      if imp.android then imp.pickPending, imp.pickTimer = true, 0 end
      notice(imp, version, true, "Choose the GameCube save (.gci, or a memory card image) in the file picker.")
      return true
    end
    imp.iosPendingKind, imp.iosPendingVersion, imp.androidPendingVersion, imp._gcPending = nil, nil, nil, nil
    notice(imp, version, false, "Could not open the file picker.")
    return true
  end
  local path = deps.chooseFileByExt and deps.chooseFileByExt(M.EXTS, "GameCube save (.gci or memory card image)")
  if path then return M.takePick(imp, version, path) end
  local found = M.inboxFile(imp.pickSkip)
  if found then
    imp.pickSkip = imp.pickSkip or {}
    imp.pickSkip[found] = true
    return M.takePick(imp, version, found)
  end
  imp._gcPending = nil
  local fs = M.fs()
  if fs and fs.createDirectory then pcall(fs.createDirectory, M.INBOX) end
  local dir = fs and fs.getSaveDirectory and fs.getSaveDirectory() or "the save folder"
  notice(imp, version, true, require("src.core.Strings")("No file was picked. You can also copy a .gci or memory card image into:\n%s/%s/ and press Import save again.", dir, M.INBOX))
  return true
end

-- "Import save" on a Colosseum / XD page
function M.chooseImport(imp, version, deps)
  if not M.gameOf(version) then return false end
  if imp.ready and not imp.ready[version] then
    notice(imp, version, false, "Import the game's disc before importing a save.")
    return true
  end
  return M.openPicker(imp, version, deps, "import")
end

-- ---- rows / choosing ------------------------------------------------------------------------------------
function M.rows(m)
  local out = {}
  if m.state == "pick" then
    for i, c in ipairs(m.choices) do out[#out + 1] = { id = "choice", i = i, label = c.title, detail = c.detail } end
  elseif m.state == "target" or m.state == "source" then
    for i, t in ipairs(m.targetList) do
      local detail
      if m.state == "target" then detail = t.used and "replaces the save here" or "empty: the save goes here"
      else detail = "export this save" end
      out[#out + 1] = { id = "target", i = i, label = t.label, detail = detail }
    end
  elseif m.state == "confirm" then
    out[#out + 1] = { id = "yes", label = "YES, REPLACE IT", detail = "each replaced file is kept as a .gcbak copy" }
    out[#out + 1] = { id = "no", label = "NO" }
    return out
  elseif m.state == "base" then
    out[#out + 1] = { id = "pickbase", label = "PICK A SAVE TO WRITE OVER", detail = "a .gci or memory card of this game, saved once in Dolphin" }
  elseif m.state == "overwrite" then
    out[#out + 1] = { id = "yes", label = "YES, REPLACE IT", detail = tostring(m.fname) }
    out[#out + 1] = { id = "no", label = "NO" }
    return out
  end
  out[#out + 1] = { id = "cancel", label = "CANCEL" }
  return out
end

function M.title(m)
  if m.state == "pick" then return "WHICH SAVE?" end
  if m.state == "target" then return "IMPORT INTO" end
  if m.state == "source" then return "EXPORT WHICH SAVE?" end
  if m.state == "confirm" then return "REPLACE THE LAUNCHER'S SAVE?" end
  if m.state == "base" then return "NO GAMECUBE SAVE TO WRITE OVER" end
  if m.state == "overwrite" then return "REPLACE THE EXPORTED FILE?" end
  return gameName(m.game)
end

function M.subtitle(m)
  if m.state == "confirm" then
    local where = (m.target and m.target.plus) and m.target.label or "the launcher"
    return ("%s's save replaces the %s save in %s."):format(tostring(m.choice and m.choice.trainer or "This"), gameName(m.game), where)
  elseif m.state == "base" then
    return "An export is written over a real save of this game (its options and mail stay). Pick one (a new game saved once is enough)." -- gcsave3: story + room now come from the launcher when the cache has the flag rows
  elseif m.state == "overwrite" then
    return "exports/ already holds a file of that name."
  elseif m.state == "pick" then
    return "This memory card holds more than one save."
  end
  return gameName(m.game)
end

function M.choose(imp, row)
  local m = imp._gcSave
  if not (m and row) then return end
  if row.id == "cancel" then return M.close(imp) end
  if row.id == "no" then
    M.close(imp)
    return
  end
  if m.state == "pick" and row.id == "choice" then m.choice = m.choices[row.i]; return afterChoice(imp, m) end
  if m.state == "target" and row.id == "target" then
    m.target = m.targetList[row.i]
    if m.target.used then m.state, m.sel = "confirm", 2; return end
    return M.runImport(imp, m)
  end
  if m.state == "source" and row.id == "target" then m.target = m.targetList[row.i]; return M.prepareExport(imp, m) end
  if m.state == "confirm" and row.id == "yes" then return M.runImport(imp, m) end
  if m.state == "overwrite" and row.id == "yes" then return M.finishExport(imp, m) end
  if m.state == "base" and row.id == "pickbase" then
    M.close(imp)
    return M.openPicker(imp, m.version, m.deps, "exportBase", m)
  end
end

function M.move(imp, d)
  local m = imp._gcSave
  local n = #M.rows(m)
  m.sel = ((m.sel or 1) - 1 + d) % n + 1
end

-- ---- input hooks (true = taken) ---------------------------------------------------------------------------
local function inside(r, x, y)
  if not r then return false end
  local w, h = r.width or r.w, r.height or r.h
  return x >= r.x and y >= r.y and x < r.x + w and y < r.y + h
end

function M.mousepressed(imp, x, y, button)
  local m = imp._gcSave
  if not m then return false end
  if button ~= 1 then return true end
  for i, r in ipairs(m.rects or {}) do
    if inside(r, x, y) then m.sel = i; M.choose(imp, M.rows(m)[i]); return true end
  end
  if m.panel and not inside(m.panel, x, y) then M.close(imp) end
  return true
end

function M.keypressed(imp, key)
  local m = imp._gcSave
  if not m then return false end
  if key == "up" or key == "w" then M.move(imp, -1)
  elseif key == "down" or key == "s" or key == "tab" then M.move(imp, 1)
  elseif key == "return" or key == "kpenter" or key == "space" or key == "z" then M.choose(imp, M.rows(m)[m.sel or 1])
  elseif key == "escape" or key == "backspace" or key == "x" then M.close(imp) end
  return true
end

function M.gamepadpressed(imp, button)
  local m = imp._gcSave
  if not m then return false end
  local okMap, GM = pcall(require, "src.core.GamepadMap")
  local action = okMap and GM.mapGamepadButton and GM.mapGamepadButton(button) or button
  if button == "dpup" then M.move(imp, -1)
  elseif button == "dpdown" then M.move(imp, 1)
  elseif action == "a" then M.choose(imp, M.rows(m)[m.sel or 1])
  elseif action == "b" or button == "back" then M.close(imp) end
  return true
end

-- ---- drawing --------------------------------------------------------------------------------------------
function M.draw(imp)
  local m = imp._gcSave
  if not m then return end
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = imp._s or 1
  g.setColor(0, 0, 0, 0.6)
  g.rectangle("fill", 0, 0, W, H)
  local rows = M.rows(m)
  local titleF = imp.labelFont or g.getFont()
  local rowF = imp.saveBtnFont or g.getFont()
  local hintF = imp.hintFont or g.getFont()
  local rowH = math.floor(rowF:getHeight() + hintF:getHeight() + 22 * s)
  local pw = math.min(W - 32, math.floor(620 * s))
  local sub = M.subtitle(m)
  local _, subLines = hintF:getWrap(sub, pw - 32 * s)
  local subH = math.max(1, #subLines) * hintF:getHeight()
  local ph = math.floor(titleF:getHeight() + subH + 48 * s + #rows * (rowH + 8 * s))
  local px, py = math.floor((W - pw) / 2), math.floor((H - ph) / 2)
  m.panel = { x = px, y = py, width = pw, height = ph }
  g.setColor(0.06, 0.09, 0.2, 0.97)
  g.rectangle("fill", px, py, pw, ph, 14 * s, 14 * s)
  g.setColor(0.55, 0.7, 1, 1)
  g.setLineWidth(2)
  g.rectangle("line", px, py, pw, ph, 14 * s, 14 * s)
  g.setLineWidth(1)
  local y = py + 16 * s
  g.setFont(titleF)
  g.setColor(1, 1, 1, 1)
  g.printf(M.title(m), px, y, pw, "center")
  y = y + titleF:getHeight() + 6 * s
  g.setFont(hintF)
  g.setColor(0.8, 0.85, 1, 1)
  g.printf(sub, px + 16 * s, y, pw - 32 * s, "center")
  y = y + subH + 14 * s
  m.guard = m.state == "confirm" or m.state == "overwrite"
  m.rects = {}
  for i = 1, #rows do m.rects[i] = { x = px + 20 * s, y = y + (i - 1) * (rowH + 8 * s), width = pw - 40 * s, height = rowH } end
  require("src.import.PopupPointer").follow(imp, m, m.state) -- ptr1
  for i, r in ipairs(rows) do
    local rect = { x = px + 20 * s, y = y, width = pw - 40 * s, height = rowH }
    m.rects[i] = rect
    local sel = i == (m.sel or 1)
    g.setColor(sel and 0.55 or 0.18, sel and 0.7 or 0.22, sel and 1 or 0.36, sel and 1 or 0.9)
    g.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 10 * s, 10 * s)
    g.setFont(rowF)
    g.setColor(sel and 0.04 or 1, sel and 0.06 or 1, sel and 0.15 or 1, 1)
    g.print(require("src.achievements.View").fit(rowF, r.label, rect.width - 32 * s), rect.x + 16 * s, rect.y + 8 * s)
    if r.detail then
      g.setFont(hintF)
      g.setColor(sel and 0.08 or 0.75, sel and 0.1 or 0.8, sel and 0.25 or 0.95, 1)
      g.print(require("src.achievements.View").fit(hintF, r.detail, rect.width - 32 * s), rect.x + 16 * s, rect.y + 10 * s + rowF:getHeight())
    end
    y = y + rowH + 8 * s
  end
  g.setColor(1, 1, 1, 1)
end

return M
