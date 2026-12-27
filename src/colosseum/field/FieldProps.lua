-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROOM PROPS AND DOORS IN THE FIELD (round 8), for field/Field.
--
-- The cache keeps a room's animated props apart from the static room
-- (RoomProps, cacheVersion 7): each one is a small skinned model with its
-- own clips. Here every prop is an actor at the room's origin (its joints
-- carry the placement) that rests in its bind pose and is posed only while
-- a clip plays.
--
-- DOORS: the room's door rows (common_rel's interaction table, method 2
-- "come near", common function 5 = open door N: RoomLinks) name a trigger
-- plane; the door's prop is the one nearest that plane (RoomProps.nearest).
-- A door has clip 1 = open, clip 2 = close (19-20 frames). It opens while
-- the player stands within OPEN_R of the plane and closes past CLOSE_R -
-- walking through it into the warp plane behind shows it open. Scripts
-- drive doors with native 96 (room, door, state): 0 opens and holds it
-- open, 2 closes it (and gives it back to the player's approach), 1 locks it
-- shut, 3 unlocks it (**unverified**: 1 / 3 read from where the scripts
-- use them: on arrival from a room, after a story flag). Native 97 (room,
-- prop, frame, ?, ?) sets a non-door prop's frame (casino, tower, subway:
-- **unverified**, kept as a log).

local Actor = require("src.colosseum.field.FieldActor")
local RoomProps = require("src.colosseum.RoomProps")

local P = {}
P.__index = P

P.OPEN_R, P.CLOSE_R = 30, 40
P.OPEN_CLIP, P.CLOSE_CLIP = 1, 2
P.N = { DOOR = 96, PROP = 97, SOUND = 95 }

function P.new(field)
  return setmetatable({ f = field, list = {}, doors = {}, stats = { opened = 0, closed = 0, scripted = 0 } }, P)
end

