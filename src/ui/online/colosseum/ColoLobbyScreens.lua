-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LINK LOBBY'S WINDOWS AT PYRITE COLOSSEUM'S COUNTER (online round 4).
--
-- Same contract as ColoScreens / ColoLinkScreens (ColoOnline's window stack,
-- the 640 x 480 space, the disc's window piece, hand and font through
-- ColoUi). The words are the disc's (ColoLobby.line: the receptionist's
-- welcome line, the trade menu's TRADE / CANCEL, the Battle Mode menu's
-- SINGLE / DOUBLE BATTLE, its colosseum names and level rules); the
-- partner prompt ("Who?") is ours: the disc has no such line.
--
--   counter   the welcome line; TRADE / SINGLE BATTLE / DOUBLE BATTLE / CANCEL
--   partner   the world's players in this room
--   stage     "Which COLOSSEUM do you want to battle in?" (the host's stage)
--   rule      "Choose the rules.": Max. Lv 50 / Max. Lv 100
-- then ColoOnline:invite(pid, name, mode, format, { stage, lv }).

local U = require("src.ui.online.colosseum.ColoUi")
local function Lobby() return require("src.colosseum.online.ColoLobby") end

local S = {}

local function now() return love.timer.getTime() end
local function new(kind, t)
  t = t or {}
  t.kind, t.modal, t.t0, t.sel = kind, true, now(), t.sel or 1
  return t
end
local function step(sel, n, d) return ((sel - 1 + d) % math.max(1, n)) + 1 end

local function listButton(self, co, b, rows)
  if b == "up" then self.sel = step(self.sel, #rows, -1); co:sound("move")
  elseif b == "down" then self.sel = step(self.sel, #rows, 1); co:sound("move")
  elseif b == "a" then
    local r = rows[self.sel]
    if r and not r.disabled and r.act then co:sound("decide"); r.act(co, r)
    elseif r and r.disabled then co:sound("cancel") end
  elseif b == "b" and self.onBack then co:sound("cancel"); self.onBack(co)
  -- round 7: L / R page a long list (pads' shoulders, Q / E / PageUp / PageDown)
  elseif (b == "l" or b == "r") and #rows > 0 then
    self.sel = math.max(1, math.min(#rows, self.sel + (b == "l" and -8 or 8))); co:sound("move")
  end
end

local function listTap(self, co, x, y, rows)
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      if self.sel == r.i then listButton(self, co, "a", rows) else self.sel = r.i end
      return true
    end
  end
  return false
end

-- the message box under the list: the disc's line, wrapped
local function lineBox(ctx, text, t)
  if not text or text == "" then return end
  local x0, _, x1, y1 = U.space(ctx)
  local w = math.min(600, x1 - x0 - 24)
  local x = (640 - w) / 2
  local lines = U.wrap(ctx, text, w - 48)
  local lh = U.lineHeight(ctx) + 4
  local h = 24 + math.min(4, #lines) * lh
  local y = math.min(480, y1) - h - 14
  U.window(ctx, x, y, w, h, t)
  for i = 1, math.min(4, #lines) do U.text(ctx, lines[i], x + 24, y + 12 + (i - 1) * lh, U.WHITE) end
end

-- the closing: every lobby window off the stack, the receptionist back to her post
local function closeAll(co)
  for i = #co.stack, 1, -1 do
    local s = co.stack[i]
    if s.lobby then co:pop(s) end
  end
  local npc = co.lobbyNpc
  if npc and npc.homeFacing then npc.facing = npc.homeFacing end
  co.lobbyNpc = nil
end
S.closeAll = closeAll

-- ---------------------------------------------------------------- the counter
function S.counter(npc)
  local self = new("lobby", { lobby = true })
  local greeting
  local rows
  local function build(co)
    if rows then return rows end
    co.lobbyNpc = npc
    local raw = co.discLineRaw and co:discLineRaw(Lobby().GREETING, Lobby().ROOM)
    greeting = raw and Lobby().clean(raw):gsub("^:%s*", "") or "Welcome to PYRITE COLOSSEUM!"
    rows = {
      { label = Lobby().line(co, "trade"), act = function(c) c:push(S.partner("trade")) end },
      { label = Lobby().line(co, "single"), act = function(c) c:push(S.partner("battle", "single")) end },
      { label = Lobby().line(co, "double"), act = function(c) c:push(S.partner("battle", "double")) end },
      { label = Lobby().line(co, "cancel"), act = function(c) closeAll(c) end },
    }
    return rows
  end
  self.rows = function(co) return build(co) end
  self.onBack = function(c) closeAll(c) end
  function self.button(_, co, b) listButton(self, co, b, build(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, build(co)) end
  function self.draw(_, co, ctx)
    local r = build(co)
    local x0, y0, x1 = U.space(ctx)
    local w = 300
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 40), w, nil, r, self.sel, now() - self.t0)
    -- the line under the list: the welcome, or the battle style's own description
    local text = greeting
    if self.sel == 2 then text = Lobby().line(co, "singleDesc") elseif self.sel == 3 then text = Lobby().line(co, "doubleDesc") end
    lineBox(ctx, text, now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- a player in this room
function S.partner(mode, format)
  local self = new("lobby_partner", { lobby = true, mode = mode, format = format })
  local function rows(co)
    local out = {}
    local c = co:world().client()
    local f = co:field()
    local room = f and require("src.colosseum.online.ColoPos").roomOf(f)
    if c and c.state == "in" then
      for _, p in ipairs(Lobby().partners(c.members, c.you, room)) do
        out[#out + 1] = { label = p.name, act = function(c2)
          if mode == "trade" then closeAll(c2); c2:invite(p.pid, p.name, "trade")
          else c2:push(S.stage(p.pid, p.name, format)) end
        end }
      end
    end
    if #out == 0 then out[#out + 1] = { label = "(no one here yet)", disabled = true } end
    out[#out + 1] = { label = Lobby().line(co, "cancel"), act = function(c2) c2:pop(self) end }
    return out
  end
  self.rows = rows
  self.onBack = function(c) c:pop(self) end
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co)) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 340
    local title = mode == "trade" and Lobby().line(co, "trade") or Lobby().line(co, format == "single" and "single" or "double")
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 40), w, title, rows(co), self.sel, now() - self.t0, { visible = 7 })
    lineBox(ctx, "Who do you want to link with?", now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- the host's colosseum
function S.stage(pid, name, format)
  local self = new("lobby_stage", { lobby = true })
  local list
  local function rows(co)
    if list then return list end
    list = {}
    local f = co:field()
    local okD, d = pcall(function() return require("src.colosseum.battle.BattleApp").data(f) end)
    local fields = okD and d and d.b18 and d.b18.fields
    local nameOf = function(id, file)
      local raw = co.discLineRaw and co:discLineRaw(id, file or "system_tool")
      return raw and Lobby().clean(raw, true) or nil
    end
    for _, s in ipairs(Lobby().stages(fields, nameOf)) do
      list[#list + 1] = { label = s.name, act = function(c) c:push(S.rule(pid, name, format, s.id)) end }
    end
    if #list == 0 then
      list[#list + 1] = { label = "(the battle data is missing)", disabled = true }
    end
    list[#list + 1] = { label = Lobby().line(co, "cancel"), act = function(c) c:pop(self) end }
    return list
  end
  self.rows = rows
  self.onBack = function(c) c:pop(self) end
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co)) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 380
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 40), w, nil, rows(co), self.sel, now() - self.t0, { visible = 8 })
    lineBox(ctx, Lobby().line(co, "whichColo"), now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- the level rule
function S.rule(pid, name, format, stage)
  local self = new("lobby_rule", { lobby = true })
  -- round 5: the entry is refused, as the Battle Mode does, when a POKeMON
  -- that would go is over the rule (the disc's line); nothing is sent
  local function pick(c, lv)
    local over = Lobby().overRule(c:linkParty(), lv)
    if over > 0 then
      c:sound("cancel")
      self.refused = Lobby().line(c, "levelRule")
      return
    end
    closeAll(c); c:invite(pid, name, "battle", format, { stage = stage, lv = lv })
  end
  local function rows(co)
    return {
      { label = Lobby().line(co, "lv50"), act = function(c) pick(c, 50) end },
      { label = Lobby().line(co, "lv100"), act = function(c) pick(c, 100) end },
      { label = Lobby().line(co, "cancel"), act = function(c) c:pop(self) end },
    }
  end
  self.rows = rows
  self.onBack = function(c) c:pop(self) end
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co)) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 300
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 40), w, nil, rows(co), self.sel, now() - self.t0)
    lineBox(ctx, self.refused or Lobby().line(co, "rules"), now() - self.t0)
  end
  return self
end

return S
