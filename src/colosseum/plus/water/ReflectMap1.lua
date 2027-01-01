-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- water2 (2026-12-31; user: "add reflections to the water too if possible for the skybox and the player, make it distorted though like real
-- water would be"): THE NEAR FIGURES IN THE WATER. Wes, what he rides, who follows, near POKeMON, people, rocks and boats are drawn once more,
-- turned over at the water's height and cut off there, into a small picture (half the screen's width) before the scene (not on LOW);
-- water/SeaGlsl1 looks it up at the same place on the screen, bent by its waves. Only the few nearest, only with water by Wes: anywhere else
-- it costs nothing. (The sky's part needs no picture: SeaGlsl1.skyAt.)
local M = {}
M.OFF = false
M.REACH, M.N, M.N_LOW = 200, 4, 3
M.stats = { draws = 0, actors = 0 }
local cv, dep, on, level
local min, max, floor, sqrt = math.min, math.max, math.floor, math.sqrt

-- the water's height by (x, z) and whether there is water within `pad` u, or nil
function M.levelAt(f, x, z, pad)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f then
    if not (st.isSegment and st.seg and st.seg.water) or st.seg.seabed then return nil end
    local RR = require("src.colosseum.plus.road.RoadRiver")
    local function at(a, b)
      local lx, lz = st.frame:toLocal(a, b)
      local c, y = RR.waterAt(st.seg.water, lx, lz)
      if (c == "deep" or c == "shallow") and y then return y + (st.seg.sea and st.seg.sea.level == y and 0 or 0.4) end
    end
    local y = at(x, z)
    for i = 0, y and -1 or 7 do local a = i * math.pi / 4; y = at(x + math.sin(a) * pad, z + math.cos(a) * pad); if y then break end end
    return y
  end
  local HO, HS = package.loaded["src.colosseum.plus.hm.HmObstacles"], package.loaded["src.colosseum.plus.hm.HmSurf"]
  if not (HO and HO.state and HO.state.f == f and HS) then return nil end
  local list = HS.waterDefs and HS.waterDefs(HO.state) or HO.state.list
  local o = HS.inWater(list, x, z)
  for i = 0, o and -1 or 7 do local a = i * math.pi / 4; o = HS.inWater(list, x + math.sin(a) * pad, z + math.cos(a) * pad); if o then break end end
  if not o then return nil end
  local oc = f.rec and f.rec.plusRoom and f.rec.plusRoom.ocean
  local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]
  if oc and oc.lake then return require("src.colosseum.plus.ocean.OceanLook").lakeY(oc, OF and OF.state and OF.state.f == f and OF.state.tideLevel or nil) end
  local def = f.rec and f.rec.plusRoom and f.rec.plusRoom.ground
  if def and def.polish and def.polish.sea then return 0.3 end
  return (o.y or 0) + 0.86
end

-- pure: the frame's matrix with its near plane laid into the water (y = L): what is under the water is cut off, the depth order stays
function M.cut(vp, L)
  local a = 0.25
  return { vp[1], vp[2], vp[3], vp[4], vp[5], vp[6], vp[7], vp[8],
    0 - vp[13], -a - vp[14], 0 - vp[15], a * L - vp[16], vp[13], vp[14], vp[15], vp[16] }
end
function M.mirror(L) return { 1, 0, 0, 0, 0, -1, 0, 2 * L, 0, 0, 1, 0, 0, 0, 0, 1 } end

