-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct2: FRIENDS (Link Hub names, no Discord needed; docs/online-accounts.md
-- "Friends"). Opened from LINK HUB ACCOUNT > FRIENDS. The list shows each
-- friend's online state, game and world (mutual friends only), requests to
-- answer, requests you sent; a friend opens INVITE (world / battle / trade /
-- base), REMOVE, BLOCK, REPORT. ADD FRIEND types a name; BLOCKED lists who you
-- blocked (tap to unblock).
--
-- Built on AccountScreen (its text field with the on-screen keys, questions,
-- layout, pad / keyboard / touch rules and the phone keyboard rule); only the
-- list page and the actions are its own. The list scrolls (up/down, the
-- mouse wheel, or tapping the arrows' rows).

local AccountScreen = require("src.ui.online.AccountScreen")
local Friends = require("src.online.accounts.Friends")
local Names = require("src.online.accounts.Names")

local FS = setmetatable({}, { __index = AccountScreen })
FS.__index = FS
FS.isOpaque = true

local function sound(game, name)
  if not (game and game.data) then return end
  pcall(function() require("src.core.Sound").play(game.data, name) end)
end

function FS.new(game, opts)
  opts = opts or {}
  local self = setmetatable({ game = game, opts = opts, index = 1, scroll = 0 }, FS)
  local CodeStyle = require("src.ui.online.CodeStyle")
  self.width, self.height = CodeStyle.surface(opts)
  self.styleKind = opts.style or CodeStyle.defaultKind(game)
  self.mobile = opts.mobile
  if self.mobile == nil then
    local os_ = love and love.system and love.system.getOS and love.system.getOS()
    self.mobile = os_ == "Android" or os_ == "iOS"
  end
  Friends.refresh()
  self:home()
  return self
end

function FS.open(game, opts)
  local s = FS.new(game, opts)
  game.stack:push(s)
  return s
end

---------------------------------------------------------------- the list

local STATE_WORD = { incoming = "WANTS TO BE FRIENDS", outgoing = "REQUEST SENT" }
local okPM, PM = pcall(require, "src.ui.online.PrivacyMenus") if okPM then PM.install(FS) else PM = nil end -- priv1: PRIVACY & GROUP / PUBLIC GAMES / JOIN

function FS:home(keepIndex)
  self:closeField()
  local idx = keepIndex and self.index or 1
  self.page = "menu"
  local st = Friends.state()
  self.rec = require("src.online.accounts.Account").current()
  local rows = { { id = "add", label = "ADD FRIEND" } }
  if PM then PM.rows(rows) end -- priv1
  for _, e in ipairs(st.list or {}) do
    if e.state == "incoming" then rows[#rows + 1] = { id = "incoming", entry = e } end
  end
  for _, e in ipairs(st.list or {}) do
    if e.state == "friend" then rows[#rows + 1] = { id = "friend", entry = e } end
  end
  for _, e in ipairs(st.list or {}) do
    if e.state == "outgoing" then rows[#rows + 1] = { id = "outgoing", entry = e } end
  end
  rows[#rows + 1] = { id = "blocked", label = ("BLOCKED (%d)"):format(#(st.blocked or {})) }
  rows[#rows + 1] = { id = "back", label = "BACK" }
  self.rows = rows
  self.index = math.max(1, math.min(idx, #rows))
  self.listAt = st.polledAt
  self:keepVisible(self)
end

function FS:rowLabel(row)
  local e = row.entry
  if not e then return row.label end
  if row.id == "friend" then return e.name .. (e.online and "  ONLINE" or "  OFFLINE") end
  return e.name .. "  " .. (STATE_WORD[row.id] or "")
end

function FS:rowNote(row)
  local e = row.entry
  if not (e and row.id == "friend" and e.online) then return nil end
  local s = e.game or "Online"
  if e.world then s = s .. " - " .. e.world end
  if e.join then s = s .. " (JOIN)" elseif e.joinable then s = s .. " (JOINABLE)" end -- priv1: JOIN when their MY GAME lets friends in
  return s
end

function FS:visibleRows(L)
  L = L or self:layout()
  return math.max(1, math.floor((L.helpY - 2 - L.listY) / L.rowH))
end

-- the list the cursor is on: the friends list (self) or a choice (self.c)
function FS:view()
  if self.page == "choose" then return self.c end
  return self
end

function FS:keepVisible(v)
  v = v or self:view()
  local n = self:visibleRows()
  if v.index <= v.scroll then v.scroll = v.index - 1 end
  if v.index > v.scroll + n then v.scroll = v.index - n end
  v.scroll = math.max(0, math.min(v.scroll, math.max(0, #v.rows - n)))
end

-- a vertical choice (the small screens can't fit 4-6 buttons in a row):
-- options are rows, the question shows in the help lines; onChoice(i), and
-- B / the last option = back
function FS:choose(title, text, options, onChoice)
  self:closeField()
  self.page = "choose"
  self.c = { title = title, text = text, rows = {}, index = 1, scroll = 0, onChoice = onChoice }
  for i, o in ipairs(options) do self.c.rows[i] = { id = i, label = o } end
end

-- a call in the background (Friends.job); onOk(reply)
function FS:run(fnName, words, onOk, onFail, ...)
  self:closeField()
  self.page = "busy"
  self.busyText = words
  self.job = Friends.job(fnName, ...)
  self.jobOk, self.jobFail = onOk, onFail
  self:pump()
end

local function done(self, text)
  return function() Friends.refresh() self:home(true) if text then self:say(text) end end
end
local function failed(self)
  return function(why) self:home(true) self:say(why, true) end
end

local REPORT_REASONS = { "spam", "abuse", "cheat", "name", "other" }
local REPORT_LABELS = { "SPAM", "ABUSE", "CHEATING", "BAD NAME", "OTHER" }

function FS:friendMenu(e)
  self:choose(e.name, (self:rowNote({ id = "friend", entry = e }) or (e.online and "Online." or "Offline."))
           .. " Invite them, remove them, or block / report.", e.join and { "INVITE", "REMOVE", "BLOCK", "REPORT", "JOIN", "BACK" } or { "INVITE", "REMOVE", "BLOCK", "REPORT", "BACK" }, function(i)
    if i == 5 and e.join and self.joinEntry then return self:joinEntry(e) end -- priv1: JOIN their open game
    if i == 1 then
      return self:choose("INVITE " .. e.name, "Invite them to what? (Opens it first if nothing is open.)",
                      { "WORLD", "BATTLE", "TRADE", "BASE", "BACK" }, function(k)
        local purpose = ({ "world", "battle", "trade", "base" })[k]
        if not purpose then return self:home(true) end
        local ok, why = Friends.sendInvite(e.name, purpose)
        self:home(true)
        if ok then self:say(why == "hosting" and "Opening it... the invite goes out when the code is ready." or "Sending the invite...")
        else self:say(why or "Couldn't invite.", true) end
      end)
    elseif i == 2 then
      return self:ask("REMOVE " .. e.name, "Remove " .. e.name .. " from your friends?", { "REMOVE", "BACK" }, function(k)
        if k ~= 1 then return self:home(true) end
        self:run("remove", "Removing...", done(self, e.name .. " removed."), failed(self), e.name)
      end)
    elseif i == 3 then
      return self:blockAsk(e.name)
    elseif i == 4 then
      return self:reportAsk(e.name)
    end
    self:home(true)
  end)
end

function FS:blockAsk(name)
  self:ask("BLOCK " .. name, name .. " won't be able to send you requests or invites, or see when you're online. They aren't told.",
           { "BLOCK", "BACK" }, function(k)
    if k ~= 1 then return self:home(true) end
    self:run("block", "Blocking...", done(self, name .. " is blocked."), failed(self), name, true)
  end)
end

function FS:reportAsk(name)
  local buttons = {}
  for i, l in ipairs(REPORT_LABELS) do buttons[i] = l end
  buttons[#buttons + 1] = "BACK"
  self:choose("REPORT " .. name, "Tell the Link Hub's owner why. (Block them too if you don't want to hear from them.)", buttons, function(k)
    local reason = REPORT_REASONS[k]
    if not reason then return self:home(true) end
    self:run("report", "Reporting...", done(self, "Thanks. The hub owner will look at it."), failed(self), name, reason)
  end)
end

function FS:activate(row)
  local id = row.id
  sound(self.game, "Press_AB")
  if id == "back" then return self:close() end
  if not self.rec then return self:say("Make a Link Hub name first (LINK HUB ACCOUNT > CREATE A NAME).", true) end
  if PM and PM.activate(self, row) then return end -- priv1
  if id == "add" then
    return self:field("FRIEND'S USERNAME", "name", function(text)
      local display, _, words = Names.check(text)
      if not display then return words end
      self:run("add", "Asking " .. display .. "...", function(r)
        Friends.refresh()
        self:home(true)
        self:say(r and r.state == "friend" and ("You and " .. (r.name or display) .. " are friends.")
                 or ("Request sent to " .. (r and r.name or display) .. "."))
      end, failed(self), display)
    end, "Their Link Hub name. They see your request and answer it.")
  elseif id == "incoming" then
    local e = row.entry
    return self:choose(e.name, e.name .. " wants to be your friend.", { "ACCEPT", "DECLINE", "BLOCK", "BACK" }, function(i)
      if i == 1 then self:run("answer", "Accepting...", done(self, "You and " .. e.name .. " are friends."), failed(self), e.name, true)
      elseif i == 2 then self:run("answer", "Declining...", done(self), failed(self), e.name, false)
      elseif i == 3 then self:blockAsk(e.name)
      else self:home(true) end
    end)
  elseif id == "outgoing" then
    local e = row.entry
    return self:choose(e.name, "Waiting for " .. e.name .. " to answer.", { "CANCEL REQUEST", "BACK" }, function(i)
      if i == 1 then self:run("remove", "Cancelling...", done(self, "Request cancelled."), failed(self), e.name)
      else self:home(true) end
    end)
  elseif id == "friend" then
    return self:friendMenu(row.entry)
  elseif id == "blocked" then
    local list = Friends.state().blocked or {}
    if #list == 0 then return self:say("You haven't blocked anyone.") end
    local buttons = {}
    for i = 1, #list do buttons[i] = list[i] end
    buttons[#buttons + 1] = "BACK"
    return self:choose("BLOCKED", "Choose a name to unblock.", buttons, function(i)
      local name = list[i]
      if not name then return self:home(true) end
      self:run("block", "Unblocking...", done(self, name .. " is unblocked."), failed(self), name, false)
    end)
  end
end

---------------------------------------------------------------- input

function FS:pick(i)
  local v = self:view()
  local row = v.rows[i]
  if not row then return end
  v.index = i
  if self.page == "choose" then
    sound(self.game, "Press_AB")
    local c = self.c
    self.c = nil
    return c.onChoice(i)
  end
  return self:activate(row)
end

function FS:press(btn)
  if self.page == "menu" or self.page == "choose" then
    local v = self:view()
    local n = #v.rows
    if btn == "up" then v.index = v.index > 1 and v.index - 1 or n sound(self.game, "Select") self:keepVisible(v)
    elseif btn == "down" then v.index = v.index < n and v.index + 1 or 1 sound(self.game, "Select") self:keepVisible(v)
    elseif btn == "a" or btn == "start" then self:pick(v.index)
    elseif btn == "b" then
      if self.page == "choose" then self:pick(n) else sound(self.game, "Press_AB") self:close() end
    elseif btn == "select" and self.page == "menu" then Friends.refresh() self:say("Refreshing...") end
    return
  end
  return AccountScreen.press(self, btn)
end

function FS:update(dt)
  AccountScreen.update(self, dt)
  -- a fresh list from the poll: rebuild in place (keeps the cursor)
  if self.page == "menu" and not self.closed and Friends.state().polledAt ~= self.listAt then self:home(true) end
end

function FS:wheelmoved(_, dy)
  if self.page ~= "menu" and self.page ~= "choose" then return false end
  local v = self:view()
  local n = self:visibleRows()
  v.scroll = math.max(0, math.min(v.scroll - (dy or 0), math.max(0, #v.rows - n)))
  return true
end

function FS:tap(x, y)
  if self.page ~= "menu" and self.page ~= "choose" then return AccountScreen.tap(self, x, y) end
  local L = self:layout()
  local v = self:view()
  local n = self:visibleRows(L)
  for vi = 1, n do
    local i = v.scroll + vi
    if not v.rows[i] then break end
    local rx, ry, rw, rh = self:rowRect(L, vi)
    if x >= rx and x < rx + rw and y >= ry and y < ry + rh then self:pick(i) return true end
  end
  -- the arrows: tap above / below the list to scroll
  if y < L.listY and v.scroll > 0 then v.scroll = v.scroll - 1 return true end
  if y >= L.listY + n * L.rowH and y < L.helpY and v.scroll + n < #v.rows then v.scroll = v.scroll + 1 return true end
  return false
end

---------------------------------------------------------------- draw

function FS:draw()
  if self.page ~= "menu" and self.page ~= "busy" and self.page ~= "choose" then return AccountScreen.draw(self) end
  local style = self:styleObj()
  local C = require("src.ui.online.CodeStyle").colors
  local L = self:layout()
  style:clear(self.width, self.height)
  local st = Friends.state()
  local help, helpColor = nil, C.dim
  if self.page == "choose" then
    style:text(self.c.title, L.m, 2)
  else
    style:text("FRIENDS", L.m, 2)
    local online = 0
    for _, e in ipairs(st.list or {}) do if e.online then online = online + 1 end end
    style:text(self.rec and (self.rec.name .. ("  -  %d ONLINE"):format(online)) or "NOT SIGNED IN", L.m, 2 + L.lh + 2,
               self.rec and C.good or C.dim)
  end
  if self.page == "busy" then
    help = self.busyText
  else
    local v = self:view()
    local n = self:visibleRows(L)
    for vi = 1, n do
      local i = v.scroll + vi
      local row = v.rows[i]
      if not row then break end
      local x, y, w, h = self:rowRect(L, vi)
      if i == v.index then style:key(x, y, w, h, true, false) end
      local color = row.entry and (row.entry.online and C.good or (row.id == "incoming" and C.ink or C.dim)) or nil
      style:text(self:rowLabel(row), x + 3, y + math.floor((h - L.lh) / 2) + 1, color)
    end
    if v.scroll > 0 then style:text("^", L.W - L.m - 6, L.listY - L.lh - 1, C.dim) end
    if v.scroll + n < #v.rows then style:text("v", L.W - L.m - 6, L.helpY - L.lh - 2, C.dim) end
    if self.page == "choose" then
      help = self.c.text
    else
      local cur = self.rows[self.index]
      help = cur and self:rowNote(cur)
      if not help then
        if st.why then help, helpColor = st.why, C.bad
        elseif not st.polledAt then help = "Asking the Link Hub..."
        else help = "Friends see each other online and can invite each other. SELECT refreshes." end
      end
    end
  end
  if self.flash then help, helpColor = self.flash.text, self.flash.bad and C.bad or C.good end
  if help then
    local lines = style:wrap(help, L.W - 2 * L.m)
    for i = 1, math.min(#lines, 3) do style:text(lines[i], L.m, L.helpY + (i - 1) * (L.lh + 1), helpColor) end
  end
  if love and love.graphics then love.graphics.setColor(1, 1, 1, 1) end
end

return FS
