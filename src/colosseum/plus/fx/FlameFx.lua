-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FLAMEFX r1 (user 2026-12-19: "for flames like the campfire use moltres's head flame instead of the primitive pyramid
-- it currently uses"; COLOSSEUM_PLUS.md 35). MOLTRES's flames on the disc are not mesh: they are the model's own
-- PARTICLES - its .pkx's GPT1 bank, started by its clips' particle tracks on its joints (battle/fx/Ptcl12, Ptcl12Import:
-- the user's cache, BY REFERENCE). Its idle clip starts generators on three joints: the two wing joints (67 / 73, one
-- generator each - the same one) and the HEAD joint (81) with TWO of its own (the crest: gens 0 and 1). FlameFx runs
-- exactly those two head generators - the disc's own particles, textures, colours and animation (Ps35) - as a flame
-- anywhere in a + room:
--   * one Ps35 system per flame, simulated round its own origin (0, 0, 0); the generators fired again whenever they
--     have all run out (the clip's keys fire them at its every loop on the disc);
--   * drawn through Ptcl12's depth-tested particle draw (queued, drawn at the 3D pass's end like MOLTRES's own), the
--     view-projection multiplied by the flame's place and SCALE (a campfire 1.7, a brazier 1.15, a vent jet 3 ...);
--   * the budget: flames farther than M.FAR from the camera target are not stepped or drawn, at most M.MAX a frame;
--   * the FALLBACK: no MOLTRES bank in the cache (an older cache, a test) -> nothing changes, the props keep their
--     own primitive flames (never a crash: every call is guarded).
-- What gets the flame (FieldActor.draw wrapped once, M.install - one PlusBoot line): an actor whose model is
--   plus:lib_campfire          the campfire (its `fire` primitive part - the pyramid - left out of its draw)
--   ...tp_brazier_done...      a lit TYPE-PUZZLE brazier (drawn as the cold brazier + the flame over its bowl)
--   ...tp_fire_wall...         a burning grate (drawn as the cooled grate + a row of flames along it)
--   g11_jet2                   gym 5's fire vents while they blast (the cone left out, a tall flame instead)
-- The props' warm lights (lights/NightLights, the catalog's light records) stay as they are.

local M = {}
M.OFF = false
M.ARCHIVE = "pkx_fire"      -- MOLTRES's model archive (the disc's own name for it)
M.HEAD_JOINT = 81           -- the head joint of its idle clip's particle tracks
M.CLIP = 1                  -- the idle clip
M.FAR = 640                 -- u from the camera target: farther flames are not run
M.MAX = 12                  -- flames run / drawn per frame
M.TICK = 60
M.frame = 0
M.stats = { attached = 0, systems = 0, queued = 0, culled = 0, fallback = 0, fired = 0, err = nil }

-- ---- the source: MOLTRES's head generators -------------------------------------------------------------------------
-- -> { ent, bank, gens = { generator indices }, groups } | nil (no MOLTRES particles in this cache)
function M.source(f)
  if M.OFF or not f then return nil end
  if f._flameSrc ~= nil then return f._flameSrc or nil end
  local src = false
  pcall(function()
    local P = require("src.colosseum.battle.fx.Ptcl12")
    local D = P.doc(f)
    local ent = D and D.models and D.models[M.ARCHIVE]
    local bank = ent and P.bankOf(f, ent.bank)
    if not bank then return end
    local gens = M.headGens(ent)
    if #gens == 0 then return end
    local groups = {}
    for gi, g in ipairs(ent.groups or {}) do
      local fr = {}
      for ii = 1, #(g.images or {}) do fr[ii] = ent.bank .. "#" .. gi .. "#" .. ii end
      groups[gi] = { frames = fr, w = g.w, h = g.h }
    end
    src = { ent = ent, bank = bank, gens = gens, groups = groups }
  end)
  f._flameSrc = src
  if not src then M.stats.fallback = M.stats.fallback + 1 end
  return src or nil
end

