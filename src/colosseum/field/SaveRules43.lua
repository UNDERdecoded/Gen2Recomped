-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 43: THE PORT'S AUTOSAVE FOLLOWS THE GAME'S SAVE RULES.
--
-- The game saves in two ways only: the PC's SAVE (a save point) and the
-- script native 223 (the Mt. Battle rest rooms' save). Everything else the
-- port saves on its own (room entry, after a battle, a purchase, a heal, a
-- gift ...) so that a quit never loses much. That autosave could land in the
-- middle of a story sequence the game keeps in a SCRIPT VARIABLE, which no save
-- holds: Realgam's dome 11 keeps "EIN was talked to / beaten" in the room
-- script's global 0 (set by EIN's talk function, then advanced by the room's
-- main loop) and sends mail 2 only when Wes then crosses the line on the way
-- out. A save after the battle followed by a quit and CONTINUE reloads the
-- room with that global back at 0: the mail never comes (soft lock).
--
-- The rule here, read from how the script engine keeps state (ScriptVM: the
-- globals belong to the room's script instance and are rebuilt on every room
-- load; the save holds the story flags, the party, the bag, the PC, the room):
--
--   An AUTOMATIC save is made only when the room is AT REST:
--     * no scene holds the player (the cutscene lock), no menu is open,
--     * no script thread of the room is blocked on a native (a message, a
--       choice, a battle, a move) and no talk / plane / spawned thread runs
--       (only the room's resident loops: main, behaviour),
--     * and no talk / plane / spawned thread has CHANGED the room script's
--       globals since the room was entered - that state is lost on a reload,
--       so the sequence is unfinished until Wes leaves the room (the next room
--       entry starts a fresh script instance, and saves again).
--   A held save is remembered and made as soon as the room is at rest again
--   (off the frame, through SaveQueue42), or at the next room entry.
--   The game's own saves (the PC's SAVE, native 223) always save.
--   Quitting while a save is held keeps the last save (as the game would:
--   there is no save point in the middle of a sequence).
--
-- No game data here.

local M = {}
M.ENABLED = true
-- threads that live as long as the room (they idle; their own changes are not a sequence)
M.RESIDENT = { main = true, behaviour = true, setup = true, post = true }
M.stats = { allowed = 0, held = 0, flushed = 0, dropped = 0, explicit = 0, sequences = 0, lastHeld = nil }

local function copy(t)
  local o = {}
  for k, v in pairs(t or {}) do o[k] = v end
  return o
end
M.copy = copy

-- do two global tables differ (keys of either)?
function M.differs(a, b)
  a, b = a or {}, b or {}
  for k, v in pairs(a) do if (b[k] or 0) ~= v and not (v == 0 and b[k] == nil) then return true end end
  for k, v in pairs(b) do if (a[k] or 0) ~= v and not (v == 0 and a[k] == nil) then return true end end
  return false
end

-- is a non-resident thread (talk, plane, spawned, item) alive?
function M.sequenceThread(vm)
  for _, th in ipairs(vm and vm.threads or {}) do
    if th.state ~= "done" and not M.RESIDENT[th.tag or ""] then return th end
  end
  return nil
end

local function st(scripts)
  local s = rawget(scripts, "_sr43")
  if not s then s = { vm = nil, ref = nil, inSeq = false, dirtyVm = nil, pending = false }; rawset(scripts, "_sr43", s) end
  return s
end
M.state = st

-- why an automatic save must wait now (nil = the room is at rest)
function M.reason(scripts)
  if not M.ENABLED or not scripts then return nil end
  local vm = scripts.vm
  if scripts.cut and scripts.cut.locked then return "scene" end
  if scripts.shop and scripts.shop.ui then return "menu" end
  local f = scripts.f
  if f and f.bag and f.bag.ui then return "menu" end
  if vm then
    for _, th in ipairs(vm.threads or {}) do
      if th.state ~= "done" then
        if th.state == "block" then return "blocked " .. tostring(th.tag) end
        if not M.RESIDENT[th.tag or ""] then return "thread " .. tostring(th.tag) end
      end
    end
  end
  local s = st(scripts)
  if vm and s.dirtyVm == vm then return "sequence" end
  if s.inSeq then return "sequence end" end
  return nil
