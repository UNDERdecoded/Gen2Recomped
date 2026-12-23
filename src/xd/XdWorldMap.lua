-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE WORLD MAP SCREEN (round 4; floor 910, the out rooms' map links).
--
-- From the disc (read at import, kept as read: xd_ui4.lua + the index):
--   * the 3D map: worldmap.fsys's room model w_map (the Colosseum model path);
--   * the destinations: worldmap_menu_rel's lists (FORMATS.md "The world map"):
--     story stages { u32 the story value it starts at, 18 x u32 description
--     message ids } - slot k of the list is destination k; a description's
--     first line is the place's name (worldmap.world_map's table); the REL is
--     read at run time (XdWorldMap.lists);
--   * the pictures: the archive's 0x12 textures in their file order (mapsnap000,
--     then the unnamed ones): picture k = destination k (RECONSTRUCTED order);
-- Travel: the destination's field room = the area's room with a map link (its
-- "_out" room: XdWorldMap.SLOT_AREA gives each slot's area prefix,
-- RECONSTRUCTED from the names: the port M6, the HQ lab M5, the first city M1
-- CITY ...), entering at its first entry point after a fade.
-- Which places are open (RECONSTRUCTED: the game's unlock rule is not read):
-- the area the player came from, the HQ Lab and Gateon Port from the start,
-- and every area whose rooms the player has entered (XdState.visited).
-- The screen runs over the field (field.battle's hook, FieldBattle18), with
-- the map turning slowly under a destination list, the picture and the
-- description. Input: up / down (or left / right) pick, A goes, B closes;
-- pad D-pad / A / B; touch: tap a destination, tap it again to go.

local W = {}
W.__index = W

W.REL = "worldmap_menu_rel"
W.TEXT = "data/generated/xd_text/worldmap.world_map.lua"
W.UI = "data/generated/xd_ui4.lua"
W.STORY = 964 -- the story value (XdState vals; the HQ Lab scripts' ladder)
-- slot -> area prefix (RECONSTRUCTED from the names; the POKe SPOTs have no area rooms here)
W.SLOT_AREA = { [0] = "S1", "S2", "D1", "M1", "M2", "M3", "M5", "M6", "S3", "D2", "D3", "D4", "D5", "D6", "T1" }
W.SLOT_AREA[2], W.SLOT_AREA[8] = "S3", "D1" -- xd6: slot 2 (KAMINKO'S HOUSE) is S3 (its rooms' texts and ADON's line at story 30), slot 8 (the CIPHER LAB) D1
W.OPEN_FROM_START = { M5 = true, M6 = true }
W.OPEN_FROM_START.M6 = nil -- xd6: Gateon opens with its unlock value (below), not from the start
-- xd6: THE UNLOCK VALUES. The story scripts open places with game values 995..1012 (0.131 (v, 1):
-- 1000 by talk_117_ojisan2 at story 30 (JOVI is at the doctor's), 997 by request_parts at story
-- 120 before the trip to the port, 1002 by Agate's d2_open (Mt. Battle), 999 at the Outskirt
-- Stand ...). Which value opens which slot is read from those scenes - the world map's own table
-- in start.dol is not read (RECONSTRUCTED: only the pairs the scenes make plain)
W.UNLOCK = { [1000] = "S3", [997] = "M6", [1002] = "D2", [999] = "S1" }
W.STORY_SCALE = 10 -- xd6: a stage list's first word x 10 = the story value (stage 13 -> 130: the port's first scene; 28 -> 280: the CIPHER LAB "back in operation" after Agate's shrine) - RECONSTRUCTED
W.FADE = 0.5
W.UNKNOWN_OPEN = true -- xd20 (r22 XD-STORY): 0x800128FC hides a slot only by its unlock state (0x8001300C = 0), not by its stage name

local function plain(s) return ((s or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")) end
local byte = string.byte
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- the REL's stage lists: { { from = story value, ids = { [0..17] = message id } } } (pure)
function W.lists(rel, msgMin, msgMax)
  local out = {}
  if type(rel) ~= "string" then return out end
  msgMin, msgMax = msgMin or 50000, msgMax or 60000
  local o = 0
  while o + 19 * 4 <= #rel do
    local v = u32(rel, o)
    local ok = v and v < 1000
    if ok then
      for k = 1, 18 do
        local id = u32(rel, o + k * 4)
        if not (id and id >= msgMin and id <= msgMax) then ok = false; break end
      end
    end
    if ok then
      local ids = {}
      for k = 0, 17 do ids[k] = u32(rel, o + (k + 1) * 4) end
      out[#out + 1] = { from = v, ids = ids }
      o = o + 19 * 4
    else
      o = o + 4
    end
  end
  return out
end

-- xd8: the disc's own destination table (Xd8Import: slot k's unlock value and room) and the
-- stage lists' milestone rows; nil without the round-8 cache (the round-4..6 rules then)
function W.discDests(f, lists, text, st)
  local X8 = require("src.xd.Xd8Import")
  local doc = X8.load(f.cache)
  if not (doc and doc.dests and next(doc.dests)) then return nil end
  local story = st and st.vals and st.vals[W.STORY] or 0
  local list
  for _, l in ipairs(lists) do local sv = X8.stageStory(doc, l.from); if sv and sv <= story then list = l end end
  list = list or lists[1]
  local open = X8.openSlots(doc, function(v) return (st.flags and st.flags[v]) or ((st.vals and st.vals[v]) or 0) ~= 0 end)
  local byRid = {}
  for i, rec in ipairs(f.rooms or {}) do
    local rid = rec.field and rec.field.rid
    if rid and rec.archive == rec.name and not byRid[rid] then byRid[rid] = { archive = rec.archive, ix = i } end
  end
  local out = {}
  for slot = 0, 17 do
    local d = doc.dests[slot]
    local r = d and byRid[d.room]
    if d and open[slot] and r then
      local desc = plain(text[list and list.ids[slot] or d.desc] or text[d.desc])
      local name = desc:match("^([^\n]*)") or ""
      if name ~= "" and (not name:match("^%?") or W.UNKNOWN_OPEN) then -- xd20 (r22 XD-STORY): an open slot named "???" is shown (630: the northern desert, slot 10, opened by M1_gym_1F flag 1003)
        out[#out + 1] = { slot = slot, name = name, desc = desc:gsub("^[^\n]*\n?", ""), room = r.archive, ix = r.ix, area = r.archive:match("^(%u%d)_") or r.archive }
      end
    end
  end
  return out
end

function W.listFor(lists, story)
  local best = lists[1]
  for _, l in ipairs(lists) do if l.from * (W.STORY_SCALE or 1) <= (story or 0) then best = l end end -- xd6: the scale
  return best
end

-- the destinations open now: { { slot, name, desc, room (archive), ix (room index) } }
function W.destinations(f, lists, text, st, here)
  do local okD, dd = pcall(W.discDests, f, lists, text, st); if okD and dd then return dd end end -- xd8: the disc's table
  local list = W.listFor(lists, st and st.vals and st.vals[W.STORY] or 0)
  local out = {}
  if not list then return out end
  local outRooms = {}
  for i, rec in ipairs(f.rooms or {}) do
    if rec.archive == rec.name and rec.field then
      for _, k in ipairs(rec.field.links or {}) do
        if k.k == "map" then
          local area = rec.archive:match("^(%u%d)_")
          if area and not outRooms[area] then outRooms[area] = { archive = rec.archive, ix = i } end
        end
      end
    end
  end
  local visited = st and st.visited or {}
  for slot = 0, 17 do
    local area = W.SLOT_AREA[slot]
    local r = area and outRooms[area]
    local desc = plain(text[list.ids[slot]])
    local name = desc:match("^([^\n]*)") or ""
    local open = r and (W.OPEN_FROM_START[area] or visited[area] or area == here)
    if r and not open and st then -- xd6: the unlock values
      for v, a in pairs(W.UNLOCK) do if a == area and ((st.flags and st.flags[v]) or ((st.vals and st.vals[v]) or 0) ~= 0) then open = true end end
    end
    if open and name ~= "" and not name:match("^%?") then
      out[#out + 1] = { slot = slot, name = name, desc = desc:gsub("^[^\n]*\n?", ""), room = r.archive, ix = r.ix, area = area }
    end
  end
  return out
end

function W.new(f, opts)
  opts = opts or {}
  local self = setmetatable({ f = f, opts = opts, t = 0, sel = 1, fade = 1, phase = "in", stats = { turns = 0 }, log = {} }, W)
  local cache = f.cache
  local okT, txt = pcall(cache.loadLua, cache, W.TEXT)
  self.text = okT and type(txt) == "table" and txt or {}
  local okU, ui = pcall(cache.loadLua, cache, W.UI)
  self.ui = okU and type(ui) == "table" and ui or {}
  -- the REL (kept in the cache as read by XdUiImport)
  local relPath = self.ui.worldmap and self.ui.worldmap[W.REL]
  local rel = relPath and cache:read(relPath)
  self.lists = W.lists(rel)
  local St = require("src.xd.XdState")
  local st = St.get()
  local here = f.rec and f.rec.archive and f.rec.archive:match("^(%u%d)_")
  self.dests = W.destinations(f, self.lists, self.text, st, here)
  for i, d in ipairs(self.dests) do if d.area == here then self.sel = i end end
  self:_loadMap()
  self:_loadPictures()
  return self
end

function W:_loadMap()
  local f = self.f
  for _, rec in ipairs(f.index and f.index.rooms or {}) do
    if rec.archive == "worldmap" and rec.name == "w_map" then self.mapRec = rec end
  end
  if not self.mapRec then return end
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").load, f.cache, self.mapRec.file, f.texCache)
  if ok and mesh then self.mesh = mesh end
end

function W:_loadPictures()
  self.pics = {}
  local order = self.ui.order and self.ui.order.worldmap or {}
  local files = self.ui.worldmap or {}
  local k = 0
  for _, name in ipairs(order) do
    if (name == "mapsnap000" or name:match("^#")) and files[name] and files[name]:match("%.gtx$") then
      local s = self.f.cache:read(files[name])
      local ok, img = pcall(function()
        local rgba, w, h = require("src.xd.XdGtx").decode(s)
        if not rgba then return nil end
        return love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
      end)
      if ok and img then self.pics[k] = img end
      k = k + 1
    end
  end
end

-- ---- frames ------------------------------------------------------------------------------------
function W:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.phase == "in" then
    self.fade = math.max(0, self.fade - dt / W.FADE)
    if self.fade <= 0 then self.phase = "pick" end
  elseif self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / W.FADE)
    if self.fade >= 1 and not self.finished then
      self.finished = true
      if self.opts.onDone then self.opts.onDone(self.choice, self) end
    end
  end
end

function W:go()
  local d = self.dests[self.sel]
  if not d then return end
  self.choice = d
  self.phase = "out"
end

function W:close()
  self.choice = nil
  self.phase = "out"
end

function W:keypressed(key)
  if self.phase ~= "pick" then return end
  local n = #self.dests
  if key == "up" or key == "w" or key == "left" or key == "a" then if n > 0 then self.sel = (self.sel - 2) % n + 1 end
  elseif key == "down" or key == "s" or key == "right" or key == "d" then if n > 0 then self.sel = self.sel % n + 1 end
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then self:go()
  elseif key == "escape" or key == "backspace" or key == "x" then self:close() end
end
function W:gamepadpressed(b)
  local m = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "return", b = "escape", start = "return" }
  if m[b] then return self:keypressed(m[b]) end
end
function W:touchpressed(_, x, y)
  if self.phase ~= "pick" then return end
  for i, r in ipairs(self.rects or {}) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
      if self.sel == i then return self:go() end
      self.sel = i
      return
    end
  end
  if self.closeRect and x >= self.closeRect.x and y >= self.closeRect.y and x <= self.closeRect.x + self.closeRect.w and y <= self.closeRect.y + self.closeRect.h then self:close() end
end

-- ---- drawing -----------------------------------------------------------------------------------
function W:font(size)
  self.fonts = self.fonts or {}
  size = math.max(8, math.floor(size))
  if not self.fonts[size] then self.fonts[size] = love.graphics.newFont(size) end
  return self.fonts[size]
end

function W:drawMap(L)
  if not self.mesh then return end
  local g = love.graphics
  local vw, vh = math.max(16, math.floor(L.view.w)), math.max(16, math.floor(L.view.h))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = g.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local r = self.mapRec
  local lo, hi = r.bmin or r.cmin or { -500, 0, -500 }, r.bmax or r.cmax or { 500, 100, 500 }
  local cx, cy, cz = (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2
  local size = math.max(hi[1] - lo[1], hi[3] - lo[3], 1)
  -- RECONSTRUCTED: a slow turn around the map, looking down at it
  local a = self.t * 0.08
  local dist = size * 1.1
  local ex, ey, ez = cx + math.sin(a) * dist * 0.45, cy + dist * 0.9, cz + math.cos(a) * dist * 0.45
  local view = MM.lookAt(ex, ey, ez, cx, cy, cz)
  local vp = MM.mul4(MM.perspective(math.rad(40), vw / vh, size * 0.01, size * 6), view)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0.02, 0.03, 0.06, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(self.mesh.draw, self.mesh, vp, { flipY = -1, texMatrix = true, view = view })
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
end

function W:draw(L)
  local g = love.graphics
  g.clear(0, 0, 0, 1)
  self:drawMap(L)
  local u = L.u or 1
  local x0, y0, w0, h0 = L.view.x, L.view.y, L.view.w, L.view.h
  -- the destination list (right)
  local lw = math.min(300 * u, w0 * 0.36)
  local lx = x0 + w0 - lw - 16 * u
  local font = self:font(18 * u)
  local lh = font:getHeight() * 1.45
  local ly = y0 + 24 * u
  g.setColor(0.04, 0.05, 0.1, 0.82)
  g.rectangle("fill", lx, ly, lw, (#self.dests + 1) * lh + 16 * u, 10 * u)
  g.setFont(font)
  g.setColor(1, 0.85, 0.3, 1)
  g.printf("WORLD MAP", lx, ly + 8 * u, lw, "center")
  self.rects = {}
  for i, d in ipairs(self.dests) do
    local ry = ly + 8 * u + i * lh
    local r = { x = lx + 8 * u, y = ry, w = lw - 16 * u, h = lh }
    self.rects[i] = r
    if i == self.sel then
      g.setColor(0.7, 0.12, 0.12, 0.9); g.rectangle("fill", r.x, r.y, r.w, r.h, 6 * u)
      g.setColor(1, 1, 1, 1); g.polygon("fill", r.x + 6 * u, r.y + lh * 0.3, r.x + 6 * u, r.y + lh * 0.7, r.x + 14 * u, r.y + lh * 0.5)
    end
    g.setColor(1, 1, 1, 1)
    g.print(d.name, r.x + 20 * u, r.y + (lh - font:getHeight()) / 2)
  end
  if #self.dests == 0 then g.setColor(1, 1, 1, 1); g.printf("No destinations.", lx, ly + 8 * u + lh, lw, "center") end
  -- the picture + description (bottom)
  local d = self.dests[self.sel]
  if d then
    local bh = 110 * u
    local bx, by, bw = x0 + 16 * u, y0 + h0 - bh - 16 * u, w0 - 32 * u
    g.setColor(0.04, 0.05, 0.1, 0.86)
    g.rectangle("fill", bx, by, bw, bh, 10 * u)
    local pic = self.pics[d.slot]
    local tx = bx + 16 * u
    if pic then
      local s = (bh - 20 * u) / pic:getHeight()
      g.setColor(1, 1, 1, 1)
      g.draw(pic, bx + 10 * u, by + 10 * u, 0, s, s)
      tx = bx + 20 * u + pic:getWidth() * s
    end
    g.setColor(1, 0.85, 0.3, 1); g.setFont(self:font(20 * u)); g.print(d.name, tx, by + 12 * u)
    g.setColor(1, 1, 1, 1); g.setFont(self:font(16 * u)); g.printf(d.desc or "", tx, by + 42 * u, bx + bw - tx - 12 * u, "left")
  end
  if self.fade > 0 then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight()) end
  g.setColor(1, 1, 1, 1)
end

function W:hudLine()
  return ("XD world map: %d destinations, lists %d, map %s, pictures %d"):format(#self.dests, #self.lists, tostring(self.mesh ~= nil),
    (function() local n = 0 for _ in pairs(self.pics or {}) do n = n + 1 end return n end)())
end

function W:release()
  if self.mesh and self.mesh.release then pcall(self.mesh.release, self.mesh) end
  for _, p in pairs(self.pics or {}) do pcall(p.release, p) end
  if self.canvas then self.canvas:release() end
end

-- open the map over field f (the field's map link): travel = the field's warp to the picked room
function W.open(f)
  do -- xd20 (r23 map): the disc's own map (Xd23Map: w_map's markers + cursor + camera, window 0x54, the trip) on a cache-23 tree
    local X23 = require("src.xd.Xd23Map")
    if X23.available(f) then
      local ok23, m23 = X23.openOver(f, { mode = 0, onDone = function(choice) W.arrive(f, choice) end })
      if ok23 then W.opened = (W.opened or 0) + 1; W.last23 = m23; return true end
    end
  end
  local ok, m = pcall(W.new, f, {})
  if not ok or not m then return false, tostring(m) end
  m.opts.onDone = function(choice, me)
    f.battle = nil
    pcall(me.release, me)
    local ev = f.events
    if choice and ev then
      ev.phase, ev.fade, ev.target = "out", 1, { ix = choice.ix, entry = 1, from = f.rec and f.rec.archive, trig = -1 }
      ev.armed = false
      ev.warps = (ev.warps or 0) + 1
    end
    W.last = { choice = choice and choice.room, n = #me.dests }
  end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = m
  W.opened = (W.opened or 0) + 1
  return true
end

-- xd20 (r23 map): the arrival after the disc's map (the same floor change as round 4's: the room's entry 1;
-- 0x80012FD8 marks the destination's unlock value travelled = 2)
function W.arrive(f, choice)
  local ev = f.events
  if choice and choice.value and choice.value ~= 0 then
    local St = require("src.xd.XdState")
    local st = St.get()
    if st and st.vals then st.vals[choice.value] = 2; st.dirty = true end
  end
  if choice and ev then
    ev.phase, ev.fade, ev.target = "out", 1, { ix = choice.ix, entry = 1, from = f.rec and f.rec.archive, trig = -1 }
    ev.armed = false
    ev.warps = (ev.warps or 0) + 1
  end
  W.last = { choice = choice and choice.room, n = W.last23 and #W.last23.vis or 0, r23 = true }
end
pcall(function() require("src.xd.Xd23Map").installNatives() end) -- xd20 (r23 map): 40.60 (the map in mode 1) on XdFieldScripts' natives

return W