M.more = {} -- functions (f) -> a list of further actors (ocean/OceanLife1's things adrift)
local pick = {}
local mem = setmetatable({}, { __mode = "k" }) -- [actor] = { t, ok }: does its mirror image fall on water?
local OL
local function shows(f, a, ex, ey, ez, now)
  OL = OL or require("src.colosseum.plus.ocean.OceanLife1")
  if not OL.seen(f.viewProj, a.x, 2 * level - (a.y or level) - 8, a.z, 24) then return false end
  local m = mem[a]
  if m and now - m[1] < 0.25 and now >= m[1] then return m[2] end
  if not m then m = {}; mem[a] = m end
  -- the eye sees a body's middle, 9 u over the water, mirrored where its ray meets the water: between the body and the eye
  local h = max(1, (a.y or level) + 9 - level)
  local k = h / (h + max(1, ey - level))
  m[1] = now
  m[2] = M.levelAt(f, a.x + (ex - a.x) * k, a.z + (ez - a.z) * k, 10) ~= nil
  return m[2]
end
-- waterspeed: one figure turned over (spire/GlassLook.drawMirrored's sums, into tables that stay); a thing adrift by its far version
-- (a.farM, ocean/DriftBatch1): the picture is half as fine as the screen and the waves break it up
local S1, S2, S3, OPT = {}, {}, {}, { flipY = -1, texMatrix = true, noSort = true, noCull = true }
-- people and POKeMON of four materials and more: laid into one (ocean/GullOne1; at most one model a frame is made ready)
M.ONE = true
local madeAt
local function draw1(a, vp, view, R, f)
  local m = a.farM or a.m
  local mesh = m.mesh
  if mesh.skin and a.clip ~= nil then mesh:setPose(a.clip, a.frame or 0) end
  if M.ONE and mesh.skin and #mesh.parts >= 4 and m.rec and m.rec.file and f.cache then
    local one = m.mirrorOne
    if one == nil or (one and one.of ~= mesh) then
      if madeAt ~= M.stats.draws then
        madeAt = M.stats.draws
        one = require("src.colosseum.plus.ocean.GullOne1").make(f, m, true) or false
        if one then one.of = mesh; M.stats.ones = (M.stats.ones or 0) + 1 end
        m.mirrorOne = one
      else one = false end
    end
    if one then mesh = one end
  end
  local mul = require("src.colosseum.field.FieldActor")._mul4into
  local w = mul(S1, R, a:world())
  OPT.view, OPT.lights = mul(S2, view, w), m.rec and m.rec.lights
  return mesh:draw(mul(S3, vp, w), OPT)
end
local function lowNow() return require("src.colosseum.plus.water.WakeMap1").isLow() end
function M.prepare(f)
  -- (every second frame: the waves bend it anyway)
  if M.OFF then on = nil; return end
  local okL, low = pcall(lowNow)
  low = okL and low or false
  if low and not M.LOW_TOO then on = nil; return end -- (LOW: the sky only; drawing the figures twice cost it 5 - 10 % of its frame)
  M.odd = not M.odd
  if M.odd and on and M.f == f and M.rec == f.rec and not M.OFF then M.stats.kept = (M.stats.kept or 0) + 1; return end
  on = nil
  if M.OFF or not (f and f.player and f.viewProj and f.viewMat and f.canvas and love and love.graphics) then return end
  if require("src.colosseum.plus.water.SeaGlsl1").OFF then return end
  local HU = package.loaded["src.colosseum.plus.hm.HmUnderwater"]
  if HU and HU.isUnder and HU.isUnder(f) then return end
  local p, now = f.player, love.timer.getTime()
  if M.f ~= f or M.rec ~= f.rec then M.f, M.rec, M.t, level = f, f.rec, nil, nil; return end -- (the first frame of a room: the matrix is still the last room's)
  if not M.t or now - M.t > 0.3 or now < M.t then M.t = now; level = M.levelAt(f, p.x, p.z, 46) end
  local oc = f.rec and f.rec.plusRoom and f.rec.plusRoom.ocean
  if level and oc and oc.lake then local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]; level = require("src.colosseum.plus.ocean.OceanLook").lakeY(oc, OF and OF.state and OF.state.f == f and OF.state.tideLevel or nil) end
  if not level then return end
  local ex, ey, ez = require("src.colosseum.plus.water.SeaGlsl1").eyeOf(f)
  if not ey or ey < level + 2 then return end
  -- the nearest that stand by or in the water
  local n = 0
  local function add(a, w)
    if not (a and a.x and a.m and a.m.mesh) or a.hidden or (a.plus and a.plus.noReflect) then return end
    local y = a.y or 0
    if y < level - 40 or y > level + 46 then return end
    local rc = a.m.rec -- (not the water's own plates, nor a whole cliff)
    if rc and rc.bmin and rc.bmax and (rc.bmax[2] - rc.bmin[2] < 1.2 or max(rc.bmax[1] - rc.bmin[1], rc.bmax[3] - rc.bmin[3]) > 260) then return end
    local d = (a.x - p.x) ^ 2 + (a.z - p.z) ^ 2
    if d > M.REACH * M.REACH or not shows(f, a, ex, ey, ez, now) then return end
    n = n + 1
    local q = pick[n]; if not q then q = {}; pick[n] = q end
    q.a, q.d = a, d * (w or 1)
  end
  if not f.playerHidden then add(p, 0) end
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  local ride = HS and HS.state and HS.state.f == f and HS.state.ride2
  local ra = ride and ride.a
  for _, a in ipairs(f.npcs or {}) do add(a, a == ra and 0 or 1) end
  for _, fn in pairs(M.more) do local ok, l = pcall(fn, f); if ok then for _, a in ipairs(l or {}) do add(a, 1.5) end end end
  if n == 0 then return end
  for i = n + 1, #pick do pick[i] = nil end
  table.sort(pick, function(a, b) return a.d < b.d end)
  local g = love.graphics
  local cw, ch = f.canvas:getDimensions()
  local k = low and 0.25 or 0.5
  local w, h = max(16, floor(cw * k)), max(16, floor(ch * k))
  if not cv or cv:getWidth() ~= w or cv:getHeight() ~= h then
    if cv then pcall(cv.release, cv); pcall(dep.release, dep) end
    cv = g.newCanvas(w, h, { dpiscale = 1 }); cv:setFilter("linear", "linear"); cv:setWrap("clamp", "clamp")
    dep = g.newCanvas(w, h, { dpiscale = 1, format = "depth24" })
  end
  local vp, R = M.cut(f.viewProj, level), M.mirror(level)
  local d0 = g.getStackDepth()
  g.push("all")
  local drawn = 0
  local ok, e = pcall(function()
    g.reset(); g.setCanvas({ cv, depthstencil = dep }); g.clear(0, 0, 0, 0, true, 1)
    for i = 1, min(n, low and M.N_LOW or M.N) do
      local okA, eA = pcall(draw1, pick[i].a, vp, f.viewMat, R, f)
      if okA then drawn = drawn + 1 else M.stats.err = tostring(eA) end
    end
  end)
  while g.getStackDepth() > d0 do g.pop() end
  if not ok then M.stats.err = tostring(e); M.fails = (M.fails or 0) + 1; if M.fails > 5 then M.OFF = true end; return end
  M.stats.actors, M.stats.draws = drawn, M.stats.draws + 1
  on = drawn > 0
end
-- pure: the hour's light against the day's (they are drawn before the scene's lamps and night light are set: a sail was brighter in the water
-- than over it at night); a little darker than the thing itself at any hour
function M.lightK(u)
  if not (u and u.amb and u.amb[1]) then return 0.92 end
  local function lum(c) return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 end
  return max(0.2, min(0.92, 0.92 * (lum(u.amb) - 0.15 + 0.6 * lum(u.sunCol)) / 0.80))
end
function M.send(sh, u)
  if not sh:hasUniform("mirK") then return end
  if on and cv and not M.OFF then sh:send("mirK", M.lightK(u)); if sh:hasUniform("mirTex") then sh:send("mirTex", cv) end
  else sh:send("mirK", 0) end
end

return M
