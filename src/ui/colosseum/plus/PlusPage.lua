-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ in the launcher's GameCube shelf (LAUNCHER round 1, 2026-12-18).
--
-- User request: "In the launcher, in GameCube games there should be a POKEMON
-- ROMHACKS section that shows COLOSSEUM+, whose PLAY GAME button works if you
-- imported Colosseum already; and if you IMPORT on the Colosseum+ page it
-- should ACTIVATE the Play button on the normal Colosseum game as well."
--
-- COLOSSEUM+ is built in (docs/colosseum/COLOSSEUM_PLUS.md 2 / 11.3 / 11.4):
-- it is NOT a GameVersion. It runs on the Colosseum cache the launcher already
-- imported, so it has no import, marker, cache or save of its own here:
--
--   * one id, M.ID = "colosseumplus", that lives only in the sidebar: it is
--     registered in the launcher's extra-entries list Sidebar.EXTRAS (launcher1: listed by Sidebar.gamesFor("gc", "hacks"), counted in the footer / console card, a favourite / recent like any game) (so GameCube shows the same
--     "Pokemon ROM hacks" series card Game Boy Color / DS show for their
--     hacks), drawn as a game tile, and opened as the sidebar's game page
--     (self.tab = M.ID, gamesView "game"), whose panel is drawn here;
--   * READINESS is Colosseum's: the one marker the disc import writes
--     (ColosseumLauncher.markerLine, cacheVersion gate). M.ready(imp) reads
--     imp.ready.colosseum; imp.ready[M.ID] is only a mirror for the sidebar's
--     tile / console counts (M.sync, every update);
--   * IMPORT on this page is Colosseum's import (RomImporter:choose("colosseum")
--     -> ColosseumLauncher.choose: desktop dialog / Android & iOS picker /
--     imports/ inbox), so when it finishes BOTH Play buttons are live;
--   * PLAY opens the COLOSSEUM+ slot list (PlusLauncher: CONTINUE / NEW GAME
--     per slot), which files the + request and plays "colosseum";
--   * saves stay separate: the page lists the + slots (colosseum_plus/slot<N>/,
--     PlusMode); the vanilla save is on the Colosseum page.
--
-- Hooked by one "-- launcher1" line in RomImporter.lua (M.install, after the
-- other launcher mixins, so these wrappers are the outermost). Every other
-- game, and the classic (non-sidebar) launcher, is untouched.

local M = {}

M.ID = "colosseumplus"
M.BASE = "colosseum"           -- the GameVersion whose disc / cache / marker this runs on
M.CONSOLE = "gc"
M.SERIES = "hacks"
M.NAME = "COLOSSEUM: HEART OF ORRE" -- cprename1: the display name (ids stay "colosseumplus" / colosseum_plus)
M.SHORT = "HEART OF ORRE" -- cprename1: where the full name does not fit
M.SUBTITLE = "Pokemon Colosseum, expanded"
M.DESCRIPTION = "The same Orre, much more of it: a prologue, side quests in every town, new areas, "
  .. "a fuller Pokedex and a long post-game, built on the original story without changing it. "
  .. "Built into this launcher: it plays from your Pokemon Colosseum disc import, so there is "
  .. "nothing extra to import."
M.SOURCE = "Built in - runs on your Pokemon Colosseum import"
-- the picture on the page: the disc's own stadium pictures (the Colosseum
-- choice screen's atlas, front-end import), read from the user's cache
M.ART_FILE = "data/generated/colosseum_front1/menu_065.crgb"
M.ART_QUAD = { 478, 180, 238, 180 }   -- the stadium picture, bottom right of the 3 x 2 atlas

local function now() return love and love.timer and love.timer.getTime() or os.clock() end
local function GV() return require("src.core.GameVersion") end

-- ---- readiness (pure: the test drives these with a table importer) -------------------------

-- COLOSSEUM+ is playable exactly when Pokemon Colosseum is: one marker.
function M.ready(imp)
  return (imp and imp.ready and imp.ready[M.BASE]) and true or false
end

