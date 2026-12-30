-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE XD IMPORT (round 1): the player's Pokemon XD disc -> the "xd/" cache.
--
-- A thin adapter over ColosseumImport (same engine, same formats for models,
-- textures, collision and text; docs/xd/FORMATS.md): this table inherits
-- every Colosseum import step (_model, _texture, _collision, _write,
-- _progress, the speed layer) and replaces only run(), which walks XD's disc:
--
--   * identity: the header's game code (GXXE) and the file system's shape
--     (common.fsys, title.fsys, deck_archive.fsys, TCOD scripts). No hash of
--     the disc is stored in the repo; the cache records the FST SHA-1 it
--     computed from the player's own disc (the launcher's marker keys on the
--     cacheVersion only).
--   * archives skipped this round: wzx_* (move animations), movie_* (THP
--     videos inside .fsys), stm_* (streamed music) -- none hold a model.
--   * rooms (0x02) / objects + characters (0x04) / POKeMON (0x1E): the
--     Colosseum model path; an XD .pkx is sliced to its DAT first
--     (XdFormats.pkxDat: the header is 0xE60 bytes plus a particle block).
--   * collision (0x06): ColosseumImport._collision, unchanged.
--   * text (0x0A): each archive's message table -> TEXT_DIR/<archive>.lua.
--   * scripts (0x0E, TCOD): stored as read (SCRIPT_DIR/<archive>.tcod) and
--     summarised into the room record (rec.xd: functions, vectors) for the
--     round-2 script VM.
--   * the character table (common_rel, 0x34-byte rows: XdFormats.charTable),
--     written in the Colosseum index shape (characters[id] = { name, file,
--     slots, radius, height, stride }) so the Colosseum field can place
--     XD's characters (XD's row numbers); row 1 of the index is THE PLAYER,
--     as the Colosseum field expects: XD's hero row is the character whose
--     model the title archive carries (title.fsys holds one character
--     model and one of them is in the table), read from the disc, never named here; XD's own row 1 is kept
--     as index.xdRow1.
--
-- The index and stamp keep the Colosseum file names under the "xd/" prefix
-- (data/generated/colosseum_index.lua / colosseum_done.lua), so the Colosseum
-- viewer and field read an XD cache through their own code paths; the stamp
-- adds game = "xd" and format = "xd-index".

local Base = require("src.colosseum.ColosseumImport")
local XD = require("src.xd.XdFormats")

local Import = setmetatable({}, { __index = Base })
Import.__index = Import

