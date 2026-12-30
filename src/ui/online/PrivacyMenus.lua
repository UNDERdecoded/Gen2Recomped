-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- priv1: the FRIENDS screen's PRIVACY & GROUP, PUBLIC GAMES and JOIN menus
-- (docs/online-accounts.md "Privacy, groups and channels"). Installed into
-- FriendsScreen (one line); every page is FriendsScreen's own vertical
-- choice / field / busy page, so pad, keyboard and touch all work as there.

local Social = require("src.online.accounts.Social")
local Friends = require("src.online.accounts.Friends")

local PM = {}

local VIEW_HELP = {
  everyone = "You see everyone in the Link Hub's worlds, and they see you.",
  friends = "You see only your friends, and only friends see you.",
  group = "You see only your group (and its bases), and only they see you.",
}
local ACCESS_HELP = {
  private = "Nobody can JOIN your game. Invite people yourself.",
  friends = "Friends see JOIN on your game in their friends list.",
  public = "Anyone on this Link Hub can find and JOIN your game (PUBLIC GAMES).",
}

-- onlmods5: SHOW MY LOCATION (Discord.settings().showLocation, a device setting; default ON)
function PM.showLocation()
  local ok, on = pcall(function() return require("src.online.PlaceNames").showLocation() end)
  return not ok or on ~= false
end
function PM.toggleLocation()
  local on = not PM.showLocation()
  pcall(function() require("src.online.discord.Discord").setSetting("showLocation", on) end)
  return on
end

