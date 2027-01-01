-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COLOSSEUM OPTIONS SCREEN (graphics rounds 1-2): every GfxSettings row,
-- drawn over the game (F10, the field's GFX button, or OPTIONS in the field
-- menu: ui/colosseum/ColoOptionsMenu), and the same rows in the launcher's
-- settings drawer (launcherRows / launcherLabel / launcherStep /
-- launcherAction, "-- gfx" hook lines in RomImporter).
--
-- Round 2: a small hub with pages - GRAPHICS (GfxSettings), SOUND, TEXT &
-- GAMEPLAY, CONTROLS (ColoOptionsSettings) and ONLINE (the online agent's own
-- ONLINE SETTINGS screen, opened through ColoOnline when it is installed:
-- called, not copied). Q / E, PageUp / PageDown, the pad's shoulders or a tap
-- on a tab change the page.
--
-- Keys: up / down choose, left / right (or Enter) change, Escape / F10
-- close. Pad: d-pad or left stick (held: repeats), A change, B close, L / R
-- (shoulders or triggers) page, Y preset rows back (round 8: no mouse or
-- touch needed anywhere; face buttons through GamepadMap for Switch pads). Touch / mouse: tap a row's left half
-- for the previous value, the right half for the next; drag to scroll.
-- Changes apply at once (texture size: at the next room).

local GS = require("src.colosseum.GfxSettings")

local O = {}
O.__index = O

-- the hub's pages: id, title, the settings sections they show (ColoOptionsSettings)
O.PAGES = {
  { id = "graphics", title = "GRAPHICS" },
  { id = "sound", title = "SOUND", sections = { SOUND = true } },
  { id = "text", title = "TEXT & GAMEPLAY", sections = { ["TEXT & GAMEPLAY"] = true } },
  { id = "controls", title = "CONTROLS", sections = { CONTROLS = true } },
  { id = "online", title = "ONLINE" },
}

local function OS() return require("src.colosseum.ColoOptionsSettings") end

function O.new(opts)
  opts = opts or {}
  local self = setmetatable({ onClose = opts.onClose, sel = 2, scroll = 0, touches = {}, fonts = {}, page = 1,
    field = opts.field }, O)
  for i, p in ipairs(O.PAGES) do if p.id == opts.page then self.page = i end end
  pcall(function() OS().gameWords = O.gameWords(opts.field) end)
  self:rebuild()
  return self
end

-- the game's own words (message ids) from the cache's text, when there is a field
function O.gameWords(field)
  if not field then return nil end
  return function(id)
    local ok, W = pcall(function() return require("src.colosseum.field.GameWindows").get(field) end)
    if not ok or not W then return nil end
    local s = W:text(id)
    return s and (s:gsub("\1.", ""):gsub("[%z\2-\31]", "")) or nil
  end
end