-- the sidebar's tile / counts read imp.ready[id]: mirror the base game's
function M.sync(imp)
  if type(imp) == "table" and type(imp.ready) == "table" then
    imp.ready[M.ID] = M.ready(imp)
  end
end

function M.isPage(imp)
  return imp ~= nil and imp.tab == M.ID
end

-- what the page shows about the disc, in one table:
--   kind = "ready" | "importing" | "error" | "notice" | "missing"
function M.status(imp)
  local st = { ready = M.ready(imp) }
  local working = imp.workState == "working" or imp.workState == "complete"
  if working and imp.importing == M.BASE then
    st.kind = "importing"
    st.title = tostring(imp.status or "Importing")
    st.detail = tostring(imp.detail or "")
    st.progress = tonumber(imp.progress) or 0
  elseif st.ready then
    st.kind = "ready"
    st.title = "Disc imported"
    st.detail = "Shared with Pokemon Colosseum: one import plays both games. Your HEART OF ORRE saves are kept apart from the Colosseum save." -- cprename1
  elseif imp.workState == "error" and imp.errorVersion == M.BASE then
    st.kind = "error"
    st.title = "Import failed"
    st.detail = tostring(imp.detail or "That disc could not be imported.")
  elseif type(imp.notice) == "table" and imp.notice.version == M.BASE then
    st.kind = "notice"
    st.title = "No disc imported"
    st.detail = ((imp.notice.status or "") .. " " .. (imp.notice.detail or "")):gsub("^%s+", ""):gsub("%s+$", "")
  else
    st.kind = "missing"
    st.title = "Import your Pokemon Colosseum disc"
    st.detail = "COLOSSEUM: HEART OF ORRE plays from the Pokemon Colosseum disc. Import it once - here or on the Colosseum page - and both Play buttons light up." -- cprename1
  end
  st.canImport = (not st.ready) and st.kind ~= "importing" and imp.workState ~= "working"
  st.canPlay = st.ready and imp.workState ~= "working"
  return st
end

-- Play on this page: the + slot list (PlusLauncher) -- never a vanilla boot
function M.play(imp)
  if imp.workState == "working" or not M.ready(imp) then return false end
  local PL = require("src.ui.colosseum.plus.PlusLauncher")
  imp._coloPlusReady = true
  return PL.open(imp)
end

-- --play=heartoforre (main.lua serviceLaunchRequest): this page with its slot list open -- ach5
function M.openFromArgs(imp)
  if imp._sbOpenGame then imp:_sbOpenGame(M.ID) end
  return M.play(imp)
end

-- IMPORT on this page: Colosseum's own import, unchanged
function M.import(imp)
  if imp.workState == "working" then return false end
  imp:choose(M.BASE)
  return true
end

-- ---- art ---------------------------------------------------------------------------------
local art = { img = nil, quad = nil, tried = false }

-- the picture, in order: COLOSSEUM+'s own scraped box art, else POKEMON COLOSSEUM's
-- scraped box art (Tools -> Scrape Game Art / Settings -> GAME ART), else the disc's
-- own stadium picture from the user's cache. Scraped art is looked up every time
-- (imp:_sbArt caches it and forgets it on a new scrape), the cache picture once.
M.ART_ORDER = { M.ID, M.BASE }
function M.scrapedArt(imp)
  if not (imp and imp._sbArt) then return nil end
  for _, v in ipairs(M.ART_ORDER) do
    local okA, img = pcall(imp._sbArt, imp, v)
    if okA and img then return img, v end
  end
  return nil
end

