-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RANGER round 3 (COLOSSEUM_PLUS.md 49.8, tag "-- ranger3"): the RANGER OBSTACLES - the field obstacle kinds
-- no HM crosses, only a ranger call (or a party POKeMON that knows one of the call's moves, RangerCalls `moves`):
--   relay  a DEAD MACHINE (a gate motor, a lift's winch, a pump, a signal mast's generator): SPARK powers it. It stays
--          solid (a machine); powering it sets its `flag` (for good), which opens what is wired to it - any gate whose
--          `when` is that flag, or the ids in `opens` (gates opened at once) - and gives its `item` once.
--   jet    a BURST PIPE spraying a water column across a way: it blocks until FREEZE plugs it with ice (then the ice
--          cap is floor); `flag` keeps it frozen, `item` once.
-- Data: { id, kind = "relay" | "jet", x, y, z, f?, r? (block radius), piece? (the machine / pipe: a library piece),
--   flag?, opens? = { gate ids }, item?, n?, look?, doneLook?, when? }. hm/HmObstacles calls makeActor / update / script
-- (one anchored line each, "-- ranger3"). The water column and the ice cap are original code-built models (HmModels'
-- builder, as the vents' steam of hm/HmGym11); the pieces are the asset library's. No disc data.

local Calls = require("src.colosseum.plus.ranger.RangerCalls")

local M = {}
M.KINDS = { relay = true, jet = true }
M.R = { relay = 10, jet = 12 }
M.PIECE = { relay = "cipher_lab.generator", jet = "under.pipe_elbow" }
M.stats = { built = 0, powered = 0, frozen = 0, partyUses = 0 }
-- ranger4: `bramble` = a DRY THORN THICKET (or a deadwood barricade) across a way: BURN (MAGCARGO, or a party POKeMON that
-- knows a fire move) burns it away - the thicket goes, a scorched ash patch stays (floor); `flag` keeps it burnt, `item` once.
M.KINDS.bramble, M.R.bramble, M.PIECE.bramble = true, 12, "ranger2.bramble" -- (r 12 ~ the outer canes; walked into, Wes stops ~17 u from the centre - inside A's reach, HmObstacles.facing's default radius 8 + 15 = 23)
M.NS = { relay = "ranger3", jet = "ranger3", bramble = "ranger4" }              -- the kind's text namespace
M.MOVE = { relay = "an electric move", jet = "an ice move", bramble = "a fire move" }
M.stats.burnt = 0

local sin, cos = math.sin, math.cos

local function flagSet(st, fl)
  local s = st.session and st.session.store
  if not (s and fl) then return false end
  local ok, v = pcall(s.flag, s, fl)
  return ok and v == true
end

-- code-built models (cached per room, HmGym11's way)
local function ownModel(field, key, build)
  local Models = require("src.colosseum.plus.hm.HmModels")
  if field.hmModelsRoom ~= field.room then field.hmModels = nil; field.hmModelsRoom = field.room end
  field.hmModels = field.hmModels or {}
  local m = field.hmModels[key]
  if m then return m end
  local B = Models.buf()
  build(B, Models)
  local lo, hi = Models.bounds(B)
  local mesh, why = Models.mesh(B, true)
  m = { rec = { file = "plus_hm:" .. key, name = "plus_hm:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS },
    mesh = mesh, err = why, clips = {}, speeds = {}, tris = B.n / 36 }
  field.hmModels[key] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2
  return m
end
-- the burst: a white-blue water column with spray bands, a splash ring where it lands
function M.sprayModel(field, r)
  r = r or 12
  return ownModel(field, "rg3_spray/" .. r, function(B, Models)
    Models.prism(B, 0, 0, 0, 2.2, r * 0.9, r * 1.15, { 205, 232, 250, 150 }, 12)              -- the splash ring
    Models.prism(B, 0, 0, 1, 30, r * 0.28, r * 0.42, { 150, 200, 238, 205 }, 9)               -- the core
    for i = 0, 3 do Models.prism(B, 0, 0, 4 + i * 7, 12 + i * 7, r * (0.45 + i * 0.1), r * (0.6 + i * 0.12), { 228, 244, 255, 110 }, 9, i * 0.5) end
    Models.prism(B, 0, 0, 30, 36, r * 0.55, r * 0.95, { 236, 248, 255, 90 }, 9, 0.2)          -- the crown
  end)
end
-- ranger4: what a burnt bramble leaves: a flat scorch of ash with charred stubs and a few glowing embers (floor)
function M.ashModel(field, r)
  r = r or 14
  return ownModel(field, "rg4_ash/" .. r, function(B, Models)
    Models.prism(B, 0, 0, 0, 0.35, r * 1.05, r * 0.95, { 46, 40, 36, 235 }, 11)            -- the scorch
    Models.prism(B, 0, 0, 0.35, 0.7, r * 0.7, r * 0.6, { 70, 64, 58, 230 }, 9, 0.3)         -- grey ash
    for i = 0, 5 do
      local ang = i * 1.9 + 0.4
      local d = r * (0.25 + (i % 3) * 0.2)
      Models.prism(B, math.cos(ang) * d, math.sin(ang) * d, 0.5, 2.4 + (i % 2) * 1.6, 0.55, 0.3, { 30, 26, 24, 255 }, 5, i * 0.7) -- charred stubs
    end
    for i = 0, 3 do
      local ang = i * 2.6 + 1.1
      Models.prism(B, math.cos(ang) * r * 0.45, math.sin(ang) * r * 0.45, 0.6, 0.95, 0.9, 0.5, { 236, 112, 40, 255 }, 5) -- embers
    end
  end)
end

-- the plug: a faceted ice cap over the pipe's mouth (low: Wes walks over it)
function M.iceModel(field, r)
  r = r or 12
  return ownModel(field, "rg3_ice/" .. r, function(B, Models)
    Models.prism(B, 0, 0, 0, 3, r * 0.8, r * 0.62, { 196, 228, 248, 235 }, 7)
    Models.prism(B, 0, 0, 3, 7, r * 0.5, r * 0.16, { 214, 240, 255, 225 }, 7, 0.4)
    Models.prism(B, r * 0.35, -r * 0.2, 2, 9, r * 0.18, r * 0.04, { 230, 246, 255, 220 }, 5, 0.9)
  end)
end

local function setBlock(st, o)
  if not (st.coll and st.coll.setDyn) then return end
  local on = o.alive and not o.done and (o.kind == "jet" or o.kind == "bramble") or (o.kind == "relay" and o.alive) -- ranger4: a bramble blocks until burnt
  st.coll:setDyn("rg_" .. o.id, on and { x = o.x, z = o.z, r = o.def.r or M.R[o.kind] } or nil)
  o._rgColl = st.coll
end

-- HmObstacles.makeActor: true = handled (our kinds)
function M.makeActor(st, o)
  if o.def and o.def.noA then o.fixed = true end -- ranger4: `noA` = never "in front" for A (RS8's beacons: a quest trigger before them lights them)
  if not M.KINDS[o.kind] then return false end
  local f = st.f
  o.done = flagSet(st, o.def.flag) or o.done or false
  if o.done then o.fixed = true; o.instant = true end -- ranger4: (a bramble burnt before: no shrink on entry)
  local m
  pcall(function()
    local content = st.session and st.session.watcher and st.session.watcher.content
    local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, o.def.piece or M.PIECE[o.kind], tonumber(o.def.scale) or 1, content)
    if pm and pm.mesh then m = pm end
  end)
  if m then
    local FA = require("src.colosseum.field.FieldActor")
    local a = FA.new(m, nil, o.x, o.y, o.z, o.def.f or 0)
    a.radius = 0
    if f.coll and f.coll.floorAt then
      local ok, y = pcall(f.coll.floorAt, f.coll, o.x, o.z, (o.y or 0) + 10, 30)
      if ok and y then a.y, o.y = y, y end
    end
    a.hmObstacle = o
    o.actor = a
  else o.err = "no piece " .. tostring(o.def.piece or M.PIECE[o.kind]) end
  setBlock(st, o)
  M.stats.built = M.stats.built + 1
  return true
end

local function listActor(f, a)
  for _, x in ipairs(f.npcs) do if x == a then return end end
  f.npcs[#f.npcs + 1] = a
end
local function extra(o, which, model, x, y, z)
  if o[which] or not (model and model.mesh) then return o[which] end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(model, nil, x, y, z, 0)
  a.radius = 0
  a.hmObstacle = o
  o[which] = a
  return a
end

-- the jet's mouth (the pipe's end: `mouth` offset along its facing, default its spot)
local function mouth(o)
  local d = o.def.mouth or 0
  local r = math.rad(o.def.f or 0)
  return o.x + sin(r) * d, o.z + cos(r) * d
end

-- per frame (HmObstacles.update)
function M.update(session, f, st, dt)
  for _, o in ipairs(st.list) do
    -- ranger4: a noA obstacle's actor reads as a prop to A (ObjectPrompts.pressTrigger refuses while a non-prop actor is in
    -- front: played g3 - RS8's beacon lamps swallowed their own triggers' A)
    if o.def and o.def.noA and o.actor and o.actor.plusKind == nil then o.actor.plusKind = "props" end
    if M.KINDS[o.kind] then
      if o._rgColl ~= st.coll then setBlock(st, o) end -- (a battle rebuilt the room's collision)
      if o.kind == "jet" then
        local mx, mz = mouth(o)
        o.t = (o.t or 0) + dt
        local sp = extra(o, "spray", M.sprayModel(f, o.def.r or M.R.jet), mx, o.y, mz)
        if sp then
          listActor(f, sp)
          sp.hidden = o.done
          sp.facing = (sp.facing or 0) + dt * 140                    -- the column churns
          sp.y = o.y + math.abs(sin(o.t * 7.3)) * 1.6 - 0.8           -- and surges
        end
        if o.done then
          local ice = extra(o, "ice", M.iceModel(f, o.def.r or M.R.jet), mx, o.y, mz)
          if ice then listActor(f, ice); ice.hidden = false end
        end
      elseif o.kind == "bramble" then -- ranger4: the thicket collapses into its flames on the burn (sinks ~0.7 s), then only the ash patch stays
        local a = o.actor
        if o.done then
          o.burnT = (o.burnT or 0) + dt
          if a then
            local k = o.instant and 0 or math.max(0, 1 - o.burnT / 0.7)
            a.y = (o.y or 0) - (1 - k) * 16
            a.hidden = k <= 0
          end
          local ash = extra(o, "ash", M.ashModel(f, o.def.r or M.R.bramble), o.x, o.y, o.z)
          if ash then listActor(f, ash); ash.hidden = false end
        end
      end
    end
  end
end

-- the work: power / freeze (the call's hit frame, or a party POKeMON's)
function M.complete(st, o, session)
  if o.done then return false end
  o.done, o.fixed = true, true
  local store = session and session.store
  if o.def.flag and store then pcall(store.setFlag, store, o.def.flag, true) end
  if o.kind == "relay" then
    M.stats.powered = M.stats.powered + 1
    local HO = require("src.colosseum.plus.hm.HmObstacles")
    for _, gid in ipairs(o.def.opens or {}) do local g = st.byId[gid]; if g and g.kind == "gate" then g.bySwitch = true; pcall(HO.setGate, st, g, true) end end
  elseif o.kind == "bramble" then M.stats.burnt = M.stats.burnt + 1 -- ranger4
  else
    M.stats.frozen = M.stats.frozen + 1
  end
  setBlock(st, o)
  return true
end

-- the work's particles into HmAnim's list after its hit: SPARK = yellow sparks crawling over the machine, FREEZE = an
-- icy burst and frost motes
function M.burst(a, o)
  if not a then return end
  local P = a.parts or {}
  local x, y, z = o.x, (o.y or 0), o.z
  if o.kind == "jet" then x, z = mouth(o) end
  if o.kind == "bramble" then -- ranger4: BURN - flames licking up through the thicket, sparks, then grey smoke
    for i = 1, 30 do
      local ang = i * 2.399
      local d = (i % 5) * 2.6
      if i <= 20 then
        P[#P + 1] = { x = x + cos(ang) * d, y = y + 1 + (i % 4) * 2, z = z + sin(ang) * d, vx = cos(ang) * 4, vy = 22 + (i * 7 % 26), vz = sin(ang) * 4,
          look = "fire", s = 2.6 + (i % 3) * 0.9, c = (i % 3 == 0) and { 1, 0.9, 0.4 } or ((i % 3 == 1) and { 1, 0.55, 0.12 } or { 0.92, 0.3, 0.08 }), life = 0.55 + (i % 4) * 0.08 }
      else
        P[#P + 1] = { x = x + cos(ang) * 4, y = y + 10, z = z + sin(ang) * 4, vx = cos(ang) * 3, vy = 14, vz = sin(ang) * 3,
          s = 4 + (i % 3), c = { 0.42, 0.4, 0.38 }, life = 1.0, dust = true }
      end
    end
    a.parts = P
    return
  end
  for i = 1, 22 do
    local ang = i * 2.399
    if o.kind == "relay" then
      P[#P + 1] = { x = x + cos(ang) * 4, y = y + 6 + (i % 5) * 3, z = z + sin(ang) * 4, vx = cos(ang) * (18 + i % 7 * 4), vy = 30 + (i * 11 % 40), vz = sin(ang) * (18 + i % 7 * 4),
        look = "spark", s = 1.4 + (i % 3) * 0.7, c = (i % 3 == 0) and { 1, 1, 0.85 } or { 1, 0.86, 0.2 }, life = 0.45 + (i % 4) * 0.08 }
    else
      P[#P + 1] = { x = x + cos(ang) * 3, y = y + 2 + (i % 6) * 4, z = z + sin(ang) * 3, vx = cos(ang) * (10 + i % 5 * 5), vy = 6 + (i % 4) * 3, vz = sin(ang) * (10 + i % 5 * 5),
        look = "frost", s = 2 + (i % 3), c = (i % 2 == 0) and { 0.86, 0.95, 1 } or { 0.62, 0.84, 1 }, life = 0.9, dust = true } -- cpfxp1: look (spark, fire above too)
    end
  end
  a.parts = P
end

-- the obstacle's script (HmObstacles.script asks first): nil = not ours
function M.script(session, f, st, o)
  if not M.KINDS[o.kind] then return nil end
  return function(p)
    local kind = o.kind
    local ns = M.NS[kind] or "ranger3" -- ranger4: the bramble's lines are ns ranger4
    if o.done then p.say(o.def.doneLook or (ns .. "." .. kind .. "_done_look")); return end
    p.say(o.def.look or (ns .. "." .. kind .. "_look"))
    local c = Calls.forKind(kind)
    local shop = f and f.scripts and f.scripts.shop
    local party = shop and shop.st and shop.st.party or {}
    local m = Calls.partyCan(c, party)
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    if m then
      local mon = tostring(m.name)
      if not p.yesno(ns .. "." .. kind .. "_party_ask", { mon = mon }) then return end
      M.stats.partyUses = M.stats.partyUses + 1
      local a = Anim.start(f, m, { o.x, o.y or 0, o.z }, "push")
      p.wait(Anim.HIT_AT)
      M.complete(st, o, session); M.burst(a, o)
      p.wait(Anim.DURATION - Anim.HIT_AT)
      Anim.stop()
      M.after(p, o, mon)
      return
    end
    local RC = require("src.colosseum.plus.ranger.RangerCall")
    if RC.offer(session, f, st, o, p, { ok = false, why = "no_mon" }, M.MOVE[kind]) then return end -- ranger4: M.MOVE
    p.say(ns .. "." .. kind .. "_needs")
    RC.hint(session, f, p, o)
  end
end

-- the lines after the work (+ the machine's item, once: the flag makes it once)
function M.after(p, o, mon)
  p.say((M.NS[o.kind] or "ranger3") .. "." .. o.kind .. "_fixed", { mon = mon }) -- ranger4: M.NS
  if o.def.item then p.giveItem(o.def.item, o.def.n or 1) end
end

return M
