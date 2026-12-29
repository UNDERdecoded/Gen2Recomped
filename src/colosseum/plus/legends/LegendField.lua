-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 1: the LEGENDARY IN ITS ROOM. A + room may name
--   legendShow = { species = 144, x, y?, z, f, h = <height u>, when = <cond>, bob = <u>? }
-- and, while `when` holds, the legendary stands there as its disc battle model (.pkx by reference, the idle clip,
-- as the Day-Care yard shows its residents - daycare/DayCarePlus.yard), scaled to h. It is scenery: it does not
-- block, talk or count as a person (no `plus` record). A Shadow is drawn with no aura here; the battle shows it.
-- Called from hm/HmGround.tick ("-- legends" line); a room without legendShow costs one table lookup.

local M = {}
M.stats = { shown = 0, hidden = 0, missing = 0 }

local function modelFor(f, sp)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, sp, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local ok, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  if not (ok and m and m.mesh) then return nil end
  return m, archive, d
end

-- pure (tests): the uniform scale that brings a model of height mh to h (clamped)
function M.scaleFor(mh, h)
  mh = (mh and mh > 0) and mh or 17
  return math.max(0.1, math.min(4, (h or 30) / mh))
end

-- legends r4: a room's `legendDouse = { flag, obstacle }` - a second way to solve a TYPE PUZZLE (the kiln car's red-hot
-- doors: the WATER type puzzle, or the yard's water-tower valve lever that sets `flag`): once the flag is set the puzzle
-- counts as solved at once (puzzle/TypePuzzle.solve: its model, collider and `opens` as if a POKeMON had done it).
function M.douse(session, f)
  local dz = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.legendDouse
  if type(dz) ~= "table" or not (session and session.store) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  if dz.hide then -- the room draws the thing itself (the kiln's heat: LegendLook glows); its collider and A press stay
    for _, o in ipairs(hs.list or {}) do if o.id == dz.obstacle and o.actor then o.actor.hidden = true end end
  end
  local ok, on = pcall(session.store.flag, session.store, dz.flag)
  if not (ok and on) then return end
  for _, o in ipairs(hs.list or {}) do
    if o.id == dz.obstacle and o.kind == "type" and not o.solved then
      local okS = pcall(require("src.colosseum.plus.puzzle.TypePuzzle").solve, session, hs, o)
      if okS then M.stats.doused = (M.stats.doused or 0) + 1 end
    end
  end
end

-- legends r4: the ROAD-SIDE pieces of a quest's trail mouth (legends/LegendRoad: the gate, the road's sign wearing a
-- library board): HmObstacles builds them unlit and at the obstacle's own y - on the road they stand on the land (the
-- road's height at that point, once) and take the road clock's light set, as the road's own decor does (road/RoadDecor.light)
function M.roadPieces(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if not (rs and rs.coll and rs.coll.sample) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  local lights = rs.light and rs.light.lights
  for _, o in ipairs(hs.list or {}) do
    local a = o.actor
    if a and o.def and (o.def._legendMark or o.def._legendSign) then
      if not o._lgSeated then
        local okY, gy = pcall(rs.coll.sample, rs.coll, a.x, a.z)
        if okY and type(gy) == "number" then
          local d = gy - 0.5 - o.y
          o.y = o.y + d
          a.y = a.y + d
          M.stats.seated = (M.stats.seated or 0) + 1
        end
        o._lgSeated = true
      end
      local m = a.m
      if lights and m and m.piece and m.mesh and m.mesh.parts and m.rec and m._lgLights ~= lights then
        m._lgLights = lights
        for _, p in ipairs(m.mesh.parts) do p.diffuseLit = true end
        m.litMode = true
        local okP, PF = pcall(require, "src.colosseum.plus.assets.PiecesField")
        m.rec.lights = (m.piece.original and okP and PF.lifted) and PF.lifted(lights) or lights
      end
    end
  end
end

-- legends r4 (coordinator's r3 review: the mesa's routing pieces were plain primitive boards / cones / a box): a room's
--   legendSkins = { { id = "<obstacle id>", piece = "<theme>.<id>", scale?, yaw?, turn = { [0] = deg, [1] = deg }? } }
-- dresses an hm / puzzle obstacle in a library piece: the obstacle keeps its rules, collider and A press (a deflector
-- still turns, a lift still rides); its actor wears the piece (by reference, lit by the room's light set) and, for a
-- two-state thing (a deflector), turns `turn[state]` degrees on top of its facing so the board shows the way it routes.
local function litBy(m, lights)
  if not (lights and m and m.mesh and m.mesh.parts and m.rec) or m._lgLights == lights then return end
  m._lgLights = lights
  for _, p in ipairs(m.mesh.parts) do p.diffuseLit = true end
  m.litMode = true
  local okP, PF = pcall(require, "src.colosseum.plus.assets.PiecesField")
  m.rec.lights = (m.piece and m.piece.original and okP and PF.lifted) and PF.lifted(lights) or lights
end
function M.skins(session, f)
  local list = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.legendSkins
  if type(list) ~= "table" then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  hs._lgSkins = hs._lgSkins or {}
  local HG = package.loaded["src.colosseum.plus.hm.HmGround"]
  local lights = HG and HG.state and HG.state.f == f and HG.state.light and HG.state.light.lights
  for _, sk in ipairs(list) do
    for _, o in ipairs(hs.list or {}) do
      local a = o.actor
      if o.id == sk.id and a and not (sk.unsolved and o.solved) then -- legends r5: `unsolved` = worn only until the puzzle is solved (a smashed crate shows the kit's rubble)
        local key = sk.piece .. "@" .. tostring(sk.scale or 1)
        local m = hs._lgSkins[key]
        if m == nil then
          local content = session and session.watcher and session.watcher.content
          local ok, pm = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, sk.piece, sk.scale or 1, content)
          m = (ok and pm and pm.mesh) and pm or false
          hs._lgSkins[key] = m
          M.stats.skins = (M.stats.skins or 0) + (m and 1 or 0)
        end
        if m then
          if a.m ~= m then a.m = m end -- (the obstacle's own refresh puts its primitive back: worn again here)
          litBy(m, lights)
          a.facing = ((o.def.f or 0) + (sk.yaw or 0) + ((sk.turn and sk.turn[o.state or 0]) or 0)) % 360
        end
      end
    end
  end
end

-- legends r4: `legendHide = { { id, when? } }` - an obstacle's own model hidden while `when` holds (the ICE type puzzle's
-- flat walkway slab once frozen: the room's LegendLook ice sheet with soft rims draws it); its collider / rules stay
function M.hides(session, f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  -- legends r5: an obstacle with `hideSolved = true` (any room or overlay) is not drawn once solved (the key quest's thawed
  -- cold case: the disc crate prop stands there instead of the kit's flat puddle slab)
  for _, o in ipairs(hs.list or {}) do if o.def and o.def.hideSolved and o.solved and o.actor then o.actor.hidden = true; o.actor.y = (o.y or 0) - 60 end end -- (sunk too, as an open gate: not every draw path reads `hidden`)
  local list = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.legendHide
  if type(list) ~= "table" then return end
  for _, h in ipairs(list) do
    local on = true
    if h.when and session and session.field and session.field.cond then on = session.field:cond(h.when, f) and true or false end
    if on then for _, o in ipairs(hs.list or {}) do if o.id == h.id and o.actor then o.actor.hidden = true end end end
  end
end

-- legends r5 (the area KEYS): a road trail mouth's closed gate HOLDS. On a road room the hm gate's collider does not
-- reach the road's own collision (played: Wes walked through the shut R3 gate; only the door's condition kept him out of
-- the mesa), and the fence runs beside it are walk-through decor. A gate with `block = { x, z0, z1, depth? }` (road
-- units: the fence line across the trail, its span along the road) keeps Wes - on foot or on the bike - on the road side
-- of that line while the gate is shut.
function M.roadBlocks(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if not (rs and rs.frame and rs.f == f) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  for _, o in ipairs(hs.list or {}) do
    local b = o.def and o.def._legendMark and o.kind == "gate" and o.def.block
    if b and not o.open then
      local ride = rs.mode == "ride"
      local x, z
      if ride then x, z = rs.x, rs.z else x, z = f.player.x, f.player.z end
      if x and z then
        local lx, lz = rs.frame:toLocal(x, z)
        if lz >= b.z0 and lz <= b.z1 and lx > b.x - 6 and lx < b.x + (b.depth or 40) then
          local wx, wz = rs.frame:toWorld(b.x - 6, lz)
          if ride then rs.x, rs.z, rs.v = wx, wz, 0 else f.player.x, f.player.z = wx, wz end
          M.stats.blocked = (M.stats.blocked or 0) + 1
        end
      end
    end
  end
end

-- legends12: SQ41's CHINCHOU is a LIGHT POKeMON (its lights kept OSSIE company in B4). Through the LIGHT system's public
-- calls only (LightField.unlocked / partyOf, LightRules.tier / promote): once the Glow has started (light.unlocked) and the
-- gift is in the party, the first CHINCHOU without a tier there turns LIGHT (tier 1), once per save (+ flag sq41.lit).
M.SQ41 = { done = "sq41.done", lit = "sq41.lit", species = 170 }
function M.sq41Light(session, f)
  local store = session and session.store
  if not (store and store.flag) or not store:flag(M.SQ41.done) or store:flag(M.SQ41.lit) then return false end
  local LF = require("src.colosseum.plus.light.LightField")
  if not LF.unlocked(store) then return false end
  local Rules = require("src.colosseum.plus.light.LightRules")
  for _, m in ipairs(LF.partyOf(f) or {}) do
    if type(m) == "table" and m.species == M.SQ41.species and Rules.eligible(m) and Rules.tier(m) == 0 then
      Rules.promote(m, 1)
      store:setFlag(M.SQ41.lit, true)
      M.stats = M.stats or {}; M.stats.sq41 = (M.stats.sq41 or 0) + 1
      return true
    end
  end
  return false
end

-- legends16: E10 ECHOES OF ORRE opens from the PURIFIED CELEBI (3.6 / 8 LQ15). Through the LIGHT system's public calls only
-- (LightField.partyOf, LightRules.isShadow): a CELEBI in the party that was a Shadow once and is purified now sets the + flag
-- lq15.purified (kept), once LQ15 is done.
M.E10 = { done = "lq15.done", flag = "lq15.purified", species = 251 }
function M.celebiPurified(session, f)
  local store = session and session.store
  if not (store and store.flag) or not store:flag(M.E10.done) or store:flag(M.E10.flag) then return false end
  local LF = require("src.colosseum.plus.light.LightField")
  local Rules = require("src.colosseum.plus.light.LightRules")
  for _, m in ipairs(LF.partyOf(f) or {}) do
    if type(m) == "table" and m.species == M.E10.species and not m.egg and m.purified and not Rules.isShadow(m) then
      store:setFlag(M.E10.flag, true)
      return true
    end
  end
  return false
end

function M.tick(session, f, dt)
  pcall(M.celebiPurified, session, f) -- legends16: E10's gate (the purified CELEBI)
  pcall(function() require("src.colosseum.plus.legends.LegendGround").tick(session, f) end) -- legends17: captives seated on their idle's lowest point (legends/LegendGround)
  pcall(function() require("src.colosseum.plus.legends.CanopyFade").tick(session, f, dt) end) -- legends17: canopies / trees between the camera and Wes fade (legends/CanopyFade)
  pcall(M.sq41Light, session, f) -- legends12: SQ41's CHINCHOU turns LIGHT (LIGHT's public calls)
  pcall(M.roadBlocks, f) -- legends r5
  pcall(M.hides, session, f) -- legends r4
  pcall(M.skins, session, f) -- legends r4
  pcall(M.douse, session, f) -- legends r4
  pcall(M.roadPieces, f) -- legends r4
  pcall(function() require("src.colosseum.plus.legends.LegendKeys").tick(session) end) -- legends r5: key item rows + the migration rule
  pcall(function() require("src.colosseum.plus.legends.LegendGems").tick(session, f, dt) end) -- cphome1: the legendaries' gems at their capture spots + HOMECOMING scenes (legends/LegendGems)
  pcall(function() require("src.colosseum.plus.legends.Homecoming2").tick(session, f, dt) end) -- cphome2: the gem models (legends/GemView), the purified legendaries' homeward calls, MEWTWO's MASTER BALL rule
  pcall(function() require("src.colosseum.plus.legends.GemCrafts").tick(session, f, dt) end) -- cpgems1: HOSK's gem charms (worn in the field), the RESONANCE ALTAR's sockets / statues, the signature charms in battle (legends/GemCrafts)
  local def = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.legendShow
  if not def then return end
  if not f.npcs then return end
  local on = true
  if def.when and session and session.field and session.field.cond then on = session.field:cond(def.when, f) and true or false end
  local cur
  for _, a in ipairs(f.npcs) do if a.legendShow then cur = a; break end end
  if cur and (not on or cur.legendRec ~= f.rec) then
    local keep = {}
    for _, a in ipairs(f.npcs) do if not a.legendShow then keep[#keep + 1] = a end end
    f.npcs = keep
    cur = nil
    M.stats.hidden = M.stats.hidden + 1
  end
  if not on then return end
  if cur then
    cur.lgT = (cur.lgT or 0) + (dt or 1 / 60)
    local okY, y = pcall(require("src.colosseum.plus.legends.LegendGround").showY, f, cur, def, math.sin(cur.lgT * 1.3) * (def.bob or 0)) -- legends17: the idle's lowest point on the floor + def.y (was the model origin at def.y)
    cur.y = okY and y or ((def.y or 0) + math.sin(cur.lgT * 1.3) * (def.bob or 0))
    return
  end
  if f._legendMiss == f.rec then return end
  local mdl, archive, d = modelFor(f, def.species)
  if not mdl then f._legendMiss = f.rec; M.stats.missing = M.stats.missing + 1; return end
  local A = require("src.colosseum.field.FieldActor")
  local a = A.new(mdl, nil, def.x, def.y or 0, def.z, def.f or 0)
  local info = d and d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = M.scaleFor(mh, def.h)
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, sn = math.cos(r) * sc, math.sin(r) * sc
    return { c, 0, sn, self.x, 0, sc, 0, self.y, -sn, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.legendShow, a.legendRec, a.lgScale = 0, def.species, f.rec, sc
  pcall(function() require("src.colosseum.plus.intro.CpcFieldAct").attach(a, def.species, sc, f) end) -- cpcanim3: planted feet, breath, eyes on Wes (the cinematics' acting layer)
  f.npcs[#f.npcs + 1] = a
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").attachField(a, f, archive) end) -- fx r12: the model's own particles (MOLTRES's flames; battle/fx/Ptcl12)
  M.stats.shown = M.stats.shown + 1
end

return M