Import.INDEX = Base.INDEX
Import.DONE = Base.DONE
Import.TEXT_DIR = "data/generated/xd_text/"
Import.SCRIPT_DIR = "data/generated/xd_scripts/"
Import.GAME_CODE = "GXXE"
-- archive name prefixes without models (this round)
Import.SKIP_PREFIX = { "wzx_", "movie_", "stm_" }
-- files an XD disc carries (the shape check, after the game code)
Import.SHAPE = { "common.fsys", "title.fsys", "deck_archive.fsys", "field_common.fsys" }
Import.TITLE_ARCHIVE = "title"
-- the field's clip slots (idle, walk, run) on XD's character models (round 2,
-- from start.dol): the motion request 0x8019FCB4 (stores the clip at +0x18 of
-- the character's move state) is called with 3 (walk) or 5 (run) by the move
-- step 0x8019FB90 (the state's run flag picks 5) and with 10 when the move
-- stops (0x8019F9A4 / 0x8019FA28). Round 1's idle (clip 0, 2 frames) is the
-- bind pose (the T-pose seen in round 2's shots). Used only when the model
-- has those clips.
Import.FIELD_SLOTS = { 3, 5, 8 } -- xd3: the motion names table (start.dol 0x8041819C: rows { u32 id, u32 clip, char name[32] }): 3 the idle loop, 5 the walk loop, 8 the run loop (4 / 6 / 7 / 9 the 5-frame starts / ends, 10 a seated loop); round 2's 10 / 3 / 5 were the move code's request ids, not clips

-- The idle slot for one model: clip 10 when the model has it (every NPC
-- checked); Michael's models have no clip 10 (empty) - his stand clip was not
-- found in start.dol this round. RECONSTRUCTED: then the longest clip of 30+
-- frames other than walk / run (on his models a 92-frame stand loop), else -1.
function Import.idleSlot(frames, slot)
  if type(frames) ~= "table" then return slot end
  local function n(c) return frames[c + 1] or 0 end
  if slot and slot >= 0 and n(slot) > 2 then return slot end
  local best, bf = -1, 29
  for i, f in ipairs(frames) do
    local c = i - 1
    if c ~= Import.FIELD_SLOTS[2] and c ~= Import.FIELD_SLOTS[3] and f > bf then best, bf = c, f end
  end
  return best
end

function Import.new(bytes, version, manifest, onProgress)
  local self = Base.new(bytes, version or "xd", manifest, onProgress)
  self.branchVis32 = true -- xd32c (cache 32): room prop sets' BRANCH visibility tracks (models/BranchVis32: the POKe SPOT tray's snacks)
  return setmetatable(self, Import)
end

function Import.skipped(name)
  for _, p in ipairs(Import.SKIP_PREFIX) do
    if name:sub(1, #p) == p then return true end
  end
  return false
end

-- Is this GcDisc Pokemon XD (USA)? Returns true, or false + why.
function Import.checkDisc(disc)
  local h = disc and disc.header
  if not h then return false, "not a GameCube disc" end
  if h.gameCode ~= Import.GAME_CODE then
    if tostring(h.gameCode):sub(1, 3) == "GXX" then
      return false, ("this is Pokemon XD %s (%s); only the USA disc (GXXE01) is supported so far"):format(
        h.gameCode == "GXXP" and "(Europe)" or h.gameCode == "GXXJ" and "(Japan)" or "", tostring(h.gameId))
    end
    return false, ("this GameCube disc (%s) is not Pokemon XD"):format(tostring(h.gameId))
  end
  for _, f in ipairs(Import.SHAPE) do
    if not disc:find(f) then return false, "this Pokemon XD disc is missing " .. f .. " (a damaged or modified image)" end
  end
  return true
end

-- a stand-in archive whose read() hands the model path a .pkx's DAT
local function pkxView(fs)
  return setmetatable({ read = function(_, e)
    local raw = fs:read(e)
    if not raw then return nil end
    local dat = XD.pkxDat(raw)
    return dat or raw
  end }, { __index = fs })
end

local function textSource(t)
  local ids = {}
  for id in pairs(t) do ids[#ids + 1] = id end
  table.sort(ids)
  local out = { "return {\n" }
  for _, id in ipairs(ids) do out[#out + 1] = ("[%d]=%q,\n"):format(id, t[id]) end
  out[#out + 1] = "}\n"
  return table.concat(out)
end
Import.textSource = textSource
-- xd30c (cache 30, PLAN "Round 49 XD-MENUS"): fight text code 0x09 carries ONE argument byte (Dolphin RAM "ff ff 09 20 00 53 ..");
-- read as none, every later character came out one byte off (CJK-looking). XD's tables only (Colosseum's MsgTable rows unchanged).
Import.MSG_ARGS30 = { [0x09] = 1 }
Import.MSG_ARGS30.keep = { [0x07] = true } -- xd31c (cache 31, coordinator for Xd51Font): code 0x07's font id kept as "\1" .. char(0xF0 + id) after "\1\7"

function Import:_text(fs, e, archive)
  local data = fs:read(e)
  local ok, t = pcall(require("src.colosseum.MsgTable").decode, data, Import.MSG_ARGS30) -- xd30c: XD's code 0x09 takes one argument byte
  if not (ok and t) then self.stats.textErrors = (self.stats.textErrors or 0) + 1; return end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  if n == 0 then return end
  local rel = Import.TEXT_DIR .. archive .. (e.name ~= archive and ("." .. e.name) or "") .. ".lua"
  self:_write(rel, textSource(t))
  self.texts[archive] = self.texts[archive] or rel
  self.stats.texts = (self.stats.texts or 0) + 1
  self.stats.messages = (self.stats.messages or 0) + n
end

function Import:_script(fs, e, archive)
  local data = fs:read(e)
  local t = XD.tcod(data)
  if not t then self.stats.scriptErrors = (self.stats.scriptErrors or 0) + 1; return end
  local rel = Import.SCRIPT_DIR .. archive .. (e.name ~= archive and ("." .. e.name) or "") .. ".tcod"
  self:_write(rel, data)
  local q = function(v) return math.floor(v * 1000 + 0.5) / 1000 end
  local rec = { file = rel, funcs = {}, vect = {}, sections = {} }
  for _, f in ipairs(t.functions) do rec.funcs[#rec.funcs + 1] = f.name or false end
  for _, v in ipairs(t.vectors) do rec.vect[#rec.vect + 1] = { q(v[1]), q(v[2]), q(v[3]) } end
  for _, s in ipairs(t.sections) do rec.sections[#rec.sections + 1] = s.magic .. ":" .. tostring(s.count) end
  if e.name == archive or not self.scripts[archive] then self.scripts[archive] = rec; self.scriptBytes[archive] = data end
  self.stats.scripts = (self.stats.scripts or 0) + 1
end

-- XD's character rows -> the Colosseum index shape (row 1 = the player)
function Import:_characters()
  if not self.commonRel then return nil end
  local ok, rows = pcall(XD.charTable, self.commonRel, self.charKnown)
  if not (ok and rows) then
    self.log[#self.log + 1] = "character table: " .. tostring(rows)
    return nil
  end
  local q = function(v) return math.floor((v or 0) * 1000 + 0.5) / 1000 end
  local out = {}
  local hero
  for id, r in pairs(rows) do
    local name = self.charFiles[r.file] or false
    local slots = { -1, -1, -1, -1, -1, -1, -1, -1 }
    local clips = name and self.clipCount and self.clipCount[name]
    for k, c in ipairs(Import.FIELD_SLOTS) do if clips and c < clips then slots[k] = c end end
    if name and self.clipFrames then slots[1] = Import.idleSlot(self.clipFrames[name], slots[1]) end -- round 2
    out[id] = { name = name, file = r.file, slots = slots, fl = r.flags,
      radius = q(r.radius), height = q(r.run), stride = { q(r.walk), q(r.run) }, xdRow = id, eyes = r.eyes, mouth = r.mouth } -- xdnat1: eyes only with XDNAT1ROW=1 (NEXT CACHE); xdnat2: mouth only with XDNAT2ROW=1 (NEXT CACHE)
    if self.titleIds[r.file] and (not hero or id < hero) then hero = id end
  end
  -- the Colosseum field's PLAYER is row 1: the hero's record is copied
  -- there; XD's own row 1 is kept as self.xdRow1 (index.xdRow1)
  if hero and hero ~= 1 then
    self.xdRow1 = out[1]
    local copy = {}
    for k, v in pairs(out[hero]) do copy[k] = v end
    copy.hero = true
    out[1] = copy
  end
  self.stats.characters = 0
  for _ in pairs(out) do self.stats.characters = self.stats.characters + 1 end
  self.stats.heroRow = hero
  return out
end

-- ---- round 2: the floor table -> each room's field record ------------------------
-- (XdFloors: the floor table + the room RELs' prolog tables; RoomLinks: the
-- interaction table, the same shape as Colosseum's; XdField: the room
-- script's setup + each character's first message; docs/xd/FORMATS.md)
-- rec.field = { rid, entries = { {x, y, z, f} }, npcs = { {x, y, z, f, id, ch, fl, s,
--   msg, xdHide} }, marks, links, text } - the Colosseum field's shape.
Import.OPENING = "opening_event" -- the new game's first floor (start.dol 0x8002FA6C: room 0xB6)
local function q3(v) return math.floor((v or 0) * 1000 + 0.5) / 1000 end
Import.q3 = q3

function Import.fieldRecord(floor, tables, bytes, text, links, opts)
  local X = require("src.xd.XdField")
  local f = { rid = floor.rid, area = floor.area, kind = floor.kind, giri = floor.giri, entries = {}, npcs = {}, marks = {}, -- xdre40: + kind (floor row +0x01; XdNat12 gate 3)
    links = links or {}, text = text }
  for _, en in ipairs(tables.entries) do f.entries[#f.entries + 1] = { q3(en.x), q3(en.y), q3(en.z), f = en.facing } end
  local setup = bytes and X.setup(bytes, floor.giri, opts) or nil
  for i, n in ipairs(tables.npcs) do
    local s = setup and setup.rows[i] or {}
    -- shown at the load: the row's flag bit 31 (the HQ rooms' rows; unverified in
    -- start.dol), then the setup's show / hide (native 35.16)
    local vis = math.floor(n.flags / 0x40000000) % 2 == 1 -- xd20 (r21 XD-STORY): byte 0 bit 0x40 places the row (start.dol 0x801226E4), not bit 31
    vis = vis and math.floor(n.flags / 0x80000000) % 2 == 1 -- xd37s: bit 0x80 = shown at the load (0x8012270C -> 35.16's setter; XdFieldScripts.rowShown)
    if s.visible ~= nil then vis = s.visible end
    local row = { q3(s.x or n.x), q3(s.y or n.y), q3(s.z or n.z), f = s.facing or n.facing, id = n.model, ch = n.char,
      fl = n.flags, s = n.script, xdHide = (not vis) or nil, voice = math.floor(n.flags / 0x20000000) % 8 } -- xd20 (r24 story, cache 25): voice = the row's byte 0 >> 5 & 7 (the typing voice, XD-MENUS' Xd24Msg; fl keeps the whole byte)
    if bytes and n.script ~= 0 then
      local okM, msg = pcall(X.firstMessage, bytes, floor.giri, i - 1, n.script, opts)
      if okM and msg then row.msg = msg end
    end
    f.npcs[#f.npcs + 1] = row
  end
  for _, b in ipairs(tables.boxes) do f.marks[#f.marks + 1] = { q3(b[2]), q3(b[3]), q3(b[4]), q3(b[5]), q3(b[6]), q3(b[7]) } end
  if #tables.boxes > 0 then -- xd34s: the camera rows whole (Xd34Cam): shape, x y z, A B C, r, depth, turn, ease, seconds, fov (next import)
    f.cams = {}
    for _, b in ipairs(tables.boxes) do
      local c = { b.shape or 0 }
      for k = 2, 13 do c[k] = q3(b[k]) end
      f.cams[#f.cams + 1] = c
    end
  end
  if setup and setup.player and setup.player.x then
    f.playerAt = { q3(setup.player.x), q3(setup.player.y), q3(setup.player.z), f = setup.player.facing }
  end
  f.setupSteps = setup and setup.steps or 0
  return f
end

-- xd3: floors with no REL -> archives by the GIRI group (a group named by exactly one
-- room script with collision); returns the count matched
function Import.matchByGiri(floors, byRid, byArchive, scriptBytes, index)
  local C = require("src.xd.XdScriptCode")
  local owners = {}
  for _, rec in ipairs(index.rooms or {}) do
    local a = rec.archive
    if rec.name == a and rec.ccd and not byArchive[a] and scriptBytes and scriptBytes[a] then
      local sc = C.parse(scriptBytes[a])
      for _, g in pairs(sc and sc.giri or {}) do
        if g.group ~= 0 then
          owners[g.group] = owners[g.group] or {}
          owners[g.group][a] = true
        end
      end
    end
  end
  local n = 0
  local rids = {}
  for rid in pairs(floors) do rids[#rids + 1] = rid end
  table.sort(rids)
  for _, rid in ipairs(rids) do
    local fl = floors[rid]
    if not byRid[rid] and fl.giri and fl.giri ~= 0 and owners[fl.giri] then
      local only, k = nil, 0
      for a in pairs(owners[fl.giri]) do only, k = a, k + 1 end
      if k == 1 and not byArchive[only] then byRid[rid], byArchive[only] = only, rid; n = n + 1 end
    end
  end
  return n
end

-- xd3: the door table's rows of one floor: { { index, flag, set } } (XdDoors)
function Import.doorRows(rows, rid)
  local out = {}
  for _, d in ipairs(rows or {}) do
    if d.rid == rid then
      local part = d.model % 65536
      out[#out + 1] = { index = d.index, flag = d.flag, set = part >= 0x1000 and part - 0x1000 + 1 or nil }
    end
  end
  return #out > 0 and out or nil
end

function Import:_floors(index)
  local Fl = require("src.xd.XdFloors")
  local floors, nf = Fl.floors(self.commonRel)
  if not floors then self.log[#self.log + 1] = "floor table: " .. tostring(nf); return end
  self.xdDoors = Fl.findDoors(self.commonRel) -- xd3
  local byRid, byArchive = Fl.match(floors, self.xdRels)
  -- xd3: the floors no room REL fills (no character / entry / box records of their own:
  -- battle stages, menus, event floors) -> the archive whose script's GIRI rows carry the
  -- floor's GIRI group (Import.matchByGiri); their characters stand where that script's
  -- setup puts them (the field runs it live: XdFieldScripts)
  local viaGiri = Import.matchByGiri(floors, byRid, byArchive, self.scriptBytes, index)
  self.stats.floorsByGiri = viaGiri
  -- the message tables embedded in common_rel -> the common text the Colosseum
  -- field reads when a room's own table lacks an id (FieldImport.commonText)
  pcall(require("src.colosseum.FieldImport").commonText, self, self.commonRel)
  local L = require("src.colosseum.RoomLinks")
  local rows = L.findTable(self.commonRel)
  local links = L.links(rows, byRid)
  local n, npcs, talks, nlinks = 0, 0, 0, 0
  for _, rec in ipairs(index.rooms) do
    local rid = byArchive[rec.archive]
    if rid and rec.name == rec.archive then
      local tables = self.xdRels[rec.archive] and Fl.tables(self.xdRels[rec.archive], floors[rid]) or { npcs = {}, entries = {}, boxes = {} } -- xd3: a floor matched by its GIRI group has no REL tables
      local f = Import.fieldRecord(floors[rid], tables, self.scriptBytes[rec.archive], self.texts[rec.archive],
        links[rec.archive])
      rec.field = f
      f.doors = Import.doorRows(self.xdDoors, rid) -- xd3: the door table's rows of this floor (XdDoors)
      n, npcs = n + 1, npcs + #f.npcs
      for _, r in ipairs(f.npcs) do if r.msg then talks = talks + 1 end end
      nlinks = nlinks + #f.links
    end
  end
  -- the new game: start.dol enters the opening event's floor (0x8002FA6C), whose
  -- main function ends with the floor change (native 38.49) to the first field room
  local ob = self.scriptBytes[Import.OPENING]
  if ob then
    local ch = require("src.xd.XdField").floorChanges(ob)
    local first = ch[1]
    if first and byRid[first.room] then
      self.xdStart = { rid = first.room, entry = first.entry + 1, room = byRid[first.room], via = Import.OPENING,
        viaRid = byArchive[Import.OPENING] }
    end
  end
  self.stats.floors, self.stats.floorRooms, self.stats.floorNpcs, self.stats.floorTalks, self.stats.floorLinks = nf, n, npcs, talks, nlinks
end

-- ---- round 3: the title archive (XdTitle) -------------------------------------------
-- the camera DAT (EventCamera.decode: eye, interest, fov) and the 0x30 picture sets
-- (kept as read: XdPic30 decodes them at run time) -> TITLE_DOC
Import.TITLE_DIR = "data/generated/xd_title/"
Import.TITLE_DOC = "data/generated/xd_title.lua"
function Import:_title(fs, e)
  self.title = self.title or { pics = {}, cameras = {} }
  local data = fs:read(e)
  if not data then return end
  if e.fileType == 0x30 then
    local rel = Import.TITLE_DIR .. tostring(e.name) .. ".p30"
    self:_write(rel, data)
    self.title.pics[e.name] = rel
  else
    local okD, dat = pcall(require("src.colosseum.HalDat").parse, data)
    local okC, cam = pcall(function() return okD and dat and require("src.colosseum.EventCamera").decode(dat) end)
    if okC and cam then cam.name = e.name; self.title.cameras[e.name] = cam end
  end
end

function Import:_writeTitle()
  if not self.title then return end
  self:_write(Import.TITLE_DOC, "return " .. Base.serialize(self.title) .. string.char(10))
end

function Import:run()
  local GcDisc = require("src.colosseum.GcDisc")
  local Fsys = require("src.colosseum.Fsys")
  local Speed = require("src.colosseum.import.Speed")
  local clock = function() return love and love.timer and love.timer.getTime() or os.clock() end
  local started = clock()
  self:_progress(0, 1, "Opening disc")
  local img, err = Base.openDisc(self.discPath)
  if not img then error("could not open the disc: " .. tostring(err), 0) end
  local disc, derr = GcDisc.open(img)
  if not disc then img:close(); error("not a GameCube disc: " .. tostring(derr), 0) end
  local okDisc, why = Import.checkDisc(disc)
  if not okDisc then img:close(); error(why, 0) end
  self.disc = disc
  local ident = require("src.colosseum.DiscIdentity").quick(disc)
  self.textures, self.byDigest, self.log, self.collisions = {}, {}, {}, {}
  self.roomRels, self.charFiles, self.charKnown = {}, {}, {}
  self.texts, self.scripts, self.titleIds, self.clipCount = {}, {}, {}, {}
  self.xdRels, self.scriptBytes, self.clipFrames = {}, {}, {} -- round 2: room RELs (prolog tables) + script bytes for the floors step
  self.stats = { archives = 0, entries = 0, textures = 0, texFailures = 0, texBytesDxt = 0, texBytesRgba = 0,
    texBytesLo = 0, modelBytes = 0, modelRawBytes = 0, vertices = 0, triangles = 0, decodeErrors = 0,
    noScene = 0, emptyModels = 0, sharedModels = 0, decodeSeconds = 0, texSeconds = 0, packSeconds = 0,
    readSeconds = 0, storedBytes = 0, skippedArchives = 0 }
  local index = { rooms = {}, models = {}, pokemon = {}, trainers = {} }
  local list = {}
  for _, f in ipairs(disc.files) do
    local name = f.path:lower()
    if name:match("%.fsys$") then
      if Import.skipped(f.path) then self.stats.skippedArchives = self.stats.skippedArchives + 1
      else list[#list + 1] = f end
    end
  end
  table.sort(list, function(a, b) return a.offset < b.offset end)
  local n = #list
  local cap = self.opts.maxArchives or n
  local only = self.opts.onlyArchives -- tests / harnesses: { [name] = true }
  Speed.begin(self, list)
  for i, f in ipairs(list) do
    if i > cap then self.log[#self.log + 1] = ("stopped after %d archives (cap)"):format(cap); break end
    local archive = f.path:gsub("%.fsys$", "")
    if not only or only[archive] then
      self:_progress(i - 1, n, "Converting models")
      local tr = clock()
      local raw, rerr = disc:readFile(f)
      if not raw then error("could not read " .. f.path .. ": " .. tostring(rerr), 0) end
      self.stats.readSeconds = self.stats.readSeconds + (clock() - tr)
      self.stats.storedBytes = self.stats.storedBytes + #raw
      local fs, ferr = Fsys.parse(raw, f.path)
      if not fs then error(f.path .. ": " .. tostring(ferr), 0) end
      Speed.archive(self, fs)
      pcall(require("src.xd.XdBattleImport").collect, self, fs, archive); pcall(require("src.xd.XdUiImport").collect, self, fs, archive) -- xd4: decks, pkx motions, archive ids; the menu screens' files
      pcall(require("src.xd.Xd6Import").collect, self, fs, archive) -- xd6: the e-mail REL
      pcall(require("src.xd.Xd7Import").collect, self, fs, archive) -- xd7: the menu fonts' symbols
      pcall(require("src.xd.Xd8Import").collect, self, fs, archive) -- xd8: the POKeMON faces
      pcall(require("src.xd.Xd15Import").collect, self, fs, archive) -- xd15: scene cameras (type 0x18 + small type 0x04 DATs with an animated camera)
      pcall(require("src.xd.Xd16Import").collect, self, fs, archive) -- xd16: the opening rig (null_set) baked
      pcall(require("src.xd.Xd17Import").collect, self, fs, archive) -- xd17: the .pkx motion rows (Cam36 shape) + particle blocks
      pcall(require("src.xd.Xd21MenuImport").collect, self, fs, archive) -- xd20 (r21 menus): the window picture parts' GTX by file id
      pcall(require("src.xd.Xd23MapImport").collect, self, fs, archive) -- xd20 (r23 map): the world map's camera rows, null paths, model names
      pcall(require("src.xd.Xd24StoryImport").collect, self, fs, archive) -- xd20 (r24 story): the deck rows' +0x1E / +0x1F, the TV rooms' static sets tagged (SetHide114's lists)
      pcall(require("src.xd.Xd30Import").collect, self, fs, archive) -- xd30c (cache 30): the opening's particle banks + op_lensflare (raw), the boot logos' pictures
      if require("src.xd.XdShinyImport").ON then pcall(require("src.xd.XdShinyImport").collect, self, fs, archive) end -- xdrun4: V34 CANDIDATE (kit-only, XDSHINY_IMPORT=1): the .pkx shiny recolour blocks; xdcache34: ON in cache 34
      if require("src.xd.XdBoxImport").ON then pcall(require("src.xd.XdBoxImport").collect, self, fs, archive) end -- xdcache34 (cache 34, xdcatch6): the pkx DATs' per-animation bound boxes (xd_box66/)
      pcall(require("src.xd.Xd34Import").collect, self, fs, archive) -- xdcache34 (cache 34): mechkyogre_movedemo's null paths + spray banks (xd_r45)
      if type(archive) == "string" then pcall(require("src.colosseum.GfxLightsImport").collect, self, fs, archive) end -- xd18: the battle stages' own lights (GfxLights); xd20 (r24 story, cache 25, GFX-PBR r4): every archive - the field rooms get their light sets + fog too (collect skips wzx_*)
      self.stats.archives = self.stats.archives + 1
      for _, e in ipairs(fs.entries) do
        local t = e.fileType
        if t == 0x04 and e.id then
          self.charFiles[e.id] = self.charFiles[e.id] or e.name
          self.charKnown[e.id] = true
          if archive == Import.TITLE_ARCHIVE then self.titleIds[e.id] = true end
        end
        if t == 0x06 then self:_collision(fs, e, archive)
        elseif t == 0x0A then self:_text(fs, e, archive)
        elseif t == 0x0E then self:_script(fs, e, archive)
        elseif t == 0x1C and e.name == "common_rel" then self.commonRel = fs:read(e)
        elseif archive == Import.TITLE_ARCHIVE and (t == 0x18 or t == 0x30) then self:_title(fs, e) -- xd3: the title's camera + picture sets
        elseif t == 0x1C and e.name == archive then -- round 2: the room's REL (XdFloors)
          local rr = require("src.xd.XdFloors").roomRel(fs:read(e) or "")
          if rr then rr.m = nil; self.xdRels[archive] = rr end
        end
        local into = Base.MODEL_TYPES[t]
        if into then
          self.stats.entries = self.stats.entries + 1
          local rec = self:_model(t == 0x1E and pkxView(fs) or fs, e, archive)
          if into == "pokemon" and Base.isTrainerPkx(e.name) then into = "trainers" end
          if rec then index[into][#index[into] + 1] = rec end
          if rec and rec.clips and t == 0x04 then self.clipCount[e.name] = math.max(self.clipCount[e.name] or 0, #rec.clips) end
          if rec and rec.clips and t == 0x04 and not self.clipFrames[e.name] then self.clipFrames[e.name] = rec.clips end -- xd2: per-clip frames (Import.idleSlot)
        end
      end
      fs, raw = nil, nil
      if Speed.fullCollect(self, i) then collectgarbage("collect") end
    end
  end
  local complete = #list <= cap and not only
  for _, rec in ipairs(index.rooms) do
    local c = self.collisions[rec.archive .. "/" .. rec.name] or self.collisions[rec.archive]
    if c then rec.ccd, rec.ccdTris = c.file, c.tris end
    rec.text = self.texts[rec.archive]
    rec.xd = self.scripts[rec.archive]
  end
  do local ok15, e15 = pcall(require("src.xd.Xd15Import").rooms, self, index); if not ok15 then self.log[#self.log + 1] = "round 15 rooms: " .. tostring(e15) end end -- xd15: the opening's floor gets a room record
  Speed.finishing(self)
  local characters = self:_characters()
  local okF, errF = pcall(self._floors, self, index) -- round 2: floors, characters, entries, links, talk, the start
  if not okF then self.log[#self.log + 1] = "floors: " .. tostring(errF) end
  self.xdRels22 = self.xdRels -- xd20 (r24 story): the room RELs kept for Xd22MovieImport's TV tables (they were nil by its finish: every TV table came out empty)
  self.xdRels, self.scriptBytes = nil, nil
  self.commonRel4 = self.commonRel -- xd4: kept for the battles' tables
  pcall(function() local Story = require("src.save_convert.GcStory"); local d = Story.fromRel(self.commonRel4); if d then d.relOffset = nil; self:_write(Story.DOC, "return " .. Base.serialize(d) .. "\n") end end) -- gcsave3: V36 CANDIDATE (no cache bump): the script flag / value descriptor rows (common_rel) for GameCube save story conversion (GcStory, GcSaveUI)
  self.commonRel = nil
  pcall(self._writeTitle, self) -- xd3: the title's camera + picture sets (XdTitle)
  do -- xd4: the battles' data (XdBattleImport) + the menu screens' files (XdUiImport)
    local okB, errB = pcall(function()
      local BI = require("src.xd.XdBattleImport")
      self:_write(BI.PATH, "return " .. Base.serialize(BI.build(self, self.commonRel4, (function() local okD, d = pcall(self.disc.readDol, self.disc); return okD and d or nil end)())) .. "\n")
    end)
    if not okB then self.log[#self.log + 1] = "battles: " .. tostring(errB) end
    pcall(require("src.xd.XdUiImport").finish, self)
    do local ok5, e5 = pcall(require("src.xd.Xd5Import").finish, self, self.commonRel4); if not ok5 then self.log[#self.log + 1] = "round 5: " .. tostring(e5) end end -- xd5: speaker names, the sound table, the music streams
    do local ok6, e6 = pcall(require("src.xd.Xd6Import").finish, self, self.commonRel4); if not ok6 then self.log[#self.log + 1] = "round 6: " .. tostring(e6) end end -- xd6: the floor songs, the e-mail table
    do local ok7, e7 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.Xd7Import").finish(self, self.commonRel4, okD and dol or nil) end); if not ok7 then self.log[#self.log + 1] = "round 7: " .. tostring(e7) end end -- xd7: the heart tables, the Reverse Mode chances, the fonts
    do local ok8, e8 = pcall(require("src.xd.Xd8Import").finish, self, self.commonRel4); if not ok8 then self.log[#self.log + 1] = "round 8: " .. tostring(e8) end end -- xd8: the map's destinations, the milestones, the battle stages
    do local ok10, e10 = pcall(require("src.xd.Xd10Import").finish, self, self.commonRel4); if not ok10 then self.log[#self.log + 1] = "round 10: " .. tostring(e10) end end -- xd10: the level-up moves (the MOVE TEACHER)
    do local ok13, e13 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.Xd13Import").finish(self, okD and dol or nil, self.commonRel4) end); if not ok13 then self.log[#self.log + 1] = "round 13: " .. tostring(e13) end end -- xd13: start.dol's message tables, the heal machine's numbers, the lift door rows
    do local ok14, e14 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.Xd14Import").finish(self, okD and dol or nil, self.commonRel4) end); if not ok14 then self.log[#self.log + 1] = "round 14: " .. tostring(e14) end end -- xd14: the battle runner's floor, the battle fields' flag byte
    do local ok15, e15 = pcall(require("src.xd.Xd15Import").finish, self); if not ok15 then self.log[#self.log + 1] = "round 15: " .. tostring(e15) end end -- xd15: the scene cameras (EventCamera.PATH)
    do local ok16, e16 = pcall(require("src.xd.Xd16Import").finish, self); if not ok16 then self.log[#self.log + 1] = "round 16: " .. tostring(e16) end end -- xd16: the opening rig
    do local ok17, e17 = pcall(require("src.xd.Xd17Import").finish, self); if not ok17 then self.log[#self.log + 1] = "round 17: " .. tostring(e17) end end -- xd17: the battle sequences (wzx_*), their tables, the camera data
    do local ok18, e18 = pcall(require("src.colosseum.GfxLightsImport").write, self); if not ok18 then self.log[#self.log + 1] = "xd18 lights: " .. tostring(e18) end end -- xd18: the battle stages' lights (colosseum_lights)
    do local ok19, e19 = pcall(require("src.xd.Xd19Sound").finish, self, self.commonRel4); if not ok19 then self.log[#self.log + 1] = "xd19 sound: " .. tostring(e19) end end -- xd19: the MusyX effect banks + XD's effect rows (colosseum_sound), the cries, the door kinds
    do local ok21s, e21s = pcall(require("src.xd.Xd21StoryImport").finish, self, self.commonRel4); if not ok21s then self.log[#self.log + 1] = "xd21 story: " .. tostring(e21s) end end -- xd20 (r21 XD-STORY): the treasure table (xd_r21s)
    do local ok22s, e22s = pcall(require("src.xd.Xd22MovieImport").finish, self, self.commonRel4); if not ok22s then self.log[#self.log + 1] = "xd22 movies: " .. tostring(e22s) end end -- xd20 (r22 XD-STORY): the story's THP movies (movie_*.fsys) + the rooms' TV tables (xd_movie22)
    do local ok21, e21 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.Xd21MenuImport").finish(self, okD and dol or nil) end); if not ok21 then self.log[#self.log + 1] = "xd21 windows: " .. tostring(e21) end end -- xd20 (r21 menus): start.dol's window / element / picture-part / animation tables + resident textures
    do local ok23, e23 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.Xd23MapImport").finish(self, self.commonRel4, okD and dol or nil) end); if not ok23 then self.log[#self.log + 1] = "xd23 map: " .. tostring(e23) end end -- xd20 (r23 map): the destination rows, travel rows, vehicles (xd_r23)
    do local ok24, e24 = pcall(require("src.xd.Xd24StoryImport").finish, self, self.commonRel4); if not ok24 then self.log[#self.log + 1] = "xd24 story: " .. tostring(e24) end end -- xd20 (r24 story): the common script, the prize tables, the rows' whiteout byte, natures (xd_r24)
    if require("src.xd.XdShinyImport").ON then local okS4, eS4 = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.XdShinyImport").write(self, okD and dol or nil) end); if not okS4 then self.log[#self.log + 1] = "xdrun4 shiny: " .. tostring(eS4) end end -- xdrun4: V34 CANDIDATE (kit-only): xd_shiny1.lua
    do local okG, eG = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.XdGift1Import").finish(self, okD and dol or nil) end); if not okG then self.log[#self.log + 1] = "xdgift1: " .. tostring(eG) end end -- xdv37 (cache 37): xd_gift1.lua (XD-GIFTS-1: the gift POKeMON's nickname, gift 8 ELEKID)
    if require("src.xd.XdMew12Import").ON then local okM, eM = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.XdMew12Import").finish(self, okD and dol or nil) end); if not okM then self.log[#self.log + 1] = "xdcut12 mew: " .. tostring(eM) end end -- xdcut12: NEXT CACHE candidate (XDCUT12MEW=1): xd_mew12.lua (the MT. BATTLE MEW tutor's tables)
    do local ok30, e30 = pcall(require("src.xd.Xd30Import").finish, self); if not ok30 then self.log[#self.log + 1] = "xd30: " .. tostring(e30) end end -- xd30c (cache 30): xd_r30.lua (the opening's banks, the lens flare raw, the logos)
    do local ok31, e31 = pcall(require("src.xd.Xd31Import").finish, self, self.commonRel4); if not ok31 then self.log[#self.log + 1] = "xd31: " .. tostring(e31) end end -- xd31c (cache 31): xd_r35.lua spots35 (the POKe SPOT tables, Xd35Spot.TABLES)
    do local ok34, e34 = pcall(require("src.xd.Xd34Import").finish, self); if not ok34 then self.log[#self.log + 1] = "xd34: " .. tostring(e34) end end -- xdcache34 (cache 34): xd_r45.lua (Xd45Kyogre paths + spray banks)
    do local ok35, e35 = pcall(require("src.xd.XdMiror35Import").finish, self, self.commonRel4); if not ok35 then self.log[#self.log + 1] = "xd35 mirorb35: " .. tostring(e35) end end -- xdcache35 (cache 35): xd_mirorb35.lua (MIROR B.'s roaming table, DOL 0x804E87FC; XdPost2's rounds)
    do local okB, eB = pcall(function() local BI41 = require("src.xd.XdBcdImport"); local t, why = BI41.build(self.commonRel4); if not t then self.log[#self.log + 1] = "xdre41 bcd41: " .. tostring(why); return end; self:_write(BI41.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize({ bcd41 = t }) .. "\n") end); if not okB then self.log[#self.log + 1] = "xdre41 bcd41: " .. tostring(eB) end end -- xdre41 (cache 41): xd_bcd41.lua (XD-POSTGAME-5: the BATTLE CD rows + the HQ LAB lesson list; XdPost5)
    if require("src.xd.XdTutor42Import").ON then local okT, eT = pcall(require("src.xd.XdTutor42Import").finish, self, self.commonRel4); if not okT then self.log[#self.log + 1] = "xdre42 tutor42: " .. tostring(eT) end end -- xdre42 (cache 42): xd_tutor42.lua (the MOVE TUTOR's rows, common_rel slot 0x804E87EC; XDRE42TUTOR=0 = off)
    self.commonRel4, self.decks4, self.pkx4, self.ui4 = nil, nil, nil, nil
  end
  self:_progress(n, n, "Writing index")
  for _, l in pairs(index) do
    table.sort(l, function(a, b) return (a.archive .. "/" .. a.name) < (b.archive .. "/" .. b.name) end)
  end
  self.stats.seconds = clock() - started
  self.stats.texBytes = self.stats.texBytesDxt + self.stats.texBytesRgba + self.stats.texBytesLo
  self.stats.totalBytes = self.stats.texBytes + self.stats.modelBytes
  local cacheVersion = (type(self.opts) == "table" and self.opts.cacheVersion) or require("src.xd.init").cacheVersion
  local doc = {
    format = "xd-index", game = "xd", cacheVersion = cacheVersion,
    identity = { gameId = ident.gameId, fstSha1 = ident.fstSha1, discNumber = ident.discNumber,
      version = ident.version, files = ident.fileCount, complete = complete },
    rooms = index.rooms, models = index.models, pokemon = index.pokemon, trainers = index.trainers,
    characters = characters, xdRow1 = self.xdRow1, texts = self.texts, xdStart = self.xdStart,
    textures = self.textures, stats = self.stats, log = self.log,
  }
  self.indexDoc = doc
  Speed.drain(self)
  self:_write(Import.INDEX, "return " .. Base.serialize(doc) .. "\n")
  self:_write(Import.DONE, "return " .. Base.serialize({ game = "xd", format = "xd-index", cacheVersion = cacheVersion,
    complete = complete, rooms = #index.rooms, models = #index.models, pokemon = #index.pokemon,
    trainers = #index.trainers, textures = self.stats.textures, texts = self.stats.texts,
    scripts = self.stats.scripts, seconds = self.stats.seconds, bytes = self.stats.totalBytes }) .. "\n")
  img:close()
  self.disc = nil
end

return Import
