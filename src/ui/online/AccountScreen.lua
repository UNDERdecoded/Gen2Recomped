-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: LINK HUB ACCOUNT (docs/online-accounts.md): pick a username without
-- Discord, write the recovery code down, RECOVER on another device, and on a
-- signed-in device SHOW RECOVERY CODE (behind a confirm, HIDE / SHOW), NEW
-- RECOVERY CODE, CHANGE NAME, SIGN OUT OTHER DEVICES, SIGN OUT.
-- Opened from LINK SETTINGS (OnlineSettings "LINK HUB ACCOUNT" row).
--
-- Pad: up/down/left/right, A, B (back / delete), START (OK), SELECT (paste).
-- Keyboard: arrows, Enter, Escape, Backspace, typing in a field, Ctrl+V.
-- Touch / mouse: tap rows, keys and buttons; tapping a field raises the
-- phone's keyboard (setTextInput armed while a field is open, lowered on
-- mobile when it closes - the launcher's rule, RomImporter._armTextInput).
--
--   AccountScreen.open(game, opts) / AccountScreen.new(game, opts)
--   opts: width, height, style, surfacePointer, clipboard(), mobile (bool)
-- The code is drawn only on the SHOW page with SHOW chosen; screenshots of
-- every other page have nothing of it.

local Account = require("src.online.accounts.Account")
local Names = require("src.online.accounts.Names")
local RC = require("src.online.accounts.RecoveryCode")

local S = {}
S.__index = S
S.isOpaque = true

S.NAME_KEYS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
S.CODE_KEYS = RC.ALPHABET
S.COLS = 10

local function sound(game, name)
  if not (game and game.data) then return end
  pcall(function() require("src.core.Sound").play(game.data, name) end)
end

function S.new(game, opts)
  opts = opts or {}
  local self = setmetatable({ game = game, opts = opts, index = 1 }, S)
  local CodeStyle = require("src.ui.online.CodeStyle")
  self.width, self.height = CodeStyle.surface(opts)
  self.styleKind = opts.style or CodeStyle.defaultKind(game)
  self.mobile = opts.mobile
  if self.mobile == nil then
    local os_ = love and love.system and love.system.getOS and love.system.getOS()
    self.mobile = os_ == "Android" or os_ == "iOS"
  end
  self:home()
  if Account.current() then self:run("signin", "Checking your account...", function(_, note)
    self:home()
    if note then self:say(note) end
    if self.wantShow and self.rec then self.wantShow = nil self:activate(self:rowById("show")) end -- acct2: FRIENDS is row 1 now
  end, function(why)
    self:home() -- offline: the menu still works from this device's copy
    self:say(why, true)
    if self.wantShow and self.rec then self.wantShow = nil self:activate(self:rowById("show")) end -- acct2: FRIENDS is row 1 now
  end) end
  return self
end

function S.open(game, opts)
  local s = S.new(game, opts)
  game.stack:push(s)
  return s
end

function S:uiSize() return self.width, self.height end

---------------------------------------------------------------- pages

-- the menu: rows depend on whether this device is signed in
function S:home()
  self:closeField()
  self.page, self.index = "menu", 1
  local rec = Account.current()
  self.rec = rec
  if rec then
    self.rows = {
      { id = "friends", label = "FRIENDS" }, -- acct2: FriendsScreen
      { id = "show", label = "SHOW RECOVERY CODE" },
      { id = "regen", label = "NEW RECOVERY CODE" },
      { id = "rename", label = "CHANGE NAME" },
      { id = "revoke", label = "SIGN OUT OTHER DEVICES" },
      { id = "signout", label = "SIGN OUT" },
      { id = "back", label = "BACK" },
    }
    if not rec.discord and (self.height or 0) >= 180 and S.discordSession() then -- acct2 (an 8th row: not on a Game Boy-size surface): tie this name to the Discord sign-in (through the hub)
      table.insert(self.rows, 2, { id = "linkdiscord", label = "LINK MY DISCORD" })
    end
  else
    self.rows = {
      { id = "create", label = "CREATE A NAME" },
      { id = "recover", label = "RECOVER WITH CODE" },
      { id = "back", label = "BACK" },
    }
  end
end

-- acct2: the hub Discord session (Auth "hub" sign-ins), or nil
function S.discordSession()
  local ok, s = pcall(function() return (require("src.online.discord.Auth").hubSession()) end)
  return ok and s or nil
end

