-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A COME-NEAR PLANE TOUCHED WHILE A SCENE HELD THE LOOP (round 67, start.dol USA).
--
-- Round 66's DoorHold66 opened a come-near door only on the frame Wes ENTERED its plane (the port's edge rule, kept
-- so a flagless row does not re-open every frame). With Door23.touch off, a plane entered while a scene held the room
-- loop (no pass) was consumed by that edge: after the scene Wes could stand / walk on the plane and the door never
-- opened until he left and came back.
--
-- FROM CODE: the come-near list is not an edge. The character mover's trigger step 0x8018E9B4 (called by the pad
-- mover 0x801885C4, the native-61 walk 0x80185AAC and two more movers) builds it every time the character moves:
-- 0x8011163C (old position, new position, radius) sweeps the segment in steps and keeps the planes within the radius
-- (at most 4); a segment of length <= 0.0 (r2 - 0x6748 = 0.0) returns NO plane. 0x8012BAF0 (2, list, n) stores it at
-- 0x80426BD0 + 0x340 / count +0x418 (method 1 = walk into, 0x801101B4, +0x270 / +0x414; method 3 = press A +0x1A0 /
-- +0x410); native 31 (0x8012EBD4) hands the three lists to 0x80116D30 and zeroes the counts (0x8012ED88 ..).
-- So in the game a come-near row runs on EVERY pass frame Wes has moved near its plane, and never while he stands
-- still; a flagged door (native 96 state 0 tests the row's open flag) opens on the first such frame and is then a
-- no-op. After a scene that left Wes on the plane, the door opens on his first step.
-- PORT: M.fresh adds to DoorHold66's entered set every touched plane of a frame on which Wes moved (> 0, the game's
-- test) - only for door rows WITH an open flag (DoorHold66 skips open doors); flagless rows keep the edge rule
-- (RECONSTRUCTED guard: the game would re-run native 96 on them each moving frame - those 31 rows are lifts / inner
-- doors, not modelled here). The pass's own gates (scene, box, map, fade, Trig65) stay as they were.
-- No game data here.

local M = {}
M.ON = true
M.stats = { moved = 0, added = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- did Wes move since the last call (any positive segment, the game's 0x8011163C test)?
function M.moved(ev)
  local p = ev and ev.f and ev.f.player
  if not p then return false end
  local last = ev._near67
  ev._near67 = { x = num(p.x), y = num(p.y), z = num(p.z), rec = ev.f.rec }
  if not last or last.rec ~= ev.f.rec then return false end
  local dx, dy, dz = num(p.x) - last.x, num(p.y) - last.y, num(p.z) - last.z
  return dx * dx + dy * dy + dz * dz > 0
end

-- DoorHold66.step: widen the entered set (fresh) with the planes a moving Wes touches whose come-near row has a flag
function M.fresh(ev, fresh, touching, links, doors)
  if not M.ON then return fresh end
  if not M.moved(ev) then return fresh end
  M.stats.moved = M.stats.moved + 1
  if not (doors and links) then return fresh end
  for _, t in ipairs(touching or {}) do
    if t.id ~= nil and not fresh[t.id] then
      for _, k in ipairs(links) do
        if k.k == "door" and k.m == 2 and k.t == t.id and k.door then
          local row = doors[k.door]
          if row and num(row.flag) > 0 then
            fresh[t.id] = true
            M.stats.added = M.stats.added + 1
            break
          end
        end
      end
    end
  end
  return fresh
end

return M
