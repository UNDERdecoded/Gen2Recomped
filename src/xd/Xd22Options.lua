-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 22 (XD-MENUS): THE OPTIONS SCREEN - the disc's own, plus the port's pages.
--
-- READ FROM start.dol (USA; docs/xd/FORMATS.md "Round 22 (XD-MENUS)"):
--   * the screen = element window 0x117 (group 6, sound set 1; the European build's 0x11E adds a LANGUAGE
--     row: its value box part 0x3F9 and arrows 0x3FA are the style the port's rows use). Its main loop
--     0x800A73B0: keeps the SOUND mode (0x80185378) and the RUMBLE value (0x80157D74 (0, 9): 1 = off) it
--     opened with, runs window 0x117 (0x8010EE54); B (result < 0) PUTS BOTH BACK (0x801853C4 /
--     0x80157C18); EXIT (row 2) asks 17495 "save these settings to the Memory Card?" (0x80117468 +
--     the YES / NO window at 60, 220 = 0x80065180 (0, 0x3C, 0xDC)) ONLY when the rumble value changed
--     (the sound mode lives in the console's own settings: written at once).
--   * the rows' callback 0x800A711C (element - 0x56, the jump table at 0x803D07CC):
--       0x56..0x58 the row bands (part 0x3E9): alpha = the row's fade value (0x8043D324 + 4k);
--       0x5B / 0x5C the Stereo / Mono outline (part 0x3E7) shown by the mode; 0x5D / 0x5E On / Off by the
--       rumble; on the cursor's row the shown outline PULSES (0x800A338C: white, alpha 255 - 128 sin(3.14 t / 30)
--       for t < 30 of every 60 frames); 0x5F the EXIT outline on row 2 (pulsing); 0x68 the help line =
--       17127 / 17128 / 17129 by row (0x803D07C0).
--   * the fade 0x80052CBC (each frame): the cursor's row + 255 dt / 0.1, the others - 255 dt / 0.2, in 0..255;
--     the first row starts at 255 (0x80052D94).
--   * the input 0x800A6E30: row 0 LEFT = Stereo, RIGHT = Mono; row 1 LEFT = On (switching it on rumbles once,
--     255 for 30 frames: 0x80103FBC (1, 0, 0xFF, 0x1E)), RIGHT = Off; each with the window's cursor sound.
--   * open / close: the window's animations 0x24 (fade in, 10 frames) / 0x17B (fade out, 7).
-- NOT PORTED: a wobble value the rumble row keeps (0x8043D308 = 0.2094 x sin(2 pi x 3 t) while the rumble
-- is on; its reader was not found).
--
-- THE PORT'S PAGES (L / R, Q / E, PageUp / PageDown, a tap on the header's page mark): SOUND, TEXT &
-- GAMEPLAY, CONTROLS, GRAPHICS, ONLINE - every Colosseum OPTIONS row that means something in XD
-- (ColoOptionsSettings / GfxSettings, the same documents, kept per XD profile by Xd22Settings), drawn in the
-- disc's style: the window's backdrop / header / help box, the row band 0x3E9 behind the cursor's row (the
-- same fade), the label at the disc's label x (74), the value in the EU language row's box 0x3F9 (369, w 151)
-- with its arrows 0x3FA (341 / 532 mirrored), the cursor's box pulsing. GRAPHICS also opens the Colosseum
-- graphics hub (every page, F10 in game); ONLINE opens the online screens (settings, LINK, MY LOOK).
--
-- Use: Xd22Options.new{ cache = .., field = f or nil, onClose = fn } ; scr:update(dt) ; scr:draw() (whole
-- window: the 640 x 480 frame centred, black around it) ; scr:keypressed(key) ; scr:gamepadpressed(b) ;
-- scr:touchpressed(x, y). Keys: arrows / WASD, Enter / Space / Z = A, Esc / X / Backspace = B.

local O = {}
O.__index = O

O.WIN = 0x117
O.EL = { bands = { 0x56, 0x57, 0x58 }, stereo = 0x5B, mono = 0x5C, on = 0x5D, off = 0x5E, exitHi = 0x5F, help = 0x68,
  title = 0x60, labels = { [0x61] = true, [0x62] = true, [0x63] = true, [0x64] = true, [0x65] = true, [0x66] = true, [0x67] = true },
  exitBtn = 0x5A }
