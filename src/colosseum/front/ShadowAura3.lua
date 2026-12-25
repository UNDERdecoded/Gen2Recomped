-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW SMOKE AROUND A SHADOW POKeMON'S 3D MODEL in the summary, the PC's
-- data panel, the trade screens and every other screen that shows a party
-- member's model (front round 3, user report 2). Replaces round 20's
-- reconstructed "aura" (field/Field20.aura: the model's tinted silhouette).
--
-- FROM CODE (start.dol):
--   * The member viewer 0x80109C88 (called by the summary 0x80096FA0 /
--     0x8009769C, the PC's panel 0x80053778, the memo 0x80048918 / 0x80040308
--     / 0x80042658, the trade screens 0x8002DF10 / 0x8002E26C / 0x8002E460 /
--     0x80031B4C, 0x80028FBC, 0x8003B85C, 0x8003C7C0, 0x800756C8) writes the
--     viewer's effect id (+0x0A): 0 for a member without a Shadow id (field
--     0xC2), 0x87 when the member's flag 0x3E (Hyper Mode, 0x80121ADC) is
--     set, else 0x25. (0x8010A210 does the same for the memo / PC's other
--     member form.)
--   * The viewer's task 0x8010A88C makes the model with the battle model maker
--     (0x801DE190: a battle handler) and, with an effect id, loads it as a
--     kind-4 battle sequence (0x801DDD28(handler, id, 4)) and starts it
--     (0x801DA914, 0x801DA9E8) - the battle's own sequence player on the
--     viewer's model. Effect table 0x803727C8: 0x25 = the archive of
--     wzx_dark_pokemon, 0x87 = wzx_hyper_pokemon (read from the disc).
--   * Those sequences (fx round 1's import, colosseum_fx1): a colour list on
--     the stage (target 1: nothing in a viewer), a colour list on the
--     POKeMON's own model (target 2: held, 128 = unchanged - dark violet for
--     Shadow, red for Hyper Mode), and six particle generators of one bank on
--     the joints of the motion row's joint words (role 1) - the smoke.
-- The port: the FX agent's SeqPlayer1 drives the sequence (clock, records,
-- colour keys, particle steps) on a stand-in battler made of the summary's
-- own posed model; the particles are drawn into the picture's canvas with the
-- picture's own camera. The model's root rotation (-5 / 15 degrees) also
-- turns the joints' smoke (RECONSTRUCTED).
-- FRONT ROUND 4 (user: "far too dense, hides the model"), FROM CODE:
--   * no restart: the viewer's task starts the sequence ONCE per member
--     (0x8010A88C -> 0x801DA914 / 0x801DA9E8) and the six records' generator
--     (bank b49 descriptor 0 / 2) has life 0 = endless: it keeps spawning its
--     sub-generators for as long as the screen is open. (Round 3's "restart
--     when all run out" never fired; it is gone.)
--   * the SIZE: a type-3 record's generator gets a scale by the POKeMON's size
--     class (0x801D8B38 -> 0x801D9950: class -2 .. 3 -> the .sdata2 floats,
--     read at import into colosseum_front1 genScale) set as the generator's
--     scale (0x80118DE0); the records' flag 0x80 (both sequences) turns on the
--     generator bit 0x20 (0x80118D18 -> 0x801693DC) under which the particle
--     draw multiplies the billboard by that scale (0x8016BA18 at 0x8016BB68).
--     Round 3 drew every POKeMON's smoke at scale 1: a class -2 / -1 member
--     (most of them) got smoke 2x / 1.33x too big for its model. The
--     particles' offsets from the joint are scaled with it (RECONSTRUCTED:
--     HSD's AppSRT matrix carries the scale; the emitter's own reads of it
--     are only for the tornado shape).
--   * the picture's ALPHA: the canvas holds premultiplied colour (the model
--     and the alpha-blended smoke) and additive glows that add no coverage;
--     the screens draw it straight-alpha, which turned the purple glow black
--     and the translucent smoke into a dark blot over the model. A last pass
--     (M.STRAIGHT) rewrites the canvas as straight alpha (RECONSTRUCTED: an
--     additive glow over the empty background takes its brightest channel as
--     coverage - straight alpha cannot hold light with no coverage).
-- The battle's own smoke (fx/SeqPlayer1) has the same missing scale - reported
-- to the coordinator (MOVE FX owns that file).

