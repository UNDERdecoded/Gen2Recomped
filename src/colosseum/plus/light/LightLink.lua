-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: LIGHT POKeMON ON LINKS (COLOSSEUM_PLUS.md 7.8, R7) over online round 9's design
-- (online/ColoLight9: the `lx` wire block, the ORDINARY member for other peers, the ledger, the restore).
-- This round turns it on for + runs:
--   * ColoLight9.ENABLED while a + run is active (a vanilla run's members have no Light record: nothing
--     changes for it; a vanilla build drops `lx`; ColoPlus9.restoreLight only restores into a + save);
--   * every send of a member with a Light record writes the sender's LEDGER row (save.plus.lightLedger,
--     the + state: ColoPlus9.ledger) - one hook line in ColoLink.sendParty;
--   * link battles: ColoLink.startBattle marks the battlers from both packets' blocks when
--     ColoLight9.battleLight(myHello, peerHello, rules) is true (R7 default: ON between + players, a
--     "classic" room rule turns it off; a vanilla / Gen 3 peer -> OFF for both sides) - one hook line.

local M = {}
M.stats = { recorded = 0, battles = 0 }
local giving -- LIGHT r4 (below): the member a trade gives away

local function active()
  local ok, Save = pcall(require, "src.colosseum.plus.PlusSave")
  return ok and Save.activeDir() ~= nil
end

function M.install()
  local ok, L9 = pcall(require, "src.colosseum.online.ColoLight9")
  if ok and L9 then L9.ENABLED = active() and true or L9.ENABLED end
  if ok and L9 then M.tier3(L9) end
  pcall(M.wrapLink) -- LIGHT r3: the ledger's way home (below)
  return ok
end

-- ---- LIGHT r3: THE LEDGER'S WAY HOME (7.8 "Restoring", 2.) -------------------------------------------------------
-- Found in the two-machine test: ColoLink restores a member's Light only from its packet's `lx` block, so a POKeMON that
-- went to a vanilla Colosseum / Gen 3 peer and comes back (no block: those peers drop it) arrived ordinary although this
-- save's ledger had its row. Now (ColoLink wrapped at run time, no file edit):
--   * c_party: every arriving member WITHOUT a block is looked up in this + save's ledger and shown with its Light
--     restored (a PEEK: the row stays while the trade may still be cancelled);
--   * the trade completes (guest onCommit / host onDone): the member that came home consumes its ledger row.
M.stats.restored, M.stats.consumed = 0, 0
local function L9m() return require("src.colosseum.online.ColoLight9") end
local function P9m() return require("src.colosseum.online.ColoPlus9") end
function M.onArrive(m)
  if not active() or type(m) ~= "table" or type(m.light) == "table" or not L9m().ENABLED then return nil end
  local led = P9m().ledger()
  local k = L9m().key(m)
  local row = k and type(led) == "table" and type(led.rows) == "table" and led.rows[k]
  if not row then return nil end
  local src = L9m().restore({ rows = { [k] = row }, order = { k } }, m, nil) -- (a copy: the save's own row is kept)
  if src then m.lightLedgerKey = k; M.stats.restored = M.stats.restored + 1 end
  return src
end
function M.afterTrade(link)
  local got = type(link) == "table" and type(link.traded) == "table" and link.traded.got
  -- the HOST takes the guest's POKeMON out of the escrow journal (ColoEscrow.repair re-reads it from the packet, so the
  -- Light the c_party restore gave the shown member is not on it): restore it again from the same packet / the ledger
  if type(got) == "table" and got.light == nil and active() and L9m().ENABLED then
    local th = type(link.theirs) == "table" and type(link.myOk) == "table" and link.theirs[link.myOk.theirs]
    local pk = type(th) == "table" and th.packet
    if type(pk) == "table" and pk.lx ~= nil then
      local okR, src = pcall(function() return P9m().restoreLight(got, pk.lx) end)
      if okR and src then M.stats.hostRestored = (M.stats.hostRestored or 0) + 1 end
    elseif type(pk) == "table" then pcall(M.onArrive, got) end
  end
  local k = type(got) == "table" and got.lightLedgerKey
  if not k then return false end
  local led = P9m().ledger()
  if type(led.rows) == "table" then led.rows[k] = nil end
  for i, ok in ipairs(type(led.order) == "table" and led.order or {}) do if ok == k then table.remove(led.order, i) break end end
  got.lightLedgerKey = nil
  M.stats.consumed = M.stats.consumed + 1
  return true
