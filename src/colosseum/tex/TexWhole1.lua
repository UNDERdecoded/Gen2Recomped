-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ENHANCE WHOLE GAME, IN GAME AND FOR POKEMON XD (texwhole1).
--
-- User request (2026-12-22): "Add the enhance whole game row to the in game graphics menu also set it up for
-- xD gale of darkness as well".
--
-- 1. OPTIONS > GRAPHICS > ENHANCED TEXTURES gets ENHANCE WHOLE GAME next to PREVIEW: ENHANCE THIS ROOM (one
--    "-- texwhole1" line at the end of TexEnhance.optionRows). It opens the launcher's whole-game screen
--    (ui/colosseum/TexEnhanceScreen: the estimate of disk + time BEFORE starting, START with the progress bar +
--    PAUSE + CANCEL, every settings row) drawn over the paused game; the screen opens on START. Closing returns
--    to the menu. When a run finishes: ENHANCED TEXTURES is switched on and the room on screen shows the new
--    textures at once (the preview's swap: TexEnhance.swap), every later room loads them. The row shows the
--    store's state: NONE / PARTIAL n % / DONE, and its size. Pad, keyboard, mouse and touch (GfxOptions's
--    methods are wrapped while the screen is open, nothing else changes).
-- 2. POKEMON XD: the same pipeline over XD's own import cache (the "xd/" cache, its index and its models'
--    materials - TexEnhance reads any index of the Colosseum shape, which XdImport writes). PER GAME, NEVER
--    MIXED: while XD runs (Xd22Settings.activate / deactivate, one "-- texwhole1" line each) the enhancer's
--    settings document is xd_save/xd_tex.lua (seeded once from Colosseum's, as Xd22Settings seeds the graphics
--    one); the store in the cache is xd/enhanced/ (the cache's own prefix); a store in another folder gets an
--    "xd" subfolder (Store.backend wrapped here). The run-time load wrap (TexEnhance.install's TexCache._load)
--    already serves XD's field / battles / menus: they all load through TexCache.
--    XD's OPTIONS > GRAPHICS page (Xd22Options) gets the section ENHANCED TEXTURES: ENHANCED TEXTURES on / off,
--    PREVIEW: ENHANCE THIS ROOM, ENHANCE WHOLE GAME (anchored "-- texwhole1" lines there). The launcher's
--    settings drawer gets ENHANCE TEXTURES (XD) once XD is imported (TexEnhanceScreen.launcherRows).
-- Nothing from the disc in the repo: every output is in the player's save / cache folder or a folder they pick.

local W = {}
W.VERSION = 1

W.GAMES = {
  colosseum = { file = "colosseum_tex.lua", title = "POKEMON COLOSSEUM", sub = nil, cache = "colosseum" },
  xd = { file = "xd_save/xd_tex.lua", title = "POKEMON XD", sub = "xd", cache = "xd" },
}
W.game = "colosseum"
W.stats = { switches = 0, seeded = 0, opened = 0, finished = 0, swapped = 0 }

local function Store() return require("src.colosseum.tex.TexEnhanceStore") end
local function TEloaded() return package.loaded["src.colosseum.tex.TexEnhance"] end
local function fsOf(fs) return fs or (love and love.filesystem) end

-- ---- per-game settings + store --------------------------------------------------------------------------
-- (pure over fs) XD's document starts as a copy of Colosseum's (the player's choices so far), once
function W.seed(fs, from, to)
  fs = fsOf(fs)
  if not (fs and fs.getInfo and fs.read and fs.write) then return false end
  if fs.getInfo(to) or not fs.getInfo(from) then return false end
  local ok, text = pcall(fs.read, from)
  if not (ok and type(text) == "string") then return false end
  pcall(fs.createDirectory, to:match("^(.*)/"))
  local okW = pcall(fs.write, to, text)
  if okW then W.stats.seeded = W.stats.seeded + 1 end
  return okW
end

-- the folder a game's store uses inside a folder the player picked (Colosseum: the folder itself, as before)
function W.gameFolder(folder, game)
  local g = W.GAMES[game or W.game] or W.GAMES.colosseum
  folder = tostring(folder or ""):gsub("[/\\]+$", "")
  if not g.sub or folder == "" then return folder end
  return folder .. "/" .. g.sub
end

-- Store.backend with the per-game folder (wrapped once; Colosseum's result is unchanged)
function W.installStore()
  local S = Store()
  if S._texwhole1 then return end
  S._texwhole1 = true
  local oBackend = S.backend
  S.backend = function(cache, settings)
    settings = settings or S.settings()
    if settings.location == "folder" and settings.folder ~= "" and W.GAMES[W.game] and W.GAMES[W.game].sub then
      return S.folderBackend(W.gameFolder(settings.folder))
    end
    return oBackend(cache, settings)
  end
end

-- switch the enhancer to a game's own settings document + store (idempotent); returns true when it changed
function W.setGame(game, fs)
  game = W.GAMES[game] and game or "colosseum"
  local S = Store()
  W.installStore()
  local file = W.GAMES[game].file
  if W.game == game and S.FILE == file then return false end
  if game ~= "colosseum" then pcall(W.seed, fs, W.GAMES.colosseum.file, file) end
  W.game = game
  S.FILE = file
  S.GAME = game
  -- the document is read again from the game's file (Store keeps one parsed copy)
  local f = fsOf(fs)
  local src = f and f.getInfo and f.getInfo(file) and f.read(file) or nil
  S.setSettings(src and S.deserialize(src) or nil)
  S.forget()
  local TE = TEloaded()
  if TE and TE.forgetLoaded then pcall(TE.forgetLoaded) end
  if TE then TE.preview = nil end
  W.stats.switches = W.stats.switches + 1
  return true
end

function W.title(game) return (W.GAMES[game or W.game] or W.GAMES.colosseum).title end

-- ---- the store's state (the rows' value) -----------------------------------------------------------------
-- a run that finished writes idx.whole = { done = true, scale, method, count, total, seconds, at } (an extra
-- field in the store index - Store keeps unknown fields; a new run with another scale / method replaces it)
local estCache = setmetatable({}, { __mode = "k" })
function W.eligible(index)
  if type(index) ~= "table" or type(index.textures) ~= "table" then return 0 end
  local TE = require("src.colosseum.tex.TexEnhance")
  local eff = TE.effectiveSettings(Store().settings())
  local key = tostring(eff.scale) .. "|" .. tostring(eff.pbr)
  local hit = estCache[index]
  if hit and hit.key == key then return hit.n end
  local list = {}
  for h, r in pairs(index.textures) do list[h] = { w = r.w, h = r.h, f = r.f, hash = h } end
  local e = TE.estimate(list, eff, {})
  estCache[index] = { key = key, n = e.count }
  return e.count
end

-- (pure) the state from a store index + the number of textures a run would make
function W.stateOf(idx, eligible)
  if type(idx) ~= "table" or (idx.count or 0) == 0 then return { state = "none", n = 0, bytes = 0, pct = 0 } end
  local n, bytes = idx.count or 0, idx.bytes or 0
  local wh = idx.whole
  if type(wh) == "table" and wh.done and wh.scale == idx.scale and wh.method == idx.method and n >= (wh.count or 0) then
    return { state = "done", n = n, bytes = bytes, pct = 100, scale = idx.scale }
  end
  local pct = eligible and eligible > 0 and math.floor(100 * n / eligible) or 0
  pct = math.max(1, math.min(99, pct))
  return { state = "partial", n = n, bytes = bytes, pct = pct, scale = idx.scale }
end

function W.sizeText(bytes)
  bytes = bytes or 0
  if bytes >= 1024 ^ 3 then return ("%.2f GB"):format(bytes / 1024 ^ 3) end
  return ("%.0f MB"):format(bytes / 1048576)
end

function W.stateText(st)
  if not st or st.state == "none" then return "NONE" end
  if st.state == "done" then return ("DONE, %s"):format(W.sizeText(st.bytes)) end
  return ("PARTIAL %d %%, %s"):format(st.pct, W.sizeText(st.bytes))
end

-- the cache + index the game on screen uses (a field, else the textures last loaded)
function W.liveSource(field)
  local c, i = field and field.cache, field and field.index
  if not (c and i) then
    local TE = TEloaded()
    local tc = TE and TE.liveTc and TE.liveTc[1]
    if tc then c, i = c or tc.cache, i or tc.index end
  end
  if c and not i then
    local ok, idx = pcall(c.loadLua, c, require("src.colosseum.ColosseumImport").INDEX)
    if ok and type(idx) == "table" then i = idx end
  end
  return c, i
end

function W.currentState(cache, index)
  if not cache then return nil end
  local ok, b = pcall(Store().backend, cache, Store().settings())
  if not ok or not b then return nil end
  local okI, idx = pcall(b.index, b)
  return W.stateOf(okI and idx or nil, W.eligible(index))
end

-- ---- the row value (GfxOptions / Xd22Options) ------------------------------------------------------------
function W.rowText(field)
  local scr = W.active
  if scr and scr.mode == "running" and scr.job then
    local j = scr.job
    if j.state == "scan" then return "READING MODELS" end
    return ("RUNNING %d %%"):format(j.total > 0 and math.floor(100 * j.done / j.total) or 0)
  end
  local c, i = W.liveSource(field)
  local ok, st = pcall(W.currentState, c, i)
  return W.stateText(ok and st or nil)
end

-- ---- a finished run ---------------------------------------------------------------------------------------
-- (TexEnhanceScreen:update calls this when its job ends) mark the store whole, ENHANCED TEXTURES on, and the
-- room on screen shows the new textures at once (in game only)
function W.jobEnded(scr, job, state)
  if state ~= "done" or not job or job.cancelled or job.error then return false end
  local S = Store()
  local b = scr and scr:backend()
  local idx = job.index or (b and b:index())
  if b and type(idx) == "table" then
    idx.whole = { done = true, scale = idx.scale, method = idx.method, count = idx.count or 0, total = job.total,
      seconds = math.floor(job.seconds or 0), at = os.time(), v = W.VERSION }
    pcall(b.saveIndex, b, idx)
  end
  W.stats.finished = W.stats.finished + 1
  if not S.settings().enabled and not S.settings().unsupported then S.set("enabled", true) end
  if scr and scr.live then W.swapLive(b, idx) end
  return true
end

-- the textures the room on screen has loaded are replaced by their enhanced versions (TexEnhance.swap, the
-- preview's mechanism: the Mesh:setTexture wrapper draws the swap); the next room loads them itself
function W.swapLive(backend, idx)
  local TE = TEloaded()
  if not (TE and TE.swap and backend and type(idx) == "table" and TE.wanted) then return 0 end
  local n = 0
  for _, tc in pairs(TE.liveTc or {}) do
    if tc and tc.images and TE.wanted(tc) then
      for hash, orig in pairs(tc.images) do
        local e = idx.entries and idx.entries[hash]
        if orig and e and not TE.swap[orig] and not (TE.maps and TE.maps[orig]) then
          local ok, img = pcall(TE.imageFor, backend, hash, e, tc.quality)
          if ok and img then TE.swap[orig] = img; n = n + 1 end
        end
      end
    end
  end
  W.stats.swapped = W.stats.swapped + n
  return n
end

-- ---- the screen over the game -----------------------------------------------------------------------------
-- opts: field (cache / index), onClose
function W.open(opts)
  opts = opts or {}
  local Scr = require("src.ui.colosseum.TexEnhanceScreen")
  local c, i = W.liveSource(opts.field)
  local scr
  scr = Scr.new({ cache = c, index = i, title = W.title(), focus = "start", onClose = function()
    if W.active == scr then W.active = nil end
    if opts.onClose then pcall(opts.onClose) end
  end })
  scr.live = true
  W.active = scr
  W.stats.opened = W.stats.opened + 1
  W.hookTextInput()
  return scr
end

-- the folder / tool path rows take typed text: the runtime host's text input goes to the open screen
function W.hookTextInput()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  local h = okG and Gfx.host
  if type(h) ~= "table" or h._texwhole1Text then return end
  h._texwhole1Text = true
  local o = h.textinput
  h.textinput = function(self, t, ...)
    local scr = W.active
    if scr and scr.mode == "edit" then return scr:textinput(t) end
    if o then return o(self, t, ...) end
  end
end

-- a pad button for the screen (the face buttons through GamepadMap, as GfxOptions)
function W.padKey(b)
  local act = b
  local ok, GM = pcall(require, "src.core.GamepadMap")
  if ok and GM.mapGamepadButton and (b == "a" or b == "b") then act = GM.mapGamepadButton(b) or b end
  local map = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "return", b = "escape",
    back = "escape", start = "escape", y = "p", x = "p", leftshoulder = "pageup", rightshoulder = "pagedown" }
  return map[act] or map[b]
end

-- the whole-game screen as a layer over a menu object (GfxOptions / Xd22Options instances): their methods
-- are wrapped once per class; while self._whole is set the screen gets the frame, else nothing changes
local function wrapLayer(C, touchStyle)
  if C._texwhole1 then return end
  C._texwhole1 = true
  local function over(name, fn)
    local o = C[name]
    C[name] = function(self, ...)
      local scr = self._whole
      if scr then return fn(self, scr, o, ...) end
      if o then return o(self, ...) end
    end
  end
  over("draw", function(self, scr, o, ...)
    if o then o(self, ...) end
    scr:draw()
  end)
  over("update", function(self, scr, o, dt) pcall(scr.update, scr, dt); return true end)
  over("keypressed", function(self, scr, o, key)
    if key == "pageup" or key == "pagedown" then scr:wheelmoved(0, key == "pageup" and 6 or -6); return true end
    scr:keypressed(key); return true
  end)
  over("gamepadpressed", function(self, scr, o, b)
    local k = W.padKey(b)
    if k == "pageup" or k == "pagedown" then scr:wheelmoved(0, k == "pageup" and 6 or -6); return true end
    if k then scr:keypressed(k) end
    return true
  end)
  over("wheelmoved", function(self, scr, o, x, y) scr:wheelmoved(x, y); return true end)
  over("textinput", function(self, scr, o, t) scr:textinput(t); return true end)
  if touchStyle == "xd" then
    -- Xd22Options: touchpressed(x, y) only - a tap
    over("touchpressed", function(self, scr, o, x, y) scr:mousepressed(x, y, 1); return true end)
  else
    over("touchpressed", function(self, scr, o, id, x, y)
      scr._touch = { id = id, x = x, y = y, y0 = y, moved = false }
      return true
    end)
    over("touchmoved", function(self, scr, o, id, x, y)
      local t = scr._touch
      if t and t.id == id then
        if math.abs(y - t.y0) > 8 then t.moved = true end
        if t.moved then scr.scroll = math.max(0, (scr.scroll or 0) - (y - t.y)) end
        t.x, t.y = x, y
      end
      return true
    end)
    over("touchreleased", function(self, scr, o, id, x, y)
      local t = scr._touch
      scr._touch = nil
      if t and not t.moved then scr:mousepressed(x, y, 1) end
      return true
    end)
  end
end
W.wrapLayer = wrapLayer

function W.openOver(menu, field)
  if menu._whole then return menu._whole end
  menu._whole = W.open({ field = field, onClose = function() menu._whole = nil end })
  return menu._whole
end

-- ---- Colosseum's OPTIONS > GRAPHICS (GfxOptions; the hub XD's GRAPHICS HUB opens too) ---------------------
function W.optionRows(rows, O)
  -- right after PREVIEW: ENHANCE THIS ROOM
  local at = #rows + 1
  for k, r in ipairs(rows) do if r.texId == "preview" then at = k + 1 end end
  table.insert(rows, at, { action = "tex", texId = "whole", label = "ENHANCE WHOLE GAME",
    note = "Every texture of " .. W.title() .. ", on this machine: the estimate (disk + time) first, then START (progress, PAUSE, CANCEL). When done ENHANCED TEXTURES turns on; this room shows them at once." })
  if O and not O._texWholeWrapped then
    O._texWholeWrapped = true
    local oVal, oAct = O.rowValue, O.runAction
    O.rowValue = function(r, doc)
      if r and r.texId == "whole" then
        local G = package.loaded["src.colosseum.render.gfx.Gfx"]
        local f = G and G.options and G.options.field or W._field
        return "<  " .. W.rowText(f) .. "  >"
      end
      return oVal(r, doc)
    end
    O.runAction = function(self, r)
      if r and r.texId == "whole" then
        W._field = self.field
        W.openOver(self, self.field)
        return
      end
      return oAct(self, r)
    end
    wrapLayer(O, "colo")
  end
end

-- ---- XD's OPTIONS > GRAPHICS page (Xd22Options) ------------------------------------------------------------
function W.xdRows(rows)
  rows[#rows + 1] = { kind = "section", label = "ENHANCED TEXTURES" }
  rows[#rows + 1] = { kind = "action", tex = "enabled", id = "texEnabled", label = "ENHANCED TEXTURES",
    note = "XD's textures enhanced on this machine (ENHANCE WHOLE GAME below, or the launcher). Kept apart from Colosseum's. Next room." }
  rows[#rows + 1] = { kind = "action", tex = "preview", id = "texPreview", label = "PREVIEW: ENHANCE THIS ROOM",
    note = "Enhance only this room's textures now, in the background. They replace the originals on screen as they finish. Again = pause / go on." }
  rows[#rows + 1] = { kind = "action", tex = "whole", id = "texWhole", label = "ENHANCE WHOLE GAME",
    note = "Every XD texture: the estimate (disk + time) first, then START with progress, PAUSE and CANCEL. When it finishes ENHANCED TEXTURES turns on." }
  pcall(function() wrapLayer(require("src.xd.Xd22Options"), "xd") end)
  return rows
end

function W.valueText(id, field)
  local TE = require("src.colosseum.tex.TexEnhance")
  if id == "whole" then return W.rowText(field) end
  if id == "preview" then return TE.previewText() or "START" end
  local s = Store().settings()
  local okC, Caps = pcall(require, "src.colosseum.tex.TexCaps")
  if s.unsupported and okC and Caps.unsupportedNow(s.unsupported) then return "OFF (NOT AVAILABLE)" end
  return s.enabled and "ON" or "OFF"
end

function W.xdAction(menu, r)
  local TE = require("src.colosseum.tex.TexEnhance")
  if r.tex == "whole" then
    W._field = menu.f
    W.openOver(menu, menu.f)
  elseif r.tex == "preview" then
    pcall(TE.prewarm)
    local pv = TE.preview
    if pv and pv.job then pv.job:pause(not pv.job.paused)
    else
      local ok, why = TE.startPreview()
      if not ok then menu.note = "Preview: " .. tostring(why) end
    end
  else
    Store().set("enabled", not Store().settings().enabled)
    TE.forgetLoaded()
  end
  return true
end

return W
