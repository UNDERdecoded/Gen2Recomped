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
        out[#out + 1] = { label = self.narrow and "INVITE" or "INVITE A FRIEND", go = "hubfriends" }
      elseif not hub.active then
        pcall(function() D().webBase() end) -- asks the hub once whether it routes invites
        if hub.offered then out[#out + 1] = { label = self.narrow and "LINK HUB" or "LINK TO THE HUB", act = "hublink" } end
      end
    end
    out[#out + 1] = { label = "SHARE A LINK", go = "share" }
    out[#out + 1] = { label = "POPUPS", go = "popups" }
    if st.signedIn then out[#out + 1] = { label = "SIGN OUT", act = "signout" } end
    out[#out + 1] = { label = "BACK", back = true }
  elseif p == "friends" then
    for _, f in ipairs(st.friends) do
      out[#out + 1] = { label = M.abbrev(f.name, n):upper(), value = M.statusText(f, self.narrow), friend = f,
                        dim = f.status == "offline" or f.status == "invisible", hot = f.inGame }
    end
    if #out == 0 then out[1] = { label = "NO FRIENDS YET", disabled = true } end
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
    for _, c in ipairs(st.hub and st.hub.contacts or {}) do
      out[#out + 1] = { label = M.abbrev(c.name or "?", n):upper(), contact = c,
                        value = c.online and (self.narrow and "ON" or "IN GAME") or nil, hot = c.online }
    end
    out[#out + 1] = { label = self.narrow and "TYPE A NAME" or "TYPE A NAME OR ID", go = "spell" }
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
    out[#out + 1] = { label = "BACK", back = true }
  end
  return out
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
  elseif self.page == "hubfriends" then return self.narrow and "INVITE" or "INVITE A FRIEND" -- xbi1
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
    if not st.sdk.installed then return "Friends and invites need Discord's library (PC). Sign-in and links work here." end
    if not st.sdk.ready then return "Can't reach Discord right now (" .. tostring(st.sdk.why or st.sdk.status) .. ")." end
    return "Friends, invites and links."
  elseif self.page == "friends" then
    local row = self:rows()[self.index]
    local f = row and row.friend
    if f then return f.details and tostring(f.details) or M.statusText(f) end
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
    return "A popup over the game when a friend invites you. HOLD the button shown to accept."
  elseif self.page == "hubfriends" then -- xbi1
    local h = st.hub or {}
    if h.loading and #(h.contacts or {}) == 0 then return "Asking the Link Hub..." end
    if h.why then return "Link Hub: " .. tostring(h.why) end
    if #(h.contacts or {}) == 0 then
      return "Players you invite or who invite you show here. Or TYPE A NAME OR ID."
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
    local ok, res = pcall(sys.shareText, text, "Gen2Recomped invite")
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
