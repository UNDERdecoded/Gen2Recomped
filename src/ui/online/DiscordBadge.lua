-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISCORD CHIP, TOP RIGHT OF THE LAUNCHER (on every launcher screen).
--
--   signed out   a blurple "SIGN IN" chip (with the Discord mark drawn in
--                plain shapes -- no official art is used)
--   signing in   "FINISH IN BROWSER" + a spinner
--   signed in    the player's Discord picture and name
--
-- Pressing it opens a small menu under it: PROFILE AND FRIENDS (the Online
-- Hub's DISCORD page; "friends" when the Social SDK is there), INVITE A
-- FRIEND, SIGN OUT -- or SIGN IN WITH DISCORD / CANCEL when signed out.
--
-- Input: mouse and touch on the chip and the rows; the pad's virtual cursor
-- + A clicks them too, and while the menu is open the D-pad moves, A picks,
-- B closes; the keyboard opens it with F2, then arrows / Enter / Esc. Sizes
-- follow the launcher's scale (imp._s); on a narrow window (a phone) the
-- chip shrinks to the picture / mark alone.
--
-- RomImporter has single "-- discord1" lines: after the top bar is drawn
-- (where it sits), at the end of draw (the menu, on top), and first in
-- mousepressed / keypressed / gamepadpressed.

local M = {}

M.BLURPLE = { 88 / 255, 101 / 255, 242 / 255 }
M.HOTKEY = "f2"

local function D() return require("src.online.discord.Discord") end
local function Auth() return require("src.online.discord.Auth") end
local function now() return love and love.timer and love.timer.getTime() or os.clock() end

local function inside(r, x, y)
  return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h
end

-- the top bar was just drawn: remember where (classic layout: the window)
function M.bar(imp, x, y, w, h)
  imp._discordBar = { x = x, y = y, w = w, h = h, at = now() }
end

local function font(imp) return imp.hintFont or love.graphics.getFont() end

-- the Discord mark in plain shapes: a rounded "controller" face with two eyes
local function mark(cx, cy, r)
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.ellipse("fill", cx, cy, r, r * 0.78)
  g.setColor(M.BLURPLE[1], M.BLURPLE[2], M.BLURPLE[3], 1)
  g.ellipse("fill", cx - r * 0.36, cy + r * 0.02, r * 0.17, r * 0.2)
  g.ellipse("fill", cx + r * 0.36, cy + r * 0.02, r * 0.17, r * 0.2)
end

-- upd1: WHAT THE CHIP SAYS, decided in one pure place and never allowed to
-- make the chip vanish. The chip is drawn from RomImporter:draw inside a
-- pcall, so ANY error on the way (the Discord state, a module that failed to
-- load) used to remove it without a word -- one of the ways "the sign-in
-- button is gone after updating" could happen. Now an error is a state:
-- "unavailable", drawn grey, with the reason in its menu and the log.
--   M.chipState(getState) -> { kind = "out"|"signing"|"in"|"unavailable", label, why, st }
-- Sign-in itself never needs the Social SDK (Auth: browser + PKCE), so a
-- missing library is NOT "unavailable": the chip still signs in, and only
-- friends / invites say they are off (the menu's reason line).
local warned = {}
function M.chipState(getState)
  local ok, st = pcall(getState or function() return D().state() end)
  if not ok or type(st) ~= "table" or type(st.auth) ~= "table" then
    local why = ok and "no Discord state" or tostring(st)
    if not warned[why] then
      warned[why] = true
      print("discord chip: unavailable -- " .. why)
      pcall(function() require("src.core.Logger").warn("discord chip: unavailable -- %s", why) end)
    end
    return { kind = "unavailable", label = "DISCORD", why = "Discord isn't available here: " .. why }
  end
  if st.signedIn then
    local okN, name = pcall(function() return require("src.online.discord.DiscordApi").displayName(st.user) end)
    return { kind = "in", label = okN and name or "DISCORD", st = st,
             why = (st.sdk and not st.sdk.ready) and st.sdk.why or nil }
  end
  if st.auth.phase == "browser" or st.auth.phase == "asking" then
    return { kind = "signing", label = st.auth.pairCode and ("CODE " .. st.auth.pairCode) or "FINISH IN BROWSER", st = st } -- xbi1
  end
  return { kind = "out", label = "SIGN IN", st = st, why = st.auth.phase == "failed" and st.auth.why or nil }
end

function M.chipRect(imp)
  local bar = imp._discordBar
  local s = imp._s or 1
  local W = love.graphics.getWidth()
  local x0, y0, w0, h0
  if bar and now() - bar.at < 1 then x0, y0, w0, h0 = bar.x, bar.y, bar.w, bar.h
  else x0, y0, w0, h0 = 0, 0, W, 56 * s end
  local f = font(imp)
  local h = math.max(40 * s, f:getHeight() + 16 * s)
  h = math.min(h, math.max(28 * s, h0 - 18 * s))
  local cs = M.chipState()
  imp._discordChipState = cs
  local st = cs.st or { signedIn = false }
  local label = tostring(cs.label or "DISCORD")
  if #label > 18 then label = label:sub(1, 17) .. "." end
  -- room to the right of the centred logo: about a quarter of the bar
  local room = w0 * 0.25 - 16 * s
  local full = h + 8 * s + f:getWidth(label) + 14 * s
  local compact = full > room
  local w = compact and h or full
  local stripH = math.max(4, 6 * s)
  return { x = x0 + w0 - w - 14 * s, y = y0 + stripH + (h0 - stripH - h) / 2, w = w, h = h,
           label = label, compact = compact, signedIn = st.signedIn, kind = cs.kind }
end

function M.drawChip(imp)
  local r = M.chipRect(imp)
  imp._discordChip = r
  local g, s = love.graphics, imp._s or 1
  local mx, my = love.mouse.getPosition()
  if imp._padCursorActive and imp._padCursor then mx, my = imp._padCursor.x, imp._padCursor.y end
  local hot = inside(r, mx, my) or imp._discordMenu ~= nil
  local rad = r.h / 2
  if r.signedIn then
    g.setColor(1, 1, 1, hot and 0.2 or 0.1)
    g.rectangle("fill", r.x, r.y, r.w, r.h, rad, rad)
    g.setColor(M.BLURPLE[1], M.BLURPLE[2], M.BLURPLE[3], hot and 1 or 0.75)
    g.setLineWidth(math.max(1, s))
    g.rectangle("line", r.x, r.y, r.w, r.h, rad, rad)
    local Panel = require("src.ui.online.DiscordPanel")
    local pad = 4 * s
    Panel.drawAvatar({ f = { head = font(imp) } }, r.x + pad, r.y + pad, r.h - 2 * pad, r.label)
  else
    if r.kind == "unavailable" then -- upd1: grey, but there (its menu says why)
      g.setColor(0.42, 0.44, 0.5, hot and 0.95 or 0.8)
    else
      g.setColor(M.BLURPLE[1], M.BLURPLE[2], M.BLURPLE[3], hot and 1 or 0.88)
    end
    g.rectangle("fill", r.x, r.y, r.w, r.h, rad, rad)
    if r.kind == "signing" then
      g.setColor(1, 1, 1, 1)
      g.setLineWidth(math.max(2, 2.5 * s))
      local t = now() * 5
      g.arc("line", "open", r.x + r.h / 2, r.y + r.h / 2, r.h * 0.26, t, t + 4.2)
    else
      mark(r.x + r.h / 2, r.y + r.h / 2, r.h * 0.3)
    end
  end
  if not r.compact then
    g.setFont(font(imp))
    g.setColor(1, 1, 1, 1)
    g.print(r.label, r.x + r.h + 4 * s, math.floor(r.y + (r.h - font(imp):getHeight()) / 2))
  end
  g.setLineWidth(1)
end

---------------------------------------------------------------- the menu

function M.rows(imp)
  local cs = M.chipState()
  local rows = {}
  if cs.kind == "unavailable" then -- upd1
    rows[#rows + 1] = { label = "CLOSE", act = "close" }
    return rows
  end
  local st = cs.st
  if st.signedIn then
    rows[#rows + 1] = { label = st.sdk.ready and "PROFILE AND FRIENDS" or "PROFILE", act = "profile" }
    rows[#rows + 1] = { label = "INVITE A FRIEND", act = "invite" }
    rows[#rows + 1] = { label = "SIGN OUT", act = "signout" }
  elseif st.auth.phase == "browser" or st.auth.phase == "asking" then
    rows[#rows + 1] = { label = "OPEN THE PAGE AGAIN", act = "reopen" }
    if st.auth.phase == "browser" and st.auth.via == "direct" then -- adl2
      rows[#rows + 1] = { label = "PASTE BROWSER ADDRESS", act = "paste" }
    end
    rows[#rows + 1] = { label = "CANCEL SIGN-IN", act = "cancel" }
  else
    rows[#rows + 1] = { label = "SIGN IN WITH DISCORD", act = "signin" }
  end
  rows[#rows + 1] = { label = "CLOSE", act = "close" }
  return rows
end

function M.open(imp) imp._discordMenu = { sel = 1, at = now() } end
function M.close(imp) imp._discordMenu = nil end

local function hubPage(imp, page)
  if imp._sbGo then pcall(imp._sbGo, imp, "hub") end
  local scr = imp.hubScreen
  if scr then scr:go(page or "discord") end
end

function M.act(imp, row)
  local A = Auth()
  M.close(imp)
  if row.act == "signin" then A.signIn()
  elseif row.act == "cancel" then A.cancel()
  elseif row.act == "reopen" then local st = A.status() if st.url then A.openURL(st.url) end
  elseif row.act == "paste" then -- adl2: the browser's address bar, from the clipboard
    local okC, text = pcall(function() return love.system.getClipboardText() end)
    local ok, why = A.pasteRedirect(okC and text or "")
    if not ok and why then pcall(A.notify, "Discord sign-in", why, "warn") end
  elseif row.act == "signout" then A.signOut()
  elseif row.act == "profile" or row.act == "invite" then hubPage(imp, "discord")
  end
end

function M.menuRects(imp)
  local chip = imp._discordChip or M.chipRect(imp)
  local s = imp._s or 1
  local f = font(imp)
  local rows = M.rows(imp)
  local rowH = math.max(44 * s, f:getHeight() + 20 * s)
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, f:getWidth(r.label)) end
  local cs = M.chipState()
  local st = cs.st or {}
  local head = st.signedIn and ("@" .. tostring(st.user and st.user.username or "")) or nil
  -- upd1: the reason, when the chip is unavailable or friends are off
  if cs.why then
    local why = tostring(cs.why)
    if #why > 70 then why = why:sub(1, 69) .. "." end
    head = head and (head .. " - " .. why) or why
  end
  if head then w = math.max(w, f:getWidth(head)) end
  w = math.min(love.graphics.getWidth() - 20 * s, w + 40 * s)
  local x = math.max(10 * s, chip.x + chip.w - w)
  local y = chip.y + chip.h + 8 * s
  local headH = head and (f:getHeight() + 14 * s) or 0
  local out = { x = x, y = y, w = w, h = headH + #rows * rowH + 12 * s, head = head, rows = {} }
  for i, r in ipairs(rows) do
    out.rows[i] = { x = x + 6 * s, y = y + 6 * s + headH + (i - 1) * rowH, w = w - 12 * s, h = rowH, row = r }
  end
  return out
end

function M.drawMenu(imp)
  local m = imp._discordMenu
  if not m then return end
  local g, s = love.graphics, imp._s or 1
  local R = M.menuRects(imp)
  if m.sel > #R.rows then m.sel = #R.rows end
  g.setColor(0.08, 0.09, 0.12, 0.97)
  g.rectangle("fill", R.x, R.y, R.w, R.h, 12 * s, 12 * s)
  g.setColor(M.BLURPLE[1], M.BLURPLE[2], M.BLURPLE[3], 0.9)
  g.setLineWidth(math.max(1, s))
  g.rectangle("line", R.x, R.y, R.w, R.h, 12 * s, 12 * s)
  local f = font(imp)
  g.setFont(f)
  if R.head then
    g.setColor(0.7, 0.72, 0.8, 1)
    g.print(R.head, R.x + 14 * s, R.y + 10 * s)
  end
  local mx, my = love.mouse.getPosition()
  if imp._padCursorActive and imp._padCursor then mx, my = imp._padCursor.x, imp._padCursor.y end
  for i, rr in ipairs(R.rows) do
    if inside(rr, mx, my) and not imp._discordKeys then m.sel = i end
    if i == m.sel then
      g.setColor(M.BLURPLE[1], M.BLURPLE[2], M.BLURPLE[3], 0.85)
      g.rectangle("fill", rr.x, rr.y, rr.w, rr.h, 8 * s, 8 * s)
    end
    g.setColor(1, 1, 1, rr.row.act == "close" and 0.7 or 1)
    g.print(rr.row.label, rr.x + 12 * s, math.floor(rr.y + (rr.h - f:getHeight()) / 2))
  end
  g.setLineWidth(1)
end

-- POKEPORT_DISCORD_DIAG=<png path>: a packaged build's self-check (support
-- and release checks): logs where the Social SDK was found and whether it
-- loads, opens the Online Hub's DISCORD page and saves one screenshot there.
local diag = { t0 = nil, done = false }
function M.diag(imp)
  local path = os.getenv("POKEPORT_DISCORD_DIAG")
  if not path or path == "" or diag.done then return end
  diag.t0 = diag.t0 or now()
  if not diag.logged then
    diag.logged = true
    local Sdk = require("src.online.discord.SocialSdk")
    local ok, where = Sdk.installed(true)
    local lib, why = nil, nil
    if ok then lib, why = Sdk.load() end
    local okL, Logger = pcall(require, "src.core.Logger")
    local line = ("discord diag: SDK %s; %s%s"):format(ok and ("found in " .. tostring(where)) or ("missing (" .. tostring(where) .. ")"),
      lib and ("loaded (" .. (lib.direct and "direct C API" or "shim") .. ")") or ("not loaded (" .. tostring(why) .. ")"),
      lib and lib.defaultScopes and ("; presence scopes: " .. tostring(lib.defaultScopes())) or "")
    print(line)
    if okL then pcall(Logger.info, "%s", line) end
  end
  if now() - diag.t0 > 3 and not diag.paged then
    diag.paged = true
    if imp._sbGo then pcall(imp._sbGo, imp, "hub") end
    if imp.hubScreen then imp.hubScreen:go("discord") end
  elseif diag.paged and now() - diag.t0 > 5 then
    diag.done = true
    love.graphics.captureScreenshot(function(img)
      local f = io.open(path, "wb")
      if f then f:write(img:encode("png"):getString()) f:close() end
      print("discord diag: screenshot " .. path)
    end)
  end
end

-- the end of RomImporter:draw (the chip was placed by M.bar)
-- upd1: a Discord invite accepted while the launcher is up waits for a game
-- to be picked (Discord.state().pendingJoin); that choice is on the Online
-- Hub's DISCORD page, which nothing opened -- accepting looked like nothing.
-- Open it once per invite.
function M.showPendingJoin(imp)
  local ok, st = pcall(function() return D().state() end)
  local pj = ok and st and st.pendingJoin or nil
  if not pj then imp._discordJoinShown = nil return false end
  if imp._discordJoinShown == pj then return false end
  imp._discordJoinShown = pj
  hubPage(imp, "discord")
  return true
end

function M.draw(imp)
  if imp._handedOff then return end
  pcall(M.diag, imp)
  pcall(M.showPendingJoin, imp)
  M.drawChip(imp)
  M.drawMenu(imp)
end

---------------------------------------------------------------- input

function M.mousepressed(imp, x, y, button)
  if imp._handedOff or (button and button ~= 1) then return false end
  imp._discordKeys = nil
  if imp._discordMenu then
    for _, rr in ipairs(M.menuRects(imp).rows) do
      if inside(rr, x, y) then M.act(imp, rr.row) return true end
    end
    M.close(imp) -- a tap outside closes it
    return true
  end
  if inside(imp._discordChip, x, y) then M.open(imp) return true end
  return false
end

local function move(imp, d)
  local m = imp._discordMenu
  local n = #M.rows(imp)
  m.sel = ((m.sel - 1 + d) % n) + 1
  imp._discordKeys = true
end

function M.keypressed(imp, key)
  if imp._handedOff then return false end
  local m = imp._discordMenu
  if not m then
    if key == M.HOTKEY then M.open(imp) imp._discordKeys = true return true end
    return false
  end
  if key == "up" or key == "w" then move(imp, -1)
  elseif key == "down" or key == "s" or key == "tab" then move(imp, 1)
  elseif key == "return" or key == "kpenter" or key == "space" then
    local r = M.rows(imp)[m.sel]
    if r then M.act(imp, r) end
  elseif key == "escape" or key == "backspace" or key == M.HOTKEY then M.close(imp)
  end
  return true
end

function M.gamepadpressed(imp, button)
  if imp._handedOff or not imp._discordMenu then return false end
  local okG, GamepadMap = pcall(require, "src.core.GamepadMap")
  local action = okG and GamepadMap.mapGamepadButton and GamepadMap.mapGamepadButton(button) or button
  if button == "dpup" then move(imp, -1)
  elseif button == "dpdown" then move(imp, 1)
  elseif action == "a" then
    -- the pad's cursor on a row picks that row; else the highlighted one
    if imp._padCursor then
      for _, rr in ipairs(M.menuRects(imp).rows) do
        if inside(rr, imp._padCursor.x, imp._padCursor.y) then M.act(imp, rr.row) return true end
      end
    end
    local r = M.rows(imp)[imp._discordMenu and imp._discordMenu.sel or 1]
    if r then M.act(imp, r) end
  elseif action == "b" or button == "back" then M.close(imp)
  end
  return true
end

return M
