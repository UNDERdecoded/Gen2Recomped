-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ENHANCE TEXTURES (texture round 1): the screen that turns the imported
-- Colosseum textures into enhanced ones on this machine (TexEnhance), opened
-- from the launcher's settings drawer once Colosseum is imported (one "-- tex"
-- row line + one "-- tex" action line in RomImporter; the launcher's input /
-- draw methods are wrapped while the screen is open, no other edit).
--
-- Rows: ENHANCED TEXTURES on / off, SCALE 2x / 4x, QUALITY BUILT-IN /
-- EXTERNAL (greyed without a tool), EXTERNAL MODEL, DE-LIGHT, PBR MAPS,
-- DETAIL MAP, STORAGE (the cache / another folder, with the path and the
-- size), TOOL PATH, DOWNLOAD REAL-ESRGAN (explicit confirm: size, source,
-- licence), REMOVE TOOL, the estimate (disk + time) BEFORE starting, START
-- (progress bar + CANCEL), REMOVE ENHANCED TEXTURES.
-- Keys: up / down choose, left / right / Enter change, Esc back. Mouse / touch:
-- tap a row (left half = previous value). Paths: Enter edits, typing, Enter
-- keeps, Esc drops; ctrl+V pastes.

local Store = require("src.colosseum.tex.TexEnhanceStore")

local Scr = {}
Scr.__index = Scr

local function TE() return require("src.colosseum.tex.TexEnhance") end
local function Disk() return require("src.colosseum.tex.TexEnhanceDisk") end
local function Ext() return require("src.colosseum.tex.TexEnhanceExternal") end

-- opts: cache, index (or loaded lazily from the cache), onClose, log
function Scr.new(opts)
  opts = opts or {}
  local self = setmetatable({ cache = opts.cache, index = opts.index, onClose = opts.onClose, log = opts.log or print,
    sel = 1, scroll = 0, fonts = {}, mode = "main", note = nil }, Scr)
  self.title = opts.title -- texwhole1: the game's name in the title (XD / in game)
  pcall(function() TE().prewarm() end) -- texture round 3: the network builds while the player reads the screen
  self:refresh()
  if opts.focus then for i, r in ipairs(self.rows or {}) do if r.id == opts.focus then self.sel = i; self.wantVisible = true end end end -- texwhole1: in game the screen opens on START
  return self
end

function Scr:loadIndex()
  if self.index then return self.index end
  if not self.cache then
    local ok, Cache = pcall(require, "src.colosseum.ColosseumCache")
    if ok then self.cache = Cache.open("colosseum") end
  end
  if self.cache then
    local okI, Import = pcall(require, "src.colosseum.ColosseumImport")
    local path = okI and Import.INDEX or "data/generated/colosseum_index.lua"
    self.index = self.cache:loadLua(path)
  end
  return self.index
end

function Scr:backend() return Store.backend(self.cache, Store.settings()) end