O.HELP = { 17127, 17128, 17129 }
O.TITLE, O.ASK_SAVE = 17487, 17495
O.HELP_DX52 = -5 -- xd52m; xd53m FILMED run t53a: help ink 91..520 = Dolphin t50opt f400 91..521
O.TEXT_DY51, O.HELP_SC51, O.HELP_DY51 = 2, 1, -6 -- xd51m: font 1 labels' extra y, the disc page's help scale / extra y (Xd51Font; y RECONSTRUCTED: run t51a ink vs Dolphin t50opt f400)
O.YESNO_AT = { 60, 220 }
O.FADE_IN, O.FADE_OUT = 0.1, 0.2
O.PART = { band = 0x3E9, box = 0x3F9, arrow = 0x3FA }
-- the port's rows (640 x 480): the band area of element 0x55 (y 84 .. 319), the EU language row's places
O.ROWS = { top = 84, bottom = 319, pitch = 46, bandH = 44, labelX = 74, boxX = 369, boxW = 151, boxH = 24, arrowL = 341, arrowR = 532, arrowW = 16, arrowH = 19, secH = 26 }
O.TEXT_FILE = "data/generated/xd_text/title.system_tool.lua"
O.TEXT_DY = 4 -- the disc font's cell top above its text element (measured on the frame y7_p003)
O.SET1 = { cursor = 0x10, decide = 0x11, cancel = 0x12 }

