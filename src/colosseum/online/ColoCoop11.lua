-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE ROUND 11: CO-OP FOR COLOSSEUM'S SHARED WORLDS (one install, ColoOnline.install).
--
--   CoopService      (world host) the teams + their messages; registered here on a world
--                    Colosseum hosts (only its own player, pid 1, may turn co-op on) and
--                    by one line in src/online/hub/WorldEmbed on hub worlds (any member
--                    leads their own team)
--   CoopTeam         (this player) the service's client end, one per world session
--   ColoCoopBattle   the co-op story battle (host authoritative, CoopWire turns)
--   ColoCoopScreens  LINK > CO-OP TEAM, invites, JOIN BATTLE?
--
-- Where it plugs in (run-time wraps, each pcall-guarded):
--   ColoWorld.hostWorld          + the "coop" service on the host
--   ColoOnline instance          postUpdate (the team's messages), the ask window rows
--   FieldBattle18.start          a story battle while this player may call the team ->
--                                ColoCoopBattle.gate stands in until a mate joins
--   BattleRules.checkEnd, Battle19.levelUp   (ColoCoopBattle.installRules: co-op battles only)
--   ColoPresence.tags            the team's mark on name tags: (LEAD) / (TEAM)
-- and two "-- online r11" lines in ColoScreens (the LINK menu row, the ask window rows,
-- the PLAYERS list mark). No game data in this file.

local CC = {}

CC.installed = false
CC.team = nil
CC.stats = { teamEvents = 0, calls = 0, joined = 0, declined = 0, busy = 0, gates = 0 }
CC.TEAM_MARK = { lead = " (LEAD)", member = " (TEAM)" }

local function log(fmt, ...)
  local ok, msg = pcall(string.format, fmt, ...)
  pcall(function() require("src.core.Logger").info("colosseum co-op: %s", ok and msg or fmt) end)
end

local function CW() return require("src.colosseum.online.ColoWorld") end
local function CB() return require("src.colosseum.online.ColoCoopBattle") end
local function Scr() return require("src.ui.online.colosseum.ColoCoopScreens") end
local function Base() return require("src.ui.online.colosseum.ColoScreens") end

-- a world a Colosseum player's game hosts: only that player (the service's hostPid) turns co-op on
function CC.hostOnly()
  local T = CC.team
  return T ~= nil and T.hostPid ~= nil and T:me() ~= T.hostPid
end

-- a member whose game can play co-op (a Colosseum player; Gen 3 visitors can't)
function CC.canPlay(m)
  local ok, isColo = pcall(function() return require("src.colosseum.online.ColoCross8").isColo(m) end)
  if ok then return isColo ~= false end
  return true
end

-- ------------------------------------------------------------------ install
function CC.install(co)
  CC.co = co
  if CC.installed then return end
  CC.installed = true
  local B = CB()
  pcall(function() require("src.colosseum.online.ColoCoopWild").install(CC) end) -- onlinebusy1: co-op + wild battles, both players' balls
  B.send = function(pid, m) return CC.team ~= nil and CC.team:sendTo(pid, m) end
  B.alive = function(pid)
    local T = CC.team
    local c = CW().client()
    if not (T and c and c.state == "in" and c.members[pid]) then return false end
    local mine = T:myTeam()
    return mine ~= nil and T:teamOf(pid) == mine
  end
  B.log = log
  B.installRules()

  -- the host's world carries the service
  local oHost = CW().hostWorld
  CW().hostWorld = function(...)
    local s, why = oHost(...)
    if s and s.host then
      pcall(function() require("src.colosseum.online.CoopService").register(s.host, { hostPid = 1 }) end)
    end
    return s, why
  end

  -- per frame: the team's messages (after ColoOnline's own update)
  local oPost = co.postUpdate
  co.postUpdate = function(self, dt)
    oPost(self, dt)
    local ok, err = pcall(CC.tick, self, dt)
    if not ok and not CC.warned then CC.warned = true; log("tick: %s", tostring(err)) end
  end

  -- story battles: the gate while co-op may be called
  local FB = require("src.colosseum.field.FieldBattle18")
  local oStart = FB.start
  FB.start = function(scripts, vm, th, id, kind)
    CC.stats.starts = (CC.stats.starts or 0) + 1
    CC.why = nil
    local okO, ask = pcall(CC.offer, scripts and scripts.f, id)
    if not okO then CC.why = "offer failed: " .. tostring(ask); ask = nil end
    if not ask then
      if CC.team and CC.team:myTeam() then log("battle %s alone: %s", tostring(id), tostring(CC.why)) end
      return oStart(scripts, vm, th, id, kind)
    end
    local BA = require("src.colosseum.battle.BattleApp")
    local origNew = BA.new
    BA.new = function(f, battleId, opts)
      BA.new = origNew
      CC.stats.gates = CC.stats.gates + 1
      return CB().gate(f, battleId, opts, origNew, ask)
    end
    local ok, r = pcall(oStart, scripts, vm, th, id, kind)
    BA.new = origNew
    if not ok then error(r, 0) end
    return r
  end

  -- the team's mark on the name tags over players
  pcall(function()
    local Pr = require("src.colosseum.online.ColoPresence")
    local oTags = Pr.tags
    Pr.tags = function(...)
      local out = oTags(...)
      for _, t in ipairs(out or {}) do
        local mark = CC.markOf(t.pid)
        if mark then t.name = tostring(t.name or "?") .. mark end
      end
      return out
    end
  end)
  log("installed")
