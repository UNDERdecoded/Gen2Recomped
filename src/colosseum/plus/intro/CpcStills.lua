-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS: THE DELIVERY RECORD (cpwreck5; user 2026-12-26: "After the new ships hold, then show screenshots
-- of them in their actual map locations"). Right after THE MANIFEST (the carrier's hold), the sixteen are shown where the
-- player will find them: one SURVEILLANCE STILL per legendary, rendered at run time from the REAL C+ room (the room's own
-- definition in plus/data/rooms, built by the game's own room code - hm/HmGround, its looks, its props - on the player's own
-- disc data), with the legendary posed at its spot (the room's legendShow / captive / pod entry) and the room's REAL title.
-- The stills end on a 4x4 wall of all sixteen and the AERIE II's last fix over the ice road (CPLUS-AERIE2-1's boarding tether).
-- How: a LIGHT FIELD (a Field object with no scripts, events, bag or shop - field/Field is not changed) loads the room's base,
-- the + ground code dresses it with a STUB session (reads the real + flags, writes nothing: no visited marks, no toasts),
-- the camera is set at the spot and the field's own draw3d renders ONE frame into a canvas; then everything is released.
-- One room per frame, behind a static burst (the load hitch hides there). Kept in memory only - never written anywhere.
-- Original code. -- cpwreck5

local M = {}
local Ahead = require("src.colosseum.plus.intro.CpcStillsAhead") -- cpcanim4: the pictures built ahead, a slice a frame; none is given up
M.OFF = false
M.stats = { renders = 0, fails = 0, ms = {}, maxMs = 0, err = nil, lastWhy = nil }

-- the sixteen in THE MANIFEST's order (CpcShots.MANIFEST; CPLUS-AERIE2-1's terminals use the same order). room = the room
-- the quest ends in (legendaries.lua LQ01-LQ16 where / area); region = the place's name in legendaries.lua.
-- cam (optional) = { yaw = deg from the spot, dist, up, fov, at } overrides for rooms where the automatic framing hits a wall.
M.TARGETS = {
  { who = "groudon", room = "plus:lq04_rig", region = "SUNSCAR CALDERA", lq = "LQ04" },
  { who = "kyogre", room = "plus:lq05_cage", region = "SALTWIND DEEP", lq = "LQ05" },
  { who = "latias", room = "plus:saltwind_isles", region = "THE LIGHTHOUSE ISLE", lq = "LQ06" },
  { who = "latios", room = "plus:wreck_cabin", region = "THE WRECK REEF", lq = "LQ07" },
  { who = "lugia", room = "plus:whirl_shoals", region = "BEYOND THE ISLES", lq = "LQ08", cam = { yaw = 55, dist = 110, up = 0.25 }, overlay = true }, -- (from the south the mast hides it) cpwreck5: + the thermal lock (the shoals' rock wall still filled the frame)
  { who = "regirock", room = "plus:lq10_vault", region = "UNDER SABLE FLATS", lq = "LQ10" },
  { who = "regice", room = "plus:lq11_vault", region = "HIGHMESA'S COLD CAVES", lq = "LQ11" },
  { who = "registeel", room = "plus:lq12_chamber", region = "RUSTGATE", lq = "LQ12" },
  { who = "rayquaza", room = "plus:lq09_crown", region = "HIGHMESA SPIRE", lq = "LQ09" },
  { who = "jirachi", room = "plus:lq13_dome", region = "MESA OBSERVATORY", lq = "LQ13", cam = { yaw = 150, dist = 48, up = 0.1, fov = 34 } }, -- (from the south the great telescope fills the frame)
  { who = "deoxys", room = "plus:lq14_lab3", region = "SELENE DEEP LAB", lq = "LQ14" },
  { who = "celebi", room = "plus:lq15_heart", region = "THE TIME GROVE", lq = "LQ15", cam = { fov = 34 } },
  { who = "hooh", room = "plus:e12_crown", region = "MT. BATTLE SUMMIT", lq = "LQ16" },
  { who = "articuno", room = "plus:lq01_chamber", region = "FROSTVEIN HOLLOW", lq = "LQ01", cam = { dist = 110, up = -0.05, at = 0.5, maxY = 58, fov = 58 }, overlay = true }, -- (under the cave's drooping roof: obstacles.roof 90 - 20)
  { who = "zapdos", room = "plus:lq02_mesa", region = "THE STORM MAST", lq = "LQ02" },
  { who = "moltres", room = "plus:lq03_depot", region = "THE KILN CAR", lq = "LQ03" },
}
M.SHIP_ROOM = "plus:ice_road" -- CPLUS-AERIE2-1: the boarding tether is on the ice road
M.DEX = { groudon = 383, kyogre = 382, latias = 380, latios = 381, lugia = 249, regirock = 377, regice = 378, registeel = 379, rayquaza = 384,
  jirachi = 385, deoxys = 386, celebi = 251, hooh = 250, articuno = 144, zapdos = 145, moltres = 146 }
M.NAME = { hooh = "HO-OH" }

-- ---- pure helpers (tests) ---------------------------------------------------------------------------------------------------
-- the legendary's spot in a room definition: legendShow first, then any captive / pod entry of that species (depth <= 5)
function M.spot(def, species)
  if type(def) ~= "table" then return nil end
  local ls = def.legendShow
  if type(ls) == "table" and ls.species == species and ls.x and ls.z then
    return { x = ls.x, y = ls.y, z = ls.z, f = ls.f or 0, h = ls.h or 30, from = "legendShow" }
  end
  local found
  local seen = {}
  local function walk(t, d)
    if found or d > 5 or seen[t] then return end
    seen[t] = true
    if t.species == species and type(t.x) == "number" and type(t.z) == "number" then
      local h = t.mh or t.h or 30
      if t.r and t.h and not t.mh then h = t.h * 0.62 end -- a pod (r, h): the body fills ~60% of it
      found = { x = t.x, y = t.y, z = t.z, f = t.f or 0, h = h, from = t.id or "entry" }
      return
    end
    for k, v in pairs(t) do if type(v) == "table" and k ~= "legendShow" then walk(v, d + 1) end end
  end
  walk(def, 0)
  return found
end

-- the still's camera: from the spot toward the room's way in (its first entry), above, inside the ground's box
function M.camFor(def, sp, tgt)
  local o = (tgt and tgt.cam) or {}
  local h = sp.h or 30
  local e = def.entries and def.entries[1]
  local dx, dz = 0, 1
  if e and (e[1] or e.x) then
    dx, dz = (e[1] or e.x or 0) - sp.x, (e[3] or e.z or 0) - sp.z
    local l = math.sqrt(dx * dx + dz * dz)
    if l < 1 then dx, dz = 0, 1 else dx, dz = dx / l, dz / l end
  end
  if o.yaw then local a = math.rad(o.yaw); dx, dz = math.sin(a), math.cos(a) end
  local dist = o.dist or math.max(60, math.min(300, h * 2.3 + 34))
  local y0 = sp.y or 0
  local at = { sp.x, y0 + h * (o.at or 0.45), sp.z }
  local eye = { sp.x + dx * dist, y0 + h * 0.55 + dist * (o.up or 0.3), sp.z + dz * dist }
  local g = def.ground
  if type(g) == "table" and g.x0 and g.x1 and g.z0 and g.z1 and not o.free then
    local pad = 14
    eye[1] = math.max(g.x0 + pad, math.min(g.x1 - pad, eye[1]))
    eye[3] = math.max(g.z0 + pad, math.min(g.z1 - pad, eye[3]))
  end
  return eye, at, o.fov or 50
end

-- the screen point of a world point (ModelMesh's row-major matrices); nil behind the camera
function M.project(vp, p, w, h)
  if not vp then return nil end
  local x = vp[1] * p[1] + vp[2] * p[2] + vp[3] * p[3] + vp[4]
  local y = vp[5] * p[1] + vp[6] * p[2] + vp[7] * p[3] + vp[8]
  local ww = vp[13] * p[1] + vp[14] * p[2] + vp[15] * p[3] + vp[16]
  if ww <= 0.01 then return nil end
  return (x / ww + 1) * 0.5 * w, (1 - y / ww) * 0.5 * h
end

-- ---- the context: content + flags --------------------------------------------------------------------------------------------
M.CONTENT = nil -- a harness may set the + content (PlusContent.load()) when no session runs
local function session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active or nil
end
function M.content()
  local s = session()
  local c = s and s.watcher and s.watcher.content
  return c or M.CONTENT
end

-- a stub session: the real + flags are READ (props / looks follow the save), nothing is written
local function stubSession(content, roomId)
  local real = session()
  local rs = real and real.store
  local store = {
    doc = {},
    flag = function(_, k) if rs and rs.flag then local ok, v = pcall(rs.flag, rs, k); return ok and v or nil end return nil end,
    setFlag = function() end, save = function() end, quest = function() return nil end,
  }
  local s = { store = store, watcher = { content = content }, time = 0, toast = function() end, cpcStill = true }
  local P = require("src.colosseum.plus.PlusField")
  local p = setmetatable({ s = s, injected = 0, triggers = 0, warps = 0, lastWarp = { room = roomId, entry = 1 }, walks = {} }, { __index = P })
  p.field = function() return nil end -- never the live field
  s.field = p
  return s, p
end

-- a LIGHT FIELD: the Field class's methods on our own object (no scripts / events / bag / shop: nothing runs or saves)
local function lightField(pf, low)
  local Field = require("src.colosseum.field.Field")
  local f = setmetatable({}, Field)
  f.cache, f.index = pf.cache, pf.index
  f.quality = low and "half" or "full"
  f.scaleIx = 1
  f.fonts, f.touches = {}, {}
  f.stats3d = { drawcalls = 0 }
  f.frameMs, f.frameMax, f.fpsT, f.updMs, f.drawMs = 0, 0, 0, 0, 0
  f.rooms, f.byName = {}, {}
  for _, rec in ipairs(f.index.rooms or {}) do if rec.ccd then f.rooms[#f.rooms + 1] = rec end end
  for _, list in ipairs({ f.index.models or {}, f.index.trainers or {} }) do
    for _, rec in ipairs(list) do local l = f.byName[rec.name]; if not l then l = {}; f.byName[rec.name] = l end; l[#l + 1] = rec end
  end
  f.flags = pf.flags -- read by + conditions only
  f.npcs = {}
  f.cpcStill = true
  return f
end

local function legendActor(f, species, sp)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, species, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, mdl = pcall(A.model, f, rec)
  if not (ok and mdl and mdl.mesh) then return nil end
  local y = sp.y
  if not y and f.coll then y = f.coll:floorAt(sp.x, sp.z, 400, 800) end
  local a = A.new(mdl, nil, sp.x, y or 0, sp.z, sp.f or 0)
  local info = d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  if a.clip and a.clip.frames then a.frame = a.clip.frames * 0.35 end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = math.max(0.1, math.min(4, (sp.h or 30) / math.max(1, mh)))
  local bmin = (mdl.rec and mdl.rec.bmin and mdl.rec.bmin[2]) or 0
  local lift = -bmin * sc
  if sp.from == "legendShow" then -- as the room shows it (legends/LegendField + LegendGround.showY: the idle's lowest point + def.y)
    lift = 0
    a.lgScale = sc
    local okY, yy = pcall(require("src.colosseum.plus.legends.LegendGround").showY, f, a, { x = sp.x, y = sp.y, z = sp.z }, 0)
    if okY and yy then a.y = yy end
  end
  a.feetY, a.topY = a.y + lift + bmin * sc, a.y + lift + bmin * sc + mh * sc -- (the lock brackets frame these)
  a.cx, a.cz = sp.x, sp.z
  -- the framing guard: the POSED skeleton's world box (a flyer's idle hovers well above its origin: Zapdos on the mast)
  pcall(function()
    local mesh = mdl.mesh
    if mesh.skin and a.clip then mesh:setPose(a.clip, a.frame) end
    local sk = mesh.skin and mesh.skin.skeleton
    if not (sk and sk.world) then return end
    local W = a:world()
    local x0, y0, z0, x1, y1, z1 = 1e9, 1e9, 1e9, -1e9, -1e9, -1e9
    for j = 1, sk.n or #sk.world do
      local q = sk.world[j]
      if q then
        local x = W[1] * q[4] + W[2] * q[8] + W[3] * q[12] + W[4]
        local y = W[5] * q[4] + W[6] * q[8] + W[7] * q[12] + W[8]
        local z = W[9] * q[4] + W[10] * q[8] + W[11] * q[12] + W[12]
        x0, y0, z0, x1, y1, z1 = math.min(x0, x), math.min(y0, y), math.min(z0, z), math.max(x1, x), math.max(y1, y), math.max(z1, z)
      end
    end
    if y1 > y0 then
      local pad = (y1 - y0) * 0.18 + 2
      local f0, t0 = a.feetY, a.topY -- the union with the record's box (the joints alone miss heads / fins / wings)
      a.feetY, a.topY = math.min(f0, y0 - pad), math.max(t0, y1 + pad)
      local k = (y0 > t0 or y1 < f0) and 1 or 0.5 -- a hover clear of the record's box: the joints' centre
      a.cx, a.cz = sp.x + ((x0 + x1) / 2 - sp.x) * k, sp.z + ((z0 + z1) / 2 - sp.z) * k
    end
  end)
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, sn = math.cos(r) * sc, math.sin(r) * sc
    return { c, 0, sn, self.x, 0, sc, 0, self.y + lift, -sn, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.cpcStill, a.stillRec = 0, true, rec
  return a
end

-- the framing guard, measured: the legendary alone drawn small with the still's camera, its pixels' box read back
-- (normalized 0..1, y down) - exact whatever its clip does (a hover, a root offset, a net)
local probe
function M.locate(f, a, aspect)
  local g = love.graphics
  local pw, ph = 192, math.max(32, math.floor(192 / aspect))
  if not probe or probe.w ~= pw or probe.h ~= ph then
    if probe then pcall(probe.c.release, probe.c) end
    probe = { c = g.newCanvas(pw, ph), w = pw, h = ph }
  end
  local vp, view = f:camera(pw, ph)
  g.push("all")
  g.setCanvas({ probe.c, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setDepthMode("lequal", true)
  pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
  g.pop()
  local okI, img = pcall(probe.c.newImageData, probe.c)
  if not okI or not img then return nil end
  local x0, y0, x1, y1 = pw, ph, -1, -1
  for yy = 0, ph - 1, 2 do
    for xx = 0, pw - 1, 2 do
      local _, _, _, al = img:getPixel(xx, yy)
      if al > 0.05 then if xx < x0 then x0 = xx end; if xx > x1 then x1 = xx end; if yy < y0 then y0 = yy end; if yy > y1 then y1 = yy end end
    end
  end
  img:release()
  if x1 < 0 then return nil end
  return { (x0 - 1) / pw, (y0 - 1) / ph, (x1 + 2) / pw, (y1 + 2) / ph }
end

-- aim the light field's camera so the measured box sits centred at ~fill of the frame height (two passes)
function M.aim(f, a, eye, at, fov, aspect, fill, maxY)
  local function set(e, t)
    if maxY and e[2] > maxY then e = { e[1], maxY, e[3] } end -- (a room with a low roof: the eye stays under it)
    local dx, dy, dz = e[1] - t[1], e[2] - t[2], e[3] - t[3]
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    f.camTarget = { t[1], t[2], t[3] }
    f.camYaw = math.atan2(dx, dz)
    f.camPitch = math.asin(math.max(-0.99, math.min(0.99, dy / math.max(1e-3, dist))))
    f.camDist, f.camDistEff, f.camFov = dist, dist, fov
  end
  set(eye, at)
  local box
  for pass = 1, 3 do
    box = M.locate(f, a, aspect)
    if not box then -- nothing on screen: look from wider once
      if pass == 1 then local wf = f.camFov; f.camFov = 110; box = M.locate(f, a, aspect); f.camFov = wf end
      if not box then return false end
      local th = math.tan(math.rad(110) / 2)
      local tf = math.tan(math.rad(fov) / 2)
      box = { 0.5 + (box[1] - 0.5) * th / tf, 0.5 + (box[2] - 0.5) * th / tf, 0.5 + (box[3] - 0.5) * th / tf, 0.5 + (box[4] - 0.5) * th / tf }
    end
    local cx, cy = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
    local bh = math.max(box[4] - box[2], (box[3] - box[1]) / aspect)
    if math.abs(cx - 0.5) < 0.04 and math.abs(cy - 0.5) < 0.05 and math.abs(bh - fill) < 0.1 then break end
    -- the box centre's ray, at the target's distance: the new target; then back off / close in to the wanted fill
    local t = f.camTarget
    local cp = math.cos(f.camPitch)
    local e = { t[1] + math.sin(f.camYaw) * cp * f.camDist, t[2] + math.sin(f.camPitch) * f.camDist, t[3] + math.cos(f.camYaw) * cp * f.camDist }
    local fw = { t[1] - e[1], t[2] - e[2], t[3] - e[3] }
    local l = math.sqrt(fw[1] ^ 2 + fw[2] ^ 2 + fw[3] ^ 2); fw = { fw[1] / l, fw[2] / l, fw[3] / l }
    local rt = { -fw[3], 0, fw[1] }; local rl = math.sqrt(rt[1] ^ 2 + rt[3] ^ 2); rt = { rt[1] / rl, 0, rt[3] / rl }
    local up = { rt[2] * fw[3] - rt[3] * fw[2], rt[3] * fw[1] - rt[1] * fw[3], rt[1] * fw[2] - rt[2] * fw[1] }
    local tv = math.tan(math.rad(fov) / 2)
    local nx, ny = (cx * 2 - 1) * tv * aspect, (1 - cy * 2) * tv
    local d = { fw[1] + rt[1] * nx + up[1] * ny, fw[2] + rt[2] * nx + up[2] * ny, fw[3] + rt[3] * nx + up[3] * ny }
    local nt = { e[1] + d[1] * l, e[2] + d[2] * l, e[3] + d[3] * l }
    local k = math.max(0.6, math.min(1.8, bh / fill))
    if l * k > 420 then k = 420 / l elseif l * k < 26 then k = 26 / l end
    local ne = { nt[1] + (e[1] - nt[1]) * k, nt[2] + (e[2] - nt[2]) * k, nt[3] + (e[3] - nt[3]) * k }
    set(ne, nt)
  end
  return true
end

-- leave nothing of the still behind in the + singletons (the live field's next tick finds them clean)
local function releaseField(f)
  if not f then return end
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  if G and G.state and G.state.f == f then pcall(G.exit, G.state) end
  local R = package.loaded["src.colosseum.plus.road.RoadPatch"]
  if R and R.state and R.state.f == f then pcall(R.exit, R.state) end
  for _, nm in ipairs({ "src.colosseum.plus.space.SpaceLook", "src.colosseum.plus.ocean.OceanField", "src.colosseum.plus.umbral.UmbralLook" }) do
    local L = package.loaded[nm]
    if L and type(L.state) == "table" and L.state.f == f then
      if type(L.exit) == "function" then pcall(L.exit, L.state) end
      L.state = nil
    end
  end
  pcall(f.unloadRoom, f)
  if f.canvas then pcall(f.canvas.release, f.canvas); f.canvas = nil end
end
M.releaseField = releaseField

-- cpwreck5: the thermal lock's shaders (mask = the body's silhouette in the draw colour; heat = a heat palette by brightness)
local thermal
function M.thermalShader()
  if thermal ~= nil then return thermal or nil end
  local ok, res = pcall(function()
    local g = love.graphics
    return {
      mask = g.newShader([[ vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { float a = Texel(t, uv).a; return vec4(c.rgb * c.a * a, a * c.a); } ]]),
      heat = g.newShader([[
        vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
          vec4 p = Texel(t, uv);
          if (p.a < 0.01) discard;
          float l = clamp(dot(p.rgb / max(p.a, 0.001), vec3(0.3, 0.59, 0.11)) * 1.25 + 0.15, 0.0, 1.0);
          vec3 h = mix(vec3(0.15, 0.1, 0.6), vec3(0.95, 0.15, 0.25), smoothstep(0.0, 0.4, l));
          h = mix(h, vec3(1.0, 0.85, 0.2), smoothstep(0.35, 0.75, l));
          h = mix(h, vec3(1.0, 1.0, 0.95), smoothstep(0.75, 1.0, l));
          return vec4(h, p.a) * c;
        }]]),
    }
  end)
  thermal = ok and res or false
  return thermal or nil
end

-- ONE still: the target's room built and drawn into a w x h canvas. Returns canvas, info { title, sx, sy, r, ms } or nil, why.
function M.render(pf, i, w, h, low)
  if M.OFF then return nil, "off" end
  local tgt = (type(i) == "table") and i or M.TARGETS[i] -- cpwreck5: or a VIEW target { room, view = { eye, at, fov } } (a plain room shot, no legendary)
  local c = M.content()
  if not (tgt and c and c.rooms and pf and pf.cache and pf.index) then return nil, "no content / cache" end
  local def = c.rooms[tgt.room]
  if not def then return nil, "no room " .. tostring(tgt.room) end
  local Shots = require("src.colosseum.plus.intro.CpcShots")
  local species = tgt.who and Shots.SPECIES[tgt.who] and Shots.SPECIES[tgt.who][1]
  local sp = tgt.view and { x = tgt.view.at[1], y = tgt.view.at[2], z = tgt.view.at[3] } or (species and M.spot(def, species))
  if not sp then return nil, "no spot for " .. tostring(tgt.who) end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local f = lightField(pf, low)
  local s, p = stubSession(c, tgt.room)
  local tm = {}
  -- cpwreck5 (coordinator: the 102 s first render): the first-ever still of a room whose ORIGINAL .glb props were never converted
  -- on this machine ran PlusModelImport's convert + disc guard (~100 s, thousands of textures compared) inside the frame. A still
  -- never converts: such a prop is left out of this picture (the room converts it as usual when the player is there).
  local okMI, MI = pcall(require, "src.colosseum.plus.PlusModelImport")
  local oConv = okMI and type(MI) == "table" and MI.convert or nil
  if M.ALLOW_CONVERT then oConv = nil end -- (harness views of a fresh cache)
  if oConv then MI.convert = function() M.stats.noConvert = (M.stats.noConvert or 0) + 1; return nil, { "stills: no convert" } end end
  local okAll, res = pcall(function()
    local ix = p:roomIndex(f, tgt.room)
    if not ix then error("roomIndex " .. tgt.room) end
    Ahead.room(f, ix) -- cpcanim4: (a picture drawn ahead: its textures go to the worker threads)
    f:loadRoom(ix, 1)
    f.playerHidden = true
    tm.load = love.timer.getTime()
    local dt = 1 / 20
    local R = require("src.colosseum.plus.road.RoadPatch")
    local G = require("src.colosseum.plus.hm.HmGround")
    if def.road and f.rec and f.rec.plusRoom and not R.state then -- cpwreck5 (never while a live road state exists): a ROAD room: its segment built at once (RoadPatch.enter, not the
      -- staged / session-hooked tick: no loading bar, no travel seam, no input hooks installed from a still)
      if not f.player then f.player = { x = sp.x, y = 0, z = sp.z, f = 0 } end
      local okE, st = pcall(R.enter, s, f)
      if okE and type(st) == "table" then st.texCache = f.texCache; R.state = st else tm.road = tostring(st) end
    end
    for k = 1, (low and 14 or 24) do -- (a few ticks: the room's snow / mist / embers are in the air when the shutter goes)
      if def.road and R.state and R.state.f == f then pcall(R.update, R.state, dt) end -- cpwreck5
      local okG, eG = pcall(G.tick, s, f, dt)
      if not okG then error("ground " .. tostring(eG)) end
      if k == 1 then pcall(p.inject, p, f); tm.enter = love.timer.getTime() end -- the room's props + people (their own conditions, on the real flags)
    end
    if tgt.view then -- cpwreck5: a plain room shot (harness / sheets): the given eye -> at, no legendary
      local e, t = tgt.view.eye, tgt.view.at
      local rs = R.state
      if rs and rs.f == f and rs.frame and rs.coll then -- (a road: x across / z along the road, y above the ground there)
        local function w(v) local x, z = rs.frame:toWorld(v[1], v[3]); return { x, rs.coll:sample(x, z) + v[2], z } end
        e, t = w(e), w(t)
      end
      local dx, dy, dz = e[1] - t[1], e[2] - t[2], e[3] - t[3]
      local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
      f.camTarget, f.camYaw = { t[1], t[2], t[3] }, math.atan2(dx, dz)
      f.camPitch = math.asin(math.max(-0.99, math.min(0.99, dy / math.max(1e-3, dist))))
      f.camDist, f.camDistEff, f.camFov, f.far = dist, dist, tgt.view.fov or 50, math.max(f.far or 3000, 6000)
      local cv = g.newCanvas(w, h)
      g.push("all"); g.setCanvas(cv); g.clear(0, 0, 0, 1); f:draw3d({ view = { x = 0, y = 0, w = w, h = h } }); g.pop()
      tm.dbg = "road " .. tostring(tm.road or (R.state and R.state.f == f and "ok" or "none")) .. " npcs " .. #(f.npcs or {}) .. " props " .. #(f.props or f.plusProps or {})
      return { canvas = cv, info = { title = def.title or tgt.room, region = tgt.region, sx = w / 2, sy = h / 2, r = h * 0.2 } }
    end
    -- the legendary: ours, at its spot (any copy the room's own code placed is taken out)
    local a = legendActor(f, species, sp)
    if not a then error("no model for " .. tgt.who) end
    local keep = {}
    for _, n in ipairs(f.npcs or {}) do
      local nr = n.m and n.m.rec
      if not (n.legendShow or (nr and (nr == a.stillRec or (nr.file and nr.file == a.stillRec.file)))) then keep[#keep + 1] = n end
    end
    keep[#keep + 1] = a
    f.npcs = keep
    -- the camera
    local eye, at, fov = M.camFor(def, { x = a.cx, z = a.cz, f = sp.f, y = a.feetY, h = a.topY - a.feetY }, tgt)
    Ahead.stop("draw") -- cpcanim4: (the room's first drawing: one long piece)
    tm.ticks = love.timer.getTime()
    tm.dbg = ("y %.0f feet %.0f top %.0f c %.0f,%.0f eye %.0f,%.0f,%.0f"):format(a.y, a.feetY, a.topY, a.cx, a.cz, eye[1], eye[2], eye[3])
    f.far = math.max(f.far or 3000, 4000)
    local aimed = M.aim(f, a, eye, at, fov, w / h, tgt.fill or 0.5, tgt.cam and tgt.cam.maxY)
    local box = M.locate(f, a, w / h)
    tm.dbg = tm.dbg .. (" aimed %s box %s"):format(tostring(aimed), box and ("%.2f,%.2f,%.2f,%.2f"):format(box[1], box[2], box[3], box[4]) or "none")
    -- one frame into our canvas
    local cv = g.newCanvas(w, h)
    g.push("all")
    g.setCanvas(cv)
    g.clear(0, 0, 0, 1)
    f:draw3d({ view = { x = 0, y = 0, w = w, h = h } })
    g.pop()
    if tgt.overlay then -- (a room whose look buries the spot - the Cold-Plant's ice and roof: the legendary laid over as a thermal lock)
      local ov = g.newCanvas(w, h)
      local vp, view = f:camera(w, h)
      g.push("all")
      g.setCanvas({ ov, depth = true }); g.clear(0, 0, 0, 0, true, 1); g.setDepthMode("lequal", true)
      pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
      g.setCanvas(cv); g.setDepthMode("always", false)
      -- cpwreck5 (coordinator: the lock read faint): a THERMAL IMAGE - the room dimmed and cooled, the body in a heat palette
      -- (cold blue -> red -> yellow -> white by its own brightness) inside a hard cyan outline + soft glow
      g.setBlendMode("multiply", "premultiplied"); g.setColor(0.42, 0.5, 0.62, 1); g.rectangle("fill", 0, 0, w, h)
      g.setBlendMode("add")
      local sh = M.thermalShader()
      g.setShader(sh and sh.mask or nil)
      g.setColor(0.1, 0.45, 0.65, 0.35)
      local R = math.max(3, math.floor(h / 90))
      for k = 0, 15 do local an = k / 16 * math.pi * 2; g.draw(ov, math.cos(an) * R * 2.2, math.sin(an) * R * 2.2) end -- the glow
      g.setColor(0.45, 1, 1, 1)
      for k = 0, 7 do local an = k / 8 * math.pi * 2; g.draw(ov, math.cos(an) * R, math.sin(an) * R) end -- the outline
      g.setBlendMode("alpha"); g.setShader(sh and sh.heat or nil); g.setColor(1, 1, 1, 1); g.draw(ov, 0, 0)
      g.setShader()
      g.pop()
      ov:release()
    end
    local sx, sy, r = w / 2, h / 2, h * 0.2
    if box then sx, sy, r = (box[1] + box[3]) / 2 * w, (box[2] + box[4]) / 2 * h, math.max((box[3] - box[1]) * w, (box[4] - box[2]) * h) * 0.55 end
    return { canvas = cv, info = { title = def.title or tgt.room, region = tgt.region, sx = sx or w / 2, sy = sy or h / 2, r = math.max(h * 0.08, math.min(h * 0.45, r)), from = sp.from } }
  end)
  if oConv then MI.convert = oConv end -- cpwreck5
  Ahead.finished(f) -- cpcanim4
  releaseField(f)
  local ms = (love.timer.getTime() - t0) * 1000
  local key = tgt.who or tgt.room -- cpwreck5: (a view target has no legendary)
  M.stats.ms[key] = ms
  M.stats.ph = M.stats.ph or {}
  local function d(a, b) return (a and b) and (b - a) * 1000 or -1 end
  M.stats.ph[key] = ("load %.0f enter %.0f ticks %.0f draw %.0f"):format(d(t0, tm.load), d(tm.load, tm.enter), d(tm.enter, tm.ticks), d(tm.ticks, t0 + ms / 1000)) .. " " .. tostring(tm.dbg)
  M.stats.maxMs = math.max(M.stats.maxMs, ms)
  if not okAll then M.stats.fails = M.stats.fails + 1; M.stats.err = tostring(res); M.stats.lastWhy = tostring(key) .. ": " .. tostring(res); return nil, tostring(res) end
  M.stats.renders = M.stats.renders + 1
  res.info.ms = ms
  return res.canvas, res.info
end

-- ---- the presentation (a CpIntro shot with a 2D draw: CpCredits' player draws sh.draw2d instead of its 3D pass) -------------
M.INTRO, M.EACH, M.WALL = 1.6, 1.15, 3.8
M.BURST = 0.17
M.BUDGET_MS = 4000 -- cpwreck5: one still over this (a very slow phone) -> the rest of the record falls back to SIGNAL LOST cards
function M.duration() return M.INTRO + #M.TARGETS * M.EACH + M.WALL end

local fonts = {}
local function font(px)
  px = math.max(8, math.floor(px + 0.5))
  local f = fonts[px]
  if not f then f = love.graphics.newFont(px); f:setFilter("linear", "linear"); fonts[px] = f end
  return f
end
local function ramp(t, a, b) if t <= a then return 0 end if t >= b then return 1 end return (t - a) / (b - a) end

-- the state of one play (on the player object: pl.cpcStills)
local function state(pl)
  local st = pl.cpcStills
  if not st then st = { cur = 0, done = {}, info = {}, tiles = 0 }; pl.cpcStills = st end
  return st
end

M.state = state -- cpcanim4 (CpcStillsAhead)

local noiseImg
local function noise()
  if noiseImg then return noiseImg end
  local d = love.image.newImageData(160, 90)
  d:mapPixel(function() local v = love.math.random(); return v, v, v, 1 end)
  noiseImg = love.graphics.newImage(d)
  noiseImg:setFilter("nearest", "nearest")
  noiseImg:setWrap("repeat", "repeat")
  return noiseImg
end
local scanImg
local function scan()
  if scanImg then return scanImg end
  local d = love.image.newImageData(1, 3)
  d:setPixel(0, 0, 0, 0, 0, 0.22); d:setPixel(0, 1, 0, 0, 0, 0.06); d:setPixel(0, 2, 0, 0, 0, 0)
  scanImg = love.graphics.newImage(d)
  scanImg:setFilter("nearest", "nearest")
  scanImg:setWrap("repeat", "repeat")
  return scanImg
end

local function drawStatic(x, y, w, h, a, T)
  local g = love.graphics
  local img = noise()
  local q = g.newQuad(math.floor(T * 977) % 160, math.floor(T * 613) % 90, 160, 90, 160, 90)
  g.setColor(0.75, 0.85, 0.9, a)
  g.draw(img, q, x, y, 0, w / 160, h / 90)
  g.setColor(1, 1, 1, a * 0.25)
  for k = 1, 4 do local yy = y + (love.math.random() * h); g.rectangle("fill", x, yy, w, 1 + love.math.random() * 3) end
  g.setColor(1, 1, 1, 1)
end

local function drawScan(x, y, w, h, a)
  local g = love.graphics
  local img = scan()
  local q = g.newQuad(0, 0, w, h, 1, 3)
  g.setColor(1, 1, 1, a)
  g.draw(img, q, x, y)
  g.setColor(1, 1, 1, 1)
end

-- the surveillance frame round a still: corners, REC, the camera's number, the timestamp, the lock brackets, the card
local function drawHud(i, info, x, y, w, h, u, T, lock)
  local g = love.graphics
  local tgt = M.TARGETS[i]
  local m = h * 0.05
  g.setLineWidth(math.max(1, h / 360))
  g.setColor(0.85, 1, 0.95, 0.8)
  local cl = h * 0.07
  for _, c in ipairs({ { x + m, y + m, 1, 1 }, { x + w - m, y + m, -1, 1 }, { x + m, y + h - m, 1, -1 }, { x + w - m, y + h - m, -1, -1 } }) do
    g.line(c[1], c[2], c[1] + cl * c[3], c[2]); g.line(c[1], c[2], c[1], c[2] + cl * c[4])
  end
  local f1 = font(h * 0.04)
  g.setFont(f1)
  if (T * 2) % 2 < 1.3 then g.setColor(1, 0.15, 0.12, 0.95); g.circle("fill", x + m + h * 0.03, y + m + h * 0.045, h * 0.014) end
  g.setColor(0.9, 1, 0.95, 0.9)
  g.print("REC", x + m + h * 0.055, y + m + h * 0.022)
  g.print(("MANIFEST  DELIVERY  %02d / %02d"):format(i, #M.TARGETS), x + m + h * 0.16, y + m + h * 0.022)
  local secs = 3600 * 4 + i * 1517 + math.floor(u * 40)
  local stamp = ("%02d:%02d:%02d"):format(math.floor(secs / 3600) % 24, math.floor(secs / 60) % 60, secs % 60)
  g.printf(("CAM %s   %s"):format(tgt.lq, stamp), x, y + m + h * 0.022, w - m - h * 0.02, "right")
  -- the lock: brackets close on the legendary, its tag beside them
  if info and info.sx then
    local k = 1 + 0.6 * (1 - lock)
    local r = info.r * k
    local cx, cy = x + info.sx, y + info.sy
    local bl = r * 0.35
    g.setColor(1, 0.35, 0.25, 0.35 + 0.55 * lock)
    for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
      local px, py = cx + r * c[1], cy + r * c[2]
      g.line(px, py, px - bl * c[1], py); g.line(px, py, px, py - bl * c[2])
    end
    if lock > 0.95 then
      local f2 = font(h * 0.034)
      g.setFont(f2)
      local nm = M.NAME[tgt.who] or tgt.who:upper()
      local tag = ("No.%03d %s"):format(M.DEX[tgt.who] or 0, nm)
      local tx = cx + r + h * 0.02
      if tx + f2:getWidth(tag) > x + w - m then tx = cx - r - h * 0.02 - f2:getWidth(tag) end
      local ty = math.max(y + m + h * 0.09, cy - r)
      g.setColor(0, 0, 0, 0.55); g.rectangle("fill", tx - 4, ty - 2, f2:getWidth(tag) + 8, f2:getHeight() + 4)
      g.setColor(1, 0.55, 0.45, 1); g.print(tag, tx, ty)
    end
  end
  -- the place card (the room's REAL title over the region)
  if info then
    local big, small = font(h * 0.062), font(h * 0.036)
    local bx, by = x + m + h * 0.01, y + h - m - h * 0.16
    local tw = math.max(big:getWidth(info.title), small:getWidth(info.region or "")) + h * 0.06
    local a = ramp(u, 0.18, 0.3)
    g.setColor(0, 0, 0, 0.55 * a); g.rectangle("fill", bx - h * 0.02, by - h * 0.012, tw, h * 0.135)
    g.setColor(1, 0.35, 0.25, 0.9 * a); g.rectangle("fill", bx - h * 0.02, by - h * 0.012, h * 0.006, h * 0.135)
    g.setFont(big); g.setColor(1, 1, 1, a); g.print(info.title, bx, by)
    g.setFont(small); g.setColor(0.75, 0.9, 1, 0.9 * a); g.print(info.region or "", bx, by + big:getHeight() * 1.02)
  end
  g.setColor(1, 1, 1, 1)
  g.setLineWidth(1)
end

-- the player's draw for this shot (x, y, w, h = the screen rect; the picture sits inside the same 2.35 letterbox)
function M.draw2d(pl, sh, x, y, w, h)
  local g = love.graphics
  local st = state(pl)
  local lt = pl.lt or 0
  local T = pl.T or lt
  local ASPECT = require("src.colosseum.plus.intro.CpIntro").ASPECT or 2.35
  local ph = math.min(h, math.floor(w / ASPECT))
  local py = y + math.floor((h - ph) / 2)
  g.setColor(0, 0, 0, 1); g.rectangle("fill", x, y, w, h); g.setColor(1, 1, 1, 1)
  local scale = pl.low and 0.5 or 1
  local rw, rh = math.max(64, math.floor(math.min(w, 1600) * scale)), math.max(36, math.floor(math.min(ph, 1600 / ASPECT) * scale))
  local n = #M.TARGETS
  local tEach = lt - M.INTRO
  local i = (tEach >= 0) and math.min(n, math.floor(tEach / M.EACH) + 1) or 0
  if tEach >= n * M.EACH then i = n + 1 end -- the wall
  -- the wall canvas (each still lands in its 4x4 tile when its turn ends)
  if not st.wall then st.wall = g.newCanvas(rw, rh); g.push("all"); g.setCanvas(st.wall); g.clear(0.02, 0.03, 0.04, 1); g.pop() end
  local function toTile(k)
    if st.done[k] or not st.cv then return end
    st.done[k] = true
    local col, row = (k - 1) % 4, math.floor((k - 1) / 4)
    local tw, th = rw / 4, rh / 4
    g.push("all"); g.setCanvas(st.wall)
    g.setColor(1, 1, 1, 1)
    g.draw(st.cv, col * tw + 2, row * th + 2, 0, (tw - 4) / st.cv:getWidth(), (th - 4) / st.cv:getHeight())
    g.pop()
  end
  -- a new still: first frame of its turn shows static only, the next renders the room (the hitch sits in the static)
  if i >= 1 and i <= n and st.cur ~= i then
    if st.cur >= 1 then toTile(st.cur) end
    if st.cv then pcall(st.cv.release, st.cv); st.cv = nil end
    st.cur, st.pending = i, 2
    st.holdT = nil -- cpworld6
  end
  if i == n + 1 and st.cur == n then toTile(n); if st.cv then pcall(st.cv.release, st.cv); st.cv = nil end; st.cur = n + 1 end
  if st.pending and not st.holdT then st.holdT = T end -- cpworld6: the hold's frozen clock (the frame before the room render and the render frame look the same)
  st.rw, st.rh = rw, rh -- cpcanim4
  if st.late4 then -- cpcanim4: a room that came after its turn still gets its tile
    for k = #st.late4, 1, -1 do local q = st.late4[k]
      local tw, th = rw / 4, rh / 4
      g.push("all"); g.setCanvas(st.wall); g.setColor(1, 1, 1, 1)
      g.draw(q.cv, ((q.i - 1) % 4) * tw + 2, math.floor((q.i - 1) / 4) * th + 2, 0, (tw - 4) / q.cv:getWidth(), (th - 4) / q.cv:getHeight())
      g.pop()
      st.done[q.i] = true
      pcall(q.cv.release, q.cv); st.late4[k] = nil
    end
  end
  if st.pending and Ahead.ON then -- cpcanim4: the picture comes from CpcStillsAhead (the clock waits for it); until then the hold's plate
    local q = st.ready4 and st.ready4[i]
    if q then
      st.pending, st.ready4[i], st.shown4[i] = nil, nil, true
      local nf = q.info
      if q.cv and (q.cv:getWidth() ~= rw or q.cv:getHeight() ~= rh) then local kx, ky = rw / q.cv:getWidth(), rh / q.cv:getHeight(); nf.sx, nf.sy, nf.r = nf.sx * kx, nf.sy * ky, nf.r * ky end -- (the window changed)
      st.cv, st.info[i] = q.cv, nf
      pl.dtAvg = nil
    end
  elseif st.pending then -- cpcanim4: (was: if)
    st.pending = st.pending - 1
    if st.pending <= 0 then
      st.pending = nil
      local okR, cv, info
      if st.slow then okR, cv, info = true, nil, "stills: over budget" -- cpwreck5: a device that took > M.BUDGET_MS once shows the rest as SIGNAL LOST
      else okR, cv, info = pcall(M.render, pl.pf, i, rw, rh, pl.low) end
      if okR and cv and info and (info.ms or 0) > M.BUDGET_MS then st.slow = true end -- cpwreck5
      if okR and cv then st.cv, st.info[i] = cv, info else st.info[i] = { title = "SIGNAL LOST", region = M.TARGETS[i].region, failed = true }; M.stats.lastWhy = tostring(info or cv) end
      pl.dtAvg = nil -- (the load's long frame does not count against the phone's render scale)
    end
  end
  if i == 0 then -- the intro card over static
    local u = lt / M.INTRO
    drawStatic(x, py, w, ph, 0.35 * (1 - ramp(u, 0.6, 1)) + 0.12, T)
    local big, small = font(ph * 0.085), font(ph * 0.04)
    local a = ramp(u, 0.1, 0.3) * (1 - ramp(u, 0.85, 1))
    g.setColor(0, 0, 0, 0.5 * a); g.rectangle("fill", x + w * 0.2, py + ph * 0.38, w * 0.6, ph * 0.24)
    g.setFont(big); g.setColor(1, 1, 1, a); g.printf("DELIVERY RECORD", x, py + ph * 0.4, w, "center")
    g.setFont(small); g.setColor(0.75, 0.9, 1, a); g.printf("WHERE THE SIXTEEN WERE SENT - AND WHERE THEY WAIT", x, py + ph * 0.4 + big:getHeight() * 1.1, w, "center")
    drawScan(x, py, w, ph, 1)
    g.setColor(1, 1, 1, 1)
    return
  end
  if i <= n then
    local u = (tEach - (i - 1) * M.EACH) / M.EACH
    local info = st.info[i]
    if st.cv and info then
      -- the still: a slow push toward the legendary, surveillance tint
      local z = 1 + 0.07 * u
      local cx, cy = info.sx / rw, info.sy / rh
      local sw, shh = w * z, ph * z
      local ox = x - (sw - w) * cx
      local oy = py - (shh - ph) * cy
      g.setScissor(x, py, w, ph)
      g.setColor(0.86, 0.96, 1.0, 1)
      g.draw(st.cv, ox, oy, 0, sw / rw, shh / rh)
      g.setColor(0.1, 0.25, 0.3, 0.12); g.rectangle("fill", x, py, w, ph)
      drawScan(x, py, w, ph, 1)
      drawStatic(x, py, w, ph, 0.06, T)
      local sInfo = { title = info.title, region = info.region, sx = ox - x + info.sx * sw / rw, sy = oy - py + info.sy * shh / rh, r = info.r * shh / rh }
      drawHud(i, sInfo, x, py, w, ph, u, T, ramp(u, 0.2, 0.42))
      g.setScissor()
    elseif st.holdT and not (info and info.failed) and M.HOLD6 ~= false then
      -- cpworld6 (CpcStills hitch, 0.5-1.8 s room renders): a DESIGNED HOLD instead of frozen moving static - a still frame of
      -- static on a frozen clock with an "ACQUIRING SIGNAL" plate, drawn identically the frame before the render and the render
      -- frame, so the long frame reads as the feed buffering, not a stutter (the player's dt clamp keeps the clock whole)
      local hT = st.holdT
      drawStatic(x, py, w, ph, 0.42, hT)
      drawScan(x, py, w, ph, 1)
      local f1, f2 = font(ph * 0.05), font(ph * 0.03)
      g.setColor(0, 0, 0, 0.62); g.rectangle("fill", x + w * 0.3, py + ph * 0.42, w * 0.4, ph * 0.16)
      g.setFont(f1); g.setColor(1, 0.62, 0.5, 1); g.printf("ACQUIRING SIGNAL", x, py + ph * 0.44, w, "center")
      g.setFont(f2); g.setColor(0.75, 0.9, 1, 1); g.printf(("FEED %02d / %02d  -  %s"):format(i, n, M.TARGETS[i] and M.TARGETS[i].region or ""), x, py + ph * 0.44 + f1:getHeight() * 1.1, w, "center")
      local pg = Ahead.ON and Ahead.progress(st, i) -- cpcanim4: how far the room is
      if pg then g.setColor(1, 1, 1, 0.16); g.rectangle("fill", x + w * 0.36, py + ph * 0.565, w * 0.28, ph * 0.006); g.setColor(1, 0.62, 0.5, 0.9); g.rectangle("fill", x + w * 0.36, py + ph * 0.565, w * 0.28 * pg, ph * 0.006) end
      g.setColor(1, 1, 1, 1)
    else
      drawStatic(x, py, w, ph, 0.5, T)
      drawHud(i, info and info.failed and info or nil, x, py, w, ph, u, T, 0)
    end
    if st.cv and st.holdT then st.holdT = nil end -- cpworld6
    local burst = 1 - ramp(u * M.EACH, 0, M.BURST)
    if burst > 0 then drawStatic(x, py, w, ph, burst, st.holdT or T) end -- cpworld6: (frozen during the hold)
    return
  end
  -- the wall: the sixteen, then the AERIE II's last fix over the ice road
  local u = (tEach - n * M.EACH) / M.WALL
  local z = 1.0 + 0.03 * u
  g.setColor(0.86, 0.96, 1.0, 1)
  g.draw(st.wall, x - w * (z - 1) / 2, py - ph * (z - 1) / 2, 0, w * z / rw, ph * z / rh)
  local tf = font(ph * 0.026)
  g.setFont(tf)
  for k = 1, n do
    local col, row = (k - 1) % 4, math.floor((k - 1) / 4)
    local tx, ty = x + col * w / 4 + 6, py + row * ph / 4 + ph / 4 - tf:getHeight() - 6
    local nm = M.NAME[M.TARGETS[k].who] or M.TARGETS[k].who:upper()
    local on = ramp(u, 0.02 * k, 0.02 * k + 0.08)
    g.setColor(0, 0, 0, 0.6 * on); g.rectangle("fill", tx - 3, ty - 1, tf:getWidth(nm) + 6, tf:getHeight() + 2)
    g.setColor(1, 0.55, 0.45, on); g.print(nm, tx, ty)
  end
  drawScan(x, py, w, ph, 1)
  local a = ramp(u, 0.45, 0.6) * (1 - ramp(u, 0.94, 1))
  local c = M.content()
  local ship = c and c.rooms and c.rooms[M.SHIP_ROOM] and c.rooms[M.SHIP_ROOM].title or "THE FROSTLINE ROAD"
  local big, small = font(ph * 0.07), font(ph * 0.038)
  g.setColor(0, 0, 0, 0.72 * a); g.rectangle("fill", x, py + ph * 0.36, w, ph * 0.28)
  g.setFont(big); g.setColor(1, 1, 1, a); g.printf("SIGNAL: THE AERIE II", x, py + ph * 0.39, w, "center")
  g.setFont(small); g.setColor(1, 0.6, 0.5, a); g.printf("LAST FIX - HOLDING LOW OVER " .. ship:upper() .. " - BOARDING TETHER DETECTED", x, py + ph * 0.39 + big:getHeight() * 1.1, w, "center")
  drawStatic(x, py, w, ph, 0.05 + 0.5 * ramp(u, 0.93, 1), T)
  g.setColor(1, 1, 1, 1)
end

function M.release(pl)
  local st = pl and pl.cpcStills
  if not st then return end
  pcall(Ahead.release, st) -- cpcanim4
  for _, k in ipairs({ "cv", "wall" }) do if st[k] then pcall(st[k].release, st[k]); st[k] = nil end end
  pl.cpcStills = nil
end

-- the shot (CpcShots lists it after THE MANIFEST). run keeps a camera / sky / light so the 3D player is valid between draws.
function M.shot()
  local d = M.duration()
  return { id = "stills", name = "THE DELIVERY RECORD", dur = d, run = function(S, lt)
    S.cam = { eye = { 0, 10, 100 }, at = { 0, 10, 0 }, fov = 40 }
    S.sky = { zenith = { 0, 0, 0 }, horizon = { 0, 0, 0 }, sunCol = { 0, 0, 0 }, cloudY = 1e6, cirrus = 0, sunDir = { 0.3, -0.8, 0.4 } }
    S.env = { sunDir = { 0.3, -0.8, 0.4 }, sunCol = { 0, 0, 0 }, ambTop = { 0, 0, 0 }, ambBot = { 0, 0, 0 }, fogCol = { 0, 0, 0 }, fogDen = 0 }
    S.grade = { bloom = 0 }
    S.actors = {}
    local u = lt / d
    S.card = (u < M.INTRO / d) and { lines = { "DELIVERY RECORD" }, a = 0, low = true, small = true } or nil -- (drawn by draw2d; the card names the shot for tests / logs)
  end, draw2d = function(pl, sh, x, y, w, h) return M.draw2d(pl, sh, x, y, w, h) end }
end

return M