local M = {}
M.stats = { starts = 0, restarts = 0, draws = 0, tinted = 0, err = nil }
M.OFF = false
M.EFFECT = { shadow = 0x25, hyper = 0x87 }
M.NAMES = { [0x25] = "wzx_dark_pokemon", [0x87] = "wzx_hyper_pokemon" }

-- pure: the viewer's effect id for a member (0x80109C88)
function M.effectFor(m)
  if not m then return 0 end
  local shadow = m.shadow or m.shadowId or (m.member and (m.member.shadow or m.member.shadowId))
  if not shadow or shadow == 0 or shadow == false then return 0 end
  local hyper = m.hyper or (m.member and m.member.hyper) or (m.src and m.src.member and m.src.member.hyper)
  if M.FORCE_HYPER then hyper = true end -- (test harnesses only)
  return hyper and M.EFFECT.hyper or M.EFFECT.shadow
end

-- the sequence's archive id from the FX import (by name)
local function seqId(f, name)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local D = SP.data(f)
  if not (D and D.seqs) then return nil end
  D._front3names = D._front3names or {}
  local id = D._front3names[name]
  if id == nil then
    id = false
    for k, s in pairs(D.seqs) do if s.name == name then id = k; break end end
    D._front3names[name] = id
  end
  return id or nil
end

local function mvp(st, w, h)
  local MM = require("src.colosseum.render.ModelMesh")
  local S = require("src.colosseum.field.FieldSummary17")
  local c = st.cam
  local R = S.rotation(c.rotX, c.rotY)
  local view = MM.lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
  local near, far = math.max(0.05, c.dist * 0.02), c.dist * 20 + 100
  local proj = MM.perspective(c.fovy, c.aspect, near, far)
  local vw = MM.mul4(view, R)
  return MM.mul4(proj, vw), vw
end

-- the particles' depth: each quad at its centre's depth, tested against the model (the GX particle draw
-- compares Z with the model's - the smoke inside the body is hidden by it, the rest shows round it)
M.DEPTH = true
local depthShader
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

-- front4: the depth shader with the particles' PRIM / ENV TEV stage (ParticleDraw1's env shader sets its own
-- shader - round 3's depth shader was dropped for those particles, the smoke puffs (opcode 0xAD), which then drew
-- at depth 0.5 in front of everything: the smoke inside the body covered the model)
local envDepthShader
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

-- the stand-in "battle app" + battler the sequence player runs on
local function stage(st, f)
  local a = st.front3a
  if not a then
    a = { m = st.model, x = 0, y = 0, z = 0, facing = 0, archive = st.archive }
    st.front3a = a
  end
  a.m, a.clip, a.frame = st.model, st.clip, st.frame or 0
  local app = st.front3app
  if not app then
    app = { f = f, t = 0, actors = {} }
    function app:project(ui, L, x, y, z)
      local m = self.vp
      if not m then return nil end
      local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
      local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
      local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
      if cw <= 0 then return nil end
      local sx, sy = L.view.x + (cx / cw * 0.5 + 0.5) * L.view.w, L.view.y + (0.5 - cy / cw * 0.5) * L.view.h
      local dz = self.depths
      if dz then
        local cz = m[9] * x + m[10] * y + m[11] * z + m[12]
        dz[#dz + 1] = { sx, sy, cz / cw }
        local row = dz.at[sx]
        if not row then row = {}; dz.at[sx] = row end
        row[sy] = cz / cw
      end
      return sx, sy
    end
    st.front3app = app
  end
  return app, a
end

-- advance the member's sequence; returns it (or nil)
function M.step(st, f, id)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local app, a = stage(st, f)
  local now = love.timer.getTime()
  st.front3t0 = st.front3t0 or now
  app.t = now - st.front3t0
  local s = st.front3seq
  if s and s.id ~= id then s = nil end
  if not s then
    s = SP.new(app, id, a)
    if not s then return nil end
    st.front3seq = s
    M.stats.starts = M.stats.starts + 1
  end
  local ok, err = pcall(SP.update, app, s)
  if not ok then M.stats.err = tostring(err); return s end
  -- front4: no restart (0x8010A88C starts the sequence once; its generators are endless). Only a sequence
  -- whose generators all ended (none of the two does) would be started again, counted.
  if M.RESTART then
    local live = false
    for _, e in ipairs(s.systems) do if not e.sys:done() then live = true end end
    if #s.systems > 0 and not live then st.front3seq = nil; M.stats.restarts = M.stats.restarts + 1 end
  end
  return s
end

-- front4: the generator scale for a member's size class (0x801D9950; colosseum_front1 genScale, read from the
-- player's DOL at import). 1 on an older cache (round 3's look).
M.SCALE = true
M.TINT = true
function M.genScale(f, cls)
  if not M.SCALE then return 1 end
  local doc = f and f.cache and require("src.colosseum.front.Front1Import").load(f.cache)
  local t = doc and doc.genScale
  if not t then M.stats.noGenScale = true; return 1 end
  return t[cls or 0] or t[0] or 1