end

-- every frame (and before a talk starts): follow the globals
function M.track(scripts)
  local vm = scripts and scripts.vm
  if not vm then return end
  local s = st(scripts)
  if s.vm ~= vm then s.vm, s.ref, s.inSeq, s.dirtyVm = vm, copy(vm.globals), false, nil end
  if s.dirtyVm == vm then return end
  if M.sequenceThread(vm) then
    if not s.inSeq and M.SG() then s.fc0 = M.SG().flagCount(scripts.flags) end -- s1res1: story-flag changes so far
    s.inSeq = true; return
  end
  if s.inSeq then
    local SG = M.SG() -- s1res1: field/ScratchGlobals1 (switch SG.ON, env S1RES1=0 = off)
    local differs = M.differs(s.ref, vm.globals)
    local okSG, retry = false, false -- s1res1
    if differs and SG then local _; okSG, _, retry = SG.accept(vm, s.ref, vm.globals) end -- s1res1
    if retry then return end -- s1res1: the scene's function hasn't returned yet - still "sequence end", asked again next frame
    s.inSeq = false
    local flagged = SG and s.fc0 ~= nil and SG.flagCount(scripts.flags) ~= s.fc0 -- s1res1
    s.fc0 = nil -- s1res1
    if differs then
      if okSG then -- s1res1: only the scene's own scratch globals changed
        M.stats.resumed = (M.stats.resumed or 0) + 1
      else
      s.dirtyVm = vm
      M.stats.sequences = M.stats.sequences + 1
      return
      end -- s1res1
    end
    -- s1res1: the sequence set story flags and left the room in order: an automatic save lands once at rest (a quit right
    -- after the scene keeps it; before, nothing asked for a save until the next room entry / battle / purchase)
    if flagged and SG.SAVE_AFTER and scripts.shop and scripts.shop.save and not M.autosaveOff() then s.pending = true; SG.stats.saves = SG.stats.saves + 1 end
  end
  s.ref = copy(vm.globals)
  M.settled(scripts, s, vm)
end

-- midsave1: STORY FLAGS THE ROOM'S OWN SCRIPT SET (its main loop, no talk / plane thread: nothing above sees a sequence)
-- asked for no save: a quit in the same room lost them. Once the flags have been still for SETTLE s with the room at rest,
-- one automatic save is asked for - never while the room's globals differ from the room's entry in a way ScratchGlobals1
-- doesn't clear (Realgam dome 11: a save there + CONTINUE = a soft lock), and at most one per EVERY s.
M.MIDSAVE = os.getenv("MIDSAVE1") ~= "0"
M.SETTLE, M.EVERY = 1.0, 10.0
M.clock = function() return love and love.timer and love.timer.getTime() or os.clock() end
function M.settled(scripts, s, vm)
  local SG = M.SG()
  if not (M.MIDSAVE and SG) then return end
  local now, n = M.clock(), SG.flagCount(scripts.flags)
  if s.midVm ~= vm then s.midVm, s.mid0, s.midN, s.midSaved, s.midT = vm, copy(vm.globals), n, n, now; return end
  if n ~= s.midN then s.midN, s.midT = n, now; return end
  if s.midN == s.midSaved or now - s.midT < M.SETTLE or (s.midLast and now - s.midLast < M.EVERY) then return end
  if s.pending or not (scripts.shop and scripts.shop.save) or M.autosaveOff() or M.reason(scripts) then return end
  if M.differs(s.mid0, vm.globals) and not SG.accept(vm, s.mid0, vm.globals) then s.midT = now; return end -- asked again
  s.midSaved, s.midLast, s.pending = n, now, true
  M.stats.midsaves = (M.stats.midsaves or 0) + 1
end

-- s1res1: the scratch-global judge (nil when off)
function M.SG()
  local ok, m = pcall(require, "src.colosseum.field.ScratchGlobals1")
  if ok and type(m) == "table" and m.ON then return m end
  return nil
end

-- a talk / plane function is about to start (its first step runs at once)
function M.beginSequence(scripts)
  M.track(scripts)
  local s = st(scripts)
  if s.vm == scripts.vm then
    if not s.inSeq and M.SG() then s.fc0 = M.SG().flagCount(scripts.flags) end -- s1res1
    s.inSeq = true
  end
