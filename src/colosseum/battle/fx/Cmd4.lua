-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TYPE-4 EFFECT COMMANDS OF KINDS 1..12 (fx round 4), from start.dol. Round 1 ran kind 0 (colour lists)
-- only. A type-4 record's start (0x801D87B0) makes a command object (0x8013151C; one per kind: kind 1
-- 0x80139820, 5 0x80138B00, 8 0x8013D6B8, 9 0x8013DC18, 11 0x8013FBE0, 12 0x8013F000) whose callbacks
-- (0x80131200: +8 init, +0x0C free, +0x10 start, +0x14 stop, +0x18 UPDATE (object, ticks) -> 0 = done,
-- +0x1C DRAW) run in the command manager's two processes (0x80130F68 update, 0x80130F04 draw). On the USA
-- disc only kinds 0, 1, 5, 8, 9, 11, 12 occur (kinds 2, 3, 4, 6, 7, 10 never: 1,068 type-4 records).
--   * KIND 9 (13 records: Quick Attack, Extreme Speed, Mach Punch, Mega Kick / Punch, Skull Bash, Vice
--     Grip, Agility, Double Team, Dragon Rage, Sunny Day ...): a value list (0x8013E470 steps the keys,
--     from -> to over frames; past the last key: done). screen 0 = AFTERIMAGES (0x8013DE6C): the battler
--     drawn again at its clip frames of the last N ticks (N = value x 60 + 0.5 at 60 fps), ghost k = 1..N
--     at alpha 0.5 (k / N)^2, oldest first, then itself; screen 1 = MOTION BLUR (0x8013E258): last
--     frame's copy (0x800EF5FC) drawn over the whole screen, white, alpha 255 x value.
--   * KIND 12 (39: Psychic, Confusion, Hypnosis, Psywave, Night Shade, Curse, Nightmare, Thunder Wave,
--     Disable, Sweet Scent, Metal Sound, Tickle, Rest, Amnesia, Acid Armor, Meditate, Grudge ...): a
--     SCREEN DISTORTION (0x8013F410 / 0x8013F97C / 0x8013F80C): a camera-facing square at the battler's
--     motion-row joint slot 2 (0x801D87B0 case 12: row +0x54), half size = size x effect scale x T x the
--     grow ramp (t / (T x grow) while t <= T x grow, then (1 - t / T) / (1 - grow); grow 0: shrinking from
--     the start), filled with the screen copy shifted by the WARP picture (an I8 texture, GX indirect
--     stage: GXSetTevIndWarp signed offsets, matrix [[0.5, 0, 0.5 (s - 1)], [0, 0.5, 0.5 (s - 1)]] x 2^1,
--     so the shift = s x (I - 128) texels of the 640 x 480 copy in x AND y), s = strength x (1 - t / T);
--     drawn opaque. Ends at T.
--   * KIND 8 (15: Iron Defense, Metal Claw, Iron Tail, Harden, Transform, Camouflage, Magic Coat, Mirror
--     Coat, Texture, Texture2, the frozen loop ...): the battler MIRRORS the scene: each frame the other
--     models are drawn into a copy (0x8013D984), every DObj of the battler gets that copy as an extra
--     TObj (0x800E61BC -> 0x800DFABC: coord REFLECTION (0) / GRADATION (1), lightmap EXT, colour map
--     BLEND at the value (blend word set) or MODULATE). Ends after the last key; the stop removes it.
--   * KINDS 5 / 11 (model flights, view-filling models) below; KIND 1 (Thunder's bolts, fx r5) in
--     battle/fx/Bolt5 (needs Fx4Import version 2: the integers). Kind 11's particle generator never runs on
--     the USA disc: the parse (0x80136FA4) zeroes the bank handle the init (0x8013FCC4) would load it from.
-- Port: the screen copy is the battle's own 3D canvas (stage + battlers + scene models; the game's copy
-- for kinds 8 / 12 re-renders the models - whether over the frame or a cleared target is not settled:
-- RECONSTRUCTED as the frame). Afterimages are capped (M.MAX_GHOSTS) on the port's budget.

local SP = require("src.colosseum.battle.fx.SeqPlayer1")
local live -- every live command of a list of sequences (below)

local M = {}
M.OFF = false
M.MAX_GHOSTS = 16      -- afterimage draws a frame at most (the game draws up to 60 x value); LOW / phones: 6
M.MAX_GHOSTS_LOW = 6
M.COPY_W, M.COPY_H = 640, 480 -- the screen copy's size the warp offsets count in (0x803A6BC0 +4 / +6)
M.MAX_TICKS = 1200     -- no command outlives 20 s
M.stats = { started = 0, kinds = {}, drawn12 = 0, ghosts = 0, blur = 0, mirror = 0, skipped = {} }

function M.data(f)
  if not f then return nil end
  if f._fx4 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.battle.fx.Fx4Import").PATH)
    f._fx4 = ok and type(v) == "table" and v.seqs and v or false
  end
  return f._fx4 or nil
end

local function low()
  local P = package.loaded["src.colosseum.Platform"]
  if type(P) == "table" and type(P.isMobile) == "function" then local ok, v = pcall(P.isMobile); if ok and v then return true end end
  local ok, d = pcall(function() return require("src.colosseum.battle.fx.ParticleDraw1").density() end)
  return ok and d and d < 0.75
end

