-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LINK WINDOWS: INVITES, TRADES AND BATTLES (online round 2).
--
-- Same contract as ColoScreens (ColoOnline's window stack: button / key /
-- tap / update / draw in the 640 x 480 space, the disc's window piece, hand
-- and font through ColoUi). The session itself is ColoLink; these draw it
-- and feed it the player's choices.
--
--   invite   "<name> wants to TRADE / BATTLE": ACCEPT / DECLINE
--   waiting  our invite is out: CANCEL
--   format   DOUBLE BATTLE (Colosseum's own default) / SINGLE BATTLE
--   trade    both parties side by side; pick, offer, confirm; the swap
--   battle   the link battle: both sides' POKeMON and HP, the turn's lines,
--            FIGHT (a move, a target in a double) / GIVE UP
--
-- THE TRADE SCENE: round 4 plays the disc's own trade sequence
-- (ColoTradeScene: pokemonchange_menu's scene + camera + lines) when the
-- cache has it; the round-2 stand-in (two POKe BALLs cross between the
-- columns) stays for an older cache.

local U = require("src.ui.online.colosseum.ColoUi")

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

local MODE = { trade = "TRADE", battle = "BATTLE" }

-- ---------------------------------------------------------------- invite
function S.invite(ev)
  local self = new("invite", { iid = ev.iid, from = ev.from, name = ev.name, mode = ev.mode })
  local rows = {
    { label = "ACCEPT", act = function(c) c:answerInvite(self, true) end },
    { label = "DECLINE", act = function(c) c:answerInvite(self, false) end },
  }
  self.rows = function() return rows end
  self.onBack = function(c) c:answerInvite(self, false) end
  function self.button(_, co, b) listButton(self, co, b, rows) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows) end
  function self.draw(_, co, ctx)
    local w = 420
    local x, y = (640 - w) / 2, 120
    local title = ("%s wants to %s!"):format(tostring(self.name), MODE[self.mode] or tostring(self.mode))
    self.rects = U.list(ctx, x, y, w, U.fit(ctx, title, w - 40), rows, self.sel, now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- waiting for an answer
function S.waiting(name, mode)
  local self = new("waiting", { name = name, mode = mode })
  local rows = { { label = "CANCEL", act = function(c) c:cancelInvite(self) end } }
  self.rows = function() return rows end
  self.onBack = function(c) c:cancelInvite(self) end
  function self.button(_, co, b) listButton(self, co, b, rows) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows) end
  function self.draw(_, co, ctx)
    local w = 440
    local x, y = (640 - w) / 2, 140
    local dots = ("."):rep(1 + math.floor((now() - self.t0) * 2) % 3)
    self.rects = U.list(ctx, x, y, w, U.fit(ctx, ("Asking %s to %s%s"):format(tostring(name), MODE[mode] or mode, dots), w - 40),
                        rows, self.sel, now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- double / single
function S.format(pid, name)
  local self = new("format", {})
  local rows = {
    { label = "DOUBLE BATTLE", act = function(c) c:pop(self); c:invite(pid, name, "battle", "double") end },
    { label = "SINGLE BATTLE", act = function(c) c:pop(self); c:invite(pid, name, "battle", "single") end },
    { label = "BACK", act = function(c) c:pop(self) end },
  }
  self.rows = function() return rows end
  self.onBack = function(c) c:pop(self) end
  function self.button(_, co, b) listButton(self, co, b, rows) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    self.rects = U.list(ctx, x1 - 360 - 24, math.max(y0 + 20, 60), 360, "BATTLE " .. tostring(name), rows, self.sel, now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- direct links (round 3)
-- HOST: what to open for a friend. withWorld = also offer a world (the
-- launcher's HOST WITH FRIENDS > JUST PLAY NOW); TRADE / DOUBLE / SINGLE make
-- a session code (ColoDirect, no world)
function S.host(withWorld)
  local self = new("host", {})
  local rows = {}
  if withWorld then
    rows[#rows + 1] = { label = "A WORLD", value = "walk together", act = function(c) c:pop(self); c:hostWorld() end }
  end
  local function direct(mode, format)
    return function(c)
      local ok, why = c:hostDirect(mode, format)
      if ok then c:pop(self) else c:say(require("src.core.Strings")("Couldn't open the link:\n%s", tostring(why))) end
    end
  end
  rows[#rows + 1] = { label = "TRADE", value = "a code", act = direct("trade") }
  rows[#rows + 1] = { label = "DOUBLE BATTLE", value = "a code", act = direct("battle", "double") }
  rows[#rows + 1] = { label = "SINGLE BATTLE", value = "a code", act = direct("battle", "single") }
  rows[#rows + 1] = { label = "BACK", act = function(c) c:pop(self) end }
  self.rows = function() return rows end
  self.onBack = function(c) c:pop(self) end
  function self.button(_, co, b) listButton(self, co, b, rows) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 420
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 60), w, "HOST FOR A FRIEND", rows, self.sel, now() - self.t0)
    U.text(ctx, U.fit(ctx, "A trade or a battle gives a code: no world needed.", x1 - x0 - 60), x0 + 30, 420, U.GOLD)
  end
  return self
end

-- the direct link opening: the code to share (host) / connecting (guest); CANCEL
function S.direct()
  local self = new("direct", {})
  local D = require("src.colosseum.online.ColoDirect")
  local function rows(co)
    local out = {}
    local s = D.session
    if s and s.role == "host" then
      local code = D.code()
      out[#out + 1] = { label = "CODE", value = code or "...", valueColor = U.GREEN, disabled = code == nil,
                        act = function(c) c:copyCode(code) end }
    end
    out[#out + 1] = { label = "CANCEL", act = function(c) c:cancelDirect() end }
    return out
  end
  self.rows = rows
  self.onBack = function(c) c:cancelDirect() end
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co)) end
  function self.draw(_, co, ctx)
    local list = rows(co)
    if self.sel > #list then self.sel = #list end
    local x0, y0, x1 = U.space(ctx)
    local s = D.session
    local w = math.min(520, x1 - x0 - 40)
    local x, y = (640 - w) / 2, 90
    local title = (s and s.role == "host") and ("LINK: " .. (s.mode == "trade" and "TRADE" or (s.format == "single" and "SINGLE BATTLE" or "DOUBLE BATTLE")))
                  or "LINK: JOINING"
    local rects, h = U.list(ctx, x, y, w, title, list, self.sel, now() - self.t0)
    self.rects = rects
    local code = s and s.role == "host" and D.code() or nil
    local yy = y + h + 6
    local B = require("src.ui.online.colosseum.ColoCodeBox") -- onlinecode1: the code whole (wrapped / shrunk, never "..")
    if code then
      yy = yy + B.draw(ctx, x, yy, w, code, "CODE (A on CODE copies it)", now() - self.t0) + 6 -- onlinecode1
    end
    local st = D.status() or ""
    -- onlinecode1: the status line inside the visible space, under the code window, wrapped
    local bx0, _, bx1, by1 = B.bounds(ctx)
    local stLines, stH = B.noteLines(ctx, st, bx1 - bx0 - 16)
    local sy = math.max(yy, math.min(420, by1 - stH))
    for i, l in ipairs(stLines) do U.text(ctx, l, bx0 + 22, sy + (i - 1) * (U.lineHeight(ctx) + 2), U.GOLD) end
  end
  return self
end

-- ---------------------------------------------------------------- the end of a session
local RESULT = {
  traded = "The trade is done!", won = "You won the link battle!", lost = "You lost the link battle.",
  desync = "The link was lost.", cancelled = "The link was cancelled.",
}
local function resultText(link)
  local t = RESULT[link.result] or "The link ended."
  if link.why and link.result ~= "traded" then t = t .. "\n" .. tostring(link.why) end
  return t
end

-- ---------------------------------------------------------------- trade
function S.trade(link)
  local self = new("trade", { link = link, side = "mine", ask = nil })
  local function myList()
    local party = link.opts.party and link.opts.party() or {}
    local out = {}
    local byIndex = {}
    for k, e in ipairs(link.mine) do byIndex[e.index] = k end
    for i, m in ipairs(party) do
      if m.species then
        local el = link.blocked and link.blocked[i]
        out[#out + 1] = { label = tostring(m.name or "?"), level = tonumber(m.level) or 0, k = byIndex[i],
                          disabled = not byIndex[i], shadow = el and not el.ok, why = el and el.why }
      end
    end
    return out
  end
  self.rows = function() return myList() end
  local function close(co) co:closeLink(self) end
  function self.update(_, co)
    link:update()
    local ev = link:popEvent()
    while ev do
      if ev.kind == "traded" then
        self.scene = now()
        -- round 4: the disc's own trade sequence (ColoTradeScene), when the cache has it
        local okT, ts = pcall(function() return require("src.colosseum.online.ColoTradeScene").new(co, link) end)
        self.tscene = okT and ts or nil
      end
      -- round 3: an earlier trade a lost link left open was settled
      if ev.kind == "resumed" then self.note = ("An earlier trade with %s was settled."):format(tostring(link.peerName)) end
      if ev.kind == "rule" and ev.text == "two" then self.note = co:discLine(link.TEXT_TWO_ID or 17641, "M1_pc_B1")
        or "You'll need at least two POKeMON with you to make a trade." end
      ev = link:popEvent()
    end
  end
  function self.button(_, co, b)
    if link.phase == "over" then if b == "a" or b == "b" then close(co) end return end
    if link.phase == "commit" then return end -- round 3: the escrow step (a few frames)
    if link.phase == "done" then
      local ready = self.tscene and self.tscene:finished() or (not self.tscene and self.scene and now() - self.scene > 2.6)
      if ready and (b == "a" or b == "b") then link:end_("traded", nil, true) close(co) end
      return
    end
    if self.ask then
      if b == "up" or b == "down" then self.ask = self.ask == 1 and 2 or 1; co:sound("move")
      elseif b == "a" then
        co:sound("decide")
        if self.ask == 1 then link:confirm() else link:offer(nil) end
        self.ask = nil
      elseif b == "b" then self.ask = nil; link:offer(nil) end
      return
    end
    local list = myList()
    if b == "up" then self.sel = step(self.sel, #list, -1); co:sound("move")
    elseif b == "down" then self.sel = step(self.sel, #list, 1); co:sound("move")
    elseif b == "a" then
      local r = list[self.sel]
      if not r or r.disabled then co:sound("cancel"); self.note = r and r.why or nil; return end
      if link.needTwo then co:sound("cancel"); return end
      co:sound("decide")
      link:offer(r.k)
    elseif b == "b" then co:sound("cancel"); link:cancel("The other player cancelled the trade.") end
  end
  function self.tap(_, co, x, y)
    for _, r in ipairs(self.rects or {}) do
      if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
        if self.sel == r.i then self.button(self, co, "a") else self.sel = r.i end
        return true
      end
    end
    self.button(self, co, "a")
    return true
  end
  function self.draw(_, co, ctx)
    local t = now() - self.t0
    -- round 4: the disc's trade sequence over everything
    if self.tscene and (link.phase == "done" or (link.phase == "over" and link.result == "traded")) then
      local okD = pcall(self.tscene.draw, self.tscene, ctx)
      if okD then return end
      self.tscene = nil
    end
    local x0, y0, x1 = U.space(ctx)
    local cw = 290
    local lx, rx, y = 640 / 2 - cw - 6, 640 / 2 + 6, math.max(y0 + 20, 30)
    -- mine
    local list = myList()
    if self.sel > #list then self.sel = math.max(1, #list) end
    local mineRows = {}
    for i, r in ipairs(list) do
      local live = link.phase == "pick" or link.phase == "confirm"
      local offered = live and link.myOffer ~= nil and r.k == link.myOffer
      mineRows[i] = { label = r.label, disabled = r.disabled,
                      value = offered and "OFFER" or (r.shadow and "SHADOW" or ("Lv" .. r.level)),
                      valueColor = offered and U.GREEN or (r.shadow and U.RED or U.WHITE) }
    end
    self.rects = U.list(ctx, lx, y, cw, U.fit(ctx, "YOU: " .. tostring(link.name), cw - 40), mineRows,
                        (link.phase == "pick" and not self.ask) and self.sel or 0, t, { visible = 6 })
    -- theirs
    local theirRows = {}
    for i, e in ipairs(link.theirs or {}) do
      local offered = (link.phase == "pick" or link.phase == "confirm") and link.theirOffer == i
      theirRows[i] = { label = tostring(e.member.name or "?"), value = offered and "OFFER" or ("Lv" .. tostring(e.member.level)),
                       valueColor = offered and U.GREEN or U.WHITE }
    end
    if #theirRows == 0 then theirRows[1] = { label = "...", disabled = true } end
    U.list(ctx, rx, y, cw, U.fit(ctx, tostring(link.peerName), cw - 40), theirRows, 0, t, { visible = 6 })
    -- the line under
    local msg
    if link.phase == "hello" then msg = "Waiting for the other player's party..."
    elseif link.phase == "pick" then
      if link:bothOffered() then
        local mine = link.mine[link.myOffer]
        local theirs = link.theirs[link.theirOffer]
        msg = ("Trade %s for %s?"):format(tostring(mine and mine.member.name), tostring(theirs and theirs.member.name))
        if not self.ask then self.ask = 1 end
      elseif link.myOffer then msg = ("Waiting for %s to offer..."):format(tostring(link.peerName))
      else msg = "Choose a POKeMON to offer. (B: stop)" end
    elseif link.phase == "confirm" then msg = ("Waiting for %s to say YES..."):format(tostring(link.peerName))
    elseif link.phase == "commit" then msg = "Trading..."
    elseif link.phase == "done" then msg = nil
    elseif link.phase == "over" then msg = resultText(link) end
    local by = 330
    if msg then
      local lines = {}
      for part in tostring(msg):gmatch("[^\n]+") do for _, l in ipairs(U.wrap(ctx, part, 560)) do lines[#lines + 1] = l end end
      -- onlmods7: a long refusal grows the box upward (the bottom stays at 426) instead of losing lines past the 3rd
      local shownN = math.min(#lines, S.MSG_MAX_LINES)
      local bh = math.max(96, 18 + 26 * shownN)
      local top = by + 96 - bh
      U.window(ctx, 640 / 2 - 300, top, 600, bh, t)
      for i = 1, shownN do U.text(ctx, lines[i], 640 / 2 - 280, top + 14 + (i - 1) * 26) end
      self.msgLines = shownN -- onlmods7 (tests)
    end
    if self.ask and link.phase == "pick" then
      U.list(ctx, 640 / 2 + 160, by - 100, 140, nil, { { label = "YES" }, { label = "NO" } }, self.ask, t)
    end
    if self.note and link.phase ~= "over" then U.text(ctx, U.fit(ctx, self.note, 600), 640 / 2 - 300, by + 104, U.GOLD, { scale = 0.85 }) end
    -- the swap (RECONSTRUCTED scene)
    if link.phase == "done" or (self.scene and link.phase == "over" and link.result == "traded") then
      local k = math.min(1, (now() - (self.scene or now())) / 2.2)
      local g = love.graphics
      U.window(ctx, 640 / 2 - 300, by, 600, 96, t)
      local ax, bx = lx + cw / 2, rx + cw / 2
      local yy = 260 - math.sin(k * math.pi) * 90
      for side = 0, 1 do
        local cx = side == 0 and (ax + (bx - ax) * k) or (bx + (ax - bx) * k)
        g.setColor(0.95, 0.25, 0.25, 1)
        g.arc("fill", cx, yy, 16, math.pi, 2 * math.pi)
        g.setColor(0.97, 0.97, 0.97, 1)
        g.arc("fill", cx, yy, 16, 0, math.pi)
        g.setColor(0.1, 0.1, 0.1, 1)
        g.setLineWidth(2)
        g.circle("line", cx, yy, 16)
        g.line(cx - 16, yy, cx + 16, yy)
        g.setColor(1, 1, 1, 1)
        g.circle("fill", cx, yy, 5)
      end
      g.setColor(1, 1, 1, 1)
      local got = link.traded and link.traded.got
      local line = k < 1 and "Trading..." or ("%s came from %s!"):format(tostring(got and got.name), tostring(link.peerName))
      U.text(ctx, U.fit(ctx, line, 560), 640 / 2 - 280, by + 14)
      if k >= 1 then U.text(ctx, "A: OK", 640 / 2 + 180, by + 56, U.DIM) end
    end
  end
  return self
end

-- ---------------------------------------------------------------- battle
local function hpColour(r)
  if r > 0.5 then return { 0.35, 0.9, 0.45, 1 } elseif r > 0.2 then return { 1, 0.85, 0.3, 1 } end
  return { 1, 0.35, 0.3, 1 }
end

S.MSG_MAX_LINES = 8 -- onlmods7: the 2D link window's message box grows to this many lines
function S.battle(link, textCtx)
  local self = new("battle", { link = link, queue = {}, lineAt = 0 })
  local BT = require("src.colosseum.battle.BattleText")
  local function say(text) self.queue[#self.queue + 1] = { t = "line", text = text } end
  local function format(id, vars)
    local ok, s = pcall(BT.format, textCtx, id, vars)
    return ok and s or nil
  end
  self.cmd = nil
  local function newCommand()
    local side = link:mySide()
    if not side then return end
    self.cmd = { k = 0, acts = {}, stage = "cmd", sel = 1 }
    self.cmd.next = function()
      local c = self.cmd
      c.k = c.k + 1
      while side.active[c.k] and side.active[c.k].hp <= 0 do c.k = c.k + 1 end
      if not side.active[c.k] then
        link:choose(c.acts)
        self.cmd = nil
        return
      end
      c.mon = side.active[c.k]
      c.stage, c.sel = "cmd", 1
    end
    self.cmd.next()
  end
  function self.update(_, co, dt)
    link:update()
    local ev = link:popEvent()
    while ev do
      if ev.kind == "battle" then
        -- round 3: the game's own 3D battle scene takes the link from here
        -- (the rest of the link's events stay queued for it)
        if co.battle3d and co:battle3d(link, self) then return end
        local b = link.b
        local foe = link:foeSide()
        say(("%s would like to battle!"):format(tostring(link.peerName)))
        local names = {}
        for _, m in ipairs(foe.active) do names[#names + 1] = m.name end
        say(("%s sent out %s!"):format(tostring(link.peerName), table.concat(names, " and ")))
        names = {}
        for _, m in ipairs(link:mySide().active) do names[#names + 1] = m.name end
        say(("Go! %s!"):format(table.concat(names, " and ")))
        for k = 1, 2 do for _, m in ipairs(b.sides[k].party) do m.disp = m.hp end end
        self.wantCmd = true
      elseif ev.kind == "turn" then
        -- HP shown as the lines play
        for i = #ev.events, 1, -1 do local e = ev.events[i]; if e.t == "hp" and e.mon then e.mon.disp = e.from end end
        for _, e in ipairs(ev.events) do
          if e.t == "msg" then
            local s = format(e.id, e.vars)
            if s and s ~= "" then say(s) end
          elseif e.t == "hp" then self.queue[#self.queue + 1] = { t = "hp", mon = e.mon, to = e.to }
          elseif e.t == "switch" and e.mon then self.queue[#self.queue + 1] = { t = "hp", mon = e.mon, to = e.mon.hp }
          end
        end
        self.wantCmd = link.phase == "battle"
      elseif ev.kind == "over" then
        self.queue[#self.queue + 1] = { t = "end" }
      end
      ev = link:popEvent()
    end
    -- play the queue: a line holds ~1.1 s (A skips)
    local q = self.queue[1]
    while q and q.t == "hp" do
      q.mon.disp = q.to
      table.remove(self.queue, 1)
      q = self.queue[1]
    end
    if q and q.t == "line" then
      if not self.shown or self.shown ~= q then self.shown = q; self.lineAt = now() end
      if now() - self.lineAt > (co.autoLines or 1.1) then table.remove(self.queue, 1) end
    elseif q and q.t == "end" then
      self.ended = true
    end
    if #self.queue == 0 and self.wantCmd and link.phase == "battle" and not self.cmd and not link.myActs then
      self.wantCmd = false
      newCommand()
    end
  end
  local function moveRows()
    local m = self.cmd.mon
    local rows = {}
    for i, slot in ipairs(m.moves) do
      local name = textCtx.moveName and textCtx.moveName(slot.id) or ("MOVE " .. slot.id)
      rows[#rows + 1] = { label = name, value = ("%d/%d"):format(slot.pp, slot.max), i = i, disabled = slot.pp <= 0 }
    end
    rows[#rows + 1] = { label = "BACK", back = true }
    return rows
  end
  local function foeTargets()
    local out = {}
    for slot, m in ipairs(link:foeSide().active) do if m.hp > 0 then out[#out + 1] = { label = m.name, slot = slot } end end
    return out
  end
  local function commit(move, tslot)
    local c = self.cmd
    c.acts[#c.acts + 1] = { slot = c.k, move = move, tside = 3 - link.me, tslot = tslot or 1 }
    c.next()
  end
  function self.button(_, co, b)
    if self.ended or link.phase == "over" and #self.queue == 0 then
      if b == "a" or b == "b" then co:closeLink(self) end
      return
    end
    if #self.queue > 0 then
      if b == "a" and self.queue[1].t == "line" then table.remove(self.queue, 1) end
      return
    end
    local c = self.cmd
    if not c then return end
    if c.stage == "cmd" then
      local rows = { "FIGHT", "GIVE UP" }
      if b == "up" or b == "down" then c.sel = step(c.sel, #rows, b == "up" and -1 or 1); co:sound("move")
      elseif b == "a" then
        co:sound("decide")
        if c.sel == 1 then
          local any = false
          for _, s in ipairs(c.mon.moves) do if s.pp > 0 then any = true end end
          if not any then commit(0, 1) else c.stage, c.sel = "move", 1 end
        else c.stage, c.sel = "giveup", 2 end
      end
    elseif c.stage == "move" then
      local rows = moveRows()
      if b == "up" or b == "down" then c.sel = step(c.sel, #rows, b == "up" and -1 or 1); co:sound("move")
      elseif b == "b" then c.stage, c.sel = "cmd", 1
      elseif b == "a" then
        local r = rows[c.sel]
        if r.back then c.stage, c.sel = "cmd", 1 return end
        if r.disabled then co:sound("cancel") return end
        co:sound("decide")
        local mv = link.b.data.moves[c.mon.moves[r.i].id]
        local targets = foeTargets()
        if link.b.double and #targets > 1 and mv and (mv.target or 0) == 0 then
          c.move, c.stage, c.sel = r.i, "target", 1
        else commit(r.i, targets[1] and targets[1].slot or 1) end
      end
    elseif c.stage == "target" then
      local rows = foeTargets()
      if b == "up" or b == "down" then c.sel = step(c.sel, #rows, b == "up" and -1 or 1); co:sound("move")
      elseif b == "b" then c.stage, c.sel = "move", 1
      elseif b == "a" and rows[c.sel] then co:sound("decide"); commit(c.move, rows[c.sel].slot) end
    elseif c.stage == "giveup" then
      if b == "up" or b == "down" then c.sel = c.sel == 1 and 2 or 1; co:sound("move")
      elseif b == "b" then c.stage, c.sel = "cmd", 1
      elseif b == "a" then
        if c.sel == 1 then link:forfeit(); self.cmd = nil; self.queue[#self.queue + 1] = { t = "end" }
        else c.stage, c.sel = "cmd", 1 end
      end
    end
  end
  function self.tap(_, co) self.button(self, co, "a") return true end
  local function sideBox(ctx, side, x, y, w, title, t)
    local n = #side.active
    local h = 40 + n * 50
    U.window(ctx, x, y, w, h, t)
    U.text(ctx, U.fit(ctx, title, w - 40), x + 20, y + 10, U.GOLD, { scale = 0.85 })
    local g = love.graphics
    for i, m in ipairs(side.active) do
      local yy = y + 36 + (i - 1) * 50
      U.text(ctx, U.fit(ctx, ("%s Lv%d"):format(tostring(m.name), m.level or 0), w - 150), x + 24, yy)
      local disp = m.disp or m.hp
      U.text(ctx, ("%d/%d"):format(math.max(0, math.floor(disp)), m.max), x + w - 130, yy, U.WHITE, { align = "right", w = 110, scale = 0.85 })
      local r = m.max > 0 and math.max(0, disp) / m.max or 0
      g.setColor(0.1, 0.1, 0.1, 0.8)
      g.rectangle("fill", x + 24, yy + 26, w - 48, 8, 3, 3)
      g.setColor(hpColour(r))
      g.rectangle("fill", x + 24, yy + 26, (w - 48) * r, 8, 3, 3)
      g.setColor(1, 1, 1, 1)
      if m.status then U.text(ctx, m.status:upper(), x + w - 70, yy + 20, U.RED, { scale = 0.7 }) end
    end
    return h
  end
  function self.draw(_, co, ctx)
    local t = now() - self.t0
    local b = link.b
    local x0, y0, x1 = U.space(ctx)
    if b then
      local w = 300
      sideBox(ctx, link:foeSide(), 640 - w - 20, math.max(y0 + 16, 16), w, tostring(link.peerName), t)
      sideBox(ctx, link:mySide(), 20, 170, w, "YOU: " .. tostring(link.name), t)
    end
    -- the message box
    local by = 340
    local q = self.queue[1]
    local text
    if q and q.t == "line" then text = q.text
    elseif self.ended or (link.phase == "over" and #self.queue == 0) then text = resultText(link) .. require("src.core.Strings")("\nA: OK")
    elseif link.phase == "hello" then text = ("Waiting for %s..."):format(tostring(link.peerName))
    elseif link.myActs then text = ("Waiting for %s to choose..."):format(tostring(link.peerName))
    elseif self.cmd then text = ("What will %s do?"):format(tostring(self.cmd.mon and self.cmd.mon.name)) end
    -- onlmods7: a long line (the COLOSSEUM+ move refusal, a link-loss reason + "A: OK") grows the box upward
    -- instead of losing everything past the 3rd line (up to 8 lines; a battle line is 1-2)
    local lines = {}
    if text then
      for part in tostring(text):gmatch("[^\n]+") do for _, l in ipairs(U.wrap(ctx, part, 560)) do lines[#lines + 1] = l end end
    end
    local shownN = math.min(#lines, S.MSG_MAX_LINES)
    local bh = math.max(110, 26 + 28 * shownN)
    by = 450 - bh
    U.window(ctx, 20, by, 600, bh, t)
    for i = 1, shownN do U.text(ctx, lines[i], 40, by + 14 + (i - 1) * 28) end
    self.msgLines = shownN -- onlmods7 (tests)
    -- the command windows
    local c = self.cmd
    if c and #self.queue == 0 and link.phase == "battle" then
      if c.stage == "cmd" or c.stage == "giveup" then
        local rows = { { label = "FIGHT" }, { label = "GIVE UP" } }
        U.list(ctx, 640 - 220, 170, 200, nil, rows, c.stage == "cmd" and c.sel or 2, t)
        if c.stage == "giveup" then
          U.list(ctx, 640 - 220, 270, 200, "GIVE UP?", { { label = "YES" }, { label = "NO" } }, c.sel, t)
        end
      elseif c.stage == "move" then
        U.list(ctx, 640 - 300, 120, 280, tostring(c.mon.name), moveRows(), c.sel, t)
      elseif c.stage == "target" then
        U.list(ctx, 640 - 300, 170, 280, "WHICH ONE?", foeTargets(), c.sel, t)
      end
    end
    if link.verified and link.verified > 0 then
      U.text(ctx, ("LINK OK  turn %d"):format(link.verified), x0 + 24, by - 26, U.GREEN, { scale = 0.7 })
    end
  end
  return self
end

return S