function M.art(imp)
  local scraped = M.scrapedArt(imp)
  if scraped then return scraped, nil end
  if art.tried then return art.img, art.quad end
  if not M.ready(imp) then return nil end -- tried again once the disc is in
  art.tried = true
  local ok = pcall(function()
    local cache = require("src.colosseum.ColosseumCache").open(M.BASE)
    local s = cache:read(M.ART_FILE)
    if not s then return end
    local data, w, h = require("src.colosseum.TexCodec").unpackRgba(s, true)
    if not data then return end
    local id = love.image.newImageData(w, h, "rgba8", data)
    local img = love.graphics.newImage(id)
    img:setFilter("linear", "linear")
    local q = M.ART_QUAD
    if w >= q[1] + q[3] and h >= q[2] + q[4] then
      art.quad = love.graphics.newQuad(q[1], q[2], q[3], q[4], w, h)
    else
      art.quad = love.graphics.newQuad(0, 0, w, h, w, h)
    end
    art.img = img
  end)
  if not ok then art.img, art.quad = nil, nil end
  return art.img, art.quad
end
function M.forgetArt() art.img, art.quad, art.tried = nil, nil, false end

-- cprename1: the game's own logo (the user's art, shipped in the repo): the full
-- COLOSSEUM / HEART OF ORRE logo for the page, the HEART OF ORRE emblem for the tile
M.LOGO_FILE = "assets/logo/colosseum_plus/heart_of_orre_logo.png"
M.EMBLEM_FILE = "assets/logo/colosseum_plus/heart_of_orre_emblem.png"
local logos = {}
function M.logo(which)
  local path = which == "emblem" and M.EMBLEM_FILE or M.LOGO_FILE
  if logos[path] == nil then
    logos[path] = false
    pcall(function()
      if not (love and love.graphics and love.filesystem and love.filesystem.getInfo(path)) then return end
      local img = love.graphics.newImage(path, { mipmaps = true })
      img:setFilter("linear", "linear")
      pcall(img.setMipmapFilter, img, "linear")
      logos[path] = img
    end)
  end
  return logos[path] or nil
end

-- cprename1: the full name when it fits in maxW (with an optional prefix), else HEART OF ORRE
function M.fitName(font, maxW, prefix)
  prefix = prefix or ""
  if not font or font:getWidth(prefix .. M.NAME) <= maxW then return M.NAME end
  return M.SHORT
end

-- ---- the + slots, read now and then ---------------------------------------------------------
local slotCache = { t = -10, rows = nil }
function M.slots()
  if now() - slotCache.t < 2 and slotCache.rows then return slotCache.rows end
  local ok, rows = pcall(function() return require("src.colosseum.plus.PlusMode").slots() end)
  slotCache.rows = ok and rows or {}
  slotCache.t = now()
  return slotCache.rows
end

function M.slotLine(s)
  if not s or not s.used then return "empty" end
  if s.damaged then return "save files (+ progress unreadable)" end
  local okM, Mode = pcall(require, "src.colosseum.plus.PlusMode")
  local t = okM and Mode.formatTime and Mode.formatTime(s.time) or tostring(s.time or 0)
  return ("%s  -  %s  -  quests done %d"):format(t, tostring(s.room and s.room.id or "-"), s.quests or 0)
end