-- recompute status + estimate (cheap: the index's texture list)
function Scr:refresh()
  local s = Store.settings()
  self.exe = Ext().exe(s)
  self.models = Ext().models(self.exe)
  local idx = self:loadIndex()
  local b = self:backend()
  Store.forget()
  self.current = b and b:index() or nil
  -- texture round 2: a store an older version wrote is not used, but REMOVE still frees it
  self.old = nil
  if b and not self.current then
    local okR, raw = pcall(b.rawIndex, b)
    if okR and raw then self.old = raw end
  end
  self.estimate = self:currentEstimate()
  if idx and idx.textures then
    -- texture round 2: the same run on other GPU classes (approximate) and the free space
    local okC, ce = pcall(TE().classEstimate, self.texList, TE().effectiveSettings(s))
    self.classes = okC and ce or nil
  end
  self.space = nil
  if self.estimate and b then
    local okF, fits, free = pcall(Disk().fits, b:realDir(""), self.estimate.bytes)
    if okF then self.space = { fits = fits, free = free, need = self.estimate.bytes } end
  end
  self.toolBytes = Ext().toolBytes()
  self.where = b and b:realDir("enhanced/") or "?"
  self:rebuild()
end

local function onOff(v) return v and "ON" or "OFF" end

-- texture round 3: THE estimate. Every size / time the screen shows (the
-- ESTIMATE row, the START confirm, the low-space prompt, FREE THERE's check)
-- comes from this one call, made from the settings a run would really use
-- (TexEnhance.effectiveSettings: the budget caps the scale) and the current
-- calibration constants - round 2's low-space prompt showed a figure from
-- before the recalibration.
function Scr:currentEstimate()
  local idx = self:loadIndex()
  if not (idx and idx.textures) then return nil end
  if not self.texList then
    local list = {}
    for h, r in pairs(idx.textures) do list[h] = { w = r.w, h = r.h, f = r.f, hash = h } end
    self.texList = list
  end
  local eff = TE().effectiveSettings(Store.settings())
  local e = TE().estimate(self.texList, eff, { hasTool = self.exe ~= nil })
  e.settings = eff
  return e
end

function Scr:rebuild()
  local s = Store.settings()
  local rows = {}
  local function add(r) rows[#rows + 1] = r end
  add({ section = "ENHANCED TEXTURES" })
  -- texture round 6: a device the enhancer's self-test failed on says so (TexCaps); START tests again
  local Caps = require("src.colosseum.tex.TexCaps")
  local un = Caps.unsupportedNow(s.unsupported)
  if un then
    add({ info = true, label = "NOT AVAILABLE ON THIS DEVICE", value = un })
  else
    local okC, whyC = Caps.check()
    if not okC then add({ info = true, label = "NOT AVAILABLE ON THIS DEVICE", value = tostring(whyC) }) end
  end
  add({ id = "enabled", label = "ENHANCED TEXTURES", value = un and "OFF (NOT AVAILABLE)" or onOff(s.enabled),
    note = un and ("This device's test of the enhancer failed (" .. un .. "); the original textures are used. START tests again.")
      or "Use the enhanced textures in game (every graphics preset; TEXTURE SIZE HALF shows them at half size). Applies at the next room." })
  add({ id = "scale", label = "SCALE", value = s.scale .. "x", note = "2x: 4 times the pixels. 4x: 16 times (sides capped at 2048)." })
  local extOk = self.exe ~= nil
  add({ id = "quality", label = "QUALITY", value = ({ external = "EXTERNAL", auto = "AUTO" })[s.quality] or "BUILT-IN",
    note = extOk and ("BUILT-IN: the Real-ESRGAN compact network as shaders, no tool needed. EXTERNAL: the Real-ESRGAN tool for everything. "
      .. "AUTO: the tool (" .. TE().AUTO_MODEL .. ") for stone / brick / paving, where it keeps the grain; the built-in network for the rest. "
      .. "With TEXTURE-AWARE on, AUTO runs the built-in network everywhere (the tool gave the same result there, slower).")
      or "BUILT-IN runs here with no tool. EXTERNAL and AUTO need the Real-ESRGAN tool (download it below or type its path).",
    grey = not extOk and s.quality == "builtin" }) -- AUTO without a tool runs the built-in network everywhere
  -- texture round 4: x4plus-anime stays selectable but carries a warning (it invents strokes on panels / signs / text)
  local warn = Store.MODEL_WARN and Store.MODEL_WARN[s.model]
  add({ id = "model", label = "EXTERNAL MODEL", value = tostring(s.model):upper() .. (warn and "  (!)" or ""), grey = not extOk,
    note = warn and ("WARNING: " .. warn .. " TEXTURE-AWARE's safety check falls back where it deviates.")
      or "realesr-animevideov3 = the built-in network; realesrgan-x4plus (photo-like detail, slow). x4plus-anime is not recommended (invents strokes on panels and text)." })
  add({ id = "edge", label = "TEXTURE-AWARE", value = onOff(s.edge ~= false),
    note = "ON: crisp panels, signs, text, icons and palette textures by an edge scaler, the network only for organic detail (stone, sand, cloth, skin), "
      .. "and a safety check that downsizes every result and falls back where it deviates from the original. OFF: round-3 output." })
  -- texture round 5
  add({ id = "crisp", label = "CRISP EDGES", value = onOff(s.crisp ~= false), grey = s.edge == false,
    note = "With TEXTURE-AWARE: square corners, straight seams and 1-texel lines on panels, keys, signs and screen text, and a sharpen "
      .. "that can only move toward the original's own colours. OFF: round-4 output (softer)." })
  add({ id = "grain", label = "ORGANIC GRAIN", value = onOff(s.grain ~= false), grey = s.edge == false or s.crisp == false,
    note = "Noisy surfaces (sand, stone, the Poke Ball banner): the network sees them denoised, then the original's own grain is put back "
      .. "(no worm-like strokes; the downsized result still equals the original). Not on characters." })
  add({ id = "delight", label = "DE-LIGHT", value = onOff(s.delight), note = "Take part of the baked shading out of the texture (an approximation)." })
  add({ id = "pbr", label = "PBR MAPS", value = onOff(s.pbr), note = "Bake normal / height / roughness / AO maps (read by NEXT-GEN MODE)." })
  add({ id = "detail", label = "DETAIL MAP", value = onOff(s.detail), note = "A small tileable surface-detail normal map (made here, not from the disc)." })
  local bn = TE().budgetName(s)
  add({ id = "budget", label = "WORK BUDGET", value = (s.budget or "auto"):upper() .. (s.budget == "auto" and (" (" .. bn:upper() .. ")") or ""),
    note = "FULL: large tiles, any scale. LIGHT (phones): small tiles, 2x only, short steps so the device stays responsive; PAUSE while it runs. AUTO = LIGHT on phones." })
  add({ section = "STORAGE" })
  add({ id = "location", label = "STORE IN", value = s.location == "folder" and "OTHER FOLDER" or "THE GAME CACHE",
    note = "The game cache is where the import lives. OTHER FOLDER: any folder this program may write (desktop)." })
  if s.location == "folder" then
    add({ id = "folder", label = "FOLDER", value = s.folder ~= "" and s.folder or "(ENTER TO TYPE)", edit = true,
      note = "An absolute path, e.g. D:/ColosseumTextures. Enter to edit, ctrl+V pastes." })
  end
  add({ info = true, label = "LOCATION", value = tostring(self.where) })
  if self.space and self.space.free then
    add({ info = true, label = "FREE THERE", value = Disk().text(self.space.free) .. (self.space.fits and "" or "  - LOW: START WILL OFFER ANOTHER DRIVE") })
  end
  local cur = self.current
  add({ info = true, label = "ON DISK NOW", value = cur and ("%d TEXTURES AT %dx, %s (%s)"):format(cur.count or 0, cur.scale or 2,
    Store.mb(cur.bytes), tostring(cur.method):upper()) or "NONE" })
  -- texture round 6: entries an older version made the wrong size (black on phones) are not used; START redoes them
  local bad = cur and require("src.colosseum.tex.TexCaps").badEntries(cur) or 0
  if bad > 0 then add({ info = true, label = "MADE WRONG BY AN OLDER VERSION", value = ("%d - NOT USED, START REDOES THEM"):format(bad) }) end
  add({ section = "EXTERNAL TOOL" })
  add({ id = "toolPath", label = "TOOL PATH", value = s.toolPath ~= "" and s.toolPath or (self.exe and "(THE DOWNLOADED COPY)" or "(ENTER TO TYPE)"),
    edit = true, note = "The realesrgan-ncnn-vulkan executable you installed yourself (its models/ folder next to it)." })
  local tool, why = Ext().toolFor()
  local osn = love.system.getOS()
  if osn ~= "Android" and osn ~= "iOS" then
    if tool then
      add({ id = "download", label = "DOWNLOAD REAL-ESRGAN (45 MB, BSD-3-Clause, from github.com/xinntao/Real-ESRGAN)", value = "ASK",
        note = "Downloads only after you confirm. Checked against a pinned SHA-256 before anything is unpacked or run." })
    else
      add({ info = true, label = "DOWNLOAD REAL-ESRGAN", value = tostring(why):upper() })
    end
    add({ id = "removeTool", label = "REMOVE TOOL", value = Store.mb(self.toolBytes), grey = (self.toolBytes or 0) == 0 })
  end
  add({ section = "RUN" })
  local e = self.estimate
  if e then
    add({ info = true, label = "ESTIMATE", value = ("%d TEXTURES, ABOUT %s, ABOUT %s"):format(e.count, Store.mb(e.bytes), Scr.duration(e.seconds)) })
  end
  if self.classes then
    local t = {}
    for _, c in ipairs(self.classes) do
      local short = ({ desktop = "DESKTOP", phone_high = "PHONE HI", phone_mid = "MID", phone_low = "LOW" })[c.id] or c.id
      t[#t + 1] = short .. " " .. Scr.duration(c.seconds)
    end
    add({ info = true, label = "TIME BY GPU (APPROX.)", value = table.concat(t, " / ") })
  end
  add({ id = "start", label = "START ENHANCING", value = "START", note = "Shows the estimate and asks first. Esc cancels; what is done is kept." })
  local old = self.old
  add({ id = "remove", label = "REMOVE ENHANCED TEXTURES", value = cur and Store.mb(cur.bytes)
    or (old and ("OLD VERSION " .. tostring(old.version) .. ", " .. Store.mb(old.bytes))) or "NONE", grey = not cur and not old })
  self.rows = rows
  if not rows[self.sel] or rows[self.sel].section or rows[self.sel].info then self:move(1) end
end

function Scr.duration(s)
  s = math.max(0, math.floor((s or 0) + 0.5))
  if s < 90 then return s .. " S" end
  if s < 5400 then return math.floor(s / 60 + 0.5) .. " MIN" end
  return ("%.1f H"):format(s / 3600)
end

function Scr:move(d)
  local n = #self.rows
  local i = self.sel
  for _ = 1, n do
    i = (i - 1 + d) % n + 1
    local r = self.rows[i]
    if r and not r.section and not r.info then self.sel = i; self.wantVisible = true; return end -- texwhole1: the chosen row is scrolled into view (pad / keyboard)
  end
end

local function cycle(list, v, d)
  local ix = 1
  for i, x in ipairs(list) do if x == v then ix = i end end
  return list[(ix - 1 + d) % #list + 1]
end

function Scr:change(d)
  local r = self.rows[self.sel]
  if not r or r.grey and r.id ~= "quality" then return end
  local s = Store.settings()
  local id = r.id
  if id == "enabled" then Store.set("enabled", not s.enabled); pcall(function() TE().forgetLoaded() end)
  elseif id == "scale" then Store.set("scale", s.scale == 4 and 2 or 4)
  elseif id == "quality" then
    if s.quality == "builtin" and not self.exe then self.note = "No external tool yet: download it or type its path." return end
    Store.set("quality", cycle({ "builtin", "external", "auto" }, s.quality, d))
  elseif id == "model" then
    local list = #self.models > 0 and self.models or Store.MODELS
    Store.set("model", cycle(list, s.model, d))
  elseif id == "delight" or id == "pbr" or id == "detail" then Store.set(id, not s[id])
  elseif id == "edge" then Store.set("edge", s.edge == false) -- texture round 4
  elseif id == "crisp" or id == "grain" then Store.set(id, s[id] == false) -- texture round 5
  elseif id == "budget" then Store.set("budget", cycle({ "auto", "full", "light" }, s.budget or "auto", d))
  elseif id == "location" then Store.set("location", s.location == "folder" and "cache" or "folder"); TE().forgetLoaded()
  elseif id == "folder" or id == "toolPath" then
    self.mode, self.editId, self.editText = "edit", id, s[id] or ""
    pcall(love.keyboard.setTextInput, true)
  elseif id == "download" then self.mode = "confirmDownload"
  elseif id == "removeTool" then if (self.toolBytes or 0) > 0 then self.mode = "confirmRemoveTool" end
  elseif id == "start" then
    self:refresh()
    -- texture round 2: the cache's drive is low on space: offer the drive with the most room first
    if self.space and not self.space.fits and s.location ~= "folder" then
      self.altDrive = nil
      for _, dv in ipairs(Disk().drives()) do
        if not self.where or not tostring(self.where):upper():find("^" .. dv.root:upper()) then
          if dv.free - (self.space.need or 0) >= Disk().MARGIN then self.altDrive = dv; break end
        end
      end
      self.mode = "confirmSpace"
      return
    else
      self.mode = "confirmStart"
    end
  elseif id == "remove" then if self.current or self.old then self.mode = "confirmRemove" end
  end
  self:refresh()
end

-- ---- actions -------------------------------------------------------------------------------------
function Scr:startJob()
  local s = Store.settings()
  local idx = self:loadIndex()
  if not idx then self.note = "The Colosseum import was not found."; return end
  local ext
  if s.quality == "external" or (s.quality == "auto" and self.exe) then
    if not self.exe then self.note = "No external tool."; return end
    local b = self:backend()
    ext = Ext().newRunner({ exe = self.exe, tmpDir = b:realDir("enhanced/ext_tmp"), log = self.log })
  end
  self.job = TE().newJob({ cache = self.cache, index = idx, backend = self:backend(), settings = s, external = ext, log = self.log })
  self.mode = "running"
  self.jobStart = love.timer.getTime()
end

function Scr:startDownload()
  local tool, why = Ext().toolFor()
  if not tool then self.note = why; self.mode = "main"; return end
  self.dl = Ext().newDownload({ tool = tool, log = self.log })
  self.dl:start()
  self.mode = "downloading"
end

function Scr:update(dt)
  if self.mode == "running" and self.job then
    local st = self.job:step(0.04)
    if st ~= "scan" and st ~= "enhance" then
      self.note = ("%s: %d done, %d kept as they were, %d failed, %s in %s."):format(st:upper(), self.job.done - self.job.skipped - self.job.failed,
        self.job.skipped, self.job.failed, Store.mb(self.job.bytes), Scr.duration(love.timer.getTime() - self.jobStart))
      if self.job.error then self.note = self.note .. " " .. self.job.error end
      self.mode = "main"
      self.lastJob = self.job
      pcall(function() require("src.colosseum.tex.TexWhole1").jobEnded(self, self.job, st) end) -- texwhole1: a finished run marks the store whole, ENHANCED TEXTURES on, the room on screen swapped
      self.job = nil
      self:refresh()
    end
  elseif self.mode == "downloading" and self.dl then
    local st = self.dl:update()
    if st ~= "downloading" then
      if st == "installed" then
        self.note = "Real-ESRGAN downloaded, checked (SHA-256 matches) and unpacked."
        local s = Store.settings()
        if s.toolPath == "" then Store.set("quality", "external") end
      elseif st == "refused" then self.note = "REFUSED: " .. tostring(self.dl.error)
      elseif st == "cancelled" then self.note = "Download paused at " .. Store.mb(self.dl.bytes) .. " - DOWNLOAD again resumes it."
      else self.note = "Download failed: " .. tostring(self.dl.error) .. " - DOWNLOAD again retries / resumes." end
      self.mode = "main"
      self.lastDl = self.dl
      self.dl = nil
      self:refresh()
    end
  end
end

function Scr:togglePause()
  if self.mode == "running" and self.job then self.job:pause(not self.job.paused) end
end

function Scr:cancel()
  if self.mode == "running" and self.job then self.job:cancel()
  elseif self.mode == "downloading" and self.dl then self.dl:cancel() end
end

function Scr:close()
  if self.mode == "running" or self.mode == "downloading" then self:cancel(); return end
  pcall(love.keyboard.setTextInput, false)
  if self.onClose then self.onClose() end
end

function Scr:confirm(yes)
  local m = self.mode
  self.mode = "main"
  if not yes then return end
  if m == "confirmSpace" then
    -- YES: store on the other drive (a folder there), then the usual confirm
    if self.altDrive then
      Store.set("location", "folder")
      Store.set("folder", self.altDrive.root .. "/RetroRecomped/ColosseumTextures")
      TE().forgetLoaded()
      self:refresh()
      self.mode = "confirmStart"
    else
      Store.set("location", "folder")
      self:rebuild()
      self.mode, self.editId, self.editText = "edit", "folder", ""
      pcall(love.keyboard.setTextInput, true)
    end
    return
  end
  if m == "confirmStart" then self:startJob()
  elseif m == "confirmRemove" then
    local n, files = self:backend():removeAll()
    TE().forgetLoaded()
    self.note = ("%d enhanced textures removed (%d files, including any left over by an older version or an interrupted run)."):format(n, files or 0)
    self:refresh()
  elseif m == "confirmDownload" then self:startDownload()
  elseif m == "confirmRemoveTool" then
    Ext().removeTool()
    local s = Store.settings()
    if s.quality == "external" and not Ext().exe(s) then Store.set("quality", "builtin") end
    self.note = "The tool was removed."
    self:refresh()
  end
end

-- ---- input ---------------------------------------------------------------------------------------
function Scr:keypressed(key)
  if self.mode == "edit" then
    if key == "return" or key == "kpenter" then
      Store.set(self.editId, self.editText)
      self.mode = "main"
      pcall(love.keyboard.setTextInput, false)
      TE().forgetLoaded()
      self:refresh()
    elseif key == "escape" then self.mode = "main"; pcall(love.keyboard.setTextInput, false)
    elseif key == "backspace" then self.editText = self.editText:sub(1, -2)
    elseif key == "v" and (love.keyboard.isDown("lctrl") or love.keyboard.isDown("rctrl")) then
      self.editText = self.editText .. (love.system.getClipboardText() or ""):gsub("[\r\n]", "")
    end
    return
  end
  if self.mode:match("^confirm") then
    if key == "return" or key == "y" then self:confirm(true)
    elseif key == "escape" or key == "n" or key == "backspace" then self:confirm(false)
    elseif key == "l" and self.mode == "confirmDownload" then pcall(love.system.openURL, Ext().LICENCE_URL)
    elseif key == "a" and self.mode == "confirmSpace" then self.mode = "confirmStart" end
    return
  end
  if self.mode == "running" or self.mode == "downloading" then
    if key == "escape" or key == "c" then self:cancel()
    elseif key == "p" or key == "space" then self:togglePause() end
    return
  end
  if key == "escape" or key == "backspace" then return self:close() end
  if key == "up" or key == "w" then return self:move(-1) end
  if key == "down" or key == "s" then return self:move(1) end
  if key == "left" or key == "a" then return self:change(-1) end
  if key == "right" or key == "d" or key == "return" or key == "space" then return self:change(1) end
end

function Scr:textinput(t)
  if self.mode == "edit" and #self.editText < 900 then self.editText = self.editText .. t end
end

function Scr:gamepadpressed(j, b)
  if type(j) == "string" then b = j end
  local map = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "return", b = "escape" }
  if map[b] then self:keypressed(map[b]) end
end

local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

function Scr:mousepressed(x, y, button)
  if button and button ~= 1 then return end
  if self.mode:match("^confirm") then
    if inside(self.yesRect, x, y) then return self:confirm(true) end
    if inside(self.noRect, x, y) then return self:confirm(false) end
    if inside(self.linkRect, x, y) then pcall(love.system.openURL, Ext().LICENCE_URL) end
    if inside(self.anywayRect, x, y) then self.mode = "confirmStart" end
    return
  end
  if self.mode == "running" or self.mode == "downloading" then
    if inside(self.cancelRect, x, y) then self:cancel() end
    if inside(self.pauseRect, x, y) then self:togglePause() end
    return
  end
  if self.mode == "edit" then return end
  if inside(self.closeRect, x, y) then return self:close() end
  for i, q in pairs(self.rects or {}) do
    if inside(q, x, y) then
      self.sel = i
      return self:change(x < q.x + q.w / 2 and -1 or 1)
    end
  end
end

function Scr:wheelmoved(_, dy) self.scroll = math.max(0, self.scroll - dy * 40) end

-- texwhole1: the selected row inside the list's view (a pad / keyboard reaches START and REMOVE on any screen)
function Scr:keepVisible(top, bottom, rowH, secH)
  self.wantVisible = false
  local y, sy, sh = 0, nil, nil
  for i, r in ipairs(self.rows or {}) do
    local hh = r.section and secH or rowH
    if i == self.sel then sy, sh = y, hh end
    y = y + hh
  end
  if not sy then return end
  local view = bottom - top
  if sy < self.scroll then self.scroll = math.max(0, sy - secH) end
  if sy + sh > self.scroll + view then self.scroll = sy + sh - view + 4 end
end

-- ---- drawing -------------------------------------------------------------------------------------
function Scr:font(size)
  size = math.max(9, math.floor(size + 0.5))
  local f = self.fonts[size]
  if not f then f = love.graphics.newFont(size); self.fonts[size] = f end
  return f
end

local function bar(g, x, y, w, h, f)
  g.setColor(0.2, 0.22, 0.28, 1); g.rectangle("fill", x, y, w, h, 4, 4)
  g.setColor(0.95, 0.75, 0.3, 1); g.rectangle("fill", x, y, w * math.max(0, math.min(1, f or 0)), h, 4, 4)
end

function Scr:draw()
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = math.max(0.7, math.min(W, H) / 720)
  local pw = math.min(W - 20, math.floor(860 * s))
  local px = math.floor((W - pw) / 2)
  g.push("all")
  g.origin(); g.setShader(); g.setCanvas()
  g.setColor(0, 0, 0, 0.8); g.rectangle("fill", 0, 0, W, H)
  g.setColor(0.09, 0.1, 0.14, 0.97); g.rectangle("fill", px, 8, pw, H - 16, 8, 8)
  local big, mid, small = self:font(20 * s), self:font(14 * s), self:font(11 * s)
  g.setFont(big); g.setColor(1, 0.82, 0.35, 1)
  g.print(self.title and ("ENHANCE TEXTURES - " .. self.title) or "ENHANCE TEXTURES", px + 16 * s, 18 * s) -- texwhole1: the game's name
  self.closeRect = { x = px + pw - 110 * s, y = 14 * s, w = 96 * s, h = 30 * s }
  g.setColor(0.25, 0.27, 0.34, 1); g.rectangle("fill", self.closeRect.x, self.closeRect.y, self.closeRect.w, self.closeRect.h, 6, 6)
  g.setFont(mid); g.setColor(1, 1, 1, 1); g.printf("BACK", self.closeRect.x, self.closeRect.y + (self.closeRect.h - mid:getHeight()) / 2, self.closeRect.w, "center")
  local top, bottom = 56 * s, H - 110 * s
  local y = top - self.scroll
  local rowH, secH = 30 * s, 28 * s
  if self.wantVisible then self:keepVisible(top, bottom, rowH, secH) end -- texwhole1
  y = top - self.scroll
  self.rects = {}
  g.setScissor(px, top, pw, bottom - top)
  for i, r in ipairs(self.rows or {}) do
    local hh = r.section and secH or rowH
    if y + hh > top and y < bottom then
      if r.section then
        g.setFont(small); g.setColor(0.6, 0.75, 1, 1); g.print(r.section, px + 16 * s, y + hh - small:getHeight() - 3 * s)
      else
        if i == self.sel and self.mode == "main" then g.setColor(0.25, 0.3, 0.45, 1); g.rectangle("fill", px + 8 * s, y + 1, pw - 16 * s, hh - 2, 5, 5) end
        local a = (r.grey or r.info) and 0.55 or 1
        g.setFont(mid); g.setColor(1, 1, 1, a)
        local val = r.value or ""
        if self.mode == "edit" and r.id == self.editId then val = self.editText .. ((love.timer.getTime() % 1 < 0.5) and "_" or " ") end
        -- a long value (a path) keeps its end: "...tail"
        local maxW = pw * 0.6
        if mid:getWidth(val) + 8 > maxW then
          local guard = 0
          while #val > 4 and mid:getWidth("..." .. val) + 8 > maxW and guard < 2000 do val = val:sub(2); guard = guard + 1 end
          val = "..." .. val
        end
        local vw = math.min(mid:getWidth(val) + 8, maxW)
        g.printf(r.label, px + 20 * s, y + (hh - mid:getHeight()) / 2, pw - 40 * s - vw, "left")
        g.setColor(r.info and 0.8 or 1, r.info and 0.85 or 0.85, r.info and 0.9 or 0.4, a)
        g.printf(val, px + pw - 20 * s - vw, y + (hh - mid:getHeight()) / 2, vw, "right")
        if not r.info then self.rects[i] = { x = px, y = y, w = pw, h = hh } end
      end
    end
    y = y + hh
  end
  g.setScissor()
  self.contentH = y + self.scroll - top
  self.scroll = math.max(0, math.min(self.scroll, math.max(0, self.contentH - (bottom - top))))
  -- the selected row's note / the last result / the licence line
  g.setFont(small); g.setColor(0.85, 0.87, 0.92, 1)
  local r = self.rows and self.rows[self.sel]
  local text = self.note or (r and r.note) or ""
  g.printf(text, px + 16 * s, bottom + 8 * s, pw - 32 * s, "left")
  g.setColor(0.6, 0.62, 0.7, 1)
  g.printf("Built-in network: realesr-animevideov3, Real-ESRGAN, BSD-3-Clause, Copyright (c) 2021 Xintao Wang. Enhanced textures are made from your own disc and stay on this device.",
    px + 16 * s, H - 52 * s, pw - 32 * s, "left")
  -- modal parts
  if self.mode == "running" or self.mode == "downloading" then self:drawProgress(g, W, H, s, mid, small) end
  if self.mode:match("^confirm") then self:drawConfirm(g, W, H, s, big, mid, small) end
  g.pop()
end

function Scr:drawProgress(g, W, H, s, mid, small)
  local w, h = math.min(W - 40, 640 * s), 170 * s
  local x, y = (W - w) / 2, (H - h) / 2
  g.setColor(0.05, 0.06, 0.09, 0.97); g.rectangle("fill", x, y, w, h, 8, 8)
  g.setFont(mid); g.setColor(1, 1, 1, 1)
  local f, line = 0, ""
  if self.mode == "running" and self.job then
    local j = self.job
    f = j.total > 0 and j.done / j.total or 0
    local el = love.timer.getTime() - (self.jobStart or 0)
    local eta = (j.state == "enhance" and f > 0.02) and Scr.duration(el / f - el) or "..."
    line = (j.state == "scan" and "READING THE MODELS' MATERIALS %d / %d" or "ENHANCING %d / %d"):format(j.done, j.total)
      .. ("   %s WRITTEN   %s LEFT"):format(Store.mb(j.bytes), eta)
    if j.cancelled then line = "CANCELLING..." elseif j.paused then line = "PAUSED - " .. line end
    if j.preparing and not j.cancelled then line = "PREPARING THE NETWORK (A FEW SECONDS)..." end
  elseif self.dl then
    local size = self.dl.tool and self.dl.tool.size or 0
    f = size > 0 and self.dl.bytes / size or 0
    line = ("DOWNLOADING REAL-ESRGAN %s / %s"):format(Store.mb(self.dl.bytes), Store.mb(size))
    if (self.dl.retries or 0) > 0 then line = line .. ("  (RETRIES %d)"):format(self.dl.retries) end
  end
  g.printf(line, x + 16 * s, y + 20 * s, w - 32 * s, "left")
  bar(g, x + 16 * s, y + 60 * s, w - 32 * s, 22 * s, f)
  self.cancelRect = { x = x + w / 2 + 10 * s, y = y + h - 50 * s, w = 140 * s, h = 34 * s }
  g.setColor(0.5, 0.2, 0.2, 1); g.rectangle("fill", self.cancelRect.x, self.cancelRect.y, self.cancelRect.w, self.cancelRect.h, 6, 6)
  g.setColor(1, 1, 1, 1); g.printf("CANCEL", self.cancelRect.x, self.cancelRect.y + (self.cancelRect.h - mid:getHeight()) / 2, self.cancelRect.w, "center")
  if self.mode == "running" and self.job then
    self.pauseRect = { x = x + w / 2 - 150 * s, y = y + h - 50 * s, w = 140 * s, h = 34 * s }
    g.setColor(0.25, 0.3, 0.45, 1); g.rectangle("fill", self.pauseRect.x, self.pauseRect.y, self.pauseRect.w, self.pauseRect.h, 6, 6)
    g.setColor(1, 1, 1, 1); g.printf(self.job.paused and "GO ON (P)" or "PAUSE (P)", self.pauseRect.x, self.pauseRect.y + (self.pauseRect.h - mid:getHeight()) / 2, self.pauseRect.w, "center")
  else self.pauseRect = nil end
end

function Scr:confirmText()
  local m = self.mode
  if m == "confirmStart" then
    local e = self:currentEstimate() or {}
    local st = e.settings or Store.settings()
    local b = self:backend()
    local cur = self.current
    local t = {
      ("Enhance %d textures at %dx with %s."):format(e.count or 0, st.scale, st.quality == "external" and ("the external tool (" .. st.model .. ")")
        or (st.quality == "auto" and (self.exe and ("AUTO: the external tool (" .. TE().AUTO_MODEL .. ") for stone / brick, the built-in network for the rest") or "the built-in network (AUTO: no tool)"))
        or "the built-in network"),
      ("About %s on disk and about %s (measured on an RTX 3060; slower GPUs take longer)."):format(Store.mb(e.bytes), Scr.duration(e.seconds)),
      "Written to: " .. tostring(b:realDir("enhanced/")),
    }
    if cur and (cur.scale ~= st.scale or cur.method ~= TE().methodOf(st)) then
      t[#t + 1] = ("This replaces the %d textures already enhanced (%s)."):format(cur.count or 0, Store.mb(cur.bytes))
    end
    return t
  elseif m == "confirmSpace" then
    local sp = self.space or {}
    local e = self:currentEstimate()
    if e then sp.need = e.bytes end
    local t = { ("The drive holding the game cache has %s free. Enhancing needs about %s and would leave less than %s."):format(
      Disk().text(sp.free), Store.mb(sp.need), Disk().text(Disk().MARGIN)), "" }
    if self.altDrive then
      t[#t + 1] = ("Store the enhanced textures on %s instead (%s free), in %s/RetroRecomped/ColosseumTextures? You can change the folder later (STORE IN)."):format(
        self.altDrive.root, Disk().text(self.altDrive.free), self.altDrive.root)
    else
      t[#t + 1] = "No other drive with enough room was found. Type a folder on another drive (OTHER FOLDER)?"
    end
    t[#t + 1] = "START ANYWAY (A) keeps the game cache."
    return t
  elseif m == "confirmRemove" then
    local c = self.current or self.old
    return { ("Remove the %d enhanced textures (%s)%s? The originals stay; you can enhance again later. Files an interrupted run left outside the list are removed too."):format(
      c and c.count or 0, Store.mb(c and c.bytes), self.current and "" or " made by an older version") }
  elseif m == "confirmRemoveTool" then
    return { "Remove the downloaded Real-ESRGAN tool (" .. Store.mb(self.toolBytes) .. ")?" }
  elseif m == "confirmDownload" then
    local tool = Ext().toolFor()
    local t = { ("Download Real-ESRGAN (realesrgan-ncnn-vulkan v0.2.5.0, %s) from the official release on %s?"):format(Store.mb(tool and tool.size), Ext().SOURCE),
      "It is checked against a pinned SHA-256 before anything is unpacked or run, and stored in this program's save folder (tools/realesrgan/).", "" }
    for _, l in ipairs(Ext().NOTICE) do t[#t + 1] = l end
    return t
  end
  return {}
end

function Scr:drawConfirm(g, W, H, s, big, mid, small)
  local lines = self:confirmText()
  local w = math.min(W - 40, 760 * s)
  local lineH = small:getHeight() * 1.15
  local nLines = 0
  for _, l in ipairs(lines) do
    local _, wrapped = small:getWrap(l, w - 32 * s)
    nLines = nLines + math.max(1, #wrapped)
  end
  local h = 110 * s + nLines * lineH
  local x, y = (W - w) / 2, (H - h) / 2
  g.setColor(0.05, 0.06, 0.09, 0.98); g.rectangle("fill", x, y, w, h, 8, 8)
  g.setColor(0.95, 0.75, 0.3, 1); g.rectangle("line", x, y, w, h, 8, 8)
  g.setFont(small); g.setColor(1, 1, 1, 1)
  local ty = y + 16 * s
  for _, l in ipairs(lines) do
    local _, wrapped = small:getWrap(l, w - 32 * s)
    g.printf(l, x + 16 * s, ty, w - 32 * s, "left")
    ty = ty + math.max(1, #wrapped) * lineH
  end
  local bw, bh = 150 * s, 34 * s
  self.yesRect = { x = x + w / 2 - bw - 10 * s, y = y + h - bh - 14 * s, w = bw, h = bh }
  self.noRect = { x = x + w / 2 + 10 * s, y = y + h - bh - 14 * s, w = bw, h = bh }
  g.setFont(mid)
  g.setColor(0.2, 0.45, 0.25, 1); g.rectangle("fill", self.yesRect.x, self.yesRect.y, bw, bh, 6, 6)
  g.setColor(0.35, 0.2, 0.2, 1); g.rectangle("fill", self.noRect.x, self.noRect.y, bw, bh, 6, 6)
  g.setColor(1, 1, 1, 1)
  local yes = self.mode == "confirmDownload" and "DOWNLOAD" or (self.mode == "confirmStart" and "START" or "REMOVE")
  if self.mode == "confirmSpace" then
    yes = self.altDrive and ("USE " .. self.altDrive.root) or "OTHER FOLDER"
    self.anywayRect = { x = x + 16 * s, y = self.yesRect.y, w = 150 * s, h = bh }
    g.setColor(0.3, 0.3, 0.2, 1); g.rectangle("fill", self.anywayRect.x, self.anywayRect.y, self.anywayRect.w, bh, 6, 6)
    g.setColor(1, 1, 1, 1); g.printf("START ANYWAY", self.anywayRect.x, self.anywayRect.y + (bh - mid:getHeight()) / 2, self.anywayRect.w, "center")
  else self.anywayRect = nil end
  g.printf(yes, self.yesRect.x, self.yesRect.y + (bh - mid:getHeight()) / 2, bw, "center")
  g.printf("CANCEL", self.noRect.x, self.noRect.y + (bh - mid:getHeight()) / 2, bw, "center")
  if self.mode == "confirmDownload" then
    self.linkRect = { x = x + 16 * s, y = self.yesRect.y - 26 * s, w = w - 32 * s, h = 20 * s }
    g.setFont(small); g.setColor(0.5, 0.75, 1, 1)
    g.print("OPEN THE LICENCE TEXT (L): " .. Ext().LICENCE_URL, self.linkRect.x, self.linkRect.y)
  else self.linkRect = nil end
end

-- ---- the launcher ----------------------------------------------------------------------------------
function Scr.launcherRows(ri, add)
  -- texwhole1: Pokemon XD's own entry once XD is imported (its store and settings kept apart, TexWhole1)
  if ri and ri.ready and ri.ready.xd then
    add({ kind = "section", label = "POKEMON XD: TEXTURES",
      note = "Make larger textures + PBR maps from your own imported XD disc, on this machine. Kept apart from Colosseum's." })
    add({ kind = "action", label = "ENHANCE TEXTURES (XD)", value = "OPEN", action = "coloTex", game = "xd",
      note = "The same screen for Pokemon XD: scale, built-in network or the tool, estimate, progress, remove." })
  end
  if not (ri and ri.ready and ri.ready.colosseum) then return end
  add({ kind = "section", label = "POKEMON COLOSSEUM: TEXTURES",
    note = "Make larger textures + PBR maps from your own imported disc, on this machine. Nothing is downloaded unless you ask." })
  add({ kind = "action", label = "ENHANCE TEXTURES", value = "OPEN", action = "coloTex",
    note = "Scale 2x / 4x, built-in network or the Real-ESRGAN tool, estimate, progress, remove." })
end

-- the launcher's draw / input go to the screen while it is open (the class
-- methods are wrapped once; nothing changes while no screen is open)
local wrapped = false
local function wrapLauncher(ri)
  if wrapped then return end
  local mt = getmetatable(ri)
  local C = mt and (type(mt.__index) == "table" and mt.__index or mt)
  if not C then return end
  wrapped = true
  local function wrap(name, after)
    local orig = C[name]
    if type(orig) ~= "function" then return end
    C[name] = function(self, ...)
      local scr = self._texScreen
      if not scr then return orig(self, ...) end
      if after then
        local r = orig(self, ...)
        scr:draw()
        return r
      end
      local fn = scr[name]
      if name == "update" then orig(self, ...) end
      if fn then return fn(scr, ...) end
    end
  end
  wrap("draw", true)
  wrap("update")
  wrap("keypressed")
  wrap("textinput")
  wrap("wheelmoved")
  wrap("gamepadpressed")
  C.mousepressed = (function(orig)
    return function(self, x, y, b, ...)
      if self._texScreen then return self._texScreen:mousepressed(x, y, b) end
      return orig(self, x, y, b, ...)
    end
  end)(C.mousepressed)
  if C.touchpressed then
    local o = C.touchpressed
    C.touchpressed = function(self, id, x, y, ...)
      if self._texScreen then return self._texScreen:mousepressed(x, y, 1) end
      return o(self, id, x, y, ...)
    end
  end
end

function Scr.launcherOpen(ri, entry)
  wrapLauncher(ri)
  -- texwhole1: the XD entry switches the enhancer to XD's own settings + store while the screen is open
  local game = entry and (entry.game or (entry.row and entry.row.game))
  if game == "xd" then
    local W = require("src.colosseum.tex.TexWhole1")
    W.setGame("xd")
    local okC, Cache = pcall(require, "src.colosseum.ColosseumCache")
    local cache = okC and Cache.open("xd") or nil
    ri._texScreen = Scr.new({ cache = cache, title = W.title("xd"), onClose = function()
      W.setGame("colosseum"); ri._texScreen = nil; ri._settingsRowCache = nil end })
    return true
  end
  ri._texScreen = Scr.new({ onClose = function() ri._texScreen = nil; ri._settingsRowCache = nil end })
  return true
end

return Scr
