-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX ROUND 12: THE POKeMON MODELS' OWN PARTICLES (user bug 2026-12-17: "MOLTRES is missing its HEAD FLAMES").
-- The .pkx's GPT1 bank and its clips' particle tracks (battle/fx/Ptcl12Import, FROM CODE there) run on Ps35 for
-- every model that has them, wherever the model is shown: the battle (BattleApp's battlers - story, Battle Mode,
-- COLOSSEUM+, link), the summary / PC / trade pictures (FieldSummary17.render) and the field (COLOSSEUM+'s
-- legendaries in rooms: plus/legends/LegendField, "-- fx r12" line -> M.attachField).
--
-- FROM CODE (start.dol): a key of a clip's particle track starts its generator when the clip's frame reaches the
-- key (again on every loop: the FObj restarts with the AObj), on the key's joint (the model's depth-first joint
-- index); the generator then follows that joint's world POSITION every frame (the handler's follow mode 1,
-- 0x801183EC: no turn, scale 1 - the generator's own axes stay the WORLD's); generators live their own life
-- (descriptor +0x04; a clip change does not end them, 0x800E3BC0 only on the model's end); a hidden model hides
-- its generators (0x800E4014 -> 0x80118C20). Particles leave the generator in world space (Ps35).
-- The world's axes: the battle's are the game's turned by CamAxes3 (game +x -> port +z, game +z -> port -x): the
-- particles run in the game's axes and are turned for the draw; the summary's are the viewer's world (the model
-- turned by its root rotation); the field's are the room's.
-- Drawn inside the 3D pass (battle / field: queued at the model's draw, drawn before Gfx.finish; summary: into the
-- picture's canvas over a depth-only pass of the model), each quad at its own depth and tested against the scene's
-- (the GX draw compares Z: CHARIZARD's tail flame hides behind its body).
-- RECONSTRUCTED: the per-quad depth (one depth per particle quad, as front/ShadowAura3); the summary picture's alpha
-- after the particles (ShadowAura3's straight-alpha pass; a Shadow member's picture is already straight - its
-- flames then add no coverage); time: the battle's update dt, elsewhere the real time; the handler's follow modes
-- other than 1 (turn / scale) are not used by the POKeMON models and not ported.

local Ps = require("src.colosseum.Ps35")
local Imp = require("src.colosseum.battle.fx.Ptcl12Import")

local M = {}
M.OFF = false
M.TICK = 60
M.MAX_STEPS = 8
M.stats = { systems = 0, gens = 0, fired = 0, drawn = 0, steps = 0, summary = 0, field = 0, battle = 0, ms = 0 }
local states = setmetatable({}, { __mode = "k" })
M.states = states

function M.doc(f) return Imp.load(f) end

local function bankOf(f, file)
  f._ptcl12banks = f._ptcl12banks or {}
  local b = f._ptcl12banks[file]
  if b == nil then
    local ok, s = pcall(f.cache.read, f.cache, file)
    b = ok and type(s) == "string" and Ps.parseBank(s, 0) or false
    if b then b.bytes = s end
    f._ptcl12banks[file] = b
  end
  return b or nil
end
M.bankOf = bankOf

local function groupsOf(ent)
  if ent._groups then return ent._groups end
  local out = {}
  for gi, g in ipairs(ent.groups or {}) do
    local fr = {}
    for ii = 1, #(g.images or {}) do fr[ii] = ent.bank .. "#" .. gi .. "#" .. ii end
    out[gi] = { frames = fr, w = g.w, h = g.h }
  end
  ent._groups = out
  return out
end

function M.image(f, key)
  f._ptcl12img = f._ptcl12img or {}
  local img = f._ptcl12img[key]
  if img ~= nil then return img or nil end
  img = false
  local file, gi, ii = key:match("^(.-)#(%d+)#(%d+)$")
  local D = M.doc(f)
  local ent
  if D and file then for _, e in pairs(D.models or {}) do if e.bank == file then ent = e; break end end end
  local g = ent and ent.groups and ent.groups[tonumber(gi)]
  local bank = g and bankOf(f, file)
  local off = g and g.images and g.images[tonumber(ii)]
  if bank and bank.bytes and off then
    local ok, rgba = pcall(require("src.colosseum.GxTexture").decode, bank.bytes, off, g.w, g.h, g.fmt)
    if ok and type(rgba) == "string" and #rgba >= g.w * g.h * 4 then
      local okI, data = pcall(love.image.newImageData, g.w, g.h, "rgba8", rgba:sub(1, g.w * g.h * 4))
      if okI then img = love.graphics.newImage(data); img:setFilter("linear", "linear") end
    end
  end
  f._ptcl12img[key] = img
  return img or nil
end

-- the model's archive (battle / field actors: a.archive or the model record's; summary: st.archive)
local function archiveOf(a)
  if not a then return nil end
  return a.archive or (a.m and a.m.rec and a.m.rec.archive) or (a.rec and a.rec.archive)
end
M.archiveOf = archiveOf

-- pure: the keys of a clip's tracks crossed when the frame goes from `from` (nil = the clip just started) to `to`
-- (clip length len; to < from = it looped). Returns { { j, gen } }.
function M.crossed(tracks, from, to, len)
  local out = {}
  if type(tracks) ~= "table" then return out end
  local function hit(t)
    if from == nil then return t <= to end
    if to >= from then return t > from and t <= to end
    return t > from and t < (len or math.huge) or t <= to
  end
  for _, tr in ipairs(tracks) do
    for _, k in ipairs(tr.keys or {}) do if hit(k.t) then out[#out + 1] = { j = tr.j, gen = k.gen } end end
  end
  return out
end

-- pure: the game's battle axes <-> the port's (CamAxes3: game +x -> port +z, game +z -> port -x)
function M.toGame(x, y, z) return z, y, -x end
function M.toPort(x, y, z) return -z, y, x end

-- the state of one shown model (nil when its model has no particles)
function M.stateFor(f, a, archive)
  if M.OFF or not (f and a) then return nil end
  local st = states[a]
  if st ~= nil then return st or nil end
  local D = M.doc(f)
  archive = archive or archiveOf(a)
  local ent = D and D.models and archive and D.models[archive]
  local bank = ent and bankOf(f, ent.bank)
  if not bank then states[a] = false; return nil end
  st = { ent = ent, sys = Ps.new(bank), groups = groupsOf(ent), acc = 0, archive = archive }
  states[a] = st
  M.stats.systems = M.stats.systems + 1
  return st
end

-- the joints' places for this pose: joint (0-based) -> x, y, z in the frame `mat` (row-major 3x4 / 4x4) maps to
local function jointsAt(m, clip, frame, joints, mat)
  local sk = m and m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  if not sk then return nil end
  pcall(sk.pose, sk, clip or nil, frame or 0)
  local out = {}
  for j in pairs(joints) do
    local w = sk.world[j + 1]
    if w then
      local x, y, z = w[4], w[8], w[12]
      if mat then x, y, z = mat[1] * x + mat[2] * y + mat[3] * z + mat[4], mat[5] * x + mat[6] * y + mat[7] * z + mat[8], mat[9] * x + mat[10] * y + mat[11] * z + mat[12] end
      out[j] = { x, y, z }
    end
  end
  return out
end
M.jointsAt = jointsAt

-- advance one model's particles by `ticks` (1/60 s steps): the clip's keys crossed since the last call start their
-- generators on their joints; attached generators follow their joints. view = { m, clip, clipIx, frame, mat, game }
function M.step(st, view, ticks)
  if not st then return end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local clips = st.ent.clips or {}
  local tracks = view.clipIx and clips[view.clipIx]
  local len = type(view.clip) == "table" and view.clip.frames or nil
  local frame = view.frame or 0
  local fire
  if view.clipIx ~= st.clipIx then
    st.clipIx, st.frame = view.clipIx, nil
    fire = tracks and M.crossed(tracks, nil, frame, len)
  elseif tracks and st.frame then
    fire = M.crossed(tracks, st.frame, frame, len)
  end
  st.frame = frame
  -- the joints this needs now: the new keys' and every live attached generator's
  local need, any = {}, false
  for _, k in ipairs(fire or {}) do need[k.j] = true; any = true end
  for _, g in ipairs(st.sys.gens) do if g.ptJoint then need[g.ptJoint] = true; any = true end end
  local P = any and jointsAt(view.m, view.clip, frame, need, view.mat) or {}
  local function place(j)
    local p = P[j]
    if not p then return nil end
    if view.game then return M.toGame(p[1], p[2], p[3]) end
    return p[1], p[2], p[3]
  end
  for _, k in ipairs(fire or {}) do
    local x, y, z = place(k.j)
    if x then
      local g = st.sys:generator(k.gen, x, y, z)
      if g then g.ptJoint = k.j; M.stats.gens = M.stats.gens + 1 end
      M.stats.fired = M.stats.fired + 1
      st.fired = (st.fired or 0) + 1
    end
  end
  st.acc = math.min(M.MAX_STEPS, st.acc + (ticks or 0))
  while st.acc >= 1 do
    st.acc = st.acc - 1
    for _, g in ipairs(st.sys.gens) do
      if g.ptJoint then local x, y, z = place(g.ptJoint); if x then g.x, g.y, g.z = x, y, z end end
    end
    st.sys:update()
    M.stats.steps = M.stats.steps + 1
  end
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
end

-- draw one model's particles: project(x, y, z) -> sx, sy, w (screen / canvas pixels); game = the battle's axes
function M.draw(f, st, project, game, opts)
  if not (st and #st.sys.particles > 0) then return end
  local Draw = require("src.colosseum.battle.fx.ParticleDraw1")
  local world
  if game then world = function(p) return M.toPort(p.x, p.y, p.z) end end
  local o = { world = world }
  for k, v in pairs(opts or {}) do o[k] = v end
  local ok, err = pcall(Draw.draw, st.sys, project, st.groups, function(key) return M.image(f, key) end, o)
  if not ok then M.lastError = tostring(err) end
  M.stats.drawn = M.stats.drawn + #st.sys.particles
end

-- ---- the depth-tested draw (inside a 3D pass, its depth buffer bound) -----------------------------------------
-- Each particle quad is drawn at its own centre's depth (clip z / w through the scene's vp) and tested against the
-- scene's depth (no write): the GX particle draw compares Z, so a flame behind the body is hidden by it (CHARIZARD's
-- tail). The same per-quad depth trick as front/ShadowAura3 (its depth shaders, re-made here).
M.DEPTH = true
local depthShader, envDepthShader
local function getDepthShader()
  if depthShader ~= nil then return depthShader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
uniform float pz;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
  p.z = pz * p.w;
  return p;
}
]])
  depthShader = ok and sh or false
  if not ok then M.stats.depthErr = tostring(sh) end
  return depthShader or nil
