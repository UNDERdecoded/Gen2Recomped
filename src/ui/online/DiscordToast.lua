-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISCORD POPUP (discord r4): "<Name> invited you" sliding in from the
-- top right over EVERYTHING -- the launcher and any running game, battles
-- and cutscenes too -- drawn last, at the window's own resolution.
--
--   * a rounded dark panel, the friend's picture as a circle (their initial
--     on Discord blue: friends' pictures are not fetched), the line and what
--     it is for ("to their world in Colosseum", "to a battle in Platinum"),
--     and HOLD <button> TO JOIN with the glyph of the input in use: the pad's
--     SELECT / VIEW button, the keyboard's F3, or "TAP TO JOIN" on touch;
--   * a soft two-note chime (made here, original), at the game's SFX volume;
--   * ~6 s on screen, then it slides out; several stack (three at most, the
--     rest queue);
--   * it never takes input except the hold (passes through to the game as
--     well -- it is only acted on after 0.8 s) and a tap ON the popup;
--   * phones: inside the safe area (notch); size follows the window and DPI;
--     moves to the bottom right while a link code is on screen.
-- Accepting runs Discord.accept -- the same path as INVITES > ACCEPT.
--
--   DiscordToast.install()   once (main.lua love.load): wraps love.update /
--                            love.draw / love.mousepressed / love.touchpressed /
--                            love.keypressed / love.gamepadpressed
--   DiscordToast.push({ kind = "invite"|"request"|"online", invite = inv, friend = f })
--   DiscordToast.push({ kind = "status", title = "Joining", text = "..." })   (upd1:
--                            Discord.feedback -- what happened to an accept / invite)

local T = {}

T.SHOW = 6.0
T.IN, T.OUT = 0.35, 0.3
T.HOLD = 0.8
T.MAX = 3
T.KEY = "f3"
T.PAD = "back"

local st = { queue = {}, live = {}, input = "keyboard", holdT = 0, t = 0 }
T._st = st

local BLURPLE = { 88 / 255, 101 / 255, 242 / 255 }

---------------------------------------------------------------- content

local function D() return require("src.online.discord.Discord") end

-- "to their world in Colosseum" / "to a battle in Platinum" (pure)
function T.what(t)
  if t.kind == "status" then return tostring(t.text or "") end -- upd1: joining... / why not
  if t.kind == "online" then
    local g = t.friend and D().friendGame(t.friend)
    return g and g ~= "the launcher" and ("is playing " .. g) or "is online"
  end
  local inv = t.invite or {}
  local where = inv.game and (" in " .. inv.game) or ""
  if t.kind == "request" then return "wants to join you" .. where end
  if inv.party == "w" then return "to their world" .. where end
  if inv.party == "m" then return "to a battle" .. where end
  if inv.party == "t" then return "to a tournament" .. where end
  return "to play" .. where
end

function T.title(t)
  if t.kind == "status" then return tostring(t.title or "Discord") end -- upd1
  local name = (t.invite and t.invite.name) or (t.friend and t.friend.name) or "A friend"
  if t.kind == "online" then return name end
  if t.kind == "request" then return name end
  return name .. " invited you"
end

function T.hint(input)
  if input == "touch" then return "TAP TO JOIN" end
  if input == "pad" then
    -- xbi1: the Xbox pad calls that button VIEW
    local okO, os_ = pcall(function() return love.system.getOS() end)
    return "HOLD", (okO and os_ == "UWP") and "VIEW" or "SELECT", "TO JOIN"
  end
  return "HOLD", "F3", "TO JOIN"
end

