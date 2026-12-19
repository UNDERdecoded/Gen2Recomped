-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 6 (user 2026-12-18): the Annex line rides THE UNDER'S OWN UFO SAUCER with a new route disk, the
-- A-DISK, the way the story rides it with the F-/R-/L-/D-/U-DISK (round 1 of DISC HUNT had a second freight platform).
--
-- HOW THE DISC'S UFO WORKS (M4_out, played and logged in polish6's UFOPROBE; FORMATS "THE UFO'S STATIONS"):
--   * the DISK READER is the street-level console at the plaza's west alcove: press-A plane 0 (x -51..-43, z -107); its
--     method-4 row (fn 33) registers the five disk items (native 17); a disk used there from the bag sets script global
--     g5 = 1..5 (the F-DISK = 1);
--   * the SAUCER is the room's character row 16 (20 clips: 1 = the hover loop at the centre station, 2 + 3 = the F-DISK
--     flight and docking, ...); global g6 = the station it stands at (0 = the centre);
--   * walking into the centre station (trigger plane 11, the saucer's deck at -15, 25, -197; fn 26) with a disk in the
--     reader and g6 = 0 rides: native 70 puts Wes (and Rui) on row 16's JOINT 1 at (0, 0, 0), the effect 0x49d plays,
--     the saucer's clips carry them (models/Ride9).
-- THE A-DISK: the old ANNEX DISK row (+ item 0x7E60, LegendKeys' key pattern - owned = dh1.key, so every save that had
-- the ANNEX DISK has the A-DISK; flag dh1.adisk marks the rename once). Used from the bag at that same reader, it goes in
-- (g5 cleared - one disk in the reader - and the + var dh1.disk = 1); walking into the centre station then runs the
-- quest's own station trigger (dh1.board_under): the SAME saucer (row 16, its own actor, plus/dischunt/DiscSets `own`)
-- lifts off with Wes on joint 1, flies out of the Under and lands at the GLASS ANNEX (a copy of the row-16 saucer there,
-- DiscSets `row`); the way back lands it at its centre station again. A vanilla disk used at the reader takes the A-DISK
-- out (dh1.disk = 0) and the disc's own ride runs unchanged. The + var dh1.home mirrors g6 = 0 (the saucer is home).
-- Original code; the reader, the saucer, its clips and sounds are the player's disc data, used at run time.

local M = {}
M.ROOM = "M4_out"
M.READER_PLANE = 0      -- press-A plane id of the disk reader
M.SAUCER_ROW = 16
M.G_DISK, M.G_STATION = 5, 6
M.DISKS = { [503] = true, [504] = true, [505] = true, [506] = true, [507] = true } -- F / R / L / D / U-DISK
M.ITEM_KEY = "annex_disk"   -- the + key (its row 0x7E60, its name "A-DISK")
M.INSERT_SOUND = 0x28
M.stats = { inserted = 0, swapped = 0, migrated = 0, installed = 0 }

local function session()
  local ok, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  return ok and Boot.active or nil
end

-- the + row of the A-DISK (LegendKeys installs it from dh1's legendKey)
function M.itemRow()
  local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  local r = okP and PI.BY_KEY and PI.BY_KEY[M.ITEM_KEY]
  return r and r.id or 0x7E60
end

-- pure: is a press-A plane id list the reader's?
function M.atReader(ids)
  for _, id in ipairs(ids or {}) do if id == M.READER_PLANE then return true end end
  return false
end

function M.nearReader(f)
  local p = f and f.player
  if not (p and f.coll and f.rec and f.rec.name == M.ROOM) then return false end
  local ok, ids = pcall(require("src.colosseum.field.FieldPress").near, f.coll, p.x, p.y, p.z, (p.radius or 4) + 8, p.height)
  return ok and M.atReader(ids) or false
end

local function globals(f)
  local vm = f and f.scripts and f.scripts.vm
  return vm and vm.globals or nil
end

-- the bag: the A-DISK at the reader goes in; a vanilla disk at the reader takes it out (then the disc's own use runs)
function M.installBag()
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okB and type(B) == "table") or B._diskUfo then return false end
  B._diskUfo = true
  local use = B.use
  B.use = function(self, id)
    local s = session()
    local f = self.f
    if s and f and f.rec and f.rec.name == M.ROOM and M.nearReader(f) then
      if id == M.itemRow() then
        local g = globals(f)
        if g then g[M.G_DISK] = 0 end -- one disk in the reader: a story disk that was in it is out
        s.store:setVar("dh1.disk", 1)
        M.stats.inserted = M.stats.inserted + 1
        self:close()
        pcall(function() require("src.colosseum.ColosseumAudio").play(M.INSERT_SOUND, f.cache) end)
        pcall(s.runner.start, s.runner, "dh1.insert_disk", { interactive = true })
        return true
      elseif M.DISKS[id] then
        if (s.store:var("dh1.disk") or 0) ~= 0 then s.store:setVar("dh1.disk", 0); M.stats.swapped = M.stats.swapped + 1 end
      end
    end
    return use(self, id)
  end
  M.stats.installed = M.stats.installed + 1
  return true
end

-- once per store: the ANNEX DISK of an older save IS the A-DISK (same row / flag); a ride var left set by a save made
-- mid-flight is cleared (no ride runs at load)
function M.migrate(store)
  if not store then return 0 end
  local n = 0
  local okK, key = pcall(store.flag, store, "dh1.key")
  local okA, done = pcall(store.flag, store, "dh1.adisk")
  if okK and key and okA and not done then store:setFlag("dh1.adisk", true); n = n + 1 end
  local okV, v = pcall(store.var, store, "dh1.ufo")
  if okV and v ~= nil and v ~= 0 then store:setVar("dh1.ufo", 0); n = n + 1 end
  M.stats.migrated = M.stats.migrated + n
  return n
end

-- per frame (from DiscSets.tick): install, migrate, mirror the saucer's station into dh1.home
function M.tick(session_, f, dt)
  if M.OFF then return end
  M.installBag()
  local s = session_ or session()
  local store = s and s.store
  if store and M._store ~= store then M._store = store; pcall(M.migrate, store) end
  if store and f and f.rec and f.rec.name == M.ROOM then
    local g = globals(f)
    local home = g and ((g[M.G_STATION] or 0) == 0) and 1 or 0
    if store:var("dh1.home") ~= home then store:setVar("dh1.home", home) end
    -- a story disk went in some other way (the disc's own reader script): the A-DISK is out
    if g and (g[M.G_DISK] or 0) ~= 0 and (store:var("dh1.disk") or 0) ~= 0 then store:setVar("dh1.disk", 0) end
  end
end

function M.hudLine()
  local s = M.stats
  return ("diskufo inserted %d swapped %d migrated %d"):format(s.inserted, s.swapped, s.migrated)
end

return M