function S:rowById(id) -- acct2
  for _, r in ipairs(self.rows or {}) do if r.id == id then return r end end
  return self.rows[1]
end

function S:say(text, bad) self.flash = text and { text = text, bad = bad, timer = 6 } or nil end

-- a question with buttons; onChoice(i)
function S:ask(title, text, buttons, onChoice)
  self:closeField()
  self.page = "ask"
  self.q = { title = title, text = text, buttons = buttons, index = 1, onChoice = onChoice }
end

-- a text field: kind "name" | "code" | "group"; onOk(text) returns nil to
-- close or a message to stay
function S:field(title, kind, onOk, hint)
  self.page = "field"
  self.flash = nil -- the field's own words show under it
  local keys = kind == "name" and S.NAME_KEYS or S.CODE_KEYS
  local cells = {}
  for i = 1, #keys do
    cells[#cells + 1] = { id = keys:sub(i, i), label = keys:sub(i, i), col = (i - 1) % S.COLS, row = math.floor((i - 1) / S.COLS), span = 1 }
  end
  local n = #keys
  local r = math.floor((n - 1) / S.COLS) + 1
  cells[#cells + 1] = { id = "del", label = "DEL", col = 0, row = r, span = 3 }
  cells[#cells + 1] = { id = "paste", label = "PASTE", col = 3, row = r, span = 3 }
  cells[#cells + 1] = { id = "ok", label = "OK", col = 6, row = r, span = 4 }
  self.f = { title = title, kind = kind, text = "", cells = cells, rows = r + 1, index = 1, onOk = onOk, hint = hint,
             max = kind == "name" and Names.MAX or (kind == "group" and 5 or RC.LENGTH) }
  self:armKeyboard()
end

function S:armKeyboard()
  if love and love.keyboard and love.keyboard.setTextInput then pcall(love.keyboard.setTextInput, true) end
  self.softKeyboard = true
end

function S:closeField()
  self.f = nil
  if self.softKeyboard and self.mobile and love and love.keyboard and love.keyboard.setTextInput then
    pcall(love.keyboard.setTextInput, false)
  end
  self.softKeyboard = nil
end

-- the code page: fresh = just created (must confirm the last group)
function S:showCode(code, fresh)
  self:closeField()
  self.page = "code"
  self.code = { text = code, shown = fresh == true, fresh = fresh, index = 1 }
end

function S:codeButtons()
  local c = self.code
  if c.fresh then return { c.shown and "HIDE" or "SHOW", "I WROTE IT DOWN" } end
  return { c.shown and "HIDE" or "SHOW", "DONE" }
end

-- a hub call in the background
function S:run(fnName, words, onOk, onFail, ...)
  self:closeField()
  self.page = "busy"
  self.busyText = words
  self.job = Account.job(fnName, ...)
  self.jobOk, self.jobFail = onOk, onFail
  self:pump()
end

function S:pump()
  local job = self.job
  if not job then return end
  local st = job:update()
  if st == "running" then return end
  self.job = nil
  if st == "done" and job.result then
    self.jobOk(job.result[1], job.result[2])
  else
    sound(self.game, "Wrong")
    self.jobFail(job.reason or "The Link Hub did not answer.")
  end
end

---------------------------------------------------------------- actions

function S:activate(row)
  local id = row.id
  sound(self.game, "Press_AB")
  if id == "back" then return self:close() end
  if id == "friends" then -- acct2
    local FS = require("src.ui.online.FriendsScreen")
    local o = {}
    for k, v in pairs(self.opts) do if k ~= "onClose" then o[k] = v end end
    if self.game and self.game.stack then return FS.open(self.game, o) end
    return
  end
  if id == "linkdiscord" then -- acct2
    local sess = S.discordSession()
    if not sess then return self:say("Sign in with Discord through the Link Hub first (LINK > DISCORD).", true) end
    return self:run("linkDiscord", "Linking your Discord...", function(rec)
      self:home()
      self:say("Your Discord is linked to " .. rec.name .. ". Discord friends on this hub see this name.")
    end, function(why) self:home() self:say(why, true) end, sess)
  end
  if id == "create" then
    return self:field("PICK A USERNAME", "name", function(text)
      local display, _, words = Names.check(text)
      if not display then return words end
      self:run("claim", "Claiming " .. display .. "...", function(_, code)
        self:showCode(code, true)
      end, function(why) self:home() self:say(why, true) end, display)
    end, "3-16 letters, digits, _ or -. Unique on the Link Hub.")
  elseif id == "recover" then
    return self:field("YOUR USERNAME", "name", function(name)
      if #name < 1 then return "Type your name." end
      self:field("RECOVERY CODE", "code", function(code)
        local canon, words = RC.parse(code)
        if not canon then return words end
        self:ask("OTHER DEVICES", "Also sign out every other device using this name? (Choose YES if you lost one.)",
                 { "NO", "YES" }, function(i)
          self:run("recover", "Recovering " .. name .. "...", function(rec)
            self:home()
            self:say("Signed in as " .. rec.name .. " on this device.")
          end, function(why) self:home() self:say(why, true) end, name, canon, i == 2)
        end)
      end, "The 20 letters and digits you wrote down.")
    end, "The name you picked on your other device.")
  elseif id == "show" then
    local code = Account.code()
    if not code then
      return self:say("This device doesn't have the current code. See it on your other device, or make a NEW RECOVERY CODE here.", true)
    end
    return self:ask("SHOW RECOVERY CODE", "Anyone with this code can take your name. Make sure nobody is watching your screen.",
                    { "SHOW", "BACK" }, function(i)
      if i == 1 then self:showCode(code, false) else self:home() end
    end)
  elseif id == "regen" then
    return self:ask("NEW RECOVERY CODE", "Your old code will stop working. Other signed-in devices get the new one next time they connect.",
                    { "MAKE NEW", "BACK" }, function(i)
      if i ~= 1 then return self:home() end
      self:run("regen", "Making a new code...", function(code) self:showCode(code, true) end,
               function(why) self:home() self:say(why, true) end)
    end)
  elseif id == "rename" then
    return self:field("NEW USERNAME", "name", function(text)
      local display, _, words = Names.check(text)
      if not display then return words end
      self:run("rename", "Changing your name...", function(rec)
        self:home()
        self:say("You are now " .. rec.name .. ". Your old name is kept for you for 30 days.")
      end, function(why) self:home() self:say(why, true) end, display)
    end, "You can change it once a week.")
  elseif id == "revoke" then
    return self:ask("SIGN OUT OTHER DEVICES", "Every other device using this name is signed out. They need the recovery code to come back.",
                    { "SIGN OUT", "BACK" }, function(i)
      if i ~= 1 then return self:home() end
      self:run("revokeOthers", "Signing out other devices...", function() self:home() self:say("Other devices signed out.") end,
               function(why) self:home() self:say(why, true) end)
    end)
  elseif id == "signout" then
    return self:ask("SIGN OUT", "Write your recovery code down first: it is the only way back to this name.",
                    { "SIGN OUT", "BACK" }, function(i)
      if i ~= 1 then return self:home() end
      Account.signout()
      self:home()
      self:say("Signed out on this device.")
    end)
  end
end

function S:codeChoose(i)
  local c = self.code
  sound(self.game, "Press_AB")
  if i == 1 then c.shown = not c.shown return end
  if c.fresh then
    -- prove it was written: type its last group
    local last = c.text:gsub("%-", ""):sub(16, 20)
    return self:field("TYPE THE LAST 5", "group", function(g)
      if g:upper() ~= last then return "That isn't the last group. Check what you wrote." end
      self.code = nil
      self:home()
      self:say("Saved. LINK SETTINGS can show the code again on this device.")
    end, "The last group of the code you wrote down.")
  end
  self.code = nil
  self:home()
end

---------------------------------------------------------------- field editing

function S:type(text)
  local f = self.f
  if not f then return end
  for ch in tostring(text or ""):gmatch(".") do
    local ok
    if f.kind == "name" then ok = ch:match("[%w_%-]") ~= nil
    else
      ch = ch:upper()
      ok = S.CODE_KEYS:find(ch, 1, true) ~= nil
    end
    if ok and #f.text < f.max then f.text = f.text .. ch f.msg = nil
    elseif ch ~= "-" and ch ~= " " then f.msg = #f.text >= f.max and ("At most %d."):format(f.max) or "Not allowed here." end
  end
end

function S:backspace()
  local f = self.f
  if f and #f.text > 0 then f.text = f.text:sub(1, -2) f.msg = nil end
end

function S:paste()
  local text
  if self.opts.clipboard then text = self.opts.clipboard()
  elseif love and love.system and love.system.getClipboardText then
    local ok, t = pcall(love.system.getClipboardText)
    if ok then text = t end
  end
  if not text or text == "" then if self.f then self.f.msg = "The clipboard is empty." end return end
  self.f.text = ""
  self:type((text:gsub("[\r\n].*$", "")))
end

function S:commit()
  local f = self.f
  if not f then return end
  local msg = f.onOk(f.text)
  if msg and self.f == f then f.msg = msg sound(self.game, "Wrong") end
end

function S:pressCell(i)
  local f = self.f
  local cell = f and f.cells[i]
  if not cell then return end
  if cell.id == "del" then self:backspace()
  elseif cell.id == "paste" then self:paste()
  elseif cell.id == "ok" then self:commit()
  else self:type(f.kind == "name" and #f.text > 0 and cell.id:lower() or cell.id) end
end

local function gridMove(f, dx, dy)
  local cur = f.cells[f.index]
  local cx, cy = cur.col + (dx > 0 and cur.span - 1 or 0), cur.row
  local tx, ty = cx + dx, (cy + dy) % f.rows
  if dx ~= 0 then tx = tx % S.COLS end
  if dy ~= 0 then tx = cur.col end
  for i, c in ipairs(f.cells) do
    if c.row == ty and tx >= c.col and tx < c.col + c.span then f.index = i return end
  end
  -- a short last row: the nearest key on it
  local best, bestD
  for i, c in ipairs(f.cells) do
    if c.row == ty then
      local d = math.abs(c.col - tx)
      if not bestD or d < bestD then best, bestD = i, d end
    end
  end
  if best then f.index = best end
end

---------------------------------------------------------------- input

function S:press(btn)
  if self.page == "busy" then return end
  if self.page == "ask" then
    local q = self.q
    if btn == "left" then q.index = (q.index - 2) % #q.buttons + 1
    elseif btn == "right" then q.index = q.index % #q.buttons + 1
    elseif btn == "a" or btn == "start" then sound(self.game, "Press_AB") q.onChoice(q.index)
    elseif btn == "b" then sound(self.game, "Press_AB") q.onChoice(#q.buttons) end
    return
  end
  if self.page == "code" then
    local c = self.code
    local n = #self:codeButtons()
    if btn == "left" then c.index = (c.index - 2) % n + 1
    elseif btn == "right" then c.index = c.index % n + 1
    elseif btn == "a" or btn == "start" then self:codeChoose(c.index)
    elseif btn == "b" and not c.fresh then self:codeChoose(n) end
    return
  end
  if self.page == "field" then
    local f = self.f
    if btn == "left" then gridMove(f, -1, 0)
    elseif btn == "right" then gridMove(f, 1, 0)
    elseif btn == "up" then gridMove(f, 0, -1)
    elseif btn == "down" then gridMove(f, 0, 1)
    elseif btn == "a" then self:pressCell(f.index)
    elseif btn == "b" then if #f.text == 0 then self:home() else self:backspace() end
    elseif btn == "start" then self:commit()
    elseif btn == "select" then self:paste() end
    return
  end
  local n = #self.rows
  if btn == "up" then self.index = self.index > 1 and self.index - 1 or n sound(self.game, "Select")
  elseif btn == "down" then self.index = self.index < n and self.index + 1 or 1 sound(self.game, "Select")
  elseif btn == "a" or btn == "start" then self:activate(self.rows[self.index])
  elseif btn == "b" then sound(self.game, "Press_AB") self:close() end
  if self.page == "menu" then self:menuScroll() end -- acct2
end

-- acct2: the menu scrolls when its rows don't fit (7-8 rows on a Game Boy-size surface)
function S:menuFit(L)
  L = L or self:layout()
  return math.max(1, math.floor((L.helpY - 2 - L.listY) / L.rowH))
end
function S:menuScroll()
  local n = self:menuFit()
  local sc = self.mscroll or 0
  if self.index <= sc then sc = self.index - 1 end
  if self.index > sc + n then sc = self.index - n end
  self.mscroll = math.max(0, math.min(sc, math.max(0, #(self.rows or {}) - n)))
  return self.mscroll
end

local BUTTONS = { "up", "down", "left", "right", "a", "b", "start", "select" }

function S:update(dt)
  dt = dt or 1 / 60
  self:pump()
  if self.flash then
    self.flash.timer = self.flash.timer - dt
    if self.flash.timer <= 0 then self.flash = nil end
  end
  local input = self.game and self.game.input
  if not input then return end
  for _, b in ipairs(BUTTONS) do
    if input:wasPressed(b) and not self.closed then self:press(b) end
  end
end

function S:onKeyPressed(key)
  if self.page == "field" then
    local mod = love and love.keyboard and love.keyboard.isDown and love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui")
    if mod and key == "v" then self:paste() return true end
    if key == "backspace" or key == "delete" then self:backspace() return true end
    if key == "escape" then self:home() return true end
    if key == "return" or key == "kpenter" then self:commit() return true end
    if #key == 1 or key == "space" then return true end -- textinput brings it
  elseif key == "escape" then self:press("b") return true
  elseif key == "return" or key == "kpenter" then self:press("a") return true end
  local input = self.game and self.game.input
  if input and input.keypressed then input:keypressed(key) return true end
  return false
end

function S:onTextInput(text) if self.page == "field" then self:type(text) end end

function S:close()
  self:closeField()
  if self.job then self.job:cancel("closed") self.job = nil end
  self.code = nil
  self.closed = true
  local game = self.game
  if game and game.stack and game.stack.top and game.stack:top() == self then game.stack:pop() end
  if self.opts.onClose then self.opts.onClose() end
end

---------------------------------------------------------------- layout + touch

function S:styleObj()
  if not self.style then self.style = require("src.ui.online.CodeStyle").new(self.styleKind) end
  return self.style
end

function S:layout()
  local lh = self.opts.lineHeight or (self.style or (love and love.graphics and self:styleObj()) or { lineHeight = function() return 10 end }):lineHeight()
  local W, H = self.width, self.height
  local L = { m = 6, lh = lh, W = W, H = H }
  L.listY = 2 + lh * 2 + 6
  L.rowH = lh + 5
  L.helpY = H - 2 - 3 * (lh + 1)
  L.btnH = lh + 8
  L.btnY = L.helpY - L.btnH - 4
  -- field: the text box, then the key grid
  L.boxY = 2 + lh + 4
  L.boxH = lh + 6
  L.gridY = L.boxY + L.boxH + 4
  L.cellW = math.floor((W - 2 * L.m) / S.COLS)
  L.cellH = math.max(lh + 2, math.floor((L.helpY - 2 - L.gridY) / 6))
  return L
end

function S:rowRect(L, i) return L.m, L.listY + (i - 1) * L.rowH, L.W - 2 * L.m, L.rowH - 1 end
function S:cellRect(L, c) return L.m + c.col * L.cellW, L.gridY + c.row * L.cellH, c.span * L.cellW - 1, L.cellH - 1 end
function S:btnRect(L, i, n)
  local w = math.floor((L.W - L.m * (n + 1)) / n)
  return L.m + (i - 1) * (w + L.m), L.btnY, w, L.btnH
end

local function inside(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end

function S:touchpressed(_, px, py)
  local x, y = px, py
  if not self.opts.surfacePointer then x, y = require("src.ui.online.CodeStyle").toSurface(px, py) end
  if not x then return false end
  return self:tap(x, y)
end
function S:mousepressed(px, py, button) if button == 1 then return self:touchpressed(nil, px, py) end end

function S:tap(x, y)
  local L = self:layout()
  if self.page == "busy" then return true end
  if self.page == "ask" or self.page == "code" then
    local buttons = self.page == "ask" and self.q.buttons or self:codeButtons()
    for i = 1, #buttons do
      if inside(x, y, self:btnRect(L, i, #buttons)) then
        if self.page == "ask" then self.q.index = i sound(self.game, "Press_AB") self.q.onChoice(i)
        else self.code.index = i self:codeChoose(i) end
        return true
      end
    end
    return false
  end
  if self.page == "field" then
    if inside(x, y, L.m, L.boxY, L.W - 2 * L.m, L.boxH) then self:armKeyboard() return true end
    for i, c in ipairs(self.f.cells) do
      if inside(x, y, self:cellRect(L, c)) then self.f.index = i self:pressCell(i) return true end
    end
    return false
  end
  local sc = self:menuScroll() -- acct2: scrolled rows
  for i, row in ipairs(self.rows) do
    if i > sc and i <= sc + self:menuFit(L) and inside(x, y, self:rowRect(L, i - sc)) then self.index = i self:activate(row) return true end
  end
  return false
end

---------------------------------------------------------------- draw

function S:draw()
  local style = self:styleObj()
  local C = require("src.ui.online.CodeStyle").colors
  local L = self:layout()
  style:clear(self.width, self.height)
  local title = "LINK HUB ACCOUNT"
  if self.page == "ask" then title = self.q.title
  elseif self.page == "field" then title = self.f.title
  elseif self.page == "code" then title = "RECOVERY CODE" end
  style:text(title, L.m, 2)
  local help, helpColor = nil, C.dim
  if self.page == "menu" then
    style:text(self.rec and ("NAME: " .. self.rec.name) or "NOT SIGNED IN", L.m, 2 + L.lh + 2, self.rec and C.good or C.dim)
    local sc, fit = self:menuScroll(), self:menuFit(L) -- acct2: scrolled rows + arrows
    for i, row in ipairs(self.rows) do
      if i > sc and i <= sc + fit then
        local x, y, w, h = self:rowRect(L, i - sc)
        if i == self.index then style:key(x, y, w, h, true, false) end
        style:text(row.label, x + 3, y + math.floor((h - L.lh) / 2) + 1)
      end
    end
    if sc > 0 then style:text("^", L.W - L.m - 6, L.listY - L.lh - 1, C.dim) end
    if sc + fit < #self.rows then style:text("v", L.W - L.m - 6, L.helpY - L.lh - 2, C.dim) end
    help = self.rec and "Your name on the Link Hub. Friends find you by it." or
      "A name for online play, no Discord needed. A recovery code brings it to your other devices."
  elseif self.page == "busy" then
    help = self.busyText
  elseif self.page == "ask" then
    local lines = style:wrap(self.q.text, L.W - 2 * L.m)
    for i, ln in ipairs(lines) do style:text(ln, L.m, L.listY + (i - 1) * (L.lh + 1)) end
    for i, b in ipairs(self.q.buttons) do
      local x, y, w, h = self:btnRect(L, i, #self.q.buttons)
      style:key(x, y, w, h, i == self.q.index, false)
      style:textCentered(b, x + w / 2, y + math.floor((h - L.lh) / 2) + 1)
    end
  elseif self.page == "code" then
    local c = self.code
    local shown = c.shown and c.text or RC.mask()
    style:textCentered(shown, L.W / 2, L.listY + L.lh, c.shown and C.ink or C.dim)
    local note = c.fresh and "Write this down and keep it safe. It is the only way to get your name back on a new device."
      or "Anyone with this code can take your name."
    local lines = style:wrap(note, L.W - 2 * L.m)
    for i, ln in ipairs(lines) do style:text(ln, L.m, L.listY + L.lh * 3 + (i - 1) * (L.lh + 1), C.dim) end
    local buttons = self:codeButtons()
    for i, b in ipairs(buttons) do
      local x, y, w, h = self:btnRect(L, i, #buttons)
      style:key(x, y, w, h, i == c.index, false)
      style:textCentered(b, x + w / 2, y + math.floor((h - L.lh) / 2) + 1)
    end
  elseif self.page == "field" then
    local f = self.f
    style:box(L.m, L.boxY, L.W - 2 * L.m, L.boxH)
    local shown = f.text
    if f.kind == "code" and #shown > 0 then shown = shown:gsub("(" .. ("."):rep(5) .. ")", "%1-"):gsub("%-$", "") end
    style:text(shown .. "_", L.m + 3, L.boxY + 3)
    for i, c in ipairs(f.cells) do
      local x, y, w, h = self:cellRect(L, c)
      style:key(x, y, w, h, i == f.index, false)
      local label = c.label
      if f.kind == "name" and #f.text > 0 and #label == 1 then label = label:lower() end
      style:textCentered(label, x + w / 2, y + math.floor((h - L.lh) / 2) + 1)
    end
    help = f.msg or f.hint
    if f.msg then helpColor = C.bad end
  end
  if self.flash then help, helpColor = self.flash.text, self.flash.bad and C.bad or C.good end
  if help then
    local lines = style:wrap(help, L.W - 2 * L.m)
    local hy = L.helpY
    if self.page == "field" and self.f then hy = math.max(hy, L.gridY + self.f.rows * L.cellH + 2) end -- acct2: never over the key grid
    for i = 1, math.min(#lines, 3) do
      local y = hy + (i - 1) * (L.lh + 1)
      if y + L.lh <= L.H then style:text(lines[i], L.m, y, helpColor) end
    end
  end
  if love and love.graphics then love.graphics.setColor(1, 1, 1, 1) end
end

return S
