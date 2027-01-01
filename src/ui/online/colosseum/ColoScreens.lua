-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ONLINE WINDOWS OVER THE COLOSSEUM FIELD (online round 1).
--
-- Colosseum has no 2D state stack (the field is one screen with its own
-- menus), so ColoOnline keeps a small stack of these windows and hands them
-- every key / pad button / touch / typed character while one is up; the
-- field keeps drawing and moving under them (Wes stands still).
--
--   link    LINK: HOST A WORLD / JOIN A WORLD / JOIN HUB WORLD / WORLD /
--           CODE / PLAYERS / CHAT / MY LOOK / SETTINGS / LEAVE / CLOSE
--   code    a world code typed or pasted
--   players who is in the world, and in which room
--   look    MY LOOK: model (the disc's people) + per-part colours, 3D preview
--   chat    the typed line (T)
--   quick   quick chat (pad LT / the CHAT button): phrases, emotes
--   ask     a player Wes faces + A: SAY HELLO / WAVE / TRADE / BATTLE (round 2:
--           ColoLinkScreens + ColoLink)
--   info    a message
--   settings  the shared ONLINE SETTINGS screen (OnlineSettings), drawn
--           into a canvas and scaled into the view
--
-- Every screen: { modal = true, t0, update(co, dt), draw(co, ctx),
-- button(co, b) where b = up/down/left/right/a/b/start, key(co, key) ->
-- true when used, text(co, t), tap(co, x, y) in 640 x 480 space }.

local U = require("src.ui.online.colosseum.ColoUi")
local P = require("src.online.world.WorldProtocol")

local S = {}

local function now() return love.timer.getTime() end

local function new(kind, t)
  t = t or {}
  t.kind, t.modal, t.t0, t.sel = kind, true, now(), t.sel or 1
  return t
end

local function step(sel, n, d) return ((sel - 1 + d) % math.max(1, n)) + 1 end

-- rows are tables { label, value, disabled, act = fn(co, row) }
local function listButton(self, co, b, rows)
  if b == "up" then self.sel = step(self.sel, #rows, -1); co:sound("move")
  elseif b == "down" then self.sel = step(self.sel, #rows, 1); co:sound("move")
  elseif b == "a" then
    local r = rows[self.sel]
    if r and not r.disabled and r.act then co:sound("decide"); r.act(co, r)
    elseif r and r.disabled then co:sound("cancel") end
  elseif b == "b" then co:sound("cancel"); co:pop(self)
  -- round 7: L / R page a long list (pads' shoulders, Q / E / PageUp / PageDown)
  elseif b == "l" or b == "r" then
    local n = #rows
    if n > 0 then self.sel = math.max(1, math.min(n, self.sel + (b == "l" and -S.PAGE or S.PAGE))); co:sound("move") end
  end
end
S.PAGE = 8
S.listButton = listButton

local function listTap(self, co, x, y, rows)
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      if self.sel == r.i then listButton(self, co, "a", rows) else self.sel = r.i end
      return true
    end
  end
  return false
end

-- ---------------------------------------------------------------- info
function S.info(title, text, onClose)
  local self = new("info", { title = title, text = text, onClose = onClose })
  function self.button(_, co, b)
    if b == "a" or b == "b" or b == "start" then co:pop(self); if onClose then onClose(co) end end
  end
  function self.tap(_, co) co:pop(self); if onClose then onClose(co) end return true end
  function self.draw(_, co, ctx)
    local x0, _, x1 = U.space(ctx)
    local w = math.min(520, x1 - x0 - 40)
    local lines = U.wrap(ctx, text, w - 60)
    local lh = U.lineHeight(ctx) + 4
    local h = 60 + #lines * lh + 30
    local x, y = (640 - w) / 2, math.max(40, (480 - h) / 2)
    U.window(ctx, x, y, w, h, now() - self.t0)
    U.text(ctx, title or "LINK", x + 24, y + 14, U.GOLD)
    for i, l in ipairs(lines) do U.text(ctx, l, x + 30, y + 46 + (i - 1) * lh) end
    U.text(ctx, "A: OK", x + w - 120, y + h - 34, U.DIM)
  end
  return self
end

-- ---------------------------------------------------------------- how to play online (onlhelp1)
-- one topic, as many pages as it needs: A = next page, B = back
function S.helpTopic(t)
  local self = new("helptopic", { topic = t, page = 1, pages = 1 })
  local function step(co) if self.page < self.pages then self.page = self.page + 1 else co:pop(self) end end
  function self.button(_, co, b)
    if b == "a" or b == "start" then step(co) elseif b == "b" then co:pop(self) end
  end
  function self.tap(_, co) step(co) return true end
  function self.draw(_, co, ctx)
    local x0, _, x1 = U.space(ctx)
    local w = math.min(560, x1 - x0 - 30)
    local lh = U.lineHeight(ctx) + 4
    local per = math.max(4, math.floor((480 - 40 - 90) / lh))
    local pages, cur = {}, {}
    for _, l in ipairs(require("src.online.OnlineHelp").lines(t, "orre")) do
      local ls = U.wrap(ctx, l, w - 60)
      if #cur > 0 and #cur + #ls > per then pages[#pages + 1], cur = cur, {} end
      for _, p in ipairs(ls) do cur[#cur + 1] = p end
    end
    pages[#pages + 1] = cur
    self.pages = #pages
    self.page = math.min(self.page, #pages)
    local lines = pages[self.page]
    local h = 60 + #lines * lh + 30
    local x, y = (640 - w) / 2, math.max(20, (480 - h) / 2)
    U.window(ctx, x, y, w, h, now() - self.t0)
    U.text(ctx, U.fit(ctx, t.q, w - 48), x + 24, y + 14, U.GOLD)
    for i, l in ipairs(lines) do U.text(ctx, l, x + 30, y + 46 + (i - 1) * lh) end
    local foot = (self.page < #pages) and ("A: NEXT  %d/%d"):format(self.page, #pages) or "A: OK"
    U.text(ctx, foot, x + w - (self.page < #pages and 190 or 120), y + h - 34, U.DIM)
  end
  return self
end

function S.help()
  local self = new("help", {})
  local function rows()
    local out = {}
    for _, t in ipairs(require("src.online.OnlineHelp").TOPICS) do
      out[#out + 1] = { label = t.q, act = function(c) c:push(S.helpTopic(t)) end }
    end
    out[#out + 1] = { label = "BACK", act = function(c) c:pop(self) end }
    return out
  end
  self.rows = rows
  function self.button(_, co, b) listButton(self, co, b, rows()) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows()) end
  function self.draw(_, co, ctx)
    local x0, _, x1 = U.space(ctx)
    local w = math.min(580, x1 - x0 - 30)
    self.rects = U.list(ctx, (640 - w) / 2, 40, w, "HOW TO PLAY ONLINE", rows(), self.sel, now() - self.t0)
  end
  return self
end

-- ---------------------------------------------------------------- link menu
function S.link(from)
  local self = new("link", { from = from })
  local function rows(co)
    local CW = co:world()
    local out = {}
    local blocked = co:blocked()
    if blocked then
      out[#out + 1] = { label = "ONLINE IS OFF", value = "", disabled = true }
      out[#out + 1] = { label = "WHY?", act = function(c) c:push(S.info("LINK", blocked)) end }
      out[#out + 1] = { label = "SETTINGS", act = function(c) c:push(S.settings()) end }
      out[#out + 1] = { label = "HOW TO PLAY ONLINE", act = function(c) c:push(S.help()) end } -- onlhelp1
      out[#out + 1] = { label = "CLOSE", act = function(c) c:pop(self) end }
      return out
    end
    local s = CW.current()
    local client = s and s.client
    if not s then
      out[#out + 1] = { label = "HOST A WORLD", act = function(c) c:hostWorld() end }
      -- round 3: a trade / battle code for one friend, no world
      out[#out + 1] = { label = "TRADE / BATTLE", act = function(c) c:push(require("src.ui.online.colosseum.ColoLinkScreens").host(false)) end }
      out[#out + 1] = { label = "ENTER A CODE", act = function(c) c:push(S.code()) end }
      local hub, hubName = co:hubWorldCode()
      if hub then
        out[#out + 1] = { label = "JOIN HUB WORLD", value = hubName, act = function(c) c:joinWorld(hub) end }
      end
      -- round 8: a Gen 3 game's world on a known hub (GEN 3 LINKS on), the official server's world
      local X = require("src.colosseum.online.ColoCross8")
      if require("src.colosseum.online.ColoGen3").enabled() then
        local g3, g3Name = X.gen3World()
        if g3 then
          out[#out + 1] = { label = "GEN 3 PLAZA", value = g3Name, act = function(c) local ok, why = X.joinGen3(c, g3); if not ok then c:say(tostring(why)) end end }
        end
      end
      if X.officialEnabled() then
        out[#out + 1] = { label = "OFFICIAL WORLD", value = X.official and "CALLING..." or nil, act = function(c) X.joinOfficial(c) end }
      end
    elseif client.state ~= "in" then
      out[#out + 1] = { label = s.host and "OPENING..." or "CONNECTING...", disabled = true }
      out[#out + 1] = { label = "CANCEL", act = function(c) c:leave() end }
    else
      local w = client.world or {}
      local n = 0
      for _ in pairs(client.members) do n = n + 1 end
      out[#out + 1] = { label = "WORLD", value = tostring(w.name or "?"), disabled = true }
      if s.host then
        local code, why = CW.inviteCode()
        out[#out + 1] = { label = "CODE", value = code or tostring(why or "..."), valueColor = U.GREEN,
                          act = function(c) c:copyCode(code) end }
        local gv, glive = "NOT NEEDED", false -- priv3
        if CW.guestLabel then gv, glive = CW.guestLabel() end -- priv3: GUEST CODE (friends without a Link Hub name type <world code>+<guest code>); A makes a new one
        out[#out + 1] = { label = "GUEST CODE", value = gv, valueColor = glive and U.GREEN or nil, disabled = not glive,
                          act = function(c) local n = CW.newGuestCode and CW.newGuestCode(); if n then c:sound("decide"); c:note("New guest code: " .. n .. " (the old one no longer works).") end end }
      end
      out[#out + 1] = { label = "PLAYERS", value = ("%d/%d"):format(n, tonumber(w.cap) or 0),
                        act = function(c) c:push(S.players()) end }
      out[#out + 1] = { label = "CHAT", act = function(c) c:pop(self); c:push(S.chat()) end }
      -- round 7: quick chat from the menu too (every device reaches it)
      out[#out + 1] = { label = "QUICK CHAT", act = function(c) c:pop(self); c:push(S.quick()) end }
      pcall(function() require("src.colosseum.online.ColoCoop11").linkRows(co, out) end) -- online r11: CO-OP TEAM
    end
    -- round 5: the link lobby for everyone (ColoLobbyTrip) and Gen 3 cross-play (ColoGen3)
    do
      local Trip = require("src.colosseum.online.ColoLobbyTrip")
      local f = co:field()
      if Trip.active(f) or (Trip.inLobby and Trip.inLobby(f)) then
        out[#out + 1] = { label = "LEAVE THE LOBBY", act = function(c) c:pop(self); c:leaveLobby() end }
      elseif Trip.offer(f) or (Trip.hereOffer and Trip.hereOffer(f)) then
        out[#out + 1] = { label = "GO TO THE LOBBY", act = function(c) c:pop(self); c:goLobby() end }
      end
      local G3 = require("src.colosseum.online.ColoGen3")
      out[#out + 1] = { label = "GEN 3 LINKS", value = G3.enabled() and "ON" or "OFF",
                        valueColor = G3.enabled() and U.GREEN or U.DIM,
                        act = function(c) G3.setEnabled(not G3.enabled())
                          c:note(G3.enabled() and "Trades and battles with RUBY / SAPPHIRE / EMERALD / FIRERED / LEAFGREEN: ON" or "Gen 3 links: OFF")
                          -- round 6: what it means, the first time it goes on
                          if G3.enabled() then c:push(S.info("GEN 3 LINKS", require("src.ui.online.colosseum.ColoOnlineOptions").HELP.gen3)) end end }
      -- round 6: Colosseum's own options (GEN 3 LINKS, name tags, my name, the lobby trip), each explained
      out[#out + 1] = { label = "COLOSSEUM OPTIONS", act = function(c) c:push(require("src.ui.online.colosseum.ColoOnlineOptions").screen()) end }
    end
    pcall(function() require("src.ui.online.colosseum.ColoDiscord").linkRows(co, out) end) -- discord4: DISCORD (friends, invites)
    pcall(function() require("src.ui.online.colosseum.ColoAccount").linkRows(co, out) end) -- acct2: LINK HUB NAME, FRIENDS (no Discord needed)
    out[#out + 1] = { label = "MY LOOK", act = function(c) c:push(S.look()) end }
    out[#out + 1] = { label = "SETTINGS", act = function(c) c:push(S.settings()) end }
    out[#out + 1] = { label = "HOW TO PLAY ONLINE", act = function(c) c:push(S.help()) end } -- onlhelp1
    if s and client.state == "in" then
      out[#out + 1] = { label = s.host and "CLOSE WORLD" or "LEAVE WORLD", act = function(c) c:leave(); c:say("You left the world.") end }
    end
    out[#out + 1] = { label = "CLOSE", act = function(c) c:pop(self) end }
    return out
  end
  self.rows = rows
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y)
    -- onlinecode1: a tap on the WORLD CODE window copies the code (as A on the CODE row does)
    local r = self.codeRect
    if r and x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      local code = co:world().isHost() and co:world().inviteCode() or nil
      if code then co:sound("decide"); co:copyCode(code) return true end
    end
    return listTap(self, co, x, y, rows(co))
  end
  function self.draw(_, co, ctx)
    local list = rows(co)
    if self.sel > #list then self.sel = #list end
    -- onlinecode1: laid out inside the visible space + safe area (ColoCodeBox): the code window and the note
    -- line are given their room first and the list scrolls in the rest, so the WORLD CODE is never cut off
    local B = require("src.ui.online.colosseum.ColoCodeBox") -- onlinecode1
    local bx0, by0, bx1, by1 = B.bounds(ctx) -- onlinecode1
    local w = math.min(460, bx1 - bx0 - 16) -- onlinecode1
    local lx, ly = bx1 - w - 16, math.max(by0 + 12, 40) -- onlinecode1
    local t = now() - self.t0
    local CW = co:world()
    local code = CW.isHost() and CW.inviteCode() or nil
    local note = co:noteText()
    if CW.current() and CW.client().state ~= "in" then note = "Connecting to the world..." end
    local noteW = bx1 - bx0 - 16 -- onlinecode1: the note wraps (a "Copied <code>" line is never cut with "..")
    local noteLines, noteH = {}, 0
    if note then noteLines, noteH = B.noteLines(ctx, note, noteW) end
    local reserve = math.max(noteH, U.lineHeight(ctx) + 2) + 6 -- onlinecode1: one note line always kept free
    local title = "WORLD CODE (A on CODE copies it)"
    local codeH = code and B.height(ctx, code, w, title) or 0
    local lh, top = B.listMetrics(ctx, true)
    local fullH = top + #list * lh + 14
    -- a wide view with room beside the list: the code window goes left of it and the whole list shows
    local sideW = math.min(w, lx - bx0 - 16)
    local side = code and (ly + fullH + 6 + codeH > by1 - reserve) and sideW >= 300 and (ly + B.height(ctx, code, sideW, title) <= by1 - reserve)
    local below = (code and not side) and (codeH + 6) or 0
    local visible = B.listRows(ctx, by1 - reserve - below - ly, #list, 3)
    local rects, h = U.list(ctx, lx, ly, w, "LINK", list, self.sel, t, { visible = visible })
    self.rects = rects
    -- a hosted world's code in full beside / under the window (the row shows its start)
    local bottom = ly + h
    if code then
      if side then self.codeRect = { x = lx - 16 - sideW, y = ly, w = sideW, h = B.draw(ctx, lx - 16 - sideW, ly, sideW, code, title, t) }
      else
        local ch = B.draw(ctx, lx, ly + h + 6, w, code, title, t)
        self.codeRect = { x = lx, y = ly + h + 6, w = w, h = ch }
        bottom = bottom + 6 + ch
      end
    else self.codeRect = nil end
    -- the line under the window: what the chosen row does / the world's state (onlinecode1: near the
    -- windows on a tall portrait view, never past the visible bottom)
    local ny = math.min(by1 - noteH, math.max(bottom + 6, math.min(by1, 472) - noteH))
    for i, l in ipairs(noteLines) do
      U.text(ctx, l, bx0 + 8, ny + (i - 1) * (U.lineHeight(ctx) + 2), U.GOLD)
    end
  end
  return self
end

-- ---------------------------------------------------------------- code entry
function S.code()
  local self = new("code", { buf = "" })
  self.typing = true
  local function join(co)
    local code = self.buf:gsub("^%s+", ""):gsub("%s+$", "")
    if code == "" then code = co:clipboard() or "" end
    if code == "" then co:sound("cancel"); self.err = "Type or paste a code." return end
    -- round 3: a world code or a friend's TRADE / BATTLE code
    local ok, why = co:enterCode(code)
    if ok then co:pop(self) else self.err = tostring(why or "That code doesn't work.") end
  end
  function self.key(_, co, key)
    local ctrl = love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui")
    if ctrl and key == "v" then self.buf = (self.buf .. (co:clipboard() or "")):sub(1, 120); return true end
    if key == "backspace" then self.buf = self.buf:sub(1, -2) return true end
    if key == "return" or key == "kpenter" then join(co) return true end
    if key == "escape" then co:pop(self) return true end
    return true -- everything else arrives as text
  end
  function self.text(_, co, t) if #self.buf < 120 then self.buf = self.buf .. t end end
  -- round 7: a pad types the code on the pad keyboard (ColoPadKeys); START / OK joins
  self.osk = require("src.ui.online.colosseum.ColoPadKeys").new("code", 120)
  function self.button(_, co, b)
    local buf, what = self.osk:button(b, self.buf, function() return co:clipboard() end)
    self.buf = buf
    if what == "ok" then join(co) elseif what == "close" then co:pop(self)
    elseif what then self.err = nil; co:sound("move") end
  end
  function self.tap(_, co, x, y)
    if self.showOsk and x then
      local buf, what = self.osk:tap(x, y, self.buf, function() return co:clipboard() end)
      if what then
        self.buf = buf
        if what == "ok" then join(co) end
        return true
      end
    end
    join(co) return true
  end
  function self.draw(_, co, ctx)
    local x0, _, x1 = U.space(ctx)
    local w = math.min(560, x1 - x0 - 40)
    self.showOsk = co.lastDevice ~= "key"
    local x, y = (640 - w) / 2, self.showOsk and 40 or 120
    U.window(ctx, x, y, w, 190, now() - self.t0)
    U.text(ctx, "ENTER A CODE", x + 24, y + 14, U.GOLD)
    U.text(ctx, U.fit(ctx, "A world code (+ its GUEST CODE: CODE+GUEST), or a TRADE / BATTLE code.", w - 40), x + 24, y + 48, U.DIM) -- priv3
    local shown = self.buf ~= "" and self.buf or ""
    local caret = (now() % 1 < 0.5) and "_" or ""
    U.text(ctx, U.fit(ctx, shown, w - 60) .. caret, x + 30, y + 88, U.GREEN)
    local hint = self.showOsk and "START / OK: join   (empty: paste)   B: delete / back" or "Enter / A: join   (empty: paste)   Esc / B: back"
    U.text(ctx, self.err or hint, x + 24, y + 140, self.err and U.RED or U.DIM)
    if self.showOsk then self.osk:draw(ctx, x, y + 196, w, now() - self.t0) end
  end
  return self
end

-- ---------------------------------------------------------------- players
function S.players()
  local self = new("players", {})
  local function rows(co)
    local out = {}
    local c = co:world().client()
    if c and c.state == "in" then
      local pids = {}
      for pid in pairs(c.members) do pids[#pids + 1] = pid end
      table.sort(pids)
      for _, pid in ipairs(pids) do
        local m = c.members[pid]
        -- round 8: the meeting room's name, a Gen 3 player's tag; A on another player = the ask window
        local X = require("src.colosseum.online.ColoCross8")
        local where = X.whereLabel(m, co) -- onlplaces1: + the viewer (its field names the rooms)
        local tag = (pid == c.you and " (YOU)" or "") .. (m.host and " *" or "") .. X.gameTag(m)
        do local okT, ct = pcall(function() return require("src.colosseum.online.ColoCoop11").playerTag(pid) end); if okT and ct then tag = tag .. ct end end -- online r11: team mark
        local mine = pid == c.you
        out[#out + 1] = { label = tostring(m.name) .. tag, value = where, disabled = mine, place = true, -- onlmods5: ColoUi shortens it the place way
                          act = not mine and function(c2) c2:push(S.ask(pid, m.name)) end or nil }
      end
    end
    out[#out + 1] = { label = "BACK", act = function(c2) c2:pop(self) end }
    return out
  end
  self.rows = rows
  function self.button(_, co, b) listButton(self, co, b, rows(co)) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, rows(co)) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = math.min(520, x1 - x0 - 40)
    self.rects = U.list(ctx, (640 - w) / 2, math.max(y0 + 20, 40), w, "PLAYERS", rows(co), self.sel, now() - self.t0,
                        { visible = 9 })
  end
  return self
end

-- ---------------------------------------------------------------- chat line
function S.chat()
  local self = new("chat", { buf = "" })
  self.typing = true
  local function send(co)
    local t = self.buf
    if t:match("%S") then
      local c = co:world().client()
      if c then
        local ok, why = require("src.online.world.Chat").sayOn(c, t) -- priv1: on the chosen channel (TAB / QUICK CHAT > CHANNEL)
        if not ok then co:note(why) end
      end
    end
    co:pop(self)
  end
  function self.key(_, co, key)
    local ctrl = love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui")
    if ctrl and key == "v" then self.buf = (self.buf .. (co:clipboard() or "")):sub(1, 200); return true end
    if key == "backspace" then
      local chars = P.utf8chars(self.buf)
      chars[#chars] = nil
      self.buf = table.concat(chars)
      return true
    end
    if key == "return" or key == "kpenter" then send(co) return true end
    if key == "escape" then co:pop(self) return true end
    if key == "tab" then require("src.online.world.Chat").cycle(co:world().client(), 1) co:sound("move") return true end -- priv1
    return true
  end
  function self.text(_, co, t)
    if #P.utf8chars(self.buf) < P.CHAT_MAX then self.buf = self.buf .. t end
  end
  -- round 7: a pad types the line on the pad keyboard (ColoPadKeys); START / OK says it
  self.osk = require("src.ui.online.colosseum.ColoPadKeys").new("chat", P.CHAT_MAX)
  function self.button(_, co, b)
    local buf, what = self.osk:button(b, self.buf, function() return co:clipboard() end)
    self.buf = buf
    if what == "ok" then send(co) elseif what == "close" then co:pop(self)
    elseif what then co:sound("move") end
  end
  function self.tap(_, co, x, y)
    if self.showOsk and x then
      local buf, what = self.osk:tap(x, y, self.buf, function() return co:clipboard() end)
      if what then
        self.buf = buf
        if what == "ok" then send(co) end
        return true
      end
    end
    send(co) return true
  end
  function self.draw(_, co, ctx)
    local x0, _, x1, y1 = U.space(ctx)
    local w = x1 - x0 - 40
    self.showOsk = co.lastDevice ~= "key"
    if self.showOsk then
      local kw = math.min(560, w)
      self.osk:draw(ctx, (640 - kw) / 2, math.max(10, math.min(480, y1) - 82 - self.osk:height(ctx)), kw, now() - self.t0)
    end
    local y = math.min(480, y1) - 70
    U.window(ctx, x0 + 20, y, w, 52, nil, 0.95)
    local caret = (now() % 1 < 0.5) and "_" or ""
    local count = ("%d/%d"):format(#P.utf8chars(self.buf), P.CHAT_MAX)
    U.text(ctx, "SAY:", x0 + 40, y + 14, U.GOLD)
    local tx = x0 + 40 + U.textWidth(ctx, "SAY: ")
    U.text(ctx, U.fit(ctx, self.buf, w - 160) .. caret, tx, y + 14)
    U.text(ctx, count, x0 + 20, y + 14, U.DIM, { align = "right", w = w - 20 })
    local ChatM = require("src.online.world.Chat") -- priv1: the channel this line goes to
    local chNow = ChatM.channelNow(co:world().client())
    if chNow ~= "world" or #ChatM.channelsFor(co:world().client()) > 1 then
      U.text(ctx, "[" .. ChatM.LABELS[chNow] .. "]  TAB", x0 + 40, y - 18, U.GOLD)
    end
  end
  return self
end

-- ---------------------------------------------------------------- quick chat
local EMOTE_LABEL = { ["!"] = "EMOTE  !", ["?"] = "EMOTE  ?", heart = "EMOTE HEART",
                      note = "EMOTE NOTE", ["..."] = "EMOTE ...", smile = "EMOTE SMILE" }
function S.quick()
  local self = new("quick", { sel = 3 }) -- priv1: row 2 is CHANNEL now; the first phrase stays the default
  local Chat = require("src.online.world.Chat")
  local list = { { label = "TYPE A LINE...", act = function(c) c:pop(self); c:push(S.chat()) end } }
  -- priv1: CHANNEL row (pad A / touch / Enter cycles WORLD / TEAM / GROUP / FRIENDS / WHISPER)
  local chanRow = { label = "CHANNEL: WORLD", act = function(c)
    Chat.cycle(c:world().client(), 1)
    c:sound("move")
  end }
  function chanRow.refresh(c) chanRow.label = "CHANNEL: " .. Chat.LABELS[Chat.channelNow(c and c:world().client())] end
  list[#list + 1] = chanRow
  self.chanRow = chanRow
  for _, ph in ipairs(Chat.PHRASES) do
    list[#list + 1] = { label = ph, act = function(c)
      local cl = c:world().client()
      if cl then local ok, why = Chat.sayOn(cl, ph); if not ok then c:note(why) end end -- priv1
      c:pop(self)
    end }
  end
  for _, e in ipairs(P.EMOTES) do
    list[#list + 1] = { label = EMOTE_LABEL[e] or ("EMOTE " .. e), act = function(c)
      local cl = c:world().client()
      if cl then cl:emote(e) end
      c:pop(self)
    end }
  end
  list[#list + 1] = { label = "CLOSE", act = function(c) c:pop(self) end }
  self.rows = function() return list end
  function self.button(_, co, b) listButton(self, co, b, list) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, list) end
  function self.draw(_, co, ctx)
    local x0, y0 = U.space(ctx)
    pcall(chanRow.refresh, co) -- priv1
    self.rects = U.list(ctx, x0 + 24, math.max(y0 + 20, 40), 360, "QUICK CHAT", list, self.sel, now() - self.t0,
                        { visible = 8 })
  end
  return self
end

-- ---------------------------------------------------------------- a player
-- onlinebusy1: is that player busy (talking, a scene, a battle, a menu)?
local function busyNow(pid)
  local okC, cl = pcall(function() return require("src.colosseum.online.ColoWorld").client() end)
  local m = okC and cl and cl.members and cl.members[pid]
  return m ~= nil and m.busy == true
end
S.busyNow = busyNow
-- the short line (closes itself after BUSY_SECONDS, or on A / B / a tap)
S.BUSY_SECONDS = 2
function S.busyLine(name)
  local w = S.info(tostring(name), require("src.online.world.WorldBusy").line(name))
  w.busyLine = true
  function w.update(_, co) if now() - w.t0 > S.BUSY_SECONDS and co:top() == w then co:pop(w) end end
  return w
end
S.stats = S.stats or { refused = 0, closedBusy = 0 }

function S.ask(pid, name)
  -- a busy player is not asked: one short line instead of the menu
  if busyNow(pid) then
    S.stats.refused = S.stats.refused + 1
    return S.busyLine(name)
  end
  local self = new("ask", { pid = pid, name = name })
  -- ...and a player who becomes busy while this window is up: it says so and closes
  function self.update(_, co)
    if busyNow(pid) and co:top() == self then
      S.stats.closedBusy = S.stats.closedBusy + 1
      co:pop(self)
      co:push(S.busyLine(name))
    end
  end
  local list = {
    { label = "SAY HELLO!", act = function(c)
        local cl = c:world().client()
        if cl then cl:say(("Hello, %s!"):format(tostring(name))) end
        c:pop(self) end },
    { label = "WAVE", act = function(c)
        local cl = c:world().client()
        if cl then cl:emote("smile") end
        c:pop(self) end },
    { label = "CHAT...", act = function(c) c:pop(self); c:push(S.chat()) end },
    -- round 2: trades and link battles (ColoLink over the world's invite)
    { label = "TRADE", act = function(c) c:pop(self); c:invite(pid, name, "trade") end },
    { label = "BATTLE", act = function(c)
        c:pop(self)
        -- round 8: a Gen 3 player's game hosts its own battles (ColoCross8): they invite, we accept
        local cl = c:world().client()
        local m = cl and cl.members and cl.members[pid]
        if m and not require("src.colosseum.online.ColoCross8").isColo(m) then
          c:push(S.info("BATTLE", ("A GEN 3 game hosts its own battles: ask %s to invite you to BATTLE (their UNION ROOM). Accept it here."):format(tostring(name))))
          return
        end
        c:push(require("src.ui.online.colosseum.ColoLinkScreens").format(pid, name)) end },
    { label = "CANCEL", act = function(c) c:pop(self) end },
  }
  pcall(function() require("src.colosseum.online.ColoCoop11").askRows(pid, name, list) end) -- online r11: INVITE TO / REMOVE FROM CO-OP TEAM
  self.rows = function() return list end
  function self.button(_, co, b) listButton(self, co, b, list) end
  function self.tap(_, co, x, y) return listTap(self, co, x, y, list) end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 340
    self.rects = U.list(ctx, x1 - w - 24, math.max(y0 + 20, 60), w, tostring(name), list, self.sel, now() - self.t0)
    local nt = co:noteText()
    if nt then U.text(ctx, U.fit(ctx, nt, x1 - x0 - 60), x0 + 30, 420, U.GOLD) end
  end
  return self
end

-- ---------------------------------------------------------------- my look
-- Round 2: MODEL + per-part colours (ColoLookParts: SKIN / HAIR / TOP /
-- BOTTOM / SHOES / ACCESSORIES found on the model itself), each a preset
-- (AvatarParts.PRESETS: skin tones, hair colours, the outfit colours) or
-- ORIGINAL; the preview wears them.
function S.look()
  local Look = require("src.colosseum.online.ColoLook")
  local LP = require("src.colosseum.online.ColoLookParts")
  local AP = require("src.online.world.AvatarParts")
  local self = new("look", {})
  local saved = Look.saved() or {}
  self.c = saved.c or Look.PLAYER_ROW
  self.p = {}
  for id, v in pairs(saved.p or {}) do self.p[id] = { h = v.h, s = v.s, b = v.b } end
  local function choices(co) return Look.choices(co:field()) end
  local function idx(co)
    local list = choices(co)
    for i, ch in ipairs(list) do if ch.id == self.c then return i, list end end
    return 1, list
  end
  local function presets(def) return LP.presetsFor(def, AP.PRESETS[def.presets] or {}) end -- legends20: + the COLLECTOR'S COAT once owned (ColoLookParts)
  -- the preset a part value is (0 = ORIGINAL, -1 = a value no preset has)
  local function presetIx(def)
    local v = self.p[def.id]
    if not v then return 0 end
    for i, pr in ipairs(presets(def)) do if pr.h == v.h and pr.s == v.s and pr.b == v.b then return i end end
    return -1
  end
  local function rows(co)
    local i, list = idx(co)
    local ch = list[i]
    local out = {
      { label = "MODEL", value = ch and ("%d/%d %s"):format(i, #list, ch.label or ch.name:upper()) or "-", lr = "model" },
    }
    for _, def in ipairs(LP.PARTS) do
      local k = presetIx(def)
      local value = k == 0 and "ORIGINAL" or (k > 0 and presets(def)[k].label or "CUSTOM")
      out[#out + 1] = { label = def.label, value = value, lr = def.id, valueColor = k ~= 0 and U.GREEN or nil }
    end
    -- look-fix 2: ALL ORIGINAL = Wes as he is (his model too), the RESET of this screen
    out[#out + 1] = { label = "ALL ORIGINAL", act = function(c) self.p = {}; self.c = Look.PLAYER_ROW; c:sound("decide") end }
    out[#out + 1] = { label = "SAVE", act = function(c)
        Look.store({ c = self.c, p = next(self.p) and self.p or nil })
        c:lookChanged()
        c:pop(self)
        -- look-fix 2: a look of your own turns WES WEARS on (Wes himself turns it off)
        local wears = require("src.colosseum.online.ColoLookFix1").afterSave({ c = self.c, p = self.p })
        c:note(wears and "Saved. You wear this look in the field; others see it too."
                     or "Saved. You are Wes again (WES WEARS: HIS OWN).")
      end }
    out[#out + 1] = { label = "BACK", act = function(c) c:pop(self) end }
    return out
  end
  self.rows = rows
  local function lr(co, d)
    local r = rows(co)[self.sel]
    if not r or not r.lr then return end
    if r.lr == "model" then
      local i, list = idx(co)
      if #list > 0 then self.c = list[step(i, #list, d)].id end
    else
      local def = LP.PARTS[LP.IDS[r.lr]]
      local list = presets(def)
      local k = math.max(0, presetIx(def))
      k = (k + d) % (#list + 1)
      if k == 0 then self.p[def.id] = nil
      else local pr = list[k]; self.p[def.id] = { h = pr.h, s = pr.s, b = pr.b } end
    end
    co:sound("move")
  end
  function self.button(_, co, b)
    if b == "left" then lr(co, -1) elseif b == "right" then lr(co, 1)
    -- round 7: L / R change the MODEL from any row (pads' shoulders, Q / E)
    elseif b == "l" or b == "r" then
      local i, list = idx(co)
      if #list > 0 then self.c = list[step(i, #list, b == "l" and -1 or 1)].id; co:sound("move") end
    else listButton(self, co, b, rows(co)) end
  end
  function self.tap(_, co, x, y)
    local r = rows(co)
    for _, rr in ipairs(self.rects or {}) do
      if x >= rr.x and x < rr.x + rr.w and y >= rr.y and y < rr.y + rr.h then
        self.sel = rr.i
        if r[rr.i] and r[rr.i].lr then lr(co, x > rr.x + rr.w / 2 and 1 or -1)
        elseif r[rr.i] and r[rr.i].act then r[rr.i].act(co) end
        return true
      end
    end
    return false
  end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = 380
    self.rects = U.list(ctx, x0 + 16, math.max(y0 + 10, 20), w, "MY LOOK", rows(co), self.sel, now() - self.t0,
                        { visible = 10 })
    -- what this model's parts are (or why it takes one colour)
    local f = co:field()
    local row = f and f:character(self.c)
    local rec = row and row.name and f:modelRec(row.name, "field_common")
    local note = "LEFT / RIGHT change. Others see this look."
    if rec and next(self.p) then
      local okP, plan = pcall(LP.plan, f, rec)
      if okP and plan and not plan.done then -- look-fix 1: a sliced job is still reading the model
      elseif okP and plan and not plan.ok then note = "This model takes one colour (TOP): " .. tostring(plan.why)
      elseif okP and plan then
        local missing = {}
        for _, def in ipairs(LP.PARTS) do if self.p[def.id] and not plan.found[def.id] then missing[#missing + 1] = def.label end end
        if #missing > 0 then note = "Not on this model: " .. table.concat(missing, ", ") end
      end
    end
    U.text(ctx, U.fit(ctx, note, x1 - x0 - 60), x0 + 30, 440, U.DIM, { scale = 0.85 })
    -- the preview: the model on its own, turning, in the chosen colours
    local px, py = x0 + 16 + w + 12, math.max(y0 + 10, 20)
    local pw, ph = math.min(240, x1 - px - 12), 380
    if pw > 80 then
      U.window(ctx, px, py, pw, ph, now() - self.t0)
      local sr = U.toScreen(ctx, px + 10, py + 10, pw - 20, ph - 20)
      co:drawLookPreview(self.c, nil, sr, next(self.p) and self.p or nil)
    end
  end
  return self
end

-- ---------------------------------------------------------------- settings
function S.settings()
  local self = new("settings", {})
  self.typing = false
  local OS = require("src.ui.online.OnlineSettings")
  local O = require("src.colosseum.online.ColoOptions")
  local closed = false
  self.screen = OS.new(nil, { options = O.options(), persist = function() O.save() end,
                              onClose = function() closed = true end, style = "neutral",
                              width = 320, height = 240,
                              openAccount = function(id) -- acct2: LINK HUB ACCOUNT / SHOW RECOVERY CODE rows
                                local co0 = require("src.colosseum.online.ColoOnline").current
                                if co0 then co0:push(require("src.ui.online.colosseum.ColoAccount").screen(id == "recovery" and "recovery" or nil)) end
                              end })
  function self.update(_, co, dt)
    pcall(self.screen.update, self.screen, dt)
    if closed or self.screen.closed then co:pop(self) end
    self.typing = self.screen.edit ~= nil
  end
  function self.key(_, co, key)
    local ok, used = pcall(self.screen.onKeyPressed, self.screen, key)
    if ok and used then return true end
    return false
  end
  function self.text(_, co, t) pcall(self.screen.onTextInput, self.screen, t) end
  function self.button(_, co, b)
    -- MY ONLINE LOOK is Colosseum's own screen (the shared one reads a
    -- cartridge's sprites)
    local row = self.screen.rows and self.screen.rows[self.screen.index]
    if b == "a" and row and row.id == "look" and not self.screen.edit and not self.screen.info then
      co:push(S.look())
      return
    end
    pcall(self.screen.press, self.screen, b)
  end
  function self.tap(_, co, x, y)
    -- 640 space -> the screen's own 320 x 240
    local sx, sy = (x - self.rx) / self.rw * 320, (y - self.ry) / self.rh * 240
    pcall(self.screen.tap, self.screen, sx, sy)
    return true
  end
  function self.draw(_, co, ctx)
    local g = love.graphics
    if not self.canvas then self.canvas = g.newCanvas(320, 240, { dpiscale = 1 }) end
    g.push("all")
    g.setCanvas(self.canvas)
    g.origin()
    g.clear(0, 0, 0, 1)
    pcall(self.screen.draw, self.screen)
    g.setCanvas()
    g.pop()
    local x0, y0, x1, y1 = U.space(ctx)
    local s = math.min((x1 - x0 - 40) / 320, (math.min(y1, 480) - math.max(y0, 0) - 40) / 240)
    self.rw, self.rh = 320 * s, 240 * s
    self.rx, self.ry = (640 - self.rw) / 2, math.max(y0, 0) + 20
    self.canvas:setFilter("nearest", "nearest")
    g.setColor(1, 1, 1, 1)
    g.draw(self.canvas, self.rx, self.ry, 0, s, s)
  end
  return self
end

return S