O.PAGES = {
  { id = "disc" },
  { id = "sound", title = "SOUND", rows = { "musicVol", "sfxVol", "cryVol", "ambVol" } },
  { id = "text", title = "TEXT & GAMEPLAY", rows = { "textSpeed", "moveFx", "followers", "autosave", "questMarkers", "objectIcons", "snagList", "shinyOdds" } },
  { id = "controls", title = "CONTROLS", rows = { "camSpeed", "camInvertX", "camInvertY", "camWalls" } },
  { id = "graphics", title = "GRAPHICS" },
  { id = "online", title = "ONLINE" },
}
table.insert(O.PAGES[3].rows, "dayCycle") -- daynight2: placed (Colosseum+ only: Xd22Settings.NOT_IN_XD hides it in XD)
table.insert(O.PAGES[3].rows, "xpRate") -- cpxp1: placed (Heart of Orre only: Xd22Settings.NOT_IN_XD hides it in XD)
table.insert(O.PAGES[3].rows, "questBeacon") -- qmark1: placed (Colosseum+ only: Xd22Settings.NOT_IN_XD hides it in XD)
table.insert(O.PAGES[3].rows, "expShare") -- expteam1: EXP SHARE (src/colosseum/battle/ExpTeam1)
table.insert(O.PAGES[3].rows, "gameSpeed") -- speed1: GAME SPEED (src/colosseum/ColoSpeed)
table.insert(O.PAGES[3].rows, "achievements") -- ach3: placed (hidden by Xd22Settings.NOT_IN_XD until XD has a list)
table.insert(O.PAGES[3].rows, "achievementList") -- ach3
table.insert(O.PAGES[3].rows, "battleUi") -- battlestyle2: OPTIONS BATTLE UI (a 2D game's battle screen, src/battle/BattleStyle2D) on XD's TEXT & GAMEPLAY page

local function OS() return require("src.colosseum.ColoOptionsSettings") end
local function GS() return require("src.colosseum.GfxSettings") end
local function X22() return require("src.xd.Xd22Settings") end
local function plain(s) return ((s or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")) end

-- ---- pure rules (tests) -----------------------------------------------------------------------------
-- 0x80052CBC: the row fades after dt seconds
function O.fade(alphas, n, row, dt)
  for k = 1, n do
    local a = alphas[k] or 0
    if k == row then a = math.min(255, a + 255 * dt / O.FADE_IN) else a = math.max(0, a - 255 * dt / O.FADE_OUT) end
    alphas[k] = a
  end
  return alphas
end
-- 0x800A338C: the cursor outline's alpha at game frame n
function O.pulse(n)
  local t = n % 60
  if t >= 30 then return 255 end
  return 255 - math.floor(128 * math.sin(3.14 * (t / 30)) + 0.0)
end
-- 0x800A711C: is an element of window 0x117 shown, for the sound mode / rumble / cursor row (0-based)?
function O.shown(i, stereo, rumbleOn, row)
  if i == O.EL.stereo then return stereo == true end
  if i == O.EL.mono then return stereo ~= true end
  if i == O.EL.on then return rumbleOn == true end
  if i == O.EL.off then return rumbleOn ~= true end
  if i == O.EL.exitHi then return row == 2 end
  return true
end
-- the element's pulsing row (0-based) or nil
function O.pulseRow(i)
  if i == O.EL.stereo or i == O.EL.mono then return 0 end
  if i == O.EL.on or i == O.EL.off then return 1 end
  if i == O.EL.exitHi then return 2 end
  return nil
end
-- the disc page's keys: returns the new state (row, stereo, rumbleOn) and what happened
function O.discKey(row, stereo, rumbleOn, key)
  if key == "up" then return (row + 2) % 3, stereo, rumbleOn, "cursor" end
  if key == "down" then return (row + 1) % 3, stereo, rumbleOn, "cursor" end
  if row == 0 and key == "left" then return row, true, rumbleOn, "sound" end
  if row == 0 and key == "right" then return row, false, rumbleOn, "sound" end
  if row == 1 and key == "left" then return row, stereo, true, (rumbleOn and "same" or "rumbleOn") end
  if row == 1 and key == "right" then return row, stereo, false, "rumble" end
  if key == "a" and row == 2 then return row, stereo, rumbleOn, "exit" end
  if key == "b" then return row, stereo, rumbleOn, "cancel" end
  return row, stereo, rumbleOn, nil
end
-- EXIT: the question only when the rumble changed (0x800A7464)
function O.asks(rumbleAtOpen, rumbleNow) return rumbleAtOpen ~= rumbleNow end

-- optreset1: RESET TO DEFAULTS at the end of every page of the port's own settings
function O.pageRows(pageId)
  local rows = O.pageRows0(pageId)
  rows[#rows + 1] = { kind = "section", label = "RESET" }
  rows[#rows + 1] = { kind = "action", id = "resetAll", label = "RESET TO DEFAULTS", note = "Every setting on every page back to its default. Press twice. Your saves, buttons and online settings stay." }
  return rows
end
-- a page's rows (pure over the settings modules): { kind = "opt" / "gfx" / "section" / "action", ... }
function O.pageRows0(pageId)
  local rows = {}
  if pageId == "graphics" then
    local last
    for _, e in ipairs(GS().SCHEMA) do
      if e.section ~= last then rows[#rows + 1] = { kind = "section", label = e.section }; last = e.section end
      rows[#rows + 1] = { kind = "gfx", e = e, id = e.id }
    end
    rows[#rows + 1] = { kind = "section", label = "MORE" }
    rows[#rows + 1] = { kind = "action", id = "gfxReset", label = "RESET TO PRESET", note = "Puts every preset row back to the chosen preset's values (CUSTOM goes back to MEDIUM)." }
    rows[#rows + 1] = { kind = "action", id = "gfxHub", label = "GRAPHICS HUB (F10)", note = "The Colosseum graphics screen with every page (F10 in game): the same settings, XD's own copy." }
    pcall(function() require("src.colosseum.tex.TexWhole1").xdRows(rows) end) -- texwhole1: ENHANCED TEXTURES on / off, PREVIEW: ENHANCE THIS ROOM, ENHANCE WHOLE GAME
    return rows
  end
  if pageId == "online" then
    rows[#rows + 1] = { kind = "action", id = "onlineSettings", label = "ONLINE SETTINGS", note = "The online settings screen (the same as LINK > SETTINGS)." }
    rows[#rows + 1] = { kind = "action", id = "onlineLink", label = "LINK MENU", note = "Host, join, trade and battle online." }
    rows[#rows + 1] = { kind = "action", id = "myLook", label = "MY LOOK", note = "How other players see you online: model and colours." }
    return rows
  end
  for _, p in ipairs(O.PAGES) do
    if p.id == pageId then
      for _, id in ipairs(p.rows or {}) do
        local e = OS().BY_ID[id]
        if e and X22().shown(id) then rows[#rows + 1] = { kind = "opt", e = e, id = id } end
      end
    end
  end
  return rows
end

-- ---- the screen ---------------------------------------------------------------------------------------
function O.new(opts)
  opts = opts or {}
  local f = opts.field or { cache = opts.cache }
  local self = setmetatable({ opts = opts, f = f, cache = f.cache, page = 1, row = 0, sel = 1, scroll = 0, alphas = { 255, 0, 0 },
    portAlpha = {}, frame = 0, t = 0, stats = { keys = 0, pages = 0, saves = 0, reverts = 0, actions = 0 } }, O)
  local o = OS()
  local doc = o.load()
  self.stereo = o.get(doc, "soundMode") ~= "mono"
  self.rumble = o.get(doc, "vibration") ~= false
  self.atOpen = { stereo = self.stereo, rumble = self.rumble }
  pcall(function()
    local W = require("src.xd.Xd21Win")
    self.doc = W.doc(self.cache)
    self.inst = self.doc and W.open(self.doc, O.WIN) or nil
  end)
  pcall(function() self.ui = require("src.xd.Xd7Ui").get(f) end)
  local okT, txt = pcall(self.cache.loadLua, self.cache, O.TEXT_FILE)
  self.text = okT and type(txt) == "table" and txt or {}
  return self
end

function O:msg(id, fallback)
  local s = self.text[id]
  if type(s) ~= "string" then
    pcall(function() s = require("src.xd.Xd20Menu").sys(self.f, id) end)
  end
  if type(s) ~= "string" then return fallback end
  local v = plain(s):gsub("^%s+", ""):gsub("%s+$", "")
  return v ~= "" and v or fallback
end

function O:sound(what)
  local id = O.SET1[what]
  if id then pcall(function() require("src.xd.Xd20Menu").play(self.f, id) end) end
end

function O:pageId() return (O.PAGES[self.page] or O.PAGES[1]).id end
function O:rows()
  local id = self:pageId()
  if id == "disc" then return nil end
  self._rows = self._rows or {}
  if not self._rows[id] then self._rows[id] = O.pageRows(id) end
  return self._rows[id]
end

-- ---- the disc page's values (the same documents the port's pages use) ----
function O:setStereo(v)
  self.stereo = v
  local o = OS()
  o.set(o.load(), "soundMode", v and "stereo" or "mono")
  o.save() -- the console's own setting: kept at once
  pcall(o.apply, "soundMode")
end
function O:setRumble(v, save)
  self.rumble = v
  local o = OS()
  o.set(o.load(), "vibration", v)
  if save then o.save() end
  pcall(o.apply, "vibration")
end

function O:close()
  if self.closing then return end
  self.closing = true
  local W = require("src.xd.Xd21Win")
  if self.inst then W.close(self.inst) end
  if not self.inst then self:finish() end
end
function O:finish()
  if self.finished then return end
  self.finished = true
  if self.opts.onClose then pcall(self.opts.onClose) end
end

function O:setPage(i)
  local n = #O.PAGES
  self.page = ((i - 1) % n) + 1
  self.sel, self.scroll, self.portAlpha = nil, 0, {}
  local rows = self:rows()
  if rows then for k, r in ipairs(rows) do if r.kind ~= "section" then self.sel = k; self.portAlpha[k] = 255; break end end end
  self.note = nil
  self.stats.pages = self.stats.pages + 1
  self:sound("cursor")
end

-- ---- input ----
local KEYS = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
  ["return"] = "a", kpenter = "a", space = "a", z = "a", escape = "b", x = "b", backspace = "b",
  q = "l", pageup = "l", ["["] = "l", leftshoulder = "l", e = "r", pagedown = "r", ["]"] = "r", tab = "r", rightshoulder = "r" }
function O:keypressed(key)
  if self.closing then return true end
  local k = KEYS[key]
  if not k then return true end
  self.stats.keys = self.stats.keys + 1
  if self.question then return self:questionKey(k) end
  if k == "l" then self:setPage(self.page - 1); return true end
  if k == "r" then self:setPage(self.page + 1); return true end
  if self:pageId() == "disc" then return self:onDiscKey(k) end
  return self:portKey(k)
end
local PAD = { a = "return", b = "escape", start = "escape", back = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
  leftshoulder = "leftshoulder", rightshoulder = "rightshoulder", triggerleft = "leftshoulder", triggerright = "rightshoulder" }
function O:gamepadpressed(b)
  local act = b
  pcall(function() local GM = require("src.core.GamepadMap"); if (b == "a" or b == "b") and GM.mapGamepadButton then act = GM.mapGamepadButton(b) or b end end)
  return self:keypressed(PAD[act] or PAD[b] or b)
end

function O:onDiscKey(k)
  local row, stereo, rumble, what = O.discKey(self.row, self.stereo, self.rumble, k)
  self.row = row
  if what == "cursor" then self:sound("cursor")
  elseif what == "sound" then self:sound("cursor"); self:setStereo(stereo)
  elseif what == "rumbleOn" then self:sound("cursor"); self:setRumble(true, false)
  elseif what == "rumble" then self:sound("cursor"); self:setRumble(rumble, false)
  elseif what == "exit" then
    self:sound("decide")
    if O.asks(self.atOpen.rumble, self.rumble) then self.question = { yes = true, st = {} }
    else self:close() end
  elseif what == "cancel" then
    self:sound("cancel")
    -- 0x800A7430: B puts the sound mode and the rumble back as they were
    if self.stereo ~= self.atOpen.stereo then self:setStereo(self.atOpen.stereo) end
    if self.rumble ~= self.atOpen.rumble then self:setRumble(self.atOpen.rumble, false) end
    self.stats.reverts = self.stats.reverts + 1
    self:close()
  end
  return true
end

function O:questionKey(k)
  local q = self.question
  if k == "up" or k == "down" then q.yes = not q.yes; self:sound("cursor"); return true end
  if k == "b" then q.yes = false; k = "a" end
  if k == "a" then
    self:sound("decide")
    self.question = nil
    if q.yes then
      local o = OS(); o.save(); self.stats.saves = self.stats.saves + 1
      self.atOpen.rumble = self.rumble
    end
    self:close()
  end
  return true
end

function O:portKey(k)
  local rows = self:rows() or {}
  if k == "b" then self:sound("cancel"); self:close(); return true end
  if k == "up" or k == "down" then
    local d = k == "up" and -1 or 1
    local i = self.sel or 1
    for _ = 1, #rows do
      i = ((i - 1 + d) % #rows) + 1
      if rows[i].kind ~= "section" then break end
    end
    self.sel = i
    self.note = nil
    self:keepVisible()
    self:sound("cursor")
    return true
  end
  local r = rows[self.sel or 0]
  if not r then return true end
  if r.tex == "enabled" and (k == "left" or k == "right") then self:sound("cursor"); self:runAction(r); return true end -- texwhole1: the on / off row steps like a value
  if r.kind == "action" then
    if k == "a" then self:sound("decide"); self:runAction(r) end
    return true
  end
  local dir = (k == "left") and -1 or ((k == "right" or k == "a") and 1 or nil)
  if not dir then return true end
  self:sound("cursor")
  if r.kind == "opt" then OS().stepAndSave(r.id, dir)
  elseif r.kind == "gfx" then GS().stepAndSave(r.id, dir) end
  return true
end

function O:runAction(r)
  self.stats.actions = self.stats.actions + 1
  if r.tex then return require("src.colosseum.tex.TexWhole1").xdAction(self, r) end -- texwhole1
  if r.id == "resetAll" then -- optreset1: asked twice
    self._reset = self._reset or {}
    local OR = require("src.core.OptionReset")
    if OR.confirm(self._reset) then
      OR.disc()
      self.stereo, self.rumble = true, true
      self.atOpen = { stereo = true, rumble = true }
      self.note = "All settings are back to their defaults."
    else self.note = "Reset every setting? Press again to confirm." end
    return
  end
  if r.id == "gfxReset" then
    local ok, p = pcall(function() return require("src.ui.colosseum.GfxOptions").resetToPreset() end)
    self.note = ok and ("Preset rows set back to " .. tostring(p):upper() .. ".") or ("Reset: " .. tostring(p))
    return
  end
  if r.id == "gfxHub" then
    local ok = pcall(function() require("src.colosseum.render.gfx.Gfx").openOptions(self.opts.field, "graphics") end)
    if not ok then self.note = "The graphics hub is not available here." end
    return
  end
  local okC, CO = pcall(require, "src.colosseum.online.ColoOnline")
  local co = okC and type(CO) == "table" and CO.current or nil
  if not co then self.note = "Online is not available here."; return end
  local ok, e = pcall(function()
    local Scr = require("src.ui.online.colosseum.ColoScreens")
    if r.id == "onlineSettings" then co:push(Scr.settings())
    elseif r.id == "myLook" then co:push(Scr.look())
    else co:openLink("options") end
  end)
  if ok then self:close() else self.note = "Online: " .. tostring(e) end
end

-- ---- layout ----
function O:frameRect()
  local w, h = love.graphics.getDimensions()
  local s = math.min(w / 640, h / 480)
  return (w - 640 * s) / 2, (h - 480 * s) / 2, s
end
-- the port rows' places (640 x 480): { y, h } per row (scrolled)
function O:rowRects()
  local R = O.ROWS
  local out, y = {}, R.top + 4 - self.scroll
  for i, r in ipairs(self:rows() or {}) do
    local h = r.kind == "section" and R.secH or R.pitch
    out[i] = { y = y, h = h }
    y = y + h
  end
  self.contentH = y + self.scroll - (R.top + 4)
  return out
end
function O:keepVisible()
  local R = O.ROWS
  local q = self:rowRects()[self.sel or 1]
  if not q then return end
  if q.y < R.top then self.scroll = self.scroll - (R.top - q.y) end
  if q.y + q.h > R.bottom then self.scroll = self.scroll + (q.y + q.h - R.bottom) end
  -- a section title right above the cursor stays with it
  local prev = (self:rows() or {})[(self.sel or 1) - 1]
  if prev and prev.kind == "section" then
    local qp = self:rowRects()[(self.sel or 1) - 1]
    if qp and qp.y < R.top then self.scroll = self.scroll - (R.top - qp.y) end
  end
  self.scroll = math.max(0, self.scroll)
end

-- ---- update / draw ----
function O:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  self.frame = math.floor(self.t * 60)
  if self:pageId() == "disc" then O.fade(self.alphas, 3, self.row + 1, dt)
  else O.fade(self.portAlpha, #(self:rows() or {}), self.sel or 0, dt) end
  if self.closing then
    local W = require("src.xd.Xd21Win")
    if not self.inst or W.done(self.inst) then self:finish() end
  end
end

function O:say(t, x, y, sc, col, ox, oy, s, font) -- xd51m: + font (a code 0x07 label: Xd51Font.FONT7)
  if not (self.ui and t and t ~= "") then return end
  self.ui.g:text(font or 0, t, ox + x * s, oy + y * s, { scale = sc * s, color = col or { 1, 1, 1, 1 } })
end
function O:width(t, sc, font) return self.ui and self.ui.g:textWidth(font or 0, t or "") * sc or 0 end -- xd51m: + font
-- wrap a note to the help box's width (the disc font's widths)
function O:wrap(t, w, sc)
  local lines, cur = {}, ""
  for word in (t or ""):gmatch("%S+") do
    local try = cur == "" and word or (cur .. " " .. word)
    if self:width(try, sc) > w and cur ~= "" then lines[#lines + 1] = cur; cur = word else cur = try end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

function O:draw()
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  local W = require("src.xd.Xd21Win")
  local ox, oy, s = self:frameRect()
  local wa = self.inst and self.inst.obj.col[4] / 255 or 1
  g.setColor(0, 0, 0, wa)
  g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight())
  local disc = self:pageId() == "disc"
  local rows = self:rows()
  if self.inst then
    W.clock(self.inst, love.timer.getTime())
    local pulse = O.pulse(self.frame)
    for _, el in ipairs(self.inst.els) do
      local i = el.i
      for k, b in ipairs(O.EL.bands) do if i == b then el.obj.col[4] = disc and self.alphas[k] or 0 end end
      local pr = O.pulseRow(i)
      if pr then el.obj.col[4] = (pr == self.row) and pulse or 255 end
    end
    W.draw(self.f, self.inst, ox, oy, s, {
      show = function(el)
        local i = el.i
        if not disc then
          if O.pulseRow(i) or O.EL.labels[i] or i == O.EL.exitBtn or i == 0x5F then return false end
          for _, b in ipairs(O.EL.bands) do if i == b then return false end end
          if el.e.part == 0x121 then return false end
          return true
        end
        return O.shown(i, self.stereo, self.rumble, self.row)
      end,
      text = function(el, x, y, w, h, a)
        local i = el.i
        if i == O.EL.title then
          local t = self:msg(O.TITLE, "OPTIONS")
          if not disc then t = t .. "  -  " .. (O.PAGES[self.page].title or "") end
          if self.titleText then t = self.titleText end -- xdrun1: a run-modes panel's own title (src/xd/XdRun.panel)
          self:say(t, x, y, 0.95, { 1, 1, 1, a }, ox, oy, s)
          return
        end
        if i == O.EL.help then return self:drawHelp(x, y, w, a, ox, oy, s, disc, rows) end
        if not disc then return end
        local t = self:msg(el.e.text, "")
        local sc = (h >= 22 and 0.95 or 0.9)
        -- xd51m: a "\1\7" label = the game's font 1 at scale 1 (Xd51Font: Dolphin t50opt f400 Rumble Feature 165 px = font 1's 168)
        local X51 = require("src.xd.Xd51Font")
        local f51 = X51.font7(self.text[el.e.text]) -- xd52m: the kept argument when the cache has it, else FONT7
        if f51 then f51 = X51.resolve(self.ui, f51) end
        if f51 then sc = 1 end
        local dy51 = f51 and O.TEXT_DY51 or 0
        -- labels at their element (the value words centred in the outline's band: the disc's frame)
        if i == 0x61 or i == 0x64 then self:say(t, x, y - O.TEXT_DY + dy51, sc, { 1, 1, 1, a }, ox, oy, s, f51)
        else self:say(t, x + (w - self:width(t, sc, f51)) / 2, y - O.TEXT_DY + dy51, sc, { 1, 1, 1, a }, ox, oy, s, f51) end
      end,
      -- the help element 0x68 has no text id (0x800A711C sets its text by row): drawn here
      other = function(el, x, y, w, h, a) if el.i == O.EL.help then self:drawHelp(x, y, w, a, ox, oy, s, disc, rows) end end })
  end
  if not disc then self:drawRows(ox, oy, s, rows or {}) end
  self:drawPageMark(ox, oy, s)
  if self.question then self:drawQuestion(ox, oy, s) end
  g.pop()
end

function O:drawHelp(x, y, w, a, ox, oy, s, disc, rows)
  local note
  if self.question then note = self:msg(O.ASK_SAVE, "Would you like to save these settings?")
  elseif disc then note = self:msg(O.HELP[self.row + 1], "")
  else
    local r = rows and rows[self.sel or 0]
    note = self.note or (r and (r.note or (r.e and r.e.note))) or ""
  end
  local sc = disc and O.HELP_SC51 or 0.8 -- xd51m: 0.9 -> 1 (Dolphin t50opt f400: 430 px = font 0's 434 at scale 1)
  local lh = disc and 30 or 19
  local lines = {}
  for part in (note or ""):gmatch("[^\n]+") do for _, l in ipairs(self:wrap(part, w - 8, sc)) do lines[#lines + 1] = l end end
  local dy51 = disc and O.HELP_DY51 or 0 -- xd51m
  local dx52 = disc and O.HELP_DX52 or 0 -- xd52m: run t52b ink 5 px right of Dolphin t50opt f400 (96 vs 91)
  for li = 1, math.min(disc and 2 or 3, #lines) do self:say(lines[li], x + 4 + dx52, y - O.TEXT_DY + dy51 + (li - 1) * lh, sc, { 1, 1, 1, a }, ox, oy, s) end
end

-- the header's page mark: "L  2 / 6  R" at the header's right (the port's)
function O:drawPageMark(ox, oy, s)
  local t = ("L   %d / %d   R"):format(self.page, #O.PAGES)
  local sc = 0.7
  local x = 600 - self:width(t, sc)
  self.pageRect = { x = ox + (x - 10) * s, y = oy + 31 * s, w = (self:width(t, sc) + 20) * s, h = 35 * s }
  self:say(t, x, 41, sc, { 0.85, 0.85, 0.85, 1 }, ox, oy, s)
end

function O:drawRows(ox, oy, s, rows)
  local g = love.graphics
  local W = require("src.xd.Xd21Win")
  local R = O.ROWS
  local rects = self:rowRects()
  g.setScissor(ox, oy + R.top * s, 640 * s, (R.bottom - R.top) * s)
  local pulse = O.pulse(self.frame)
  local gdoc = GS().doc()
  self.touchRows = {}
  for i, r in ipairs(rows) do
    local q = rects[i]
    if q.y + q.h >= R.top and q.y <= R.bottom then
      if r.kind == "section" then
        self:say(r.label, 60, q.y + 6, 0.7, { 0.62, 0.62, 0.66, 1 }, ox, oy, s)
      else
        local by = q.y + (q.h - R.bandH) / 2
        local a = self.portAlpha[i] or 0
        if a > 0 and self.doc then W.drawPart(self.f, self.doc, O.PART.band, 0, by, 640, R.bandH, { 255, 255, 255, a }, ox, oy, s) end
        local dim = r.kind == "gfx" and r.e.section == "NEXT-GEN" and r.id ~= "nextgen" and not GS().get(gdoc, "nextgen")
        if r.greyFn then dim = r.greyFn() end -- xdrun1: XdRun's rows (a Nuzlocke option while NUZLOCKE is off)
        local lab = r.label
        if r.kind == "opt" then lab = OS().rowLabel(r.e) elseif r.kind == "gfx" then lab = r.e.label end
        local la = dim and 0.45 or 1
        local sc = 0.85
        self:say(lab, R.labelX, by + (R.bandH - 22 * sc) / 2, sc, { 1, 1, 1, la }, ox, oy, s)
        local v
        if r.valueFn then v = r.valueFn() -- xdrun1: XdRun's rows (ON / OFF, SET, START's summary)
        elseif r.tex then v = require("src.colosseum.tex.TexWhole1").valueText(r.tex, self.f) -- texwhole1
        elseif r.kind == "action" then v = "OPEN"
        elseif r.kind == "opt" then v = OS().label(r.id, OS().get(OS().doc(), r.id))
        else
          local okV, vt = pcall(function() return require("src.ui.colosseum.GfxOptions").valueText(r.e, gdoc) end)
          v = okV and vt or GS().label(r.id, GS().get(gdoc, r.id))
        end
        local sel = i == self.sel
        local bx, bY = R.boxX, by + (R.bandH - R.boxH) / 2
        if self.doc then
          W.drawPart(self.f, self.doc, O.PART.box, bx, bY, R.boxW, R.boxH, { 255, 255, 255, sel and pulse or 255 }, ox, oy, s)
          if sel and r.kind ~= "action" then
            local ay = by + (R.bandH - R.arrowH) / 2
            W.drawPart(self.f, self.doc, O.PART.arrow, R.arrowL, ay, R.arrowW, R.arrowH, { 255, 255, 255, 255 }, ox, oy, s)
            W.drawPart(self.f, self.doc, O.PART.arrow, R.arrowR, ay, -R.arrowW, R.arrowH, { 255, 255, 255, 255 }, ox, oy, s)
          end
        end
        local vsc = 0.8
        while self:width(v, vsc) > R.boxW - 10 and vsc > 0.5 do vsc = vsc - 0.05 end
        if self:width(v, vsc) > R.boxW - 10 then
          -- a long value (a note in it): it runs to the right of the box, left-aligned at the box
          self:say(v, bx + 6, bY + (R.boxH - 22 * vsc) / 2, vsc, { 1, 1, 1, la }, ox, oy, s)
        else
          self:say(v, bx + (R.boxW - self:width(v, vsc)) / 2, bY + (R.boxH - 22 * vsc) / 2, vsc, { 1, 1, 1, la }, ox, oy, s)
        end
        self.touchRows[#self.touchRows + 1] = { i = i, x = ox, y = oy + q.y * s, w = 640 * s, h = q.h * s }
      end
    end
  end
  g.setScissor()
end

function O:drawQuestion(ox, oy, s)
  local q = self.question
  local W = require("src.xd.Xd21Win")
  local w = self.doc and self.doc.windows and self.doc.windows[0x35]
  local dx, dy = 0, 0
  if w then dx, dy = O.YESNO_AT[1] - w.x, O.YESNO_AT[2] - w.y end
  local ok = self.ui and pcall(function() require("src.xd.Xd20Menu").yesNo(self.ui, self.f, q.yes, ox + dx * s, oy + dy * s, s, q.st) end)
  if not ok then
    local g = love.graphics
    g.setColor(0.1, 0.1, 0.12, 0.94); g.rectangle("fill", ox + 60 * s, oy + 220 * s, 100 * s, 70 * s, 8 * s)
    self:say(q.yes and "> YES" or "  YES", 70, 228, 0.9, nil, ox, oy, s)
    self:say(q.yes and "  NO" or "> NO", 70, 256, 0.9, nil, ox, oy, s)
  end
  self.qrect = { x = ox + 60 * s, y = oy + 220 * s, w = 160 * s, h = 90 * s }
end

-- touch / mouse: a tap on a row's left half = LEFT, right half = RIGHT (A on an action); the header's page
-- mark = the next page; on the disc page a tap on a row picks it, then left / right half as above
function O:touchpressed(x, y)
  local function hit(r) return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end
  if self.question then
    if hit(self.qrect) then local ox, oy, s = self:frameRect(); self.question.yes = ((y - oy) / s) < 220 + 37 + 10 end
    return self:keypressed("return")
  end
  if hit(self.pageRect) then return self:keypressed("e") end
  local ox, oy, s = self:frameRect()
  local fx, fy = (x - ox) / s, (y - oy) / s
  if self:pageId() == "disc" then
    local bandsY = { 107, 173, 239 }
    for k, by in ipairs(bandsY) do
      if fy >= by and fy < by + 56 then
        self.row = k - 1
        if k == 3 then return self:keypressed("return") end
        return self:keypressed(fx < 446 and "left" or "right")
      end
    end
    if fy > 330 then return self:keypressed("escape") end
    return true
  end
  for _, t in ipairs(self.touchRows or {}) do
    if hit(t) then
      self.sel = t.i
      local r = (self:rows() or {})[t.i]
      if r and r.kind == "action" then return self:keypressed("return") end
      return self:keypressed(fx < 446 and "left" or "right")
    end
  end
  if fy > 330 then return self:keypressed("escape") end
  return true
end

return O
