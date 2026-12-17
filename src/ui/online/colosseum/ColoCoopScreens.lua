-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE CO-OP WINDOWS (online round 11), on ColoOnline's window stack like the
-- other online windows (ColoScreens): every row is reached with the pad's
-- d-pad / stick + A / B, or the arrow keys + Enter / Esc (no mouse needed;
-- a tap works too).
--
--   team     LINK > CO-OP TEAM: CO-OP ON / OFF, the team (A on a member:
--            REMOVE), INVITE A PLAYER, ANY MEMBER STARTS, TEAM SIZE, LEAVE
--            THE TEAM, HOW IT WORKS
--   pick     the world's players who can be invited
--   member   a member's REMOVE / BACK
--   asked    "<name> asks you onto their CO-OP TEAM": ACCEPT / DECLINE (B = decline)
--   call     "<name> is starting a battle! JOIN BATTLE?": JOIN / NO THANKS, a countdown
--   wait     "Joining <name>'s battle..." until the battle opens

local U = require("src.ui.online.colosseum.ColoUi")

local S = {}

local function now() return love.timer.getTime() end
local function CC() return require("src.colosseum.online.ColoCoop11") end
local function Base() return require("src.ui.online.colosseum.ColoScreens") end

local function new(kind, t)
  t = t or {}
  t.kind, t.modal, t.t0, t.sel = kind, true, now(), t.sel or 1
  return t
end

local function listTap(self, co, x, y, rows, button)
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      if self.sel == r.i then button(self, co, "a") else self.sel = r.i end
      return true
    end
  end
  return false
end

S.HELP = "CO-OP: the team's leader turns it on and invites players in the world (walk up + A on a player, or here). " ..
  "When a team member's game starts a trainer battle, the others are asked JOIN BATTLE?: the first to join fights beside " ..
  "them with their own POKeMON (up to 3 each), choosing their own moves. The starting player's game runs the foe and the " ..
  "result. Every SHADOW POKeMON is there once per player: each snags their own one with their own balls into their own save. Each game keeps its own POKeMON's EXP and prize money."