-- ---- value lists (kinds 8 / 9): from -> to over frames; frames -1 holds; past the last key: done ---------
function M.valueAt(keys, t)
  if not keys or #keys == 0 then return 0, false end
  local acc = 0
  for _, k in ipairs(keys) do
    local fr = k[3] or 0
    if fr < 0 then return k[1], true end
    if t < acc + fr then
      local u = fr > 0 and (t - acc) / fr or 1
      return k[1] + (k[2] - k[1]) * u, true
    end
    acc = acc + fr
  end
  local last = keys[#keys]
  return last[2], false
end

-- kind 12's size and strength at tick t of T (0x8013F80C)
function M.warpAt(c, t, scale)
  local T = math.max(1, c.time or 1)
  local f = math.min(1, t / T)
  local grow = c.grow or 0
  local size = (c.size or 0) * (scale or 1) * T
  if grow ~= 0 and f <= grow then size = size * (f / grow)
  else size = size * ((1 - f) / math.max(1e-6, 1 - grow)) end
  return size, (c.strength or 0) * (1 - f)
end

-- ---- pictures ---------------------------------------------------------------------------------------------
function M.picture(f, tex)
  if not (tex and tex.file) then return nil end
  f._fx4img = f._fx4img or {}
  local img = f._fx4img[tex.file]
  if img ~= nil then return img or nil end
  img = false
  local ok, bytes = pcall(function() return f.cache:read(tex.file) end)
  if ok and type(bytes) == "string" then
    local okD, rgba = pcall(require("src.colosseum.GxTexture").decode, bytes, 0, tex.w, tex.h, tex.fmt)
    if okD and type(rgba) == "string" and #rgba >= tex.w * tex.h * 4 then
      local okI, data = pcall(love.image.newImageData, tex.w, tex.h, "rgba8", rgba:sub(1, tex.w * tex.h * 4))
      if okI then img = love.graphics.newImage(data); img:setFilter("linear", "linear"); img:setWrap("repeat", "repeat") end
    end
  end
  f._fx4img[tex.file] = img
  return img or nil
end

-- ---- commands -----------------------------------------------------------------------------------------------
local function startCmd(app, s, r, c, t0)
  local k = c.kind
  M.stats.kinds[k] = (M.stats.kinds[k] or 0) + 1
  local e = { c = c, s = s, a = s.a, t0 = t0, kind = k, live = true }
  if k == 12 then
    local Place2 = package.loaded["src.colosseum.battle.fx.Place2"]
    local D2 = Place2 and Place2.data and Place2.data(app.f)
    e.scale = (D2 and Place2.scaleOf and Place2.scaleOf(D2, s.a, s.move, s.moveKind)) or 1
    e.joint = s.row and s.row.j and s.row.j[2]
    e.img = M.picture(app.f, c.tex)
    if not e.img then M.stats.skipped.noWarp = (M.stats.skipped.noWarp or 0) + 1 end
  elseif k == 5 then
    local m = c.model and M.modelOf(app.f, c.model)
    if not m then M.stats.skipped.noModel = (M.stats.skipped.noModel or 0) + 1; return nil end
    local Place2 = package.loaded["src.colosseum.battle.fx.Place2"]
    local D2 = Place2 and Place2.data and Place2.data(app.f)
    e.scale = (D2 and Place2.scaleOf and Place2.scaleOf(D2, s.a, s.move, s.moveKind)) or 1
    e.m = m
    e.joint = s.row and s.row.j and s.row.j[c.w30 or 0]
    e.flights = {}
  elseif k == 11 then
    local m = c.model and M.modelOf(app.f, c.model)
    if not m then M.stats.skipped.noModel = (M.stats.skipped.noModel or 0) + 1; return nil end
    local FA = require("src.colosseum.field.FieldActor")
    e.actor = FA.new(m, nil, 0, 0, 0, 0)
    -- +0x1C the clip (D+8, 0-based), +0x18 loop (D+0x10 = 1), at 0.5 a tick (0x8013FDD0)
    e.actor.clip = FA.clip(m, (c.w8 or 0) + 1) or false
    e.loop = (c.w10 or 0) == 1
    -- fx r8: the model's material clips (0x8013FF0C keeps the command while a joint clip plays OR, with
    -- none, while its material animation has not ended: 0x800EC1B0 / 0x800EC1C8) - SANDSTORM's sand
    -- screen has no joint clip, so round 4 ended it after one tick
    local ma = m.mesh and m.mesh.matAnim
    if ma and ma.doc and ma.doc.clips then
      local list, frames = {}, 0
      for i, cl in pairs(ma.doc.clips) do
        list[#list + 1] = i; list[#list + 1] = 0
        if (cl.frames or 0) > frames then frames = cl.frames end
      end
      if #list > 0 then e.matList, e.matFrames = list, frames end
    end
  elseif k == 1 then
    -- fx r5: Thunder's bolts (battle/fx/Bolt5; the record start puts the battler's joint for the record's
    -- slot in the object, 0x801D87B0 case 1: joint 0 = the model's position)
    local Bolt5 = require("src.colosseum.battle.fx.Bolt5")
    e.rnd = M.rng()
    e.bolt = Bolt5.start(c, e.rnd)
    if not e.bolt then M.stats.skipped.noBolts = (M.stats.skipped.noBolts or 0) + 1; return nil end
    local j = s.row and s.row.j and s.row.j[r.joint or 0]
    e.joint = j and j > 0 and j or nil
    e.img = M.picture(app.f, c.tex)
  elseif k == 9 or k == 8 then
    if not c.keys and c.value then
      -- mode 1: one value over the command's time in thirds (0x80137284: 0 -> v, v, v -> 0)
      local third = math.max(1, math.floor((c.time or 3) / 3))
      c.keys = { { 0, c.value, third }, { c.value, c.value, third }, { c.value, 0, third } }
    end
  else
    M.stats.skipped["kind" .. tostring(k)] = (M.stats.skipped["kind" .. tostring(k)] or 0) + 1
    return nil
  end
  M.stats.started = M.stats.started + 1
  return e
end

-- the battler's joint (or middle) in the world
local function jointPos(a, j)
  if a and j and j >= 0 then
    local ok, p = pcall(require("src.colosseum.battle.Cam36Battle").jointWorld, a, j)
    if ok and p then return p[1], p[2], p[3] end
  end
  return (a and a.x or 0), (a and a.y or 0) + SP.HEIGHT, (a and a.z or 0)
end

-- step one command to the sequence clock; returns alive
local function stepCmd(app, e, clock)
  local t = clock - e.t0
  if t < 0 then return true end
  if t > M.MAX_TICKS then return false end
  local c = e.c
  if e.kind == 12 then
    if t >= (c.time or 0) then return false end
    if not e.pos or c.follow then e.pos = { jointPos(e.a, e.joint) } end
    e.size, e.strength = M.warpAt(c, t, e.scale)
    return true
  elseif e.kind == 5 then
    return M.flightStep(e, t)
  elseif e.kind == 11 then
    -- shown while its clip plays (0x8013FF0C: a once clip ends the command; a looping one lasts while its
    -- sequence does)
    local a = e.actor
    local frames = type(a.clip) == "table" and a.clip.frames or 0
    local fr = t * 0.5
    if frames > 0 then
      if e.loop then fr = fr % frames elseif fr >= frames then return false end
    elseif M.R8 and (e.matFrames or 0) > 0 then
      -- fx r8: no joint clip - alive while the material animation plays (looped: while the sequence runs)
      local mf = e.matFrames
      if e.loop then e.matFrame = fr % mf elseif fr >= mf then return false else e.matFrame = fr end
    elseif not e.loop and t > 1 then return false end
    if e.matList then for i = 2, #e.matList, 2 do e.matList[i] = e.matFrame or fr end end
    a.frame = math.min(fr, math.max(0, frames - 0.001))
    e.shown = true
    return e.loop and (e.s.clock or 0) < (e.s.len or 0) or not e.loop

  elseif e.kind == 1 then
    -- the place is re-read every draw (0x80139934): the joint, or the model's position for joint 0
    if e.joint then e.pos = { jointPos(e.a, e.joint) }
    elseif e.a then e.pos = { e.a.x or 0, e.a.y or 0, e.a.z or 0 } end
    return require("src.colosseum.battle.fx.Bolt5").update(e.bolt, t, e.rnd)
  elseif e.kind == 9 or e.kind == 8 then
    local v, alive = M.valueAt(c.keys, t)
    e.value = v
    return alive
  end
  return false
end

local function release(e)
  local a = e.a
  if not a then return end
  if e.kind == 9 and a.fx4ghost == e then a.fx4ghost = nil end
  if e.kind == 8 and a.fx4mirror == e then a.fx4mirror = nil end
end

-- ---- kind 5: a model flown along random cubic paths (0x80138DE4 / 0x80139378 / 0x80139074) --------------------
-- c.f = D+0..0x24: scale min / range, end distance min / range, handle length min / range, y drift, rate, first
-- spread min / range; count (at most 32), fade start; the battler's motion-row joint slot (D+0x30).
-- RECONSTRUCTED: the random numbers (love.math.random for the game's 0x800E0BA0 / 0x800E0BE4).
local rnd = function() return love.math.random() end
local function randDir(half)
  local th, ph = 2 * math.pi * rnd(), (half and 0.5 or 1) * math.pi * rnd()
  local sp = math.sin(ph)
  return sp * math.cos(th), math.cos(ph), sp * math.sin(th)
end
local function randQuat()
  local x, y, z = randDir(false)
  local a = 2 * math.pi * rnd()
  local s = math.sin(a / 2)
  return { x * s, y * s, z * s, math.cos(a / 2) }
end
M.randDir, M.randQuat = randDir, randQuat
local function slerp(a, b, u)
  local d = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
  local bs = 1
  if d < 0 then d, bs = -d, -1 end
  local k0, k1
  if d > 0.9995 then k0, k1 = 1 - u, u
  else local th = math.acos(d); local sn = math.sin(th); k0, k1 = math.sin((1 - u) * th) / sn, math.sin(u * th) / sn end
  local q = { k0 * a[1] + k1 * bs * b[1], k0 * a[2] + k1 * bs * b[2], k0 * a[3] + k1 * bs * b[3], k0 * a[4] + k1 * bs * b[4] }
  local n = math.sqrt(q[1] ^ 2 + q[2] ^ 2 + q[3] ^ 2 + q[4] ^ 2)
  return { q[1] / n, q[2] / n, q[3] / n, q[4] / n }
end
-- the cubic (0x800E07E4): start +0x00, first handle +0x18, second handle +0x24, end +0x0C
function M.bezier(p0, h1, h2, p1, u)
  u = math.max(0, math.min(1, u))
  local v = 1 - u
  local a, b, c, d = v * v * v, 3 * u * v * v, 3 * u * u * v, u * u * u
  return a * p0[1] + b * h1[1] + c * h2[1] + d * p1[1], a * p0[2] + b * h1[2] + c * h2[2] + d * p1[2],
    a * p0[3] + b * h1[3] + c * h2[3] + d * p1[3]
end
local function addScaled(o, x, y, z, k) return { o[1] + x * k, o[2] + y * k, o[3] + z * k } end
local function newFlight(e, base)
  local f = e.c.f or {}
  local p = { u = 0 }
  p.scale = (rnd() * (f[2] or 0) + (f[1] or 1)) * (e.scale or 1)
  p.q0, p.q1 = randQuat(), randQuat()
  p.p0 = { base[1], base[2], base[3] }
  local x, y, z = randDir(false)
  p.h1 = addScaled(base, x, y, z, ((f[6] or 0) * rnd() + (f[5] or 0)) * p.scale)
  x, y, z = randDir(true)
  p.p1 = addScaled(base, x, y, z, ((f[4] or 0) * rnd() + (f[3] or 0)) * ((f[10] or 0) * rnd() + (f[9] or 1)) * p.scale)
  x, y, z = randDir(false)
  p.h2 = addScaled(p.p1, x, y, z, ((f[6] or 0) * rnd() + (f[5] or 0)) * p.scale)
  return p
end
local function nextSegment(e, p)
  local f = e.c.f or {}
  p.u = p.u - 1
  p.q0, p.q1 = p.q1, randQuat()
  local old1, old2 = p.p1, p.h2
  p.p0 = { old1[1], old1[2], old1[3] }
  local dx, dy, dz = old2[1] - old1[1], old2[2] - old1[2], old2[3] - old1[3]
  local n = math.sqrt(dx * dx + dy * dy + dz * dz)
  if n < 1e-6 then n = 1 end
  p.h1 = addScaled(p.p0, dx / n, dy / n, dz / n, -((f[6] or 0) * rnd() + (f[5] or 0)) * p.scale)
  local x, y, z = randDir(false)
  local len = ((f[4] or 0) * rnd() + (f[3] or 0)) * p.scale
  p.p1 = { p.p0[1] + x * len, p.p0[2] + y * len + (f[7] or 0), p.p0[3] + z * len }
  x, y, z = randDir(false)
  p.h2 = addScaled(p.p1, x, y, z, ((f[6] or 0) * rnd() + (f[5] or 0)) * p.scale)
end
-- a flight's world matrix (row-major 4 x 4): R(slerp) x scale, at the cubic's point
local function flightMatrix(p)
  local q = slerp(p.q0, p.q1, math.max(0, math.min(1, p.u)))
  local x, y, z, w = q[1], q[2], q[3], q[4]
  local s = p.scale
  local px, py, pz = M.bezier(p.p0, p.h1, p.h2, p.p1, p.u)
  p.pos = { px, py, pz }
  return { (1 - 2 * (y * y + z * z)) * s, 2 * (x * y - z * w) * s, 2 * (x * z + y * w) * s, px,
    2 * (x * y + z * w) * s, (1 - 2 * (x * x + z * z)) * s, 2 * (y * z - x * w) * s, py,
    2 * (x * z - y * w) * s, 2 * (y * z + x * w) * s, (1 - 2 * (x * x + y * y)) * s, pz,
    0, 0, 0, 1 }
end
M.flightMatrix = flightMatrix
function M.flightStep(e, t)
  local c = e.c
  local T = c.time or 0
  if t >= T then e.flights = {}; return false end
  local f = c.f or {}
  local n = math.min(32, math.max(0, c.count or 0))
  if not e.base then
    e.base = { jointPos(e.a, e.joint) }
    for i = 1, n do e.flights[i] = newFlight(e, e.base) end
  end
  local dt = t - (e.lastT or 0)
  e.lastT = t
  local fadeAt = c.fade or 0
  local speed = (f[8] or 0) * math.max(0, dt)
  if t < fadeAt and fadeAt > 0 then speed = speed * (2 - t / fadeAt) end
  e.alpha = (t >= fadeAt and T > fadeAt) and math.max(0, 1 - (t - fadeAt) / (T - fadeAt)) or 1
  local any = false
  for i, p in ipairs(e.flights) do
    if p and not p.dead then
      p.u = p.u + speed
      local guard = 0
      while p.u >= 1 and guard < 8 do nextSegment(e, p); guard = guard + 1 end
      p.W = flightMatrix(p)
      if p.pos[2] < 0 then p.dead = true else any = true end -- below the floor: gone (0x80138FB8)
    end
  end
  return any or t < 1
end

-- a command's model (FieldActor's loader); fx4's model textures join the cache's texture index once
function M.modelOf(f, rec)
  if not f._fx4texMerged then
    f._fx4texMerged = true
    local D = M.data(f)
    local idx = f.texCache and f.texCache.index
    if D and D.textures and idx and idx.textures then
      for h, t in pairs(D.textures) do if idx.textures[h] == nil then idx.textures[h] = t end end
    end
  end
  f._fx4models = f._fx4models or {}
  local m = f._fx4models[rec.file]
  if m == nil then
    local ok, mm = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
    m = ok and mm and mm.mesh and mm or false
    f._fx4models[rec.file] = m
  end
  return m or nil
end

-- the flights' actors this frame (lent to the battle's 3D pass)
function M.flightActors(list)
  local out = {}
  local FA = require("src.colosseum.field.FieldActor")
  for _, e in ipairs(live(list, 5)) do
    e.actors = e.actors or {}
    for i, p in ipairs(e.flights or {}) do
      if p.W and not p.dead then
        local a = e.actors[i]
        if not a then
          a = FA.new(e.m, nil, 0, 0, 0, 0)
          a.clip = FA.clip(e.m, 1) or false
          e.actors[i] = a
        end
        local W = p.W
        a.world = function() return W end
        a.frame = (type(a.clip) == "table" and a.clip.frames > 0) and (((e.lastT or 0) * 0.5) % a.clip.frames) or 0
        a.fade = e.alpha or 1
        out[#out + 1] = a
      end
    end
  end
  return out
end

-- after SeqPlayer1's own step: start the commands whose records started, step them, keep the sequence
-- playing while one runs (0x801DB3F8: a sequence plays while a record runs)
function M.afterUpdate(app, s, alive)
  if M.OFF then return alive end
  local D = M.data(app.f)
  local cmds = D and D.seqs and D.seqs[s.id]
  if not cmds then return alive end
  s.fx4 = s.fx4 or {}
  local clock = s.clock or 0
  for i, r in ipairs(s.def.recs) do
    if r.type == 4 and s.started[i] and s.fx4[i] == nil then
      local c = cmds[r.id]
      local e = c and startCmd(app, s, r, c, s.starts[i]) or false
      s.fx4[i] = e
    end
  end
  local any = false
  for _, e in pairs(s.fx4) do
    if e and e.live then
      local ok, live = pcall(stepCmd, app, e, clock)
      e.live = ok and live or false
      if e.live then
        any = true
        if e.kind == 9 and (e.c.screen or 0) == 0 then e.a.fx4ghost = e end
        if e.kind == 8 then e.a.fx4mirror = e end
      else release(e) end
    end
  end
  if any and (app.t - s.t0) <= SP.MAX_TIME then return true end
  return alive
end

-- every live command of a list of sequences
function live(list, kind)
  local out = {}
  for _, s in ipairs(list or {}) do
    for _, e in pairs(s.fx4 or {}) do if e and e.live and (not kind or e.kind == kind) then out[#out + 1] = e end end
  end
  return out
end
M.live = live

-- ---- drawing ---------------------------------------------------------------------------------------------
local warpShader
function M.warpShader()
  if warpShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
uniform Image frame;      // the battle's 3D picture (the screen copy)
uniform vec4 rect;        // the square's place on the canvas, in canvas uv: x0, y0, x1, y1
uniform vec2 texel;       // one copy texel (640 x 480) in canvas uv
uniform float strength;
vec4 effect(vec4 colour, Image warp, vec2 uv, vec2 screen)
{
    float i = Texel(warp, uv).r * 255.0 - 128.0;          // signed offsets (GXSetTevIndWarp)
    vec2 base = mix(rect.xy, rect.zw, uv);
    vec2 p = base + vec2(i, i) * strength * texel;          // s x (I - 128) texels in x and y
    return vec4(Texel(frame, clamp(p, vec2(0.0), vec2(1.0))).rgb, 1.0);
}
]])
    warpShader = ok and sh or false
    if not ok then M.lastError = "warp shader: " .. tostring(sh) end
  end
  return warpShader or nil