end
local function getEnvDepthShader()
  if envDepthShader ~= nil then return envDepthShader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
#ifdef VERTEX
// and2: each uniform only in its stage (declared for both = highp vs mediump: OpenGL ES refuses to link)
uniform float pz;
#else
uniform vec4 envColour;
#endif
#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
  p.z = pz * p.w;
  return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 t = Texel(tex, uv);
  return vec4(mix(envColour.rgb, colour.rgb, t.rgb), mix(envColour.a, colour.a, t.a));
}
#endif
]])
  envDepthShader = ok and sh or false
  if not ok then M.stats.envDepthErr = tostring(sh) end
  return envDepthShader or nil
end

-- draw st's particles through vp into the bound canvas (cw x ch pixels); depth = test against the bound depth buffer
function M.drawVp(f, st, vp, cw, ch, game, depth, noz24) -- xdopen24: noz24 = drawn without the depth compare (GX z compare off)
  local recs, at = {}, {}
  local function project(x, y, z)
    local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
    local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
    local cz = vp[9] * x + vp[10] * y + vp[11] * z + vp[12]
    local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if w <= 0.01 then return nil end
    local sx, sy = (cx / w * 0.5 + 0.5) * cw, (0.5 - cy / w * 0.5) * ch
    if depth then
      local nz = cz / w
      local row = at[sx]
      if not row then row = {}; at[sx] = row end
      row[sy] = nz
      recs[#recs + 1] = { sx, sy, nz }
      return sx, sy, w, nz -- xdopen24: + the vertex's own depth (Xd40Mesh30.VDEPTH24: one depth per mesh vertex)
    end
    return sx, sy, w
  end
  local dsh = depth and M.DEPTH and getDepthShader() or nil
  if not dsh then return M.draw(f, st, project, game, { screenW = cw }) end
  local esh = getEnvDepthShader()
  local g = love.graphics
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  local oDraw, oRect, oSetShader, oEnv = g.draw, g.rectangle, g.setShader, PD.envShader
  local function depthAt(x, y)
    local row = x and at[x]
    local hit = row and row[y]
    if hit then return hit end
    local best, bd = nil, math.huge
    for _, d in ipairs(recs) do
      local dd = (d[1] - x) ^ 2 + (d[2] - y) ^ 2
      if dd < bd then bd, best = dd, d[3] end
      if dd == 0 then break end
    end
    return best
  end
  local function sendZ(pz)
    pz = math.max(-1, math.min(1, pz))
    pcall(dsh.send, dsh, "pz", pz)
    if esh then pcall(esh.send, esh, "pz", pz) end
  end
  g.push("all")
  g.setDepthMode(noz24 and "always" or "lequal", false) -- xdopen24: noz24
  local ok, err = pcall(function()
    if esh then PD.envShader = function() return esh end end
    g.setShader = function(sh2) if sh2 == nil then return oSetShader(dsh) end return oSetShader(sh2) end
    g.draw = function(img, a1, a2, ...)
      local x, y
      if type(a1) == "number" then x, y = a1, a2 else x, y = a2, ... end
      local pz = type(x) == "number" and type(y) == "number" and depthAt(x, y)
      if pz then sendZ(pz) end
      return oDraw(img, a1, a2, ...)
    end
    g.rectangle = function(mode, x, y, rw, rh, ...)
      local pz = depthAt(x + (rw or 0) / 2, y + (rh or 0) / 2)
      if pz then sendZ(pz) end
      return oRect(mode, x, y, rw, rh, ...)
    end
    oSetShader(dsh)
    PD.vdepth24 = true -- xdopen24: depth test on - a mesh hook may draw each vertex at its own depth (Xd40Mesh30.VDEPTH24)
    M.draw(f, st, project, game, { screenW = cw })
  end)
  PD.vdepth24 = nil -- xdopen24
  g.draw, g.rectangle, g.setShader, PD.envShader = oDraw, oRect, oSetShader, oEnv
  g.setShader()
  g.pop()
  if not ok then M.lastError = tostring(err) end
  M.stats.depthDraws = (M.stats.depthDraws or 0) + 1
end

-- ---- battle / field actors: queued at their model's draw, drawn at the 3D pass's end (Gfx.finish) -------------
M.queue = {}
local function actorDrawn(a, vp)
  if M.OFF or not vp then return end
  local st = states[a]
  if st == nil and a._ptcl12 then st = M.stateFor(a._ptcl12f, a, a._ptcl12) end
  if not st then return end
  if not st.battle then
    -- the field: the real time (the battle steps in BattleApp:update)
    local now = love.timer.getTime()
    local dt = math.min(0.1, math.max(0, now - (st.tReal or now)))
    st.tReal = now
    M.step(st, { m = a.m, clip = a.clip, clipIx = a.clipIx, frame = a.frame, mat = a:world() }, dt * M.TICK)
  end
  if #st.sys.particles > 0 and #M.queue < 32 then M.queue[#M.queue + 1] = { st = st, vp = vp, game = st.battle, f = st.f } end
end

function M.flush()
  local q = M.queue
  if #q == 0 then return end
  M.queue = {}
  local g = love.graphics
  local cv = g.getCanvas()
  local cw, ch = cv and cv:getWidth() or g.getWidth(), cv and cv:getHeight() or g.getHeight()
  local FB -- cpmap4: a + room's fires (fx/FlameFx), one mesh a picture
  for _, e in ipairs(q) do
    if e.batch and not FB then FB = require("src.colosseum.plus.fx.FlameBatch4"); FB.begin() end
    if not (e.batch and FB.draw(M, e, cw, ch)) then M.drawVp(e.f, e.st, e.vp, cw, ch, e.game, true, e.noz24) end -- xdopen24: + no depth compare for that system (Xd39Ptcl.NOZ24)
    if e.game then M.stats.battle = M.stats.battle + 1 else M.stats.field = M.stats.field + 1 end
  end
end

-- ---- the battle (BattleApp) ---------------------------------------------------------------------------------
local function actorView(a)
  return { m = a.m, clip = a.clip, clipIx = a.clipIx, frame = a.frame, mat = a.world and a:world() or nil, game = true }
end

function M.battleUpdate(self, dt)
  if M.OFF then return end
  for _, a in pairs(self.actors or {}) do
    if a and a.m then
      local st = M.stateFor(self.f, a)
      if st then st.battle, st.f = true, self.f; M.step(st, actorView(a), (dt or 0) * M.TICK) end
    end
  end
end

-- ---- the summary / PC / trade pictures (FieldSummary17.render) ---------------------------------------------------
function M.summaryRender(oRender, st, w, h)
  local cv = oRender(st, w, h)
  if M.OFF or not (cv and st and st.model and st.cam) then return cv end
  local f = st.front3f or (package.loaded["src.colosseum.front.ShadowAura3"] and package.loaded["src.colosseum.front.ShadowAura3"].field) or M.field
  local ps = f and M.stateFor(f, st, st.archive)
  if not ps then return cv end
  ps.f = f
  local now = love.timer.getTime()
  local dt = math.min(0.1, math.max(0, now - (ps.tReal or now)))
  ps.tReal = now
  local S = require("src.colosseum.field.FieldSummary17")
  local MM = require("src.colosseum.render.ModelMesh")
  local c = st.cam
  local R = S.rotation(c.rotX, c.rotY)
  M.step(ps, { m = st.model, clip = st.clip, clipIx = st.clipIx, frame = st.frame, mat = R }, dt * M.TICK)
  if #ps.sys.particles == 0 then return cv end
  local view = MM.lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
  local near, far = math.max(0.05, c.dist * 0.02), c.dist * 20 + 100
  local proj = MM.perspective(c.fovy, c.aspect, near, far)
  local vp = MM.mul4(proj, view)
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setScissor()
  g.setShader()
  -- the model's depth (one more draw of the posed mesh, depth only, into a depth canvas of our own)
  local dc = M.DEPTH and ps.depthCanvas
  if M.DEPTH and (not dc or dc:getWidth() ~= w or dc:getHeight() ~= h) then
    if dc then dc:release() end
    local okC, c2 = pcall(g.newCanvas, w, h, { format = "depth24", readable = false, dpiscale = 1, msaa = cv:getMSAA() })
    if not okC then okC, c2 = pcall(g.newCanvas, w, h, { format = "depth16", readable = false, dpiscale = 1, msaa = cv:getMSAA() }) end
    dc = okC and c2 or nil
    ps.depthCanvas = dc
  end
  local useDepth = false
  if dc then
    useDepth = pcall(function()
      g.setCanvas({ cv, depthstencil = dc })
      g.clear(false, false, 1)
      g.setColorMask(false, false, false, false)
      g.setDepthMode("lequal", true)
      local vw = MM.mul4(view, R)
      st.model.mesh:draw(MM.mul4(proj, vw), { flipY = -1, texMatrix = true, view = vw, lights = { amb = { 1, 1, 1 }, inf = {} } })
      g.setColorMask(true, true, true, true)
      g.setDepthMode()
    end)
    if not useDepth then g.setColorMask(true, true, true, true); g.setDepthMode(); g.setCanvas(cv) end
  else
    g.setCanvas(cv)
  end
  M.drawVp(f, ps, vp, w, h, false, useDepth)
  g.setCanvas()
  g.pop()
  M.stats.summary = M.stats.summary + 1
  -- the screens draw the picture straight-alpha: the additive flames over the empty background need coverage
  -- (ShadowAura3's pass; a Shadow member's picture was already turned by it)
  local SA = package.loaded["src.colosseum.front.ShadowAura3"]
  local shadowDone = SA and not SA.OFF and st.front3m and SA.effectFor(st.front3m) ~= 0
  if SA and SA.straighten and not shadowDone then pcall(SA.straighten, st, cv) end
  return cv
end

-- ---- the field (an actor shown in a room: COLOSSEUM+'s legendaries) -------------------------------------------
function M.attachField(a, f, archive)
  if M.OFF or not (a and f) then return end
  archive = archive or archiveOf(a)
  local st = M.stateFor(f, a, archive)
  if not st then return end
  st.f = f
  a._ptcl12, a._ptcl12f = archive, f
end

function M.install()
  if M._installed then return end
  M._installed = true
  local A = require("src.colosseum.field.FieldActor")
  local oActorDraw = A.draw
  function A.draw(self, vp, view, opts)
    local r = oActorDraw(self, vp, view, opts)
    if (states[self] ~= nil or self._ptcl12) and not (opts and opts.pass == "opa") then -- xd39o20: an XD floor draws its actors twice (src/xd/Xd39Xlu16: pass "opa" then "xlu"): queue the systems once (Colosseum never sets opts.pass on actors)
      local ok, err = pcall(actorDrawn, self, vp)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  local Gx = require("src.colosseum.render.gfx.Gfx")
  local oFinish = Gx.finish
  Gx.finish = function(owner, vp, view, ...)
    if #M.queue > 0 then local ok, err = pcall(M.flush); if not ok then M.lastError = tostring(err); M.queue = {} end end
    return oFinish(owner, vp, view, ...)
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oUpdate, oDraw3d = BA.update, BA.draw3d
  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    local ok, err = pcall(M.battleUpdate, self, dt)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  function BA:draw3d(L, ...)
    local r = oDraw3d(self, L, ...)
    if #M.queue > 0 then M.stats.dropped = (M.stats.dropped or 0) + #M.queue; M.queue = {} end
    return r
  end
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  if okS and type(S) == "table" and S.render then
    local oRender = S.render
    S.render = function(st, w, h) return M.summaryRender(oRender, st, w, h) end
    local oView = S.view
    S.view = function(bag, mm)
      local st = oView(bag, mm)
      if type(st) == "table" and bag and bag.f then st.front3f = st.front3f or bag.f; M.field = bag.f end
      return st
    end
  end
end

return M