end

function CC.markOf(pid)
  local T = CC.team
  if not (T and pid) then return nil end
  local mine = T:myTeam()
  local t = T:teamOf(pid)
  if not (mine and t == mine) then return nil end
  return t.leader == pid and CC.TEAM_MARK.lead or CC.TEAM_MARK.member
end

-- ------------------------------------------------------------------ the team per world session
function CC.tick(co, dt)
  local s = CW().current()
  if s ~= CC.session then
    if CC.team then CC.team:close() end
    CC.session = s
    CC.team = s and require("src.colosseum.online.CoopTeam").new(s.client) or nil
  end
  local T = CC.team
  if not T then return end
  T:update()
  for _, ev in ipairs(T:events()) do
    CC.stats.teamEvents = CC.stats.teamEvents + 1
    local ok, err = pcall(CC.onEvent, co, ev)
    if not ok then log("event %s: %s", tostring(ev.kind), tostring(err)) end
  end
  -- the partner's pending join: still answered?
  local p = CC.pendingJoin
  if p and love.timer.getTime() - p.at > CB().JOIN_WAIT + 10 then
    if p.screen then co:pop(p.screen) end
    CC.pendingJoin = nil
    co:say(("%s's battle didn't open."):format(tostring(p.name)))
  end
  -- an invite that came while a window / battle was up
  local q = CC.queuedAsk
  local f = co:field()
  if q and f and co:fieldFree(f) and not co:top() then CC.queuedAsk = nil; CC.showAsked(co, q) end
  -- an invite asked for from the ask window before the team existed: sent once the service says it is on
  if CC.pendingInvite and T:isLeader() then
    T:invite(CC.pendingInvite)
    CC.pendingInvite = nil
  end
end

function CC.nameOf(pid)
  local c = CW().client()
  return c and c:nameOf(pid) or "?"
end

function CC.onEvent(co, ev)
  local T = CC.team
  if ev.kind == "asked" then
    local f = co:field()
    if not (f and co:fieldFree(f)) or co:top() then
      -- busy: a window or a battle is up; the invite waits for an answer up to its TTL (CoopService)
      CC.queuedAsk = ev
      return
    end
    CC.showAsked(co, ev)
  elseif ev.kind == "note" then
    if ev.code == "removed" or ev.code == "ended" then co:say(ev.text) else co:note(ev.text) end
    if ev.code == "expired" and CC.askScreen then co:pop(CC.askScreen); CC.askScreen = nil end
  elseif ev.kind == "msg" then
    CC.onMsg(co, ev.from, ev.m)
  end
end

function CC.showAsked(co, ev)
  CC.askScreen = co:push(Scr().asked(ev.leader, ev.name, function(c, ok)
    CC.askScreen = nil
    CC.team:answer(ev.leader, ok)
    c:note(ok and ("You joined %s's co-op team."):format(tostring(ev.name)) or "You declined the co-op invite.")
  end))
end

function CC.onMsg(co, from, m)
  if type(m) ~= "table" then return end
  local B = CB()
  local t = m.type
  -- the host's gate / battle
  if B.gateNow and B.gateMsg(B.gateNow, from, m) then return end
  if B.current and B.current.coop then
    if B.current.coop.role == "host" and B.hostMsg(B.current, from, m) then return end
    if B.current.coop.role == "partner" and B.partnerMsg(B.current, from, m) then return end
  end
  if t == "co_call" then return CC.onCall(co, from, m) end
  local p = CC.pendingJoin
  if t == "co_go" and B.COTEXT1 and not (p and m.bid == p.bid and from == p.from) and CC.team then -- cotext1: a battle this game no longer waits for (cancelled / timed out): say so, the host fights on at once instead of waiting ACT_WAIT for us
    CC.team:sendTo(from, { type = "co_bye", bid = m.bid, why = "not joining" })
    return
  end
  if p and m.bid == p.bid and from == p.from then
    if t == "co_go" then return CC.startPartner(co, from, m)
    elseif t == "co_full" or t == "co_cancel" then
      if p.screen then co:pop(p.screen) end
      CC.pendingJoin = nil
      co:say(t == "co_full" and ("Someone else joined %s's battle first."):format(tostring(p.name))
             or ("%s is battling alone."):format(tostring(p.name)))
    end
  end
