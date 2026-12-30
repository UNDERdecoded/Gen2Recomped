-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 1): library pieces as + PROPS in the field (COLOSSEUM_PLUS.md 17).
--
-- A room's prop names a piece instead of a model:
--   props = { { id = "palm1", piece = "phenac.palm_planter", x, y, z, f = deg, scale = s?, coll = <shape>? } }
-- PlusField asks here for the model (one "-- assets1" line in P:modelFor) and, once the actor exists,
-- for its collision (one line in P:inject). Shapes (assets/Pieces.collision): a cylinder becomes the
-- actor's own radius (the field's actor push); a BOX goes to the room's dynamic colliders (HmGround's
-- collision, or a disc room's collision wrapped by HmGround.proxy, as the obstacles do); "none" makes
-- the prop walk-through. P.tick keeps the boxes registered when the room's collision is rebuilt.

local Pieces = require("src.colosseum.plus.assets.Pieces")

local M = {}
M.state = { coll = nil, boxes = {}, room = nil }
M.stats = { models = 0, failed = 0, boxes = 0 }

-- the model for a + prop with `piece` -> m, nil, why (PlusField.modelFor's shape)
function M.model(plusField, f, e)
  local content = plusField and plusField.content and plusField:content() or nil
  local ok, m, why = pcall(Pieces.fieldModel, f, e.piece, tonumber(e.scale) or 1, content, e) -- assets round 2: e (a kit piece's overrides)
  M.state.content = content -- cpmodel2: for the far version (assets/PieceLod)
  if not ok then M.stats.failed = M.stats.failed + 1; return nil, nil, "piece " .. tostring(e.piece) .. ": " .. tostring(m) end
  if not m then M.stats.failed = M.stats.failed + 1; return nil, nil, "piece " .. tostring(e.piece) .. ": " .. tostring(why) end
  M.stats.models = M.stats.models + 1
  return m, nil
end

-- the shape of a placed prop (its own `coll` beats the catalog's)
function M.shape(m, e)
  local pc = m and m.piece
  if not pc then return { kind = "cyl", r = 4, h = 10 } end
  if e.coll ~= nil then
    local def = setmetatable({ coll = e.coll }, { __index = pc.def })
    return Pieces.collision(def, pc.info, tonumber(e.scale) or 1)
  end
  return pc.coll
end

local function roomColl(f, needBox)
  local c = f.coll
  if not c then return nil end
  if c.setDyn then return c end
  if not needBox then return nil end
  -- a disc room's collision: wrap it like the obstacles do (HmObstacles reuses this proxy)
  local G = require("src.colosseum.plus.hm.HmGround")
  f.coll = G.proxy(c)
  return f.coll
end

-- collfit1: how far the floor stands over the actor's own zero (a rock set into the ground: > 0, a thing on a wall: < 0)
function M.sunkOf(f, a, sh)
  if not (sh and a.y and f.coll and f.coll.floorAt) then return 0 end
  local ok, y = pcall(f.coll.floorAt, f.coll, a.x, a.z, a.y + math.min(24, (sh.h or 10) * 0.8), 0)
  return ok and y and y - a.y or 0
end

-- after PlusField made the actor `a` for prop `e`
function M.place(f, e, a)
  pcall(require("src.colosseum.plus.foliage.FieldFoliage").attach, f, a, e.piece, e.id) -- cptrees1: a C+ library tree draws as a leaf-card tree (plus/foliage/FieldFoliage)
  pcall(require("src.colosseum.plus.assets.PieceLod").attach, f, a, e, M.state.content) -- cpmodel2: a thinner far version, when the library has one
  local sh = M.shape(a.m, e)
  a.plusShape = sh
  a.height = math.max(4, sh.h or a.height or 10)
  local fit = require("src.colosseum.plus.assets.CollFit").prop(f.rec and f.rec.name, e, sh, a.m and a.m.piece, M.sunkOf(f, a, sh)) -- collfit1: the model's own outline
  if not fit and (e.solid == false or sh.kind == "none") then a.radius = 0; return end
  if not fit and sh.kind == "cyl" then a.radius = sh.r; return end
  -- a box: the actor itself does not push (radius 0); the room's collision does
  a.radius = 0
  local st = M.state
  if st.room ~= f.rec then st.room, st.boxes, st.coll = f.rec, {}, nil end
  local rr = math.rad(a.facing or 0)
  local c, s = math.cos(rr), math.sin(rr)
  if fit then -- collfit1
    for k, q in ipairs(require("src.colosseum.plus.assets.CollFit").at(fit, a.x, a.z, a.facing)) do st.boxes[("piece_%s_c%d"):format(tostring(e.id), k)] = q end
  elseif sh.kind == "boxes" then -- polish3: one box per listed part (a bridge's two rails; its deck stays walkable)
    for k, b in ipairs(sh.list or {}) do st.boxes[("piece_%s_b%d"):format(tostring(e.id), k)] = Pieces.boxAt(b, a.x, a.z, a.facing) end
  elseif math.abs(c * s) > 0.01 then
    -- assets round 2b: a TURNED box (a building at 15 / 30 deg): its axis-aligned bounds would swallow the space in
    -- front of it (the door) - it becomes a field of small circles covering the turned footprint instead
    local step = 6
    local r = step * 0.72
    local nx, nz = math.max(1, math.ceil(sh.w * 2 / step)), math.max(1, math.ceil(sh.d * 2 / step))
    local k = 0
    for i = 0, nx - 1 do for j = 0, nz - 1 do
      local lx = (sh.cx or 0) - sh.w + (sh.w * 2) * (i + 0.5) / nx
      local lz = (sh.cz or 0) - sh.d + (sh.d * 2) * (j + 0.5) / nz
      k = k + 1
      st.boxes[("piece_%s_c%d"):format(tostring(e.id), k)] = { x = a.x + c * lx + s * lz, z = a.z - s * lx + c * lz, r = r }
    end end
    M.stats.circles = (M.stats.circles or 0) + k
  else
    st.boxes["piece_" .. tostring(e.id)] = Pieces.boxAt(sh, a.x, a.z, a.facing)
  end
  M.stats.boxes = M.stats.boxes + 1
  st.owner = st.owner or setmetatable({}, { __mode = "v" }) -- townfit3: box id prefix -> its actor (tick drops the boxes of actors that went)
  st.owner["piece_" .. tostring(e.id)] = a
  st.fresh = true -- townfit3: tick registered boxes only when the collision object changed: in a disc town the FIRST boxed piece was solid, every later building walk-through
  M.tick(f)
end

-- townfit3: the piece a box id belongs to ("piece_<id>", "piece_<id>_c12", "piece_<id>_b1")
local function boxOwner(k) return (k:gsub("_[cb]%d+$", "")) end

-- townfit3: the actor list was rebuilt (a quest flag flipped a `when`): the boxes of pieces that are gone go too
local function dropGone(f, st)
  local own = st.owner or {}
  local live = {}
  for _, a in ipairs(f.npcs or {}) do live[a] = true end
  for k in pairs(st.boxes) do
    local a = own[k] or own[boxOwner(k)]
    if not (a and live[a]) then st.boxes[k] = nil; if st.coll then st.coll:setDyn(k, nil) end end
  end
end

-- LIGHT (assets round 1, played): a disc room's own geometry carries its light baked into the vertex
-- colours and is drawn unlit, so pieces in a DISC room are drawn unlit too (they match it). An ASSEMBLED
-- room (hm/HmGround: canyon = the real clock's light set, cave, hall, underwater) lights its ground with
-- a light set: there every piece is lit by that same set (day, dusk, night), so a disc palm does not glow
-- at night and an original model is not left black by the renderer's lit path.
function M.light(f)
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  local st = G and G.state
  local lights = st and st.f == f and st.light and st.light.lights or nil
  for _, m in pairs(f.models or {}) do
    if type(m) == "table" and m.piece and m.mesh and m.mesh.parts then
      local want = lights ~= nil
      if m.litMode ~= want then
        m.litMode = want
        for _, p in ipairs(m.mesh.parts) do
          if p.origLit == nil then p.origLit = p.diffuseLit or false end
          p.diffuseLit = want and not p.keepUnlit -- assets round 2b: a kit building's lit window panes glow
        end
      end
      m.rec.lights = (lights and m.piece.original) and M.lifted(lights) or lights
    end
  end
end

-- the ORIGINAL models carry their palette colour AND a baked light in the vertex colours (the disc's
-- pieces carry near-white colours under a texture), so under a room's light set they come out darker
-- than the disc pieces beside them: they get the same set a step brighter (played: oasis, day / night)
M.ORIGINAL_LIFT = 1.4
local liftedOf = setmetatable({}, { __mode = "k" })
function M.lifted(l)
  local hit = liftedOf[l]
  if hit then return hit end
  local k = M.ORIGINAL_LIFT
  local out = { amb = l.amb and { l.amb[1] * k, l.amb[2] * k, l.amb[3] * k } or nil, inf = {} }
  for i, d in ipairs(l.inf or {}) do out.inf[i] = { d[1], d[2], d[3], d[4] * k, d[5] * k, d[6] * k } end
  liftedOf[l] = out
  return out
end

-- per frame (PlusField.update): the boxes live in the CURRENT collision (HmGround swaps it on enter)
function M.tick(f)
  pcall(require("src.colosseum.plus.assets.Buildings").tick, f) -- assets round 2: spots, p.mart
  if f and f.models then pcall(M.light, f) end
  -- a piece actor whose model was made with an older TexCache (the room was reloaded under it) would
  -- draw released images: drop such actors - a new actor list makes PlusField inject them again
  if f and f.npcs and f.texCache then
    local stale = false
    for _, a in ipairs(f.npcs) do
      local m = a.plus and a.plus.piece and a.m
      if m and m.tc and m.tc ~= f.texCache then stale = true; break end
    end
    if stale then
      local keep = {}
      for _, a in ipairs(f.npcs) do if not (a.plus and a.plus.piece) then keep[#keep + 1] = a end end
      f.npcs = keep
      M.stats.stale = (M.stats.stale or 0) + 1
    end
  end
  local st = M.state
  if not f or st.room ~= f.rec then
    if st.room and f and st.room ~= f.rec then st.room, st.boxes, st.coll = nil, {}, nil end
    return
  end
  if not next(st.boxes) then return end
  local c = roomColl(f, true)
  if c and (c ~= st.coll or st.fresh) then -- townfit3: st.fresh = a box placed since the last pass
    st.coll, st.fresh = c, nil
    for id, b in pairs(st.boxes) do c:setDyn(id, b) end
  end
end

-- townfit3: once per frame from PlusField.update, before M.tick (not from M.place: there the actor is not in the list yet)
function M.frame(f)
  local st = M.state
  if f and st.room and st.room == f.rec and f.npcs ~= st.npcs then st.npcs = f.npcs; dropGone(f, st) end
  pcall(require("src.colosseum.plus.assets.PieceLod").frame, f) -- cpmodel2
  M.tick(f)
end

-- the editor moved / removed a prop: refresh its box
function M.refresh(f, e, a)
  local st = M.state
  local id = "piece_" .. tostring(e.id)
  if st.boxes[id] then st.boxes[id] = nil; if st.coll then st.coll:setDyn(id, nil) end end
  for k in pairs(st.boxes) do if k:sub(1, #id + 2) == id .. "_c" or k:sub(1, #id + 2) == id .. "_b" --[[ cpcoll1: + a "boxes" shape's parts ]] then st.boxes[k] = nil; if st.coll then st.coll:setDyn(k, nil) end end end -- (round 2b: turned-box circles)
  if a then M.place(f, e, a) end
end

return M