function O:rebuild()
  local rows = {}
  local last
  local pg = O.PAGES[self.page] or O.PAGES[1]
  if pg.id == "graphics" then
    for _, e in ipairs(GS.SCHEMA) do
      if e.section ~= last then
        rows[#rows + 1] = { section = e.section }
        last = e.section
      end
      rows[#rows + 1] = { e = e }
      if e.id == "perf" then for _, a in ipairs(O.LOG60) do rows[#rows + 1] = { action = a[1], label = a[2], note = a[3] } end end -- droid60: the frame log
      if e.id == "perf" then local JT = O.jitTest(); if JT then rows[#rows + 1] = { action = "jitTest", label = JT.LABEL, note = JT.NOTE } end end -- coordfix jittest
    end
    pcall(function() require("src.colosseum.tex.TexEnhance").optionRows(rows, O) end) -- tex: ENHANCED TEXTURES row
  elseif pg.id == "online" then
    rows[#rows + 1] = { section = "ONLINE" }
    rows[#rows + 1] = { action = "onlineSettings", label = "ONLINE SETTINGS",
      note = "The online settings screen (the same as LINK > SETTINGS)." }
    rows[#rows + 1] = { action = "onlineLink", label = "LINK MENU", note = "Host, join, trade and battle online." }
  else
    for _, e in ipairs(OS().SCHEMA) do
      if pg.sections and pg.sections[e.section] then
        if e.section ~= last then
          rows[#rows + 1] = { section = e.section }
          last = e.section
        end
        rows[#rows + 1] = { e = e, other = true }
      end
    end
  end
  rows[#rows + 1] = { section = "RESET" } -- optreset1: at the end of every page
  rows[#rows + 1] = { action = "resetAll", label = "RESET TO DEFAULTS", note = O.RESET_NOTE }
  self.rows = rows
  self.sel = 2
  self.scroll = 0
end

function O:setPage(i)
  local n = #O.PAGES
  self.page = ((i - 1) % n) + 1
  self:rebuild()
end

-- the online agent's screens, through its own module (nil when it is not installed)
function O.online()
  local ok, CO = pcall(require, "src.colosseum.online.ColoOnline")
  return ok and type(CO) == "table" and CO.current or nil
end

-- droid60: the 60 s frame log (render/gfx/GfxRec60): rows under PERFORMANCE OVERLAY, here and in the launcher
O.LOG60 = {
  { "rec60", "RECORD 60 S LOG", "Closes this screen and notes 60 seconds of frame times while you play. No names, folders or save data are written." },
  { "share60", "SHARE LAST LOG", "Sends the newest log through the system's share sheet (a computer: copied to the clipboard)." },
  { "file60", "SAVE LOG TO FILES", "Android: choose a folder (Downloads, Drive ...) for the newest log. Elsewhere it is in the game's save folder, perf/." },
}
-- coordfix jittest: LuaJIT's compiler on Android, for this session only (render/gfx/GfxJitTest); nil where it is not offered
function O.jitTest()
  local ok, JT = pcall(require, "src.colosseum.render.gfx.GfxJitTest")
  return ok and JT.available() and JT or nil
end
function O.log60(id) -- the share / file rows; the line to show
  local R = require("src.colosseum.render.gfx.GfxRec60")
  if id == "share60" then return R.share() end
  return R.export()
end

O.RESET_NOTE = "Every setting on every page of this screen back to its default. Your saves, buttons and online settings stay." -- optreset1
function O:runAction(r)
  if r.action == "resetAll" then -- optreset1: asked twice
    O._reset = O._reset or {}
    local OR = require("src.core.OptionReset")
    if OR.confirm(O._reset) then OR.disc(); self.note = "All settings are back to their defaults."
    else self.note = "Reset every setting? Press again to confirm." end
    return
  end
  if r.action == "rec60" then -- droid60
    self:close()
    require("src.colosseum.render.gfx.Gfx").startRecord()
    return
  elseif r.action == "share60" or r.action == "file60" then self.note = O.log60(r.action); return end -- droid60
  if r.action == "jitTest" then local JT = O.jitTest(); self.note = JT and JT.toggle(); return end -- coordfix jittest
  local co = O.online()
  if not co then self.note = "Online is not available here."; return end
  local ok, e = pcall(function()
    if r.action == "onlineSettings" then
      local Scr = require("src.ui.online.colosseum.ColoScreens")
      co:push(Scr.settings())
    else
      co:openLink("options")
    end
  end)
  if ok then self:close() else self.note = "Online: " .. tostring(e) end
end

function O:font(size)
  size = math.max(9, math.floor(size + 0.5))
  local f = self.fonts[size]
  if not f then f = love.graphics.newFont(size); self.fonts[size] = f end
  return f
end

local function caps()
  local ok, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  return ok and Gfx.caps() or {}
end

-- a row's value text (+ a note when the GPU cannot do it)
function O.valueText(e, doc)
  doc = doc or GS.doc()
  local v = GS.get(doc, e.id)
  local s = GS.label(e.id, v)
  local c = caps()
  if e.id == "nextgen" and v == true and c.nextgen == false then s = s .. " (GPU CANNOT)" end
  if e.id == "msaa" and type(v) == "number" and v > (c.msaa or 0) and (c.msaa or 0) > 0 then s = s .. (" (MAX %dx)"):format(c.msaa) end
  if e.id ~= "nextgen" and e.section == "NEXT-GEN" and not GS.get(doc, "nextgen") then s = s .. "  (MODE OFF)" end
  -- round 9: a row NEXT-GEN STYLE = REMASTER sets (until it is changed by hand)
  local R = GS.REMASTER and GS.REMASTER[e.id]
  local okOs, osN = pcall(function() return love.system.getOS() end) -- ngdefault1: phones' own defaults
  local pd = GS.personalDefaults and GS.personalDefaults(okOs and osN or "Windows") or GS.PERSONAL_DEFAULTS -- ngdefault1
  if R ~= nil and GS.get(doc, "nextgen") and GS.get(doc, "ngStyle") == "remaster" and (doc[e.id] == nil or doc[e.id] == pd[e.id]) then
    s = "REMASTER: " .. GS.label(e.id, R)
  end
  -- round 6: the surface-map cache's size on disk
  if e.id == "ngMapCache" then
    local okM, MCache = pcall(require, "src.colosseum.render.gfx.GfxMapCache")
    local okN, n, bytes = false, nil, nil
    if okM then okN, n, bytes = pcall(MCache.size) end
    if okN and n then s = s .. ("  (%d MAPS, %.1f MB)"):format(n, (bytes or 0) / 1048576) end
  end
  return s
end

function O.rowValue(r, doc)
  if r.action == "jitTest" then local JT = O.jitTest(); return JT and JT.value() or "" end -- coordfix jittest
  if r.action == "resetAll" then local s = O._reset and require("src.core.OptionReset").state(O._reset); return s == "ask" and "SURE?" or s == "done" and "DONE" or "RESET" end -- optreset1
  if r.action then return "OPEN" end
  if r.other then return OS().label(r.e.id, OS().get(OS().doc(), r.e.id)) end
  return O.valueText(r.e, doc)
end
function O.rowLabel(r)
  if r.action then return r.label end
  if r.other then return OS().rowLabel(r.e) end
  return r.e.label
end

function O:layout()
  local w, h = love.graphics.getDimensions()
  local s = (GS.eff().uiScale or 1) * math.max(0.75, math.min(w, h) / 720)
  local pw = math.min(w - 20, math.floor(720 * s))
  local L = { w = w, h = h, s = s, x = math.floor((w - pw) / 2), y = math.floor(10 * s), pw = pw }
  L.head = math.floor(52 * s)
  L.tabH = math.floor(34 * s)
  L.rowH = math.floor(34 * s)
  L.secH = math.floor(30 * s)
  L.top = L.y + L.head + L.tabH
  L.bottom = h - math.floor(40 * s)
  L.close = { x = L.x + pw - math.floor(110 * s), y = L.y + math.floor(8 * s), w = math.floor(100 * s), h = L.head - math.floor(16 * s) }
  return L
end

function O:rowRects(L)
  local out = {}
  local y = L.top - self.scroll
  for i, r in ipairs(self.rows) do
    local hh = r.section and L.secH or L.rowH
    out[i] = { x = L.x, y = y, w = L.pw, h = hh }
    y = y + hh
  end
  self.contentH = y + self.scroll - L.top
  return out
end

function O:draw()
  local g = love.graphics
  local L = self:layout()
  g.push("all")
  g.origin()
  g.setShader()
  g.setCanvas()
  g.setColor(0, 0, 0, 0.72)
  g.rectangle("fill", 0, 0, L.w, L.h)
  g.setColor(0.09, 0.1, 0.14, 0.96)
  g.rectangle("fill", L.x, L.y, L.pw, L.h - 2 * L.y, 8, 8)
  local big, mid, small = self:font(20 * L.s), self:font(15 * L.s), self:font(12 * L.s)
  g.setFont(big)
  g.setColor(1, 0.82, 0.35, 1)
  g.print("OPTIONS", L.x + 16 * L.s, L.y + (L.head - big:getHeight()) / 2)
  -- the pages
  local tx = L.x + 12 * L.s
  local ty = L.y + L.head
  self.tabRects = {}
  g.setFont(small)
  for i, p in ipairs(O.PAGES) do
    local tw = small:getWidth(p.title) + 24 * L.s
    local on = i == self.page
    g.setColor(on and 0.95 or 0.22, on and 0.78 or 0.25, on and 0.3 or 0.32, 1)
    g.rectangle("fill", tx, ty + 3 * L.s, tw, L.tabH - 8 * L.s, 5, 5)
    g.setColor(on and 0.08 or 0.9, on and 0.08 or 0.9, on and 0.1 or 0.95, 1)
    g.printf(p.title, tx, ty + 3 * L.s + (L.tabH - 8 * L.s - small:getHeight()) / 2, tw, "center")
    self.tabRects[i] = { x = tx, y = ty, w = tw, h = L.tabH }
    tx = tx + tw + 6 * L.s
  end
  g.setColor(0.25, 0.27, 0.33, 1)
  g.rectangle("fill", L.close.x, L.close.y, L.close.w, L.close.h, 6, 6)
  g.setColor(1, 1, 1, 1)
  g.setFont(mid)
  g.printf("CLOSE", L.close.x, L.close.y + (L.close.h - mid:getHeight()) / 2, L.close.w, "center")
  g.setScissor(L.x, L.top, L.pw, L.bottom - L.top)
  local rects = self:rowRects(L)
  local doc = GS.doc()
  for i, r in ipairs(self.rows) do
    local q = rects[i]
    if q.y + q.h >= L.top and q.y <= L.bottom then
      if r.section then
        g.setFont(small)
        g.setColor(0.55, 0.75, 1, 1)
        g.print(r.section, q.x + 16 * L.s, q.y + q.h - small:getHeight() - 4 * L.s)
      else
        if i == self.sel then
          g.setColor(0.22, 0.3, 0.45, 1)
          g.rectangle("fill", q.x + 8 * L.s, q.y + 1, q.w - 16 * L.s, q.h - 2, 5, 5)
        end
        local dim = r.e and not r.other and r.e.section == "NEXT-GEN" and r.e.id ~= "nextgen" and not GS.get(doc, "nextgen")
        g.setFont(mid)
        g.setColor(1, 1, 1, dim and 0.45 or 1)
        g.print(O.rowLabel(r), q.x + 20 * L.s, q.y + (q.h - mid:getHeight()) / 2)
        local v = r.action and O.rowValue(r, doc) or ("<  " .. O.rowValue(r, doc) .. "  >")
        g.setColor(1, 0.9, 0.6, dim and 0.45 or 1)
        g.printf(v, q.x, q.y + (q.h - mid:getHeight()) / 2, q.w - 20 * L.s, "right")
      end
    end
  end
  g.setScissor()
  -- the selected row's note
  local r = self.rows[self.sel]
  local note = self.note or (r and (r.note or (r.e and r.e.note)))
  g.setFont(small)
  g.setColor(0.8, 0.85, 0.9, 1)
  g.printf(note or "B / Esc / CLOSE: back.  L / R, Q / E: page.  A / Enter: change.  Y / R: preset rows back.  F9: performance overlay.", L.x + 16 * L.s,
    L.bottom + 6 * L.s, L.pw - 32 * L.s, "left")
  g.pop()
end

-- round 8 (pad / keyboard only): a held D-pad direction, arrow key or left stick repeats (0.40 s, then
-- every 0.10 s); a stick past 0.6 is a D-pad press (back under 0.35 lets go). Polled here because the
-- runtime's stick-to-D-pad helper (PadInput41) does not run while this screen holds the frame.
O.REPEAT0, O.REPEAT, O.STICK_ON, O.STICK_OFF = 0.40, 0.10, 0.6, 0.35
local DIRS = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }
local KEYDIR = { up = "dpup", down = "dpdown", left = "dpleft", right = "dpright", w = "dpup", s = "dpdown", a = "dpleft", d = "dpright" }

-- the directions held now: { dpup = true, ... } from every pad's D-pad / left stick and the arrow keys
function O:heldDirs()
  local held = {}
  local okJ, list = pcall(function() return love.joystick and love.joystick.getJoysticks() or {} end)
  if okJ then
    for _, j in ipairs(list) do
      local okP, isPad = pcall(j.isGamepad, j)
      if okP and isPad then
        for b in pairs(DIRS) do
          local okD, d = pcall(j.isGamepadDown, j, b)
          if okD and d then held[b] = true; held["pad:" .. b] = true end
        end
        local okA, x, y = pcall(function() return j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty") end)
        if okA then
          local was = self.stick and self.stick[j]
          local th = was and O.STICK_OFF or O.STICK_ON
          local want
          if math.abs(x) >= math.abs(y) and math.abs(x) > th then want = x > 0 and "dpright" or "dpleft"
          elseif math.abs(y) > math.abs(x) and math.abs(y) > th then want = y > 0 and "dpdown" or "dpup" end
          self.stick = self.stick or {}
          self.stick[j] = want
          if want then held[want] = true; held["stick:" .. want] = true end
        end
        local okT, tl, tr = pcall(function() return j:getGamepadAxis("triggerleft"), j:getGamepadAxis("triggerright") end)
        if okT then
          if tl > 0.6 then held.triggerleft = true end
          if tr > 0.6 then held.triggerright = true end
        end
      end
    end
  end
  local okK = pcall(function()
    for k, b in pairs(KEYDIR) do if love.keyboard.isDown(k) then held[b] = true; held["key:" .. b] = true end end
  end)
  return held
end

function O:update(dt)
  dt = dt or 0
  local held = self:heldDirs()
  self.rep = self.rep or {}
  -- the triggers are axes: a pull past 0.6 pages once (let go to page again)
  for _, t in ipairs({ "triggerleft", "triggerright" }) do
    if held[t] and not self.rep[t] then self.rep[t] = true; self:gamepadpressed(t)
    elseif not held[t] then self.rep[t] = nil end
  end
  for b in pairs(DIRS) do
    local r = self.rep[b]
    if held[b] then
      if not r then
        -- a stick has no press event of its own: its first frame past the threshold is the press
        -- (a D-pad / key press already came as an event)
        if held["stick:" .. b] and not held["pad:" .. b] and not held["key:" .. b] then self:gamepadpressed(b) end
        self.rep[b] = { t = O.REPEAT0 }
      else
        r.t = r.t - dt
        if r.t <= 0 then
          r.t = O.REPEAT
          -- keyboards may repeat by themselves (love.keyboard.setKeyRepeat): not twice
          local ok, kr = pcall(function() return love.keyboard.hasKeyRepeat() end)
          if not (held["key:" .. b] and not held["stick:" .. b] and ok and kr) then self:gamepadpressed(b) end
        end
      end
    else
      self.rep[b] = nil
    end
  end
end

function O:close()
  self.closed = true
  if self.onClose then self.onClose() end
end

function O:move(d)
  local n = #self.rows
  local i = self.sel
  for _ = 1, n do
    i = ((i - 1 + d) % n) + 1
    if not self.rows[i].section then break end
  end
  self.note = nil
  self.sel = i
  -- keep it on screen
  local L = self:layout()
  local rects = self:rowRects(L)
  local q = rects[i]
  if q.y < L.top then self.scroll = self.scroll - (L.top - q.y)
  elseif q.y + q.h > L.bottom then self.scroll = self.scroll + (q.y + q.h - L.bottom) end
  self:clampScroll(L)
end

function O:clampScroll(L)
  L = L or self:layout()
  self:rowRects(L)
  local maxS = math.max(0, (self.contentH or 0) - (L.bottom - L.top))
  self.scroll = math.max(0, math.min(maxS, self.scroll))
end

function O:change(d)
  local r = self.rows[self.sel]
  if not r then return end
  if r.action then return self:runAction(r) end
  if r.other then return OS().stepAndSave(r.e.id, d) end
  if r.e then GS.stepAndSave(r.e.id, d) end
end

function O:keypressed(key)
  if key == "escape" or key == "f10" or key == "backspace" or key == "x" then return self:close() end
  if key == "home" or key == "r" then return self:gamepadpressed("y") end -- round 8: reset the preset rows (GRAPHICS)
  if key == "q" or key == "pageup" or key == "[" then return self:setPage(self.page - 1) end
  if key == "e" or key == "]" or key == "pagedown" or key == "tab" then return self:setPage(self.page + 1) end
  if key == "up" or key == "w" then return self:move(-1) end
  if key == "down" or key == "s" then return self:move(1) end
  if key == "left" or key == "a" then return self:change(-1) end
  if key == "right" or key == "d" or key == "return" or key == "space" then return self:change(1) end
end

-- round 8: the face buttons through the launcher's GamepadMap (on a Switch SDL's "b" is the button
-- labelled A); triggers page like the shoulders; Y puts the preset rows back (GRAPHICS page)
function O.padAction(b)
  local ok, GM = pcall(require, "src.core.GamepadMap")
  local a = ok and GM.mapGamepadButton and GM.mapGamepadButton(b) or nil
  if b == "a" or b == "b" then return a == "a" and "a" or (a == "b" and "b" or b) end
  return b
end

function O:gamepadpressed(b)
  local act = O.padAction(b)
  if act == "b" or b == "back" or b == "start" then return self:close() end
  if b == "leftshoulder" or b == "triggerleft" then return self:setPage(self.page - 1) end
  if b == "rightshoulder" or b == "triggerright" then return self:setPage(self.page + 1) end
  if b == "dpup" then return self:move(-1) end
  if b == "dpdown" then return self:move(1) end
  if b == "dpleft" then return self:change(-1) end
  if b == "dpright" or act == "a" then return self:change(1) end
  if b == "y" and (O.PAGES[self.page] or {}).id == "graphics" then
    local p = O.resetToPreset()
    self.note = "Preset rows set back to " .. tostring(p):upper() .. "."
    return
  end
end

function O:touchpressed(id, x, y)
  self.touches[id] = { x = x, y = y, x0 = x, y0 = y, moved = false }
end

function O:touchmoved(id, x, y)
  local t = self.touches[id]
  if not t then return end
  if math.abs(y - t.y0) > 8 then t.moved = true end
  if t.moved then
    self.scroll = self.scroll - (y - t.y)
    self:clampScroll()
  end
  t.x, t.y = x, y
end

function O:touchreleased(id, x, y)
  local t = self.touches[id]
  self.touches[id] = nil
  if not t or t.moved then return end
  local L = self:layout()
  local c = L.close
  if x >= c.x and y >= c.y and x < c.x + c.w and y < c.y + c.h then return self:close() end
  for i, t in ipairs(self.tabRects or {}) do
    if x >= t.x and y >= t.y and x < t.x + t.w and y < t.y + t.h then return self:setPage(i) end
  end
  if y < L.top or y > L.bottom then return end
  local rects = self:rowRects(L)
  for i, q in ipairs(rects) do
    if not self.rows[i].section and y >= q.y and y < q.y + q.h then
      self.sel = i
      return self:change(x < q.x + q.w / 2 and -1 or 1)
    end
  end
end

function O:wheelmoved(_, y)
  self.scroll = self.scroll - y * 40
  self:clampScroll()
end

-- ---- the launcher's settings drawer --------------------------------------------------------
-- add(row) as RomImporter:_settingsRows' add; shown once Colosseum is imported
function O.launcherRows(ri, add)
  if not (ri and ri.ready and ri.ready.colosseum) then return end
  pcall(function() require("src.ui.colosseum.GfxLauncherKeys").install(ri) end) -- round 8: keyboard focus, right-stick scroll
  add({ kind = "section", label = "POKEMON COLOSSEUM: GRAPHICS",
    note = "The same settings as the game's OPTIONS > GRAPHICS page (F10 in game). < and > step a row. Keyboard: F10, arrows, Enter. Pad: right stick scrolls." })
  for _, e in ipairs(GS.SCHEMA) do
    -- round 2: option rows (left / right steppers) through the two "-- gfx"
    -- lines in RomImporter:_entryLabel / _stepSetting
    add({ kind = "option", scope = "coloGfx", label = e.label, gfxId = e.id, row = { id = e.id, label = e.label } })
  end
  for i = 2, 3 do -- droid60: the newest frame log, from the launcher (recording needs the game running)
    local a = O.LOG60[i]
    add({ kind = "action", label = "FRAME LOG: " .. a[2], value = i == 2 and "SHARE" or "SAVE", action = "coloGfx", log60 = a[1], note = O._note60 or a[3] })
  end
  local JT = O.jitTest() -- coordfix jittest
  if JT then add({ kind = "action", label = JT.LABEL, value = JT.value(), action = "coloGfx", jitTest = true, note = O._noteJit or JT.NOTE }) end
  add({ kind = "action", label = "RESET TO PRESET", value = "RESET", action = "coloGfx", gfxReset = true,
    note = "Puts every preset row back to the chosen preset's values (CUSTOM goes back to MEDIUM)." })
end

function O.launcherLabel(ri, entry)
  local e = entry and GS.BY_ID[entry.gfxId or (entry.row and entry.row.id)]
  if not e then return "?" end
  return O.valueText(e, GS.doc())
end

function O.launcherStep(ri, entry, dir)
  local id = entry and (entry.gfxId or (entry.row and entry.row.id))
  if not (id and GS.BY_ID[id]) then return end
  GS.stepAndSave(id, dir or 1)
  if ri then ri._settingsRowCache = nil end
end

function O.launcherAction(ri, entry)
  if not entry then return end
  if entry.log60 then O._note60 = O.log60(entry.log60) -- droid60: its line replaces the row's note
  elseif entry.jitTest then local JT = O.jitTest(); O._noteJit = JT and JT.toggle() -- coordfix jittest
  elseif entry.gfxReset then
    O.resetToPreset()
  elseif entry.gfxId then
    GS.stepAndSave(entry.gfxId, 1)
  end
  if ri then ri._settingsRowCache = nil end
end

-- every preset row back to the preset's values (CUSTOM -> MEDIUM)
function O.resetToPreset()
  local doc = GS.doc()
  local p = doc.preset
  if not GS.PRESETS[p] then p = "medium" end
  GS.set(doc, "preset", p)
  GS.save()
  GS.notify("preset")
  return p
end

return O