end

-- the distortions (kind 12), over the battle view before the particles
local function drawWarps(app, L, list)
  local cmds = live(list, 12)
  if #cmds == 0 or not app.canvas or not app.vp then return end
  local sh = M.warpShader()
  if not sh then return end
  local g = love.graphics
  local m = app.vp
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local function toScreen(x, y, z)
    local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
    local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
    local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
    if cw <= 1e-4 then return nil end
    return vx + (cx / cw * 0.5 + 0.5) * vw, vy + (0.5 - cy / cw * 0.5) * vh
  end
  g.push("all")
  g.setShader(sh)
  g.setBlendMode("replace", "premultiplied")
  sh:send("frame", app.canvas)
  sh:send("texel", { 1 / M.COPY_W, 1 / M.COPY_H })
  for _, e in ipairs(cmds) do
    if e.img and e.pos and (e.size or 0) > 0 then
      local x, y, z = e.pos[1], e.pos[2], e.pos[3]
      local sx, sy = toScreen(x, y, z)
      local ux, uy = toScreen(x, y + e.size, z)
      if sx and ux then
        local r = math.abs(uy - sy)
        if r >= 1 then
          local x0, y0 = sx - r, sy - r
          sh:send("rect", { (x0 - vx) / vw, (y0 - vy) / vh, (x0 + 2 * r - vx) / vw, (y0 + 2 * r - vy) / vh })
          sh:send("strength", e.strength or 0)
          g.draw(e.img, x0, y0, 0, 2 * r / e.img:getWidth(), 2 * r / e.img:getHeight())
          M.stats.drawn12 = M.stats.drawn12 + 1
        end
      end
    end
  end
  g.pop()
