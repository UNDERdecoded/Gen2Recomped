-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CO-OP TEAMS: THIS PLAYER'S END (online round 11; game-neutral).
--
-- One per world session: opens the world's "coop" service (CoopService) on a
-- WorldClient once the client is in, keeps the teams the service reports and
-- turns the service's messages into events for the game's overlay:
--
--   T.new(client) -> team end       T:update() every frame
--   T:available()                   the world has the service (an old hub: false)
--   T:on(max, anyStarts) / T:off() / T:set(anyStarts)
--   T:invite(pid) / T:answer(leader, ok) / T:remove(pid) / T:leave()
--   T:myTeam() -> { leader, members = {pid...}, max, anyStarts } | nil
--   T:isLeader(), T:teamOf(pid), T:mates() -> { pid, ... } (my team, not me)
--   T:canStart()                    may this player call the team into a battle
--   T:sendTo(pid, m)                a team message (the co-op battle's)
--   T:events() -> { { kind = "asked" | "note" | "msg" | "state", ... } }
-- No game data in this file.

local T = {}
T.__index = T

T.SERVICE = "coop"

function T.new(client)
  local self = setmetatable({ client = client, teams = {}, queue = {}, opened = false, stats = { sent = 0, got = 0 } }, T)
  return self
end

function T:available()
  local c = self.client
  return c ~= nil and c.state == "in" and c.hasService ~= nil and c:hasService(T.SERVICE) == true
end

function T:push(ev) self.queue[#self.queue + 1] = ev end
function T:events() local q = self.queue; self.queue = {}; return q end

function T:open()
  if self.ch or not self:available() then return end
  local me = self
  self.ch = self.client:openService(T.SERVICE, function(ch, why)
    if not ch then me.failed = tostring(why or "closed") end
  end)
  self.opened = self.ch ~= nil
end

function T:send(msg)
  if self.ch and not self.ch.closed then self.ch:send(msg); self.stats.sent = self.stats.sent + 1; return true end
  return false
end

function T:update()
  if not self.ch then self:open() end
  local ch = self.ch
  if not ch then return end
  -- (no ch:update here: it pumps the whole world, which ColoWorld.tick already does each frame)
  for _, msg in ipairs(ch:poll() or {}) do
    if type(msg) == "table" then
      self.stats.got = self.stats.got + 1
      if msg.type == "tm_hi" then self.you, self.hostPid = tonumber(msg.you), tonumber(msg.hostPid)
      elseif msg.type == "tm_state" then
        self.teams = type(msg.teams) == "table" and msg.teams or {}
        self:push({ kind = "state" })
      elseif msg.type == "tm_asked" then
        self:push({ kind = "asked", leader = tonumber(msg.leader), name = tostring(msg.name or "?"), n = msg.n, max = msg.max })
      elseif msg.type == "tm_note" then
        self:push({ kind = "note", text = tostring(msg.text or ""), code = msg.code, leader = tonumber(msg.leader) })
      elseif msg.type == "tm_msg" then
        self:push({ kind = "msg", from = tonumber(msg.from), m = msg.m })
      end
    end
  end
  if ch.closed and not self.lost then
    self.lost = true
    self.teams = {}
    self:push({ kind = "state" })
  end
end

function T:me() return self.you or (self.client and self.client.you) end

function T:teamOf(pid)
  for _, t in ipairs(self.teams or {}) do
    if t.leader == pid then return t end
    for _, m in ipairs(t.members or {}) do if m == pid then return t end end
  end
  return nil
end
function T:myTeam() return self:teamOf(self:me()) end
function T:isLeader() local t = self:myTeam(); return t ~= nil and t.leader == self:me() end
function T:size(t) t = t or self:myTeam(); return t and (1 + #(t.members or {})) or 0 end

function T:mates()
  local t = self:myTeam()
  local out = {}
  if not t then return out end
  local me = self:me()
  if t.leader ~= me then out[#out + 1] = t.leader end
  for _, m in ipairs(t.members or {}) do if m ~= me then out[#out + 1] = m end end
  return out
end

function T:canStart()
  local t = self:myTeam()
  if not t or #self:mates() == 0 then return false end
  return t.leader == self:me() or t.anyStarts == true
end

function T:on(max, anyStarts) return self:send({ type = "tm_on", max = max or 2, anyStarts = anyStarts == true }) end
function T:off() return self:send({ type = "tm_off" }) end
function T:set(anyStarts, max) return self:send({ type = "tm_set", anyStarts = anyStarts, max = max }) end
function T:invite(pid) return self:send({ type = "tm_invite", to = pid }) end
function T:answer(leader, ok) return self:send({ type = "tm_answer", leader = leader, ok = ok == true }) end
function T:remove(pid) return self:send({ type = "tm_remove", pid = pid }) end
function T:leave() return self:send({ type = "tm_leave" }) end
function T:sendTo(pid, m) return self:send({ type = "tm_to", to = pid, m = m }) end

function T:close()
  if self.ch and self.ch.close then pcall(self.ch.close, self.ch) end
  self.ch = nil
end

return T
