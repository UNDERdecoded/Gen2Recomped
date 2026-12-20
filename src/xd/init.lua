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
M.cacheVersion = 19 -- xd18 (18 -> 19: the type-4 commands in Cmd4's doc, the camera shakes, 15 more sequences walk); xd17 (17 -> 18: the battle sequences + their tables, XD motion rows, particles); xd16 (16 -> 17: the opening rig baked); xd15 (15 -> 16: scene cameras, the opening floor's room record); xd14 (14 -> 15: the battle runner's floor, the fields' flag byte); xd13 (13 -> 14: start.dol's message tables, the heal machine); xd12 (12 -> 13: the species' growth group, gender ratio, abilities); xd11 (11 -> 12: pocket_menu / pcbox_menu / waza_menu / topmenu files); xd10 (10 -> 11: the level-up moves); xd8 (9 -> 10: the map destinations, the milestones, the battle stages, the faces); xd7 (8 -> 9: the heart tables, the Reverse Mode chances, the fonts, the DDPK +0x14 byte); xd6 (7 -> 8: the floor songs, the e-mail table); xd5 (6 -> 7: speaker names, the sound table + music streams, fight_common's 2D files); xd4 (5 -> 6: XD .pkx motion rows, the world map REL): the battles' data (decks, battles, species, moves, types, pkx motions) + the menu screens' files; xd3: clip slots idle 3 / walk 5 / run 8 (the motion names table), the setup's placements x / z fixed, the title's files; xd1: models + textures + rooms + collision + texts + scripts (raw) + characters; xd2: floors (rid, characters, entries, links, talk), the new-game start; xd2 (2): motion slots idle 10 / walk 3 / run 5 (start.dol)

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
  return require("src.xd.XdApp").new(opts)
end

return M
