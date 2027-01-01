-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpdoor1 (CPLUS-DOORS-1, 2026-12-28; user: "the doors to our original buildings need to open and close and not have
-- objects behind the doors etc so it looks like theyre actually opening"): THE HALL BEHIND A + DOOR.
--
-- A + door wears the game's own door panel (hm/HmDoor). The panel opened, but what stood right behind it was the
-- building's own shell: the flat wall with a dark face on it (and its pilaster strip down the middle of the doorway),
-- a 3 u recess with a black back, or a wall lamp - and Wes was taken away 11 u short of the door. Here:
--   * THE HALL: a lit hall 24 u deep is seen through every door's opening - floor, side walls, ceiling, a lamp, an inner
--     doorway at its end - in the floor and wall pictures of the ROOM THE DOOR LEADS TO (its own ground.dress, by
--     reference; plain colours where a room has none). It is one rectangle in the doorway whose pixel shader follows the
--     eye's line into the hall, so the solid wall behind needs no hole and nothing behind it can show. A second, colour-less
--     pass then writes the hall's own depth, so the leaf and Wes stand IN it and the wall hides them outside the opening.
--   * THE LEAF stands inside the opening (M.SET u behind its old plane): it slides or swings within the hall.
--   * WES WALKS THROUGH: once the panel is open he goes on over the threshold, into the hall (M.IN u), and the room
--     change comes there; coming out he stands in the hall as the picture fades in, walks out, and the door shuts behind
--     him. Both walks are short, capped, and let go at once if a scene / text box / room change takes over.
--   * On the roads the panels were never drawn at all (road/RoadPatch draws its own lists, not the field's props): the
--     hall's pass draws them there too.
-- Hooks: hm/HmDoor (build / update), PlusField (the door pass), and one draw line before Wes in the three field draws.
-- M.ON = false (or CPLUS_DOORHALL=0): everything as before.

local M = {}
M.ON = os.getenv("CPLUS_DOORHALL") ~= "0"
M.DEPTH = 24          -- u: how deep the hall runs
M.PAD = 4             -- u: the hall is this much wider than the opening each side (and taller)
M.OFF = 0.5           -- u: the opening's plane stands this far behind the panel's old plane (in front of the shell's wall)
M.OFF_HOLE = 0.9      -- u: a kit shell's wall face (assets/Buildings stands the panel 0.9 u before it)
M.LEAF_IN, M.LEAF_OUT = -1.0, 1.0 -- u from the opening's plane: the leaf behind a real hole's edge / before a solid wall's picture
M.IN = 9              -- u past the opening's plane where the room change is taken (a real hole)
M.IN_FLAT = -2.5      -- ... at a solid wall: right at the door, never through it
M.PASSAGE = 12        -- a panel farther than this from its warp stands across a real passage: no hall (the way on is there)
M.FAR = 700           -- u from the camera's look point: not drawn past it
M.THROUGH_CAP = 1.6   -- s at most for the walk over the threshold
M.OUT_CAP = 1.6       -- s at most for the walk out
M.stats = { halls = 0, drawn = 0, ins = 0, outs = 0, capped = 0, rescued = 0, textured = 0 }
M.byEntry = setmetatable({}, { __mode = "k" })
M.go = nil            -- the walk over the threshold: { e, d, rec, t, auto }
M.out = nil           -- the walk out: { e, rec, t, auto, x, z, y, face }

-- the openings (our own numbers: assets/catalog/bk_* style.door, w x h) per panel
M.SIZE = { ["M1_out/1"] = { 14, 21 }, ["M1_out/2"] = { 13, 19 }, ["M2_out/3"] = { 12, 23 }, ["M3_out/1"] = { 13, 22 },
  ["M4_out/2"] = { 14, 21 }, ["D1_out/2"] = { 20, 24 }, ["D1_out/3"] = { 24, 24 }, ["M4_train_1F/1"] = { 16, 22 } }
-- plain colours where the next room has no dress: { wall, floor, trim, lamp } (0..1)
M.PLAIN = {
  home = { { 0.78, 0.70, 0.56 }, { 0.52, 0.38, 0.25 }, { 0.36, 0.25, 0.16 }, { 1.0, 0.84, 0.58 } },
  steel = { { 0.52, 0.56, 0.60 }, { 0.38, 0.41, 0.45 }, { 0.24, 0.27, 0.31 }, { 0.82, 0.93, 1.0 } },
}
M.STEEL = { ["M4_out/2"] = true, ["D1_out/2"] = true, ["D1_out/3"] = true, ["S2_building_1F_2/3"] = true }

local sin, cos, rad, deg, sqrt, abs, max, min = math.sin, math.cos, math.rad, math.deg, math.sqrt, math.abs, math.max, math.min

-- ---- pure geometry -------------------------------------------------------------------------------------------------------
-- the opening of a door def (world units) from its panel: { x, y, z = the middle of its foot on the opening's plane,
-- nx, nz = out of the building, ax, az = across, w, h } or nil + why
function M.frameOf(d, size)
  local lk = type(d) == "table" and d.look or nil
  if type(lk) ~= "table" then return nil, "no panel" end
  if lk.hall == false then return nil, "hall = false" end
  local px, pz = lk.x or d.x, lk.z or d.z
  if not (px and pz and d.x and d.z) then return nil, "no place" end
  local r = rad(lk.f or 0)
  local nx, nz = sin(r), cos(r)
  local s = (d.x - px) * nx + (d.z - pz) * nz            -- the warp's side of the panel (+ = in front)
  if abs(s) > M.PASSAGE then return nil, "passage" end
  size = size or M.SIZE[tostring(lk.room) .. "/" .. tostring(lk.set)] or { 14, 21 }
  local off = lk.hole and M.OFF_HOLE or M.OFF
  return { x = px - nx * off, y = lk.y or d.y or 0, z = pz - nz * off, nx = nx, nz = nz, ax = nz, az = -nx, w = lk.w or size[1], h = lk.h or size[2],
    depth = lk.hole or nil }                             -- (depth: a real hole in the shell, this deep; nil: a solid wall)
end
-- world -> the opening's frame: u across, v out of the building
function M.toLocal(o, x, z) local dx, dz = x - o.x, z - o.z; return dx * o.ax + dz * o.az, dx * o.nx + dz * o.nz end
function M.toWorld(o, u, v) return o.x + o.ax * u + o.nx * v, o.z + o.az * u + o.nz * v end
function M.deep(o) return o.depth and max(3, min(M.IN, o.depth - 6)) or M.IN_FLAT end
-- does point (x, z) stand in the hall behind the opening (never a place to be left standing)?
function M.inHall(o, x, z, y)
  local u, v = M.toLocal(o, x, z)
  return o.depth ~= nil and v < 0 and v > -(M.IN + 5) and abs(u) < o.w / 2 + 2 and (y == nil or abs(y - o.y) < 20)
end

-- ---- the look: the next room's own floor and wall pictures ----------------------------------------------------------------
function M.lookOf(session, f, d)
  local key = tostring(d.look.room) .. "/" .. tostring(d.look.set)
  local L = { plain = M.STEEL[key] and M.PLAIN.steel or M.PLAIN.home }
  pcall(function()
    local content = session and session.watcher and session.watcher.content
    local to = type(d.to) == "table" and d.to.room
    local rec = content and content.rooms and content.rooms[to]
    local dress = rec and rec.ground and rec.ground.dress
    if type(dress) ~= "table" then return end
    local D = require("src.colosseum.plus.hm.HmDress")
    for _, k in ipairs({ "wall", "floor" }) do
      local s = type(dress[k]) == "table" and D.resolve(f, dress[k]) or nil
      local img = s and f.texCache and f.texCache:get(s.tex)
      if img then
        L[k] = { img = img, r = s.rect, tu = max(6, min(s.tile, 26)), tv = max(6, min(s.tile / max(0.05, s.aspect), 26)) }
        M.stats.textured = M.stats.textured + 1
      end
    end
  end)
  return L
end

-- ---- our own leaves -------------------------------------------------------------------------------------------------------
-- the game's clear glass pane (M4_out/2) read as an open hole on our buildings, and the hideout's shutters
-- (S2_building_1F_2/3) hang open at both ends of their clip: those doors wear leaves of our own, moved by the panel's clip
M.LEAF = {
  steel = { model = "plus:lib_leaf_steel_cpd1", w = 7, h = 21 },
  bronze = { model = "plus:lib_leaf_bronze_cpd1", w = 14, h = 36 },
  plank = { model = "plus:lib_door_leaf_ob4", w = 11, h = 19.8, hinge = true },
  roller = { model = "plus:lib_leaf_roller", w = 10.5, h = 14, up = true },   -- (goes up into the wall over the opening) op2: a slatted curtain of its own, not the steel sliding door
}
-- pure: the leaf kind of a door def in a room (nil = the disc panel itself)
function M.leafKind(d, room)
  local lk = d.look
  if lk.leaf ~= nil then return lk.leaf or nil end
  local key = tostring(lk.room) .. "/" .. tostring(lk.set)
  room = tostring(room or "")
  if key == "S2_building_1F_2/3" then return "plank" end
  if key == "D1_out/2" or key == "D1_out/3" then return "steel" end      -- (these two stay shut in their own clips)
  if key ~= "M4_out/2" or room:find("^plus:e14_") then return nil end -- (the GLASS LABYRINTH keeps the glass)
  if room:find("^plus:league_") or room:find("^plus:bt_") then return "bronze" end
  return "steel"
end
-- pure: how far a panel stands open (0 shut .. 1 open) from its state and clip
function M.openK(a)
  if a.state == "open" then return 1 end
  local n = type(a.clip) == "table" and a.clip.frames or 0
  local k = n > 1 and max(0, min(1, (a.frame or 0) / (n - 1))) or 0
  k = k * k * (3 - 2 * k)
  if a.state == "opening" then return k elseif a.state == "closing" then return 1 - k end
  return 0
end
-- pure: the world matrices (row-major) of a door's leaves at opening k
function M.leafMats(o, L, k)
  local out = {}
  local v = o.depth and M.LEAF_IN or M.LEAF_OUT
  if L.hinge then
    local t = rad(o.depth and 86 or -86) * k             -- into the hall, or out toward the room at a solid wall
    local c, s = cos(t), sin(t)
    local ex, ez = o.ax * c - o.nx * s, o.az * c - o.nz * s
    local fx, fz = o.nx * c + o.ax * s, o.nz * c + o.az * s
    local x, z = M.toWorld(o, -o.w / 2, v)
    local sx, sy = o.w / L.w, o.h / L.h
    out[1] = { ex * sx, 0, fx, x, 0, sy, 0, o.y, ez * sx, 0, fz, z, 0, 0, 0, 1 }
    return out
  end
  local sx, sy = o.w / 2 / L.w, o.h / L.h
  for i = 1, 2 do
    local q = i == 1 and 1 or -1                         -- (the second leaf is the same one turned round)
    -- (a leaf folds up against its own jamb / lintel: it never leaves the opening - not over the wall, not out of a side wall)
    local r = 1 - 0.93 * k
    local x, z = M.toWorld(o, L.up and 0 or q * (1 - r) * o.w / 2, v)
    local kx, ky = L.up and sx or sx * r, L.up and sy * r or sy
    out[i] = { o.ax * q * kx, 0, o.nx * q, x, 0, ky, 0, o.y + (L.up and (1 - r) * o.h or 0), o.az * q * kx, 0, o.nz * q, z, 0, 0, 0, 1 }
  end
  return out
end
function M.makeLeaves(session, f, e, kind)
  kind = kind or M.leafKind(e.def, f.rec and f.rec.name) or (e.framed and "steel" or nil) -- (a small panel in a big frame would stand in a gap)
  local L = kind and M.LEAF[kind]
  if not L then return end
  local content = session and session.watcher and session.watcher.content
  local m, why = require("src.colosseum.plus.PlusModelImport").fieldModel(f, L.model, content)
  if not m then M.stats.leafErr = tostring(why); return end
  local Actor = require("src.colosseum.field.FieldActor")
  local list = {}
  for i = 1, L.hinge and 1 or 2 do
    local a = Actor.new(m, nil, e.hall.x, e.hall.y, e.hall.z, 0)
    a.clip = false
    a.world = function(self) return self._W end
    list[i] = a
  end
  e.leaves = { L = L, kind = kind, list = list }
  M.stats.leaves = (M.stats.leaves or 0) + 1
end
local function drawLeaves(e, vp, view, opts)
  local q = e.leaves
  local W = M.leafMats(e.hall, q.L, e.k or M.openK(e.a))
  for i, a in ipairs(q.list) do a._W = W[i]; a:draw(vp, view, opts) end
end

-- Agate's one-piece panel (M3_out/1) slides its whole width aside, out over the jamb and the wall: held in its shut pose and
-- folded up against the jamb instead (pure: the world matrix W with everything drawn in toward u = w / 2 by r)
M.FOLD = { ["M3_out/1"] = true }
function M.foldMat(W, o, k)
  local q = 0.93 * k
  local t = q * (o.w / 2 + o.ax * o.x + o.az * o.z)
  local out = {}
  for i = 1, 16 do out[i] = W[i] end
  for c = 1, 4 do
    local d = o.ax * W[c] + o.az * W[8 + c]
    out[c] = W[c] - q * o.ax * d + (c == 4 and t * o.ax or 0)
    out[8 + c] = W[8 + c] - q * o.az * d + (c == 4 and t * o.az or 0)
  end
  return out
end
local function drawFolded(e, vp, view, opts)
  local a = e.a
  local k = M.openK(a)
  local Actor = require("src.colosseum.field.FieldActor")
  local shut = Actor.clip(a.m, require("src.colosseum.models.DoorPose15").clipIx(a.doorRow, "close"))
  local clip, frame = a.clip, a.frame
  local W = M.foldMat(Actor.world(a), e.hall, k)
  a.world = function() return W end
  if shut then a.clip, a.frame = shut, max(0, shut.frames - 1) end
  local ok, er = pcall(e.draw0, a, vp, view, opts)
  a.world, a.clip, a.frame = nil, clip, frame
  if not ok then error(er, 0) end
end

-- a panel of the game's lower than its doorway (Phenac's: a dark gap over it) is drawn up to the lintel
local function drawFitted(e, vp, view, opts)
  local a, o = e.a, e.hall
  local pr = a.prop
  local h = pr and pr.bmax and pr.bmin and pr.bmax[2] - pr.bmin[2] or 0
  local s = (o.depth and h > 8) and max(1, min(1.3, o.h / h)) or 1
  if s < 1.02 then return e.draw0(a, vp, view, opts) end
  local W = require("src.colosseum.field.FieldActor").world(a)
  W[6], W[8] = W[6] * s, o.y + (W[8] - o.y) * s
  a.world = function() return W end
  local ok, er = pcall(e.draw0, a, vp, view, opts)
  a.world = nil
  if not ok then error(er, 0) end
end

function M.onRoad(f) local r = f and f.rec and f.rec.plusRoom; return type(r) == "table" and type(r.segment) == "table" end
-- pure: the clear opening (w, h) of the frame a door stands in: a DoorwayB `door` frame or a kit door_frame within 12 u of
-- its panel in the room's record; nil = no such frame (the panel's own size)
function M.frameSize(def, d)
  local lk = d.look
  if lk.hole or lk.w then return nil end
  local px, pz = lk.x or d.x, lk.z or d.z
  local P = def and def.ground and def.ground.polish
  for _, q in ipairs(P and P.doorways or {}) do
    local x, z = q.x or q[1], q.z or q[2]
    if q.kind == "door" and x and z and (x - px) ^ 2 + (z - pz) ^ 2 < 144 then return (q.w or 26) - 0.8, (q.h or 30) - 0.4, x, z, max(0.7, (q.depth or 16) - 1.5) end
  end
  for _, p in ipairs(def and def.props or {}) do
    if type(p.piece) == "string" and p.piece:find("%.door_frame$") and type(p.kit) == "table" and p.kit.dw and p.x and (p.x - px) ^ 2 + (p.z - pz) ^ 2 < 144 then
      local s = p.scale or 1
      return p.kit.dw * s - 0.4, (p.kit.dh or 23) * s - 0.2, p.x, p.z
    end
  end
  return nil
end

-- hm/HmDoor.build: the halls of the room's panels; their draws are taken over (drawn in M.draw3d, after the buildings)
function M.attach(session, f, st)
  if not (M.ON and st) then return end
  for _, e in ipairs(st.list or {}) do
    local a, d = e.a, e.def
    local fw, fh, fx, fz, fd
    pcall(function()
      local content = session and session.watcher and session.watcher.content
      local def = f.rec and content and (content.rooms[f.rec.name] or content.overlays[f.rec.name])
      fw, fh, fx, fz, fd = M.frameSize(def, d)
    end)
    local o = M.frameOf(d, fw and { fw, fh } or nil)
    if o and fx then                                     -- just before the frame's own dark back (the panel often stood behind it)
      local s = (fx - o.x) * o.nx + (fz - o.z) * o.nz + (fd or 0.7)
      if s > 0 then o.x, o.z = o.x + o.nx * s, o.z + o.nz * s end
    end
    if o and o.depth and f.coll and f.coll.floorAt then  -- the land / a boardwalk runs on inside the building: the hall's floor lies on it
      local road = M.onRoad(f)
      local top, cap = o.y + (road and 0.6 or 0.3), road and 7 or 2.5
      for _, v in ipairs({ 1, -5, -10, -14 }) do for _, u in ipairs({ -o.w / 2, 0, o.w / 2 }) do
        local x, z = M.toWorld(o, u, v)
        local okF, y = pcall(f.coll.floorAt, f.coll, x, z, o.y + 7, 7)
        if okF and type(y) == "number" and y > top and y < o.y + cap then top = y end
      end end
      if top > o.y then o.h, o.y = o.h - (top + 0.2 - o.y), top + 0.2 end
    end
    e.framed = fw ~= nil
    e.hall = o or false
    if o then
      if o.depth then local s = M.OFF_HOLE - M.LEAF_IN; a.x, a.z = a.x - o.nx * s, a.z - o.nz * s else a.x, a.z = a.x + o.nx * 0.5, a.z + o.nz * 0.5 end
      e.look = M.lookOf(session, f, d)
      M.stats.halls = M.stats.halls + 1
      local okL, erL = pcall(M.makeLeaves, session, f, e)
      if not okL then M.stats.leafErr = tostring(erL) end
    end
    local d0 = rawget(a, "draw") or a.draw
    e.draw0 = d0
    a.draw = function(self, ...) if M.ON and M.late and not M.inPass then return 0 end return d0(self, ...) end
  end
  M.st = st
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------
local SH = [[
#ifdef GL_ES
#define HP highp
#else
#define HP
#endif
varying HP vec3 vHall;
#ifdef VERTEX
uniform mat4 viewProj;
uniform mat4 hallM;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vHall = vertex_position.xyz;
    vec4 p = viewProj * (hallM * vec4(vertex_position.xyz, 1.0));
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform HP vec3 eyeL;   // the eye in the opening's frame
uniform HP vec4 box;      // half width, height, depth of the hall, half width of the opening
uniform float openH;    // the opening's height
uniform Image wallTex;
uniform Image floorTex;
uniform vec4 wallR;     // u0 u1 v0 v1
uniform vec4 floorR;
uniform vec4 tiles;     // wall tu tv, floor tu tv
uniform vec2 useTex;    // wall, floor
uniform vec3 wallC;
uniform vec3 floorC;
uniform vec3 trimC;
uniform vec3 lampC;
vec3 pic(Image t, vec4 r, vec2 p)
{
    vec2 q = clamp(fract(p), 0.004, 0.996);
    return Texel(t, vec2(mix(r.x, r.y, q.x), mix(r.w, r.z, q.y))).rgb;
}
float band(float v, float a, float b) { return step(a, v) * step(v, b); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    HP vec3 rd = vHall - eyeL;
    // where the eye's line comes in through the opening (never anywhere else)
    if (eyeL.z <= 0.0 || rd.z >= -0.0001) discard;
    HP vec3 q = eyeL + rd * (eyeL.z / -rd.z);
    if (abs(q.x) > box.w + 0.02 || q.y < -0.02 || q.y > openH + 0.02) discard;
    HP vec3 inv = vec3(abs(rd.x) < 0.0001 ? 10000.0 : 1.0 / rd.x, abs(rd.y) < 0.0001 ? 10000.0 : 1.0 / rd.y, abs(rd.z) < 0.0001 ? -10000.0 : 1.0 / rd.z);
    HP float tx = ((rd.x > 0.0 ? box.x : -box.x) - q.x) * inv.x;
    HP float ty = ((rd.y > 0.0 ? box.y : 0.0) - q.y) * inv.y;
    HP float tz = (-box.z - q.z) * inv.z;
    HP float t = min(tx, min(ty, tz));
    HP vec3 p = q + rd * max(t, 0.0);
    vec3 c;
    float ao;
    if (t == ty) {
        ao = smoothstep(-1.0, 4.0, box.x - abs(p.x)) * smoothstep(-1.0, 4.0, p.z + box.z);
        if (rd.y < 0.0) {
            c = mix(floorC, pic(floorTex, floorR, vec2(p.x / tiles.z, p.z / tiles.w)) * 0.92, useTex.y);
            // a mat inside the threshold: a dark hem, a paler field
            float mx = box.w - 1.2 - abs(p.x);
            float m = step(0.0, mx) * band(p.z, -11.0, -2.0);
            float hem = 1.0 - step(0.8, mx) * band(p.z, -10.2, -2.8);
            c = mix(c, trimC * mix(1.55, 0.8, hem), m);
            c *= 1.0 - 0.45 * band(p.z, -0.9, 0.0);         // the sill
        } else {
            c = wallC * 0.62;
            c *= 1.0 - 0.35 * step(fract(p.z / 6.0), 0.12);  // ceiling joists
            float l = length(vec2(p.x, p.z + box.z * 0.42));
            c += lampC * (1.0 - smoothstep(1.2, 2.6, l)) * 1.2;
        }
    } else {
        float along = (t == tx) ? p.z : p.x;
        c = mix(wallC, pic(wallTex, wallR, vec2(along / tiles.x, p.y / tiles.y)) * 0.92, useTex.x);
        ao = smoothstep(-1.0, 4.0, p.y) * smoothstep(-1.0, 3.0, box.y - p.y);
        c = mix(c, trimC * 0.9, band(p.y, 0.0, 1.6) + band(p.y, 8.2, 9.0));   // skirting, rail
        if (t == tx) {
            ao *= smoothstep(-1.0, 4.0, p.z + box.z);
            c *= 1.0 - 0.6 * band(p.z, -1.4, 0.0);            // the wall's thickness at the opening
        } else {
            ao *= smoothstep(-1.0, 4.0, box.x - abs(p.x));
            float hw = box.w * 0.62;
            float hh = openH * 0.82;
            float inD = step(abs(p.x), hw) * step(p.y, hh);
            float inF = step(abs(p.x), hw + 1.1) * step(p.y, hh + 1.1);
            c = mix(c, trimC * 1.15, inF);
            c = mix(c, mix(wallC, lampC, 0.5) * mix(0.30, 0.10, p.y / hh), inD); // the room beyond, dim
        }
    }
    float dl = length(p - vec3(0.0, box.y - 2.0, -box.z * 0.42));
    vec3 light = lampC * (0.40 + 0.75 / (1.0 + dl * dl * 0.012));
    light += vec3(0.30) * exp(p.z * 0.16);                    // day from the doorway
    c *= light * mix(0.62, 1.0, clamp(ao, 0.0, 1.0));
    return vec4(min(c, vec3(1.0)), 1.0);
}
#endif
]]
M.SH = SH
local shader
function M.shader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.stats.shaderErr = tostring(sh) end
  end
  return shader or nil
end

local FMT = { { "VertexPosition", "float", 3 } }
-- the opening's rectangle and the hall's inside (for its depth), once per size
local meshes = {}
local function meshOf(o)
  local key = o.w .. "x" .. o.h .. "x" .. (o.depth or 0)
  local m = meshes[key]
  if m then return m end
  local w, h = o.w / 2, o.h
  local bw, bh, bd = w + M.PAD, h + M.PAD, o.depth or M.DEPTH
  local function quad(v, a, b, c, d) for _, p in ipairs({ a, b, c, a, c, d }) do v[#v + 1] = p end end
  local inner = {}
  quad(inner, { -bw, 0, 0 }, { bw, 0, 0 }, { bw, 0, -bd }, { -bw, 0, -bd })
  quad(inner, { -bw, bh, 0 }, { bw, bh, 0 }, { bw, bh, -bd }, { -bw, bh, -bd })
  quad(inner, { -bw, 0, 0 }, { -bw, 0, -bd }, { -bw, bh, -bd }, { -bw, bh, 0 })
  quad(inner, { bw, 0, 0 }, { bw, 0, -bd }, { bw, bh, -bd }, { bw, bh, 0 })
  quad(inner, { -bw, 0, -bd }, { bw, 0, -bd }, { bw, bh, -bd }, { -bw, bh, -bd })
  m = { love.graphics.newMesh(FMT, { { -w, 0, 0 }, { w, 0, 0 }, { w, h, 0 }, { -w, h, 0 } }, "fan", "static"), love.graphics.newMesh(FMT, inner, "triangles", "static") }
  meshes[key] = m
  return m
end
local white
local function whiteTex()
  if not white then local id = love.image.newImageData(1, 1); id:setPixel(0, 0, 1, 1, 1, 1); white = love.graphics.newImage(id) end
  return white
end
local function rows4(m) return { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } } end

-- pure: may a door (a ball of 34 u about its middle) be on the picture? (doors out of view cost nothing)
function M.inView(vp, x, y, z)
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw < -34 then return false end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local rx = 34 * sqrt(vp[1] ^ 2 + vp[2] ^ 2 + vp[3] ^ 2) + 34
  local ry = 34 * sqrt(vp[5] ^ 2 + vp[6] ^ 2 + vp[7] ^ 2) + 34
  return abs(cx) <= max(cw, 0) + rx and abs(cy) <= max(cw, 0) + ry
end

-- one draw line before Wes (field/Field, hm/HmGround, road/RoadPatch): halls, then the leaves in them
function M.draw3d(f, vp, view, opts)
  local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
  local st = HD and HD.state
  if not (f and vp and view) then return 0 end
  local mine = (st and st.rec == f.rec) and st.list or nil
  if mine then M.late = f end                 -- (this field's draw has the line: the panels wait for it)
  if not M.ON or M.skip then return 0 end     -- (skip: the audit's frame without the doors - buildright/doors.lua)
  local list = mine or {}
  if M.extra then                             -- (doors with no panel of the game's: outpost/OutpostDoorHall1)
    local okX, more = pcall(M.extra, f)
    if okX and more and #more > 0 then
      list = {}
      for _, e in ipairs(mine or {}) do list[#list + 1] = e end
      for _, e in ipairs(more) do list[#list + 1] = e end
    end
  end
  if #list == 0 then return 0 end
  local g = love.graphics
  local ex = -(view[1] * view[4] + view[5] * view[8] + view[9] * view[12])
  local ey = -(view[2] * view[4] + view[6] * view[8] + view[10] * view[12])
  local ez = -(view[3] * view[4] + view[7] * view[8] + view[11] * view[12])
  local ct = f.camTarget or { ex, ey, ez }
  local sh = M.shader()
  local n = 0
  for _, e in ipairs(list) do
    local a, o = e.a, e.hall
    local far = (e.px - ct[1]) ^ 2 + (e.pz - ct[3]) ^ 2 > M.FAR * M.FAR
    if not a.hidden and not a._sceneClearA and not far and M.inView( -- townfit4: a disc scene hides our buildings (polish/SceneClearA) - their doors stood alone in the picture
vp, e.px, (e.py or (o and o.y) or 0) + 11, e.pz) then
      local front = false                     -- (seen from outside only: a door in the wall next to the camera keeps the game's clear pane, so it never hides Wes)
      if o and sh then
        local eu, ev = M.toLocal(o, ex, ez)
        front = ev > 0.5
        if front then
          local L = e.look or { plain = M.PLAIN.home }
          local mq = meshOf(o)
          g.push("all")
          g.setShader(sh)
          sh:send("viewProj", "row", rows4(vp))
          sh:send("hallM", "row", { { o.ax, 0, o.nx, o.x }, { 0, 1, 0, o.y }, { o.az, 0, o.nz, o.z }, { 0, 0, 0, 1 } })
          sh:send("flipY", -1)
          sh:send("eyeL", { eu, ey - o.y, ev })
          sh:send("box", { o.w / 2 + M.PAD, o.h + M.PAD, o.depth or M.DEPTH, o.w / 2 })
          sh:send("openH", o.h)
          local W, F = L.wall, L.floor
          sh:send("wallTex", W and W.img or whiteTex()); sh:send("floorTex", F and F.img or whiteTex())
          sh:send("wallR", W and W.r or { 0, 1, 0, 1 }); sh:send("floorR", F and F.r or { 0, 1, 0, 1 })
          sh:send("tiles", { W and W.tu or 8, W and W.tv or 8, F and F.tu or 8, F and F.tv or 8 })
          sh:send("useTex", { W and 1 or 0, F and 1 or 0 })
          local P = L.plain
          sh:send("wallC", P[1]); sh:send("floorC", P[2]); sh:send("trimC", P[3]); sh:send("lampC", P[4])
          g.setColor(1, 1, 1, 1)
          g.setMeshCullMode("none")
          g.setBlendMode("replace")
          -- (the ordinary depth test, one pass: whatever stands in front - a wall, a canopy, a lintel, a person - covers it)
          g.setDepthMode("lequal", true)
          g.draw(o.depth and mq[2] or mq[1])
          g.pop()
          n = n + 1
        end
      end
      M.inPass = true
      local ok, er
      if o and not front and o.nz > -0.5 then ok = true  -- (from behind: it stands in a wall; only a door in the wall by the camera shows its pane)
      elseif e.leaves and front then ok, er = pcall(drawLeaves, e, vp, view, opts) elseif e.draw0 and o and M.FOLD[tostring(e.def.look.room) .. "/" .. tostring(e.def.look.set)] then ok, er = pcall(drawFolded, e, vp, view, opts) elseif e.draw0 and o then ok, er = pcall(drawFitted, e, vp, view, opts) elseif e.draw0 then ok, er = pcall(e.draw0, a, vp, view, opts) else ok = true end
      M.inPass = false
      if not ok then M.stats.drawErr = tostring(er) end
    end
  end
  M.stats.drawn = n
  return n
end

-- ---- over the threshold ---------------------------------------------------------------------------------------------------
local function entryOf(d)
  local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
  local st = HD and HD.state
  for _, e in ipairs(st and st.list or {}) do if e.def == d or (d.id and e.def.id == d.id) then return e end end
  return nil
end
M.entryOf = entryOf

local function letGo(f, w)
  if f and w then
    w.off = true
    if f.autoMove == w.auto then f.autoMove = nil end
    if rawget(f, "tryMove") == w.free then f.tryMove = nil end
  end
end
-- (the hall is not in the room's collision: Wes's own steps, without it)
local function freeMove(w)
  w.free = function(self, mx, mz) local p = self.player; p.x, p.z, p.y = p.x + mx, p.z + mz, w.y; return true end
  return w.free
end
local function steer(f, w, tx, tz)
  local p = f.player
  local dx, dz = tx - p.x, tz - p.z
  local l = sqrt(dx * dx + dz * dz)
  if l < 1e-3 then return 0 end
  local DS = require("src.colosseum.plus.polish.DoorStepB")
  w.auto[1], w.auto[2] = DS.stick(f.camYaw or 0, dx / l, dz / l)
  w.auto[3], w.auto[4] = 1, false
  return l
end

-- PlusField's door pass: Wes on the warp circle of an open door (`inD`) -> true (change rooms now), false (hold on: he is
-- walking in), nil (nothing to do with it)
function M.gate(d, f, inD)
  if not (M.ON and d and d.look and f and f.player) then return nil end
  local w = M.go
  if w then
    if w.d ~= d and w.d.id ~= d.id then return nil end
    if w.done then letGo(f, w); M.go = nil; return true end
    return false
  end
  if not inD then return nil end
  if M.out then return false end
  local e = entryOf(d)
  if not (e and e.hall and not e.a.hidden) then return nil end
  local u, v = M.toLocal(e.hall, f.player.x, f.player.z)
  if v <= 0 or v > 40 or abs(u) > 24 then return nil end
  local DS = package.loaded["src.colosseum.plus.polish.DoorStepB"]
  if DS and DS.state then DS.release(f) end
  if f.autoMove ~= nil then return nil end    -- (someone else walks him)
  w = { e = e, d = d, rec = f.rec, t = 0, auto = { 0, 0, 0, false }, y = f.player.y }
  M.go = w
  w.cam = f.camTarget and { f.camTarget[1], f.camTarget[2], f.camTarget[3] }
  f.autoMove = w.auto
  f.tryMove = freeMove(w)
  steer(f, w, M.toWorld(e.hall, 0, -M.deep(e.hall)))
  M.stats.ins = M.stats.ins + 1
  return false
end

-- is a panel held open by one of the walks (hm/HmDoor's own distance rule waits)? / held shut behind him?
function M.holdOpen(a) local w = M.go or M.out; return M.ON and w ~= nil and w.e.a == a end
function M.holdShut(e, p)
  if not (M.ON and e.behind) then return false end
  local o = e.hall
  if not (o and p) then e.behind = nil; return false end
  local u, v = M.toLocal(o, p.x, p.z)
  local h = rad(p.facing or 0)
  local into = -(sin(h) * o.nx + cos(h) * o.nz)
  if sqrt(u * u + v * v) > 36 or into > 0.5 then e.behind = nil; return false end -- he left, or turned back to it
  return true
end

local function openNow(e)
  local a = e.a
  local ok = pcall(function()
    local PA = require("src.colosseum.models.PropAnim")
    PA.hold(a, a.doorRow and a.doorRow.open or 0, true)
  end)
  a.state = "open"
  return ok
end
M.openNow = openNow

-- per frame (PlusField, after the walk-in sequence): the two walks
function M.update(pf, f, set, dt)
  if not (M.ON and f and f.player) then return end
  dt = dt or 1 / 60
  local p = f.player
  local ev = f.events
  local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
  local st = HD and HD.state
  -- the walk in
  local w = M.go
  if w then
    w.t = w.t + dt
    local busy = ev and (ev.box or ev.choiceBox)
    if f.rec ~= w.rec or busy or w.t > M.THROUGH_CAP + 1.5 then letGo(f, w); M.go = nil -- (a door pass that never asks again: let go, the last block puts him back out)
    else
      local o = w.e.hall
      local _, v = M.toLocal(o, p.x, p.z)
      if v <= -M.deep(o) + 0.6 or w.t > M.THROUGH_CAP then
        if w.t > M.THROUGH_CAP then M.stats.capped = M.stats.capped + 1 end
        w.done = true
        w.auto[3] = 0
      else steer(f, w, M.toWorld(o, 0, -M.deep(o) - 2)) end
      M.camHold(f, w)
    end
    return
  end
  -- the walk out: Wes was put in front of a door whose room he has just left
  if f.rec ~= M.rec then
    local from = M.rec and M.rec.name
    letGo(f, M.out)
    M.rec, M.out, M.arrive = f.rec, nil, from and { from = from, t = 0 } or nil
  end
  local ar = M.arrive
  if ar and st and st.rec == f.rec then
    ar.t = ar.t + dt
    if ar.t > 1.2 or not (ev and ev.phase) then M.arrive = nil
    else
      for _, e in ipairs(st.list) do
        local o = e.hall
        if o and not e.a.hidden and type(e.def.to) == "table" and e.def.to.room == ar.from then
          local u, v = M.toLocal(o, p.x, p.z)
          local h = rad(p.facing or 0)
          M.stats.arrive = ("%s u %.1f v %.1f face %.0f y %.1f/%.1f auto %s"):format(tostring(e.def.id), u, v, p.facing or -1, p.y or 0, o.y, tostring(f.autoMove ~= nil))
          if v > 5 and v < 34 and abs(u) < 12 and sin(h) * o.nx + cos(h) * o.nz > 0.7 and abs((p.y or 0) - o.y) < 12 and f.autoMove == nil then
            M.arrive = nil
            local q = { e = e, rec = f.rec, t = 0, auto = { 0, 0, 0, false }, x = p.x, z = p.z, y = p.y, face = p.facing }
            M.out = q
            openNow(e)
            p.x, p.z = M.toWorld(o, 0, -min(5, M.deep(o)))
            f.autoMove = q.auto
            f.tryMove = freeMove(q)
            q.cam = { q.x, (q.y or 0) + (f.camHeight or 9), q.z }
            M.camHold(f, q)
            M.stats.outs = M.stats.outs + 1
            break
          end
        end
      end
    end
  end
  w = M.out
  if w then
    if not (ev and ev.phase) then w.t = w.t + dt end
    local d2 = (p.x - w.x) ^ 2 + (p.z - w.z) ^ 2
    local _, v = M.toLocal(w.e.hall, p.x, p.z)
    local _, vEnd = M.toLocal(w.e.hall, w.x, w.z)
    local busy = ev and (ev.box or ev.choiceBox)
    if not (ev and ev.phase) and (d2 < 9 or v >= vEnd - 0.5 or w.t > M.OUT_CAP or busy) then
      if d2 >= 9 then p.x, p.z = w.x, w.z; if w.t > M.OUT_CAP then M.stats.capped = M.stats.capped + 1 end end
      p.y = w.y
      letGo(f, w)
      M.out = nil
      w.e.behind = true                        -- the door shuts behind him (hm/HmDoor asks M.holdShut)
    else
      if f.autoMove == nil then f.autoMove = w.auto end    -- (the road's own arrival lock lets go of it)
      if M.onRoad(f) then f.camYaw = math.atan2(w.e.hall.nx, w.e.hall.nz) end -- (the road's camera arrives behind Wes: inside the house)
      steer(f, w, w.x, w.z)
      M.camHold(f, w)
    end
    return
  end
  -- never left standing in a wall (a record written during a walk, a walk cut short)
  if st and st.rec == f.rec and not (ev and ev.phase) then
    for _, e in ipairs(st.list) do
      local o = e.hall
      if o and M.inHall(o, p.x, p.z, p.y) then
        p.x, p.z = M.toWorld(o, 0, 14)
        M.stats.rescued = M.stats.rescued + 1
        break
      end
    end
  end
end

-- the camera stays on the doorstep while he is in the hall (from inside the wall it would be pulled in to his back)
function M.camHold(f, w)
  local c, h = f.camTarget, w.cam
  if c and h then c[1], c[2], c[3] = h[1], h[2], h[3] end
end

return M