end

-- fixcore1: the OPTIONS row AUTOSAVE (ColoOptionsSettings "autosave", default ON); OFF = only the game's own saves
function M.autosaveOff()
  if M.AUTOSAVE ~= nil then return M.AUTOSAVE == false end
  local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
  if not (ok and S and S.load) then return false end
  local ok2, doc = pcall(S.load)
  return ok2 and S.get(doc, "autosave") == false or false
end

M.explicitDepth = 0
M._wrapped = setmetatable({}, { __mode = "k" })
function M.explicit(fn, ...)
  M.explicitDepth = M.explicitDepth + 1
  local r = { pcall(fn, ...) }
  M.explicitDepth = M.explicitDepth - 1
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2)
end

-- the shop's save (outermost wrapper): explicit saves go through, automatic ones wait for rest
function M.installShop(scripts)
  local shop = scripts and scripts.shop
  if not shop or rawget(shop, "_sr43") then return end
  rawset(shop, "_sr43", true)
  local save = shop.save
  M._rawSave = save
  shop.save = function(self, ...)
    local s = st(scripts)
    local isPC = self.ui and self.ui.kind == "pc"
    if M.explicitDepth > 0 or isPC or not M.ENABLED then
      if M.explicitDepth > 0 or isPC then M.stats.explicit = M.stats.explicit + 1 end
      s.pending = false
      return require("src.colosseum.field.SaveAsync54").run(save, self, ...) -- story54: the writes off the main thread (field/SaveAsync54)
    end
    if M.autosaveOff() then s.pending = false; M.stats.off = (M.stats.off or 0) + 1; return false end -- fixcore1: OPTIONS AUTOSAVE OFF drops the automatic save (false: Field22 writes no spot)
    M.track(scripts)
    local why = M.reason(scripts)
    if why then
      s.pending = true
      M.stats.held = M.stats.held + 1
      M.stats.lastHeld = why
      return true
    end
    s.pending = false
    M.stats.allowed = M.stats.allowed + 1
    return require("src.colosseum.field.SaveAsync54").run(save, self, ...) -- story54: the writes off the main thread (field/SaveAsync54)
  end
end

-- the frame hook: a held save is made once the room is at rest
function M.update(scripts)
  M.track(scripts)
  local s = st(scripts)
  if not s.pending or M.reason(scripts) then return end
  s.pending = false
  M.stats.flushed = M.stats.flushed + 1
  local shop = scripts.shop
  local okQ, SQ = pcall(require, "src.colosseum.field.SaveQueue42")
  if okQ and SQ and SQ.deferred then pcall(SQ.deferred, shop.save, shop) else pcall(shop.save, shop) end
end

-- the field quits: a held save is made only if the room is at rest
function M.quit(scripts)
  local s = st(scripts)
  if not s.pending then return end
  if M.reason(scripts) then M.stats.dropped = M.stats.dropped + 1; s.pending = false; return end
  s.pending = false
  pcall(scripts.shop.save, scripts.shop)
end

function M.install(scripts, t)
  if not scripts then return end
  M.installShop(scripts)
  -- the game's own save native: always saves
  if t and t[223] and not M._wrapped[t] then
    M._wrapped[t] = true
    local o223 = t[223]
    t[223] = function(...) return M.explicit(o223, ...) end
  end
  if rawget(scripts, "_sr43i") then return end
  rawset(scripts, "_sr43i", true)
  local oTalk, oRun, oUpdate = scripts.talkTo, scripts.runFunction, scripts.update
  if oTalk then scripts.talkTo = function(self, ...) M.beginSequence(self); return oTalk(self, ...) end end
  if oRun then scripts.runFunction = function(self, ...) M.beginSequence(self); return oRun(self, ...) end end
  if oUpdate then
    scripts.update = function(self, ...)
      local r = oUpdate(self, ...)
      M.update(self)
      return r
    end
  end
  local f = scripts.f
  if f and f.quit then
    local oQuit = f.quit
    f.quit = function(self, ...)
      M.quit(scripts)
      return oQuit(self, ...)
    end
  end
end

return M
