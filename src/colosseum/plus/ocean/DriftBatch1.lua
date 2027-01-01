-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- waterspeed (2026-12-31; user: "squeeze out as much performance while keeping it looking the same"): WHAT STANDS AND DRIFTS IN THE WATER, FAR
-- OFF, IN ONE DRAW. Every boat, rock, log, float and reed of ocean/OceanLife1 cost two draws and 2,500 - 8,000 triangles wherever it was. The
-- library holds a far version of each (data/models/lib_*_far_ws1.glb: a sixth of the triangles, the pictures' colours in the vertices, so all
-- share ONE material). Up to 16 neighbours lie in one mesh; each hangs on a bone of its own, so the game's own skinned shader moves it on the
-- swell and lights it as before; the mesh's index holds only those in the picture. Near the eye the whole model is drawn as ever.
--   M.enter(S, f, content)   after the room's things are known (S.items)
--   M.far(e, d, low) -> true: this thing goes with the batch this frame
--   M.add(e, y, facing)      it is in the picture: where it is now
--   M.draw(vp, view)         -> draws
-- Without skinning on the GPU, without far models: M.enter leaves everything to the single draws.
local M = {}
M.OFF = false
M.WAY, M.WAY_LOW, M.HYST = 420, 320, 0.06 -- u from the eye for a thing at scale 1: nearer = the whole model
M.CAP, M.MAXV, M.SPREAD, M.KEEP = 16, 60000, 2600, 40
M.KIND = "ground"
M.stats = { groups = 0, draws = 0, things = 0, fills = 0, err = nil }
local cos, sin, rad = math.cos, math.sin, math.rad
local S0

-- not in the batch: its red and white rings do not survive in the vertices (looked at side by side)
M.WHOLE = { lib_beacon_oc1 = true }
local function farId(e)
  local pc = e.a and e.a.m and e.a.m.piece
  local id = pc and pc.def and pc.def.model
  if type(id) ~= "string" then return nil end
  id = id:gsub("^plus:", "")
  if M.WHOLE[id] then return nil end
  return (id:gsub("_oc1$", "")) .. "_far_ws1"
end

local function release(G)
  if G.obj then pcall(G.obj.mesh.release, G.obj.mesh); pcall(G.obj.skin.skinMesh.release, G.obj.skin.skinMesh) end
  G.obj = nil
end
function M.leave()
  if S0 and S0.batch then for _, G in ipairs(S0.batch) do release(G) end; S0.batch = nil end
  S0 = nil
end

