-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON COLOSSEUM (GameCube) -- the game module, round 1 (foundation).
--
-- engine = "colosseum" in GameVersion (not "pokemon": no Game.lua, no
-- Pokemon cache mount; not "zelda": not a GBA canvas). Shaped like the Zelda
-- modules (docs/zelda/CONTRACT.md) so the launcher can later route it the
-- same way: detect / extract / isReady / newGame. Until the importer and the
-- runtime exist, `extract` refuses with a clear message and GameVersion keeps
-- `importable = false` -- docs/colosseum/PLAN.md has the road there.
--
-- Cheap to require: no love.graphics, no disc access at require time.

local M = {}

M.id = "colosseum"
-- the cache format (ColosseumImport / CmdlFormat / TexCodec); bumping it
-- re-imports. 1 = round 2: .cmdl models, DXT1/RGBA textures, lazy index.
-- 2 = round 3: skeleton + skin stream in .cmdl (v2), .canm animations,
-- trainers' .pkx in their own index list.
-- 3 = round 4: room field data (REL placements) + the character table in
-- the index (field mode).
-- 4 = round 5: room links (common_rel's interaction table matched to the
-- rooms: field.links / field.rid), NPC talk ids (npc.msg) and each room's
-- text (data/generated/colosseum_text/<room>.lua; FieldImport).
-- 5 = round 6: each room's script (data/generated/colosseum_scripts/<room>.scd,
-- run by ScriptVM in the field) and the lift links' target lift.
-- 6 = round 7: items + marts (ColosseumItems).
-- 7 = round 8: room props (RoomProps: doors as small skinned models, the
-- static room without them) and the name entry menu's text (names).
-- 8 = round 9: the game's menu textures + fonts (UiAssets -> colosseum_ui).
-- 9 = round 10: the P*DA gadget skinned with its clip + camera (MenuGadget
-- -> colosseum_gadget.lua) and the item icons (UiIcons).
-- 10 = round 11: the game's menu windows / elements / animations from the
-- main executable (UiLayout -> colosseum_layout.lua).
-- 11 = round 12: common_rel's tables by the DOL's globals (ColosseumTables:
-- sound sets, trainers + their POKeMON, battles, scenes -> colosseum_tables.lua).
-- 12 = round 13: menu_037 (the PC box's art, pcbox_poke_box) among the menu
-- textures; message control codes 0x38 / 0x53 read with their argument byte.
-- 13 = round 14: sound (SoundImport -> colosseum_sound.lua + one .bnk per
-- MusyX bank, the songs kept for the sequencer).
-- 14 = round 15: the song rows (SongImport -> colosseum_music.lua: game id ->
-- the bgm_archive file + MusyX song id) for the music sequencer; the summary's
-- types / abilities / natures / growth (SummaryImport -> colosseum_summary.lua).
-- 15 = round 16: the MusyX runtime's laws in colosseum_music.lua (law: the
-- volume / pan tables and the MIDI-to-time table, MusyXLaw.read on start.dol).
-- 16 = round 17: the POKeMON models' table (PkxImport -> colosseum_pkx.lua: species ->
-- .pkx archive, size class + idle motion per model, the summary viewer's zoom / camera / light).
-- 17 = round 18: battles (BattleImport -> colosseum_battle18.lua: battle rows, battle fields ->
-- the "_bf" stages, trainer battle models, the type chart; fight_common's battle text) and every
-- .pkx motion's animations + timing (PkxImport mot).
-- 18 = round 19: the HP boxes' faces (poke_face), level-up moves, Shadow POKeMON ids + the
-- Shadow table (Battle19Import -> colosseum_battle19.lua, colosseum_faces/).
-- 19 = round 20: trainer POKeMON IVs / EVs / items, the heart gauge points, the heart tables
-- (actions, natures, pairs), the Shadow move rows (Battle20Import -> colosseum_battle20.lua).
-- 20 = round 21: the floor table (exact room ids, each room's Sound / Modify / Pre / Main /
-- Post script functions), the new game's floor + bag (Floor21 -> colosseum_floor21.lua).
-- 21 = round 22: entry points that only a room REL's prolog stores (RoomRel22: the Outskirt
-- Stand outside + shop, the Pyrite Colosseum's second lobby).
-- 22 = round 23: the door table (Door23Import: each door's collision object, open flag, needed
-- flag), the battle styles + each battle's style (Battle23Import: singles / doubles).
-- 23 = round 23: room / common function links keep their four parameters (RoomLinks: the
-- function's locals 1-4, e.g. a door id).
-- 24 = round 24: the trainer AI's tables (Ai24Import: AI profiles, the AI conditions' points,
-- each trainer row's profile index).
-- 25 = round 25: treasure boxes, trainer class pay, battle kinds, each battle's kind and each
-- trainer's class (Box25Import: the boxes' floor-load objects, the prize money).
-- 26 = round 26: the game's item number -> row array, hold effects, the AI's item kinds
-- (Items26Import: start.dol's item getter, its effect rows, 0x802126C4).
-- 27 = round 27: the P*DA e-mails and the world map's places (Mail27Import: the "mail" and
-- "worldmap_menu_rel" modules' prolog tables).
-- 28 = round 28: the P*DA's alert tones (Mail28Import: start.dol's tone getter).
-- 29 = round 29: the e-mails' pictures (Mail29Import: the archives the mail rows name) and the
-- relic scene's messages (Round29Import: <room>_rl archives' text).
-- 30 = round 30: the species' evolution entries and the battle kinds' evolution byte
-- (Round30Import: common_rel's species and kind tables by their DOL slots).
-- 31 = round 32: the .wzx sequences' scene models + key times (Wzx32Import, WzxFormat).
-- 32 = round 33: the move -> sequence table and the moves' particle banks' textures (Wzx33Import).
-- 33 = round 34: the event rooms' scripts, model sets with clips, cameras, light lengths (Ev34Import).
-- 34 = round 34: the world map journey (move_demo's model sets, the journey table: Ev34Import).
-- 35 = round 35: the GPT1 banks' particle parts (moves' banks, the bike effect: Ps35Import).
-- 36 = round 36: the battle camera's sequence heads + camera animations, motion rows, constants (Cam36Import); every model's RObjs (Robj36Import).
-- 37 = round 37: the lab's DNA samples -> POKeMON and the DNA lock's grid, read from start.dol's code (Lab37Import).
-- 38 = graphics round 2: each room's own light sets (ambient / infinite / point / spot) and fog (GfxLightsImport). -- gfx
-- 39 = round 39: the envelope model matrix baked into skinned vertices (Skin39: 0x80197A64, RAIKOU / ENTEI / LUGIA ...); also picks up graphics round 3's light-set clips (GfxLightsImport).
-- 40 = online round 4: trainer class names, the Battle Mode + trade menu text, the trade scene, national dex numbers (online/ColoImport4). -- online
-- 41 = round 41: for the online agent, the species' gender ratio and the trade scene's particle bank poke_exchange_gpt (Round41Import).
-- 42 = the models audit: HSD parent-scale rest worlds (models/HsdScl), the .cmdl joint's IK hint length (models/HsdEffector, CmdlFormat +44) (on top of round 41's 41). -- models
-- 43 = models round 2: material animation (.cman next to the .canm: models/MatAnimImport; blinks, face swaps, scrolling textures; their TIMG pictures). -- models
-- 46 = colosseum round 44: the character table's walk / run strides (+0x10 / +0x14) kept as characters[id].stride (field/Path44).
-- 47 = front end round 1: title / menu art, logo_demo / menu_bg00 scenes, THP movies, DOL tables (front/Front1Import). -- front
-- 48 = models round 5: bump maps never the colour map, the blend / replace diffuse rule (HsdScene, MatAnimImport, TevImport), door rows' bytes +5 / +6 / +8 (Door23Import, native 97). -- models
-- 49 = the round-44 bump covering move fx round 1 (Fx1Import), models round 5 and world map round 1 (WmapImport: colosseum_wmap1). -- wmap
-- 50 = front end round 2: menu sprite rows pair with the texture word after the rectangle (UiSprites.texAfter, colosseum_layout / colosseum_sprites, colosseum_front1 v2). -- front
-- 51 = colosseum round 45: Round45Import (staffroll movie, scent rows, CALL chances per heart level, Hyper Mode sequence archives).
-- 52 = colosseum round 45 (second bump): Round45Import v2 adds the credits floor (the floor row whose native Pre opens movie/staffroll.thp) and its song.
-- 53 = one final bump at the end of colosseum round 45: MODELS follow-up (per-material base-map ALPHAMAP in HsdScene / CmdlFormat, door rows +5/+6/+8) and every import change landed by then.
-- 55 = colosseum round 46: Round46Import (the relic floor's camera, the purification sequence lists).
M.cacheVersion = 80 -- matanim1 (79 -> 80, user-approved 2026-12-26): models/MatAnimSplit1 (HsdScene meshFor: MObjs whose material animations differ get their own parts, numbered after the old ones) + gcsave3's colosseum_story3.lua (GcStory); gc/matanim1/shared_cache80 -- c79:rec.cam100 (the room DAT's entry camera, field/Cam99.importRoom) + XD-CACHE-31's models/Instance12 copy joints and guard (79); gfx: bumped from 37 for the room lights (38); r39: Skin39; online r4: ColoImport4 (40); r41: Round41Import; models audit (42); models round 2: MatAnimImport (43); colosseum r43 for models rounds 3 + 4 (HsdIK .cik, PEDesc, TevImport .ctev, BigSetImport) (45; 44 was this round's first bump); colosseum r44: character strides (46); front end round 1: Front1Import + move fx round 1: Fx1Import (47); models round 5 (48); world map round 1 + one re-import for all (49); front end round 2 (50); colosseum r45: Round45Import (51), + the credits floor (52); final round-45 bump for MODELS follow-up + landed imports (53); coordinator: fx round 2 Fx2Import + gfx round 11 layers (54); colosseum r46: Round46Import, the relic scene (55); coordinator: front round 3 Front1Import v4 DOL textures (56); colosseum r47 final bump for front rounds 4 + 5 (Front1Import v5 / v6) and fx rounds 4 + 5 (Fx4Import v1 / v2) (57); colosseum r48 for front round 6 (Front1Import v7) (58), + Round48Import the colosseum challenges' presentation (59); final round-48 bump for models round 10 (BumpTObj10: HsdScene meshFor + TevImport + MatAnimImport) (60); coordinator: models r10/r10b BumpTObj10 + GX_VA_NBT normals (61); colosseum r49 final bump for fx round 7 (Fx7Import battle transitions) + Round49Import (trainer entrance sequences, intro_zako, class songs, EV yields) (62); colosseum r49 for front round 7 (Front1Import v9: winAnim7 sprite loops, cursor offsets, Battle Mode bar table) (63); coordinator: fx r8 Fx8Import (64); coordinator: models r11 envelope weight rule (65); colosseum r50 for dex round 2 (EggImport: egg groups / cycles / egg + TM moves) (66); colosseum r50 final: MsgTable text colour code 0x08 takes 4 argument bytes (the gender signs) (67); coordinator: models r12 JOBJ_INSTANCE copies (68); colosseum r51: Round51Import (characters' head joint + turn limits, the moves' King's Rock byte) (69); colosseum r52 for models round 13 (skinned instance copies: Instance12 M.SKINNED, HsdScene "-- models r13") (70); colosseum r54 final bump for front rounds 9 / 10 (Front1Import v10 / v11: Battle Mode element animations, rule bytes, the VS card) + fx round 11 (Side11Import: each battle's mode row) (71); colosseum r59 for fx round 12 (Ptcl12Import: the POKeMON models' own particle banks + clip particle tracks) (72); colosseum r60 for models round 14 (ZMode14: the per-material z mode encoded at import, HsdScene / CmdlFormat material flags from bit 14) (73); colosseum r62 for models round 15 (Door23Import: door rows' open-flag area `farea`, models/DoorArea15) + story r62 FlagArea62 (colosseum_flagarea62.lua: the flag table's temporary areas 1 / 2, the battle floors) (74); colosseum r74: RoomRel character tables with trailing bytes (Agate M3_out's 12 villagers) (75); colosseum r77: BattleWin77Import (the battle-win flag table) + RoomRel box tables with trailing bytes (76); polishC2: HSD path animation (models/PathAnimC: the door sets moved along a spline - D1_out, D1_labo, M1_stadium) (77); colosseum r78: BattleWin77Import v2 (rows by index: the speaker name, field/Speaker78) + HoOh78Import (the gift scene camera, sequence 161) + CardE78Import (carde_menu text card_e) (78)

-- The disc parts, for tools, harnesses and the future importer.
M.DiscImage = function() return require("src.colosseum.DiscImage") end
M.GcDisc = function() return require("src.colosseum.GcDisc") end

-- header: the first bytes of a disc image or a CISO (>= 0x8000 for a CISO,
-- >= 0x20 for a plain disc). True when it is Pokemon Colosseum (any region).
function M.detect(header)
  local DiscImage = require("src.colosseum.DiscImage")
  local kind = DiscImage.sniff(header)
  local id
  if kind == "iso" then id = header:sub(1, 4)
  elseif kind == "ciso" and #header >= 0x8000 + 4 then id = header:sub(0x8001, 0x8004) end
  return id ~= nil and id:sub(1, 3) == "GC6", id
end

-- Open a disc by path: returns disc (GcDisc), identity (quick), or nil, why.
function M.open(path)
  local DiscImage = require("src.colosseum.DiscImage")
  local GcDisc = require("src.colosseum.GcDisc")
  local img, err = DiscImage.openPath(path)
  if not img then return nil, err end
  local disc, derr = GcDisc.open(img)
  if not disc then img:close(); return nil, derr end
  return disc, require("src.colosseum.DiscIdentity").quick(disc)
end

-- The cache is complete when the importer's index and its stamp (written
-- last) are there, carry this cacheVersion and say every archive was read.
-- cache: a ColosseumCache (read/exists/loadLua). Returns ok, why.
function M.isReady(cache)
  if not cache then return false, "no cache" end
  local Import = require("src.colosseum.ColosseumImport")
  if not cache:exists(Import.INDEX) then return false, "the Colosseum cache has no index" end
  local index, err = cache:loadLua(Import.DONE)
  if type(index) ~= "table" then return false, "the Colosseum import did not finish: " .. tostring(err) end
  if index.cacheVersion ~= M.cacheVersion then
    return false, ("the Colosseum cache is format %s, this build reads %d"):format(tostring(index.cacheVersion), M.cacheVersion)
  end
  if not index.complete then return false, "the Colosseum import did not finish" end
  return true
