-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISCORD MENU, WITHOUT ITS LOOK (discord r4): every game's LINK >
-- DISCORD screen shows the same pages, each drawn with that game's own art
-- (Gen 1-5: DiscordGameScreen on the cartridge font + frame; Colosseum /
-- Colosseum+: ColoDiscord on the disc's windows; XD: XdDiscord on XD's
-- menu pieces). This file is the pages, the rows and what A does; the
-- screens only draw rows and pass buttons.
--
--   local m = DiscordMenu.new({ game = game, field = f, onClose = fn, fit = fn(text, maxChars) })
--   m:rows() -> { { label, value, disabled, act / go / back, kind }, ... }
--   m:title(), m:info() -> lines under the list (state, help, notices)
--   m:press(row) ; m:back() -> true when the menu closed ; m.index
--
-- Pages: root (profile / sign in), friends, friend (JOIN / INVITE TO MY
-- WORLD / INVITE TO A BATTLE), invites, invite (ACCEPT / DECLINE), share,
-- popups (the invite popup settings).
--
-- dinv1: both friends lists (the PC's SDK "friends", the hub's "hubfriends"
-- on phones / Xbox: the PC's shared friends + recent players) start with
-- SEARCH, typed on the running game's OWN naming keyboard: the screen passes
-- opts.keyboard(spec, done) (spec = { title, default, max }; done(text | nil))
-- -- DiscordKeys builds it per game. Without one the old letter rows remain.

local M = {}
M.__index = M

local function D() return require("src.online.discord.Discord") end
local function Auth() return require("src.online.discord.Auth") end

M.STATUS = { online = "ONLINE", streaming = "ONLINE", idle = "AWAY", dnd = "BUSY",
             offline = "OFFLINE", invisible = "OFFLINE", unknown = "?" }

-- shorten to n characters (a name never runs out of its box): "ABCDEFGHIJ." style
function M.abbrev(text, n)
  text = tostring(text or "")
  n = math.max(2, tonumber(n) or 12)
  -- count UTF-8 characters, cut on a character boundary
  local chars = {}
  for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
  if #chars <= n then return text end
  return table.concat(chars, "", 1, n - 1) .. "."
end

-- xbi1: what TYPE A NAME OR ID offers (Discord usernames: a-z 0-9 _ .)
M.SPELL = "abcdefghijklmnopqrstuvwxyz0123456789_."

-- dinv1: what a game keyboard typed -> a Discord name to look for: lower case
-- (Gen 1's keyboard opens on CAPITALS), a space is "_" (most game keyboards
-- have no underscore), only a-z 0-9 _ . kept
function M.cleanTyped(s)
  s = tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s", "_")
  return (s:gsub("[^a-z0-9_%.]", ""):sub(1, 32))
end

-- dinv1: does a friend / contact match the search? (spaces, _ and . ignored)
local function squash(s) return (tostring(s or ""):lower():gsub("[%s_%.]", "")) end
function M.matches(item, filter)
  if not filter or filter == "" then return true end
  local q = squash(filter)
  if q == "" then return true end
  return squash(item.name):find(q, 1, true) ~= nil or (item.username and squash(item.username):find(q, 1, true) ~= nil) or false
end

M.STATUS_SHORT = { online = "ONLINE", streaming = "ONLINE", idle = "AWAY", dnd = "BUSY",
                   offline = "OFF", invisible = "OFF", unknown = "?" }

-- what a friend is doing, short: "IN PLATINUM", "ONLINE", "AWAY", "OFFLINE"
-- (narrow: at most 7 characters -- a Game Boy line)
function M.statusText(f, narrow)
  if type(f) ~= "table" then return "?" end
  if narrow then return f.inGame and "IN GAME" or (M.STATUS_SHORT[f.status] or "?") end
  if f.inGame then
    local g = D().friendGame(f)
    if g and g ~= "the launcher" then return "IN " .. g:upper() end
    return "IN GAME"
  end
  return M.STATUS[f.status] or "?"
end

function M.new(opts)
  opts = opts or {}
  local self = setmetatable({ opts = opts, page = "root", index = 1, stack = {} }, M)
  self.maxName = opts.maxName or 12
  self.narrow = opts.narrow and true or false
  return self
end

function M:go(page, data)
  self.stack[#self.stack + 1] = { page = self.page, index = self.index, data = self.data }
  self.page, self.index, self.data, self.note = page, 1, data, nil
  if page == "friends" or page == "hubfriends" then self.filter, self.waitFind = nil, nil end -- dinv1: a fresh list
end

-- B: one page back; true when the menu itself should close
function M:back()
  local top = table.remove(self.stack)
  if not top then
    if self.opts.onClose then pcall(self.opts.onClose) end
    return true
  end
  self.page, self.index, self.data, self.note = top.page, top.index, top.data, nil
  return false
end

function M:state() return D().state() end

local function onOff(v) return v and "ON" or "OFF" end

function M:rows()
  local st = self:state()
  local a = st.auth
  local n = self.maxName
  local out = {}
  local p = self.page
  if p == "root" then
    if a.phase == "asking" or a.phase == "browser" then
      out[#out + 1] = { label = "OPEN THE PAGE AGAIN", act = "reopen" }
      if a.phase == "browser" and a.via == "direct" then out[#out + 1] = { label = "PASTE BROWSER ADDRESS", act = "paste" } end -- adl2
      out[#out + 1] = { label = "CANCEL SIGN-IN", act = "cancel" }
    elseif not st.signedIn then
      out[#out + 1] = { label = self.narrow and "SIGN IN" or "SIGN IN WITH DISCORD", act = "signin" }
    else
      if st.sdk.ready then
        local on = 0
        for _, f in ipairs(st.friends) do if f.status ~= "offline" and f.status ~= "invisible" then on = on + 1 end end
        out[#out + 1] = { label = "FRIENDS", value = tostring(on), go = "friends" }
      end
      if #st.invites > 0 then out[#out + 1] = { label = "INVITES", value = tostring(#st.invites), go = "invites", hot = true } end
      -- xbi1: invites through the Link Hub (Xbox: no Social SDK there)
      local hub = st.hub or {}
      if hub.active and not st.sdk.ready then
        -- dinv1: FRIENDS like the PC's (the list comes through the hub)
        local on = 0
        for _, c in ipairs(hub.contacts or {}) do if c.online then on = on + 1 end end
        out[#out + 1] = { label = "FRIENDS", value = on > 0 and tostring(on) or nil, go = "hubfriends" }
      elseif not hub.active then
        pcall(function() D().webBase() end) -- asks the hub once whether it routes invites
        if hub.offered then out[#out + 1] = { label = self.narrow and "LINK HUB" or "LINK TO THE HUB", act = "hublink" } end
      end
    end
    out[#out + 1] = { label = "SHARE A LINK", go = "share" }
    do -- acct2: the Link Hub name (friends without Discord; LINK MY DISCORD ties the two)
      local okA, Acc = pcall(require, "src.online.accounts.Account")
      local rec = okA and Acc.current() or nil
      out[#out + 1] = { label = self.narrow and "HUB NAME" or "LINK HUB NAME", value = rec and M.abbrev(rec.name, n) or "NONE", act = "acctname" }
    end
    out[#out + 1] = { label = self.narrow and "MY LOCATION" or "SHOW MY LOCATION", value = onOff(D().settings().showLocation ~= false), act = "toggle", key = "showLocation" } -- onlmods5: Discord, Link Hub friends and world PLAYERS (PlaceNames.showLocation)
    out[#out + 1] = { label = "POPUPS", go = "popups" }
    if st.signedIn then out[#out + 1] = { label = "SIGN OUT", act = "signout" } end
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "friends" then
    self:searchRows(out) -- dinv1
    local shown = 0
    for _, f in ipairs(st.friends) do
      if M.matches(f, self.filter) then
        shown = shown + 1
        out[#out + 1] = { label = M.abbrev(f.name, n):upper(), value = M.statusText(f, self.narrow), friend = f,
                          dim = f.status == "offline" or f.status == "invisible", hot = f.inGame }
      end
    end
    if shown == 0 then out[#out + 1] = { label = self.filter and "NO MATCH" or "NO FRIENDS YET", disabled = true } end
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "friend" then
    local f = self.data
    if f and D().canJoin(f) then out[#out + 1] = { label = "JOIN", act = "join" } end
    out[#out + 1] = { label = self.narrow and "INVITE: WORLD" or "INVITE TO MY WORLD", act = "invite", kind = "world" }
    out[#out + 1] = { label = self.narrow and "INVITE: BATTLE" or "INVITE TO A BATTLE", act = "invite", kind = "battle" }
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "invites" then
    for _, inv in ipairs(st.invites) do
      out[#out + 1] = { label = M.abbrev(inv.name, n):upper(),
                        value = inv.kind == "request" and (self.narrow and "ASKS" or "ASKS TO JOIN") or "INVITE",
                        invite = inv, hot = true }
    end
    if #out == 0 then out[1] = { label = "NO INVITES", disabled = true } end
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "invite" then
    out[#out + 1] = { label = (self.data and self.data.kind == "request") and "LET THEM IN" or "ACCEPT", act = "accept" }
    out[#out + 1] = { label = "DECLINE", act = "decline" }
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "share" then
    out[#out + 1] = { label = "MY WORLD", act = "share", kind = "world" }
    out[#out + 1] = { label = "A BATTLE", act = "share", kind = "battle" }
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "hubfriends" then -- xbi1: recent players + type a name
    local HI = require("src.online.discord.HubInvites")
    HI.contacts()
    -- dinv1: a hub search that found someone: straight to their INVITE page
    if self.waitFind and st.hub and st.hub.found and not st.hub.finding then
      self.waitFind = nil
      self:go("hubfriend", st.hub.found)
      return self:rows()
    end
    self:searchRows(out) -- dinv1: SEARCH with the game's own keyboard
    -- dinv1: in the game now first, then friends (shared from the PC), then recent players
    local list = {}
    for i, c in ipairs(st.hub and st.hub.contacts or {}) do
      if M.matches(c, self.filter) then list[#list + 1] = { c = c, i = i } end
    end
    table.sort(list, function(a, b)
      local ka, kb = (a.c.online and 0 or 2) + (a.c.friend and 0 or 1), (b.c.online and 0 or 2) + (b.c.friend and 0 or 1)
      if ka ~= kb then return ka < kb end
      return a.i < b.i
    end)
    for _, e in ipairs(list) do
      local c = e.c
      local value = c.online and (self.narrow and "ON" or "IN GAME") or (c.friend and (self.narrow and "OFF" or "FRIEND")) or nil
      out[#out + 1] = { label = M.abbrev(c.name or "?", n):upper(), contact = c, value = value, hot = c.online,
                        dim = c.friend and not c.online }
    end
    if self.filter and #list == 0 then
      out[#out + 1] = { label = self.narrow and "FIND ON HUB" or "FIND ON THE LINK HUB", act = "hubfindfilter" }
    end
    if not self.opts.keyboard then -- no game keyboard here: the old letter rows
      out[#out + 1] = { label = self.narrow and "TYPE A NAME" or "TYPE A NAME OR ID", go = "spell" }
    end
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "hubfriend" then
    out[#out + 1] = { label = self.narrow and "INVITE: WORLD" or "INVITE TO MY WORLD", act = "hubinvite", kind = "world" }
    out[#out + 1] = { label = self.narrow and "INVITE: BATTLE" or "INVITE TO A BATTLE", act = "hubinvite", kind = "battle" }
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "spell" then
    if self.waitFind and st.hub and st.hub.found and not st.hub.finding then
      -- found: straight to that person's INVITE page
      self.waitFind, self.spell = nil, ""
      local who = st.hub.found
      self:back()
      self:go("hubfriend", who)
      return self:rows()
    end
    self.spell = self.spell or ""
    out[#out + 1] = { label = "NAME", value = (self.spell ~= "" and self.spell or "") .. "_", disabled = true }
    out[#out + 1] = { label = "SEARCH", act = "hubfind", disabled = self.spell == "" }
    out[#out + 1] = { label = "DELETE", act = "spelldel", disabled = self.spell == "" }
    out[#out + 1] = { label = "BACK", back = true }
    for ch in M.SPELL:gmatch(".") do out[#out + 1] = { label = ch, act = "spellchar", ch = ch } end
  elseif p == "popups" then
    local s = D().settings()
    out[#out + 1] = { label = self.narrow and "INVITES" or "INVITE POPUPS", value = onOff(s.popups), act = "toggle", key = "popups" }
    out[#out + 1] = { label = self.narrow and "CAME ONLINE" or "FRIEND ONLINE", value = onOff(s.friendOnline), act = "toggle", key = "friendOnline" }
    out[#out + 1] = { label = self.narrow and "QUIET IN LINK" or "QUIET IN LINK BATTLES", value = onOff(s.quietInLinkBattle), act = "toggle", key = "quietInLinkBattle" }
    if st.sdk.ready then -- dinv1: the PC shares its friends with the player's phone (opt-in)
      out[#out + 1] = { label = self.narrow and "SHARE FRIENDS" or "FRIENDS ON MY PHONE", value = onOff(s.shareFriends), act = "toggle", key = "shareFriends" }
    end
    out[#out + 1] = { label = "BACK", back = true }
  end
  return out
end

-- dinv1: the SEARCH row (+ CLEAR) at the top of both friends lists
function M:searchRows(out)
  local v = self.filter and M.abbrev(self.filter, self.narrow and 7 or 12):upper() or nil
  out[#out + 1] = { label = "SEARCH", value = v, act = "search", search = true }
  if self.filter then out[#out + 1] = { label = self.narrow and "CLEAR" or "CLEAR SEARCH", act = "clearsearch" } end
end

-- dinv1: the search typed (keyboard or letter rows): filter the list; on the
-- hub list, a name nobody in it matches is looked up on the Link Hub
function M:setFilter(text)
  local f = M.cleanTyped(text)
  self.filter = f ~= "" and f or nil
  self.index = 1
  if self.filter and self.page == "hubfriends" then
    local st = self:state()
    local any = false
    for _, c in ipairs(st.hub and st.hub.contacts or {}) do if M.matches(c, self.filter) then any = true break end end
    if not any and #self.filter >= 2 then self:hubFind(self.filter) end
  end
end

function M:hubFind(name)
  local HI = require("src.online.discord.HubInvites")
  local ok, why = HI.find(name)
  if not ok and why then self.note = tostring(why) end
  self.waitFind = ok and true or nil
end

-- dinv1: open the game's own naming keyboard (the host screen's opts.keyboard),
-- else the old letter rows
function M:openSearch()
  local me = self
  if self.opts.keyboard then
    local ok = pcall(self.opts.keyboard, { title = self.narrow and "NAME?" or "DISCORD NAME?", default = self.filter or "",
      max = 10 }, function(text)
      if text ~= nil then me:setFilter(text) end
    end)
    if ok then return end
  end
  self.spellFor, self.spell = "filter", self.filter or ""
  self:go("spell")
end

function M:title()
  local st = self:state()
  if self.page == "root" then
    if st.signedIn then
      local name = M.abbrev(require("src.online.discord.DiscordApi").displayName(st.user), self.maxName):upper()
      return self.narrow and name or ("DISCORD: " .. name)
    end
    return "DISCORD"
  elseif self.page == "friends" then return "FRIENDS"
  elseif self.page == "friend" then return M.abbrev(self.data and self.data.name or "?", self.maxName + 4):upper()
  elseif self.page == "invites" then return "INVITES"
  elseif self.page == "invite" then return M.abbrev(self.data and self.data.name or "?", self.maxName + 4):upper()
  elseif self.page == "share" then return "SHARE A LINK"
  elseif self.page == "popups" then return "POPUPS"
  elseif self.page == "hubfriends" then return "FRIENDS" -- xbi1; dinv1: the PC's name
  elseif self.page == "hubfriend" then return M.abbrev(self.data and self.data.name or "?", self.maxName + 4):upper()
  elseif self.page == "spell" then return self.narrow and "NAME OR ID" or "DISCORD NAME OR ID"
  end
  return "DISCORD"
end

-- the line(s) under the list: a fresh note, else the page's state
function M:info()
  local st = self:state()
  if self.note then return self.note end
  if st.notice then return st.notice end
  local a = st.auth
  if self.page == "root" then
    if a.phase == "asking" then return "Asking Discord..." end
    if a.phase == "browser" and a.pairCode and a.pairUrl then -- xbi1: the device code
      return ("On a phone or PC open %s and type %s"):format(a.pairUrl, a.pairCode)
    end
    if a.phase == "browser" then return "Finish signing in in your browser." end
    if a.phase == "failed" then return tostring(a.why) end
    if not st.signedIn then return "Opens Discord in your browser. Your password never reaches the game." end
    if st.sdk.needsSignIn then return "Sign out and in again to turn on friends and invites." end
    if not st.sdk.ready and st.hub and st.hub.active then return "Friends and invites through the Link Hub." end -- dinv1
    if not st.sdk.installed then return "Friends and invites need Discord's library (PC). Sign-in and links work here." end
    if not st.sdk.ready then return "Can't reach Discord right now (" .. tostring(st.sdk.why or st.sdk.status) .. ")." end
    return "Friends, invites and links."
  elseif self.page == "friends" then
    local row = self:rows()[self.index]
    local f = row and row.friend
    if f then return f.details and tostring(f.details) or M.statusText(f) end
    if row and row.search then return "Type a name with the game's keyboard to find a friend in the list." end -- dinv1
  elseif self.page == "friend" then
    local f = self.data
    if f then
      local t = M.statusText(f)
      if f.details and f.inGame then t = t .. ": " .. tostring(f.details) end
      -- upd1: say what to do, not just that nothing is open on their side
      if not D().canJoin(f) and f.inGame then t = t .. " (not hosting yet: ask them to invite you)" end
      return t
    end
  elseif self.page == "invite" then
    local inv = self.data
    if inv then
      if inv.kind == "request" then return inv.name .. " wants to join you. LET THEM IN sends them your code." end
      return inv.name .. " invited you" .. (inv.game and (" (" .. inv.game .. ")") or "") .. "."
    end
  elseif self.page == "share" then
    return "Copies a link with your code: friends on phones and Xbox can join with it."
  elseif self.page == "popups" then
    local row = self:rows()[self.index] -- dinv1
    if row and row.key == "shareFriends" then
      if not (st.hub and st.hub.active) then return "Your phone gets this PC's friends list through the Link Hub: LINK TO THE HUB first (DISCORD menu)." end
      return "ON: your friends' names reach your phone / Xbox through your Link Hub (only you see them; kept 30 days). OFF wipes them."
    end
    return "A popup over the game when a friend invites you. HOLD the button shown to accept."
  elseif self.page == "hubfriends" then -- xbi1
    local h = st.hub or {}
    if h.finding then return "Looking on the Link Hub..." end -- dinv1
    if self.waitFind and h.findWhy then return h.findWhy end -- dinv1
    if h.loading and #(h.contacts or {}) == 0 then return "Asking the Link Hub..." end
    if h.why then return "Link Hub: " .. tostring(h.why) end
    local row = self:rows()[self.index] -- dinv1
    if row and row.search then return "Type a name with the game's keyboard (a space types _). A name not in the list is looked up on the Link Hub." end
    local anyFriend = false
    for _, c in ipairs(h.contacts or {}) do if c.friend then anyFriend = true break end end
    if not anyFriend then -- dinv1
      return "Your Discord friends show here once your PC shares them: on the PC, DISCORD > POPUPS > FRIENDS ON MY PHONE. Players you invite show here too."
    end
    return "Invites go through the Link Hub: friends on PC, phone or Xbox."
  elseif self.page == "hubfriend" then
    local c = self.data or {}
    return (c.online and "In the game now." or "Not in the game: the hub's bot messages them on Discord.")
  elseif self.page == "spell" then
    local h = st.hub or {}
    if h.finding then return "Looking..." end
    if h.findWhy then return h.findWhy end
    return "A Discord username linked on this Link Hub, or a Discord user ID (numbers)."
  end
  return nil
end

-- acct2: LINK HUB NAME -> the account screen: the host's own opener
-- (opts.openAccount: a game with a screen stack), else the Colosseum / XD
-- window stack (the Discord menu closes so the account window is on top)
function M.openAccount(self)
  if self.opts.openAccount then
    local ok, e = pcall(self.opts.openAccount)
    if not ok then self.note = tostring(e) end
    return nil
  end
  local okC, CO = pcall(require, "src.colosseum.online.ColoOnline")
  local co = okC and type(CO) == "table" and CO.current or nil
  if co then
    co:push(require("src.ui.online.colosseum.ColoAccount").screen())
    return "close"
  end
  self.note = "Open LINK SETTINGS > LINK HUB ACCOUNT."
  return nil
end

-- A on a row; returns what the screen should do next ("close" or nil)
function M:press(row)
  if not row or row.disabled then return nil end
  if row.back then return self:back() and "close" or nil end
  if row.go then self:go(row.go) return nil end
  if row.friend then self:go("friend", row.friend) return nil end
  if row.invite then self:go("invite", row.invite) return nil end
  if row.contact then self:go("hubfriend", row.contact) return nil end -- xbi1
  local A, Dc = Auth(), D()
  local act = row.act
  -- xbi1: invites through the Link Hub
  if act == "hublink" then A.signIn({ via = "hub" }) return nil end
  if act == "acctname" then return M.openAccount(self) end -- acct2
  -- dinv1: SEARCH (the game's keyboard), CLEAR, FIND ON THE LINK HUB
  if act == "search" then self:openSearch() return nil end
  if act == "clearsearch" then self.filter, self.waitFind, self.index = nil, nil, 1 return nil end
  if act == "hubfindfilter" then self:hubFind(self.filter or "") return nil end
  if act == "hubfind" and self.spellFor == "filter" then
    local text = self.spell or ""
    self.spellFor, self.spell = nil, ""
    self:back()
    self:setFilter(text)
    return nil
  end
  if act == "spellchar" then
    self.spell = ((self.spell or "") .. row.ch):sub(1, 32)
    return nil
  elseif act == "spelldel" then
    self.spell = (self.spell or ""):sub(1, -2)
    return nil
  elseif act == "hubfind" then
    local HI = require("src.online.discord.HubInvites")
    local ok, why = HI.find(self.spell or "")
    if not ok and why then self.note = tostring(why) end
    self.waitFind = true
    return nil
  elseif act == "hubinvite" then
    local HI = require("src.online.discord.HubInvites")
    local c = self.data or {}
    local ok, why = HI.send(c.id, row.kind, { name = c.name })
    if ok and why == "hosting" then
      self.note = "Hosting: the invite goes out when the code is ready."
      if self.opts.onHosting then self.opts.onHosting() end
      return "close"
    end
    self.note = ok and ("Sending the invite to " .. tostring(c.name) .. "...") or tostring(why)
    return nil
  end
  if act == "signin" then A.signIn()
  elseif act == "cancel" then A.cancel()
  elseif act == "reopen" then local s = A.status() if s.url then A.openURL(s.url) end
  elseif act == "paste" then -- adl2
    local okC, text = pcall(function() return love.system.getClipboardText() end)
    local ok, why = A.pasteRedirect(okC and text or "")
    self.note = ok and "Finishing the sign-in..." or (why and tostring(why) or self.note)
  elseif act == "signout" then A.signOut() self.note = "Signed out."
  elseif act == "toggle" then local s = Dc.settings() Dc.setSetting(row.key, not s[row.key])
    if row.key == "showLocation" then -- onlmods5
      self.note = s.showLocation and "Friends see where you are." or "Your place is hidden: friends see only the game."
      pcall(function() require("src.online.accounts.Friends").refresh() end)
    end
    if row.key == "shareFriends" then -- dinv1: share now / wipe now
      local HI = require("src.online.discord.HubInvites")
      if not HI.active() then self.note = "LINK TO THE HUB first: your phone gets the list through it."
      elseif s.shareFriends then HI.syncFriends(Dc.state().friends, true); self.note = "Sharing your friends with your phone."
      else HI.syncFriends({}, true); self.note = "Your friends list was taken off the Link Hub." end
    end
  elseif act == "join" then
    local ok, why = Dc.askToJoin(self.data.id)
    self.note = ok and ("Asked " .. self.data.name .. " to let you in.") or tostring(why)
  elseif act == "invite" then
    local ok, why = Dc.inviteFriend(self.data.id, row.kind)
    if ok and why == "hosting" then self.note = "Hosting: the invite goes out when the code is ready."
      if self.opts.onHosting then self.opts.onHosting() end
      return "close"
    elseif ok and why == "pick" then self.note = "Pick a game first: the invite goes out once it hosts." -- upd1
    elseif ok then self.note = "Invite sent to " .. self.data.name .. "."
    else self.note = tostring(why) end
  elseif act == "accept" then
    local inv = self.data
    self:back()
    if inv then Dc.accept(inv.id) end
    return inv and inv.kind ~= "request" and "close" or nil
  elseif act == "decline" then
    local inv = self.data
    self:back()
    if inv then Dc.decline(inv.id) end
  elseif act == "share" then
    self.note = M.share(row.kind)
  end
  return nil
end

-- copy (or the OS share sheet) a link for one's world / battle
function M.share(kind)
  local Dc = D()
  local inv, why = Dc.currentInvite(kind)
  if not inv then
    return why == "hosting" and "Host first (LINK > HOST shows a code), then share it here." or tostring(why)
  end
  local InviteLink = require("src.online.discord.InviteLink")
  local text = InviteLink.shareText(Dc.webBase and Dc.webBase() or nil, inv)
  local shared = false
  local sys = love and love.system
  if sys and type(sys.shareText) == "function" then
    local ok, res = pcall(sys.shareText, text, "RetroRecomped invite")
    shared = ok and res ~= false
  end
  if not shared and sys and sys.setClipboardText then pcall(sys.setClipboardText, text) end
  return (shared and "Shared: " or "Copied: ") .. (InviteLink.deepLink(inv) or inv.code)
end

-- the selection kept on a usable row
function M:clamp()
  local rows = self:rows()
  if self.index > #rows then self.index = #rows end
  if self.index < 1 then self.index = 1 end
  if rows[self.index] and rows[self.index].disabled then
    for i, r in ipairs(rows) do if not r.disabled then self.index = i break end end
  end
  return rows
end

function M:move(d)
  local rows = self:clamp()
  local n = #rows
  if n == 0 then return false end
  local i = self.index
  for _ = 1, n do
    i = (i - 1 + d) % n + 1
    if not rows[i].disabled then break end
  end
  local moved = i ~= self.index
  self.index = i
  return moved
end

return M