end

-- the motion blur (kind 9, screen 1): last frame's picture over this one at the value
local function drawBlur(app, L, list)
  local v = 0
  for _, e in ipairs(live(list, 9)) do if (e.c.screen or 0) ~= 0 and (e.value or 0) > v then v = e.value end end
  local cv = app.canvas
  if v <= 0 or not cv then app.fx4prev = nil; return end
  local g = love.graphics
  local w, h = cv:getDimensions()
  local prev = app.fx4prev
  if prev and (prev:getWidth() ~= w or prev:getHeight() ~= h) then prev = nil end
  if prev then
    g.push("all")
    g.setBlendMode("alpha")
    g.setColor(1, 1, 1, math.min(1, v))
    g.draw(prev, L.view.x, L.view.y, 0, L.view.w / w, L.view.h / h)
    g.pop()
    M.stats.blur = M.stats.blur + 1
  end
  -- the copy for the next frame: this frame as shown (the 3D picture with the blur over it)
  local nxt = app.fx4next
  if not nxt or nxt:getWidth() ~= w or nxt:getHeight() ~= h then nxt = love.graphics.newCanvas(w, h, { dpiscale = 1 }) end
  g.push("all")
  g.setCanvas(nxt)
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.draw(cv, 0, 0)
  if prev then g.setBlendMode("alpha"); g.setColor(1, 1, 1, math.min(1, v)); g.draw(prev, 0, 0) end
  g.setCanvas()
  g.pop()
  app.fx4next, app.fx4prev = prev, nxt
