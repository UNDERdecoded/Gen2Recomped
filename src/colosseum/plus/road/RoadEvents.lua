-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, round 6: STORY ROAD EVENTS, first prototype (OR-R5,
-- COLOSSEUM_PLUS.md 15.4 "on the bike: story encounters only").
--
-- A segment's `events` (road units): { id, kind = "roadblock", z, r?, trainer,
-- cleared = "<ns>.<flag>", script = "<ns>.<script>", npc = <room npc id>,
-- title? }. A ROADBLOCK:
--   * while its `cleared` + flag is unset, a barricade (original geometry:
--     two striped sawhorses and cones, RoadGate's boxes) stands across the
--     road at z with circle colliders, and its guard (a room npc whose `when`
--     is that flag unset) stands behind it;
--   * riding toward it, the bike is STOPPED once inside z +- (r + STOP_MARGIN)
--     (forced brake, a banner), Wes gets off, and the event's script runs on
--     foot (a + quest script: lines, then p.trainer -> PlusBattle, the + flag
--     on a win); walking into z +- r on foot starts it too;
--   * won (flag set): the barricade and its colliders go, the guard leaves
--     (PlusField's live condition); lost (the trainer's lose = "continue"):
--     Wes is set back on the bike PUSH_BACK u before the block, facing away, so
--     it does not fire again until he rides back into it.
-- Never random (OR2): an event is data + flags, and fires only where it is.

local M = {}
M.STOP_MARGIN = 220   -- u before the band where a moving bike is made to stop (it brakes ~110 u from cruise)
M.PUSH_BACK = 700
M.LATERAL = 700       -- road8: no event STARTS farther than this across from the road's centre line (an event's `reach`
                      -- overrides; one already running carries on) - DEEP DESERT r1 found R1's biker patrol stopping Wes
                      -- walking the Sable Deep 2,800 u off the road (desert/DesertStorm's wrap is now a no-op)
M.stats = { fired = 0, stops = 0, cleared = 0, pushBacks = 0, builds = 0 }

local function store(st) return st.session.store end

function M.isCleared(st, ev)
  return ev.cleared and store(st):flag(ev.cleared) and true or false
end

-- the barricade's meshes / colliders (once per visit while not cleared)
function M.build(st, ev)
  local G = require("src.colosseum.plus.road.RoadGate")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local seg, fr = st.seg, st.frame
  local B = { v = {}, n = 0 }
  local z = ev.z
  local x = seg.roadX(z)
  local base = seg.base(z)
  local red, white, dark = { 196, 60, 48 }, { 236, 232, 222 }, { 60, 56, 54 }
  local circles = {}
  for _, dz in ipairs({ -26, 26 }) do
    -- a sawhorse: two legs each end, a striped board
    for _, sx in ipairs({ -60, 60 }) do G.box(B, fr, x + sx, z + dz, base, base + 16, 2, 6, dark) end
    for i = -5, 4 do
      G.box(B, fr, x + i * 12 + 6, z + dz, base + 16, base + 24, 6, 1.5, (i % 2 == 0) and red or white)
    end
    for _, cx in ipairs({ -45, -15, 15, 45 }) do circles[#circles + 1] = { fr:toWorld(x + cx, z + dz) } end
  end
  -- cones along both shoulders
  for _, sx in ipairs({ -110, -90, 90, 110 }) do
    G.prism(B, fr, x + sx, z, base, base + 12, 4.5, 0.8, { 230, 120, 40 }, 8)
    circles[#circles + 1] = { fr:toWorld(x + sx, z) }
  end
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(CmdlMesh.fromBytes, bytes)
  local first = #st.coll.circles + 1
  for _, c in ipairs(circles) do st.coll:addCircle(c[1], c[2], 9) end
  M.stats.builds = M.stats.builds + 1
  return { mesh = ok and mesh or nil, first = first, last = #st.coll.circles }
end

function M.removeBlock(st, blk)
  if blk.mesh then pcall(blk.mesh.release, blk.mesh) end
  for i = blk.first, blk.last do local c = st.coll.circles[i]; if c then c.r = 0; c.x, c.z = 1e9, 1e9 end end
end

-- drawn with the terrain (RoadPatch's room draw)
function M.draw(st, vp, o)
  local n = 0
  for _, blk in pairs(st.blocks or {}) do if blk.mesh then n = n + (blk.mesh:draw(vp, o) or 0) end end
  return n
end

function M.start(st, ev, es)
  local runner = st.session.runner
  es.th = runner and runner:start(ev.script, { interactive = true, npc = ev.npc, arg = { event = ev.id } })
  es.phase = "talk"
  es.from = es.from or 1
  M.stats.fired = M.stats.fired + 1
  st.eventBanner = nil
end

-- road8: Wes's (or the bike's) distance across from the road's centre line (road units), nil without a road line
function M.lateral(st, lz, lx)
  local seg = st and st.seg
  if not (seg and seg.roadX and lz and lx) then return nil end
  local ok, rx = pcall(seg.roadX, lz)
  if not ok or type(rx) ~= "number" then return nil end
  return math.abs(lx - rx)
end

-- per frame (RoadPatch.updateSegment)
function M.update(st, dt)
  local def = st.segDef
  if not (def and def.events) then return end
  st.blocks = st.blocks or {}
  st.evState = st.evState or {}
  local R = require("src.colosseum.plus.road.RoadPatch")
  local lz, lx = R.roadZ(st)
  local lat = M.lateral(st, lz, lx) -- road8
  for _, ev in ipairs(def.events) do
    local es = st.evState[ev.id] or {}
    st.evState[ev.id] = es
    if M.isCleared(st, ev) then
      if st.blocks[ev.id] then M.removeBlock(st, st.blocks[ev.id]); st.blocks[ev.id] = nil; M.stats.cleared = M.stats.cleared + 1 end
      if es.phase == "talk" and es.th and es.th.done then es.phase = "done" end
      st.forceStop = st.forceStop ~= ev.id and st.forceStop or nil
    else
      if not st.blocks[ev.id] and ev.kind == "roadblock" then st.blocks[ev.id] = M.build(st, ev) end
      local r = ev.r or 260
      local d = lz - ev.z
      local f = st.f
      local busy = f.battle or (f.events and f.events.blocksMove and f.events:blocksMove())
      if es.phase == nil then
        if math.abs(d) > r + M.STOP_MARGIN + 60 then es.away = true end
        if lat and lat > (ev.reach or M.LATERAL) then M.stats.lateralSkips = (M.stats.lateralSkips or 0) + 1 -- road8: off the road's line
        elseif es.away ~= false then
          if st.mode == "ride" and math.abs(d) < r + M.STOP_MARGIN and math.abs(st.v or 0) > 1 then
            es.phase, es.side = "stopping", d < 0 and -1 or 1
            st.forceStop = ev.id
            st.eventBanner = { title = ev.title or "ROADBLOCK", t = 3 }
            M.stats.stops = M.stats.stops + 1
          elseif st.mode ~= "ride" and math.abs(d) < r and not busy then
            es.side = d < 0 and -1 or 1
            M.start(st, ev, es)
          end
        end
      elseif es.phase == "stopping" then
        if math.abs(st.v or 0) < 1 then
          st.v = 0
          st.forceStop = nil
          R.setMode(st, "foot")
          M.start(st, ev, es)
        end
      elseif es.phase == "talk" then
        if not es.th or es.th.done then
          -- not cleared: back on the bike before the block, facing away
          es.phase, es.away = nil, false
          local seg = st.seg
          local z = ev.z + (es.side or -1) * (r + M.PUSH_BACK)
          z = math.max(R.GATE + 80, math.min(seg.length - R.GATE - 80, z))
          st.x, st.z = seg.roadPoint(z)
          st.y = st.coll:sample(st.x, st.z)
          st.heading = seg.roadHeading(z, (es.side or -1) < 0)
          st.v = 0
          R.setMode(st, "ride")
          M.stats.pushBacks = M.stats.pushBacks + 1
        end
      end
    end
  end
  if st.eventBanner then st.eventBanner.t = st.eventBanner.t - dt; if st.eventBanner.t <= 0 then st.eventBanner = nil end end
end

return M
