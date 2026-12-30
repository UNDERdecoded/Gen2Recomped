-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIELD EVENTS (round 5): doors / exits and talking, on top of field/Field.
--
-- DOORS: the cache carries each room's links (FieldImport -> RoomLinks:
-- common_rel's interaction table matched to the rooms). Walking into a
-- trigger plane whose link is a WARP (method 1) fades out, loads the target
-- room at the link's entry point and fades in. On arrival the player stands
-- next to the way back; triggers re-arm once the player has stepped off
-- every plane. A world-map exit shows a note (the world map is not ported).
--
-- TALK: A (Enter / Space / Z, the pad's A, the touch A button) next to an
-- NPC opens a text box with the NPC's first message (npc.msg: the row's
-- script function -> native 54; the room's text from the cache). The NPC
-- turns to face Wes. Press-A trigger planes with a MESSAGE link (signs,
-- shelves, TVs) show theirs. The box prints at a steady rate; A finishes
-- the box, then shows the next one, then closes.

local Msg = require("src.colosseum.MsgTable")

local E = {}
E.__index = E

E.FADE = 0.5          -- seconds out / in (story66: 15 captured frames at 30 a second each way, Dolphin e10 f5037-5051 / f5120-5134; was 0.3)
E.CPS = 60            -- characters per second
E.TALK_REACH = 14     -- beyond the two bodies' radii
E.TALK_ANGLE = 75     -- degrees either side of the facing
E.PLAYER_NAME = "WES"

function E.new(field)
  return setmetatable({ f = field, armed = false, fade = 0, phase = nil, texts = {}, note = nil, noteT = 0 }, E)
end

-- ---- state -----------------------------------------------------------------------
function E:busy()
  return self.phase ~= nil or self.box ~= nil or self.choiceBox ~= nil or self.map ~= nil
    or (self.f.scripts ~= nil and self.f.scripts:busy())
    or require("src.colosseum.field.DoorHold66").holding(self) -- story66: native 96 inside native 31 holds the room loop
end
function E:blocksMove() return self:busy() end

-- the room's text table (cached per room)
function E:text(rec)
  local path = rec and rec.field and rec.field.text
  if not path then return nil end
  local t = self.texts[path]
  if t == nil then
    local ok, v = pcall(self.f.cache.loadLua, self.f.cache, path)
    t = ok and type(v) == "table" and v or false
    self.texts = { [path] = t } -- one room at a time
  end
  return t or nil
end

function E:links(rec)
  return rec and rec.field and rec.field.links or {}
end

-- the room record of an archive (the one with collision)
function E:roomIndex(archive)
  for i, rec in ipairs(self.f.rooms) do if rec.archive == archive and rec.name == archive then return i end end
  for i, rec in ipairs(self.f.rooms) do if rec.archive == archive then return i end end
  return nil
end

function E:say(lines, dur)
  self.note, self.noteT = lines, dur or 2.5
end

-- ---- doors -----------------------------------------------------------------------
-- called by Field:update after the move (self.f.touching is fresh)
function E:afterMove(dt)
  require("src.colosseum.field.Cross69").frame(self) -- story69: the move's segment this frame (walk-into rows: 0x801101B4)
  if self.noteT > 0 then self.noteT = self.noteT - dt; if self.noteT <= 0 then self.note = nil end end
  if self.box then self:updateBox(dt) end
  if self.phase == "out" then local G4 = package.loaded["src.colosseum.plus.assets.GlbStore4"]; if G4 then pcall(G4.hold, self, false) end end -- hitch1: the next room's own models asked for (a + run only)
  if self.phase then require("src.colosseum.tex.TexAhead63").tick(self); return self:updateFade(dt) end -- droid603: + the next room's textures decoded ahead
  if require("src.colosseum.field.DoorHold66").step(self, dt) then return end -- story66: a come-near door holds the pass for its clip, then the walk-into row (native 31 order)
  local cut = self.f.scripts and self.f.scripts.cut
  if cut and cut:drivesPlayer() then return end -- round 7: no doors during a scene / a scripted walk
  if require("src.colosseum.field.Trig65").held(self) then return end -- story65: planes are tested only by native 31 (loop polling, word without 0x80000000)
  local touching = self.f.touching or {}
  local C69 = require("src.colosseum.field.Cross69")
  if C69.pass(self) then return end -- story69: a walk-into row runs when Wes's move crosses its plane (no arm rule in the game)
  if require("src.colosseum.field.Lift86").pass(self, touching) then return end -- r86: Realgam's come-near lifts fire on any move that touches them (0x8011163C, no arm rule)
  if #touching == 0 then self.armed = true; return end
  if not self.armed then return end
  local links = self:links(self.f.rec)
  for _, t in ipairs(touching) do
    for _, k in ipairs(links) do
      if k.t == t.id and k.m == 1 and not C69.owns(self, k) then -- story69: Cross69.KEEP_ARM keeps this touch rule as a fallback
        if k.k == "warp" and k.to then return self:startWarp(k) end
        if k.k == "map" then self.armed = false; return self:openMap() end
        if k.k == "warp" then
          self.armed = false
          self:say({ "This way leads to a room not matched yet." })
          return
        end
      end
      -- round 6: lifts carry Wes to the matched room; room functions run
      if k.t == t.id and ((k.m == 1 and not C69.owns(self, k)) or k.m == 2) then -- story69 (see Cross69.KEEP_ARM)
        if k.k == "lift" then
          self.armed = false
          if k.to then return self:startWarp(k) end
          self:say({ "This lift goes to a room not matched yet." })
          return
        elseif k.k == "script" and self.f.scripts and self.f.scripts:runFunction(k.fn, "walk", k.p) then
          self.armed = false
          return
        end
      end
    end
  end
end

function E:startWarp(k)
  local i = self:roomIndex(k.to)
  if not i then self.armed = false; self:say({ "Room " .. tostring(k.to) .. " is not in the cache." }); return end
  self.phase, self.fade, self.target = "out", 0, { ix = i, entry = k.e, from = self.f.rec.archive, trig = k.t,
    toLift = k.k == "lift" and k.toLift or nil, fromRid = self.f.rec.field and self.f.rec.field.rid }
  self.armed = false
  self.warps = (self.warps or 0) + 1
  pcall(require("src.colosseum.field.Warp82").kill, self.f, "room change " .. tostring(k.k)) -- r83: every room change (door, plane, world map, lift, script) ends the room's threads (0x800FF58C)
end

function E:updateFade(dt)
  if self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / E.FADE)
    if self.fade >= 1 then
      do local G4 = package.loaded["src.colosseum.plus.assets.GlbStore4"]; if G4 then local okH, h4 = pcall(G4.hold, self, true); if okH and h4 then return end end end -- hitch1: black while the worker still makes them (the load froze for that time)
      if require("src.colosseum.tex.TexAhead63").hold(self) then return end -- droid603: black while its textures still decode (taken off Black67's hold)
      local t = self.target
      self.f:loadRoom(t.ix, t.entry)
      if not t.entry then self:arriveAtLift(t) end
      self.lastWarp = { from = t.from, to = self.f.rec.archive, entry = t.entry, trig = t.trig, ms = self.f.loadMs }
      self.armed = false -- step off the arrival plane first
      self.phase = "in"
      require("src.colosseum.field.Black67").start(self, self.f.rec and self.f.rec.archive) -- story67: black while the floor loads (floor task modes 3 / 1)
      require("src.colosseum.tex.TexAhead63").loaded(self) -- droid603
    end
  elseif self.phase == "in" then
    if require("src.colosseum.field.Black67").holding(self, dt) then return end -- story67
    self.fade = math.max(0, self.fade - dt / E.FADE)
    if self.fade <= 0 then self.phase = nil end
  end
end

-- ---- talk ------------------------------------------------------------------------
local function angDiff(a, b) return ((b - a + 180) % 360) - 180 end

-- the NPC Wes faces within reach (nearest), or nil
function E:facingNpc()
  local p = self.f.player
  if not p then return nil end
  local best, bd
  for _, n in ipairs(self.f.npcs or {}) do
    local dx, dz = n.x - p.x, n.z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    local reach = p.radius + n.radius + E.TALK_REACH
    if d <= reach and math.abs(n.y - p.y) < 12 then
      local bearing = math.deg(math.atan2(dx, dz))
      if math.abs(angDiff(p.facing, bearing)) <= E.TALK_ANGLE and (not bd or d < bd) then best, bd = n, d end
    end
  end
  return best
end

function E:openText(id, speaker, onClose)
  local t = self:text(self.f.rec)
  local s = t and t[id]
  if not s then -- round 6: the common table (FieldImport.commonText)
    if self.common == nil then
      local ok, v = pcall(self.f.cache.loadLua, self.f.cache, "data/generated/colosseum_text/common.lua")
      self.common = ok and type(v) == "table" and v or false
    end
    s = self.common and self.common[id]
  end
  if not s then s = require("src.colosseum.field.FightText72").lookup(self, id) end -- story72: fight_common's tables (Mt. Battle's rest lines)
  if not s then local okL, v = pcall(require("src.colosseum.field.Link78").lookup, self, id); if okL then s = v end end -- story78: the e-Reader / GBA trade scenes' lines (field/Link78)
  if not s then self:say({ ("Message %d is not in this room's text."):format(id or -1) }); return false end
  -- round 8: names (the player's, the partner's, the speaker's: FieldNames)
  -- and the values native 132 set for this message
  local vars = { player = require("src.colosseum.PlayerName").get() } -- myname1
  local okN, v = pcall(require("src.colosseum.field.FieldNames").vars, self.f, self.speaker, self.msgCodes)
  if okN and v then vars = v end
  self.speaker, self.msgCodes = nil, nil
  local pages = Msg.pages(s, vars)
  if #pages == 0 then return false end
  self.box = { pages = pages, page = 1, shown = 0, id = id, speaker = speaker, onClose = onClose }
  self.talks = (self.talks or 0) + 1
  return true
end

-- A pressed in the field
function E:pressA()
  if self.phase then return true end
  if self.box then return self:advance() end
  local cut = self.f.scripts and self.f.scripts.cut
  if cut and cut.locked then return true end -- round 7: a scene runs
  local n = self:facingNpc()
  local sc = self.f.scripts
  if n and sc and sc:hasTalk(n) then
    -- round 6: the row's function runs (ScriptVM): branches by the story flags
    local p = self.f.player
    n.homeFacing = n.homeFacing or n.facing
    n.facing = math.deg(math.atan2(p.x - n.x, p.z - n.z))
    self.talkNpc = n
    sc:talkTo(n)
    return true
  end
  if n and n.source and n.source.msg then
    -- turn to face Wes
    local p = self.f.player
    n.facing = math.deg(math.atan2(p.x - n.x, p.z - n.z))
    self.talkNpc = n
    return self:openText(n.source.msg, n)
  end
  -- a press-A trigger plane next to Wes (signs, shelves, TVs)
  local p = self.f.player
  local near = self.f.coll and self.f.coll:triggers(p.x, p.y, p.z, p.radius + 6, p.height) or {}
  -- round 7: the press-A planes of slot 4 (FieldPress: id in the high half) first
  local pressed = {}
  for _, id in ipairs(require("src.colosseum.field.FieldPress").near(self.f.coll, p.x, p.y, p.z, p.radius + 8, p.height)) do
    pressed[#pressed + 1] = { id = id }
  end
  for _, t in ipairs(near) do pressed[#pressed + 1] = t end
  do local np = #pressed - #near; local ok, o = pcall(require("src.colosseum.field.Press23").order, self.f, pressed, np); if ok and o then pressed = o end end -- round 23: the plane Wes faces first
  near = pressed
  for _, t in ipairs(near) do
    for _, k in ipairs(self:links(self.f.rec)) do
      if k.t == t.id and k.m == 3 and k.k == "message" then return self:openText(k.msg) end
      -- round 7: the PC (common function 0x0D: FieldShop)
      local shop = self.f.scripts and self.f.scripts.shop
      if k.t == t.id and k.m == 3 and k.k == "common" and shop and k.fn == shop.COMMON_PC then return shop:openPC() end
      if k.t == t.id and k.m == 3 and k.k == "script" and self.f.scripts and self.f.scripts:runFunction(k.fn, "pressA", k.p) then
        return true
      end
    end
  end
  return false
end

local function pageLen(pg)
  local n = 0
  for _, l in ipairs(pg) do n = n + #l end
  return n
end

function E:updateBox(dt)
  local b = self.box
  local total = pageLen(b.pages[b.page])
  if b.shown < total then b.shown = math.min(total, b.shown + dt * E.CPS) end
end

function E:boxDone()
  local b = self.box
  return b and b.shown >= pageLen(b.pages[b.page])
end

function E:advance()
  local b = self.box
  if not b then return false end
  if not self:boxDone() then b.shown = pageLen(b.pages[b.page]); return true end
  if b.page < #b.pages then b.page, b.shown = b.page + 1, 0; return true end
  self:closeBox()
  return true
end

-- round 6: closing a box resumes the script that showed it; the last page
-- stays up under a YES / NO choice that follows
function E:closeBox()
  local b = self.box
  if not b then return end
  self.box = nil
  self.lastPage = b.pages[#b.pages]
  if b.onClose then b.onClose() end
end

-- ---- input -----------------------------------------------------------------------
E.A_KEYS = { ["return"] = true, space = true, z = true, kpenter = true }

function E:keypressed(key)
  if self.choiceBox or self.map then return self:menuKey(key) end
  if E.A_KEYS[key] then self:pressA(); return true end
  if self.box and (key == "escape" or key == "backspace" or key == "x") then self:closeBox(); return true end
  return self:busy()
end

function E:gamepadpressed(b)
  if self.choiceBox or self.map then
    local map = { a = "return", b = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" } -- r41: left / right as the keys
    if not map[b] then return true end -- r41: other pad buttons do nothing here (the raw name "x" read as the X key = cancel)
    return self:menuKey(map[b])
  end
  if b == "a" then self:pressA(); return true end
  if self.box and b == "b" then self:closeBox(); return true end
  return self:busy()
end

-- the touch A button (bottom right of the view)
function E:aButton(L)
  do local I = package.loaded["src.colosseum.front.Input13"]; if I and I.overlayShown() then return { x = -9999, y = -9999, w = 0, h = 0, r = 0 } end end -- front r13: the GameCube touch overlay has its own A (this one off screen)
  local r = math.floor(46 * L.u)
  return { x = L.view.x + L.view.w - r * 2.6, y = L.view.y + L.view.h - r * 2.6, w = r * 2, h = r * 2, r = r }
end

function E:touchpressed(L, x, y)
  if self.choiceBox or self.map then return self:menuTouch(L, x, y) end
  local b = self:aButton(L)
  if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h then self:pressA(); return true end
  if self.box then self:pressA(); return true end
  return false
end

-- ---- drawing ---------------------------------------------------------------------
function E:draw(L)
  local g = love.graphics
  local f = self.f
  -- touch A button (phones, or once the screen was touched)
  if love.touch and (#love.touch.getTouches() > 0 or f.stick or (love.system.getOS() == "Android" or love.system.getOS() == "iOS"))
    and (f.stick or require("src.colosseum.ColoInput9").touchUi())
    and not (function() local HB = package.loaded["src.colosseum.plus.ux.HudBlock"]; return HB and HB.overlayHold and HB.overlayHold() end)() then -- road9: hidden while a pad / the keyboard is in use (ColoInput9) -- hud3: and under a full-screen menu
    local b = self:aButton(L)
    g.setColor(1, 1, 1, 0.16)
    g.circle("fill", b.x + b.r, b.y + b.r, b.r)
    g.setColor(1, 1, 1, 0.55)
    g.circle("line", b.x + b.r, b.y + b.r, b.r)
    g.setFont(f:font(20 * L.u))
    g.printf("A", b.x, b.y + b.r - f:font(20 * L.u):getHeight() / 2, b.w, "center")
  end
  if self.box then self:drawBox(L) end
  if self.choiceBox or self.map then self:drawMenus(L) end
  if self.note then
    local fn = f:font(15 * L.u)
    g.setFont(fn)
    local w = 0
    for _, l in ipairs(self.note) do w = math.max(w, fn:getWidth(l)) end
    local x, y = L.view.x + (L.view.w - w) / 2 - 12 * L.u, L.view.y + L.view.h * 0.12
    g.setColor(0, 0, 0, 0.7)
    g.rectangle("fill", x, y, w + 24 * L.u, #self.note * fn:getHeight() + 16 * L.u, 8, 8)
    g.setColor(1, 1, 1, 1)
    for i, l in ipairs(self.note) do g.print(l, x + 12 * L.u, y + 8 * L.u + (i - 1) * fn:getHeight()) end
  end
  if self.fade > 0 then
    g.setColor(0, 0, 0, self.fade)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  end
  g.setColor(1, 1, 1, 1)
end

require("src.colosseum.field.FieldMenus")(E)

-- the first n bytes of a UTF-8 line, never ending inside a sequence
function E.cut(l, n)
  if n >= #l then return l end
  local i = math.max(0, math.floor(n))
  while i > 0 do
    local b = l:byte(i + 1)
    if b and b >= 0x80 and b < 0xC0 then i = i - 1 else break end
  end
  return l:sub(1, i)
end

-- a two-tone box at the bottom: up to three lines, a "next" arrow
function E:drawBox(L)
  local g = love.graphics
  local b = self.box
  local fn = self.f:font(20 * L.u)
  local pad = 18 * L.u
  local lh = fn:getHeight() * 1.25
  local w = math.min(L.view.w - 32 * L.u, 900 * L.u)
  local lines = b.pages[b.page]
  local h = pad * 2 + math.max(2, #lines) * lh
  local x = L.view.x + (L.view.w - w) / 2
  local y = L.view.y + L.view.h - h - 16 * L.u
  g.setColor(0.08, 0.1, 0.16, 0.92)
  g.rectangle("fill", x, y, w, h, 12 * L.u, 12 * L.u)
  g.setColor(0.55, 0.72, 0.95, 1)
  g.setLineWidth(math.max(1, 2 * L.u))
  g.rectangle("line", x + 3 * L.u, y + 3 * L.u, w - 6 * L.u, h - 6 * L.u, 10 * L.u, 10 * L.u)
  g.setLineWidth(1)
  g.setFont(fn)
  g.setColor(1, 1, 1, 1)
  local left = math.floor(b.shown)
  for i, l in ipairs(lines) do
    g.print(E.cut(l, left), x + pad, y + pad + (i - 1) * lh)
    left = left - #l
    if left <= 0 then break end
  end
  if self:boxDone() then
    local t = love.timer.getTime()
    local ax, ay = x + w - pad * 1.6, y + h - pad * 1.1 + math.sin(t * 6) * 2 * L.u
    g.setColor(1, 0.85, 0.4, 1)
    g.polygon("fill", ax - 7 * L.u, ay - 5 * L.u, ax + 7 * L.u, ay - 5 * L.u, ax, ay + 4 * L.u)
  end
  g.setColor(1, 1, 1, 1)
end

-- one HUD line for Field:drawHud
function E:hudLine()
  local lw = self.lastWarp
  local field = self.f.rec and self.f.rec.field or {}
  local nl = 0
  for _, k in ipairs(field.links or {}) do if k.k == "warp" and k.to then nl = nl + 1 end end
  return ("room id %s  door links %d  warps %d%s  talks %d"):format(tostring(field.rid or "-"), nl, self.warps or 0,
    lw and ("  last %s -> %s e%d (%.0f ms)"):format(lw.from, lw.to, lw.entry or 0, lw.ms or 0) or "", self.talks or 0)
end

-- round 9: the menus in the game's own art when the cache has it (FieldSkin)
require("src.colosseum.field.FieldSkin").events(E)
pcall(function() require("src.colosseum.field.UiFx1Msg").install(E) end) -- uifx1: the talk box = window 0x40's shade, YES / NO = window 0x12 (field/UiFx1Msg)

return E