end

-- ------------------------------------------------------------------ the HOST: may the team be called?
function CC.offer(f, battleId)
  local T = CC.team
  if not (f and T and T:canStart()) then CC.why = "no team / not a leader with mates"; return nil end
  local c = CW().client()
  if not (c and c.state == "in") then CC.why = "not in a world"; return nil end
  local co = CC.co
  if co and co.link then CC.why = "a link is open"; return nil end
  local okD, double = pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    local d = BA.data(f)
    local row = d and d.b18.battles and d.b18.battles[battleId]
    return row and require("src.colosseum.battle.Battle23").isDouble(f.cache, battleId, row)
  end)
  if not (okD and double) and not CC._anyRow then CC.why = "not a double battle (" .. tostring(double) .. ")"; return nil end -- (onlinebusy1: a + wild battle is made a double for co-op: ColoCoopWild)
  local mates = {}
  local n = 0
  for _, pid in ipairs(T:mates()) do
    if c.members[pid] and CC.canPlay(c.members[pid]) then mates[pid] = tostring(c:nameOf(pid) or "?"); n = n + 1 end
  end
  if n == 0 then CC.why = "no team mate in the world"; return nil end
  local party = co and co:linkParty() or {}
  if #CB().bring(party) == 0 then CC.why = "nobody able to bring"; return nil end
  local data = require("src.colosseum.online.ColoMonCodec").fieldData(f)
  local model
  pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    model = require("src.colosseum.online.ColoLinkBattle").myModel(f, BA.data(f))
  end)
  -- run rules: a randomized run fights beside the same randomizer only (its foes are the host's game's)
  local rm
  pcall(function() rm = require("src.colosseum.runmodes.ColoRun").linkSummary() end)
  return { mates = mates, party = party, data = data, model = model, name = co and co:playerName(f) or "WES", rm = rm }
end