end

-- Import outside the launcher (tools, tests): discPath, a cache accessor
-- with write(rel, data), progress(frac, label). The launcher runs
-- ColosseumImport through the import worker instead (same code).
function M.extract(discPath, cache, progress, ctx)
  local Import = require("src.colosseum.ColosseumImport")
  local imp = Import.new(nil, (ctx and ctx.version) or M.id, { colosseum = true, discPath = discPath,
    options = ctx and ctx.options },
    function(i, n, stage) if progress then progress(i / math.max(1, n), stage) end end)
  if cache and cache.write then
    imp.writer = function(rel, data)
      local ok, err = cache:write(rel, data)
      if not ok then error("could not write " .. rel .. ": " .. tostring(err), 0) end
      return true
    end
  end
  imp:run()
  return imp.indexDoc
end

-- The runtime: round 2 is a viewer (room list + model viewer from the
-- cache), not the game. opts = { version, cache, host }.
-- Round 4: Play opens the FIELD (walk a room as Wes; field/FieldApp), the
-- viewer one button away; opts.screen = "viewer" opens the viewer first.
function M.newGame(opts)
  pcall(function() require("src.colosseum.render.CmdlMesh").ADD_ONE39 = nil end) -- xd39s: XD's GX add-ONE rule (CmdlMesh:draw) stays XD-only
  pcall(function() require("src.colosseum.render.CmdlMesh").partRule40 = nil end) -- xd40b5: XD's material rule (Xd40Bfx.armourPart) never reaches Colosseum's models
  return require("src.colosseum.field.FieldApp").new(opts)
end

return M
