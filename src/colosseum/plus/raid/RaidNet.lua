-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS - the SESSION and the WIRE (COLOSSEUM_PLUS.md 19.42m).
--
-- The wire is the online layer's CO-OP TEAM (online round 11: CoopService on the world host - the launcher's hub world, a
-- player-hosted world or the Link Hub server - and CoopTeam on each player): team messages `tm_to` between members of one
-- team. A raid's messages (all `rd_*`, ColoCoop11.onMsg hands them here: M.install wraps it):
--   rd_call  { rid, boss, rule, name }               host -> each team mate (the RAID BEACON's call; JOIN within CALL_WAIT)
--   rd_join  { rid, name } / rd_no { rid, why }      mate -> host
--   rd_go    { rid, raid = RaidState.wire, seat }    host -> each joined mate (the seats; the battle starts)
--   rd_cancel{ rid, why }                            host -> mates (the lobby closed / the raid full)
--   rd_dmg   { rid, round, dmg, down }               member -> host (its turn `round`: the damage it dealt)
--   rd_state { rid, raid = RaidState.wire }          host -> members (a round resolved: the pool, the totals, won / lost)
--   rd_bye   { rid }                                 either way (left the raid)
-- HOST AUTHORITATIVE: the host's RaidState is the raid; a member keeps the host's copy (RaidState.fromWire). The host
-- resolves a round when every live seat reported or ROUND_WAIT ran out; a seat whose player left the world / the team, or
-- sent nothing for DROP_WAIT, becomes an AI seat ("their POKeMON fight on"). A member whose HOST is gone TAKES OVER its own
-- copy (it becomes a host with the others as AI seats) - nobody's raid ends because someone else dropped.
-- OFFLINE / no team / nobody joined: SOLO - the player + AI partners (RaidState.AI_NAMES), no wire at all.

local RS = require("src.colosseum.plus.raid.RaidState")

local M = {}
M.CALL_WAIT = 25
M.stats = { calls = 0, joins = 0, rounds = 0, sent = 0, got = 0, takeovers = 0, dropped = 0, solo = 0 }
M.session = nil   -- this player's raid (one at a time)
M.lobby = nil     -- the host's lobby while it calls the team
M.invite = nil    -- a call waiting for this player's answer

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function log(fmt, ...) local s = select("#", ...) > 0 and fmt:format(...) or fmt; pcall(function() require("src.core.Logger").info("colosseum+ raid: %s", s) end) end
M.log = log

-- ---- the team (ColoCoop11's CoopTeam end) -----------------------------------------------------------------------------------
function M.CC() return package.loaded["src.colosseum.online.ColoCoop11"] end
function M.team()
  if M.fakeTeam then return M.fakeTeam end
  local CC = M.CC()
  local T = CC and CC.team
  if T and T.myTeam and T:myTeam() then return T end
  return nil
end
function M.mates() local T = M.team(); return T and T:mates() or {} end
function M.me() local T = M.team(); return T and T:me() or nil end
function M.nameOf(pid)
  local CC = M.CC()
  if CC and CC.nameOf then local ok, n = pcall(CC.nameOf, pid); if ok and n then return tostring(n) end end
  return "PLAYER " .. tostring(pid)
end
function M.send(pid, m)
  local T = M.team()
  if not T then return false end
  M.stats.sent = M.stats.sent + 1
  return T:sendTo(pid, m)
end
function M.isMate(pid) for _, p in ipairs(M.mates()) do if p == pid then return true end end return false end

-- ColoCoop11.onMsg: the rd_* messages come here first (installed once, at + boot and before a call)
function M.install()
  local CC = M.CC()
  if not CC or CC._raidWrapped then return CC ~= nil end
  CC._raidWrapped = true
  local o = CC.onMsg
  CC.onMsg = function(co, from, m)
    if type(m) == "table" and type(m.type) == "string" and m.type:sub(1, 3) == "rd_" then
      local ok, err = pcall(M.onMsg, from, m)
      if not ok then log("onMsg %s: %s", tostring(m.type), tostring(err)) end
      return
    end
    return o(co, from, m)
  end
  return true
end

-- ---- a session (host, member or solo) ------------------------------------------------------------------------------------
local S = {}
S.__index = S

function M.newSession(r, seat, role, rid, hostPid)
  local s = setmetatable({ r = r, seat = seat, role = role, rid = rid, hostPid = hostPid, roundAt = now(), lastFrom = {}, sentRounds = {} }, S)
  return s
end
function S:isHost() return self.role == "host" or self.role == "solo" end

-- this seat's battle reports its turn
function S:report(round, dmg, down)
  if self:isHost() then
    RS.report(self.r, round, self.seat, dmg, down)
    self:tick()
  else
    M.send(self.hostPid, { type = "rd_dmg", rid = self.rid, round = round, dmg = dmg, down = down == true })
    self.sentRounds[round] = true
    self.myRep = { round = round, dmg = dmg, down = down }
  end
end

-- the host: resolve the round when ready (or waited long enough); drops become AI seats
function S:tick()
  if not self:isHost() or self.r.state ~= "fight" then return end
  local r = self.r
  local t = now()
  if self.role == "host" then
    for i, seat in ipairs(r.seats) do
      if i ~= self.seat and not seat.ai and not seat.gone then
        local last = self.lastFrom[i] or self.roundAt
        if not M.isMate(seat.pid) or t - last > RS.DROP_WAIT then
          RS.leave(r, i)
          M.stats.dropped = M.stats.dropped + 1
          self.note = ("%s left the raid: their POKeMON fight on."):format(seat.name)
          log("seat %d (%s) dropped", i, seat.name)
        end
      end
    end
  end
  if RS.ready(r) or t - self.roundAt > RS.ROUND_WAIT then
    local dmg, sum = RS.resolve(r)
    self.roundAt = t
    M.stats.rounds = M.stats.rounds + 1
    log("round resolved: -%d -> %d / %d (%s)", sum, r.hp, r.hpMax, r.state)
    self:broadcast()
  end
end

function S:broadcast()
  if self.role ~= "host" then return end
  local w = RS.wire(self.r)
  for i, seat in ipairs(self.r.seats) do
    if i ~= self.seat and seat.pid and not seat.gone then M.send(seat.pid, { type = "rd_state", rid = self.rid, raid = w }) end
  end
end

-- a member: the host left - this copy goes on alone (host + others: AI seats)
function S:takeOver(why)
  if self:isHost() then return end
  for i, seat in ipairs(self.r.seats) do if i ~= self.seat and not seat.ai then RS.leave(self.r, i) end end
  self.role = "solo"
  self.roundAt = now()
  self.note = ("The raid's host %s: the raid goes on with AI partners."):format(why or "left")
  M.stats.takeovers = M.stats.takeovers + 1
  log("member took over (%s)", tostring(why))
  -- this seat already reported the open round? count it again here (the host never resolved it)
  local mr = self.myRep
  if mr and mr.round == self.r.round then RS.report(self.r, mr.round, self.seat, mr.dmg, mr.down) end
  self:tick()
end

function S:memberTick()
  if self.role ~= "member" or self.r.state ~= "fight" then return end
  if not M.isMate(self.hostPid) then self:takeOver("left the world") end
end

function S:leave()
  if self.role == "host" then
    for i, seat in ipairs(self.r.seats) do if i ~= self.seat and seat.pid and not seat.ai then M.send(seat.pid, { type = "rd_bye", rid = self.rid }) end end
  elseif self.role == "member" then
    M.send(self.hostPid, { type = "rd_bye", rid = self.rid })
  end
end

M.S = S

-- ---- the host's lobby ------------------------------------------------------------------------------------------------------
-- open the lobby: the day's boss, the snag rule, the team called (if any)
function M.openLobby(bossId, rule, myName, seed)
  M.install()
  local rid = ("%d_%d"):format(math.floor(now() * 1000) % 100000000, math.random(1000, 9999))
  M.lobby = { rid = rid, boss = bossId, rule = rule or "one", name = myName or "WES", seed = seed or RS.mix(os.time(), rid), joined = {}, asked = {}, at = now(), called = false }
  return M.lobby
end
function M.callTeam()
  local lb = M.lobby
  if not lb then return 0 end
  local n = 0
  for _, pid in ipairs(M.mates()) do
    if not lb.asked[pid] then
      lb.asked[pid] = { at = now() }
      M.send(pid, { type = "rd_call", rid = lb.rid, boss = lb.boss, rule = lb.rule, name = lb.name })
      n = n + 1
    end
  end
  lb.called = true
  lb.callAt = now()
  M.stats.calls = M.stats.calls + 1
  return n
end
function M.lobbyJoined()
  local out = {}
  for pid, j in pairs(M.lobby and M.lobby.joined or {}) do out[#out + 1] = { pid = pid, name = j.name, at = j.at } end
  table.sort(out, function(a, b) return a.at < b.at end)
  return out
end
function M.cancelLobby(why)
  local lb = M.lobby
  if not lb then return end
  for pid in pairs(lb.asked) do M.send(pid, { type = "rd_cancel", rid = lb.rid, why = why or "closed" }) end
  M.lobby = nil
end

-- START: the seats (the host, the mates that joined - at most 3 - or, alone, the AI partners); bossHp = the boss's own max HP
function M.start(bossHp)
  local lb = M.lobby
  if not lb then return nil end
  local seats = { { pid = M.me(), name = lb.name } }
  for _, j in ipairs(M.lobbyJoined()) do
    if #seats < RS.MAX_SEATS then seats[#seats + 1] = { pid = j.pid, name = j.name } end
  end
  local solo = #seats == 1
  if solo then
    for k = 1, 2 do seats[#seats + 1] = { name = require("src.colosseum.PlayerName").fix(RS.AI_NAMES[k]), ai = true } end
    M.stats.solo = M.stats.solo + 1
  end
  local r = RS.new(lb.seed, lb.boss, seats, bossHp, lb.rule)
  if not r then return nil end
  local sess = M.newSession(r, 1, solo and "solo" or "host", lb.rid, M.me())
  local w = RS.wire(r)
  for i, seat in ipairs(r.seats) do
    if i > 1 and seat.pid and not seat.ai then
      sess.lastFrom[i] = now()
      M.send(seat.pid, { type = "rd_go", rid = lb.rid, raid = w, seat = i })
    end
  end
  for pid in pairs(lb.asked) do
    local inRaid = false
    for _, seat in ipairs(r.seats) do if seat.pid == pid then inRaid = true end end
    if not inRaid then M.send(pid, { type = "rd_cancel", rid = lb.rid, why = "full" }) end
  end
  M.lobby = nil
  M.session = sess
  log("raid %s started: %s, %d seats (%s), pool %d", lb.rid, lb.boss, #r.seats, sess.role, r.hpMax)
  if M.onStart then pcall(M.onStart, sess) end
  return sess
end

-- ---- a member's side --------------------------------------------------------------------------------------------------------
function M.answer(ok)
  local iv = M.invite
  if not iv then return end
  M.invite = nil
  if ok then
    M.send(iv.from, { type = "rd_join", rid = iv.rid, name = M.myName and M.myName() or "TRAINER" })
    M.pending = { rid = iv.rid, from = iv.from, at = now(), boss = iv.boss, name = iv.name }
    M.stats.joins = M.stats.joins + 1
  else
    M.send(iv.from, { type = "rd_no", rid = iv.rid, why = "declined" })
  end
end

-- the wire in
function M.onMsg(from, m)
  M.stats.got = M.stats.got + 1
  local t = m.type
  local sess = M.session
  -- the host's side
  if t == "rd_join" and M.lobby and m.rid == M.lobby.rid and M.lobby.asked[from] then
    local n = 0
    for _ in pairs(M.lobby.joined) do n = n + 1 end
    if n >= RS.MAX_SEATS - 1 then M.send(from, { type = "rd_cancel", rid = m.rid, why = "full" }); return end
    M.lobby.joined[from] = { name = tostring(m.name or M.nameOf(from)):sub(1, 16), at = now() }
    return
  elseif t == "rd_no" and M.lobby and m.rid == M.lobby.rid then
    if M.lobby.asked[from] then M.lobby.asked[from].no = true end
    return
  elseif t == "rd_dmg" and sess and sess.role == "host" and m.rid == sess.rid then
    local seat = RS.seatOf(sess.r, from)
    if seat then
      sess.lastFrom[seat] = now()
      RS.report(sess.r, tonumber(m.round), seat, tonumber(m.dmg), m.down == true)
      sess:tick()
    end
    return
  elseif t == "rd_bye" and sess and m.rid == sess.rid then
    if sess.role == "host" then
      local seat = RS.seatOf(sess.r, from)
      if seat then RS.leave(sess.r, seat); sess.note = ("%s left the raid: their POKeMON fight on."):format(sess.r.seats[seat].name); sess:tick() end
    elseif sess.role == "member" and from == sess.hostPid then
      sess:takeOver("left the raid")
    end
    return
  end
  -- a member's side
  if t == "rd_call" then
    if sess or M.lobby or M.busy and M.busy() then M.send(from, { type = "rd_no", rid = m.rid, why = "busy" }); return end
    if not RS.BY_ID[m.boss] then return end
    M.invite = { rid = m.rid, from = from, boss = m.boss, rule = m.rule, name = tostring(m.name or M.nameOf(from)):sub(1, 16), at = now() }
    if M.onInvite then pcall(M.onInvite, M.invite) end
  elseif t == "rd_cancel" then
    if M.invite and M.invite.rid == m.rid then M.invite = nil end
    if M.pending and M.pending.rid == m.rid then M.pending = nil; M.lastNote = m.why == "full" and "The raid was full." or "The raid was called off." end
  elseif t == "rd_go" and M.pending and m.rid == M.pending.rid and from == M.pending.from then
    local r = RS.fromWire(m.raid)
    local seat = tonumber(m.seat)
    if not (r and seat and r.seats[seat]) then return end
    M.pending = nil
    local s2 = M.newSession(r, seat, "member", m.rid, from)
    M.session = s2
    log("joined raid %s as seat %d", m.rid, seat)
    if M.onStart then pcall(M.onStart, s2) end
  elseif t == "rd_state" and sess and sess.role == "member" and m.rid == sess.rid and from == sess.hostPid then
    local r = RS.fromWire(m.raid)
    if r then
      if #r.seats ~= #sess.r.seats then return end
      sess.r = r
      sess.roundAt = now()
    end
  end
end

-- every frame (the raid's battle update / the field panels)
function M.tick()
  if not (M.CC() and M.CC()._raidWrapped) then M.install() end
  local sess = M.session
  if sess then
    if sess:isHost() then sess:tick() else sess:memberTick() end
  end
  local iv = M.invite
  if iv and now() - iv.at > M.CALL_WAIT then M.invite = nil end
  if M.pending and now() - M.pending.at > M.CALL_WAIT + 20 then M.pending = nil; M.lastNote = "The raid's host didn't start in time." end
end

function M.finish()
  local s = M.session
  M.session = nil
  return s
end

return M