-- ------------------------------------------------------------------ the PARTNER: JOIN BATTLE?
function CC.onCall(co, from, m)
  local T = CC.team
  local busy = not (T and T:teamOf(from) and T:teamOf(from) == T:myTeam())
  local f = co:field()
  if not busy then busy = not (f and co:fieldFree(f)) or co.link ~= nil or CC.pendingJoin ~= nil or (f and f.battle ~= nil) end
  -- (the NUZLOCKE agent's RUN MODES / run panels hold the field)
  if not busy and f and f._nuzPanel and not f._nuzPanel.closed then busy = true end
  if not busy and f and require("src.colosseum.online.ColoCoopScene1").watching(f) then busy = true end -- cpcoopscene1: a scene's watch (Wes hidden, a fade) is busy: no JOIN BATTLE? over it
  if not busy and #CB().bring(co:linkParty()) == 0 then busy = true end
  -- run rules (the NUZLOCKE agent's ColoRun): a randomized run joins the same randomizer only
  if not busy then
    local okR, CR = pcall(require, "src.colosseum.runmodes.ColoRun")
    if okR and CR.linkAllowed and not CR.linkAllowed(CR.linkSummary(), m.rm) then
      T:sendTo(from, { type = "co_no", bid = m.bid, why = "rules" })
      co:note(CR.GATE_TEXT or "Your run's rules don't match.")
      return
    end
  end
  CC.stats.calls = CC.stats.calls + 1
  if busy then
    CC.stats.busy = CC.stats.busy + 1
    T:sendTo(from, { type = "co_no", bid = m.bid, why = "busy" })
    co:note(("%s started a battle (you were busy)."):format(tostring(m.name or CC.nameOf(from))))
    return
  end
  -- a window over the field (not a talk / menu: fieldFree said so) closes for the question
  local name = tostring(m.name or CC.nameOf(from))
  CC.callScreen = co:push(Scr().call(from, name, CB().JOIN_WAIT - 2, function(c, ok)
    CC.callScreen = nil
    if not ok then
      CC.stats.declined = CC.stats.declined + 1
      T:sendTo(from, { type = "co_no", bid = m.bid, why = "no" })
      return
    end
    local f2 = c:field()
    local data = require("src.colosseum.online.ColoMonCodec").fieldData(f2)
    local list = CB().bring(c:linkParty())
    local model
    pcall(function()
      local BA = require("src.colosseum.battle.BattleApp")
      model = require("src.colosseum.online.ColoLinkBattle").myModel(f2, BA.data(f2))
    end)
    T:sendTo(from, { type = "co_join", bid = m.bid, party = CB().packAll(list, data), model = model,
      xp = require("src.colosseum.plus.XpRate1").mine() }) -- cpxp1: this player's EXP RATE (nil outside Heart of Orre)
    CC.stats.joined = CC.stats.joined + 1
    CC.pendingJoin = { bid = m.bid, from = from, name = name, at = love.timer.getTime(), list = list }
    CC.pendingJoin.screen = c:push(Scr().wait(name, function(c2)
      T:sendTo(from, { type = "co_no", bid = m.bid, why = "cancel" })
      CC.pendingJoin = nil
    end))
  end))
end

function CC.startPartner(co, from, m)
  local p = CC.pendingJoin
  CC.pendingJoin = nil
  if p and p.screen then co:pop(p.screen) end
  local f = co:field()
  if not f or f.battle then
    CC.team:sendTo(from, { type = "co_bye", bid = m.bid, why = "busy" })
    return
  end
  local data = require("src.colosseum.online.ColoMonCodec").fieldData(f)
  local myList = p and p.list or CB().bring(co:linkParty())
  local okD, LB = pcall(require, "src.colosseum.online.ColoLinkBattle")
  if m.model and okD then
    local BA = require("src.colosseum.battle.BattleApp")
    local d = BA.data(f)
    if not (d and LB.knownModel(d.b18.models, m.model)) then m.model = nil end
  end
  local ok, b, ctx = pcall(CB().partnerBattle, f, m, from, p and p.name or CC.nameOf(from), myList, data, function(result, battle, cx)
    if f.battle == battle then f.battle = nil end
    pcall(battle.release, battle)
    local text
    if cx.over then text = cx.over .. "\nYour POKeMON keep what they earned."
    elseif result == "won" then text = ("You and %s won the co-op battle!"):format(tostring(cx.mateName))
    else text = ("You and %s lost the co-op battle.\n(Your fainted POKeMON stay fainted: heal them at a POKeMON Center.)"):format(tostring(cx.mateName)) end
    CC.last = { result = result, over = cx.over, turns = cx.turn }
    co:push(Base().info("CO-OP BATTLE", text))
    log("partner battle over: %s", tostring(cx.over or result))
  end)
  if not (ok and b) then
    log("partner battle failed: %s", tostring(ok and ctx or b))
    CC.team:sendTo(from, { type = "co_bye", bid = m.bid, why = "failed" })
    co:say("The co-op battle couldn't open:\n" .. tostring(ok and ctx or b))
    return
  end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = b
  log("partner battle %s with %s", tostring(m.battle), tostring(p and p.name))
end

-- ------------------------------------------------------------------ ColoScreens hook lines
-- LINK menu (in a world): the CO-OP TEAM row
function CC.linkRows(co, out)
  local T = CC.team
  local team = T and T:myTeam()
  local value = team and (("ON %d/%d"):format(T:size(team), tonumber(team.max) or 2)) or "OFF"
  out[#out + 1] = { label = "CO-OP TEAM", value = value, valueColor = team and require("src.ui.online.colosseum.ColoUi").GREEN or nil,
                    act = function(c) c:push(Scr().team()) end }
end

-- the ask window (a player in front + A): invite / remove
function CC.askRows(pid, name, list)
  local T = CC.team
  if not (T and T:available()) then return end
  local team = T:myTeam()
  local row
  if team and T:isLeader() and T:teamOf(pid) == team then
    row = { label = "REMOVE FROM CO-OP TEAM", act = function(c) T:remove(pid); c:pop(c:top()); c:note(("%s was taken off the co-op team."):format(tostring(name))) end }
  elseif not T:teamOf(pid) and (not team or T:isLeader()) and not CC.hostOnly() then
    row = { label = "INVITE TO CO-OP TEAM", act = function(c)
      if not T:myTeam() then T:on(CC.wantMax or 2, CC.wantAny == true) end
      CC.pendingInvite = pid
      c:pop(c:top())
      c:note(("Asking %s onto your co-op team..."):format(tostring(name)))
    end }
  end
  if row then table.insert(list, math.max(1, #list), row) end
end

-- PLAYERS list mark
function CC.playerTag(pid) return CC.markOf(pid) or "" end
return CC