end
function M.wrapLink()
  local L = require("src.colosseum.online.ColoLink")
  if L._light3 then return false end
  L._light3 = true
  local oh, oc, od, otc = L.handle, L.onCommit, L.onDone, L.tryCommit
  -- LIGHT r4: the HOST's member leaves in tryCommit (escrow), the GUEST's in onCommit (the swap)
  L.tryCommit = function(self, ...)
    local k, had
    if self.role == "host" and self.phase ~= "commit" and self.phase ~= "done" then
      local g = giving(self); if g then k, had = M.recordGiven(self, g) end
    end
    local r = otc(self, ...)
    if k and not had and self.phase ~= "commit" then M.unrecord(k) end
    return r
  end
  L.handle = function(self, msg)
    local r = oh(self, msg)
    if type(msg) == "table" and msg.type == "c_party" and type(self.theirs) == "table" then
      for _, e in ipairs(self.theirs) do if type(e) == "table" and type(e.packet) == "table" and e.packet.lx == nil then pcall(M.onArrive, e.member) end end
    end
    return r
  end
  L.onCommit = function(self, msg)
    local k, had
    if self.role == "guest" and self.phase ~= "done" and self.phase ~= "over" then
      local g = giving(self); if g then k, had = M.recordGiven(self, g) end
    end
    local r = oc(self, msg)
    if k and not had and self.phase ~= "done" then M.unrecord(k) end
    pcall(M.afterTrade, self); return r
  end
  L.onDone = function(self, msg) local r = od(self, msg); pcall(M.afterTrade, self); return r end
  return true
end

-- LIGHT r2: IRIDESCENT (tier 3) on the wire - same R7 rule as LIGHT / RADIANT. ColoLight9 (online r9) checks t in 0..2;
-- its pack / check are wrapped here (no edit of the online file): a tier-3 record goes out as t = 3 and an incoming
-- t = 3 is accepted. A peer built before LIGHT r2 drops a t = 3 block as "bad tier" (the POKeMON itself still arrives,
-- ordinary, as for any bad block) - the ledger row restores it when it comes home.
function M.tier3(L9)
  if L9._light2 then return end
  L9._light2 = true
  L9.TIERS[3] = "IRIDESCENT"
  local oPack, oCheck = L9.pack, L9.check
  L9.pack = function(m, lineOf, force)
    local lx = oPack(m, lineOf, force)
    local t = type(m) == "table" and type(m.light) == "table" and tonumber(m.light.tier)
    if t == 3 then
      if not lx then
        local li = m.light
        local tmp = {}
        for k, v in pairs(m) do tmp[k] = v end
        tmp.light = { tier = 2, glow = li.glow, wins = li.wins, swaps = li.swaps }
        lx = oPack(tmp, lineOf, force)
      end
      if lx then lx.t = 3 end
    end
    return lx
  end
  L9.check = function(lx)
    if type(lx) == "table" and lx.t == 3 then
      local c = {}
      for k, v in pairs(lx) do c[k] = v end
      c.t = 2
      local out, why = oCheck(c)
      if out then out.t = 3 end
      return out, why
    end
    return oCheck(lx)
  end
  return true
end

-- ColoLink.sendParty: one member offered on the wire (the c_party lists the whole eligible party, for a trade menu or a
-- battle). LIGHT r4: NO ledger row here any more - r1-r3 wrote one for every Light member of every link (a battle, a
-- trade's party list); now only the POKeMON that actually LEAVES the save gets one (M.recordGiven, below). Kept as the
-- hook's entry point (counts offers).
M.stats.offered = 0
function M.onSend(m)
  if not active() or type(m) ~= "table" or type(m.light) ~= "table" then return false end
  M.stats.offered = M.stats.offered + 1
  return false
end

-- LIGHT r4: the ledger row for the member that leaves - written right BEFORE it leaves the party (the host's tryCommit
-- takes it into escrow, the guest's onCommit swaps it; both save inside), taken back when that step did not go through
-- (a cancel: wrong offer, party changed, journal error). Keys are per POKeMON, so a repeat is the same row.
function M.recordGiven(link, member)
  if not active() or type(member) ~= "table" or type(member.light) ~= "table" then return nil end
  local okL, L9 = pcall(require, "src.colosseum.online.ColoLight9")
  local okP, P9 = pcall(require, "src.colosseum.online.ColoPlus9")
  if not (okL and okP) then return nil end
  local led = P9.ledger()
  local k0 = L9.key and L9.key(member)
  local had = k0 and type(led.rows) == "table" and led.rows[k0] ~= nil
  local k = L9.record(led, member)
  if k then M.stats.recorded = M.stats.recorded + 1 end
  return k, had
end
function M.unrecord(k)
  if not k then return end
  local led = P9m().ledger()
  if type(led.rows) == "table" then led.rows[k] = nil end
  for i, ok in ipairs(type(led.order) == "table" and led.order or {}) do if ok == k then table.remove(led.order, i) break end end
  M.stats.recorded = M.stats.recorded - 1
end
giving = function(self)
  local a = type(self) == "table" and self.myOk
  local g = a and type(self.mine) == "table" and self.mine[a.mine]
  return type(g) == "table" and g.member or nil
end

-- ColoLink.startBattle: the battle object is built (both machines)
function M.onBattle(link)
  if not link or not link.b then return 0 end
  M.stats.battles = M.stats.battles + 1
  local host = link.role == "host"
  local L = require("src.colosseum.online.ColoLink")
  local mineIn, theirsIn = L.underRule(link.mine, link.rules and link.rules.lv), L.underRule(link.theirs, link.rules and link.rules.lv)
  local hostList = host and mineIn or theirsIn
  local guestList = host and theirsIn or mineIn
  return require("src.colosseum.plus.light.LightBattle").markLink(link.b, link.lightOn and true or false, hostList, guestList)
end

return M