-- after the room's models are loaded (Field:loadRoom)
function P:load(rec)
  local f = self.f
  self.list, self.doors, self.unmatched = {}, {}, 0
  for _, pr in ipairs(rec.props or {}) do
    if pr.file and pr.anim then
      local m = Actor.model(f, pr)
      if m.mesh and m.mesh.skin and m.anims then
        local a = Actor.new(m, nil, 0, 0, 0, 0)
        -- (false, not nil: FieldActor.clip is also the class function)
        a.clip, a.clipIx, a.frame, a.role = false, nil, 0, "prop"
        a.prop, a.state = pr, "closed"
        self.list[#self.list + 1] = a
      end
    end
  end
  -- door rows -> their trigger plane -> the nearest prop
  local trig = f.triggerList or {}
  local props = {}
  for i, a in ipairs(self.list) do props[i] = a.prop end
  for _, k in ipairs(rec.field and rec.field.links or {}) do
    if k.k == "door" and k.door and not self.doors[k.door] then
      local t = trig[k.t]
      local c = t and t.center
      local ix = c and RoomProps.nearest(props, c[1], c[2], c[3])
      if ix then
        local a = self.list[ix]
        a.door = k.door
        self.doors[k.door] = { a = a, x = c[1], y = c[2], z = c[3], t = k.t }
      else self.unmatched = self.unmatched + 1 end
    end
  end
  pcall(function() require("src.colosseum.models.Ambient").load(self, rec) end) -- models: the room's moving parts (rec.ambient)
end

function P:release()
  self.list, self.doors = {}, {}
  pcall(function() require("src.colosseum.models.Ambient").release(self) end) -- models
end

-- ---- clips -----------------------------------------------------------------------------
function P:play(a, clipIx, after)
  local c = Actor.clip(a.m, clipIx)
  if not c then a.clip = false; a.state = after; return end
  a.clip, a.clipIx, a.frame, a.after = c, clipIx, 0, after
end

function P:open(a)
  if a.state == "open" or a.state == "opening" then return end
  a.state = "opening"
  self.stats.opened = self.stats.opened + 1
  self:play(a, P.OPEN_CLIP, "open")
end

function P:close(a)
  if a.state == "closed" or a.state == "closing" then return end
  a.state = "closing"
  self.stats.closed = self.stats.closed + 1
  self:play(a, P.CLOSE_CLIP, "closed")
end

function P:update(dt)
  if self.ambient then require("src.colosseum.models.Ambient").update(self, dt) end -- models
  local p = self.f.player
  for _, d in pairs(self.doors) do
    local a = d.a
    if p and not a.locked and not a.held then
      local dx, dz = p.x - d.x, p.z - d.z
      local dist = math.sqrt(dx * dx + dz * dz)
      if dist <= P.OPEN_R and math.abs(p.y - d.y) < 30 then self:open(a)
      elseif dist > P.CLOSE_R then self:close(a) end
    end
  end
  for _, a in ipairs(self.list) do
    local c = a.clip
    if c then
      local last = math.max(0, c.frames - 1)
      a.frame = math.min(last, a.frame + dt * Actor.FPS)
      if a.frame >= last then
        a.state = a.after or a.state
        -- closed = the bind pose: nothing to pose any more
        if a.state == "closed" then a.clip = false; a.frame = 0 end
      end
    end
  end
end

-- xdch25: XD ONLY (an XD field: f.scripts is an XdFieldScripts): the room's moving parts (models/Ambient - its big sets)
-- are drawn BEFORE the prop sets, as parts of the room. GATEON PORT (M6_out): big set 12 (the basin's walls down to
-- y -130 + a black vertex-alpha sheet, mat 52) drawn after prop set 10's translucent basin water painted its opaque walls
-- and its dark sheet over the water - the basin walls showed through and a dark wedge lay over the water / pier (not in
-- Dolphin). P.AMB_FIRST25 = false (or XDCH25AMB=0) = before. Colosseum keeps its order.
P.AMB_FIRST25 = not (os.getenv and os.getenv("XDCH25AMB") == "0")
local function xdField25(f)
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return f ~= nil and f.scripts ~= nil and XS ~= nil and getmetatable(f.scripts) == XS
end
P.xdField25 = xdField25

function P:draw(vp, view, opts)
  local n = 0
  local amb25 = self.ambient and P.AMB_FIRST25 and xdField25(self.f) -- xdch25
  if amb25 then n = n + require("src.colosseum.models.Ambient").draw(self, vp, view, opts) end -- xdch25: the room's big sets first (XD)
  for _, a in ipairs(self.list) do n = n + (a:draw(vp, view, opts) or 0) end
  if self.ambient and not amb25 then n = n + require("src.colosseum.models.Ambient").draw(self, vp, view, opts) end -- models; xdch25: Colosseum / switch off: after the props, as before
  return n
end

-- ---- natives ---------------------------------------------------------------------------
local function num(v) return type(v) == "number" and v or 0 end

function P:natives(t, log)
  local selfRef = self
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(P.N.DOOR, function(_, _, a)
    local door, state = num(a[3]), num(a[4])
    selfRef.stats.scripted = selfRef.stats.scripted + 1
    local d = selfRef.doors[door]
    if not d then
      if log then log(("door %d (state %d): no prop in this room"):format(door, state)) end
      return 0
    end
    local pa = d.a
    if state == 0 then pa.held = true; selfRef:open(pa)
    elseif state == 2 then pa.held = nil; selfRef:close(pa)
    elseif state == 1 then pa.locked = true; pa.held = nil; selfRef:close(pa)
    elseif state == 3 then pa.locked = nil end
    return 0
  end)
  h(P.N.PROP, function(_, _, a)
    selfRef.propCalls = (selfRef.propCalls or 0) + 1
    if log and selfRef.propCalls <= 3 then log(("prop %d frame %s (native 97: not drawn yet)"):format(num(a[3]), tostring(a[4]))) end
    return 0
  end)
end

function P:hudLine()
  local n = 0
  for _ in pairs(self.doors) do n = n + 1 end
  local open = 0
  for _, d in pairs(self.doors) do if d.a.state ~= "closed" then open = open + 1 end end
  return ("props %d  doors %d (open %d, unmatched %d)  opened %d  closed %d  scripted %d"):format(#self.list, n, open,
    self.unmatched or 0, self.stats.opened, self.stats.closed, self.stats.scripted)
end

pcall(function() require("src.colosseum.models.PropAnim").install(P) end) -- models r5: small sets loop clip 1, doors by set index + the row's clips at 0.5 a tick, native 97 (models/PropAnim)

return P
