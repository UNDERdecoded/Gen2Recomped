-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SAVES FOLLOW THE PORT'S SAVE RULES (foundation round 2).
--
-- The story round 43 made the port's autosave wait until the room is AT REST
-- (field/SaveRules43: no scene, menu, blocked or talking thread, no unfinished
-- script sequence); the PC's SAVE and native 223 always save. A COLOSSEUM+ run
-- keeps those rules and adds its own sequence: a + script (a talk, a trigger,
-- a + battle) is a sequence too. So, in a + run only:
--   * the port's AUTOMATIC save (shop.save, outermost wrapper on the field's
--     shop) is HELD while a + script or a + battle runs, and made as soon as
--     both are over (it then still passes SaveRules43's own test);
--   * the + state (plus_state.lua: + flags, vars, quests) is written only at
--     the same moments: when the disc save is made, or - when only + state
--     changed - once the room is at rest by both rules;
--   * the game's own saves (the PC's SAVE, native 223) always save, + state too;
--   * quitting in the middle of a sequence keeps the last save of both (as
--     the game does: there is no save point in the middle of a sequence).
-- Every write still goes through PlusSave's path map: the slot's folder.

local M = {}
M.PLUS_EVERY = 1.0 -- seconds between two at-rest checks for + state alone
M.stats = { held = 0, flushed = 0, passed = 0, explicit = 0, plusWrites = 0, dropped = 0 }
-- cpsplit1 (CPLUS-SAVESPLIT-1): ONE SNAPSHOT. The at-rest + write used to go out ALONE, while the game's field saves only on
-- its own events (room entry, after a battle / purchase / heal / gift) - a story flag set mid-room by a scene (the Stand's
-- 986) stayed unsaved until the next door. Quit there: the + quest it opened (P2, TESS) was kept, the disc flags rolled back
-- (Willie / 986 replayed, TESS hidden). With M.PAIR the at-rest write (and a quit at rest with + changes) is a full
-- automatic save of BOTH halves through the shop's save (SaveRules43 decides; the field's writes go through SaveQueue42 /
-- SaveAsync54, the + half through PlusSaveAsync - both off the main thread, both crash-safe via SafeWrite55). An old save
-- already split is repaired on CONTINUE by plus/SaveSplit1.
M.PAIR = os.getenv("CPSPLIT1") ~= "0" -- cpsplit1 (switch: ON - verified in the real app 2026-12-28; env CPSPLIT1=0 = the old + -alone write)
M.stats.paired, M.stats.pairQuit = 0, 0 -- cpsplit1

local R = {}
R.__index = R

function M.new(session)
  return setmetatable({ s = session, pending = false, t = 0 }, R)
end

local function SR43()
  local ok, m = pcall(require, "src.colosseum.field.SaveRules43")
  return ok and m or nil
end

-- a + sequence runs (a + script that takes the player, or a + battle)
function R:plusBusy(f)
  if self.s.runner and self.s.runner:busy() then return true end
  -- round 5 (open road, 15.7): no save while the bike moves (stopped on the bike or on foot: allowed)
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; if RP and RP.busy and RP.busy() then return true end end
  if f and f.battle and f.battle.plusSpec then return true end
  return false
end

-- is the room at rest by both rules?
function R:atRest(f)
  if self:plusBusy(f) then return false end
  local sr = SR43()
  local sc = f and f.scripts
  if sr and sc and sr.reason(sc) then return false end
  if f and f.battle then return false end
  return true
end