function PM.install(FS)
  if FS._priv1 then return end
  FS._priv1 = true

  -- a Social call in the background (like FS:run with Friends)
  function FS:runSocial(fnName, words, onOk, onFail, ...)
    self:closeField()
    self.page = "busy"
    self.busyText = words
    self.job = Social.job(fnName, ...)
    self.jobOk, self.jobFail = onOk, onFail
    self:pump()
  end

  local function ok(self, text) return function() Friends.refresh() self:home(true) if text then self:say(text) end end end
  local function bad(self) return function(why) self:home(true) self:say(why, true) end end

  function FS:privacyMenu()
    self.flash = nil -- the question / roster shows in the help lines, not an old note
    local st = Social.state()
    local g = st.group
    local opts = { "VIEW MODE: " .. (Social.VIEW_LABEL[st.view] or "EVERYONE"),
                   "MY GAME: " .. (Social.ACCESS_LABEL[st.access] or "FRIENDS CAN JOIN"),
                   "GROUP: " .. (g and g.name or "NONE"),
                   "SHOW MY LOCATION: " .. (PM.showLocation() and "ON" or "OFF"), "BACK" } -- onlmods5
    self:choose("PRIVACY & GROUP", (VIEW_HELP[st.view] or "") .. " Both players' modes must allow it.", opts, function(i)
      if i == 1 then return self:viewMenu()
      elseif i == 2 then return self:accessMenu()
      elseif i == 3 then return self:groupMenu()
      elseif i == 4 then -- onlmods5: SHOW MY LOCATION (this device; Discord menu has the same row)
        local on = PM.toggleLocation()
        Friends.refresh()
        self:privacyMenu()
        return self:say(on and "Friends see where you are." or "Your place is hidden: friends, Discord and world PLAYERS see only the game.")
      end
      self:home(true)
    end)
  end

  function FS:viewMenu()
    self.flash = nil -- the question / roster shows in the help lines, not an old note
    local labels = {}
    for i, v in ipairs(Social.VIEWS) do labels[i] = Social.VIEW_LABEL[v] end
    labels[#labels + 1] = "BACK"
    self:choose("VIEW MODE", "Who you see in the Link Hub's worlds. It works both ways: people you can't see can't see you.", labels, function(i)
      local v = Social.VIEWS[i]
      if not v then return self:privacyMenu() end
      self:runSocial("setView", "Saving...", ok(self, "View mode: " .. Social.VIEW_LABEL[v] .. ". " .. VIEW_HELP[v]), bad(self), v)
    end)
  end

  function FS:accessMenu()
    self.flash = nil -- the question / roster shows in the help lines, not an old note
    local labels = {}
    for i, v in ipairs(Social.ACCESS) do labels[i] = Social.ACCESS_LABEL[v] end
    labels[#labels + 1] = "BACK"
    self:choose("MY GAME", "Who may JOIN the world / battle you have open.", labels, function(i)
      local v = Social.ACCESS[i]
      if not v then return self:privacyMenu() end
      self:runSocial("setAccess", "Saving...", ok(self, ACCESS_HELP[v]), bad(self), v)
    end)
  end

  function FS:groupMenu()
    self.flash = nil -- the question / roster shows in the help lines, not an old note
    local g = Social.state().group
    if not g then
      return self:choose("GROUP", "A group sees each other in GROUP ONLY mode and has its own GROUP chat. Up to 12 friends.",
                         { "CREATE A GROUP", "BACK" }, function(i)
        if i ~= 1 then return self:privacyMenu() end
        self:field("GROUP NAME", "name", function(text)
          if type(text) ~= "string" or #text < 3 then return "3 letters or more." end
          self:runSocial("createGroup", "Creating...", ok(self, "Group made. Invite friends from PRIVACY & GROUP > GROUP."), bad(self), text)
        end, "3-20 letters. Everyone in the group sees it.")
      end)
    end
    local names = {}
    for _, m in ipairs(g.members or {}) do
      names[#names + 1] = m.name .. (m.owner and " (LEADER)" or "") .. (m.online and " ONLINE" or "")
    end
    local owner = g.you == "owner"
    local opts = owner and { "INVITE A FRIEND", "REMOVE A MEMBER", "LEAVE GROUP", "BACK" } or { "LEAVE GROUP", "BACK" }
    self:choose("GROUP: " .. tostring(g.name), table.concat(names, ", "), opts, function(i)
      local what = opts[i]
      if what == "INVITE A FRIEND" then
        local list, inGroup = {}, {}
        for _, m in ipairs(g.members or {}) do inGroup[m.name] = true end
        for _, e in ipairs(Friends.state().list or {}) do
          if e.state == "friend" and not inGroup[e.name] then list[#list + 1] = e.name end
        end
        if #list == 0 then self:home(true) return self:say("All your friends are in the group (or you have none yet).") end
        list[#list + 1] = "BACK"
        return self:choose("INVITE TO " .. tostring(g.name), "Choose a friend.", list, function(k)
          if k == #list then return self:groupMenu() end
          self:runSocial("invite", "Inviting...", ok(self, "Invited " .. list[k] .. "."), bad(self), list[k])
        end)
      elseif what == "REMOVE A MEMBER" then
        local list = {}
        for _, m in ipairs(g.members or {}) do if not m.you then list[#list + 1] = m.name end end
        if #list == 0 then self:home(true) return self:say("Nobody else is in the group.") end
        list[#list + 1] = "BACK"
        return self:choose("REMOVE", "Choose who leaves the group.", list, function(k)
          if k == #list then return self:groupMenu() end
          self:runSocial("kick", "Removing...", ok(self, list[k] .. " left the group."), bad(self), list[k])
        end)
      elseif what == "LEAVE GROUP" then
        return self:ask("LEAVE " .. tostring(g.name), "Leave the group?" .. (owner and " The longest-standing member leads it next." or ""),
                        { "LEAVE", "BACK" }, function(k)
          if k ~= 1 then return self:groupMenu() end
          self:runSocial("leave", "Leaving...", ok(self, "You left the group."), bad(self))
        end)
      end
      self:privacyMenu()
    end)
  end

  function FS:groupInviteMenu(inv)
    self.flash = nil -- the question / roster shows in the help lines, not an old note
    self:choose("GROUP INVITE", tostring(inv.fromName) .. " invites you to the group " .. tostring(inv.group) .. ".",
                { "JOIN GROUP", "DECLINE", "BACK" }, function(i)
      if i == 1 then self:runSocial("answer", "Joining...", ok(self, "You joined " .. tostring(inv.group) .. "."), bad(self), inv.id, true)
      elseif i == 2 then self:runSocial("answer", "Declining...", ok(self), bad(self), inv.id, false)
      else self:home(true) end
    end)
  end

  function FS:joinEntry(e)
    local done, why = Social.join(e)
    self:home(true)
    if done then self:say("Joining " .. tostring(e.name) .. "...") else self:say(why or "Couldn't join.", true) end
  end

  function FS:gamesMenu()
    self:runSocial("games", "Looking...", function(r)
      local list = type(r) == "table" and r.list or {}
      if #list == 0 then self:home(true) return self:say("No PUBLIC games right now.") end
      local labels = {}
      for i, e in ipairs(list) do
        labels[i] = tostring(e.name) .. " - " .. tostring(e.game or "?") .. (e.world and (" / " .. e.world) or "")
      end
      labels[#labels + 1] = "BACK"
      self.flash = nil
      self:choose("PUBLIC GAMES", "Games anyone on this Link Hub may JOIN.", labels, function(k)
        local e = list[k]
        if not e then return self:home(true) end
        self:joinEntry(e)
      end)
    end, bad(self))
  end
end

-- the rows FriendsScreen:home adds (after ADD FRIEND)
function PM.rows(rows)
  rows[#rows + 1] = { id = "privacy", label = "PRIVACY & GROUP" }
  rows[#rows + 1] = { id = "games", label = "PUBLIC GAMES" }
  for _, inv in ipairs(Social.state().invites or {}) do
    rows[#rows + 1] = { id = "ginvite", inv = inv, label = "GROUP INVITE: " .. tostring(inv.group) }
  end
end

-- FriendsScreen:activate: true when handled here
function PM.activate(self, row)
  if row.id == "privacy" then self:privacyMenu() return true end
  if row.id == "games" then self:gamesMenu() return true end
  if row.id == "ginvite" then self:groupInviteMenu(row.inv) return true end
  return false
end

return PM