end

-- the member model's size class (the .pkx header, PkxImport's models[archive].size)
function M.classOf(f, st)
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  local d = okS and f and S.data(f)
  local m = d and d.models and st and d.models[st.archive]
  return m and m.size or 0
end

-- front4: premultiplied -> straight alpha (the screens draw the picture with LOVE's default alphamultiply)
M.STRAIGHT = true
local straightShader
local function getStraightShader()
  if straightShader ~= nil then return straightShader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 c = Texel(tex, uv);
  float a = max(c.a, max(c.r, max(c.g, c.b)));
  if (a <= 0.0) return vec4(0.0);
  return vec4(min(c.rgb / a, vec3(1.0)), min(a, 1.0));
}
]])
  straightShader = ok and sh or false
  if not ok then M.stats.straightErr = tostring(sh) end
  return straightShader or nil
end
function M.straighten(st, cv)
  local sh = M.STRAIGHT and getStraightShader()
  if not (sh and cv) then return false end
  local g = love.graphics
  local w, h = cv:getWidth(), cv:getHeight()
  local tmp = st.front4tmp
  if not tmp or tmp:getWidth() ~= w or tmp:getHeight() ~= h then
    if tmp then tmp:release() end
    local ok, c2 = pcall(g.newCanvas, w, h, { dpiscale = 1 })
    if not ok then M.stats.straightErr = tostring(c2); return false end
    tmp = c2
    st.front4tmp = tmp
  end
  g.push("all")
  g.origin()
  g.setScissor()
  g.setShader()
  g.setDepthMode()
  g.setCanvas(tmp)
  g.clear(0, 0, 0, 0)
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.draw(cv)
  g.setCanvas(cv)
  g.clear(0, 0, 0, 0)
  g.setShader(sh)
  g.draw(tmp)
  g.setShader()
  g.setCanvas()
  g.pop()
  M.stats.straight = (M.stats.straight or 0) + 1
  return true
end