-- ---- the launcher's extra-entries list (Sidebar.EXTRAS) ---------------------------------------
function M.register(Sidebar)
  if not (Sidebar and Sidebar.EXTRAS) then return false end
  for _, e in ipairs(Sidebar.EXTRAS) do if e.id == M.ID then return true end end
  Sidebar.EXTRAS[#Sidebar.EXTRAS + 1] = { id = M.ID, name = M.NAME, console = M.CONSOLE, series = M.SERIES, base = M.BASE }
  return true
end

-- a + start is on file (PlusLauncher -> PlusMode.request, taken by PlusBoot later)
function M.plusPending()
  local Mode = package.loaded["src.colosseum.plus.PlusMode"]
  return type(Mode) == "table" and Mode.pending ~= nil
end

-- RECENT after a + start: the list as it was before the Colosseum play, with
-- COLOSSEUM+ pushed to the front (Sidebar.pushRecent: one entry per game, six kept)
function M.recordRecent(Sidebar, opts, before, when)
  opts.launcherRecent = before or opts.launcherRecent or {}
  return Sidebar.pushRecent(opts, M.ID, when)
end

-- a five-point star (the sidebar's own icon is local to it)
function M.star(cx, cy, r, filled)
  local pts = {}
  for i = 0, 9 do
    local a = -math.pi / 2 + i * math.pi / 5
    local rr = (i % 2 == 0) and r or r * 0.45
    pts[#pts + 1] = cx + math.cos(a) * rr
    pts[#pts + 1] = cy + math.sin(a) * rr
  end
  if filled then
    local ok = pcall(function()
      for _, t in ipairs(love.math.triangulate(pts)) do love.graphics.polygon("fill", t) end
    end)
    if ok then return end
  end
  love.graphics.setLineWidth(math.max(1, r / 5))
  love.graphics.polygon("line", pts)
end

-- ---- install -------------------------------------------------------------------------------
function M.install(RI)
  local Sidebar = require("src.import.LauncherSidebar")
  local U = RI._ui
  local col, roundedCard, ellipsize, printB, printSpaced, neonGlow, inside =
    U.col, U.roundedCard, U.ellipsize, U.printB, U.printSpaced, U.neonGlow, U.inside
  local function PAL() return RI.palette() end

  -- GameCube > Pokemon ROM hacks lists COLOSSEUM+; it counts as a game, can be a
  -- favourite / recent and boots no cartridge backdrop (Sidebar.EXTRAS, launcher1)
  M.register(Sidebar)

  -- its tile, in the look of every other game tile
  local origTile = RI._sbGameTile
  RI._sbGameTile = function(self, version, x, y, w, h, ...)
    if version ~= M.ID then return origTile(self, version, x, y, w, h, ...) end
    local s, P, g = self._s, PAL(), love.graphics
    local ready = M.ready(self)
    local r = { x = x, y = y, width = w, height = h, version = version }
    local hot = self:_hover(r)
    roundedCard(x, y, w, h, 14 * s)
    if not ready then col(P.bgBot, 0.45); g.rectangle("fill", x, y, w, h, 14 * s, 14 * s) end
    if hot then col(P.white, 0.06); g.rectangle("fill", x, y, w, h, 14 * s, 14 * s) end
    local img, quad = M.art(self)
    local emblem = M.logo("emblem") -- cprename1: the HEART OF ORRE emblem first
    if emblem then img, quad = emblem, nil end
    local textX = x + 14 * s
    if img then
      local aw, ah
      if quad then local _, _, qw, qh = quad:getViewport(); aw, ah = qw, qh else aw, ah = img:getDimensions() end
      local sc = math.min((h - 16 * s) / ah, (w * 0.32) / aw)
      g.setColor(1, 1, 1, ready and 1 or 0.55)
      if quad then g.draw(img, quad, x + 8 * s, y + (h - ah * sc) / 2, 0, sc, sc)
      else g.draw(img, x + 8 * s, y + (h - ah * sc) / 2, 0, sc, sc) end
      textX = x + 16 * s + aw * sc
    end
    g.setFont(self.stateFont or self.detailFont)
    col(P.ink, ready and 1 or 0.6)
    g.print(ellipsize(g.getFont(), M.fitName(g.getFont(), x + w - textX - 14 * s), x + w - textX - 14 * s), textX, y + 12 * s) -- cprename1
    g.setFont(self.hintFont)
    col(P.detail, ready and 0.9 or 0.6)
    g.print(ellipsize(self.hintFont, M.SUBTITLE, x + w - textX - 14 * s), textX, y + 12 * s + (self.stateFont or self.detailFont):getHeight() + 2 * s)
    local pill, pc
    if ready then pill, pc = "PRE-ALPHA", P.gold else pill, pc = "COLOSSEUM DISC REQUIRED", P.gold end
    col(pc); g.print(ellipsize(self.hintFont, pill, x + w - textX - 14 * s), textX, y + h - self.hintFont:getHeight() - 12 * s)
    -- the favourite star, top right (the same toggle as every tile: Sidebar's stars list)
    local okO, opts = pcall(self._settings, self)
    local fav = okO and Sidebar.isFavorite(opts, M.ID)
    local st = { x = x + w - 30 * s, y = y + 8 * s, width = 22 * s, height = 22 * s, version = M.ID, star = true }
    col(fav and P.gold or P.warning, fav and 1 or 0.6)
    M.star(st.x + st.width / 2, st.y + st.height / 2, 8 * s, fav)
    if self._sb and self._sb.stars then self._sb.stars[#self._sb.stars + 1] = st end
    return r
  end

  -- opening it: GameCube > Pokemon ROM hacks > COLOSSEUM+ (GameVersion does not know the id)
  local origOpen = RI._sbOpenGame
  RI._sbOpenGame = function(self, version, ...)
    if version ~= M.ID then return origOpen(self, version, ...) end
    self.section = "games"
    self.browseConsole, self.browseSeries = M.CONSOLE, M.SERIES
    self.gamesView = "game"
    self.settingsOpen = false
    self:_selectTab(M.ID)
    self.pageScroll = 0
  end


  local origUpdate = RI.update
  RI.update = function(self, ...)
    M.sync(self)
    return origUpdate(self, ...)
  end

  -- Play / Import routed to Colosseum's
  local origPlay = RI.play
  RI.play = function(self, version, ...)
    if version == M.ID then return M.play(self) end
    -- a COLOSSEUM+ start (the slot list files PlusMode.pending, then plays Colosseum):
    -- RECENT gets COLOSSEUM+, not another "Pokemon Colosseum"
    if version == M.BASE and M.plusPending() and self.ready[M.BASE] and self.workState ~= "working" then
      local okS, opts = pcall(self._settings, self)
      local before = okS and type(opts) == "table" and opts.launcherRecent or {}
      local snapshot = {}
      for i, r in ipairs(before) do snapshot[i] = r end
      local res = origPlay(self, version, ...)
      if self._handedOff then
        self._settingsCache = nil
        local okN, now = pcall(self._settings, self)
        if okN and type(now) == "table" then
          M.recordRecent(Sidebar, now, snapshot)
          pcall(require("src.core.SaveData").saveOptions, now)
          self._settingsCache = nil
        end
      end
      return res
    end
    return origPlay(self, version, ...)
  end
  local origChoose = RI.choose
  RI.choose = function(self, version, ...)
    if version == M.ID then return origChoose(self, M.BASE, ...) end
    return origChoose(self, version, ...)
  end
  local origReimport = RI.reimport
  RI.reimport = function(self, version, ...)
    if version == M.ID then return end -- the shared disc is re-imported from the Colosseum page
    return origReimport(self, version, ...)
  end

  -- keyboard: the slot list first when it is open (the sidebar's Esc = back
  -- used to take Esc before it); Enter on this page plays / imports
  local origKey = RI.keypressed
  RI.keypressed = function(self, key, ...)
    if self._coloPlus then
      local okP, used = pcall(function() return require("src.ui.colosseum.plus.PlusLauncher").keypressed(self, key) end)
      if okP and used then return end
    end
    if self.sidebarMode and M.isPage(self) and self.section == "games" and self.gamesView == "game"
       and (key == "return" or key == "kpenter" or key == "space") and not self._rename then
      if self.workState == "working" then return end
      if M.ready(self) then M.play(self) else M.import(self) end
      return
    end
    return origKey(self, key, ...)
  end

  -- pad START / SELECT on this page: play / import (A clicks through the pad cursor)
  local origPad = RI.gamepadpressed
  RI.gamepadpressed = function(self, joystick, button, ...)
    if self.sidebarMode and not self._coloPlus and M.isPage(self) and self.section == "games"
       and self.gamesView == "game" and (button == "start" or button == "back") then
      if self.workState == "working" then return end
      if M.ready(self) then M.play(self) else M.import(self) end
      return
    end
    return origPad(self, joystick, button, ...)
  end

  -- the page's own extra button (the Colosseum page link)
  local origPress = RI.mousepressed
  RI.mousepressed = function(self, x, y, button, ...)
    if not self._coloPlus and button == 1 and M.isPage(self) and self.workState ~= "working"
       and inside(self._l1ColoRect, x, y) then
      if self._sbOpenGame then self:_sbOpenGame(M.BASE) end
      return
    end
    return origPress(self, x, y, button, ...)
  end

  -- THE PAGE
  local origPanel = RI._drawGamePanel
  RI._drawGamePanel = function(self, version, x, y, w, h, paged, ...)
    if version ~= M.ID then
      self._l1ColoRect = nil
      return origPanel(self, version, x, y, w, h, paged, ...)
    end
    return M.drawPage(self, x, y, w, h, paged)
  end

  function M.drawPage(self, x, y, w, h, paged)
    M.sync(self)
    local s, P, g = self._s, PAL(), love.graphics
    self.panelVersion = M.ID
    -- this page draws none of the cartridge controls: none of their rects may stay live
    self.saveImportRect, self.saveExportRect, self.saveFolderRect = nil, nil, nil
    self.touchControlsRect, self.mapEditorRect, self.translateGameRect = nil, nil, nil
    self.coloPlusRect, self.romButtonRect, self.playButtonRect, self._l1ColoRect = nil, nil, nil, nil
    self._coloPlusT = nil
    local st = M.status(self)
    local pad = 16 * s

    -- header: name + pill
    local pillText = st.ready and "PRE-ALPHA" or "DISC REQUIRED"
    local pw = self.pillFont:getWidth(pillText) + 24 * s
    local headName = M.fitName(self.gameNameFont, w - pw - 14 * s) -- cprename1: HEART OF ORRE on a narrow page
    local nameF = self.gameNameFont -- cprename1: a phone page too narrow even for HEART OF ORRE + pill: a smaller font
    if nameF:getWidth(headName) > w - pw - 14 * s and self.stateFont then nameF = self.stateFont end
    g.setFont(nameF); col(P.ink)
    printB(headName, x, y + (self.gameNameFont:getHeight() - nameF:getHeight()) / 2)
    local nameW = nameF:getWidth(headName)
    g.setFont(self.pillFont)
    local ph = self.pillFont:getHeight() + 8 * s
    local px, py = x + nameW + 14 * s, y + (self.gameNameFont:getHeight() - ph) / 2
    col(P.gold, 0.1); g.rectangle("fill", px, py, pw, ph, ph / 2, ph / 2)
    g.setLineWidth(1); col(P.gold, 0.55); g.rectangle("line", px, py, pw, ph, ph / 2, ph / 2)
    col(P.gold); g.printf(pillText, px, py + (ph - self.pillFont:getHeight()) / 2, pw, "center")
    local top = y + math.max(self.gameNameFont:getHeight(), ph) + 14 * s

    -- ABOUT card: the picture, the description, the one button
    local img, quad = M.art(self)
    local logo = M.logo("logo") -- cprename1: the COLOSSEUM / HEART OF ORRE logo first (no "+" badge on it)
    if logo then img, quad = logo, nil end
    local aw, ah = 0, 0
    if img then
      if quad then local _, _, qw, qh = quad:getViewport(); aw, ah = qw, qh else aw, ah = img:getDimensions() end
    end
    local artH = img and math.min(150 * s, w * 0.3) or 0
    local artW = img and artH * aw / ah or 0
    -- a narrow (phone) page: the picture above the text, the text full width
    local stacked = img and (w - 3 * pad - artW) < 300 * s
    if stacked then artH = math.min(170 * s, (w - 2 * pad) * ah / aw); artW = artH * aw / ah end
    local textX = x + pad + ((img and not stacked) and (artW + pad) or 0)
    local textW = math.max(60 * s, x + w - pad - textX)
    local _, lines = self.hintFont:getWrap(M.DESCRIPTION, textW)
    local nLines = math.min(#lines, stacked and 14 or 8)
    local titleF = self.stateFont or self.detailFont
    local btnH = math.max(36 * s, self.saveBtnFont:getHeight() + 18 * s)
    local textH = titleF:getHeight() + 8 * s + nLines * self.hintFont:getHeight() + self.hintFont:getHeight() + 6 * s
    local artTop = stacked and (artH + pad) or 0
    local aboutH = (stacked and (artTop + textH + 14 * s + btnH) or math.max(artH, textH + 14 * s + btnH)) + pad * 2
    roundedCard(x, top, w, aboutH, 14 * s)
    if img then
      g.setColor(1, 1, 1, st.ready and 1 or 0.6)
      local sc = artH / ah
      local ax = stacked and (x + (w - artW) / 2) or (x + pad)
      local ay = stacked and (top + pad) or (top + (aboutH - artH) / 2)
      if quad then g.draw(img, quad, ax, ay, 0, sc, sc)
      else g.draw(img, ax, ay, 0, sc, sc) end
      -- the "+" badge (only on the fallback stadium / box art) -- cprename1
      if not logo then
        g.setFont(self.gameNameFont)
        local bx, by = ax + artW - self.gameNameFont:getWidth("+") - 8 * s, ay + 4 * s
        col(P.bgBot, 0.8); g.print("+", bx + 2 * s, by + 2 * s)
        col(P.gold); g.print("+", bx, by)
      end
    end
    local ty = top + pad + artTop
    g.setFont(titleF); col(P.ink)
    g.print(ellipsize(titleF, M.SUBTITLE, textW), textX, ty)
    ty = ty + titleF:getHeight() + 8 * s
    g.setFont(self.hintFont); col(P.detail)
    for li = 1, nLines do g.print(lines[li], textX, ty + (li - 1) * self.hintFont:getHeight()) end
    col(P.detail, 0.6)
    g.print(ellipsize(self.hintFont, M.SOURCE, textW), textX, ty + nLines * self.hintFont:getHeight() + 6 * s)
    do
      local label, rectName
      if st.ready then label, rectName = "Pokemon Colosseum page", "_l1ColoRect"
      else label, rectName = "Import disc", "romButtonRect" end
      local bw = math.max(150 * s, self.saveBtnFont:getWidth(label) + 40 * s)
      bw = math.min(bw, w - 2 * pad)
      local enabled = st.ready or st.canImport
      self[rectName] = self:_glassyButton(x + w - pad - bw, top + aboutH - pad - btnH, bw, btnH,
        label, self:_fittingFont(label, bw - 16 * s), enabled)
    end
    local bodyTop = top + aboutH + 14 * s

    -- columns, as the game pages do
    local colGap = 18 * s
    local twoCol = w >= (300 * s * 2 + colGap)
    local colW = twoCol and (w - colGap) / 2 or w
    local leftX, rightX = x, twoCol and (x + colW + colGap) or x
    local innerW = colW - 2 * pad
    local labelH = self.labelFont:getHeight()

    -- DISC card: the shared readiness, import progress and errors
    g.setFont(self.stateFont)
    local _, stl = self.stateFont:getWrap(st.title, innerW)
    local detailText = st.detail
    if st.kind == "missing" then
      detailText = detailText .. " " .. (self.android and "Or copy the .iso/.gcm/.ciso into imports/ via USB."
        or "Or drop the .iso/.gcm/.ciso file here.")
    end
    local _, dtl = self.hintFont:getWrap(detailText, innerW)
    local barH = st.kind == "importing" and (math.max(8, 10 * s) + 14 * s) or 0
    local discH = pad + labelH + 10 * s + #stl * self.stateFont:getHeight() + 5 * s + math.max(1, #dtl) * self.hintFont:getHeight() + barH + pad
    roundedCard(leftX, bodyTop, colW, discH, 16 * s)
    local ix, iy = leftX + pad, bodyTop + pad
    g.setFont(self.labelFont); col(P.labelGray)
    printSpaced(self.labelFont, "DISC", ix, iy, 2 * s)
    iy = iy + labelH + 10 * s
    g.setFont(self.stateFont)
    col(st.kind == "error" and P.red or P.ink)
    g.printf(st.title, ix, iy, innerW, "left")
    iy = iy + #stl * self.stateFont:getHeight() + 5 * s
    g.setFont(self.hintFont); col(P.detail)
    g.printf(detailText, ix, iy, innerW, "left")
    iy = iy + math.max(1, #dtl) * self.hintFont:getHeight()
    if st.kind == "importing" then
      local bh = math.max(8, 10 * s)
      local track = iy + 10 * s
      col(P.bgBot, 0.85); g.rectangle("fill", ix, track, innerW, bh, bh / 2, bh / 2)
      local pw2 = innerW * math.max(0, math.min(1, st.progress))
      if pw2 > bh then
        local accent = P.chipPlatinumTop or P.blue
        neonGlow(ix, track, pw2, bh, bh / 2, accent, 0.6)
        col(accent); g.rectangle("fill", ix, track, pw2, bh, bh / 2, bh / 2)
      end
    end

    -- PLAY
    local playH = math.max(50 * s, self.playFont:getHeight() + 30 * s)
    local playY = bodyTop + discH + 12 * s
    if st.canPlay then
      self:_playButton(leftX, playY, colW, playH, M.fitName(self.playFont, colW - 24 * s - self.playFont:getHeight(), "Play "), true, false) -- cprename1
    else
      self.playButtonRect = nil
      local r = 12 * s
      col(P.disabled, 0.3); g.rectangle("fill", leftX, playY, colW, playH, r, r)
      g.setLineWidth(1); col(P.disabledInk, 0.3); g.rectangle("line", leftX, playY, colW, playH, r, r)
      local label = st.kind == "importing" and "Importing the disc..." or "Import your Pokemon Colosseum disc to play"
      local f = self.playFont
      if f:getWidth(label) > colW - 24 * s then f = self.saveBtnFont end
      if f:getWidth(label) > colW - 24 * s then f = self.hintFont end
      g.setFont(f); col(P.disabledInk)
      g.printf(label, leftX + 8 * s, playY + (playH - f:getHeight()) / 2, colW - 16 * s, "center")
    end
    local leftH = discH + 12 * s + playH

    -- COLOSSEUM+ SAVES: the + slots, apart from the vanilla save
    local slots = M.slots()
    local rowH = self.saveBtnFont:getHeight() + self.hintFont:getHeight() + 18 * s
    local note = "Separate from your Pokemon Colosseum save. Play opens these slots: CONTINUE or NEW GAME."
    local _, nl = self.hintFont:getWrap(note, innerW)
    local savesH = pad + labelH + 10 * s + #nl * self.hintFont:getHeight() + 10 * s + math.max(1, #slots) * (rowH + 8 * s) + pad
    local sx, sy = rightX, twoCol and bodyTop or (playY + playH + 12 * s)
    roundedCard(sx, sy, colW, savesH, 16 * s)
    ix, iy = sx + pad, sy + pad
    g.setFont(self.labelFont); col(P.labelGray)
    printSpaced(self.labelFont, "HEART OF ORRE SAVES", ix, iy, 2 * s) -- cprename1
    iy = iy + labelH + 10 * s
    g.setFont(self.hintFont); col(P.warning)
    g.printf(note, ix, iy, innerW, "left")
    iy = iy + #nl * self.hintFont:getHeight() + 10 * s
    for i, sl in ipairs(slots) do
      col(P.white, sl.used and 0.08 or 0.04)
      g.rectangle("fill", ix, iy, innerW, rowH, 10 * s, 10 * s)
      g.setFont(self.saveBtnFont); col(P.ink, sl.used and 1 or 0.6)
      g.print(("SLOT %d"):format(i), ix + 12 * s, iy + 7 * s)
      g.setFont(self.hintFont); col(P.detail, sl.used and 1 or 0.6)
      g.print(ellipsize(self.hintFont, M.slotLine(sl), innerW - 24 * s), ix + 12 * s, iy + 9 * s + self.saveBtnFont:getHeight())
      iy = iy + rowH + 8 * s
    end
    if #slots == 0 then
      g.setFont(self.hintFont); col(P.detail, 0.6)
      g.print("no slots", ix + 12 * s, iy + 7 * s)
    end

    local bodyH
    if twoCol then bodyH = math.max(leftH, savesH) else bodyH = leftH + 12 * s + savesH end
    return (bodyTop - y) + bodyH
  end
end

return M
