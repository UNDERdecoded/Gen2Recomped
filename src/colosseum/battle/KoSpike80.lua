-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY r80: THE KO REPLACEMENT AND SPIKES.  -- r80
--
-- BattleRules runs a whole turn before its events play and puts the next healthy POKeMON in a fainted one's slot
-- itself (checkEnd: a "switch" event); battle/Turns2 then hurt that pick with Spikes at once. FixCore1 lets the
-- player choose who comes in (the party page opens before the switch event plays) - but the rules' pick had
-- already taken the Spikes damage: when Spikes knocked it out, the page opened with the cursor on a FAINTED
-- POKeMON (its HP 0 in the rules), the chosen one came in with no Spikes damage, the pick stayed fainted on the
-- bench, and no second replacement or battle end followed (checkEnd had run before the Spikes).
--
-- Now (the game's order: the player picks, the chosen POKeMON comes in, Spikes hurt IT):
--  * in a battle the app plays (b.fc80Defer, set by FixCore1's next), Spikes on the PLAYER's KO replacement are
--    deferred: the switch event is marked fc80Spike = "pending" and nobody's HP changes in the rules;
--  * when that switch event is about to play (after the party page's choice, or at once when there is no choice),
--    M.applyPending hurts the POKeMON that really comes in; if Spikes knock it out, the next healthy POKeMON's
--    switch is queued (and asked for again), or - with none left - the battle ends (lost);
--  * in the rules alone (the foe's replacements, battles without the page), M.again runs checkEnd again after a
--    Spikes KO, so a POKeMON knocked out on entry is replaced too (or its side loses).
-- RECONSTRUCTED: the order follows Gen 3 (the engine Colosseum's battle code is): the replacement is chosen first,
-- then entry hazards. Not compared frame by frame against the game (no savestate with Spikes up).

local M = {}
M.ON = true
M.TEXT_GO = 30330
M.stats = { deferred = 0, applied = 0, followUps = 0, lost = 0, again = 0 }

local function R() return require("src.colosseum.battle.BattleRules") end
local function T2() return require("src.colosseum.battle.Turns2") end

-- (rules) is this switch event a player's KO replacement whose Spikes wait for the choice?
function M.deferred(b, e)
  if not (M.ON and b and b.fc80Defer and not b.fc80Force) then return false end
  if not (e and e.t == "switch" and e.side == 1 and e.out and e.mon) then return false end
  if R().alive(e.out) then return false end
  e.fc80Spike = "pending"
  M.stats.deferred = M.stats.deferred + 1
  return true
end

-- r81: (rules, no side effects) is this switch event the player's KO pick that waits for the choice? (Weather1's
-- switch-in abilities skip it; applyPending runs the ability of the POKeMON that really comes in)
function M.koPick(b, e)
  if not (M.ON and b and b.fc80Defer and not b.fc80Force) then return false end
  local okT, T = pcall(T2); if not (okT and T and T.ON) then return false end
  return e and e.t == "switch" and e.side == 1 and e.out and e.mon and not R().alive(e.out) and true or false
end

local function nextHealthy(side)
  for _, x in ipairs(side.party) do
    local inUse = false
    for _, y in ipairs(side.active) do if y == x then inUse = true end end
    if R().alive(x) and not inUse then return x end
  end
  return nil
end

-- (rules) after checkEnd + Spikes: a POKeMON knocked out on entry is replaced too (or its side loses)
function M.again(b, ev, checkEnd, spikesOn)
  if not M.ON then return end
  local RR = R()
  for _ = 1, 6 do
    if b.over then return end
    local need = false
    for k = 1, 2 do
      local side = b.sides[k]
      for _, m in ipairs(side.active) do
        if not RR.alive(m) and (nextHealthy(side) or not RR.usable(side)) then need = true end
      end
    end
    if not need then return end
    local n0 = #ev
    checkEnd(b, ev)
    if #ev == n0 then return end
    M.stats.again = M.stats.again + 1
    spikesOn(b, ev, n0 + 1)
  end
end

-- (app) the KO switch at the queue's front is about to play: Spikes on the POKeMON that really comes in
function M.applyPending(app)
  local q = app.queue and app.queue[1]
  if not (M.ON and q and q.t == "switch" and q.fc80Spike == "pending") then return false end
  q.fc80Spike = nil
  local b, RR = app.b, R()
  local m = q.mon
  if not (b and m and RR.alive(m)) then return false end
  local sub = { q }
  if app.queue[2] and app.queue[2].t == "msg" then sub[2] = app.queue[2] end
  local n = #sub
  b.fc80Force = true
  local ok = pcall(T2().spikesOn, b, sub, 1)
  b.fc80Force = nil
  if not ok then return false end
  if m.hp > 0 then local okW, W = pcall(require, "src.colosseum.battle.Weather1"); if okW and W and W.switchIn and not b.over then pcall(W.switchIn, b, { m }, sub); M.stats.abilities = (M.stats.abilities or 0) + 1 end end -- r81: the chosen POKeMON's switch-in ability (after Spikes, the Gen 3 order)
  local at = n + 1
  for k = n + 1, #sub do table.insert(app.queue, at, sub[k]); at = at + 1 end
  if #sub > n then M.stats.applied = M.stats.applied + 1 end
  if m.hp == 0 then M.followUp(app, q, m, at) end
  return true
end

-- (app) the replacement fainted on entry: the next one comes in (asked again), or the battle is lost
function M.followUp(app, q, m, at)
  local b, RR = app.b, R()
  local side = b.sides[1]
  local nxt = nextHealthy(side)
  if nxt then
    side.active[q.slot] = nxt
    nxt.slot, nxt.side = q.slot, 1
    table.insert(app.queue, at, { t = "switch", side = 1, slot = q.slot, mon = nxt, out = m, fc80Spike = "pending" })
    table.insert(app.queue, at + 1, { t = "msg", id = M.TEXT_GO, vars = { [0x0D] = nxt } })
    M.stats.followUps = M.stats.followUps + 1
    return "switch"
  end
  if RR.usable(side) or b.over then return nil end
  b.over = "lost"
  for i = #app.queue, 1, -1 do if app.queue[i].t == "command" then table.remove(app.queue, i) end end
  local has = false
  for _, x in ipairs(app.queue) do if x.t == "end" then has = true end end
  if not has then table.insert(app.queue, at, { t = "end", result = "lost" }) end
  M.stats.lost = M.stats.lost + 1
  return "lost"
end

return M