-- draw the sequence with its generators' scale k: the particles' offsets (from their generator at the joint)
-- and sizes scaled for the draw only (the simulation keeps the game's own units)
local function drawScaled(SP, app, s, L, k)
  if k == 1 then return pcall(SP.draw, app, s, L, { s = 1, ox = 0, oy = 0 }) end
  local saved = {}
  for _, e in ipairs(s.systems) do
    for _, p in ipairs(e.sys.particles) do
      saved[#saved + 1] = { p, p.x, p.y, p.z, p.size }
      p.x, p.y, p.z, p.size = p.x * k, p.y * k, p.z * k, (p.size or 1) * k
    end
  end
  local ok, err = pcall(SP.draw, app, s, L, { s = 1, ox = 0, oy = 0 })
  for _, v in ipairs(saved) do v[1].x, v[1].y, v[1].z, v[1].size = v[2], v[3], v[4], v[5] end
  return ok, err
end
M.drawScaled = drawScaled

function M.install()
  if M._installed then return end
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  if not (okS and type(S) == "table" and S.view and S.render) then return end
  M._installed = true
  -- round 20's reconstructed aura gives way
  pcall(function()
    local F20 = require("src.colosseum.field.Field20")
    local oAura = F20.aura
    F20.aura = function(...) if M.OFF or not M._installed then return oAura(...) end end
  end)
  local oView = S.view
  S.view = function(bag, m)
    local st = oView(bag, m)
    if type(st) == "table" then st.front3m = m; st.front3f = bag and bag.f or st.front3f end
    return st
  end
  local oRender = S.render
  S.render = function(st, w, h)
    local f = st and (st.front3f or M.field)
    local eff = (not M.OFF and st and st.front3m) and M.effectFor(st.front3m) or 0
    if eff == 0 or not (st.model and st.cam) then M.stats.plain = (M.stats.plain or 0) + 1; return oRender(st, w, h) end
    local id = f and seqId(f, M.NAMES[eff])
    if not id then return oRender(st, w, h) end
    local SP = require("src.colosseum.battle.fx.SeqPlayer1")
    local s = M.step(st, f, id)
    -- the model's colour (target 2) for this frame
    local tint
    if s then
      local _, tints = SP.colours({ s })
      tint = tints and tints[st.front3a]
    end
    -- front4: the tint goes on the finished model picture (a multiply over the canvas, before the smoke):
    -- round 3 set it as the draw colour, which the graphics settings' material shaders (GAME COLOURS: the
    -- material's own colour source) ignore - the model never changed colour
    M.lastTint = tint
    if s then local np = 0; for _, e in ipairs(s.systems) do np = np + #e.sys.particles end; M.lastParticles = np end
    local ok, cv = pcall(oRender, st, w, h)
    if not ok then error(cv, 0) end
    if tint and cv and M.TINT then
      local g = love.graphics
      g.push("all")
      g.origin()
      g.setScissor()
      g.setShader()
      g.setDepthMode()
      g.setCanvas(cv)
      g.setBlendMode("multiply", "premultiplied")
      g.setColor(math.min(1, tint[1] / 128), math.min(1, tint[2] / 128), math.min(1, tint[3] / 128), 1)
      g.rectangle("fill", 0, 0, cv:getWidth(), cv:getHeight())
      g.setCanvas()
      g.pop()
      M.stats.tinted = M.stats.tinted + 1
    end
    -- the smoke, into the picture's canvas with its camera
    if s and cv and #s.systems > 0 then
      local app = st.front3app
      local vw
      app.vp, vw = mvp(st, w, h)
      local g = love.graphics
      g.push("all")
      g.origin()
      g.setScissor()
      -- the model's depth (one more draw of the posed mesh, depth only, into the picture's own depth canvas)
      local dsh = M.DEPTH and getDepthShader()
      local dc = st.front3depth
      if dsh and (not dc or dc:getWidth() ~= w or dc:getHeight() ~= h) then
        if dc then dc:release() end
        local okC, c2 = pcall(g.newCanvas, w, h, { format = "depth24", readable = false, dpiscale = 1, msaa = cv:getMSAA() })
        if not okC then okC, c2 = pcall(g.newCanvas, w, h, { format = "depth16", readable = false, dpiscale = 1, msaa = cv:getMSAA() }) end
        dc = okC and c2 or nil
        if not okC then M.stats.depthErr = "canvas: " .. tostring(c2) end
        st.front3depth = dc
      end
      local useDepth = dsh and dc and true or false
      if useDepth then
        local okZ, errZ = pcall(function()
          g.setCanvas({ cv, depthstencil = dc })
          g.clear(false, false, 1)
          g.setColorMask(false, false, false, false)
          g.setDepthMode("lequal", true)
          local mesh2 = st.model.mesh
          if M.TRACE_PZ then local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]; M.stats.gfxFrame = tostring(Gx and Gx.frame and (Gx.frame.kind or "frame")) end
          mesh2:draw(app.vp, { flipY = -1, texMatrix = true, view = vw, lights = { amb = { 1, 1, 1 }, inf = {} } })
          g.setColorMask(true, true, true, true)
          g.setDepthMode("lequal", false)
        end)
        if not okZ then M.stats.depthErr = "pass: " .. tostring(errZ); useDepth = false; g.setColorMask(true, true, true, true); g.setDepthMode(); g.setCanvas(cv) end
      else
        g.setCanvas(cv)
      end
      local L = { view = { x = 0, y = 0, w = w, h = h } }
      -- the picture's alpha is the model's coverage: a subtract / multiply particle (GX blend on the
      -- colour) darkens what is under it but must not punch holes in that coverage (the game's copy of
      -- the viewer's frame keeps the model's alpha); alpha-blended / added particles add their own
      local oBlend, oDraw, oRect = g.setBlendMode, g.draw, g.rectangle
      g.setBlendMode = function(mode, am)
        local keep = (mode == "subtract" or mode == "multiply")
        g.setColorMask(true, true, true, not keep)
        M.stats.blends = M.stats.blends or {}
        M.stats.blends[mode] = (M.stats.blends[mode] or 0) + 1
        return oBlend(mode, am)
      end
      app.depths = useDepth and { at = {} } or nil
      local function depthAt(x, y)
        local row = app.depths.at[x]
        local hit = row and row[y]
        if hit then return hit end
        local best, bd = nil, math.huge
        for _, d in ipairs(app.depths) do
          local dd = (d[1] - x) ^ 2 + (d[2] - y) ^ 2
          if dd < bd then bd, best = dd, d[3] end
          if dd == 0 then break end
        end
        return best
      end
      -- front4: every shader the particle draw sets keeps the depth (the env shader swapped for its depth twin,
      -- "no shader" for the depth one)
      local PD = require("src.colosseum.battle.fx.ParticleDraw1")
      local oEnv, oSetShader = PD.envShader, g.setShader
      local esh = useDepth and getEnvDepthShader() or nil
      local function sendZ(pz)
        pz = math.max(-1, math.min(1, M.DEBUG_PZ or pz))
        M.lastPz = pz
        if M.TRACE_PZ then M.pzMin = math.min(M.pzMin or 9, pz); M.pzMax = math.max(M.pzMax or -9, pz) end
        pcall(dsh.send, dsh, "pz", pz)
        if esh then pcall(esh.send, esh, "pz", pz) end
      end
      if useDepth then
        if esh then PD.envShader = function() return esh end end
        g.setShader = function(sh2) if sh2 == nil then return oSetShader(dsh) end return oSetShader(sh2) end
        g.setShader(dsh)
        g.draw = function(img, a1, a2, ...)
          local x, y
          if type(a1) == "number" then x, y = a1, a2 else x, y = a2, ... end
          local pz = x and depthAt(x, y)
          if pz then sendZ(pz) end
          return oDraw(img, a1, a2, ...)
        end
        g.rectangle = function(mode, x, y, rw, rh, ...)
          local pz = depthAt(x + (rw or 0) / 2, y + (rh or 0) / 2)
          if pz then sendZ(pz) end
          return oRect(mode, x, y, rw, rh, ...)
        end
      end
      local k = M.genScale(f, M.classOf(f, st))
      M.lastScale = k
      local okD, err = drawScaled(SP, app, s, L, k)
      g.setBlendMode, g.draw, g.rectangle, g.setShader = oBlend, oDraw, oRect, oSetShader
      PD.envShader = oEnv
      app.depths = nil
      g.setShader()
      g.setDepthMode()
      g.setColorMask(true, true, true, true)
      g.setCanvas()
      g.pop()
      if not okD then M.stats.err = tostring(err) else M.stats.draws = M.stats.draws + 1 end
      if useDepth then M.stats.depthDraws = (M.stats.depthDraws or 0) + 1 end
      pcall(M.straighten, st, cv)
    end
    return cv
  end
end

-- the field the viewer's pictures belong to (FieldSummary17's states keep no field)
function M.bind(f) M.field = f end

return M