-- ---------------------------------------------------------------- the team window
function S.team()
  local self = new("coopteam", {})
  local function rows(co)
    local cc = CC()
    local T = cc.team
    local out = {}
    local c = co:world().client()
    if not (c and c.state == "in") then
      out[#out + 1] = { label = "JOIN OR HOST A WORLD FIRST", disabled = true }
    elseif not (T and T:available()) then
      out[#out + 1] = { label = "THIS WORLD HAS NO CO-OP", disabled = true }
      out[#out + 1] = { label = "WHY?", act = function(c2) c2:push(Base().info("CO-OP", "The world's host runs an older Link Hub without the co-op service. Ask them to update the game / hub.")) end }
    else
      local team = T:myTeam()
      local lead = T:isLeader()
      local hostOnly = cc.hostOnly()
      if not team then
        out[#out + 1] = { label = "CO-OP", value = "OFF", valueColor = U.DIM, disabled = hostOnly,
                          act = function(c2) T:on(cc.wantMax or 2, cc.wantAny == true); c2:note("CO-OP is on: invite players to your team.") end }
        if hostOnly then out[#out + 1] = { label = "ONLY THE HOST TURNS IT ON", disabled = true } end
      else
        if lead then
          out[#out + 1] = { label = "CO-OP", value = "ON", valueColor = U.GREEN,
                            act = function(c2) T:off(); c2:note("CO-OP is off.") end }
        else
          out[#out + 1] = { label = "LEADER", value = tostring(c:nameOf(team.leader) or "?"), disabled = true }
        end
        out[#out + 1] = { label = ("TEAM %d/%d"):format(T:size(team), tonumber(team.max) or 2), disabled = true }
        for _, pid in ipairs(team.members or {}) do
          local name = tostring(c:nameOf(pid) or "?")
          local mine = pid == T:me()
          out[#out + 1] = { label = "  " .. name .. (mine and " (YOU)" or ""), value = (lead and not mine) and "A: REMOVE" or nil,
                            disabled = not lead or mine,
                            act = function(c2) c2:push(S.member(pid, name)) end }
        end
        if lead then
          out[#out + 1] = { label = "INVITE A PLAYER", disabled = T:size(team) >= (tonumber(team.max) or 2),
                            act = function(c2) c2:push(S.pick()) end }
          out[#out + 1] = { label = "ANY MEMBER STARTS", value = team.anyStarts and "YES" or "NO",
                            valueColor = team.anyStarts and U.GREEN or U.DIM,
                            act = function() cc.wantAny = not team.anyStarts; T:set(cc.wantAny) end }
          out[#out + 1] = { label = "TEAM SIZE", value = tostring(team.max or 2),
                            act = function() local m = (tonumber(team.max) or 2) % 4 + 1; if m < 2 then m = 2 end
                              if m < T:size(team) then m = T:size(team) end
                              cc.wantMax = m; T:set(nil, m) end }
        else
          out[#out + 1] = { label = "LEAVE THE TEAM", act = function(c2) T:leave(); c2:note("You left the co-op team.") end }
        end
      end
    end
    out[#out + 1] = { label = "HOW CO-OP WORKS", act = function(c2) c2:push(Base().info("CO-OP", S.HELP)) end }
    out[#out + 1] = { label = "BACK", act = function(c2) c2:pop(self) end }
    return out
  end
  self.rows = rows
  local function button(_, co, b) Base().listButton(self, co, b, rows(co)) end
  self.button = button
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co), button) end
  function self.draw(_, co, ctx)
    local list = rows(co)
    if self.sel > #list then self.sel = #list end
    local x0, y0, x1 = U.space(ctx)
    local w = math.min(440, x1 - x0 - 40)
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 40), w, "CO-OP TEAM", list, self.sel, now() - self.t0, { visible = 10 })
    local nt = co:noteText()
    if nt then U.text(ctx, U.fit(ctx, nt, x1 - x0 - 60), x0 + 30, 420, U.GOLD) end
  end
  return self
end

-- ---------------------------------------------------------------- who can be invited
function S.pick()
  local self = new("cooppick", {})
  local function rows(co)
    local out = {}
    local T = CC().team
    local c = co:world().client()
    if c and c.state == "in" and T then
      local pids = {}
      for pid in pairs(c.members) do if pid ~= c.you then pids[#pids + 1] = pid end end
      table.sort(pids)
      for _, pid in ipairs(pids) do
        local m = c.members[pid]
        local taken = T:teamOf(pid) ~= nil
        local can = CC().canPlay(m)
        out[#out + 1] = { label = tostring(m.name), value = taken and "ON A TEAM" or (can and "" or "NO CO-OP"),
                          disabled = taken or not can,
                          act = function(c2) T:invite(pid); c2:pop(self) end }
      end
    end
    if #out == 0 then out[#out + 1] = { label = "NOBODY TO INVITE", disabled = true } end
    out[#out + 1] = { label = "BACK", act = function(c2) c2:pop(self) end }
    return out
  end
  self.rows = rows
  local function button(_, co, b) Base().listButton(self, co, b, rows(co)) end
  self.button = button
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co), button) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = math.min(420, x1 - x0 - 40)
    self.rects = U.list(ctx, (640 - w) / 2, math.max(y0 + 20, 50), w, "INVITE TO CO-OP", rows(co), self.sel, now() - self.t0, { visible = 9 })
  end
  return self
end

-- ---------------------------------------------------------------- a member: remove
function S.member(pid, name)
  local self = new("coopmember", {})
  local rows = {
    { label = "REMOVE FROM TEAM", act = function(c) CC().team:remove(pid); c:pop(self); c:note(("%s was taken off the team."):format(tostring(name))) end },
    { label = "BACK", act = function(c) c:pop(self) end },
  }
  self.rows = function() return rows end
  local function button(_, co, b) Base().listButton(self, co, b, rows) end
  self.button = button
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows, button) end
  function self.draw(_, co, ctx)
    local w = 360
    self.rects = U.list(ctx, (640 - w) / 2, 150, w, tostring(name), rows, self.sel, now() - self.t0)
  end
  return self
end

-- a yes / no window with a title and an optional countdown; onAnswer(co, ok) once
local function yesNo(kind, title, yes, no, ttl, onAnswer)
  local self = new(kind, { title = title })
  local answered = false
  local function answer(co, ok)
    if answered then return end
    answered = true
    co:pop(self)
    onAnswer(co, ok)
  end
  local rows = { { label = yes, act = function(c) answer(c, true) end }, { label = no, act = function(c) answer(c, false) end } }
  self.rows = function() return rows end
  self.answer = answer
  local function button(_, co, b)
    if b == "b" then co:sound("cancel"); return answer(co, false) end
    Base().listButton(self, co, b, rows)
  end
  self.button = button
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows, button) end
  function self.update(_, co)
    if ttl and now() - self.t0 > ttl then answer(co, false) end
  end
  function self.draw(_, co, ctx)
    local x0, _, x1 = U.space(ctx)
    local w = math.min(480, x1 - x0 - 24)
    local t = self.title
    if ttl then t = ("%s (%d)"):format(t, math.max(0, math.ceil(ttl - (now() - self.t0)))) end
    local lines = U.wrap(ctx, t, w - 50)
    local lh = U.lineHeight(ctx) + 2
    local x, y = (640 - w) / 2, 110
    local h = 20 + #lines * lh
    U.window(ctx, x, y, w, h, now() - self.t0)
    for i, l in ipairs(lines) do U.text(ctx, l, x + 22, y + 10 + (i - 1) * lh, U.GOLD) end
    self.rects = U.list(ctx, x, y + h + 4, w, nil, rows, self.sel, now() - self.t0)
  end
  return self
end
S.yesNo = yesNo

function S.asked(leader, name, onAnswer)
  local s = yesNo("coopasked", ("%s asks you onto their CO-OP TEAM."):format(tostring(name)), "ACCEPT", "DECLINE", 30, onAnswer)
  s.leader = leader
  return s
end

function S.call(from, name, ttl, onAnswer)
  local s = yesNo("coopcall", ("%s is starting a battle! JOIN BATTLE?"):format(tostring(name)), "JOIN", "NO THANKS", ttl, onAnswer)
  s.from = from
  return s
end

function S.wait(name, onCancel)
  local self = new("coopwait", {})
  local rows = { { label = "CANCEL", act = function(c) c:pop(self); if onCancel then onCancel(c) end end } }
  self.rows = function() return rows end
  local function button(_, co, b)
    if b == "b" then co:pop(self); if onCancel then onCancel(co) end; return end
    Base().listButton(self, co, b, rows)
  end
  self.button = button
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows, button) end
  function self.draw(_, co, ctx)
    local w = 440
    local dots = ("."):rep(1 + math.floor((now() - self.t0) * 2) % 3)
    self.rects = U.list(ctx, (640 - w) / 2, 140, w, U.fit(ctx, ("Joining %s's battle%s"):format(tostring(name), dots), w - 40),
                        rows, self.sel, now() - self.t0)
  end
  return self
end

return S