end

-- kind 11: the model just in front of the camera, scaled to fill the view (0x8013FF0C: at the eye + forward x
-- near x 1.1, scale (2 d tan(fov / 2) x aspect, 2 d tan(fov / 2), 0) over the model's own size). Drawn here as
-- the model's x / y extent (its bounding box, RECONSTRUCTED for the model's +0x28 / +0x2C) mapped onto the view,
-- in front of the 3D picture; its particle generator (+0x1E) is not started.
-- fx r8: the overlays are drawn after the battle's 3D canvas is on the screen (no canvas bound). There
-- CmdlMesh's GX cull mapping (right for canvases, flipY -1) culled the plane's front faces: SANDSTORM's sand
-- screen was never seen (same cause as STORY r49's round card). They are now drawn into a canvas of their own
-- (cleared clear, its own depth, the graphics frame's scene state set aside), then put over the view; with
-- no canvas possible the cull mapping is swapped for the screen draw. The model's material clips run at the
-- command's own clock (0.5 a tick), as the game's joint / material animation of the command object.
M.OWN_CANVAS = true
M.R8 = true -- false: round 4's overlay (one tick, culled on the screen) for before / after pictures
local function drawOverlay(e, L, inCanvas)
  local g = love.graphics
  local a, rec = e.actor, e.c.model
  local w, h = rec.bmax[1] - rec.bmin[1], rec.bmax[2] - rec.bmin[2]
  if not (w > 1e-4 and h > 1e-4) then return end
  local cx, cy = (rec.bmin[1] + rec.bmax[1]) / 2, (rec.bmin[2] + rec.bmax[2]) / 2
  local sx, sy = 2 / w, 2 / h
  -- clip space straight from the model: x, y over the view, z flat in front
  local vp = { sx, 0, 0, -cx * sx,  0, sy, 0, -cy * sy,  0, 0, 0, -1,  0, 0, 0, 1 }
  a.world = function() return { 1, 0, 0, 0,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1 } end
  g.push("all")
  g.setScissor(L.view.x, L.view.y, L.view.w, L.view.h)
  local tx, ty = L.view.x + L.view.w / 2, L.view.y + L.view.h / 2
  -- the model's clip space onto the view rectangle
  local cv = g.getCanvas()
  local W, H = g.getDimensions()
  if cv then W, H = cv:getDimensions() end
  local kx, ky = L.view.w / W, L.view.h / H
  local ox, oy = (tx / W) * 2 - 1, 1 - (ty / H) * 2
  local P = { kx, 0, 0, ox,  0, ky, 0, oy,  0, 0, 1, 0,  0, 0, 0, 1 }
  local MM = require("src.colosseum.render.ModelMesh")
  local CMm = require("src.colosseum.render.CmdlMesh")
  local MA = package.loaded["src.colosseum.models.MatAnim"]
  local cm = a.m and a.m.mesh
  local oSwap, oPosed = CMm.cullSwap, MA and MA.posed
  if not cv and M.R8 then CMm.cullSwap = not oSwap end
  if MA and cm and e.matList and M.R8 then
    MA.posed = function(m2, ...) if m2 == cm then MA.apply(cm, e.matList); return end return oPosed(m2, ...) end
    pcall(MA.apply, cm, e.matList)
  end
  local ok, err = pcall(a.draw, a, MM.mul4(P, vp), { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }, { flipY = cv and -1 or 1, texMatrix = true })
  CMm.cullSwap = oSwap
  if MA and oPosed then MA.posed = oPosed end
  if not ok then M.lastError = tostring(err) end
  g.pop()
  M.stats.overlays = (M.stats.overlays or 0) + 1
  if inCanvas then M.stats.overlaysOwn = (M.stats.overlaysOwn or 0) + 1 end
end

local function drawOverlays(app, L, list)
  local cmds = live(list, 11)
  local draw = {}
  for _, e in ipairs(cmds) do
    local rec = e.c.model
    if e.actor and e.shown and rec and rec.bmin and rec.bmax then draw[#draw + 1] = e end
  end
  if #draw == 0 then return end
  local g = love.graphics
  if M.R8 and M.OWN_CANVAS and not g.getCanvas() and g.newCanvas then
    local w, h = math.max(1, math.floor(L.view.w)), math.max(1, math.floor(L.view.h))
    local cv = M._ovCanvas
    if not cv or cv:getWidth() ~= w or cv:getHeight() ~= h then
      if cv then pcall(cv.release, cv) end
      local okC, c2 = pcall(g.newCanvas, w, h, { dpiscale = 1 })
      cv = okC and c2 or nil
      M._ovCanvas = cv
    end
    if cv then
      local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
      local oFrame = type(Gfx) == "table" and Gfx.frame or nil
      if oFrame then Gfx.frame = nil end
      g.push("all")
      g.setCanvas({ cv, depth = true })
      g.clear(0, 0, 0, 0, true, 1)
      local inner = { view = { x = 0, y = 0, w = w, h = h } }
      local ok, err = pcall(function() for _, e in ipairs(draw) do drawOverlay(e, inner, true) end end)
      g.setCanvas()
      g.pop()
      if type(Gfx) == "table" and oFrame then Gfx.frame = oFrame end
      if not ok then M.lastError = tostring(err) end
      g.push("all")
      -- the 3D pass's state (its shader, depth test, scissor) must not touch the plain composite
      g.setShader()
      if g.setDepthMode then g.setDepthMode() end
      g.setScissor()
      g.setBlendMode("alpha", "premultiplied")
      g.setColor(1, 1, 1, 1)
      g.draw(cv, L.view.x, L.view.y, 0, L.view.w / w, L.view.h / h)
      g.pop()
      M.stats.overlayComposites = (M.stats.overlayComposites or 0) + 1
      return
    end
  end
  for _, e in ipairs(draw) do drawOverlay(e, L, false) end
end

-- fx r8: drawn after the sequences' particles (MoveFx1's pass): the model sits in front of everything (near x
-- 1.1), particles included; round 4 drew it before them (preDraw)
function M.drawOverlaysPass(app, L, list)
  if M.OFF or not (L and L.view) then return end
  local ok, err = pcall(drawOverlays, app, L, list)
  if not ok then M.lastError = tostring(err) end
end

-- kind 1 (fx r5): Thunder's bolts over the 3D picture (additive), battle/fx/Bolt5
local function drawBolts(app, L, list)
  local cmds = live(list, 1)
  if #cmds == 0 or not app.vp then return end
  local Bolt5 = require("src.colosseum.battle.fx.Bolt5")
  for _, e in ipairs(cmds) do
    if e.bolt and e.pos then Bolt5.draw(e.bolt, e.img, e.pos[1], e.pos[2], e.pos[3], app.vp, L.view) end
  end
end

-- a 0..1 random source for a command (the game's rand; love's generator when there, else math.random)
function M.rng()
  if love and love.math and love.math.newRandomGenerator then
    local g = love.math.newRandomGenerator(M.SEED or os.time())
    return function() return g:random() end
  end
  return math.random
end

-- once a frame, before the first sequence's particles (MoveFx1 draws them after the 3D picture)
function M.preDraw(app, L, list)
  if M.OFF or not L or not L.view then return end
  local t0 = love.timer.getTime()
  M.preDrawInner(app, L, list)
  local ms = (love.timer.getTime() - t0) * 1000
  if ms > (M.stats.maxPreMs or 0) then M.stats.maxPreMs = ms end
end
function M.preDrawInner(app, L, list)
  local ok, err = pcall(drawWarps, app, L, list)
  if not ok then M.lastError = tostring(err) end
  ok, err = pcall(drawBlur, app, L, list)
  if not ok then M.lastError = tostring(err) end
  ok, err = pcall(drawBolts, app, L, list)
  if not ok then M.lastError = tostring(err) end
end

-- ---- the battler's own draw: afterimages (kind 9 screen 0), the mirror (kind 8) ----------------------------
local mirrorShaders = {}
local MIRROR_PIXEL = [[
#ifdef PIXEL
uniform mat3 viewRot;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 vn = normalize(viewRot * normalize(vNormal));
    vec2 suv = vec2(vn.x * 0.5 + 0.5, 0.5 - vn.y * 0.5);   // GX reflection texgen (HSD TObj coord REFLECTION)
    return vec4(Texel(tex, suv).rgb, colour.a);
}
#endif
]]
local function mirrorShader(skin)
  local key, src
  if skin and skin.mode == "gpu" then
    local CS = require("src.colosseum.render.CmdlSkin")
    local b = CS.bucketFor(skin.np)
    if not b then return nil end
    key = b
    src = CS.VERTEX:gsub("NBONES", tostring(b * 3)) .. MIRROR_PIXEL
  else
    key = "static"
    src = require("src.colosseum.render.CmdlMesh").VERTEX .. MIRROR_PIXEL
  end
  if mirrorShaders[key] == nil then
    local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(src))
    mirrorShaders[key] = ok and sh or false
    if not ok then M.lastError = "mirror shader: " .. tostring(sh) end
  end
  return mirrorShaders[key] or nil
