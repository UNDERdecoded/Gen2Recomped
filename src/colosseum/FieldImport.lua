-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 5 FIELD DATA FOR THE CACHE: room links, NPC talk, room text.
--
-- No love.* here. Called by ColosseumImport (cacheVersion 4):
--   collect(imp, fs, archive)  once per room archive (after its REL was
--     read): the room's message table -> TEXT_DIR/<archive>.lua (UTF-8,
--     MsgTable's control bytes kept), each NPC row's first message (its
--     script function -> native 54: ScriptCode) as npc.msg, and what the
--     room matching needs (trigger planes, entry points, message ids, the
--     script's function count, the archive id)
--   finish(imp, rooms)  after every archive: common_rel's interaction
--     table (RoomLinks) -> each room record's field.links and field.rid
--
-- round 6 (cacheVersion 5): each room's script bytes -> SCRIPT_DIR/<archive>.scd
-- (field.script), run by field/FieldScripts (ScriptVM).
-- round 7 (cacheVersion 6): items + marts (ColosseumItems) -> colosseum_items.lua.
--
-- The text files are the user's own cache, written from their disc at
-- import; nothing here carries game data.

local FI = {}

FI.TEXT_DIR = "data/generated/colosseum_text/"
FI.SCRIPT_DIR = "data/generated/colosseum_scripts/"
FI.SCRIPT_TYPE, FI.MSG_TYPE, FI.CCD_TYPE = 0x0E, 0x0A, 0x06

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function q1(v) return math.floor(v * 10 + 0.5) / 10 end

-- a { [id] = text } table as Lua source (sorted ids, %q strings)
function FI.textSource(t)
  local ids = {}
  for id in pairs(t) do ids[#ids + 1] = id end
  table.sort(ids)
  local out = { "return {\n" }
  for _, id in ipairs(ids) do out[#out + 1] = ("[%d]=%q,\n"):format(id, t[id]) end
  out[#out + 1] = "}\n"
  return table.concat(out)
end

function FI.textPath(archive) return FI.TEXT_DIR .. archive .. ".lua" end

-- round 6: the COMMON message tables (Pokemon Center, system lines, items)
-- are whole .msg files embedded in common_rel; found by their shape (a u16
-- count at +4, a two-letter region tag at +6, (id, offset) pairs from
-- +0x10 whose offsets point past the pairs and inside). Returns
-- { { at, n } } (every table found).
FI.COMMON_TEXT = "common"
FI.NAMES_TEXT = "name_entry_menu" -- round 8
function FI.findEmbeddedMsgs(s)
  local out = {}
  if type(s) ~= "string" then return out end
  local o = 0
  while o <= #s - 0x20 do
    local n = s:byte(o + 5) * 256 + s:byte(o + 6)
    local t1, t2 = s:byte(o + 7, o + 8)
    local ok = n >= 16 and n <= 8000 and s:byte(o + 1) == 0 and s:byte(o + 2) == 0
      and t1 >= 65 and t1 <= 90 and t2 >= 65 and t2 <= 90 and o + 0x10 + n * 8 <= #s
    if ok then
      local stop = 0x10 + n * 8
      for i = 0, math.min(n, 8) - 1 do
        local off = u32(s, o + 0x14 + i * 8)
        if not off or off < stop or o + off >= #s then ok = false; break end
      end
    end
    if ok then
      out[#out + 1] = { at = o, n = n }
      o = o + 0x10 + n * 8
    else
      o = o + 4
    end
  end
  return out
end

-- how many kana / kanji a UTF-8 string holds (lead bytes 0xE3-0xE9): some
-- embedded tables keep the untranslated lines under the same ids
function FI.cjk(s)
  local n = 0
  for k = 1, #s do
    local b = s:byte(k)
    if b >= 0xE3 and b <= 0xE9 then n = n + 1 end
  end
  return n
end

-- write the common text (data/generated/colosseum_text/common.lua): every
-- embedded table merged; for an id in several tables the line with the
-- fewest kana / kanji wins (the translated one)
function FI.commonText(imp, commonRel)
  local M = require("src.colosseum.MsgTable")
  local all, n, tables = {}, 0, 0
  for _, c in ipairs(FI.findEmbeddedMsgs(commonRel)) do
    local t = M.decode(commonRel:sub(c.at + 1))
    if t then
      tables = tables + 1
      for id, v in pairs(t) do
        if all[id] == nil then all[id] = v; n = n + 1
        elseif FI.cjk(v) < FI.cjk(all[id]) then all[id] = v end -- the translated line wins
      end
    end
  end
  if n == 0 then return nil end
  imp:_write(FI.textPath(FI.COMMON_TEXT), FI.textSource(all))
  imp.stats.commonMessages = n
  imp.stats.commonTables = tables
  return FI.textPath(FI.COMMON_TEXT)
end

function FI.collect(imp, fs, archive)
  -- round 7 (cacheVersion 6): the mart lists live in pocket_menu's REL
  if archive == "pocket_menu" and not imp.pocketRel then
    local e = fs:find("pocket_menu", 0x1C)
    if e then local ok, s = pcall(fs.read, fs, e); if ok then imp.pocketRel = s end end
  end
  -- round 8 (cacheVersion 7): the event cameras (type 0x18 DATs: EventCamera)
  pcall(require("src.colosseum.EventCamera").collect, imp, fs, archive)
  -- round 9 (cacheVersion 8): the menus' textures (UiAssets: the game's menu art)
  pcall(require("src.colosseum.UiAssets").collect, imp, fs, archive)
  -- round 10 (cacheVersion 9): the P*DA gadget, skinned with its clip (MenuGadget)
  pcall(require("src.colosseum.MenuGadget").collect, imp, fs, archive)
  -- round 10: every menu texture's file id -> name, for the sprite table (UiSprites)
  pcall(require("src.colosseum.UiSprites").collect, imp, fs, archive)
  -- round 17 (cacheVersion 16): the .pkx headers (size class, idle motion) for the summary's picture (PkxImport)
  pcall(require("src.colosseum.PkxImport").collect, imp, fs, archive)
  pcall(require("src.colosseum.battle.fx.Ptcl12Import").collect, imp, fs, archive) -- fx r12: the .pkx particle bank + its clips' particle tracks (needs a cacheVersion bump)
  pcall(require("src.colosseum.Shiny1Import").collect, imp, fs, archive) -- shiny: the .pkx shiny recolour block (Shiny1Import)
  -- round 17 (cacheVersion 16): the menu archives' own fonts (their symbols: the P*DA star) (Ui17Import)
  pcall(require("src.colosseum.Ui17Import").collect, imp, fs, archive)
  -- round 18 (cacheVersion 17): archive ids -> names, fight_common's battle text (BattleImport)
  pcall(require("src.colosseum.BattleImport").collect, imp, fs, archive)
  -- round 19 (cacheVersion 18): poke_face's textures (the HP boxes' faces: Battle19Import)
  pcall(require("src.colosseum.Battle19Import").collect, imp, fs, archive)
  -- round 27 (cacheVersion 27): the e-mail and world map RELs (Mail27Import)
  pcall(require("src.colosseum.Mail27Import").collect, imp, fs, archive)
  -- round 29 (cacheVersion 29): the e-mails' pictures, the relic scene's messages (Round29Import)
  pcall(require("src.colosseum.Round29Import").collect, imp, fs, archive)
  -- round 32 (cacheVersion 31): .wzx sequences' scene models (Wzx32Import)
  pcall(require("src.colosseum.Wzx32Import").collect, imp, fs, archive)
  -- round 33 (cacheVersion 32): the move -> sequence table, the moves' particle banks' textures (Wzx33Import)
  pcall(require("src.colosseum.Wzx33Import").collect, imp, fs, archive)
  pcall(require("src.colosseum.HoOh78Import").collect, imp, fs, archive) -- story78: the HO-OH gift scene's camera + lights (sequence 161)
  pcall(require("src.colosseum.CardE78Import").collect, imp, fs, archive) -- story78: carde_menu's text (card_e: the e-Reader scene's lines)
  -- round 34 (cacheVersion 33): event rooms (script + scene DAT, no REL: Ev34Import)
  pcall(require("src.colosseum.Ev34Import").collect, imp, fs, archive)
  -- round 35 (cacheVersion 35): the GPT1 banks' particle parts (Ps35Import)
  pcall(require("src.colosseum.Ps35Import").collect, imp, fs, archive)
  pcall(require("src.colosseum.Robj35Import").collect, imp, fs, archive)
  -- round 36 (cacheVersion 36): the battle camera's sequence heads, motion rows, constants (Cam36Import)
  pcall(require("src.colosseum.Cam36Import").collect, imp, fs, archive)
  pcall(require("src.colosseum.Robj36Import").collect, imp, fs, archive)
  pcall(require("src.colosseum.GfxLightsImport").collect, imp, fs, archive) -- gfx: each room's own lights + fog (cacheVersion 38)
  pcall(require("src.colosseum.front.Front1Import").collect, imp, fs, archive) -- front: title / top menu art + 3D scenes (Front1Import)
  pcall(require("src.colosseum.battle.fx.Fx1Import").collect, imp, fs, archive) -- fx: every battle sequence walked as start.dol does + its banks (needs a cacheVersion bump)
  pcall(require("src.colosseum.battle.fx.Fx2Import").collect, imp, fs, archive) -- fx r2: type-2 placement words + scene joint tracks (needs a cacheVersion bump)
  pcall(require("src.colosseum.battle.fx.Fx4Import").collect, imp, fs, archive) -- fx r4: type-4 commands 1..12 (needs a cacheVersion bump)
  pcall(require("src.colosseum.battle.fx.Fx8Import").collect, imp, fs, archive) -- fx r8: sequences' end markers (needs a cacheVersion bump)
  pcall(require("src.colosseum.worldmap.WmapImport").collect, imp, fs, archive) -- wmap: world_map's picture ids, texts, description table, script (needs a cacheVersion bump)
  pcall(require("src.colosseum.video.TvImport").collect, imp, fs, archive) -- tv: the room REL's TV table + the screen set's textures (needs a cacheVersion bump)
  -- round 8 (cacheVersion 7): the name entry menu's text (its default names:
  -- the speaker names of messages, field/FieldNames)
  if not imp.namesText then
    local e = fs:find(FI.NAMES_TEXT, FI.MSG_TYPE)
    local ok, s = false, nil
    if e then ok, s = pcall(fs.read, fs, e) end
    local t = ok and require("src.colosseum.MsgTable").decode(s)
    if t and next(t) then
      imp:_write(FI.textPath(FI.NAMES_TEXT), FI.textSource(t))
      imp.namesText = true
    end
  end
  local f = imp.roomRels and imp.roomRels[archive]
  if not f then return end
  local S = require("src.colosseum.ScriptCode")
  local M = require("src.colosseum.MsgTable")
  imp.fieldRooms = imp.fieldRooms or {}
  local stats = imp.stats
  local function read(t)
    local e = fs:find(archive, t)
    if not e then return nil end
    local ok, s = pcall(fs.read, fs, e)
    return ok and s or nil
  end
  local info = { name = archive, aid = u32(fs.raw or "", 8), entries = {}, trig = {}, msg = {}, nf = 0 }
  for i, e in ipairs(f.entries or {}) do info.entries[i] = { e[1], e[2], e[3] } end
  -- the message table: text file + ids
  local msg = read(FI.MSG_TYPE)
  if msg then
    local t = M.decode(msg)
    if t then
      local n = 0
      for id in pairs(t) do info.msg[id] = true; n = n + 1 end
      if n > 0 then
        imp:_write(FI.textPath(archive), FI.textSource(t))
        f.text = FI.textPath(archive)
        stats.textTables = (stats.textTables or 0) + 1
        stats.textMessages = (stats.textMessages or 0) + n
      end
    end
  end
  -- the script: NPC talk (each row's function -> its first message)
  local scd = read(FI.SCRIPT_TYPE)
  local h = scd and S.parse(scd)
  if h then
    info.nf = h.count
    imp:_write(FI.SCRIPT_DIR .. archive .. ".scd", scd)
    f.script = FI.SCRIPT_DIR .. archive .. ".scd"
    stats.scripts = (stats.scripts or 0) + 1
    for _, n in ipairs(f.npcs or {}) do
      local sid = n.s or 0
      if math.floor(sid / 65536) == 0x0100 then
        local ok, id = pcall(S.firstMessage, scd, h, sid % 65536, info.msg)
        if ok and id then
          n.msg = id
          stats.npcTalk = (stats.npcTalk or 0) + 1
        end
      end
    end
  end
  -- trigger planes (centres), for the matching and the field's door list
  local ccd = read(FI.CCD_TYPE)
  if ccd then
    local ok, c = pcall(require("src.colosseum.field.FieldCollision").new, ccd)
    if ok and c then
      for id, t in pairs(c:triggerList()) do info.trig[id] = { q1(t.center[1]), q1(t.center[2]), q1(t.center[3]) } end
      -- round 7: the press-A planes (slot 4: FieldPress) for the matching
      info.press = {}
      for id in pairs(require("src.colosseum.field.FieldPress").boxes(c)) do info.press[id] = true end
    end
  end
  imp.fieldRooms[#imp.fieldRooms + 1] = info
end

-- rooms: the index's room records (rec.archive, rec.field)
function FI.finish(imp, rooms)
  local L = require("src.colosseum.RoomLinks")
  local rows = L.findTable(imp.commonRel)
  pcall(FI.commonText, imp, imp.commonRel) -- round 6
  -- round 9: the game's fonts (common_rel) + the menu textures' index (UiAssets)
  pcall(require("src.colosseum.UiAssets").finish, imp, imp.commonRel)
  -- round 10: the P*DA gadget (MenuGadget -> colosseum_gadget.lua)
  pcall(require("src.colosseum.MenuGadget").finish, imp)
  -- round 11 (cacheVersion 10): the game's menu windows, elements, animations (UiLayout;
  -- before UiSprites.finish, which drops the texture names)
  pcall(function() require("src.colosseum.UiLayout").finish(imp, imp.disc and imp.disc:readDol()) end)
  -- round 10: the game's sprite table (start.dol): the menu pieces' rectangles (UiSprites)
  pcall(function() require("src.colosseum.UiSprites").finish(imp, imp.disc and imp.disc:readDol()) end)
  -- round 7: items (the DOL's item table) and the marts (pocket_menu's REL)
  pcall(function()
    local dol = imp.disc and imp.disc:readDol()
    require("src.colosseum.ColosseumItems").write(imp, dol, imp.pocketRel)
  end)
  imp.pocketRel = nil
  -- round 9: the new game's party (DOL code) + the species table (ColosseumParty)
  pcall(function()
    local dol = imp.disc and imp.disc:readDol()
    require("src.colosseum.ColosseumParty").write(imp, dol, imp.commonRel)
  end)
  -- round 11 (cacheVersion 10): the move table (common_rel) + the gifts (native 217's
  -- functions in the DOL) - battle groundwork (ColosseumBattleData)
  pcall(function()
    local dol = imp.disc and imp.disc:readDol()
    require("src.colosseum.ColosseumBattleData").write(imp, dol, imp.commonRel)
  end)
  -- round 12 (cacheVersion 11): common_rel's tables through the prolog's globals
  -- (ColosseumTables: sound sets, trainers + POKeMON, battles, scenes)
  pcall(function() require("src.colosseum.ColosseumTables").write(imp, imp.commonRel) end)
  -- round 14 (cacheVersion 13): the MusyX banks + the game's sound table (SoundImport)
  pcall(function() require("src.colosseum.SoundImport").write(imp, imp.commonRel) end)
  -- round 15 (cacheVersion 14): the song rows -> the BGM file table (SongImport)
  pcall(function() require("src.colosseum.SongImport").write(imp, imp.commonRel) end)
  -- round 15 (cacheVersion 14): types / abilities / natures / growth for the summary (SummaryImport)
  pcall(function() require("src.colosseum.SummaryImport").write(imp, imp.disc and imp.disc:readDol(), imp.commonRel) end)
  -- round 17 (cacheVersion 16): species -> .pkx model, the summary viewer's zoom / camera / light (PkxImport)
  pcall(function() require("src.colosseum.PkxImport").write(imp, imp.disc and imp.disc:readDol()) end)
  -- round 17 (cacheVersion 16): the coupon rank icons, the bag's tab table (Ui17Import)
  pcall(function() require("src.colosseum.Ui17Import").write(imp, imp.disc and imp.disc:readDol()) end)
  -- round 18 (cacheVersion 17): battles, battle fields -> stages, trainer models, the type chart (BattleImport)
  pcall(function() require("src.colosseum.BattleImport").write(imp, imp.disc and imp.disc:readDol()) end)
  -- round 19 (cacheVersion 18): faces, level-up moves, Shadow POKeMON (Battle19Import)
  pcall(function() require("src.colosseum.Battle19Import").write(imp) end)
  -- round 20 (cacheVersion 19): trainer POKeMON IVs / EVs / items, heart gauges + tables, Shadow moves (Battle20Import)
  pcall(function() require("src.colosseum.Battle20Import").write(imp) end)
  -- round 22 (cacheVersion 21): the Shadow table's met / snagged flags (Shadow22Import)
  pcall(function() require("src.colosseum.Shadow22Import").write(imp) end)
  pcall(function() require("src.colosseum.BattleWin77Import").write(imp) end) -- story77: the battle-win flag table (cache 76)
  -- round 23 (cacheVersion 22): the door table (Door23Import), the battle styles (Battle23Import)
  pcall(function() require("src.colosseum.Door23Import").write(imp) end)
  pcall(function() require("src.colosseum.field.FlagArea62").write(imp) end) -- story62: the flag table's temporary areas 1 / 2 + the battle floors (field/FlagArea62)
  pcall(function() require("src.colosseum.Battle23Import").write(imp) end)
  -- round 24 (cacheVersion 24): the trainer AI's profiles + condition points (Ai24Import)
  pcall(function() require("src.colosseum.Ai24Import").write(imp) end)
  -- round 25 (cacheVersion 25): treasure boxes + the prize money tables (Box25Import)
  pcall(function() require("src.colosseum.Box25Import").write(imp) end)
  -- round 26 (cacheVersion 26): the game's item number -> row array + hold effects (Items26Import)
  pcall(function() require("src.colosseum.Items26Import").write(imp, imp.disc and imp.disc:readDol()) end)
  -- round 27 (cacheVersion 27): the P*DA e-mails + the world map places (Mail27Import)
  pcall(function() require("src.colosseum.Mail27Import").write(imp) end)
  -- round 28 (cacheVersion 28): the P*DA's alert tones (Mail28Import: start.dol's tone getter)
  pcall(function() require("src.colosseum.Mail28Import").write(imp, imp.disc and imp.disc:readDol()) end)
  -- round 29 (cacheVersion 29): the e-mails' pictures, the relic scene's messages (Round29Import)
  pcall(function() require("src.colosseum.Round29Import").write(imp) end)
  -- round 30 (cacheVersion 30): the species' evolutions, the battle kinds' evolution byte (Round30Import)
  pcall(function() require("src.colosseum.Round30Import").write(imp) end)
  -- round 32 (cacheVersion 31): the .wzx sequences (Wzx32Import)
  pcall(function() require("src.colosseum.Wzx32Import").write(imp) end)
  -- round 33 (cacheVersion 32): the move -> sequence table + particle textures (Wzx33Import)
  pcall(function() require("src.colosseum.Wzx33Import").write(imp) end)
  pcall(function() require("src.colosseum.HoOh78Import").write(imp) end) -- story78: colosseum_hooh78.lua
  -- round 34 (cacheVersion 33): the event rooms (Ev34Import)
  pcall(function() require("src.colosseum.Ev34Import").write(imp) end)
  -- round 35 (cacheVersion 35): the particle parts (Ps35Import)
  pcall(function() require("src.colosseum.Ps35Import").write(imp) end)
  pcall(function() require("src.colosseum.Robj35Import").write(imp) end)
  -- round 36 (cacheVersion 36): the battle camera (Cam36Import)
  pcall(function() require("src.colosseum.Cam36Import").write(imp) end)
  pcall(function() require("src.colosseum.Robj36Import").write(imp) end)
  pcall(function() require("src.colosseum.Lab37Import").write(imp) end) -- round 37 (cacheVersion 37): the lab's DNA samples + lock grid
  pcall(function() require("src.colosseum.GfxLightsImport").write(imp) end) -- gfx: the rooms' lights + fog (cacheVersion 38)
  pcall(function() require("src.colosseum.online.ColoImport4").write(imp) end) -- online: class names, Battle Mode + trade text, trade scene (cacheVersion 40)
  pcall(function() require("src.colosseum.online.ColoImport10").write(imp, imp.disc and imp.disc:readDol()) end) -- online r10: Battle Mode colosseum -> field + names from code (no bump: older caches fall back)
  pcall(function() require("src.colosseum.Round41Import").write(imp) end) -- round 41 (cacheVersion 41): gender ratios + the trade scene's particle bank (for online)
  pcall(function() require("src.colosseum.plus.PlusImport").write(imp) end) -- plus: species catch rates for COLOSSEUM+ wild catching (written at the next import)
  pcall(function() require("src.colosseum.plus.daycare.EggImport").write(imp, imp.disc and imp.disc:readDol()) end) -- dex2: egg groups / cycles / egg + TM moves for the + Day-Care (needs a cacheVersion bump; older caches: section 6's fallback)
  pcall(function() require("src.colosseum.front.Front1Import").write(imp) end) -- front: movies, cue / help tables (needs a cacheVersion bump; older caches skip the front end)
  pcall(function() require("src.colosseum.battle.fx.Fx1Import").write(imp) end) -- fx: the battle sequences' index (older caches keep round 33/35's move effects)
  pcall(function() require("src.colosseum.battle.fx.Fx2Import").write(imp) end) -- fx r2: colosseum_fx2.lua (older caches: round 1's placement)
  pcall(function() require("src.colosseum.battle.fx.Fx4Import").write(imp) end) -- fx r4: colosseum_fx4.lua (older caches: no kind 1..12 commands)
  pcall(function() require("src.colosseum.battle.fx.Fx7Import").write(imp) end) -- fx r7: colosseum_fx7.lua battle transitions (needs a cacheVersion bump; older caches: every battle uses the swirl row)
  pcall(function() require("src.colosseum.battle.fx.Fx8Import").write(imp) end) -- fx r8: colosseum_fx8.lua species' own sequences + end markers (needs a cacheVersion bump; older caches: the move's own rows, waits to the last key)
  pcall(function() require("src.colosseum.battle.fx.Side11Import").write(imp) end) -- fx r11: colosseum_side11.lua each battle's mode row (needs a cacheVersion bump; older caches: flag 1 for every battle)
  pcall(function() require("src.colosseum.battle.fx.Ptcl12Import").write(imp) end) -- fx r12: colosseum_ptcl12.lua the POKeMON models' own particles (needs a cacheVersion bump; older caches: none drawn)
  pcall(function() require("src.colosseum.worldmap.WmapImport").write(imp, imp.disc and imp.disc:readDol()) end) -- wmap: colosseum_wmap1.lua (older caches: the map without pictures / texts)
  pcall(function() require("src.colosseum.video.TvImport").write(imp) end) -- tv: colosseum_tv1.lua (older caches: screens keep their placeholder)
  pcall(function() require("src.colosseum.Round45Import").write(imp) end) -- round 45 (cacheVersion 51): staffroll movie, scent rows, CALL chances, Hyper Mode sequences
  pcall(function() require("src.colosseum.Round46Import").write(imp) end) -- round 46 (cacheVersion 55): the relic floor's camera + purification sequences
  pcall(function() require("src.colosseum.Round48Import").write(imp) end) -- round 48 (cacheVersion 59): the colosseum challenges' round names / fly-overs / crowd / battle music
  pcall(function() require("src.colosseum.Round49Import").write(imp) end) -- round 49 (cacheVersion 62): the trainers' entrance sequences, intro_zako, class songs
  pcall(function() require("src.colosseum.Round51Import").write(imp) end) -- r51 (cacheVersion 69): characters' head joint + turn limits, the moves' King's Rock byte
  pcall(function() require("src.colosseum.Shiny1Import").write(imp) end) -- shiny: colosseum_shiny1.lua (shiny models / recolours / sparkle; older caches: no model recolour)
  -- round 8: the event cameras, one file
  if imp.cameras then
    local EC = require("src.colosseum.EventCamera")
    imp:_write(EC.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(imp.cameras) .. "\n")
    imp.cameras = nil
  end
  local list = imp.fieldRooms or {}
  table.sort(list, function(a, b) return a.name < b.name end)
  local map = L.match(rows, list)
  -- round 21 (cacheVersion 20): the floor table names every room id exactly (Floor21)
  pcall(function()
    local F21 = require("src.colosseum.Floor21")
    local doc = F21.write(imp, list)
    local changed
    map, changed = F21.remap(doc, map)
    imp.stats.roomIdsFromFloors = changed
  end)
  local links = L.links(rows, map)
  local ridOf = {}
  local matched = 0
  for rid, name in pairs(map) do ridOf[name] = rid; matched = matched + 1 end
  local warps = 0
  for _, rec in ipairs(rooms) do
    local f = rec.field
    if f then
      f.rid = ridOf[rec.archive]
      f.links = links[rec.archive]
      for _, k in ipairs(f.links or {}) do if k.k == "warp" and k.to then warps = warps + 1 end end
    end
  end
  imp.stats.interactionRows = #rows
  imp.stats.roomIdsMatched = matched
  imp.stats.roomIdsFilled = L.filled or 0 -- round 8: of those, by archive order (RoomLinks.fillRuns)
  imp.stats.warpLinks = warps
  imp.fieldRooms = nil
end

return FI
