-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROOM SETS A SCRIPT HIDES WITH NATIVE 114 THAT HAVE NO ANIMATION (fix-core 2 round 2, user bug 2026-12-22: "the gear
-- that shows in the construction site after its stolen in pyrite shows before its stolen"). No disc data here.
--
-- FROM THE DISC'S SCRIPTS (D4_out = THE TOWER ENTRANCE UNDER CONSTRUCTION, the world map's construction lot):
--   * fn 1 (the floor's Modify, every load): native 118 (4, 0) + native 114 (0x451001, 0) - collision object 4 and
--     model set 2 (object id file 0x45 << 16 | 0x1000 | 1, the doors' rule: models/PropAnim) are taken away; then
--     only when flag 2257 is set and 1031 is not: 118 (4, 1) + 114 (0x451001, 1) - the set and its collision come back.
--   * fn 8 (the press-A plane 0): "found the GEAR for the WINDMILL!" (16734), "obtained the GEAR!" (23678), flag 1031,
--     then 118 (4, 0) + 114 (0x451001, 0): the gear is gone.
--   Set 2 is the stolen GEAR lying in the lot's junk pile (2 joints, no AnimJoints).
--   * native 114 (ref, on) shows / hides a model set's object (the game's 0x800E4014 object flag); the floor load
--     shows every set first (models/RoomAnim: 0x80113D58).
-- CAUSE (port): the importer keeps a room's sets WITHOUT AnimJoints inside the one merged static room mesh
-- (RoomProps: only animated small sets become props; BigSetImport: only animated big sets are cut out), and the
-- port's native 114 (models/RideRoom7) only finds props / ambient sets: 114 on a static set did nothing, so the
-- gear lay in the lot from the first visit (before SILVA stole it from Pyrite's windmill) and stayed after it was
-- picked up. The same rule hides S2_building_1F_2's set 7 (fn 1 / 2 / 35, with collision object 29, flag 2709);
-- S1_out's set 1 is only ever shown (114 on = 1: no visible change). Every other 114 call on the disc targets a
-- prop / ambient set (D2_rest_* set 4, D4_out_2 set 1, M2_windmill_1F set 2) or an event room (Event34).
-- FIX:
--   * IMPORT (M.importTags / M.hideLists, two anchored lines in ColosseumImport._model): the room DAT's own
--     archive script is scanned for native 114 calls whose object id names this DAT (high word = the entry's file
--     id) and a set with no AnimJoints; every joint of such a set gets that set's tag (HsdScene opts.jointTag, the
--     BigSetImport mechanism), so its parts become materials of their own in the static room, written as
--     rec.sets114 = { { set = k, hide = { room material numbers } } }. Rooms without such a call are built exactly
--     as before.
--   * FIELD (M.install, from field/FixCore1): native 114 on a set listed in rec.sets114 hides / shows those room
--     materials (CmdlMesh._maHide, the parts models/Ambient already leaves out, merged with Ambient's own list);
--     anything else goes to the previous handler. The state is per loaded room (the floor load shows every set).
-- A cache imported before this change has no rec.sets114: native 114 keeps the old behaviour until the next
-- import. RECONSTRUCTED: nothing beyond the scripts' calls (which DAT a script's object ids name: the high word,
-- checked on the three rooms above: 0x45 / 0xE2 / 0x6DE = the room DATs' file ids).

local M = {}
M.OFF = false
M.N = 114
M.SCRIPT_TYPE = 0x0E
M.stats = { tagged = 0, rooms = 0, hidden = 0, shown = 0, passed = 0 }

local floor = math.floor
local function num(v) return type(v) == "number" and v or 0 end

-- pure: the set index (1-based) an object id names, or nil (not a 0x1000 set id); fileId optional check
function M.setOf(ref, fileId)
  if type(ref) ~= "number" or ref < 0 then return nil end
  local low = ref % 0x10000
  if low < 0x1000 or low >= 0x2000 then return nil end
  if fileId and floor(ref / 0x10000) ~= fileId then return nil end
  return low - 0x1000 + 1
end

-- pure: { [set] = true } from a list of native-114 calls ({ ref, on } pairs) naming fileId
function M.setsFromCalls(calls, fileId)
  local out = {}
  for _, c in ipairs(calls or {}) do
    local k = M.setOf(c[1], fileId)
    if k then out[k] = true end
  end
  return out
end

-- the native-114 calls of a script (bytes): { { ref, on } }
function M.scriptCalls(scd)
  local S = require("src.colosseum.ScriptCode")
  local h = S.parse(scd)
  local out = {}
  if not h then return out end
  for fn = 0, h.count - 1 do
    local ok, calls = pcall(S.calls, scd, h, fn)
    for _, c in ipairs(ok and calls or {}) do
      local n = type(c.native) == "table" and c.native.value or c.native
      if n == M.N then
        local a1, a2 = c.args[1], c.args[2]
        a1 = type(a1) == "table" and a1.value or a1
        a2 = type(a2) == "table" and a2.value or a2
        if type(a1) == "number" then out[#out + 1] = { a1, a2 } end
      end
    end
  end
  return out
end

-- every JObj of a set (child +0x08 unless the JObj's flags say instance, next +0x0C), as RoomProps.countJoints walks
local function joints(dat, j, into, guard)
  guard = guard or { n = 0 }
  while j and guard.n < 4096 do
    guard.n = guard.n + 1
    into[j] = true
    local child = dat:ptr(j + 8)
    if child and floor(dat:u32(j + 4) / 0x1000) % 2 == 0 then joints(dat, child, into, guard) end
    j = dat:ptr(j + 0x0C)
  end
  return into
end

-- IMPORT: the tag function (JObj -> set index) for the static sets this room's script hides / shows, and the list
-- of those sets; nil when there are none. fs = the archive (Fsys), e = the room DAT's entry.
function M.importTags(dat, fs, e)
  if M.OFF or not (dat and fs and e and e.id and e.fileType == 0x02) then return nil end
  local calls = {}
  for _, s in ipairs(fs.entries or {}) do
    if s.fileType == M.SCRIPT_TYPE then
      local ok, scd = pcall(fs.read, fs, s)
      if ok and type(scd) == "string" then
        local okC, list = pcall(M.scriptCalls, scd)
        if okC then for _, c in ipairs(list) do calls[#calls + 1] = c end end
      end
    end
  end
  local want = M.setsFromCalls(calls, e.id)
  if not next(want) then return nil end
  local RP = require("src.colosseum.RoomProps")
  local tagOf, sets = {}, {}
  for _, s in ipairs(RP.sets(dat)) do
    if want[s.index] and s.root and #s.anims == 0 then
      local under = joints(dat, s.root, {})
      for j in pairs(under) do tagOf[j] = s.index end
      sets[#sets + 1] = s.index
      M.stats.tagged = M.stats.tagged + 1
    end
  end
  if #sets == 0 then return nil end
  table.sort(sets)
  return function(j) return tagOf[j] end, sets
end

-- IMPORT, after the room's .cmdl is built: each set's room material numbers (BigSetImport.hideLists' counting)
function M.hideLists(res, sets)
  local want, out, bySet = {}, {}, {}
  for _, k in ipairs(sets or {}) do want[k] = true end
  local n = 0
  for _, m in ipairs(res and res.meshes or {}) do
    if m.verts and #m.verts >= 12 then
      n = n + 1
      local k = m.tag
      if k and want[k] then
        local r = bySet[k]
        if not r then r = { set = k, hide = {} }; bySet[k] = r; out[#out + 1] = r end
        r.hide[#r.hide + 1] = n
      end
    end
  end
  table.sort(out, function(a, b) return a.set < b.set end)
  if #out == 0 then return nil end
  M.stats.rooms = M.stats.rooms + 1
  return out
end

-- FIELD ----------------------------------------------------------------------------------------------------------
local function entry(rec, k)
  for _, r in ipairs(type(rec) == "table" and type(rec.sets114) == "table" and rec.sets114 or {}) do
    if r.set == k then return r end
  end
  return nil
end

-- the room mesh's state: base = models/Ambient's hide list (the table it put on the mesh), hidden = { [set] = true }
local function state(f)
  local room = f and f.room
  if not room then return nil end
  local st = rawget(room, "_sh114")
  if not st or st.rec ~= f.rec then
    st = { rec = f.rec, hidden = {}, base = room._maHide }
    rawset(room, "_sh114", st)
  end
  return st
end

-- pure: the merged hide list (base materials + every hidden set's), nil when empty
function M.merge(base, rec, hidden)
  local out, any = {}, false
  for k, v in pairs(base or {}) do if v then out[k] = true; any = true end end
  for k, on in pairs(hidden or {}) do
    local r = on and entry(rec, k)
    for _, n in ipairs(r and r.hide or {}) do out[n] = true; any = true end
  end
  return any and out or nil
end

-- hide (true) / show (false) static set k of the loaded room; false when the room has no such set
function M.setHidden(f, k, hide)
  if M.OFF then return false end
  local rec = f and f.rec
  if not entry(rec, k) then return false end
  local st = state(f)
  if not st then return false end
  -- models/Ambient may have replaced the mesh's list since (a room reload): take its table as the new base
  if f.room._maHide ~= st.merged then st.base = f.room._maHide end
  st.hidden[k] = hide and true or nil
  local m = M.merge(st.base, rec, st.hidden)
  st.merged = m
  f.room._maHide, f.room._maVisible = m, nil
  if hide then M.stats.hidden = M.stats.hidden + 1 else M.stats.shown = M.stats.shown + 1 end
  return true
end

function M.isHidden(f, k)
  local st = f and f.room and rawget(f.room, "_sh114")
  return st ~= nil and st.rec == f.rec and st.hidden[k] == true
end

-- FIELD: wrap native 114 (installed last, from field/FixCore1)
function M.install(scripts, t)
  if not (scripts and t) then return end
  local f = scripts.f
  M.wrapped = M.wrapped or setmetatable({}, { __mode = "k" })
  if M.wrapped[t] then return end
  M.wrapped[t] = true
  local prev = t[M.N]
  local function h(vm, th, a, recv)
    if not M.OFF and f and f.rec and type(f.rec.sets114) == "table" then
      local k = M.setOf(num(a[2]))
      if k and M.setHidden(f, k, num(a[3]) == 0) then return 0 end
    end
    M.stats.passed = M.stats.passed + 1
    if prev then return prev(vm, th, a, recv) end
    return 0
  end
  t[M.N] = h
  require("src.colosseum.ScriptNatives").HANDLED[M.N] = true
end

function M.hudLine()
  local s = M.stats
  return ("sethide114 hidden %d shown %d passed %d (import: tagged %d rooms %d)"):format(s.hidden, s.shown, s.passed, s.tagged, s.rooms)
end

return M
