-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WORLD MAP SCREEN AT RUN TIME (world map round 1): window 0xBD drawn
-- from the game's own layout (UiLayout's elements and sprites, UiAssets'
-- world_map textures), run by worldmap/WorldMap's rules (start.dol's code).
--
-- Data (all from the user's cache): colosseum_layout.lua (window 0xBD, its
-- elements, the sprite rectangles), colosseum_mail27.lua (the place rows,
-- the neighbour rows), colosseum_ui.lua (world_map's textures, the fonts),
-- colosseum_wmap1.lua (worldmap/WmapImport: picture ids, the description
-- table + texts, the column bytes - older caches draw no pictures / texts).
--
-- RECONSTRUCTED (not read from the code): the screen's fade in / out (0.3 s
-- like the port's floor changes; the game's floor fades and its 0x44-frame
-- screen effect before the journey, 0x800EF5FC, are not followed); the
-- texture a sprite names when its row's file id is stale (the world map's
-- rows name other archives' files: a 640 x 480 rectangle takes world_map's
-- 640 x 480 picture, any other its atlas); the text's font (the message
-- font) and colour (white); touch / mouse (the game has none): a tap on a
-- marker moves there, a tap on the chosen marker or the A legend picks, the
-- B legend or outside the map cancels.

local WM = require("src.colosseum.worldmap.WorldMap")

local S = {}
S.__index = S
S.FADE = 0.3
S.FPS = 60
S.FONT = 0
S.WHITE, S.SHADOW = { 1, 1, 1, 1 }, { 0, 0, 0, 0.55 }
S.TEXT_A, S.TEXT_B = 0x3CE4, 0x3CDF   -- the legend's texts (0x800246CC A, 0x8002469C B)
S.EL = { BG = 2310, DOT = 2330, HLINE = 2357, VLINE = 2358, PIC = 2331, OLDPIC = 2625, DESC = 2332,
  LEG_A = 3241, LEG_B = 3242 }
S.CORNERS = { [2353] = { -1, -1 }, [2354] = { -1, 1 }, [2355] = { 1, -1 }, [2356] = { 1, 1 } }
S.stats = { opened = 0, moves = 0, picks = 0, journeys = 0, cancels = 0, sameFloor = 0, sounds = 0, fallbacks = 0, drawMs = 0, frames = 0 }

local function loadLua(cache, path)
  local ok, v = pcall(cache.loadLua, cache, path)
  return ok and type(v) == "table" and v or nil
end

