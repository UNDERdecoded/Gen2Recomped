-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DISCORD IN THE LAUNCHER'S ONLINE HUB (sidebar "Online Hub"): a card on
-- the home page (SIGN IN WITH DISCORD / your name and picture) and a
-- "discord" page (friends, invites, links, the Social SDK's setup state).
-- Installed into LauncherHubScreen by one anchored line (before HubKeys7,
-- so its keyboard focus ring and pad keyboard cover these buttons too);
-- every button is a LauncherHubScreen button: mouse, touch, pad cursor and
-- keyboard all reach it.

local P = {}

local function D() return require("src.online.discord.Discord") end
local function Auth() return require("src.online.discord.Auth") end
local function Api() return require("src.online.discord.DiscordApi") end

local BLURPLE = { 88, 101, 242 }

local STATUS = { online = "ONLINE", streaming = "ONLINE", idle = "AWAY", dnd = "BUSY",
                 offline = "OFFLINE", invisible = "OFFLINE", unknown = "?" }

function P.install(S)
  if S._discordPanel then return end
  S._discordPanel = true
  local oHome = S.drawHome
  function S:drawHome(x, y, w, h)
    if self.page == "discord" then
      local ok, used = pcall(P.drawPage, self, x, y, w, h)
      if ok then return used end
      self._discordErr = tostring(used)
      return self:text("Discord page: " .. tostring(used), x, y, w, self.f.small, self:pal().red)
    end
    local used = oHome(self, x, y, w, h)
    local ok, extra = pcall(P.drawCard, self, x, y + used + 14 * self.s, w)
    if not ok then self._discordErr = tostring(extra) return used end
    return used + 14 * self.s + extra
  end
end

---------------------------------------------------------------- avatar

local avatar = { version = -1, image = nil }

function P.avatarImage()
  local v = Auth().avatarVersion()
  if avatar.version == v and avatar.checked then return avatar.image end
  avatar.version, avatar.checked, avatar.image = v, true, nil
  local bytes = require("src.online.discord.TokenStore").loadAvatar()
  if bytes and love.filesystem and love.filesystem.newFileData then
    local ok, img = pcall(function()
      return love.graphics.newImage(love.filesystem.newFileData(bytes, "avatar.png"))
    end)
    if ok then avatar.image = img end
  end
  return avatar.image
end

-- a round picture (or the first letter on blurple)
function P.drawAvatar(self, x, y, size, name)
  local g = love.graphics
  local img = P.avatarImage()
  g.setColor(BLURPLE[1] / 255, BLURPLE[2] / 255, BLURPLE[3] / 255, 1)
  g.circle("fill", x + size / 2, y + size / 2, size / 2)
  if img then
    -- a textured circle (a fan mesh: no stencil buffer needed)
    if not avatar.mesh or avatar.meshImg ~= img then
      local verts = { { 0.5, 0.5, 0.5, 0.5 } }
      for i = 0, 48 do
        local t = i / 48 * math.pi * 2
        local u, v = 0.5 + 0.5 * math.cos(t), 0.5 + 0.5 * math.sin(t)
        verts[#verts + 1] = { u, v, u, v }
      end
      avatar.mesh = g.newMesh(verts, "fan", "static")
      avatar.mesh:setTexture(img)
      avatar.meshImg = img
    end
    g.setColor(1, 1, 1, 1)
    g.draw(avatar.mesh, x, y, 0, size, size)
  else
    g.setColor(1, 1, 1, 1)
    g.setFont(self.f.head)
    local letter = tostring(name or "?"):sub(1, 1):upper()
    g.printf(letter, x, y + (size - self.f.head:getHeight()) / 2, size, "center")
  end
end

---------------------------------------------------------------- home card

local function qrFor(self, text)
  if self._discordQrText ~= text then
    self._discordQrText = text
    local ok, QrCode = pcall(require, "src.online.QrCode")
    self._discordQr = ok and QrCode.encode(text, { ecl = "M" }) or nil
  end
  return self._discordQr
end

function P.drawCard(self, x, y, w)
  local s, Pal = self.s, self:pal()
  local st = D().state()
  local a = st.auth
  local pad = 16 * s
  local inner = w - 2 * pad
  local bh = 52 * s
  -- measure, then draw (cards draw behind)
  local lines, buttons = {}, {}
  local showQr
  if st.signedIn then
    buttons = {
      { "FRIENDS AND INVITES", function() self:go("discord") end, "accent" },
      { "SIGN OUT", function() Auth().signOut(); self:say("Signed out of Discord") end },
    }
  elseif a.phase == "asking" then
    lines[#lines + 1] = { "Asking the Link Hub...", Pal.ink }
    buttons = { { "CANCEL", function() Auth().cancel() end } }
  elseif a.phase == "browser" then
    lines[#lines + 1] = { "Finish signing in in your browser. This page updates by itself.", Pal.ink }
    if a.pairCode and a.pairUrl then -- xbi1: the device code (Xbox): approve on a phone or PC
      lines[#lines + 1] = { ("On your phone or PC open %s and type  %s"):format(a.pairUrl, a.pairCode), Pal.gold }
    end
    if a.shortUrl then
      lines[#lines + 1] = { "On another device: scan the code or open " .. a.shortUrl, Pal.warning }
      showQr = a.shortUrl
    end
    buttons = {
      { "OPEN THE PAGE AGAIN", function() if a.url then Auth().openURL(a.url) end end, "accent" },
      { "CANCEL", function() Auth().cancel() end },
    }
    if a.phase == "browser" and a.via == "direct" then -- adl2: the browser's address, from the clipboard
      table.insert(buttons, 2, { "PASTE BROWSER ADDRESS", function()
        local okC, text = pcall(function() return love.system.getClipboardText() end)
        local ok, why = Auth().pasteRedirect(okC and text or "")
        if not ok and why then pcall(Auth().notify, "Discord sign-in", why, "warn") end
      end })
    end
  else
    lines[#lines + 1] = { "Sign in to show your Discord name here, see which friends are playing, and invite them to your world or a battle.", Pal.warning }
    if st.sdk.installed then
      lines[#lines + 1] = { "Discord Social SDK found: friends and invites turn on when you sign in.", Pal.playTop or Pal.ink }
    end
    if a.phase == "failed" then lines[#lines + 1] = { tostring(a.why), Pal.red } end
    buttons = { { "SIGN IN WITH DISCORD", function() Auth().signIn() end, "accent" } }
  end
  if st.notice then lines[#lines + 1] = { st.notice, Pal.gold } end
  local headH = self.f.head:getHeight()
  local profileH = st.signedIn and 64 * s or 0
  local textH = 0
  for _, l in ipairs(lines) do textH = textH + self:textHeight(l[1], inner, self.f.small) + 6 * s end
  local qr = showQr and qrFor(self, showQr) or nil
  local cell = qr and math.max(2, math.floor(math.min(inner, 220 * s) / (qr.size + 8))) or 0
  local qrPx = qr and (qr.size + 8) * cell or 0
  local perRow = math.max(1, math.min(#buttons, math.floor((inner + 10 * s) / (220 * s))))
  local rowsB = math.ceil(#buttons / perRow)
  local ch = pad + headH + 12 * s + profileH + (profileH > 0 and 12 * s or 0) + textH
             + (qr and (qrPx + 10 * s) or 0) + rowsB * bh + (rowsB - 1) * 10 * s + pad
  self:card(x, y, w, ch, BLURPLE)
  local cy = y + pad
  self:text("DISCORD", x + pad, cy, inner, self.f.head)
  local pill = st.signedIn and "SIGNED IN" or (a.phase == "browser" and "WAITING") or "OFF"
  self:pill(x + pad + self.f.head:getWidth("DISCORD") + 14 * s, cy + 2 * s, pill,
            st.signedIn and BLURPLE or (a.phase == "browser" and Pal.gold) or Pal.cardBorder)
  cy = cy + headH + 12 * s
  if st.signedIn then
    local name = Api().displayName(st.user)
    P.drawAvatar(self, x + pad, cy, 64 * s, name)
    self:text(name, x + pad + 78 * s, cy + 6 * s, inner - 78 * s, self.f.head, Pal.ink)
    local sub = st.user and st.user.username and ("@" .. st.user.username) or ""
    if st.sdk.ready then sub = sub .. "  -  Discord connected"
    elseif st.sdk.needsSignIn then sub = sub .. "  -  sign in again for friends"
    elseif not st.sdk.installed then sub = sub .. "  -  friends need the Social SDK (PC)" end
    self:text(sub, x + pad + 78 * s, cy + 8 * s + headH, inner - 78 * s, self.f.small, Pal.warning)
    cy = cy + profileH + 12 * s
  end
  for _, l in ipairs(lines) do cy = cy + self:text(l[1], x + pad, cy, inner, self.f.small, l[2]) + 6 * s end
  if qr then
    local okQ, QrCode = pcall(require, "src.online.QrCode")
    if okQ then pcall(QrCode.draw, qr, x + pad, cy, cell) end
    cy = cy + qrPx + 10 * s
  end
  local bw = (inner - (perRow - 1) * 10 * s) / perRow
  for i, b in ipairs(buttons) do
    local col = (i - 1) % perRow
    local row = math.floor((i - 1) / perRow)
    self:button(x + pad + col * (bw + 10 * s), cy + row * (bh + 10 * s), bw, bh, b[1], b[2], b[3])
  end
  return ch
end

---------------------------------------------------------------- the page

function P.drawPage(self, x, y, w, h)
  local s, Pal = self.s, self:pal()
  local top = y
  y = y + self:pageHeader(x, y, w, "DISCORD")
  local st = D().state()
  if not st.signedIn then
    y = y + P.drawCard(self, x, y, w) + 14 * s
    return y - top
  end
  -- who
  local name = Api().displayName(st.user)
  P.drawAvatar(self, x, y, 72 * s, name)
  self:text(name, x + 86 * s, y + 6 * s, w - 86 * s, self.f.head, Pal.ink)
  self:text(st.user and st.user.username and ("@" .. st.user.username) or "", x + 86 * s,
            y + 10 * s + self.f.head:getHeight(), w - 86 * s, self.f.small, Pal.warning)
  y = y + 72 * s + 12 * s
  if st.notice then y = y + self:text(st.notice, x, y, w, self.f.body, Pal.gold) + 10 * s end
  -- an invite waiting for a game
  if st.pendingJoin then
    local inv = st.pendingJoin
    y = y + self:text(("Discord invite: %s (code %s). Pick the game to join with:"):format(inv.kind, inv.code),
                      x, y, w, self.f.body, Pal.ink) + 8 * s
    if inv.kind == "hub" then
      -- a friend's private hub: the JOIN FRIEND page calls it, as if pasted
      self:button(x, y, math.min(w, 300 * s), 48 * s, "OPEN IN JOIN FRIEND", function()
        D().clearPendingJoin()
        self:go("join")
        self.code = inv.code
        self:examine(true)
      end, "accent")
      return y + 48 * s + 14 * s - top
    end
    y = y + self:drawGameGrid(x, y, w, function(v)
      local LH = require("src.online.LauncherHub")
      LH.setPending(D().pendingJoinAction())
      self:launch(v)
    end, inv.game) + 10 * s
    self:button(x, y, math.min(w, 220 * s), 48 * s, "IGNORE", function() D().clearPendingJoin() end)
    y = y + 48 * s + 14 * s
  end
  -- the SDK
  if not st.sdk.ready then
    local msg
    if not st.sdk.installed then
      msg = "Friends, Discord invites and Join buttons need the Discord Social SDK on this PC. Download it from Discord's developer site and put its library (discord_partner_sdk.dll on Windows) in the discord_social_sdk folder of your save folder or next to the game (docs/discord-setup.md). Links below work without it."
    elseif st.sdk.needsSignIn then
      msg = "The Social SDK is installed. Sign out and sign in again so Discord lets the game see your friends."
    else
      msg = "Connecting to Discord... (" .. tostring(st.sdk.why or st.sdk.status) .. ")"
    end
    y = y + self:text(msg, x, y, w, self.f.small, Pal.warning) + 10 * s
    if not st.sdk.installed and love.filesystem and love.filesystem.getSaveDirectory then
      self:button(x, y, math.min(w, 300 * s), 48 * s, "OPEN THE SAVE FOLDER", function()
        local dir = love.filesystem.getSaveDirectory()
        pcall(love.filesystem.createDirectory, "discord_social_sdk")
        pcall(love.system.openURL, "file://" .. dir .. "/discord_social_sdk")
      end)
      y = y + 48 * s + 12 * s
    end
  end
  -- invites in
  if #st.invites > 0 then
    y = y + self:text("INVITES", x, y, w, self.f.head, BLURPLE) + 8 * s
    for _, inv in ipairs(st.invites) do
      local bw = math.min(150 * s, (w - 20 * s) / 3)
      self:text(tostring(inv.name) .. " invited you", x, y + 14 * s, w - 2 * bw - 20 * s, self.f.body, Pal.ink)
      self:button(x + w - 2 * bw - 10 * s, y, bw, 48 * s, "ACCEPT", function() D().accept(inv.id) end, "good")
      self:button(x + w - bw, y, bw, 48 * s, "DECLINE", function() D().decline(inv.id) end)
      y = y + 48 * s + 8 * s
    end
    y = y + 6 * s
  end
  -- friends
  if st.sdk.ready then
    y = y + self:text("FRIENDS", x, y, w, self.f.head, BLURPLE) + 8 * s
    if #st.friends == 0 then
      y = y + self:text("No Discord friends yet.", x, y, w, self.f.small, Pal.warning) + 8 * s
    end
    local narrow = w < 640 * s
    for i, f in ipairs(st.friends) do
      if i > 40 then break end
      local label = f.inGame and "IN GAME" or STATUS[f.status] or "?"
      local color = f.inGame and (Pal.playTop or Pal.link) or (f.status == "online" and BLURPLE) or Pal.cardBorder
      local bw = narrow and (w - 10 * s) / 2 or 170 * s
      local textW = narrow and w or (w - 2 * bw - 20 * s)
      self:text(f.name, x, y + 4 * s, textW, self.f.body, Pal.ink)
      local pw = self:pill(x, y + 10 * s + self.f.body:getHeight(), label, color)
      if f.details and f.inGame then
        self:text(tostring(f.details), x + pw + 10 * s, y + 10 * s + self.f.body:getHeight(), textW - pw - 10 * s,
                  self.f.small, Pal.warning)
      end
      local by = narrow and (y + 18 * s + self.f.body:getHeight() + self.f.small:getHeight() + 8 * s) or y
      local bx = narrow and x or (x + w - 2 * bw - 10 * s)
      if D().canJoin(f) then
        -- (discord r4) JOIN: ask their game to let us in; it answers with an invite
        self:button(bx - (narrow and 0 or (110 * s + 10 * s)), narrow and (by + 58 * s) or by, narrow and w or 110 * s, 48 * s, "JOIN",
          function()
            local ok, why = D().askToJoin(f.id)
            self:say(ok and ("Asked " .. f.name .. " to let you in") or tostring(why), 4)
          end, "gold")
      end
      self:button(bx, by, bw, 48 * s, "INVITE TO WORLD", function() P.invite(self, f, "world") end, "accent")
      self:button(bx + bw + 10 * s, by, bw, 48 * s, "INVITE TO BATTLE", function() P.invite(self, f, "battle") end, "good")
      if narrow and D().canJoin(f) then by = by + 58 * s end
      y = (narrow and (by + 48 * s) or (y + math.max(56 * s, 14 * s + self.f.body:getHeight() + self.f.small:getHeight() + 12 * s))) + 12 * s
    end
    y = y + 6 * s
  end
  -- (discord r4) the invite popup's settings
  y = y + self:text("POPUPS", x, y, w, self.f.head, BLURPLE) + 8 * s
  do
    local ds = D().settings()
    local items = { { "popups", "Invite popups" }, { "friendOnline", "Came online" }, { "quietInLinkBattle", "Quiet in link battles" } }
    local bw2 = math.min(260 * s, (w - 20 * s) / 3)
    for i, it in ipairs(items) do
      local on = ds[it[1]]
      self:button(x + (i - 1) * (bw2 + 10 * s), y, bw2, 48 * s, it[2] .. ": " .. (on and "ON" or "OFF"),
        function() D().setSetting(it[1], not on) end, on and "good" or nil)
    end
    y = y + 48 * s + 14 * s
  end
  -- links for phones / Xbox / anyone
  y = y + self:text("SHARE A LINK", x, y, w, self.f.head, BLURPLE) + 8 * s
  y = y + self:text("Friends on a phone, an Xbox or without Discord: send them a link. It opens the game if installed, or a page with the code.",
                    x, y, w, self.f.small, Pal.warning) + 8 * s
  local LH = require("src.online.LauncherHub")
  if LH.running() then
    self:button(x, y, math.min(w, 300 * s), 48 * s, "COPY MY HUB LINK", function() P.copyLink(self, "world") end, "accent")
  else
    y = y + self:text("Start your hub (YOUR LINK HUB on the home page) to share it; in a game, LINK > DISCORD shares your world or a battle.",
                      x, y, w, self.f.small, Pal.ink) + 8 * s
  end
  y = y + 56 * s
  -- account
  y = y + self:text("ACCOUNT", x, y, w, self.f.head, BLURPLE) + 8 * s
  y = y + self:text("Only you see this. Your hub keeps your Discord id and name to recognise you; UNLINK makes it forget them and revokes the game's access.",
                    x, y, w, self.f.small, Pal.warning) + 8 * s
  local bw = math.min(220 * s, (w - 10 * s) / 2)
  self:button(x, y, bw, 48 * s, "SIGN OUT", function() Auth().signOut(); self:say("Signed out of Discord"); self:go("home") end)
  self:button(x + bw + 10 * s, y, bw, 48 * s, "UNLINK DISCORD", function()
    if self._unlinkArmed and self.t - self._unlinkArmed < 4 then
      Auth().unlink(); self._unlinkArmed = nil
      self:say("Discord unlinked"); self:go("home")
    else
      self._unlinkArmed = self.t
      self:say("Press UNLINK DISCORD again to confirm", 4)
    end
  end, "danger")
  y = y + 48 * s + 14 * s
  return y - top
end

function P.invite(self, f, kind)
  local ok, why = D().inviteFriend(f.id, kind)
  if not ok then self:say(tostring(why), 4) return end
  if why == "pick" then
    -- a battle from the launcher: pick the game; it hosts, and the invite
    -- goes out when the code is ready
    self:pickGame("Battle " .. f.name .. " with", function(v)
      require("src.online.LauncherHub").setPending({ kind = "host" })
      self:launch(v)
    end)
    return
  end
  self:say("Inviting " .. f.name .. "...", 3)
end

function P.copyLink(self, kind)
  local inv, why = D().currentInvite(kind)
  if not inv then self:say(tostring(why), 4) return end
  local text = require("src.online.discord.InviteLink").shareText(D().webBase(), inv)
  self:copy(text, "the link")
end

return P