end

-- the reflection pass over an already drawn (posed) actor
local function drawMirror(a, vp, view, value, src)
  local cm = a.m and a.m.mesh
  if not (cm and cm.mesh and src) then return end
  local MM = require("src.colosseum.render.ModelMesh")
  local sh = mirrorShader(cm.skin)
  if not sh then return end
  local g = love.graphics
  local w = a:world()
  local mvp = MM.mul4(vp, w)
  local mv = MM.mul4(view, w)
  g.push("all")
  g.setShader(sh)
  if cm.skin then cm.skin:send(sh) end
  sh:send("viewProj", "row", { { mvp[1], mvp[2], mvp[3], mvp[4] }, { mvp[5], mvp[6], mvp[7], mvp[8] },
    { mvp[9], mvp[10], mvp[11], mvp[12] }, { mvp[13], mvp[14], mvp[15], mvp[16] } })
  sh:send("flipY", -1)
  sh:send("viewRot", "row", { { mv[1], mv[2], mv[3] }, { mv[5], mv[6], mv[7] }, { mv[9], mv[10], mv[11] } })
  local r, gg, b, al = g.getColor()
  g.setColor(1, 1, 1, al * math.max(0, math.min(1, value)))
  g.setBlendMode("alpha")
  g.setDepthMode("lequal", false)
  cm.mesh:setTexture(src)
  for _, p in ipairs(cm.parts or {}) do
    if not p.translucent then
      cm.mesh:setDrawRange(p.first, p.count)
      g.draw(cm.mesh)
    end
  end
  cm.mesh:setDrawRange()
  g.pop()
  M.stats.mirror = M.stats.mirror + 1