-- pure: neighbours together: items with .x .z .fv (points of the far version) -> lists of at most CAP things / MAXV points
function M.groups(items)
  local out, used = {}, {}
  for i, a in ipairs(items) do if not used[i] then
    local g, v = { a }, a.fv
    used[i] = true
    local l = {}
    for k = i + 1, #items do if not used[k] then local b = items[k]; local d = (b.x - a.x) ^ 2 + (b.z - a.z) ^ 2; if d < M.SPREAD ^ 2 then l[#l + 1] = { k, d } end end end
    table.sort(l, function(p, q) if p[2] ~= q[2] then return p[2] < q[2] end return p[1] < q[1] end)
    for _, q in ipairs(l) do local b = items[q[1]]; if #g < M.CAP and v + b.fv <= M.MAXV then g[#g + 1] = b; v = v + b.fv; used[q[1]] = true end end
    out[#out + 1] = g
  end end
  return out
end

function M.enter(S, f, content)
  M.leave()
  M.stats.groups, M.stats.err = 0, nil
  if M.OFF or not (S and S.items and #S.items > 0) then return end
  local MI = require("src.colosseum.plus.PlusModelImport")
  local CS = require("src.colosseum.render.CmdlSkin")
  if CS.forceCpu or not CS.shaderFor(M.CAP) then return end
  content = content or require("src.colosseum.plus.assets.Pieces").content
  local Cmdl = require("src.colosseum.CmdlFormat")
  local kinds, list = {}, {}
  for _, e in ipairs(S.items) do
    local id = farId(e)
    if id then
      local K = kinds[id]
      if K == nil then
        K = false
        if content and content.models and content.models[id] then
          local m, why = MI.fieldModel(f, id, content)
          local conv = MI.state.converted[id]
          local info = m and m.mesh and conv and Cmdl.parse(conv.cmdl)
          if info and #m.mesh.parts == 1 and not m.mesh.parts[1].image and (info.stride or 28) == 28 then K = { m = m, bytes = conv.cmdl, info = info }
          else M.stats.err = id .. ": " .. tostring(why or "not one plain material") end
        end
        kinds[id] = K
      end
      if K then e.K, e.fv, e.a.farM = K, K.info.vertexCount, K.m; list[#list + 1] = e end
    end
  end
  if #list == 0 then return end
  S.batch = M.groups(list); S0 = S
  for _, G in ipairs(S.batch) do for b, e in ipairs(G) do e.G, e.bone = G, b - 1 end; G.set, G.n = {}, 0 end
  M.stats.groups = #S.batch
end

-- the group's mesh, made when one of its things is first seen
local function build(G)
  local ffi = require("ffi")
  local CM, CS = require("src.colosseum.render.CmdlMesh"), require("src.colosseum.render.CmdlSkin")
  local nv, ni = 0, 0
  for _, e in ipairs(G) do nv, ni = nv + e.fv, ni + e.K.info.indexCount end
  local vd, sd, id = love.data.newByteData(nv * 28), love.data.newByteData(nv * 8), love.data.newByteData(ni * 2)
  local vp, sp, ip = ffi.cast("uint8_t*", vd:getFFIPointer()), ffi.cast("uint8_t*", sd:getFFIPointer()), ffi.cast("uint16_t*", id:getFFIPointer())
  local v0, i0 = 0, 0
  for _, e in ipairs(G) do
    local I, src = e.K.info, ffi.cast("const uint8_t*", e.K.bytes)
    ffi.copy(vp + v0 * 28, src + I.vertexOffset, I.vertexCount * 28)
    for v = v0, v0 + I.vertexCount - 1 do local o = v * 8; sp[o] = e.bone; sp[o + 4] = 255 end
    if I.indexSize == 2 then local s = ffi.cast("const uint16_t*", src + I.indexOffset); for k = 0, I.indexCount - 1 do ip[i0 + k] = s[k] + v0 end
    else local s = ffi.cast("const uint32_t*", src + I.indexOffset); for k = 0, I.indexCount - 1 do ip[i0 + k] = s[k] + v0 end end
    e.i0, e.ic = i0, I.indexCount
    v0, i0 = v0 + I.vertexCount, i0 + I.indexCount
  end
  local g = love.graphics
  local mesh, smesh = g.newMesh(CM.FORMAT, nv, "triangles", "static"), g.newMesh(CS.FORMAT, nv, "triangles", "static")
  mesh:setVertices(vd); smesh:setVertices(sd)
  mesh:attachAttribute("VertexJoints", smesh); mesh:attachAttribute("VertexWeights", smesh)
  local part = {}; for k, v in pairs(G[1].K.m.mesh.parts[1]) do part[k] = v end
  part.first, part.count = 1, 0
  G.lit = part.diffuseLit or false
  part.ngKind = M.KIND -- (without a picture the renderer took them for polished stone: grey and shiny in the sun)
  local bones = love.data.newByteData(CS.bucketFor(M.CAP) * 48)
  local skin = setmetatable({ np = M.CAP, joints = M.CAP, n = nv, mode = "gpu", gpuShader = CS.shaderFor(M.CAP), skinMesh = smesh, boneData = bones, bonePtr = ffi.cast("float*", bones:getFFIPointer()), poseMs = 0 }, CS)
  G.obj = setmetatable({ info = G[1].K.info, parts = { part }, mesh = mesh, skin = skin, vertices = nv, triangles = ni / 3 }, CM)
  G.part, G.idx, G.ip, G.out = part, id, ip, love.data.newByteData(ni * 2)
  G.op = ffi.cast("uint16_t*", G.out:getFFIPointer())
end

function M.far(e, d2, low)
  if not e.G or M.OFF then return false end
  local w = (low and M.WAY_LOW or M.WAY) * math.min(1.2, e.d.scale or 1)
  if e.isFar then w = w * (1 - M.HYST) end
  e.isFar = d2 > w * w
  return e.isFar
end

-- people keep much of their light at night so that they can be made out; a white bird high over the dark sea shone. `d` = its share at full night
local BL = { amb = { 0, 0, 0 }, inf = {} }
function M.birdLight(a, base, d)
  local l = M.lightOf(a, base)
  local NL = package.loaded["src.colosseum.plus.lights.NightLights"]
  local k = l ~= base and l and l.inf and NL and NL.cur and NL.cur.k or 0
  if k <= 0 then return l end
  local m = 1 - (1 - d) * math.min(1, k)
  local am = l.amb or { 0.3, 0.3, 0.3 }
  for i = 1, 3 do BL.amb[i] = am[i] * m end
  for i = #BL.inf, #l.inf + 1, -1 do BL.inf[i] = nil end
  for i, q in ipairs(l.inf) do local o = BL.inf[i] or {}; BL.inf[i] = o; o[1], o[2], o[3], o[4], o[5], o[6], o.spec = q[1], q[2], q[3], q[4] * m, q[5] * m, q[6] * m, q.spec end
  return BL
end

local tick = 0
function M.begin() tick = tick + 1 end
function M.add(e, y, facing)
  local G = e.G
  if not G.obj then
    local ok, err = pcall(build, G)
    if not ok then M.stats.err = tostring(err); for _, q in ipairs(G) do q.G = nil end; return false end
  end
  if G.tick ~= tick then G.tick = tick end
  if not e.inSet then G.new = true end
  e.last = tick
  local p, o = G.obj.skin.bonePtr, e.bone * 12
  local k = e.d.scale or 1
  local r = rad(facing)
  local c, s = cos(r) * k, sin(r) * k
  p[o], p[o + 1], p[o + 2], p[o + 3] = c, 0, s, e.x
  p[o + 4], p[o + 5], p[o + 6], p[o + 7] = 0, k, 0, y
  p[o + 8], p[o + 9], p[o + 10], p[o + 11] = -s, 0, c, e.z
  return true
end

local OPT = { flipY = -1, texMatrix = true, noSort = true }
-- the light an actor drawn by itself would get now (lights/NightLights hangs it on FieldActor.draw, which these draws go past): by night
-- the dark set, by day `base`
function M.lightOf(a, base)
  local NL = package.loaded["src.colosseum.plus.lights.NightLights"]
  local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local cur = NL and NL.cur
  if cur and Gx and Gx.frame and Gx.frame.owner == cur.f then return NL.actorLights(a, base) or base end
  return base
end
function M.draw(S, vp, view)
  local n, things = 0, 0
  for _, G in ipairs(S.batch or {}) do
    if G.obj and G.tick == tick then
      -- the index: again only when a thing comes into the picture, or one has been out of it for a while
      if not G.new then for _, e in ipairs(G) do if e.inSet and (tick - (e.last or 0) > M.KEEP or not e.isFar) then G.new = true end end end
      if G.new then
        local ffi = require("ffi")
        local k = 0
        for _, e in ipairs(G) do
          e.inSet = e.last == tick
          if e.inSet then ffi.copy(G.op + k, G.ip + e.i0, e.ic * 2); k = k + e.ic end
        end
        G.new, G.n, G.part.count = false, k, k
        G.obj.mesh:setVertexMap(love.data.newDataView(G.out, 0, k * 2), "uint16")
        M.stats.fills = M.stats.fills + 1
      end
      if G.n > 0 then OPT.view = view; OPT.lights = M.lightOf(G[1].a, nil); G.part.diffuseLit = OPT.lights ~= nil or G.lit; G.obj:draw(vp, OPT); n = n + 1; things = things + G.n end
    end
  end
  M.stats.draws, M.stats.things = n, things / 3
  return n
end

return M