-- ---- data ----------------------------------------------------------------------------------
-- everything the screen needs from the cache, or nil, why
function S.data(f)
  if f._wmap1data ~= nil then return f._wmap1data or nil end
  local cache = f.cache
  local layout = cache and loadLua(cache, "data/generated/colosseum_layout.lua")
  local mail = cache and loadLua(cache, "data/generated/colosseum_mail27.lua")
  local win = layout and layout.windows and layout.windows[WM.WINDOW]
  if not (win and mail and mail.places and #mail.places > 0) then f._wmap1data = false; return nil, "no window 0xBD / places" end
  local Layout = require("src.colosseum.UiLayout")
  local els = {}
  for _, i in ipairs(Layout.walk(layout, win.first)) do els[#els + 1] = { i = i, e = layout.elements[i] } end
  local order = {}
  for _, el in ipairs(els) do if math.floor(el.e.f / 0x80) % 2 == 1 then order[#order + 1] = el.i end end
  local wmap = loadLua(cache, "data/generated/colosseum_wmap1.lua") or {}
  local d = { layout = layout, win = win, els = els, mail = mail, wmap = wmap,
    model = { places = mail.places, links = mail.links or {}, desc = wmap.desc or {}, column = wmap.column or {}, order = order } }
  f._wmap1data = d
  return d
end

-- world_map's textures by size (the stale sprite ids' fix, see the header)
function S.textures(ui)
  local full, atlas
  for name, t in pairs(ui.doc.textures or {}) do
    if t.archive == "world_map" and not name:match("^mapsnap") then
      if t.w == 640 and t.h == 480 then full = name elseif not atlas or (t.w * t.h < ui.doc.textures[atlas].w * ui.doc.textures[atlas].h) then atlas = name end
    end
  end
  return full, atlas
end

local function fits(t, sp) return t and sp.x + sp.w <= t.w and sp.y + sp.h <= t.h end

function S:spriteTex(sp)
  local ui = self.ui
  local named = ui.doc.textures[sp.t or ""]
  if named and named.archive == "world_map" and sp.t == self.atlas and fits(named, sp) then return sp.t end
  if sp.w == 640 and sp.h == 480 then return self.full end
  if fits(ui.doc.textures[self.atlas or ""], sp) then return self.atlas end
  return nil
end

-- ---- the screen ----------------------------------------------------------------------------
-- E = the field's events; here = the floor Wes came from
function S.open(E, here)
  local f = E.f
  local d, why = S.data(f)
  if not d then S.stats.fallbacks = S.stats.fallbacks + 1; return nil, why end
  local ui = require("src.colosseum.field.GameUi").get(f)
  if not ui then S.stats.fallbacks = S.stats.fallbacks + 1; return nil, "no menu art" end
  local self = setmetatable({ E = E, f = f, d = d, ui = ui, st = WM.new(d.model, here, f.flags), state = "in", t = 0,
    pos = {}, last = nil, sounds = {} }, S)
  self.full, self.atlas = S.textures(ui)
  for _, el in ipairs(d.els) do self.pos[el.i] = { el.e.x, el.e.y } end
  self.posOf = function(e) local p = self.pos[e]; if p then return p[1], p[2] end end
  -- the world map's music (its script's sound function: native 138)
  pcall(function()
    local Mu = require("src.colosseum.ColosseumMusic")
    self.prevSong = Mu.currentId
    Mu.request(WM.MUSIC, 0, 127, f.cache)
  end)
  pcall(function() require("src.colosseum.field.FlagArea62").worldMap(f) end) -- story62: the world map is a floor of its own: the temporary flags' floor start (field/FlagArea62)
  S.stats.opened = S.stats.opened + 1
  return self
end

function S:sound(id, what)
  self.sounds[#self.sounds + 1] = what or id
  S.stats.sounds = S.stats.sounds + 1
  pcall(function() require("src.colosseum.ColosseumAudio").play(id, self.f.cache) end)
end

-- the window's sound set (byte 0 & 7 of the window row: common_rel's sets)
function S:menuSound(what)
  local id
  pcall(function()
    local t = self.f.cache:loadLua("data/generated/colosseum_tables.lua")
    local set = t and t.soundSets and t.soundSets[math.floor((self.d.win.f or 0) / 256) % 8]
    id = set and set[what]
  end)
  if id and id ~= 0 then self:sound(id, what) else self.sounds[#self.sounds + 1] = what end
end

function S:update(dt)
  dt = math.min(dt or 0, 1 / 20)
  self.t = self.t + dt
  local was = self.st.moving
  WM.step(self.st, dt * S.FPS)
  if was and not self.st.moving then S.stats.moves = S.stats.moves + 1 end
  if self.state == "in" and self.t >= 2 * S.FADE then self.state = "run" end
  if self.state == "out" and self.t >= S.FADE then return self:finish() end
end

-- the clock: the field's update ticks it; a frame without one (a harness) ticks from draw
function S:tick()
  local now = love.timer.getTime()
  local dt = self.last and (now - self.last) or 0
  self.last = now
  if dt > 0 then self:update(dt) end
end

function S:direction(mask)
  if self.state ~= "run" then return true end
  if WM.press(self.st, mask, self.posOf) then self:sound(WM.SOUND_MOVE, "move") end
  return true
end

function S:decide()
  if self.state ~= "run" or self.st.moving then return true end
  self:menuSound("decide")
  local floor, journey = WM.pick(self.st)
  self.result = { floor = floor, journey = journey }
  self.state, self.t = "out", 0
  S.stats.picks = S.stats.picks + 1
  return true
end

function S:cancel()
  if self.state ~= "run" then return true end
  self:menuSound("cancel")
  self.result = { cancel = true }
  self.state, self.t = "out", 0
  S.stats.cancels = S.stats.cancels + 1
  return true
end

-- the world map floor's POST script function (its floor row's script ids 0x0200000k name the
-- world_map script's functions: sound 1 (native 138: the song), modify 2, pre 3, main 5, POST 4):
-- story-flag bookkeeping run as the map is left, native 180 answering the floor being entered
S.POST_FN = 4
function S:runPost(dest)
  local f = self.f
  local path = self.d.wmap.script
  local sc = f.scripts
  if not (path and sc and sc.natives) then return false end
  local bytes = f.cache:read(path)
  if not bytes then return false end
  local VM = require("src.colosseum.ScriptVM")
  local vm = VM.new(bytes, { natives = sc:natives(), name = "world_map", log = function(l) if sc.log then sc:log(l) end end })
  if not vm or vm.h.count <= S.POST_FN then return false end
  local keep = sc.leavingTo
  sc.leavingTo = dest
  local ok = pcall(vm.call, vm, S.POST_FN, { [0] = 0, [1] = 1, [2] = 2 }, { tag = "wmap post" })
  sc.leavingTo = keep
  S.stats.posts = (S.stats.posts or 0) + 1
  return ok
end

-- the end of the fade out: hand the pick to the field (World34's journey, the arrival)
function S:finish()
  local E, r = self.E, self.result or { cancel = true }
  E.map = nil
  self.state = "done"
  pcall(self.runPost, self, (r.journey and r.floor) or self.st.here)
  local target
  if r.journey and r.floor then
    for i, rec in ipairs(self.f.rooms or {}) do
      if rec.field and rec.field.rid == r.floor and rec.name == rec.archive then target = i; break end
    end
  end
  if target then
    self.f._wmapWest = self.st.west
    E.phase, E.fade = "out", 1
    E.target = { ix = target, entry = 1, from = self.f.rec and self.f.rec.archive, trig = -1, map34 = true, wmap = true }
    pcall(require("src.colosseum.field.Warp82").kill, self.f, "room change world map") -- r83: the room's threads end with the room change (0x800210F0 -> 0x800FF58C)
    E.armed = false
    E.warps = (E.warps or 0) + 1
    S.stats.journeys = S.stats.journeys + 1
    E._wmapLast = { floor = r.floor, journey = true, west = self.st.west }
    return
  end
  if r.journey and r.floor then E:say({ "This place is not in the cache." }) end
  if not r.cancel then S.stats.sameFloor = S.stats.sameFloor + 1 end
  E._wmapLast = { floor = r.floor, journey = false, cancel = r.cancel }
  pcall(function() require("src.colosseum.models.DoorArea15").worldMapBack(self.f) end) -- dolphin1: the disc reloads the town's floor here (doors shut, area flags)
  -- back to the floor Wes came from: the field fades back in (the port does not reload it)
  E.phase, E.fade = "in", 1
  E.armed = false
  pcall(function()
    local Mu = require("src.colosseum.ColosseumMusic")
    if self.prevSong then Mu.request(self.prevSong, 500, 127, self.f.cache) end
  end)
end

-- ---- input ---------------------------------------------------------------------------------
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }
local DIRS = { up = WM.UP, w = WM.UP, right = WM.RIGHT, d = WM.RIGHT, down = WM.DOWN, s = WM.DOWN, left = WM.LEFT, a = WM.LEFT }

-- every direction held now (keys, pads' D-pads and sticks): diagonals reach the 9 / 12 / 3 / 6 rows
function S.held()
  local up, right, down, left = false, false, false, false
  if love and love.keyboard then
    local k = love.keyboard.isDown
    up, down = k("up") or k("w"), k("down") or k("s")
    left, right = k("left") or k("a"), k("right") or k("d")
  end
  if love and love.joystick then
    for _, j in ipairs(love.joystick.getJoysticks()) do
      if j:isGamepad() then
        up = up or j:isGamepadDown("dpup"); down = down or j:isGamepadDown("dpdown")
        left = left or j:isGamepadDown("dpleft"); right = right or j:isGamepadDown("dpright")
        local x, y = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
        if x < -0.5 then left = true elseif x > 0.5 then right = true end
        if y < -0.5 then up = true elseif y > 0.5 then down = true end
      end
    end
  end
  return WM.mask(up, right, down, left)
end

function S:key(key)
  if AK[key] then return self:decide() end
  if BK[key] then return self:cancel() end
  local d = DIRS[key]
  if d then
    local m = S.held()
    if WM.band(m, d) == 0 then m = d end
    return self:direction(m)
  end
  return true
end

-- touch / mouse (game-space hit tests)
function S:touch(x, y)
  local ui = self.ui
  if not ui.s then return true end
  local gx, gy = (x - ui.ox) / ui.s, (y - ui.oy) / ui.s
  local function inEl(i, pad)
    local e = self.d.layout.elements[i]
    if not e then return false end
    pad = pad or 0
    local ex, ey = self.pos[i][1], self.pos[i][2]
    return gx >= ex - pad and gy >= ey - pad and gx < ex + math.abs(e.w) + pad and gy < ey + math.abs(e.h) + pad
  end
  if self.state ~= "run" then return true end
  if inEl(3239, 4) or inEl(S.EL.LEG_A, 4) then return self:decide() end
  if inEl(3240, 4) or inEl(S.EL.LEG_B, 4) then return self:cancel() end
  for k, e in ipairs(self.st.choosable) do
    if inEl(e, 6) then
      if k - 1 == self.st.cur and not self.st.moving then return self:decide() end
      if not self.st.moving then
        -- a tap travels marker to marker as the stick would (the nearest step toward the tapped one)
        local i = self:stepToward(k - 1)
        if i then return self:direction(i) end
      end
      return true
    end
  end
  if gx < 0 or gy < 0 or gx > 640 or gy > 480 then return self:cancel() end
  return true
end

-- the direction mask whose neighbour is the tapped marker (or the closest step toward it)
function S:stepToward(index)
  local st = self.st
  local tx, ty = self.posOf(WM.element(st, index))
  local best, bestD
  for mask = 1, 15 do
    local i = WM.neighbour(st, mask)
    if i then
      if i == index then return mask end
      local x, y = self.posOf(WM.element(st, i))
      local dd = (x - tx) ^ 2 + (y - ty) ^ 2
      if not bestD or dd < bestD then best, bestD = mask, dd end
    end
  end
  return best
end

-- ---- drawing -------------------------------------------------------------------------------
function S:label(id)
  local t = self.d.wmap.texts and self.d.wmap.texts[id]
  return WM.lines(t)
end

function S:pictureName(word)
  if not word then return nil end
  local ids = self.d.wmap.ids
  return ids and ids[math.floor(word / 65536)] or nil
end

function S:draw(L)
  local t0 = love.timer.getTime()
  self:tick()
  local g = love.graphics
  local ui, st, d = self.ui, self.st, self.d
  -- the field fades to black (FADE), the map fades in (FADE); leaving, the map fades to black (FADE)
  local cover, k = 0, 1
  if self.state == "in" then
    if self.t < S.FADE then
      g.setColor(0, 0, 0, self.t / S.FADE)
      g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
      g.setColor(1, 1, 1, 1)
      return
    end
    cover = 1 - math.min(1, (self.t - S.FADE) / S.FADE)
  elseif self.state == "out" then
    cover = math.min(1, self.t / S.FADE)
  end
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  ui:begin(L)
  local cx, cy = WM.cursorPos(st, self.posOf)
  local hx, hy = self.posOf(st.home)
  local show = WM.showing(st)
  local W = d.layout
  for _, el in ipairs(d.els) do
    local i, e = el.i, el.e
    local x, y, a = e.x, e.y, e.a
    local tex, sp
    local draw = true
    sp = e.s and e.s > 0 and W.sprites[e.s] or nil
    if st.rowOf[i] then
      draw = st.shown[i]
    elseif i == S.EL.DOT then
      if hx then x, y = hx + WM.DOT_OFF, hy + WM.DOT_OFF end
      a = st.dot
    elseif i == S.EL.HLINE then
      if cy then x, y = 0, math.floor(cy) + WM.LINE_OFF end
    elseif i == S.EL.VLINE then
      if cx then x, y = math.floor(cx) + WM.LINE_OFF, 0 end
    elseif S.CORNERS[i] then
      local c = S.CORNERS[i]
      if cx then x, y = math.floor(cx + c[1] * st.spread + WM.CORNER_OFF), math.floor(cy + c[2] * st.spread + WM.CORNER_OFF) end
    elseif i == S.EL.PIC or i == S.EL.OLDPIC then
      local nm = self:pictureName(i == S.EL.PIC and show.picture or show.oldPicture)
      local tt = nm and ui.doc.textures[nm]
      draw = false
      if tt then
        g.setColor(1, 1, 1, (i == S.EL.OLDPIC and show.oldAlpha or 255) / 255 * k)
        ui:drawRect(nm, 0, 0, math.min(tt.w, 134), math.min(tt.h, 100), x, y, e.w, e.h)
      end
    elseif i == S.EL.DESC then
      draw = false
      local lines = self:label(show.text)
      local lh = 27
      for n, ln in ipairs(lines) do
        ui:text(S.FONT, ln, x + 8, y + 2 + (n - 1) * lh, { color = { 1, 1, 1, show.alpha / 255 * k }, shadow = { 0, 0, 0, 0.55 * show.alpha / 255 * k } })
      end
    elseif i == S.EL.LEG_A or i == S.EL.LEG_B then
      draw = false
      local ln = self:label(i == S.EL.LEG_A and S.TEXT_A or S.TEXT_B)[1]
      if ln then ui:text(1, ln, x, y + (e.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, k }, shadow = { 0, 0, 0, 0.55 * k } }) end
    end
    if draw and sp and e.w ~= 0 and e.h ~= 0 then
      tex = self:spriteTex(sp)
      if tex then
        g.setColor(1, 1, 1, a / 255 * (sp.a or 255) / 255 * k)
        local aw, ah = math.abs(e.w), math.abs(e.h)
        if e.w < 0 or e.h < 0 then
          g.push(); g.translate(x + (e.w < 0 and aw or 0), y + (e.h < 0 and ah or 0)); g.scale(e.w < 0 and -1 or 1, e.h < 0 and -1 or 1)
          ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, aw, ah)
          g.pop()
        else
          ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, aw, ah)
        end
      end
    end
  end
  g.setColor(1, 1, 1, 1)
  ui:finish()
  if cover > 0 then
    g.setColor(0, 0, 0, cover)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    g.setColor(1, 1, 1, 1)
  end
  -- the black outside the 640 x 480 frame stays (letterbox)
  S.stats.frames = S.stats.frames + 1
  S.stats.drawMs = S.stats.drawMs + (love.timer.getTime() - t0) * 1000
end

function S:hudLine()
  local st = self.st
  return ("wmap %s sel %d/%d moving %s timer %.1f west %s"):format(self.state, st.cur, #st.choosable, tostring(st.moving), st.timer, tostring(st.west))
end

return S