end

local function wrapActor(app, a)
  if a._fx4Wrapped then return end
  a._fx4Wrapped = true
  local od = a.draw
  a.draw = function(me, vp, view, opts, ...)
    local gh = not M.OFF and me.fx4ghost
    local tg = love.timer.getTime()
    if gh and type(me.clip) == "table" and (gh.value or 0) > 0 then
      -- AFTERIMAGES (0x8013DE6C): the last N ticks' clip frames (0.5 a tick), alpha 0.5 (k / N)^2
      local rate = require("src.colosseum.battle.fx.MotionRate1").RATE or 0.5
      local f = me.frame or 0
      local N = math.floor(60 * gh.value + 0.5)
      if f - rate * N < 0 then N = math.floor(f / rate) end
      if N > 0 then
        local cap = low() and M.MAX_GHOSTS_LOW or M.MAX_GHOSTS
        local stepK = math.max(1, math.ceil(N / cap))
        local g = love.graphics
        local r, gg, b, al = g.getColor()
        -- the budget keeps the newest ghosts (the visible end of the ramp), drawn oldest first
        local ks = {}
        for k = N, 1, -stepK do table.insert(ks, 1, k) end
        -- a ghost is a material with alpha below 1 (0x800DF21C): drawn as XLU - no depth writes, no cut-out
        local parts = me.m and me.m.mesh and me.m.mesh.parts or {}
        local saved = {}
        for i, p in ipairs(parts) do saved[i] = p.translucent; p.translucent = true end
        for _, k in ipairs(ks) do
          me.frame = f - rate * (N - k + 1)
          g.setColor(r, gg, b, al * 0.5 * (k / N) * (k / N))
          local ok, err = pcall(od, me, vp, view, opts, ...)
          if not ok then M.lastError = tostring(err) end
          M.stats.ghosts = M.stats.ghosts + 1
        end
        for i, p in ipairs(parts) do p.translucent = saved[i] end
        me.frame = f
        g.setColor(r, gg, b, al)
      end
    end
    local gms = (love.timer.getTime() - tg) * 1000
    if gms > (M.stats.maxGhostMs or 0) then M.stats.maxGhostMs = gms end
    local res = od(me, vp, view, opts, ...)
    local mi = not M.OFF and me.fx4mirror
    if mi and (mi.value or 0) > 0 and app.fx4mirrorSrc then
      local tm = love.timer.getTime()
      local ok, err = pcall(drawMirror, me, vp, view, mi.value, app.fx4mirrorSrc)
      if not ok then M.lastError = tostring(err) end
      local mms = (love.timer.getTime() - tm) * 1000
      if mms > (M.stats.maxMirrorMs or 0) then M.stats.maxMirrorMs = mms end
    end
    return res
  end
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if M._installed then return end
  M._installed = true
  local oUpdate = SP.update
  function SP.update(app, s, ...)
    local alive = oUpdate(app, s, ...)
    local ok, r = pcall(M.afterUpdate, app, s, alive)
    if ok then return r end
    M.lastError = tostring(r)
    return alive
  end
  local oDraw = SP.draw
  function SP.draw(app, s, L, ui, ...)
    if app and app.fx4frame ~= app.t then
      app.fx4frame = app.t
      M.preDraw(app, L, app.fx1seqs)
    end
    return oDraw(app, s, L, ui, ...)
  end
  local oDraw3d = BA.draw3d
  function BA:draw3d(L, ...)
    -- the mirror's source: last frame's 3D picture (copied, the canvas is drawn into again)
    local mirrors = not M.OFF and #live(self.fx1seqs, 8) > 0
    if mirrors and self.canvas then
      local w, h = self.canvas:getDimensions()
      local src = self.fx4mirrorSrc
      if not src or src:getWidth() ~= w or src:getHeight() ~= h then src = love.graphics.newCanvas(w, h, { dpiscale = 1 }) end
      love.graphics.push("all")
      love.graphics.setCanvas(src)
      love.graphics.setBlendMode("replace", "premultiplied")
      love.graphics.draw(self.canvas, 0, 0)
      love.graphics.setCanvas()
      love.graphics.pop()
      self.fx4mirrorSrc = src
    elseif not mirrors then
      self.fx4mirrorSrc = nil
    end
    -- a command whose sequence was dropped (MAX_TIME, a battle's end) leaves no afterimage / mirror behind
    local on = {}
    for _, e in ipairs(live(self.fx1seqs)) do on[e] = true end
    for _, a in pairs(self.actors or {}) do
      if a then
        if a.fx4ghost and not on[a.fx4ghost] then a.fx4ghost = nil end
        if a.fx4mirror and not on[a.fx4mirror] then a.fx4mirror = nil end
        if a.fx4ghost or a.fx4mirror then wrapActor(self, a) end
      end
    end
    -- kind 5's flying models draw in the battle's own 3D pass: lent to the trainers' list for the draw only
    local lent = {}
    if not M.OFF and self.trainers then
      local ok, list = pcall(M.flightActors, self.fx1seqs)
      if ok then for i, a in ipairs(list) do local k = "fx4flight" .. i; self.trainers[k] = a; lent[#lent + 1] = k end end
    end
    local r = oDraw3d(self, L, ...)
    for _, k in ipairs(lent) do self.trainers[k] = nil end
    return r
  end
end

return M
