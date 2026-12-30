-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: GALE OF DARKNESS -- the game module (GameVersion `module = "xd"`).
--
-- XD runs on the Genius Sonority engine Colosseum runs on, a newer revision.
-- The port reuses src/colosseum through thin adapters (docs/xd/PLAN.md):
--   XdImport   the disc -> the "xd/" cache (ColosseumImport's steps)
--   XdLauncher the launcher's disc seams (pick, recognise, marker, ready)
--   XdRuntime  Play: ColosseumRuntime with this module
--   XdApp      what Play opens: the Colosseum field / viewer on the XD cache
--   XdFormats  the formats XD changed (.pkx header, TCOD scripts, the
--              character table's rows, DeckData)
-- Nothing from the disc is in the repo: every byte comes from the player's
-- disc at import.

local M = {}

M.id = "xd"
M.cacheVersion = 42 -- xdre42 (41 -> 42, user-approved 2026-12-27): XdMew12Import ON (XD-CUTSCENES-12: data/generated/xd_mew12.lua, the MT. BATTLE MEW tutor's quiz tables), XdUiImport battle_disk (XD-POSTGAME-7: the BATTLE CD menu's GTX + 0x30 files in xd_ui4/battle_disk), BranchVis32 TYPE11 / VIS11 (XD-OPENING-27: character models' type-11 node-visibility tracks - the opening near sea's J2 fading piece in scene 7), XdTutor42Import (XD-CUTSCENES-14: data/generated/xd_tutor42.lua, the MOVE TUTOR rows from common_rel slot 0x804E87EC); xd/v42/shared_xd42. Was: xdre41 (40 -> 41, user-approved 2026-12-27): XdCnst8.CNST_IMPORT (XD-CUTSCENES-8: room / big-set props carry rec.cnst, the sets' RObj position constraints - the crane carries the player from cache data), XdBcdImport -> data/generated/xd_bcd41.lua (XD-POSTGAME-5: BATTLE CD rows + HQ LAB lesson list). Was: xdre40 (39 -> 40, user-approved 2026-12-26): BigSetImport.SHAPE13 (XD-NATIVES-13: M6_out set 12's shape-anim sheets, no dark wedge over the pier), Xd7Import.MORE_FONTS (XD-NATIVES-11: fonts 2/3/4, the money window's font 3), XdFloors floor row +0x01 -> rec.field.kind (XD-NATIVES-12); xd/v40/shared_xd40 -- gcre39 (38 -> 39, user-approved 2026-12-26): HsdScene SHAPE_REST_L1 (XD-LIGHT-1: room prop sets' shape-anim PObjs decoded at their rest shape - Gateon Port's inner-basin water M6_out set 10, M6_tower_top, ending_Scene04/05); xd/v39/shared_xd39 -- gcre38 (37 -> 38, user-approved 2026-12-26): HsdScene SHAPE_SKIP_P4 (room prop sets' shape-anim PObjs not decoded as rigid parts: M6_out set 10's blue cone, M6_tower_top, ending_Scene04/05); xd/v38/shared_xd38 -- xdv37 (36 -> 37, user-approved 2026-12-26): XdFormats ROW_EYES + ROW_MOUTH on (index character rows .eyes / .mouth for XdCut7 / XdCut8) + XdGift1Import hooked (xd_gift1.lua); xd/v37/shared_xd37 -- matanim1 (35 -> 36, user-approved 2026-12-26): models/MatAnimSplit1 (HsdScene meshFor: MObjs whose material animations differ get their own parts, numbered after the old ones) + gcsave3's xd_story3.lua (GcStory); gc/matanim1/shared_xd36 -- xdcache35(34 -> 35, user-approved 2026-12-25: xd_mirorb35.lua (XdMiror35Import, MIROR B.'s roaming table for XdPost2), xd_battle4's DarkPokemon rows .used (+0x03) / .miss (+0x15); shared_xd35) -- xdcache34 (33 -> 34, user-approved 2026-12-24: XdShinyImport + XdBoxImport ON (xd_shiny1.lua, xd_box66/), xd_battle4's moves.anim (+0x32) / battles.trans (+0x14) / trans (0x804137C0) / moveClasses (0x803FCC88), xd_r45.lua (Xd45Kyogre paths + the ROBO KYOGRE spray banks, Xd34Import); shared_xd34) -- xd33c (32 -> 33, user-approved 2026-12-23: ColosseumImport.CHARVIS15 (XD character models' BRANCH visibility - SHADOW LUGIA's eye flare, BranchVis32 KEEP_HIDDEN33) + LENS16 (zero rest-scale no-IB joints - Michael's AURA READER lens); shared_xd33) -- xd32c (31 -> 32, user-approved 2026-12-23: room prop sets' BRANCH visibility tracks (models/BranchVis32, rec.vis32) - the POKe SPOT trays' snacks, w_map markers' visited part, M6_junk_1F set 1; shared_xd32) -- xd31c (30 -> 31, user-approved 2026-12-23: Instance12 copy joints, xd_r35 spots35, code 0x07's font id; shared_xd31) -- xd30c (29 -> 30, user-approved 2026-12-23: the room camera rows whole (XdImport f.cams, Xd34Cam), XD's code-built attack / damage shot constants (Xd17Import cam36 xd40 -> Xd40Cam on), the move rows' +0x13 Shadow category `cat` (Xd40Shadow), the opening's particle banks + op_lensflare raw + the boot logos' pictures (Xd30Import) and logo movies (Xd22MovieImport), fight text code 0x09's argument byte (XdImport.MSG_ARGS30)); xd39o3 (28 -> 29, coordinator-approved: the cam_light_NN DATs' own lights on their cameras (Xd15Import: cam.lights), the opening rig's joint rotations (Xd16Import: clips[k].r), the trainer class table (XdBattleImport: classes, XD-MENUS' xd41m row)); xd38m (27 -> 28, coordinator-approved: poke_face's face249dark (Xd8Import facesDark, XD001's face), the type rows' tag part / name id, the ball parts, the moves' description ids (XdBattleImport), the species-model rows to 0x1A1 (xd28s)) -- xd35 (26 -> 27, coordinator-approved: the .pkx size classes in xd_battle4.lua's pkx.models (XdBattleImport, xd34) and the sequence camera's box factor + size-class scales in colosseum_cam36.lua evo34 (Xd34EvoCam)); xd20 (r25 story, 25 -> 26: the species' evolution entries (+0xA6) and the battle kinds' evolve byte (+0x08) in xd_r24.lua - XD evolution, Xd25Evo); xd20 (r24 story, 24 -> 25, coordinator-approved bundle: every archive's lights + fog (GFX-PBR r4: GfxLightsImport.collect unfiltered), the room character rows' typing voice (npc.voice), common_rel's typing-sound rows (xd_r24.typing) - XD-MENUS' fields; the deck rows' gender bits ride in v24's deckTail); xd20 (r24 story, 23 -> 24: the common script (common24.tcod), the prize tables, the battle rows' whiteout byte, the deck rows' +0x1E / +0x1F, the TV rooms' static sets tagged: Xd24StoryImport, coordinator-approved); xd20 (r23 map, 22 -> 23: the world map's own tables - destination rows whole, camera rows, null paths, the props' material clips, travel / vehicle rows: Xd23MapImport); xd20 (r22 menus, 21 -> 22: the kind-2 picture parts' N (Xd21MenuImport n2) + XD-STORY's EXP / EV yields in xd_r21s.lua (Xd21StoryImport), coordinator-asked); xd20 (r21 menus, 20 -> 21: start.dol's window tables + resident textures, Xd21MenuImport); xd19 (19 -> 20: the MusyX effect banks + effect rows, the cries, the door kinds); xd18 (18 -> 19: the type-4 commands in Cmd4's doc, the camera shakes, 15 more sequences walk); xd17 (17 -> 18: the battle sequences + their tables, XD motion rows, particles); xd16 (16 -> 17: the opening rig baked); xd15 (15 -> 16: scene cameras, the opening floor's room record); xd14 (14 -> 15: the battle runner's floor, the fields' flag byte); xd13 (13 -> 14: start.dol's message tables, the heal machine); xd12 (12 -> 13: the species' growth group, gender ratio, abilities); xd11 (11 -> 12: pocket_menu / pcbox_menu / waza_menu / topmenu files); xd10 (10 -> 11: the level-up moves); xd8 (9 -> 10: the map destinations, the milestones, the battle stages, the faces); xd7 (8 -> 9: the heart tables, the Reverse Mode chances, the fonts, the DDPK +0x14 byte); xd6 (7 -> 8: the floor songs, the e-mail table); xd5 (6 -> 7: speaker names, the sound table + music streams, fight_common's 2D files); xd4 (5 -> 6: XD .pkx motion rows, the world map REL): the battles' data (decks, battles, species, moves, types, pkx motions) + the menu screens' files; xd3: clip slots idle 3 / walk 5 / run 8 (the motion names table), the setup's placements x / z fixed, the title's files; xd1: models + textures + rooms + collision + texts + scripts (raw) + characters; xd2: floors (rid, characters, entries, links, talk), the new-game start; xd2 (2): motion slots idle 10 / walk 3 / run 5 (start.dol)

function M.detect(header)
  local DiscImage = require("src.colosseum.DiscImage")
  local kind = DiscImage.sniff(header)
  local id
  if kind == "iso" then id = header:sub(1, 4)
  elseif kind == "ciso" and #header >= 0x8000 + 4 then id = header:sub(0x8001, 0x8004) end
  return id ~= nil and id:sub(1, 3) == "GXX", id
end

function M.isReady(cache)
  if not cache then return false, "no cache" end
  local Import = require("src.xd.XdImport")
  if not cache:exists(Import.INDEX) then return false, "the XD cache has no index" end
  local done, err = cache:loadLua(Import.DONE)
  if type(done) ~= "table" then return false, "the XD import did not finish: " .. tostring(err) end
  if done.game ~= "xd" then return false, "the cache under xd/ is not an XD import" end
  if done.cacheVersion ~= M.cacheVersion then
    return false, ("the XD cache is format %s, this build reads %d"):format(tostring(done.cacheVersion), M.cacheVersion)
  end
  if not done.complete then return false, "the XD import did not finish" end
  return true
end

function M.extract(discPath, cache, progress, ctx)
  local Import = require("src.xd.XdImport")
  local imp = Import.new(nil, (ctx and ctx.version) or M.id, { xd = true, discPath = discPath,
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

function M.newGame(opts)
  pcall(function() require("src.colosseum.render.CmdlMesh").ADD_ONE39 = true end) -- xd39s: GX additive materials with source factor ONE add unscaled (CmdlMesh:draw; Colosseum's init clears it)
  pcall(function() require("src.colosseum.render.CmdlMesh").partRule40 = require("src.xd.Xd40Bfx").armourPart end) -- xd40b5: XD's env-only BLEND materials (the Cipher armour) on every XD model: field, cutscenes, battles
  return require("src.xd.XdApp").new(opts)
end

return M
