-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CO-OP TEAMS: A WORLD SERVICE (online round 11; game-neutral).
--
-- Registered on a world's host as "coop" (src/online/world/WorldHost
-- registerService: a Colosseum-hosted world by ColoCoop11, the launcher's hub
-- world and the Link Hub server's by one line in src/online/hub/WorldEmbed).
-- Members who can play co-op open it; the service keeps the TEAMS and carries
-- the team's own messages, so nothing else in the world protocol changes.
--
-- A TEAM = { leader = pid, members = { pid = true }, max, anyStarts }.
--   * CO-OP ON / OFF: a member makes a team with themselves as its leader
--     (opts.hostPid set = only that pid may: a world a player's game hosts,
--     whose own player is pid 1; a hub world leaves it nil: any member leads
--     their own team)
--   * INVITE: the leader asks a member (who has the service open, is in no
--     team, while the team has room); the member ACCEPTS or DECLINES within
--     INVITE_TTL seconds
--   * REMOVE (leader), LEAVE (member), the leader leaving / turning it off
--     ends the team
--   * anyStarts: may any member (not only the leader) call the team into a
--     battle (the leader's setting)
--   * TO: a message for one member of the sender's own team (the co-op
--     battle's traffic), passed on as tm_msg { from, m }
--
-- member -> service:  tm_on { max, anyStarts }  tm_off  tm_set { anyStarts }
--                     tm_invite { to }  tm_answer { leader, ok }  tm_remove { pid }
--                     tm_leave  tm_to { to, m }
-- service -> member:  tm_hi { you, hostPid }  tm_state { teams = { { leader, members = {pid},
--                     max, anyStarts } } }  tm_asked { leader, name, n, max }
--                     tm_note { text, code }  tm_msg { from, m }
-- No game data in this file.

local S = {}

S.NAME = "coop"
S.MAX_TEAM = 4
S.INVITE_TTL = 30
S.MAX_PER_UPDATE = 64
S.MAX_MSG = 60000 -- the longest tm_to payload string (CoopWire)

function S.new(opts)
  opts = opts or {}
  local svc = { members = {}, teams = {}, invites = {}, hostPid = opts.hostPid, clock = opts.clock or os.time, stats = { msgs = 0, relayed = 0, refused = 0 } }

  local function send(pid, msg)
    local m = svc.members[pid]
    if m and not m.ch.closed then m.ch:send(msg) end
  end
  local function note(pid, text, code) send(pid, { type = "tm_note", text = text, code = code }) end
  local function teamOf(pid)
    for leader, t in pairs(svc.teams) do
      if leader == pid or t.members[pid] then return t end
    end
    return nil
  end
  svc.teamOf = teamOf
  local function size(t) local n = 1 for _ in pairs(t.members) do n = n + 1 end return n end
  svc.size = size

  -- priv2: per viewer - teams and members the viewer can't see (host.vis,
  -- WorldVis view modes / blocks) are left out; your own team's leader always shows
  local function state(viewer)
    local vis = svc.host and svc.host.vis
    local function sees(pid) return not (vis and viewer) or pid == viewer or vis:canSeePid(viewer, pid) end
    local list = {}
    for leader, t in pairs(svc.teams) do
      local mine = viewer ~= nil and (leader == viewer or t.members[viewer])
      if mine or sees(leader) then
        local mem = {}
        for pid in pairs(t.members) do if sees(pid) then mem[#mem + 1] = pid end end
        table.sort(mem)
        list[#list + 1] = { leader = leader, members = mem, max = t.max, anyStarts = t.anyStarts or nil }
      end
    end
    table.sort(list, function(a, b) return a.leader < b.leader end)
    return { type = "tm_state", teams = list }
  end
  svc.stateFor = state
  local function broadcast()
    for pid in pairs(svc.members) do send(pid, state(pid)) end -- priv2: each member its own view
  end

  local function endTeam(leader, why)
    local t = svc.teams[leader]
    if not t then return end
    svc.teams[leader] = nil
    for pid in pairs(t.members) do note(pid, why, "ended") end
    for to, inv in pairs(svc.invites) do if inv.leader == leader then svc.invites[to] = nil end end
  end

  local function drop(pid, why)
    local t = teamOf(pid)
    if t then
      if t.leader == pid then endTeam(pid, why or "The co-op team ended: its leader left.")
      else
        t.members[pid] = nil
        note(t.leader, (svc.members[pid] and svc.members[pid].name or "A member") .. " left the co-op team.", "left")
      end
    end
    svc.invites[pid] = nil
    for to, inv in pairs(svc.invites) do if inv.leader == pid then svc.invites[to] = nil end end
  end

  local H = {}
  function H.tm_on(pid, msg)
    if svc.hostPid and pid ~= svc.hostPid then return note(pid, "Only the world's host can turn on co-op here.", "host") end
    local t = teamOf(pid)
    if t and t.leader ~= pid then return note(pid, "You're on someone else's co-op team: leave it first.", "busy") end
    local max = math.floor(tonumber(msg.max) or 2)
    if max < 2 then max = 2 elseif max > S.MAX_TEAM then max = S.MAX_TEAM end
    if t then t.max, t.anyStarts = max, msg.anyStarts == true
    else svc.teams[pid] = { leader = pid, members = {}, max = max, anyStarts = msg.anyStarts == true } end
    broadcast()
  end
  function H.tm_off(pid)
    if not svc.teams[pid] then return end
    endTeam(pid, "The co-op team ended: its leader turned co-op off.")
    broadcast()
  end
  function H.tm_set(pid, msg)
    local t = svc.teams[pid]
    if not t then return end
    if msg.anyStarts ~= nil then t.anyStarts = msg.anyStarts == true end
    if tonumber(msg.max) then t.max = math.max(math.max(2, size(t)), math.min(S.MAX_TEAM, math.floor(tonumber(msg.max)))) end
    broadcast()
  end
  function H.tm_invite(pid, msg)
    local t = svc.teams[pid]
    local to = tonumber(msg.to)
    if not t then return note(pid, "Turn co-op on first.", "off") end
    if not (to and svc.members[to]) or to == pid then return note(pid, "That player can't play co-op (their game has no co-op).", "nocoop") end
    if svc.host and svc.host.vis and not svc.host.vis:canSeePid(pid, to) then return note(pid, "That player can't play co-op (their game has no co-op).", "nocoop") end -- priv1: a hidden player looks like any other "no"
    if teamOf(to) then return note(pid, ("%s is already on a co-op team."):format(svc.members[to].name), "taken") end
    if size(t) >= t.max then return note(pid, "Your co-op team is full.", "full") end
    if svc.invites[to] then return note(pid, ("%s has an invite to answer already."):format(svc.members[to].name), "pending") end
    svc.invites[to] = { leader = pid, at = svc.clock() }
    send(to, { type = "tm_asked", leader = pid, name = svc.members[pid].name, n = size(t), max = t.max })
    note(pid, ("Invited %s to your co-op team."):format(svc.members[to].name), "invited")
  end
  function H.tm_answer(pid, msg)
    local inv = svc.invites[pid]
    if not inv or inv.leader ~= tonumber(msg.leader) then return end
    svc.invites[pid] = nil
    local t = svc.teams[inv.leader]
    local name = svc.members[pid] and svc.members[pid].name or "?"
    if msg.ok ~= true then return note(inv.leader, ("%s declined the co-op invite."):format(name), "declined") end
    if not t then return note(pid, "That co-op team has ended.", "ended") end
    if teamOf(pid) then return note(pid, "You're on a co-op team already.", "busy") end
    if size(t) >= t.max then note(pid, "That co-op team is full now.", "full"); return note(inv.leader, ("%s accepted, but the team is full."):format(name), "full") end
    t.members[pid] = true
    note(inv.leader, ("%s joined your co-op team!"):format(name), "joined")
    broadcast()
  end
  function H.tm_remove(pid, msg)
    local t = svc.teams[pid]
    local who = tonumber(msg.pid)
    if not (t and who and t.members[who]) then return end
    t.members[who] = nil
    note(who, "You were taken off the co-op team.", "removed")
    broadcast()
  end
  function H.tm_leave(pid)
    local t = teamOf(pid)
    if t and t.leader ~= pid then
      t.members[pid] = nil
      note(t.leader, ((svc.members[pid] and svc.members[pid].name) or "A member") .. " left the co-op team.", "left")
      broadcast()
    end
  end
  function H.tm_to(pid, msg)
    local to = tonumber(msg.to)
    local t = teamOf(pid)
    if not (t and to and to ~= pid and (to == t.leader or t.members[to])) then svc.stats.refused = svc.stats.refused + 1; return end
    if type(msg.m) ~= "table" then return end
    send(to, { type = "tm_msg", from = pid, m = msg.m })
    svc.stats.relayed = svc.stats.relayed + 1
  end

  function svc.open(ch, member)
    local pid = member and member.pid or (#svc.members + 1)
    local old = svc.members[pid]
    if old and old.ch ~= ch then pcall(old.ch.close, old.ch) end
    svc.members[pid] = { ch = ch, name = member and member.name or "?" }
    ch:send({ type = "tm_hi", you = pid, hostPid = svc.hostPid })
    ch:send(state(pid)) -- priv2: its own view
  end

  -- priv2: WorldVis says a pair stopped / started seeing each other: two
  -- teammates who can't see each other any more are split (the non-leader
  -- leaves; it reads like any other change), and every list is re-sent
  function svc.onVisibility(a, b, visible)
    if not visible then
      local t = teamOf(a)
      if t and t == teamOf(b) then
        local out = (t.leader == a) and b or a
        if t.leader ~= out then
          t.members[out] = nil
          note(out, "The co-op team changed: you're on your own again.", "removed")
        end
      end
      if svc.invites[a] and svc.invites[a].leader == b then svc.invites[a] = nil end
      if svc.invites[b] and svc.invites[b].leader == a then svc.invites[b] = nil end
    end
    svc.dirty = true -- re-sent once on the next update (a refresh can move many pairs at once)
  end

  function svc.update()
    local now = svc.clock()
    if svc.dirty then svc.dirty = nil broadcast() end -- priv2
    for pid, m in pairs(svc.members) do
      local msgs = m.ch:poll()
      for i = 1, math.min(#msgs, S.MAX_PER_UPDATE) do
        local msg = msgs[i]
        local h = type(msg) == "table" and H[msg.type]
        if h then svc.stats.msgs = svc.stats.msgs + 1; pcall(h, pid, msg) end
      end
      if m.ch.closed then
        svc.members[pid] = nil
        drop(pid)
        broadcast()
      end
    end
    for to, inv in pairs(svc.invites) do
      if now - inv.at > S.INVITE_TTL then
        svc.invites[to] = nil
        note(inv.leader, ("%s didn't answer the co-op invite."):format(svc.members[to] and svc.members[to].name or "?"), "expired")
        send(to, { type = "tm_note", text = "The co-op invite ran out.", code = "expired", leader = inv.leader })
      end
    end
  end

  function svc.close()
    for _, m in pairs(svc.members) do pcall(m.ch.close, m.ch) end
    svc.members, svc.teams, svc.invites = {}, {}, {}
  end

  return svc
end

-- register on a WorldHost (idempotent); opts as S.new
function S.register(host, opts)
  if not (host and host.registerService) then return nil end
  if host.services and host.services[S.NAME] then return host.services[S.NAME] end
  local svc = S.new(opts)
  svc.host = host -- priv1: co-op invites follow the host's view modes (host.vis, WorldVis)
  host:registerService(S.NAME, svc)
  return svc
end

return S