function T.push(t)
  if type(t) ~= "table" then return false end
  t.t, t.hold = nil, 0
  st.queue[#st.queue + 1] = t
  return true
end

function T.clear() st.queue, st.live = {}, {} end

---------------------------------------------------------------- sound

local chime
local function sfxVolume()
  local okD, Dc = pcall(D)
  local g = okD and Dc._s and Dc._s.game
  local v = g and g.save and g.save.options and tonumber(g.save.options.sfxVol)
  if v then return math.max(0, math.min(7, v)) / 7 end
  return 1
end

function T.chime()
  if not (love and love.sound and love.audio) then return end
  if not chime then
    local ok, src = pcall(function()
      local rate, len = 44100, 0.55
      local sd = love.sound.newSoundData(math.floor(rate * len), rate, 16, 1)
      local notes = { { 0.0, 880 }, { 0.11, 1318.5 } } -- A5 then E6
      for i = 0, sd:getSampleCount() - 1 do
        local tt, v = i / rate, 0
        for _, n in ipairs(notes) do
          local d = tt - n[1]
          if d >= 0 then v = v + math.sin(2 * math.pi * n[2] * d) * math.exp(-d * 7) * 0.22 end
        end
        sd:setSample(i, v)
      end
      return love.audio.newSource(sd, "static")
    end)
    chime = ok and src or false
  end
  if chime then
    pcall(function() chime:stop(); chime:setVolume(0.6 * sfxVolume()); chime:play() end)
  end
end

---------------------------------------------------------------- layout

local function ease(x) x = math.max(0, math.min(1, x)) return 1 - (1 - x) ^ 3 end

function T.scale()
  local w, h = love.graphics.getDimensions()
  local dpi = (love.window and love.window.getDPIScale and love.window.getDPIScale()) or 1
  return math.max(0.7, math.min(2.2, math.min(w, h) / 720)) * math.max(1, dpi * 0.75)
end

local function codeOnScreen()
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  return okP and DP._state and DP._state.joinCode ~= nil
end

-- the panels' rectangles, top right (or bottom right while a code shows)
function T.rects()
  local SA = require("src.core.SafeArea")
  local sx, sy, sw, sh = SA.rect()
  -- never past the screen itself (a game may report a larger safe area
  -- than the backbuffer it is drawn to)
  local gw, gh = love.graphics.getDimensions()
  if love.graphics.getCanvas and love.graphics.getCanvas() == nil and gw > 0 then
    sw = math.min(sw, gw - sx)
    sh = math.min(sh, gh - sy)
  end
  T.lastDims = { sx, sy, sw, sh, gw, gh }
  local s = T.scale()
  local w = math.min(sw - 24 * s, 380 * s)
  local h = 84 * s
  local out = {}
  local bottom = codeOnScreen()
  for i, t in ipairs(st.live) do
    local age = st.t - (t.t or st.t)
    local inK = ease(age / T.IN)
    local outK = age > T.SHOW and ease((age - T.SHOW) / T.OUT) or 0
    local slide = (1 - inK) + outK
    local x = sx + sw - w - 12 * s + slide * (w + 24 * s)
    local y = bottom and (sy + sh - (h + 10 * s) * i - 6 * s) or (sy + 12 * s + (i - 1) * (h + 10 * s))
    out[i] = { x = x, y = y, w = w, h = h, t = t, s = s }
  end
  return out
end

---------------------------------------------------------------- tick / draw

T.clock = nil -- tests: nil = add up dt
function T.update(dt)
  -- the wall clock when there is one: a game that hands love.update a tiny or
  -- scaled dt must not slow the popup down
  if love and love.timer and love.timer.getTime and not T.clock then
    local now = love.timer.getTime()
    st.wall = st.wall or now
    st.t = st.t + math.min(0.25, math.max(0, now - st.wall))
    st.wall = now
  else
    st.t = st.t + (dt or 0)
  end
  -- expire
  for i = #st.live, 1, -1 do
    local t = st.live[i]
    if st.t - t.t > T.SHOW + T.OUT then table.remove(st.live, i) end
  end
  -- next ones in
  while #st.live < T.MAX and #st.queue > 0 do
    local t = table.remove(st.queue, 1)
    t.t = st.t
    st.live[#st.live + 1] = t
    T.chime()
  end
  -- launcherpower1: a popup on screen wants frames (the launcher's idle mode)
  if #st.live > 0 then
    local LIdle = package.loaded["src.core.LauncherIdle"]
    if LIdle and LIdle.request then LIdle.request(0.3) end
  end
  -- the hold: the newest actionable popup, held for T.HOLD
  local target
  for i = #st.live, 1, -1 do
    local t = st.live[i]
    if t.invite and st.t - t.t < T.SHOW then target = t break end -- upd1: only an invite is held to act
  end
  local held = false
  if target then
    if love and love.keyboard and love.keyboard.isDown and love.keyboard.isDown(T.KEY) then held = true end
    if love and love.joystick then
      for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() and js:isGamepadDown(T.PAD) then held = true end
      end
    end
  end
  if held then
    target.hold = (target.hold or 0) + (dt or 0)
    if target.hold >= T.HOLD then T.act(target) end
  elseif target then
    target.hold = 0
  end
end

function T.act(t)
  for i, x in ipairs(st.live) do if x == t then table.remove(st.live, i) break end end
  if t.invite then pcall(function() D().accept(t.invite.id) end) end
end

local function rrect(mode, x, y, w, h, r) love.graphics.rectangle(mode, x, y, w, h, r, r) end

function T.draw()
  if #st.live == 0 then return end
  local g = love.graphics
  -- the last thing of the frame (only present() follows): the state is set
  -- here and not restored -- a game that left the transform stack deep (no
  -- room for a push) must not lose the popup
  pcall(g.setCanvas)
  g.origin()
  g.setShader()
  g.setScissor()
  g.setBlendMode("alpha")
  for _, r in ipairs(T.rects()) do
    local t, s = r.t, r.s
    g.setColor(0.07, 0.08, 0.11, 0.94)
    rrect("fill", r.x, r.y, r.w, r.h, 14 * s)
    g.setColor(BLURPLE[1], BLURPLE[2], BLURPLE[3], 0.9)
    g.setLineWidth(math.max(1, 2 * s))
    rrect("line", r.x, r.y, r.w, r.h, 14 * s)
    -- the picture (initial on blue)
    local cx, cy, cr = r.x + 14 * s + 26 * s, r.y + r.h / 2, 26 * s
    g.setColor(BLURPLE)
    g.circle("fill", cx, cy, cr)
    local name = (t.invite and t.invite.name) or (t.friend and t.friend.name) or (t.kind == "status" and "Discord") or "?"
    T.font = T.font or {}
    local function font(px)
      local k = math.floor(px + 0.5)
      if not T.font[k] then T.font[k] = g.newFont(k) end
      return T.font[k]
    end
    local fb, fs = font(20 * s), font(15 * s)
    g.setColor(1, 1, 1, 1)
    g.setFont(font(26 * s))
    g.printf(name:sub(1, 1):upper(), cx - cr, cy - font(26 * s):getHeight() / 2, cr * 2, "center")
    -- the lines
    local tx = cx + cr + 12 * s
    local tw = r.x + r.w - tx - 12 * s
    local function fit(f, text)
      if f:getWidth(text) <= tw then return text end
      while #text > 1 and f:getWidth(text .. "...") > tw do text = text:sub(1, -2) end
      return text .. "..."
    end
    g.setFont(fb)
    g.setColor(1, 1, 1, 1)
    g.print(fit(fb, T.title(t)), tx, r.y + 10 * s)
    g.setFont(fs)
    g.setColor(0.76, 0.78, 0.86, 1)
    g.print(fit(fs, T.what(t)), tx, r.y + 10 * s + fb:getHeight() + 2 * s)
    if t.invite then -- upd1: a status line has nothing to hold
      local a, b, c = T.hint(st.input)
      local hy = r.y + r.h - fs:getHeight() - 9 * s
      if b then
        local x = tx
        g.setColor(0.9, 0.92, 1, 1)
        g.print(a, x, hy); x = x + fs:getWidth(a .. " ")
        local bw = fs:getWidth(b) + 12 * s
        g.setColor(1, 1, 1, 0.16)
        rrect("fill", x, hy - 2 * s, bw, fs:getHeight() + 4 * s, 6 * s)
        g.setColor(1, 1, 1, 0.8)
        g.setLineWidth(math.max(1, s))
        rrect("line", x, hy - 2 * s, bw, fs:getHeight() + 4 * s, 6 * s)
        g.setColor(1, 1, 1, 1)
        g.print(b, x + 6 * s, hy); x = x + bw + fs:getWidth(" ")
        g.setColor(0.9, 0.92, 1, 1)
        g.print(c, x, hy)
      else
        g.setColor(0.9, 0.92, 1, 1)
        g.print(a, tx, hy)
      end
      -- the hold's progress, around the picture
      if (t.hold or 0) > 0 then
        g.setColor(0.45, 1, 0.55, 1)
        g.setLineWidth(3 * s)
        g.arc("line", "open", cx, cy, cr + 4 * s, -math.pi / 2, -math.pi / 2 + 2 * math.pi * math.min(1, t.hold / T.HOLD))
      end
    end
  end
  g.setColor(1, 1, 1, 1)
end

-- a tap / click on a popup: true = used (the game never sees it)
function T.tap(x, y)
  for _, r in ipairs(T.rects()) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
      if not r.t.invite then -- upd1: "came online" and status lines just close
        for i, t in ipairs(st.live) do if t == r.t then table.remove(st.live, i) break end end
      else
        T.act(r.t)
      end
      return true
    end
  end
  return false
end

---------------------------------------------------------------- install

function T.install()
  if T._installed or not love then return end
  T._installed = true
  local oUpdate, oDraw = love.update, love.draw
  local oMouse, oTouch = love.mousepressed, love.touchpressed
  local oKey, oPad = love.keypressed, love.gamepadpressed
  love.update = function(dt, ...)
    if oUpdate then oUpdate(dt, ...) end
    pcall(function() require("src.online.discord.Discord").mainTick(dt) end)
    pcall(T.update, dt)
  end
  love.draw = function(...)
    if oDraw then oDraw(...) end
    local ok, err = pcall(T.draw)
    if not ok then T.lastError = tostring(err) end
  end
  love.mousepressed = function(x, y, b, istouch, ...)
    if istouch and T._touchUsed then T._touchUsed = nil return end -- the same tap, already used
    if not istouch then st.input = "keyboard" end
    if #st.live > 0 and b == 1 then
      local ok, used = pcall(T.tap, x, y)
      if ok and used then return end
    end
    if oMouse then return oMouse(x, y, b, istouch, ...) end
  end
  love.touchpressed = function(id, x, y, ...)
    st.input = "touch"
    if #st.live > 0 then
      local ok, used = pcall(T.tap, x, y)
      if ok and used then T._touchUsed = true return end
    end
    if oTouch then return oTouch(id, x, y, ...) end
  end
  love.keypressed = function(...)
    st.input = "keyboard"
    if oKey then return oKey(...) end
  end
  love.gamepadpressed = function(...)
    st.input = "pad"
    if oPad then return oPad(...) end
  end
end

return T