-- cpsplit1: an automatic save of both halves (the outermost shop.save below: the field's save, then + state with it);
-- true when + state was written with it (false: no shop, the prologue's dropped saves, AUTOSAVE OFF, held)
function R:pairSave()
  local shop = self.shop
  if not (M.PAIR and shop and shop.save) then return false end
  local before = M.stats.plusWrites
  local ok = pcall(shop.save, shop)
  if ok and M.stats.plusWrites > before then M.stats.paired = M.stats.paired + 1; return true end
  return false
end

function R:writePlus()
  local ok = self.s.store:save()
  if ok then M.stats.plusWrites = M.stats.plusWrites + 1 end
  return ok
end

-- wrap the field's shop.save (outermost; once per shop)
function R:attach(f)
  local shop = f and f.scripts and f.scripts.shop
  if not shop or rawget(shop, "_plusSave") then return end
  rawset(shop, "_plusSave", true)
  local me = self
  local orig = shop.save
  shop.save = function(sh, ...)
    local sr = SR43()
    do local PR = package.loaded["src.colosseum.plus.prologue.Prologue"]; if PR and PR.dropSave() then return true end end -- plus17: no save while the prologue runs (its field is thrown away at the hand-off)
    local explicit = (sr and (sr.explicitDepth or 0) > 0) or (sh.ui and sh.ui.kind == "pc")
    if explicit then
      M.stats.explicit = M.stats.explicit + 1
      me.pending = false
      local r = { orig(sh, ...) }
      me:writePlus()
      return unpack(r)
    end
    if sr and sr.autosaveOff and sr.autosaveOff() then me.pending = false; return false end -- fixcore1: OPTIONS AUTOSAVE OFF: no automatic save of either half
    if me:plusBusy(f) then
      me.pending = true
      M.stats.held = M.stats.held + 1
      return true
    end
    M.stats.passed = M.stats.passed + 1
    local r = { orig(sh, ...) }
    -- the port's own rule may still have held it; + state goes with a real save only
    local held = sr and sr.state and f.scripts and sr.state(f.scripts).pending
    if not held then local okA, A = pcall(require, "src.colosseum.plus.PlusSaveAsync"); if okA and A.save(me.s.store) then M.stats.plusWrites = M.stats.plusWrites + 1 else me:writePlus() end end -- road4: the + half of an autosave off the main thread (plus/PlusSaveAsync)
    return unpack(r)
  end
  self.shop = shop
  -- cpsplit1: the field quits (Shift+Esc, the window closed) at rest with unsaved + changes: both halves first (outermost,
  -- so before SaveRules43's own quit); a quit in a scene / menu / + sequence keeps the last save of both, as before
  if f.quit and not rawget(f, "_cpsplit1q") then
    rawset(f, "_cpsplit1q", true)
    local oQuit = f.quit
    f.quit = function(fs, ...)
      local srQ = SR43()
      if M.PAIR and me.s.store.dirty and me:atRest(fs) and not (srQ and srQ.autosaveOff and srQ.autosaveOff()) then
        if me:pairSave() then M.stats.pairQuit = M.stats.pairQuit + 1 end
      end
      return oQuit(fs, ...)
    end
  end
end

function R:update(dt, f)
  if not f then return end
  self:attach(f)
  self.lastRest = self:atRest(f)
  self.t = self.t + (dt or 0)
  if self.pending and not self:plusBusy(f) then
    self.pending = false
    M.stats.flushed = M.stats.flushed + 1
    pcall(self.shop.save, self.shop) -- through SaveRules43 again (it holds it if the room is busy)
  end
  local srA = SR43() -- fixcore1: AUTOSAVE OFF: + state is written with the game's own saves only
  if srA and srA.autosaveOff and srA.autosaveOff() then self.pending = false; self.t = 0; return end
  if self.s.store.dirty and self.t >= M.PLUS_EVERY then
    self.t = 0
    if self:atRest(f) then -- road4: the at-rest write goes to a writer thread (plus/PlusSaveAsync: synced writes took 0.3-19 s)
      if self:pairSave() then return end -- cpsplit1: both halves as one automatic save (the + half went with it)
      local okA, A = pcall(require, "src.colosseum.plus.PlusSaveAsync")
      if okA and A.save(self.s.store) then M.stats.plusWrites = M.stats.plusWrites + 1 else self:writePlus() end
    end
  end
end

-- the run ends: + state only when at rest (else the last save stays)
function R:quit()
  if not (self.s.store.dirty or self.s.store.softDirty) then do local A = package.loaded["src.colosseum.plus.PlusSaveAsync"]; if A and A.flush then pcall(A.flush) end end; return end -- (road5: queued writes land first) -- road4: soft changes (the road spot, Day-Care steps) are kept for the quit
  local srQ = SR43() -- fixcore1: AUTOSAVE OFF: quitting keeps the last save (no + write)
  if srQ and srQ.autosaveOff and srQ.autosaveOff() then M.stats.dropped = M.stats.dropped + 1
  elseif self.lastRest ~= false then self:writePlus() else M.stats.dropped = M.stats.dropped + 1 end
  do local A = package.loaded["src.colosseum.plus.PlusSaveAsync"]; if A and A.flush then pcall(A.flush) end end -- road5: the quit waits for the + writer thread (explicit saves are queued too)
end

M.Rules = R
return M
