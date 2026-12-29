-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAILBIKE round 2: THE TRAIN SEEN FROM OUTSIDE (COLOSSEUM_PLUS.md 42.5). At the start of every ORRE RAIL ride the
-- scene looks at the train on POSTGAME's R7 THE RAIL LINE: Wes is taken to the line's SIGNAL BOX (plus:road_r7, entry 3 - the
-- FLY camp), the ORRE RAIL train - a desert diesel and two coaches (original models, library rb2) - runs along R7's own track
-- past the box, the scene camera standing by the road and panning with it, then the ride goes on inside the passenger car.
-- Read only, by R7's owner's leave (POSTGAME, 2026-12-22): the loaded room's segment.track (pts in road units every 48 u,
-- profile / bridges / gaps), RoadTrack.sampler, the line's height = road/RoadTrack's lineY (the level at z - a profile span or
-- the road centre's height + track.level - never below the land + 0.6 off bridges / cuts); the rail head is RAIL_H over it.
-- The train's actors go into road/RoadPatch's st.decor for that visit only (released with the road); the train is hidden
-- inside the tunnel's gap. Wes's saved spot on R7 is put back as it was after the visit. No edit to R7's files.

local M = {}
M.ROAD = "plus:road_r7"
M.ENTRY = 3                  -- the signal box (FLY camp)
M.FROM_Z, M.TO_Z = 4700, 6500 -- the run the scene watches (road z): over the trestle's end, past the box
M.SPEED = 230                -- u/s
M.CARS = { { model = "plus:lib_rb2_loco", len = 64 }, { model = "plus:lib_rb2_coach", len = 80 }, { model = "plus:lib_rb2_coach", len = 80 } }
M.GAP = 3                    -- between the vehicles' ends
M.stats = { spawns = 0, frames = 0, err = nil }

local function inSpans(list, z) for _, s in ipairs(list or {}) do if z >= s[1] and z <= s[2] then return s end end return nil end

-- the line's height at a road point (RoadTrack's lineY, mirrored: its local is not exported)
function M.lineY(seg, tr, x, z)
  if seg.trackY then return seg.trackY(z) end -- cprail1: the line's own grade (road/RoadTrack.install)
  local fr = seg.frame
  local y
  for _, pf in ipairs(tr.profile or {}) do
    if z >= pf[1] and z <= pf[2] then y = pf[3] + (pf[4] - pf[3]) * (z - pf[1]) / math.max(1, pf[2] - pf[1]); break end
  end
  if not y then
    local rx, rz = fr:toWorld(seg.roadX(z), z)
    y = seg.height(rx, rz) + (tr.level or 0)
    for _, l in ipairs(tr.lower or {}) do
      local w = math.max(0, math.min(1, (z - (l[1] - 60)) / 60, ((l[2] + 60) - z) / 60))
      y = y + (l[3] or 0) * w
    end
  end
  if not inSpans(tr.bridges, z) and not inSpans(tr.cuts, z) then
    local wx, wz = fr:toWorld(x, z)
    local gy = seg.height(wx, wz) + 0.6
    if gy > y then y = gy end
  end
  return y
end

-- the arc position of the line point nearest road z (pure over pts)
function M.arcAtZ(pts, z)
  local acc, best, bs = 0, 1e18, 0
  for i = 2, #pts do
    local a, b = pts[i - 1], pts[i]
    local L = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    if (a[2] - z) * (b[2] - z) <= 0 and math.abs(b[2] - a[2]) > 1e-6 then return acc + L * (z - a[2]) / (b[2] - a[2]) end
    local d = math.abs(a[2] - z)
    if d < best then best, bs = d, acc end
    acc = acc + L
  end
  return bs
end

-- the train on the road state `st`: build its actors (once a visit)
function M.spawn(st)
  local def = st.f and st.f.rec and st.f.rec.plusRoom
  local tr = def and def.segment and def.segment.track
  if not (tr and tr.pts and #tr.pts > 2) then M.stats.err = "no track"; return nil end
  local RT = require("src.colosseum.plus.road.RoadTrack")
  local total, at = RT.sampler(tr.pts)
  local MI = require("src.colosseum.plus.PlusModelImport")
  local Actor = require("src.colosseum.field.FieldActor")
  local content = st.session and st.session.watcher and st.session.watcher.content
  local T = { tr = tr, total = total, at = at, s = M.arcAtZ(tr.pts, M.FROM_Z), sEnd = M.arcAtZ(tr.pts, M.TO_Z), cars = {}, railH = RT.RAIL_H or 5.2 }
  st.decor = st.decor or {}
  for _, c in ipairs(M.CARS) do
    local ok, m = pcall(MI.fieldModel, st.f, c.model, content)
    if ok and m and m.mesh then
      local a = Actor.new(m, nil, 0, 0, 0, 0)
      a.radius, a.lodKeep = 0, true
      st.decor[#st.decor + 1] = a
      T.cars[#T.cars + 1] = { a = a, len = c.len }
    end
  end
  st.rbTrainView = T
  M.stats.spawns = M.stats.spawns + 1
  M.place(st)
  return T
end

-- set every vehicle on the line: the loco's front at T.s, the coaches behind; hidden in the tunnel's gap
function M.place(st)
  local T = st.rbTrainView
  if not T then return end
  local seg, fr = st.seg, st.frame
  local s = T.s
  for _, c in ipairs(T.cars) do
    local mid = s - c.len / 2
    local x, z, tx, tz = T.at(mid)
    local wx, wz = fr:toWorld(x, z)
    local y = M.lineY(seg, T.tr, x, z) + T.railH - 2.0
    local hx, hz = fr:toWorld(x + tx, z + tz)
    c.a.x, c.a.y, c.a.z = wx, y, wz
    c.a.facing = math.deg(math.atan2(hx - wx, hz - wz)) - 90 -- (the models run along their X: turned so +X points along the line)
    c.a.hidden = inSpans(T.tr.gaps, z) ~= nil
    s = s - c.len - M.GAP
  end
  local x, z = T.at(T.s - T.cars[1].len / 2)
  T.front = { fr:toWorld(x, z) }
  T.frontY = M.lineY(seg, T.tr, x, z) + 14
end

function M.step(st, dt)
  local T = st.rbTrainView
  if not T then return false end
  T.s = math.min(T.total, T.s + M.SPEED * (dt or 0))
  M.place(st)
  M.stats.frames = M.stats.frames + 1
  return T.s < T.sEnd
end

-- the scene camera's eye for the watch: by the road at the signal box, a little up, looking across at the line
function M.eye(st)
  local seg, fr = st.seg, st.frame
  local z = (M.FROM_Z + M.TO_Z) / 2 + 250
  local x = seg.roadX(z) + 120
  local wx, wz = fr:toWorld(x, z)
  return { wx, seg.height(wx, wz) + 46, wz }
end

return M
