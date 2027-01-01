-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: ORIGINAL-GEOMETRY ROOMS (COLOSSEUM_PLUS.md 16.5).
--
-- A + room with `ground = { kind = "hall" | "canyon" | "cave", x0, z0, x1, z1,
-- walls = { { x0, z0, x1, z1, h? }, ... }, plates? }` keeps its base disc room
-- only for the field's setup (as the road rooms do) and swaps in, while it is
-- loaded:
--   * the room mesh  -> original floor + strata walls built from boxes here
--     (HmModels' builder, the clean-remaster palette of 15.9.2);
--   * the collision  -> a small object with FieldCollision's methods
--     (floorAt: a flat floor; pushWalls: the walls as boxes + the obstacle
--     colliders that `hm/HmObstacles` switches on and off; no disc triggers);
--   * the light      -> an original light record (day sky for a canyon, a
--     dim lamp set for a hall, near black for a cave) handed to the gfx
--     pipeline for this room only;
--   * the draw       -> Field.draw3d's order (room, actors, Wes, partner),
--     then the DARKNESS of a `dark` room (FLASH) on the 3D canvas, so the
--     message boxes stay above it.
-- The next room load restores the field (the room object is released).

local Models = require("src.colosseum.plus.hm.HmModels")

local G = {}
G.state = nil
G.stats = { enters = 0, exits = 0 }
G.WALL_H = { hall = 34, canyon = 70, cave = 46 }
G.PERIM = 24   -- perimeter wall thickness

-- ---- collision -----------------------------------------------------------------------------
local C = {}
C.__index = C

-- round 9 (user observation 2026-12-16, the game's own interiors): the SOUTH side of an interior - the
-- camera side - is not a full wall: a LOW cut wall (`south.h`, the disc rooms show only its foot) with the
-- room's way in / out as an open DOORWAY in it (`south.gaps = { { x0, x1 } }`) and a short floor PORCH beyond it
-- that runs into the dark (`south.porch` u), where the exit trigger stands. A canyon (outdoors) keeps its walls.
-- Returns the south record of a ground def (nil = a full south wall, the round-7/8 layout).
function G.south(def)
  local s = def.south
  if s == false or s == nil or def.kind == "canyon" then return nil end
  if s == true then s = {} end
  return { h = s.h or 9, gaps = s.gaps or {}, porch = s.porch or 28, up = s.up } -- cpmap6: up = its porch is steps UP (hm/HmDress)
end
-- the south wall's pieces between the doorways: { x0, x1 } list
function G.southPieces(def, so)
  local P = G.PERIM
  local pieces, x = {}, def.x0 - P
  local gaps = {}
  for _, g in ipairs(so.gaps) do gaps[#gaps + 1] = { g[1], g[2] } end
  table.sort(gaps, function(a, b) return a[1] < b[1] end)
  for _, g in ipairs(gaps) do
    if g[1] > x then pieces[#pieces + 1] = { x, g[1] } end
    x = math.max(x, g[2])
  end
  if def.x1 + P > x then pieces[#pieces + 1] = { x, def.x1 + P } end
  return pieces, gaps
end

function G.newColl(def)
  local self = setmetatable({ boxes = {}, dyn = {}, circles = {}, queries = 0 }, C)
  self.bounds = { def.x0, def.z0, def.x1, def.z1 }
  local so = G.south(def)
  if so then
    -- the porch: the bounds reach past the south edge; the low wall's pieces block everywhere but the doorways
    self.bounds[4] = def.z1 + so.porch
    for _, pc in ipairs((G.southPieces(def, so))) do self.boxes[#self.boxes + 1] = { pc[1], def.z1, pc[2], def.z1 + so.porch + G.PERIM } end
  end
  for _, w in ipairs(def.walls or {}) do self.boxes[#self.boxes + 1] = { w[1], w[2], w[3], w[4] } end
  for _, w in ipairs(def.blocks or {}) do self.boxes[#self.boxes + 1] = { w[1], w[2], w[3], w[4] } end -- interiors1c: collision-only blocks (counters' solid bands, assets/Furnish)
  -- round 9: raised LEVELS (ledges / mesa tiers) { x0, z0, x1, z1, h }: a floor at h on top, a wall to
  -- anyone below, a drop nobody walks off (ROCK CLIMB faces are the way up and down)
  self.levels = {}
  for _, l in ipairs(def.levels or {}) do self.levels[#self.levels + 1] = { l[1], l[2], l[3], l[4], l[5] or 30 } end
  -- round 9 (user feedback: verticality): RAMPS / stairs { x0, z0, x1, z1, h0, h1, axis = "z" | "x" } - the floor
  -- rises from h0 at the low coordinate to h1 at the high one; and LIFTS (hm/HmObstacles kind `lift`): moving
  -- levels set every frame through setLift(id, box | nil)
  self.ramps = {}
  for _, r in ipairs(def.ramps or {}) do self.ramps[#self.ramps + 1] = { r[1], r[2], r[3], r[4], r[5] or 0, r[6] or 30, axis = r.axis or "z" } end
  self.lifts = {}
  self.floorMin, self.floorMax = { def.x0, 0, def.z0 }, { def.x1, 0, def.z1 }
  self.relief = def._relief -- polish2: terrain relief (polish/PolishRelief): the ground's own height
  return self
end

function C:setLift(id, box) self.lifts[id] = box end

-- every raised surface: levels, lifts, ramps (fn(surface, kind))
local function eachSurface(self, fn)
  for _, l in ipairs(self.levels) do fn(l, "level") end
  for _, l in pairs(self.lifts or {}) do fn(l, "level") end
  for _, r in ipairs(self.ramps or {}) do fn(r, "ramp") end
end
-- a surface's height at (x, z) (clamped into it)
local function heightOf(s, kind, x, z)
  if kind == "level" then return s[5] end
  local t
  if s.axis == "x" then t = (x - s[1]) / math.max(1e-6, s[3] - s[1]) else t = (z - s[2]) / math.max(1e-6, s[4] - s[2]) end
  t = math.max(0, math.min(1, t))
  return s[5] + (s[6] - s[5]) * t
end
G.heightOf = heightOf
local function inside(s, x, z) return x >= s[1] and x <= s[3] and z >= s[2] and z <= s[4] end

local FLOOR_T = { nx = 0, ny = 1, nz = 0, attr = 0 }
-- the floor under (x, z): the highest surface (level, lift, ramp) at or below yFrom + up (the ground is 0)
function C:floorAt(x, z, yFrom, up)
  self.queries = self.queries + 1
  local best = 0
  if self.relief then best = require("src.colosseum.plus.polish.PolishRelief").floorH(self.relief, x, z) end -- polish2: terrain relief
  local limit = (yFrom or 1e9) + (up or 5)
  eachSurface(self, function(s, kind)
    if inside(s, x, z) then
      local h = heightOf(s, kind, x, z)
      if h <= limit + 1e-4 and h > best then best = h end
    end
  end)
  return best, FLOOR_T
end
G.STEP = 5
function C:triggers() return {} end
function C:triggerList() return {} end
function C:nearestFloor(x, z) return { x, self.relief and require("src.colosseum.plus.polish.PolishRelief").floorH(self.relief, x, z) or 0, z } end -- (polish2: relief)

-- a dynamic collider (an obstacle's): box { x0, z0, x1, z1 } or circle { x, z, r }; nil removes it
function C:setDyn(id, shape) self.dyn[id] = shape end

local function pushBox(b, x, z, r)
  local cx = math.max(b[1], math.min(b[3], x))
  local cz = math.max(b[2], math.min(b[4], z))
  local dx, dz = x - cx, z - cz
  local d2 = dx * dx + dz * dz
  if d2 >= r * r then return x, z end
  if d2 > 1e-8 then
    local d = math.sqrt(d2)
    return cx + dx / d * r, cz + dz / d * r
  end
  -- the centre inside the box: out by the nearest side
  local l, rr, t, bb = x - b[1], b[3] - x, z - b[2], b[4] - z
  local m = math.min(l, rr, t, bb)
  if m == l then return b[1] - r, z elseif m == rr then return b[3] + r, z elseif m == t then return x, b[2] - r end
  return x, b[4] + r
end
G.pushBox = pushBox

local function pushShape(s, x, z, r)
  if not s then return x, z end
  if s.r then
    local dx, dz = x - s.x, z - s.z
    local rr = s.r + r
    local d2 = dx * dx + dz * dz
    if d2 < rr * rr then
      local d = math.sqrt(d2)
      if d < 1e-4 then dx, dz, d = 1, 0, 1 end
      return s.x + dx / d * rr, s.z + dz / d * rr
    end
    return x, z
  end
  return pushBox(s, x, z, r)
end

G.pushShape = pushShape

-- round 7 (art decision 2026-12-16: + rooms on DISC room kits): a disc room's own collision with the
-- obstacles' dynamic colliders on top (gates, rocks, boulders), so obstacles work in any room
function G.proxy(base)
  local P = { hmBase = base, dyn = {}, queries = 0 }
  setmetatable(P, { __index = function(t, k)
    local v = base[k]
    if type(v) == "function" then return function(self, ...) if self == t then return v(base, ...) end return v(self, ...) end end
    return v
  end })
  function P.setDyn(self, id, shape) self.dyn[id] = shape end
  function P.pushWalls(self, x, y, z, r, h, slots)
    x, z = base:pushWalls(x, y, z, r, h, slots)
    for _ = 1, 2 do for _, s in pairs(self.dyn) do x, z = pushShape(s, x, z, r or 4) end end
    return x, z
  end
  function P.clear(self, x, z, r, skip, y)
    local px, pz = base:pushWalls(x, y or 0, z, r, 17)
    if math.abs(px - x) > 0.5 or math.abs(pz - z) > 0.5 then return false end
    local fy, t = base:floorAt(x, z, (y or 0) + 10, 20)
    if not fy then return false end
    for id, s in pairs(self.dyn) do
      if id ~= skip then local nx, nz = pushShape(s, x, z, r); if nx ~= x or nz ~= z then return false end end
    end
    return true
  end
  return P
end

function C:pushWalls(x, y, z, r)
  r = r or 4
  y = y or 0
  for _ = 1, 2 do
    for _, b in ipairs(self.boxes) do x, z = pushBox(b, x, z, r) end
    for _, s in pairs(self.dyn) do x, z = pushShape(s, x, z, r) end
    -- round 9: levels / lifts / ramps - a wall to anyone lower than the surface where he meets it; an edge
    -- holds anyone on top (no drop of more than a step: ROCK CLIMB faces, ramps and lifts are the ways down)
    if #self.levels > 0 or #self.ramps > 0 or next(self.lifts) then
      eachSurface(self, function(s, kind)
        local cx, cz = math.max(s[1], math.min(s[3], x)), math.max(s[2], math.min(s[4], z))
        if heightOf(s, kind, cx, cz) > y + G.STEP then
          if kind == "level" then x, z = pushBox(s, x, z, r)
          elseif inside(s, x, z) then
            -- (a ramp met from below its surface: out by its long sides only - the low end is the way on)
            x, z = pushBox(s, x, z, r)
          end
        end
      end)
      if y > G.STEP then
        local h = self:floorAt(x, z, y, G.STEP)
        if h < y - G.STEP then
          local bx, bz, bd
          eachSurface(self, function(s, kind)
            local cx, cz = math.max(s[1] + r, math.min(s[3] - r, x)), math.max(s[2] + r, math.min(s[4] - r, z))
            if math.abs(heightOf(s, kind, cx, cz) - y) <= G.STEP + 0.5 then
              local d = (cx - x) ^ 2 + (cz - z) ^ 2
              if not bd or d < bd then bx, bz, bd = cx, cz, d end
            end
          end)
          if bx then x, z = bx, bz end
        end
      end
    end
  end
  local b = self.bounds
  x = math.max(b[1] + r, math.min(b[3] - r, x))
  z = math.max(b[2] + r, math.min(b[4] - r, z))
  return x, z
end

-- is a circle at (x, z) clear of walls / bounds / dynamic colliders (but `skip`)?
function C:clear(x, z, r, skip, y)
  local b = self.bounds
  if x - r < b[1] or x + r > b[3] or z - r < b[2] or z + r > b[4] then return false end
  for _, l in ipairs(self.levels or {}) do
    if l[5] > (y or 0) + G.STEP then local nx, nz = pushBox(l, x, z, r); if nx ~= x or nz ~= z then return false end end
  end
  for _, l in pairs(self.lifts or {}) do
    if math.abs(l[5] - (y or 0)) > G.STEP then local nx, nz = pushBox(l, x, z, r); if nx ~= x or nz ~= z then return false end end
  end
  for _, w in ipairs(self.boxes) do
    local nx, nz = pushBox(w, x, z, r)
    if nx ~= x or nz ~= z then return false end
  end
  for id, s in pairs(self.dyn) do
    if id ~= skip then
      local nx, nz = pushShape(s, x, z, r)
      if nx ~= x or nz ~= z then return false end
    end
  end
  return true
end
G.Coll = C

-- ---- geometry ---------------------------------------------------------------------------------
local PAL = Models.PAL
G.LOOKS = {
  hall = { floorA = { 196, 178, 150 }, floorB = { 182, 162, 134 }, wall = { 201, 164, 124 }, wallB = { 178, 140, 104 }, trim = { 120, 92, 70 },
    clear = { 0.015, 0.012, 0.01 } }, -- round 9: the dark beyond an interior's open south side (the disc's look)
  canyon = { floorA = { 217, 185, 138 }, floorB = { 199, 162, 122 }, wall = { 178, 96, 62 }, wallB = { 201, 128, 90 }, trim = { 142, 74, 51 },
    clear = nil },
  cave = { floorA = { 96, 82, 72 }, floorB = { 84, 72, 64 }, wall = { 92, 72, 60 }, wallB = { 76, 60, 52 }, trim = { 60, 48, 42 },
    clear = { 0.02, 0.02, 0.025 } },
}

-- strata wall box (bands alternate, the top inset a little)
local function strata(B, look, x0, z0, x1, z1, h)
  local bands = math.max(2, math.floor(h / 12))
  local cx, cz, hw, hd = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2
  for i = 0, bands - 1 do
    local y0, y1 = i * h / bands, (i + 1) * h / bands
    local inset = (i % 2) * 0.8
    Models.box(B, cx, cz, y0, y1, math.max(0.5, hw - inset), math.max(0.5, hd - inset), i % 2 == 0 and look.wall or look.wallB)
  end
  Models.box(B, cx, cz, h, h + 1.5, hw + 0.6, hd + 0.6, look.trim)
end

-- world-projected texture coordinates for the kit's textures (one repeat per G.KIT_TILE u)
G.KIT_TILE = 96
local function uvFloor(p) return p[1] / G.KIT_TILE, p[3] / G.KIT_TILE end
local function uvWall(p, nx, ny, nz)
  if math.abs(ny) > 0.6 then return p[1] / G.KIT_TILE, p[3] / G.KIT_TILE end
  local u = math.abs(nx) > math.abs(nz) and p[3] or p[1]
  return u / G.KIT_TILE, -p[2] / G.KIT_TILE
end
-- textured surfaces take near-white vertex colours (the texture carries the look; a slight value step stays)
G.KIT_LOOK = { floorA = { 236, 236, 236 }, floorB = { 222, 222, 222 }, wall = { 236, 236, 236 }, wallB = { 214, 214, 214 }, trim = { 180, 180, 180 } }

-- the room's mesh buffer(s) from its ground def; kit = true: the walls go to a second buffer (W)
function G.buildBuffer(def, kit, rects)
  local look = G.LOOKS[def.kind or "hall"] or G.LOOKS.hall
  if kit then local l = {}; for k, v in pairs(look) do l[k] = v end; for k, v in pairs(G.KIT_LOOK) do l[k] = v end; look = l end
  local B = Models.buf()
  local W = B
  if kit then B.uv = uvFloor; W = Models.buf(); W.uv = uvWall; B.rect = rects and rects.floor; W.rect = rects and rects.wall end
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  -- floor: plates (a hall) or a broken grid (canyon / cave), 32 u tiles with a value step
  local T = def.tile or 32
  local nx, nz = math.ceil((x1 - x0) / T), math.ceil((z1 - z0) / T)
  for i = 0, nx - 1 do
    for j = 0, nz - 1 do
      local ax, az = x0 + i * T, z0 + j * T
      local bx, bz = math.min(x1, ax + T), math.min(z1, az + T)
      local c = ((i + j) % 2 == 0) and look.floorA or look.floorB
      if def.kind ~= "hall" then
        -- canyon / cave: no checker - one ground colour with a soft value noise per tile
        local n = math.sin(i * 12.9898 + j * 78.233) * 43758.5453
        n = n - math.floor(n)
        local a, b = look.floorA, look.floorB
        c = { a[1] + (b[1] - a[1]) * n * 0.6, a[2] + (b[2] - a[2]) * n * 0.6, a[3] + (b[3] - a[3]) * n * 0.6 }
      end
      Models.quad(B, { ax, 0, bz }, { bx, 0, bz }, { bx, 0, az }, { ax, 0, az }, 0, 1, 0, c)
    end
  end
  -- plates (decor: a dais, a mat, a rail) { x0, z0, x1, z1, h, colour name }
  for _, p in ipairs(def.plates or {}) do
    local c = PAL[p[6] or "stone"] or PAL.stone
    Models.box(W, (p[1] + p[3]) / 2, (p[2] + p[4]) / 2, 0, p[5] or 0.6, (p[3] - p[1]) / 2, (p[4] - p[2]) / 2, c)
  end
  -- the perimeter + the inner walls
  local h = def.wallH or G.WALL_H[def.kind or "hall"] or 34
  local P = def.perim or G.PERIM -- interiors1: thin drawn walls (collision keeps PERIM)
  strata(W, look, x0 - P, z0 - P, x1 + P, z0, h)
  local so = G.south(def)
  if so then
    -- round 9: the low cut south wall with its doorways, and the porch floor through each doorway
    for _, pc in ipairs((G.southPieces(def, so))) do strata(W, look, pc[1], z1, pc[2], z1 + P, so.h) end
    for _, g in ipairs(so.gaps) do Models.quad(B, { g[1], 0, z1 + so.porch }, { g[2], 0, z1 + so.porch }, { g[2], 0, z1 }, { g[1], 0, z1 }, 0, 1, 0, look.floorB) end
  else
    strata(W, look, x0 - P, z1, x1 + P, z1 + P, def.southH or h) -- polish7: `southH` = a lower camera-side wall (a parapet, not a 56 u slab)
  end
  strata(W, look, x0 - P, z0, x0, z1, h)
  strata(W, look, x1, z0, x1 + P, z1, h)
  for _, w in ipairs(require("src.colosseum.plus.polish.PolishEdge").drawWalls(def, true)) do strata(W, look, w[1], w[2], w[3], w[4], w[5] or h) end -- polish8: drawn through the camera cut (polish/PolishEdge.drawWalls)
  pcall(function() require("src.colosseum.plus.polish.PolishSculpt").toBuffer(def, W, look) end) -- polish12: the shape builder's rock as one sculpted surface (polish/PolishSculpt)
  if not def.noLevelDraw then for _, l in ipairs(def.levels or {}) do strata(W, look, l[1], l[2], l[3], l[4], l[5] or 30) end end -- round 9; kyogre9: an ocean room's smooth tier tops draw instead (ocean/OceanShape smoothTops)
  for _, r in ipairs(def.ramps or {}) do -- round 9: ramps as flights of stairs
    local axis = r.axis or "z"
    local len = axis == "x" and (r[3] - r[1]) or (r[4] - r[2])
    local n = math.max(2, math.floor(len / 8 + 0.5))
    for k = 0, n - 1 do
      local a0, a1 = len * k / n, len * (k + 1) / n
      local hk = (r[5] or 0) + ((r[6] or 30) - (r[5] or 0)) * (k + 0.5) / n
      local bx0, bz0, bx1, bz1 = r[1], r[2], r[3], r[4]
      if axis == "x" then bx0, bx1 = r[1] + a0, r[1] + a1 else bz0, bz1 = r[2] + a0, r[2] + a1 end
      if hk > 0.3 and r.draw ~= false then Models.box(W, (bx0 + bx1) / 2, (bz0 + bz1) / 2, 0, hk, (bx1 - bx0) / 2, (bz1 - bz0) / 2, look.trim) end -- cpol4: draw = false = a stair model's ramp
    end
  end
  -- a canyon's rim: rougher blocks along the top of the long walls
  if def.kind == "canyon" then
    for z = z0, z1 - 40, 40 do
      Models.box(W, x0 - P / 2, z + 20, h, h + 8 + (z % 3) * 3, P / 2 + 3, 16, PAL.rockDark, 0.1)
      Models.box(W, x1 + P / 2, z + 20, h, h + 6 + (z % 5) * 2, P / 2 + 3, 16, PAL.rockDark, -0.1)
    end
  end
  return B, look, (W ~= B) and W or nil
end

-- ---- the light -------------------------------------------------------------------------------
function G.light(kind)
  if kind == "canyon" then
    local RP = require("src.colosseum.plus.road.RoadPatch")
    local l = RP.lightAt((RP.clockMinutes()))
    return l, RP.gfxRec(l)
  end
  local amb = kind == "cave" and { 0.44, 0.41, 0.40 } or { 0.46, 0.43, 0.40 }
  local inf = kind == "cave" and { { 0.2, 0.9, 0.3, 0.32, 0.30, 0.28 } } or { { 0.3, 0.85, 0.42, 0.62, 0.58, 0.52 } }
  local lights = { amb = amb, inf = inf }
  local l = { phase = "indoor", lights = lights, sky = { 0, 0, 0 }, low = { 0, 0, 0 } }
  return l, { amb = { amb[1], amb[2], amb[3] }, inf = { { inf[1][1], inf[1][2], inf[1][3], inf[1][4], inf[1][5], inf[1][6] } }, pts = {}, spots = {},
    fog = { start = 900, stop = 2400, 0.05, 0.05, 0.06 }, plusHm = true }
end

-- plus12: a room's own light record over the kind's: ground.light = { amb = { r, g, b }, inf = { { dx, dy, dz, r, g, b } },
-- pts = { { x, y, z, r, g, b, k = { k0, k1, k2 } } }?, fog = { start, stop, r, g, b }? } (the Ember Station's warm hall)
function G.lightOf(def, light, gfx)
  local L = def.light
  if type(L) ~= "table" then return light, gfx end
  local amb = L.amb or (light and light.lights and light.lights.amb) or { 0.46, 0.43, 0.40 }
  local inf = L.inf or (light and light.lights and light.lights.inf) or {}
  local l2 = {}
  for k, v in pairs(light or {}) do l2[k] = v end
  l2.lights = { amb = { amb[1], amb[2], amb[3] }, inf = inf }
  local g2 = {}
  for k, v in pairs(gfx or {}) do g2[k] = v end
  g2.amb = { amb[1], amb[2], amb[3] }
  g2.inf = {}
  for i, l in ipairs(inf) do g2.inf[i] = { l[1], l[2], l[3], l[4], l[5], l[6] } end
  g2.pts = {}
  for i, p in ipairs(L.pts or {}) do g2.pts[i] = { p[1], p[2], p[3], p[4], p[5], p[6], k = p.k or { 1, 0.004, 0.00012 } } end
  if L.fog then g2.fog = { start = L.fog[1], stop = L.fog[2], L.fog[3], L.fog[4], L.fog[5] } end
  return l2, g2
end

function G.installGfx()
  local ok, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  if not ok or type(GL) ~= "table" or GL._plusHm then return end
  GL._plusHm = true
  local o = GL.forOwner
  function GL.forOwner(owner, kind, ...)
    local st = G.state
    if st and st.gfx and kind == "field" and (owner == st.f or (type(owner) == "table" and owner.f == st.f)) then return st.gfx end
    return o(owner, kind, ...)
  end
end

-- ---- enter / exit / tick ------------------------------------------------------------------------
function G.enter(session, f)
  local def = f.rec.plusRoom.ground
  pcall(function() require("src.colosseum.plus.polish.PolishRelief").enter(f.rec.plusRoom) end) -- polish2: terrain relief bound before the mesh / collision
  local t0 = love.timer.getTime()
  local st = { f = f, rec = f.rec, def = def, session = session }
  -- the ORRE LOOK: the kit room's own floor / wall textures by reference (hm/HmKit), read before the
  -- base room's mesh is released
  local kitTex = (not def.dress) and def.kit and require("src.colosseum.plus.hm.HmKit").textures(f, def.kit) or nil
  st.kitTex = kitTex
  local B, look, W = G.buildBuffer(def, kitTex ~= nil, kitTex and { floor = kitTex.floorRect, wall = kitTex.wallRect })
  st.look = look
  local mesh, why
  -- round 8: a CURATED dress (hm/HmDress: one disc atlas sub-rectangle per surface, by reference)
  local dressed = false
  if def.dress then
    local okD, parts, tris, dwhy = pcall(G.dressParts, f, def)
    if okD and parts then
      pcall(function() require("src.colosseum.plus.polish.OneSide1").parts(parts, def) end) -- cptc1: walls / overhangs / rock seen from their own side only (polish/OneSide1)
      local okM, m2 = pcall(require("src.colosseum.plus.hm.HmDress").mesh, f, parts)
      if okM and m2 then mesh, dressed = m2, true; st.dressTris = tris; st.dressWhy = dwhy end
      if not okM then st.dressWhy = tostring(m2) end
    else st.dressWhy = okD and tostring(dwhy) or tostring(parts) end
    pcall(function() require("src.core.Logger").info("colosseum+ ground dress %s: %s %s", tostring(f.rec.name), dressed and "ok" or "FAILED", tostring(st.dressWhy)) end)
  end
  -- round 8: the room's gate barriers wear its plate (else wall) sub-texture (HmModels.GATE_SKIN)
  Models.GATE_SKIN = nil
  if dressed and def.dress then
    local D = require("src.colosseum.plus.hm.HmDress")
    local gs = D.resolve(f, def.dress.plate or def.dress.wall)
    Models.GATE_SKIN = gs
  end
  if dressed then
    -- (the colour buffers above only give the look record)
  elseif kitTex then
    local Cmdl = require("src.colosseum.CmdlFormat")
    local bytes = Cmdl.build({ meshes = {
      { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = kitTex.floor, wrapS = 1, wrapT = 1 } },
      { verts = W.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = kitTex.wall, wrapS = 1, wrapT = 1 } },
    } }, function(t) return t and t.name or nil end)
    local okM, m2 = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes, f.texCache)
    mesh, why = okM and m2 or nil, not okM and tostring(m2) or nil
    pcall(function() require("src.core.Logger").info("colosseum+ ground kit %s: floor %s (%s) wall %s (%s)", tostring(kitTex.room), tostring(kitTex.floor), tostring(kitTex.from and kitTex.from.floor), tostring(kitTex.wall), tostring(kitTex.from and kitTex.from.wall)) end)
  else
    mesh, why = Models.mesh(B)
  end
  if not mesh then error("ground mesh: " .. tostring(why)) end
  st.mesh = mesh
  st.tris = (B.n + (W and W.n or 0)) / 36
  st.coll = G.newColl(def)
  st.light, st.gfx = G.light(def.kind)
  if def.light then st.light, st.gfx = G.lightOf(def, st.light, st.gfx) end -- plus12: a room's own light (the Ember Station's warm hall)
  if f.rec.plusRoom.underwater then st.light, st.gfx = require("src.colosseum.plus.hm.HmUnderwater").light(f.rec.plusRoom) --[[ under1 ]] end -- round 8
  st.orig = { draw3d = rawget(f, "draw3d") }
  if f.room then pcall(f.room.release, f.room) end
  f.room = {
    hmGround = true,
    draw = function(_, vp, opts)
      if st.roundHide then return 0 end -- cpaerie2c: a round room (plus/aerie/AerieRound) draws its own floor + walls
      local o = {}
      for k, v in pairs(opts or {}) do o[k] = v end
      o.lights = o.lights or (st.light and st.light.lights)
      local B1r = package.loaded["src.colosseum.plus.render.Batch1"]; local rm = B1r and B1r.roomMesh and B1r.roomMesh(mesh) -- batch2: the ground's chunk parts merged (plus/render/Batch1.roomMesh; nil = as before)
      return (rm or mesh):draw(vp, o) or 0 -- batch2
    end,
    release = function() local B1r = package.loaded["src.colosseum.plus.render.Batch1"]; if B1r and B1r.roomRelease then pcall(B1r.roomRelease, mesh) end; pcall(mesh.release, mesh) end, -- batch2: + the merged copy
    parts = {},
  }
  f.occ = nil
  -- round 8: the base room's own props / doors do not belong here (the + room's game doors are added by hm/HmDoor)
  if f.props then f.props.list, f.props.doors, f.props.ambient = {}, {}, nil end
  f.coll = st.coll
  f.triggerList = {}
  f.touching = {}
  f.far = 3000
  f.draw3d = G.draw3d
  G.installGfx()
  -- the field spawned Wes on the BASE room's floor (its collision had no floor at our entry): spawn
  -- him again on the original floor at the entry he was sent to (PlusField.lastWarp)
  local lw = session.field and session.field.lastWarp
  local k = (lw and lw.room == f.rec.name and lw.entry) or 1
  pcall(f.spawn, f, k)
  if lw and lw.room == f.rec.name and lw.at and f.player then -- play1: the warp's own arrival spot (a fall through a cracked floor)
    local at, p = lw.at, f.player; lw.at = nil
    p.x, p.z, p.facing = at[1], at[2], at[3] or p.facing
    local y = f.coll and f.coll.floorAt and f.coll:floorAt(at[1], at[2], (p.y or 0) + 60, 120)
    if y then p.y = y end
  end
  if f.player then
    f.camTarget = { f.player.x, f.player.y + 9, f.player.z }
    if f.partner then f.partner.x, f.partner.y, f.partner.z = f.player.x, f.player.y, f.player.z + 8 end
  end
  st.roomObj = f.room
  st.roundHide = type(f.rec.plusRoom.round) == "table" or (f.rec.plusRoom.ground or {}).drawn == "own" or nil -- (fos1: ground.drawn = "own": a prop model is the room's floor + walls)
  -- -- cpaerie2c: the round room's own set replaces the ground mesh
  if def.clear then st.look = setmetatable({ clear = def.clear }, { __index = st.look }) end -- plus12: the colour past the walls
  pcall(function() require("src.colosseum.plus.town.TownFx").build(st, f) end) -- plus12: lava / falls / glow / volcano (town/TownFx)
  pcall(function() require("src.colosseum.plus.legends.LegendLook").build(st, f) end) -- legends r2: ice sheets, frost, drifts, icicles, snow, mist (legends/LegendLook)
  if def.polish and def.polish.sea then local okS, so, why = pcall(require("src.colosseum.plus.polish.PolishSea").build, f, def, f.rec.plusRoom); st.polishSea = okS and so or nil; st.polishSeaWhy = okS and why or tostring(so) end -- polish3: the harbours' sea (polish/PolishSea)
  G.state = st
  G.stats.enters = G.stats.enters + 1
  st.enterMs = (love.timer.getTime() - t0) * 1000
  pcall(function() require("src.core.Logger").info("colosseum+ ground %s: %s, %d tris, %.0f ms", tostring(f.rec.name), tostring(def.kind), st.tris, st.enterMs) end)
  return st
end

function G.exit(st)
  Models.GATE_SKIN = nil -- round 8
  pcall(function() require("src.colosseum.plus.town.TownFx").release(st) end) -- plus12
  pcall(function() require("src.colosseum.plus.legends.LegendLook").release(st) end) -- legends r2
  if st.polishSea then pcall(require("src.colosseum.plus.polish.PolishSea").release, st.polishSea); st.polishSea = nil end -- polish3
  do local WL = package.loaded["src.colosseum.plus.ocean.WhirlLook1"]; if WL then pcall(WL.hush) end end -- water2: the whirlpools' roar ends with the room (a road after it never ticks OceanField)
  local f = st.f
  if f and rawget(f, "draw3d") == G.draw3d then f.draw3d = st.orig.draw3d end
  G.state = nil
  G.stats.exits = G.stats.exits + 1
end

function G.tick(session, f, dt)
  pcall(function() require("src.colosseum.plus.town.TownMap").tick(session, f) end) -- plus12: new towns on the FLY / FAST TRAVEL map
  local st = G.state
  -- (round 9: a warp into the room Wes already stands in loads the base room again: a new room object)
  if st and (f ~= st.f or not f or f.rec ~= st.rec or (f.room ~= st.roomObj and not (f.room and f.room.hmGround))) then G.exit(st); st = nil end
  if not st and f and f.player and f.rec and f.rec.plusRoom and type(f.rec.plusRoom.ground) == "table" then
    local ok, made = pcall(G.enter, session, f)
    if ok then st = made else
      G.lastError = tostring(made)
      pcall(function() session:toast("ground: " .. tostring(made), 6) end)
      f.rec.plusRoom = setmetatable({ ground = false }, { __index = f.rec.plusRoom })
    end
  end
  if st and st.def.kind == "canyon" and not (st.rec.plusRoom and st.rec.plusRoom.underwater) then
    st.light, st.gfx = G.light("canyon")
    if st.def.light then st.light, st.gfx = G.lightOf(st.def, st.light, st.gfx) end -- plus12
  end
  if st and st.townFx then pcall(require("src.colosseum.plus.town.TownFx").update, st, f, dt) end -- plus12
  if st and st.legendLook then pcall(require("src.colosseum.plus.legends.LegendLook").update, st, f, dt) end -- legends r2
  -- round 8: the underwater world (Wes swims, bubbles; hm/HmUnderwater)
  pcall(require("src.colosseum.plus.hm.HmUnderwater").tick, f, dt)
  pcall(function() require("src.colosseum.plus.legends.LegendField").tick(session, f, dt) end) -- legends: the legendary shown in its room
  pcall(function() require("src.colosseum.plus.umbral.UmbralLook").tick(session, f, dt) end) -- umbral1: the Umbral Works' tanks, tubes, pods, trenches, films, vents (plus/umbral)
  pcall(function() require("src.colosseum.plus.space.SpaceLook").tick(session, f, dt) end) -- deoxys1: LQ14's space look - stars / Earth / windows / the rocket / breaches / O2 / zero-g bays (plus/space)
  pcall(function() require("src.colosseum.plus.aerie.AerieRound").tick(session, f, dt) end) -- cpaerie2c: THE AERIE II's round rooms (the intro's hall set; plus/aerie)
  pcall(function() require("src.colosseum.plus.salv.SalvAerie").tick(session, f, dt) end) -- cpsalv3b: SKYFALL's dock = the cutscenes' own AERIE + the crater (plus/salv)
  pcall(function() require("src.colosseum.plus.salv.SalvVista").tick(session, f, dt) end) -- cpsalv3c: SKYFALL's view down over Orre (plus/salv/SalvVista)
  pcall(function() require("src.colosseum.plus.ocean.OceanField").tick(session, f, dt) end) -- kyogre1: LQ05's deep - currents, undertows, the dark, sonar, the siphon (plus/ocean)
  pcall(function() require("src.colosseum.plus.deepsea.DeepSea").tick(session, f, dt) end) -- deep1: underwater whirlpools, clams, the timed swim, the shy one (plus/deepsea)
  pcall(function() require("src.colosseum.plus.dischunt.DiscSets").tick(session, f, dt) end) -- dischunt1: the disc's animated sets placed by reference (UFO, capsule lifts, doors)
  pcall(function() require("src.colosseum.plus.statue.StatueField").tick(session, f, dt) end) -- cpstat1: the POKeMON statues on their pedestals (disc model, statue material; plus/statue)
  if st then pcall(require("src.colosseum.plus.polish.PolishEdge").settle, f) end -- polish8: + props buried under the relief lifted onto it (sweep class b)
  if st then pcall(require("src.colosseum.plus.polish.SettleD").settle, f) end -- polishD: + people re-snapped onto the final floor (the relief is bound after they are placed)
  if st then pcall(require("src.colosseum.plus.polish.BrookD").tick, f) end -- polishD: a type puzzle's water gap wears the disc's moving water (polish/BrookD)
end

-- round 8: the dressed parts of a room (hm/HmDress); a separate function so the KIT picker can rebuild
function G.dressParts(f, def)
  local parts, tris, why = require("src.colosseum.plus.polish.FloorTex1").build(f, def, require("src.colosseum.plus.hm.HmDress").build, require("src.colosseum.plus.town.TownTerrain").extend) -- cpfloor1: HmDress.build, then plus13's rock faces, sunk lava, metal bridges (town/TownTerrain); earth paths / mats with soft uneven edges (polish/FloorTex1)
  if parts then local okS, pS = pcall(require("src.colosseum.plus.polish.PolishSculpt").extend, f, def, parts); if okS and pS then parts = pS end end -- polish12: the shape builder's rock as one sculpted surface (polish/PolishSculpt)
  if parts and def.polish then parts = require("src.colosseum.plus.polish.PolishTerrain").extend(f, def, parts) end -- polish1: rock skins over flat canyon / cave walls (polish/PolishTerrain)
  if parts and def._relief then parts = require("src.colosseum.plus.polish.PolishRelief").extend(f, def, parts) end -- polish2: terrain relief (height, plazas, foam, shade)
  if parts and def.polish and def.polish.hall then local okH, pH = pcall(require("src.colosseum.plus.polish.PolishHall").extend, f, def, parts); if okH and pH then parts = pH end end -- polish3: the gym halls' architecture (polish/PolishHall)
  if parts and (def.exitMark or (def.polish and def.polish.mouths)) then local okE, pE = pcall(require("src.colosseum.plus.polish.PolishExit").extend, f, def, parts); if okE and pE then parts = pE end end -- polish4: framed doorways with daylight, cave mouths (polish/PolishExit)
  if parts and def.portalsE then local okP, pP = pcall(require("src.colosseum.plus.polish.PolishPortalE").extend, f, def, parts); if okP and pP then parts = pP end end -- polishE: visible doorways on any wall (polish/PolishPortalE)
  if parts and def.polish and def.polish.doorways then local okB, pB = pcall(require("src.colosseum.plus.polish.DoorwayB").extend, f, def, parts); if okB and pB then parts = pB end end -- polishB: framed doorways on any wall (polish/DoorwayB)
  if parts then local okL, pL = pcall(require("src.colosseum.plus.legends.LegendLook").extend, f, def, parts); if okL and pL then parts = pL end end -- legends r2: rocks in the room's disc rock (legends/LegendLook)
  if parts then local okD1, pD1 = pcall(require("src.colosseum.plus.deepsea.DeepRock").extend, f, f.rec.plusRoom, parts); if okD1 and pD1 then parts = pD1 end end -- deep1: the deep places' rocks closed over the top (deepsea/DeepRock)
  if parts then local okE2, pE2 = pcall(require("src.colosseum.plus.polish.LandEdge2").extend, f, def, parts); if okE2 and pE2 then parts = pE2 end end -- cpmap2: where a map ends: the land's cliffs, no floor hanging past the rock (polish/LandEdge2)
  if parts then local okT, pT = pcall(require("src.colosseum.plus.polish.FloorTex1").extend, f, def, parts); if okT and pT then parts = pT end end -- cpfloor1: the ground on wide wrapping sheets, no squares (polish/FloorTex1; last: every ground layer is in)
  if parts and def.paint then local okG, pG = pcall(require("src.colosseum.plus.ground.GroundPaint").extend, f, def, parts); if okG and pG then parts = pG end end -- mereground: a painted ground (paths, earth, moss) in one picture (ground/GroundPaint)
  if parts then pcall(function() require("src.colosseum.plus.zfight.ZFlat").apply(parts) end) end -- cpzf2: faces in one plane set apart by a hair (plus/zfight/ZFlat)
  return parts, tris, why
end

-- round 8: rebuild the room mesh in place (the editor's KIT picker applies a new dress live)
function G.rebuild()
  local st = G.state
  if not st then return false, "no assembled room" end
  local f, def = st.f, st.def
  local mesh
  if def.dress then
    local parts, tris, why = G.dressParts(f, def)
    if not parts then return false, why end
    pcall(function() require("src.colosseum.plus.polish.OneSide1").parts(parts, def) end) -- cptc1
    mesh = require("src.colosseum.plus.hm.HmDress").mesh(f, parts)
    st.dressTris, st.dressWhy = tris, why
  else
    mesh = Models.mesh((G.buildBuffer(def)))
  end
  if not mesh then return false, "mesh" end
  local old = st.mesh
  st.mesh = mesh
  f.room.draw = function(_, vp, opts)
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.lights = o.lights or (st.light and st.light.lights)
    return st.mesh:draw(vp, o) or 0
  end
  f.room.release = function() pcall(st.mesh.release, st.mesh) end
  if old and old ~= mesh then pcall(old.release, old) end
  return true
end

-- the field's draw3d while an original room is up (Field.draw3d's order + the darkness)
function G.draw3d(self, L)
  local st = G.state
  if st and (self ~= st.f or self.rec ~= st.rec or (self.room ~= st.roomObj and not (self.room and self.room.hmGround))) then st = nil; G.stats.staleDraws = (G.stats.staleDraws or 0) + 1 end -- road8: a room load before the tick (G.tick exits): the old state's meshes / sea live in the released TexCache - not drawn (the Saltwind crash)
  local F = getmetatable(self).__index
  local scale = (F.SCALES or {})[self.scaleIx] or 1
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  local dg0 = require("src.colosseum.render.DrawGuard").depth() -- kyogre2: the stack depth before this draw (the DIVE crash: render/DrawGuard)
  pcall(require("src.colosseum.plus.water.WakeMap1").prepare, self) -- water2: the moved water (wakes, rings), drawn before the scene
  pcall(require("src.colosseum.plus.water.ReflectMap1").prepare, self) -- water2: the near figures in the water
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  Gfx.bind(self, "field")
  local light = st and st.light
  local clear = st and st.look and st.look.clear
  if clear then g.clear(clear[1], clear[2], clear[3], 1, true, 1)
  elseif light and light.low then
    g.clear(light.low[1], light.low[2], light.low[3], 1, true, 1)
    g.push("all")
    g.setDepthMode("always", false)
    g.origin()
    local s, l = light.sky, light.low
    local mesh = G._sky or g.newMesh({ { 0, 0, 0, 0, 1, 1, 1, 1 }, { 1, 0, 0, 0, 1, 1, 1, 1 }, { 1, 1, 0, 0, 1, 1, 1, 1 }, { 0, 1, 0, 0, 1, 1, 1, 1 } }, "fan", "dynamic")
    G._sky = mesh
    mesh:setVertex(1, 0, 0, 0, 0, s[1], s[2], s[3], 1)
    mesh:setVertex(2, vw, 0, 0, 0, s[1], s[2], s[3], 1)
    mesh:setVertex(3, vw, vh * 0.55, 0, 0, l[1], l[2], l[3], 1)
    mesh:setVertex(4, 0, vh * 0.55, 0, 0, l[1], l[2], l[3], 1)
    g.draw(mesh)
    g.pop()
  else g.clear(0.1, 0.1, 0.1, 1, true, 1) end
  local vp, view = self:camera(vw, vh)
  self.viewProj, self.viewMat = vp, view
  require("src.colosseum.plus.polish.CutAway1").frame(self, vp, view, vw, vh) -- cptc1: see-through round Wes when a solid hides him
  local opts = { flipY = -1, texMatrix = true }
  local B1 = (package.loaded["src.colosseum.plus.render.Batch1"] or select(2, pcall(require, "src.colosseum.plus.render.Batch1"))) -- batch1: the + props in batches (plus/render/Batch1)
  if type(B1) == "table" then pcall(B1.prepare, self) else B1 = nil end -- batch1: before the first draw (the shadow pass reads the batches)
  if st and st.townFx then pcall(require("src.colosseum.plus.town.TownFx").drawBack, st, self, view, vw, vh) end -- plus12: the volcano behind
  do local SL = package.loaded["src.colosseum.plus.space.SpaceLook"]; if SL and SL.state then pcall(SL.drawBack, st, self, view, vw, vh) end end -- deoxys1: the stars, Earth, the sun
  -- KYOGRE r10: a stale frame (a new + room loaded before G.tick dressed it) never draws the BASE disc room or its props
  local baseOnly = self.room and not self.room.hmGround and self.rec and self.rec.plusRoom and type(self.rec.plusRoom.ground) == "table"
  if baseOnly then G.stats.baseHidden = (G.stats.baseHidden or 0) + 1 end
  -- league4 (the REFLECTIVE floor, HmDress `gloss`): a polished, see-through floor must lie over the props' sunk baked
  -- reflections and under every translucent part above it - the game's two passes (render/XluPass77): the room's and
  -- the actors' OPAQUE parts, then the room's translucent parts (the floor), then the actors' translucent parts
  local gloss = st and st.def and type(st.def.gloss) == "table" and not baseOnly and self.room ~= nil
  local aopts = opts
  if gloss then aopts = {}; for k, v in pairs(opts or {}) do aopts[k] = v end; aopts.pass = "opa" end
  if self.room and not baseOnly then self.room:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = light and light.lights, pass = gloss and "opa" or nil }) end -- league4: gloss
  if self.props and not baseOnly then pcall(self.props.draw, self.props, vp, view, opts) end -- round 8: the game's door models (hm/HmDoor)
  if B1 and not baseOnly then pcall(B1.draw, self, vp, view, opts) end -- batch1: the batched + props (plus/render/Batch1)
  local GF1 = gloss and require("src.colosseum.plus.polish.GlossFloor1") or nil -- cpmap1
  for _, n in ipairs(self.npcs) do
    if not n.hidden and not (B1 and rawget(n, "_b1") and not baseOnly) and not Gfx.lodSkip(n) and not (GF1 and GF1.ON and not GF1.seen(B1, view, n)) then n:draw(vp, view, aopts) end -- cpmap1: GF1 -- batch1: batched props drawn above -- league4: aopts
  end
  if not baseOnly then local DH = package.loaded["src.colosseum.plus.polish.DoorHall"]; if DH then pcall(DH.draw3d, self, vp, view, opts) end end -- cpdoor1: the halls behind the + doors, their leaves in them (polish/DoorHall)
  if self.player and not self.playerHidden then self.player:draw(vp, view, aopts) end -- league4: aopts
  if gloss then -- league4: the polished floor, then the actors' translucent parts
    -- the REFLECTIONS (as Realgam Tower's floor): Wes, the people and the props drawn again mirrored in y = 0, under the
    -- see-through floor (props already sunk with a baked reflection of their own - y < 0 - and `noReflect` ones skipped)
    if st.def.gloss.mirror ~= false then
      pcall(function()
        local GL = require("src.colosseum.plus.spire.GlassLook")
        local R = { 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
        local reach = st.def.gloss.reach or 360
        local c0 = self.camTarget or { 0, 0, 0 }
        g.push("all")
        local GF = require("src.colosseum.plus.polish.GlossFloor1") -- cpmap1: the same mirror images in batches (polish/GlossFloor1)
        if GF.ON then local okG, erG = pcall(GF.mirrors, self, vp, view, B1, st.def.gloss.reach or GF.REACH); if not okG then GF.lastError = tostring(erG); GF.ON = false end; g.pop(); return end -- cpmap1
        local function one(a)
          if a and not a.hidden and a.x and (a.y or 0) > -1 and not (a.plus and a.plus.noReflect)
            and (a.x - c0[1]) ^ 2 + (a.z - c0[3]) ^ 2 < reach * reach then GL.drawMirrored(a, vp, view, R) end
        end
        if self.player and not self.playerHidden then one(self.player) end
        for _, n in ipairs(self.npcs) do one(n) end
        g.pop()
      end)
    end
    self.room:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = light and light.lights, pass = "xlu" })
    local xo = {}; for k, v in pairs(opts or {}) do xo[k] = v end; xo.pass = "xlu"
    -- (the translucent parts of different props back to front: glass behind glass, fronds behind a glass statue)
    local c = self.camTarget or { 0, 0, 0 }
    local cp, dist = math.cos(self.camPitch or 0.6), self.camDistEff or self.camDist or 200
    local ex, ez = c[1] + math.sin(self.camYaw or 0) * cp * dist, c[3] + math.cos(self.camYaw or 0) * cp * dist
    local list = {}
    local GF = require("src.colosseum.plus.polish.GlossFloor1") -- cpmap1: only props with a translucent part
    for _, n in ipairs(self.npcs) do
      if not n.hidden and not (B1 and rawget(n, "_b1")) and not Gfx.lodSkip(n) and (not GF.ON or (GF.hasXlu(n) and GF.seen(B1, view, n))) then list[#list + 1] = n end -- cpmap1: hasXlu, seen
    end
    table.sort(list, function(a, b) return ((a.x or 0) - ex) ^ 2 + ((a.z or 0) - ez) ^ 2 > ((b.x or 0) - ex) ^ 2 + ((b.z or 0) - ez) ^ 2 end)
    for _, n in ipairs(list) do n:draw(vp, view, xo) end
    if self.player and not self.playerHidden then self.player:draw(vp, view, xo) end
  end
  do
    local pa = self.partner
    local cut = self.scripts and self.scripts.cut
    if pa and not pa.hidden and cut and cut.partnerShown and cut:partnerShown() then pa:draw(vp, view, opts) end
  end
  do local GL = package.loaded["src.colosseum.plus.glide.GlideLook1"]; if GL then pcall(GL.draw3d, self, vp, view, opts) end end -- glide1: the glider in his hands (plus/glide)
  do local EC = package.loaded["src.colosseum.plus.egg.EggCarry"]; if EC then local ok, e = pcall(EC.draw3d, self, vp, view, opts); if not ok then EC.stats.err = tostring(e) end end end -- eg1: the egg in his arms (plus/egg)
  do local FW = package.loaded["src.colosseum.follow.Follow"]; if FW then pcall(FW.draw3d, self, vp, view, opts) end end -- follow1: the walking POKeMON (follow/Follow)
  if self.scripts and self.scripts.cut and self.scripts.cut.spot60 then pcall(require("src.colosseum.field.Spot60").draw3d, self, vp, view, opts) end -- sight2: the alert mark over a head (field/Field does it for the disc rooms)
  do local HF = package.loaded["src.colosseum.plus.finds.FindSparkle"]; if HF then pcall(HF.draw3d, self, vp, view, opts) end end -- hidfx1: hidden finds' ground sparkle (plus/finds/FindSparkle)
  -- the field-move effects (rock chips, light pulse) in 3D space, then post
  pcall(function() require("src.colosseum.plus.hm.HmAnim").draw3d(self, vp, view, vw, vh) end)
  if st and st.townFx then pcall(require("src.colosseum.plus.town.TownFx").draw3d, st, self, vp, view, vw, vh) end -- plus12: lava, falls, glow, embers
  if st and st.legendLook then pcall(require("src.colosseum.plus.legends.LegendLook").draw3d, st, self, vp, view, vw, vh) end -- legends r2: the cold look
  do local UL = package.loaded["src.colosseum.plus.umbral.UmbralLook"]; if UL and UL.state then pcall(UL.draw3d, st, self, vp, view, vw, vh) end end -- umbral1
  do local SL = package.loaded["src.colosseum.plus.space.SpaceLook"]; if SL and SL.state then pcall(SL.draw3d, st, self, vp, view, vw, vh) end end -- deoxys1
  do local AR = package.loaded["src.colosseum.plus.aerie.AerieRound"]; if AR and AR.state then pcall(AR.draw3d, st, self, vp, view, vw, vh) end end -- cpaerie2c
  do local SA = package.loaded["src.colosseum.plus.salv.SalvAerie"]; if SA and SA.state then pcall(SA.draw3d, st, self, vp, view, vw, vh) end end -- cpsalv3b
  do local SV = package.loaded["src.colosseum.plus.salv.SalvVista"]; if SV and SV.state then pcall(SV.draw3d, st, self, vp, view, vw, vh) end end -- cpsalv3c
  do local OL = package.loaded["src.colosseum.plus.ocean.OceanField"]; if OL and OL.state then pcall(require("src.colosseum.plus.ocean.OceanLook").draw3d, st, self, vp, view, vw, vh) end end -- kyogre1: streaks, glows, sonar, wheels, falls
  do local DS = package.loaded["src.colosseum.plus.deepsea.DeepSea"]; if DS and DS.state then local okD, eD = pcall(DS.draw3d, self, vp); if not okD then DS.drawError = tostring(eD) end end end -- deep1: the whirlpools' funnels
  pcall(require("src.colosseum.plus.water.PoolWater1").drawHm, self, vp) -- water2: the oases' pools
  if st and st.polishSea then pcall(require("src.colosseum.plus.polish.PolishSea").draw, st.polishSea, vp) end -- polish3: the harbours' sea (before the foam)
  pcall(require("src.colosseum.plus.ocean.DiveMarks").draw3d, self, vp, view) -- kyogre2: every DIVE spot drawn ON the water, every SURFACE spot lit (the user's "dive circle under water") -- ocean1: after the harbours' sea (it was drawn over the mark)
  if st and st.def and st.def._relief then pcall(require("src.colosseum.plus.polish.PolishRelief").draw3d, self, vp, view, st.light) end -- polish2: shore foam after the water
  do local FI = package.loaded["src.colosseum.plus.fishing.Fishing"]; if FI then pcall(FI.draw3d, self, vp, view, st and st.light) end end -- plus16: the fishing rod / line / bobber / ripples + the bite's mark (plus/fishing)
  do local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"]; if QM then pcall(QM.draw3d, self, vp, view) end end -- plusux1: side-quest markers over + people (plus/ux/QuestMarkers)
  do local UF = package.loaded["src.colosseum.plus.under.UnderFx1"]; if UF then local okU, eU = pcall(UF.draw3d, self, vp, view, light); if not okU then UF.stats.err = tostring(eU) end end end -- under1: swaying plants, fish, the moving light
  Gfx.finish(self, vp, view)
  -- FLASH: the darkness of a dark room (after the post chain, before the HUD / boxes)
  g.setCanvas(self.canvas)
  pcall(function() require("src.colosseum.plus.hm.HmObstacles").drawDark(self, vp, vw, vh) end)
  pcall(function() require("src.colosseum.plus.hm.HmObstacles").drawFog(self, vp, vw, vh) end) -- round 9: DEFOG
  pcall(function() require("src.colosseum.plus.hm.HmUnderwater").drawFx(self, self.canvas, vw, vh) end) -- round 8: under water
  if st and st.townFx then pcall(require("src.colosseum.plus.town.TownFx").drawScreen, st, self, vw, vh) end -- plus12: heat haze
  if st and st.legendLook then pcall(require("src.colosseum.plus.legends.LegendLook").drawScreen, st, self, vw, vh) end -- legends r2: the cold grade
  do local UL = package.loaded["src.colosseum.plus.umbral.UmbralLook"]; if UL and UL.state then pcall(UL.drawScreen, st, self, vw, vh) end end -- umbral1
  do local SL = package.loaded["src.colosseum.plus.space.SpaceLook"]; if SL and SL.state then pcall(SL.drawScreen, st, self, vw, vh) end end -- deoxys1
  do local OL = package.loaded["src.colosseum.plus.ocean.OceanField"]; if OL and OL.state then pcall(require("src.colosseum.plus.ocean.OceanLook").drawScreen, st, self, vw, vh) end end -- kyogre1: the deep's dark, the siphon gauge
  do local DS = package.loaded["src.colosseum.plus.deepsea.DeepSea"]; if DS and DS.state then pcall(DS.drawScreen, self, vw, vh) end end -- deep1: the timed swim's clock
  g.setCanvas()
  g.pop()
  require("src.colosseum.render.DrawGuard").unwind(dg0) -- kyogre2: a pass that errored between its push and pop left the canvas bound ("Cannot render a Canvas to itself")
  g.setColor(1, 1, 1)
  self.canvas:setFilter("linear", "linear")
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
end

-- KYOGRE r10 (coordinator: "a disc-house interior appeared in k3_k9low_isles_yard_3"): a + room loads its BASE disc room first
-- (M1_houseA_1F etc.) and G.tick dresses it on the next update - a draw in between showed the base room's mesh for a
-- frame (a load without a fade: the harness's loadRoom, a FLY / fast-travel / same-room warp). The base room of a + room is
-- never drawn: until G.enter has run for this record the field draws its clear colour and its people only.
do
  local okF, Field = pcall(require, "src.colosseum.field.Field")
  if okF and type(Field) == "table" and Field.draw3d and not Field._k10base then
    Field._k10base = true
    local draw0 = Field.draw3d
    Field.draw3d = function(self, L)
      local pr = self.rec and self.rec.plusRoom
      if pr and type(pr.ground) == "table" and not (self.room and self.room.hmGround) then
        G.stats.baseHidden = (G.stats.baseHidden or 0) + 1
        local room, props = self.room, self.props
        self.room, self.props = nil, nil
        local ok, r = pcall(draw0, self, L)
        self.room, self.props = room, props
        if not ok then error(r, 0) end
        return r
      end
      return draw0(self, L)
    end
  end
end

return G
