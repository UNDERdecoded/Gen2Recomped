-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ITEM BOX OPENS BEFORE THE ITEM IS GIVEN (models round 11, user bug "the POKeMON item boxes with rusty bolts
-- aren't opening before giving the items"). No disc data here.
--
-- FROM CODE (start.dol, read with the scratch disassembler; FORMATS "Item boxes: the open sequence"):
--   * 0x80116164 (obj, mode) is the box object's whole state machine. Mode 2 = the press-A open (0x8012C0B4 ->
--     0x8018D7D0): a taken box does nothing; a CHEST (model kind 1, t_box_00) gets 0x8018B76C(obj, clip 1, 0,
--     loop 0) = the OPENING clip, once; sound 0x3C2 (0x80166A28); then 0x8018B07C(obj, 1) WAITS - it polls the
--     model's "clip ended" bit (word +0 bit 0x2000, 0x800EC954) once a tick (0x800F0308) until the clip has run
--     to its end; only then clip 2 (the OPEN pose, looping) and 0x8018C7C8(obj, 1) (object flag +0x24 |= 1); then
--     the TAKEN flag (0x80190528) and the give 0x80115E6C (jingle 0x3CA, the "found" / "obtained" lines). Kinds
--     2 / 3 (sparkle, e-file) are hidden (0x8018C1E8(obj, 0)) - no clip.
--   * 0x8018B76C plays every clip at 0.5 a tick (sda2 -0x5EFC = 0.5 -> 0x800EC9DC; x the PAL factor at 50 Hz):
--     t_box_00's opening clip is 10 frames (lid joint 6 swings to -1.79 rad at frame 3 and settles at -1.36, joint
--     4 squashes the box first) = 20 ticks = 1/3 s at 60 Hz. The port's Box25 stepped it at 1 a tick (1/6 s) and
--     handed over at frame len - 1 (the lid 0.13 rad short of the held pose).
--   * Floor load (mode 0 / 1): taken -> clip 2 (open) + flag 1, else clip 0 (shut, its bind pose) - Box25 does it.
-- So the PORT:
--   * Box25's chests step at 0.5 a tick and hand over at the clip's END (install wraps Box25.place: the box
--     actor's updater); everything else in Box25 (sound, wait, taken flag, lines, jingle) was already the game's.
--   * COLOSSEUM+ crates: + props using a disc box model (t_box_00) next to a + trigger (the Outskirt Stand track
--     bolt crates, the Rail Yard tool chest) gave their item with the crate shut (static bind pose). The trigger's
--     script now runs only after the crate played the same open sequence (clip 1 at 0.5 a tick + sound 0x3C2,
--     the player held still), and the crate stays OPEN while its script's own flag ("ns.name") or the round-11
--     key "ns._box_<trigger id>" is set (room reloads, saves). Hooked from outside (PlusField.update /
--     PlusField.inject / the session runner's start) - no + file is edited.

local M = {}
M.OFF = false
M.RATE = 0.5 * 60              -- clip frames per second (0.5 a 60 Hz tick, 0x8018B76C)
M.SOUND_OPEN = 0x3C2
M.CLIP = { SHUT = 1, OPENING = 2, OPEN = 3 } -- 1-based (the game's 0 / 1 / 2)
M.MODELS = { t_box_00 = true } -- the chest (Box25 kind 1, character file 0x377)
M.NEAR = 12                    -- + crate within this many units of its trigger's box
M.stats = { box25 = 0, plusOpened = 0, plusHeld = 0, plusSkipped = 0, sounds = 0 }
M.log = {}

local function note(s) M.log[#M.log + 1] = s; if #M.log > 40 then table.remove(M.log, 1) end end

local function Actor() return require("src.colosseum.field.FieldActor") end

function M.isBox(a)
  local rec = a and a.m and a.m.rec
  return rec and M.MODELS[rec.name] and a.m.anims and #a.m.anims.clips >= 3 or false
end

function M.pose(a, ci, hold)
  local c = Actor().clip(a.m, ci)
  a.clipIx, a.clip, a.role = ci, c, "box"
  a.frame = (hold and c) and c.frames or 0
end

-- seconds the opening clip runs (frames / 0.5 a tick)
function M.seconds(a)
  local c = a and a.m and Actor().clip(a.m, M.CLIP.OPENING)
  return c and math.max(1, c.frames) / M.RATE or 0
end

-- the box's per-frame step (Box25's fields: boxMode, boxThen)
function M.update(a, dt)
  local c = a.clip
  if not c then return end
  local len = math.max(1, c.frames)
  if a.boxMode == "opening" then
    a.frame = a.frame + dt * M.RATE
    if a.frame >= len then -- 0x800EC954: the clip ran to its end frame
      a.boxMode = "open"
      M.pose(a, M.CLIP.OPEN, false)
      local k = a.boxThen
      a.boxThen = nil
      if k then k() end
    end
  else
    a.frame = (a.frame + dt * M.RATE) % len
  end
end

-- start the open (sound + clip 1); andThen once the clip has ended
function M.start(a, cache, andThen)
  pcall(require("src.colosseum.ColosseumAudio").play, M.SOUND_OPEN, cache)
  M.stats.sounds = M.stats.sounds + 1
  a.update = M.update
  a.boxMode = "opening"
  M.pose(a, M.CLIP.OPENING, false)
  a.boxThen = andThen
end

function M.hold(a, open)
  a.update = M.update
  a.boxMode = open and "open" or "shut"
  M.pose(a, open and M.CLIP.OPEN or M.CLIP.SHUT, false)
end

-- ---- Box25 (the disc's boxes) ------------------------------------------------------------------
function M.installBox25(B)
  if B._boxOpen11 then return end
  B._boxOpen11 = true
  local place = B.place
  B.place = function(f, ...)
    local n = place(f, ...)
    if not M.OFF then
      for _, b in ipairs(f and f.box25 or {}) do
        if b.a and b.row and b.row.model == 1 then b.a.update = M.update; M.stats.box25 = M.stats.box25 + 1 end
      end
    end
    return n
  end
end

-- ---- COLOSSEUM+ crates ----------------------------------------------------------------------------
local function flagOk(store, k) local ok, v = pcall(store.flag, store, k); return ok and v end

-- the box prop nearest the trigger t (within M.NEAR of its box), and its actor
function M.crateFor(pf, set, t)
  local best, bd
  for _, e in ipairs(set and set.props or {}) do
    local a = pf.npcIndex and pf.npcIndex[e.id]
    if a and M.isBox(a) then
      local dx = math.max(0, math.abs(a.x - t.x) - (t.w or 0))
      local dz = math.max(0, math.abs(a.z - t.z) - (t.d or 0))
      local d = math.sqrt(dx * dx + dz * dz)
      if d <= M.NEAR and (not bd or d < bd) then best, bd = { e = e, a = a }, d end
    end
  end
  return best
end

local function openKey(t) local ns = tostring(t.script):match("^([^%.]+)%."); return ns and (ns .. "._box_" .. tostring(t.id)) or nil end

function M.isOpen(store, t)
  if not (store and t and t.script) then return false end
  local k = openKey(t)
  return (k and flagOk(store, k)) or flagOk(store, t.script) or false
end

-- after an injection: crates by their triggers' state (shut / held open)
function M.syncPlus(pf, f)
  local set = f and pf.roomSet and pf:roomSet(f)
  local store = pf.s and pf.s.store
  if not (set and store) then return end
  local seen = {}
  for _, t in ipairs(set.triggers or {}) do
    local c = t.script and M.crateFor(pf, set, t)
    if c and not seen[c.a] then
      seen[c.a] = true
      if c.a.boxMode ~= "opening" then
        local open = M.isOpen(store, t)
        M.hold(c.a, open)
        if open then M.stats.plusHeld = M.stats.plusHeld + 1 end
      end
    end
  end
end

-- the runner's start for a + trigger next to a shut crate: the open first, then the trigger's script
function M.wrapRunner(pf, runner)
  if runner._boxOpen11 then return end
  runner._boxOpen11 = true
  local start = runner.start
  runner.start = function(self, ref, opts, ...)
    local tid = type(opts) == "table" and type(opts.arg) == "table" and opts.arg.trigger
    if M.OFF or not tid or opts.fn then return start(self, ref, opts, ...) end
    local f = pf:field()
    local set = f and pf:roomSet(f)
    local t
    for _, x in ipairs(set and set.triggers or {}) do if x.id == tid then t = x end end
    local c = t and M.crateFor(pf, set, t)
    if not c or c.a.boxMode == "opening" or M.isOpen(self.store, t) then
      if c then M.stats.plusSkipped = M.stats.plusSkipped + 1 end
      return start(self, ref, opts, ...)
    end
    -- the script function itself (as Runner:start finds it)
    local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
    local q = ns and self.content and self.content.quests and self.content.quests[ns]
    local fn = q and q.scripts and q.scripts[name]
    if type(fn) ~= "function" then return start(self, ref, opts, ...) end
    local a, key, store, cache = c.a, openKey(t), self.store, f.cache
    local o2 = {}
    for k, v in pairs(opts) do o2[k] = v end
    o2.fn = function(p, arg)
      -- Wes faces the crate (the game's press-A needs it in front of him) and holds still while it opens
      local pl = f.player
      if pl then pl.facing = math.deg(math.atan2(a.x - pl.x, a.z - pl.z)) end
      p.lock()
      local done = false
      M.start(a, cache, function() done = true end)
      M.stats.plusOpened = M.stats.plusOpened + 1
      note(("+ crate %s opened for %s"):format(tostring(c.e.id), tostring(ref)))
      if key then pcall(store.setFlag, store, key, true) end
      local guard = 0
      repeat p.wait(1 / 60); guard = guard + 1 until done or guard > 600 or a.boxMode ~= "opening"
      if not done then M.hold(a, true) end
      p.unlock()
      return fn(p, arg)
    end
    return start(self, ref, o2, ...)
  end
end

function M.installPlus()
  local P = package.loaded["src.colosseum.plus.PlusField"]
  if type(P) ~= "table" or P._boxOpen11 then return end
  P._boxOpen11 = true
  local update, inject = P.update, P.inject
  P.update = function(self, ...)
    if self.s and self.s.runner then pcall(M.wrapRunner, self, self.s.runner) end
    return update(self, ...)
  end
  P.inject = function(self, f, ...)
    local r = inject(self, f, ...)
    if not M.OFF then pcall(M.syncPlus, self, f) end
    return r
  end
end

-- Box25.lua's last line (the module) and its per-room install: both hooks
function M.install(B)
  if B then pcall(M.installBox25, B) end
  pcall(M.installPlus)
end

function M.hudLine()
  local s = M.stats
  return ("boxopen11 box25 %d plus opened %d held %d skipped %d sounds %d"):format(s.box25, s.plusOpened, s.plusHeld, s.plusSkipped, s.sounds)
end

return M