-- pure: the generators the idle clip starts on the head joint (the joint whose track carries generators no other
-- joint shares - the wings share theirs; falls back to M.HEAD_JOINT)
function M.headGens(ent)
  local clip = ent and ent.clips and ent.clips[M.CLIP]
  local out = {}
  if type(clip) ~= "table" then return out end
  local own, uses = {}, {}
  for _, tr in ipairs(clip) do
    for _, k in ipairs(tr.keys or {}) do uses[k.gen] = (uses[k.gen] or 0) + 1 end
  end
  local best, bestN
  for _, tr in ipairs(clip) do
    local n = 0
    for _, k in ipairs(tr.keys or {}) do if uses[k.gen] == 1 then n = n + 1 end end
    own[tr.j] = n
    if n > 0 and (not bestN or n > bestN or (n == bestN and tr.j == M.HEAD_JOINT)) then best, bestN = tr.j, n end
  end
  best = best or M.HEAD_JOINT
  for _, tr in ipairs(clip) do
    if tr.j == best then for _, k in ipairs(tr.keys or {}) do if k.t == 0 then out[#out + 1] = k.gen end end end
  end
  return out, best
end

-- ---- one flame ------------------------------------------------------------------------------------------------------
function M.new(f, scale)
  local src = M.source(f)
  if not src then return nil end
  local Ps = require("src.colosseum.Ps35")
  M.stats.systems = M.stats.systems + 1
  return { src = src, sys = Ps.new(src.bank), groups = src.groups, scale = scale or 0.5, acc = 0, f = f }
end

-- the head generators live 120 ticks and their flame takes ~40 to build (measured on the cache's bank): they are fired
-- again every M.REFIRE ticks (the disc fires them at every loop of the idle clip), so the flame never dips
M.REFIRE = 96
function M.step(fl, dt)
  local sys = fl.sys
  fl.acc = math.min(8, fl.acc + dt * M.TICK)
  while fl.acc >= 1 do
    fl.acc = fl.acc - 1
    fl.age = (fl.age or M.REFIRE) + 1
    if fl.age >= M.REFIRE or #sys.gens == 0 then
      fl.age = 0
      for _, gi in ipairs(fl.src.gens) do sys:generator(gi, 0, 0, 0) end
      M.stats.fired = M.stats.fired + 1
    end
    sys:update()
  end
end

-- vp x T(x, y, z) x S(s) (row-major 4 x 4)
local function placed(vp, x, y, z, s)
  local o = {}
  for r = 0, 3 do
    local a, b, c, d = vp[r * 4 + 1], vp[r * 4 + 2], vp[r * 4 + 3], vp[r * 4 + 4]
    o[r * 4 + 1], o[r * 4 + 2], o[r * 4 + 3] = a * s, b * s, c * s
    o[r * 4 + 4] = a * x + b * y + c * z + d
  end
  return o
end
M.placed = placed

-- townfit6 (the "yellow flash" at the League plaza's door): a flame level with the camera, out of the picture beside it: its glow's size on
-- the screen goes with 1 / depth, so it washed the whole picture red, then yellow, while Wes walked the last 30 u to the door. A flame
-- closer than NEAR_CUT to the eye's plane is not drawn, one closer than NEAR_SIDE only while its middle is on (or just off) the picture.
M.NEAR_CUT, M.NEAR_SIDE = 12, 90
function M.beside(vp, x, y, z)
  local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if w >= M.NEAR_SIDE then return false end
  if w < M.NEAR_CUT then return true end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  return math.abs(cx) > w * 1.15 or math.abs(cy) > w * 1.35
end

-- queue one flame for the 3D pass's end (Ptcl12's queue, drawn depth-tested before Gfx.finish)
function M.queue(fl, vp, x, y, z, scale)
  if not (fl and vp) then return end
  local P = require("src.colosseum.battle.fx.Ptcl12")
  if #fl.sys.particles == 0 or #P.queue >= 32 then return end
  if M.beside(vp, x, y, z) then M.stats.beside = (M.stats.beside or 0) + 1; return end -- townfit6
  P.queue[#P.queue + 1] = { st = fl, vp = placed(vp, x, y, z, scale or fl.scale), f = fl.f, game = false, batch = true --[[ cpmap4: one draw a picture, fx/FlameBatch4 ]] }
  M.stats.queued = M.stats.queued + 1
end

-- ---- the props ------------------------------------------------------------------------------------------------------
-- what a model is (nil = not a flame prop) -> kind, its flames { { x, y, z, scale } } in the model's own frame
function M.kindOf(a)
  local name = a and a.m and a.m.rec and tostring(a.m.rec.name or "") or ""
  if name == "plus:lib_campfire" then return "campfire" end
  if name:find("tp_brazier_done", 1, true) then return "brazier" end
  if name:find("tp_fire_wall", 1, true) and not name:find("_done", 1, true) then return "firewall" end
  if name:find("g11_jet2", 1, true) then return "jet" end
  if name == "plus:lib_league_pylon_lg4" then return "pylon" end -- league4: the LEAGUE PLAZA's fire-bowl pylons (empty bowls)
  if name == "plus:lib_league_stair_lg4" then return "stair" end -- league4: the grand stair's two braziers
  return nil
end

-- (the head flame is ~6.7 u tall at scale 1 - the cache's bank: a campfire's ~11 u = 1.7)
M.SPOTS = {
  campfire = { { 0, 1.0, 0, 1.7 } },
  brazier = { { 0, 18.0, 0, 1.15 } },
  jet = { { 0, 1.0, 0, 3.0 } },
  pylon = { { 0, 43.6, 0, 1.7 } }, -- league4: on the bowl's coals (the model's z 43.2 + the disc 0.6 -> glTF y up)
  stair = { { -44, 27.6, 22, 1.3 }, { 44, 27.6, 22, 1.3 } }, -- league4: the cheek walls' braziers (Blender (+-44, -22, 27.2) -> glTF x, z up, -y)
}

-- the campfire's model without its `fire` part (the pyramid): the import keeps the glTF primitives in order and
-- `fire` is the first (lowest index range) - a proxy of the mesh draws the other parts only
local function withoutFirstPart(m)
  local mesh = m and m.mesh
  if not (mesh and mesh.parts and #mesh.parts > 1) then return nil end
  local low
  for _, p in ipairs(mesh.parts) do if not low or p.first < low.first then low = p end end
  local keep = {}
  for _, p in ipairs(mesh.parts) do if p ~= low then keep[#keep + 1] = p end end
  local proxy = setmetatable({ parts = keep, sorted = nil }, { __index = mesh })
  local m2 = {}
  for k, v in pairs(m) do m2[k] = v end
  m2.mesh = proxy
  return m2
end
M.withoutFirstPart = withoutFirstPart

-- the cold variants of the type-puzzle props (their lit model's own name -> the unlit kind)
local function coldModel(f, a, kind)
  local HM = require("src.colosseum.plus.hm.HmModels")
  if kind == "brazier" then return HM.model(f, "tp_brazier") end
  if kind == "firewall" then
    local arg = a.hmObstacle and a.hmObstacle.def and require("src.colosseum.plus.puzzle.Puzzle14").actorArg(a.hmObstacle)
    return HM.model(f, "tp_fire_wall_done", arg)
  end
  return nil
end

-- first sight of an actor: a flame prop? (the attach happens at its draw; cheap after)
function M.attach(a, f)
  local kind = M.kindOf(a)
  a._flameKind = kind or false
  if not kind then return end
  local src = M.source(f)
  if not src then return end -- (the fallback: the prop keeps its own flame)
  local spots = M.SPOTS[kind]
  if kind == "firewall" then
    local w = (a.hmObstacle and a.hmObstacle.def and a.hmObstacle.def.w) or 44
    spots = {}
    local n = math.max(2, math.floor(w / 11 + 0.5))
    for i = 1, n do spots[#spots + 1] = { -w / 2 + w * (i - 0.5) / n, 1.2, 0, 2.2 } end
  end
  local body
  if kind == "campfire" then body = withoutFirstPart(a.m)
  elseif kind == "brazier" or kind == "firewall" then local okC, mc = pcall(coldModel, f, a, kind); body = okC and mc and mc.mesh and mc or nil
  elseif kind == "jet" then body = false
  elseif kind == "pylon" or kind == "stair" then body = a.m end -- league4: the pylon has no primitive flame to leave out (its bowl is empty)
  if body == nil then return end -- (no body without the primitive flame: keep the old look)
  a._flame = { kind = kind, body = body, spots = {} }
  for i, s in ipairs(spots) do a._flame.spots[i] = { s = s, fl = M.new(f, s[4]) } end
  M.stats.attached = M.stats.attached + 1
end

-- the per-draw work of a flame prop (inside FieldActor.draw): its body, then its flames queued
local frameN, frameCount = -1, 0
function M.draw(a, vp, view, opts, base)
  local fx = a._flame
  local r
  if fx.body then
    local m0 = a.m
    a.m = fx.body
    r = base(a, vp, view, opts)
    a.m = m0
  end
  if opts and opts.pass == "xlu" then return r end -- league4: a two-pass draw (HmGround gloss rooms) queues the flame once, at its "opa" call
  -- the budget: near the camera target, at most M.MAX flames a frame
  local fr = love and love.timer and love.timer.getTime() or 0
  if M.frame ~= frameN then frameN, frameCount = M.frame, 0 end
  local f = fx.spots[1] and fx.spots[1].fl and fx.spots[1].fl.f
  local tgt = f and f.camTarget
  if tgt and ((a.x - tgt[1]) ^ 2 + (a.z - tgt[3]) ^ 2 > M.FAR * M.FAR) then M.stats.culled = M.stats.culled + 1; return r end
  local now = fr
  local dt = math.min(0.1, math.max(0, now - (fx.t or now)))
  fx.t = now
  local rr = math.rad(a.facing or 0)
  local c, s = math.cos(rr), math.sin(rr)
  local sc = a.scale or 1
  for _, sp in ipairs(fx.spots) do
    if sp.fl and frameCount < M.MAX then
      frameCount = frameCount + 1
      M.step(sp.fl, dt)
      local lx, ly, lz = sp.s[1] * sc, sp.s[2] * sc, sp.s[3] * sc
      M.queue(sp.fl, vp, a.x + c * lx + s * lz, (a.y or 0) + ly, a.z - s * lx + c * lz, sp.s[4] * sc)
    end
  end
  return r
end

-- ---- room flames: torches with no model of their own (a room's torch brackets / sconces) ---------------------------
-- by room: { { x, y, z, scale } } - drawn with the first actor of the frame (the same view-projection)
M.ROOM_FLAMES = {
  -- the SUNKEN SHRINE's torch brackets (rooms/desert_ruin.lua: sconce blocks at y 36..44 / 50..58, "TORCHLIGHT" glows)
  ["plus:desert_ruin"] = (function()
    local out = {}
    for _, q in ipairs({ { -199, -210 }, { -199, -130 }, { 199, -210 }, { 199, -130 }, { -149, 60 }, { 149, 60 }, { -59, 236 }, { 59, 236 } }) do
      local y = q[2] > 200 and 58 or 44
      out[#out + 1] = { q[1] + (q[1] < 0 and 2 or -2), y + 0.5, q[2], 0.8 }
    end
    return out
  end)(),
}
local roomState = { rec = nil, list = nil, frame = -1 }
function M.roomFlames(f, vp)
  local rec = f and f.rec
  local spots = rec and M.ROOM_FLAMES[rec.name]
  if not spots then return end
  local now = love and love.timer and love.timer.getTime() or 0
  if roomState.frame == M.frame then return end
  if roomState.rec ~= rec or roomState.f ~= f then
    roomState.rec, roomState.f, roomState.list = rec, f, {}
    for i, sp in ipairs(spots) do roomState.list[i] = { s = sp, fl = M.new(f, sp[4]) } end
  end
  local dt = math.min(0.1, math.max(0, now - (roomState.t or now)))
  roomState.t, roomState.frame = now, M.frame
  local tgt = f.camTarget
  for _, e in ipairs(roomState.list) do
    if e.fl and not (tgt and (e.s[1] - tgt[1]) ^ 2 + (e.s[3] - tgt[3]) ^ 2 > M.FAR * M.FAR) then
      M.step(e.fl, dt)
      M.queue(e.fl, vp, e.s[1], e.s[2], e.s[3], e.s[4])
    end
  end
  M.stats.roomFlames = #roomState.list
end

function M.install()
  if M._installed then return end
  M._installed = true
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").install() end) -- (its queue is flushed at Gfx.finish)
  -- a frame counter (one 3D pass = one frame: Gfx.finish ends it)
  pcall(function()
    local Gx = require("src.colosseum.render.gfx.Gfx")
    local oFinish = Gx.finish
    Gx.finish = function(...) M.frame = M.frame + 1; return oFinish(...) end
  end)
  local A = require("src.colosseum.field.FieldActor")
  local base = A.draw
  function A.draw(self, vp, view, opts)
    local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
    if Gx and Gx.frame and Gx.frame.inShadow then -- (the shadow pass: the body only, no flame)
      local fx = self._flame
      if fx and not M.OFF then
        if not fx.body then return end
        local m0 = self.m; self.m = fx.body; local r = base(self, vp, view, opts); self.m = m0; return r
      end
      return base(self, vp, view, opts)
    end
    -- kyogre12: a type puzzle solved in the room swaps its model (tp_fire_wall -> _done, tp_brazier -> _done): attach again
    -- (the doused fire wall kept its flames and a lit brazier stayed cold until the room was entered again)
    local mn = self.m and self.m.rec and self.m.rec.name
    if self._flameKind ~= nil and self._flameName ~= mn and not (self._flame and self.m == self._flame.body) then self._flameKind, self._flame = nil, nil end
    self._flameName = mn
    if self._flameKind == nil and not M.OFF then
      local f = M.fieldNow()
      if f then pcall(M.attach, self, f) end
    end
    if not M.OFF and M.ROOM_FLAMES then
      local f = M.fieldNow()
      if f and f.rec and M.ROOM_FLAMES[f.rec.name] then pcall(M.roomFlames, f, vp) end
    end
    if self._flame and not M.OFF then
      local ok, r = pcall(M.draw, self, vp, view, opts, base)
      if ok then return r end
      M.stats.err = tostring(r)
      self._flame = nil
    end
    return base(self, vp, view, opts)
  end
end

-- the field on screen (the + obstacles' / the assembled room's state names it; nil = not a + room yet)
function M.fieldNow()
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local f = HO and HO.state and HO.state.f
  if f then return f end
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  return G and G.state and G.state.f or nil
end

return M
