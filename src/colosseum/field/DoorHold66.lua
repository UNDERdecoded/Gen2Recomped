-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A HOUSE DOOR'S WALK-IN IN THE GAME'S ORDER (round 66, start.dol USA + the DOLPHIN round 1 capture).
--
-- User-visible bug (DOLPHIN r1, Phenac house C): the port faded 2 frames after Wes touched the door, with the door
-- barely open, black after ~10 frames. The game: Wes stops at the door, the door slides (22 captured frames), he
-- walks on (3 frames), then a 15-frame fade to black (dolphin1 frames/e10: contact f5011, door f5011-5033, walk
-- f5034-5036, fade f5037-5051; the fade in f5120-5134 is 15 frames too).
--
-- FROM CODE (native 31 = 0x8012EBD4, the room loop's per-frame pass):
--   * the touched trigger planes are kept in three lists (+0x1D0 count +0x410 = press A, +0x370 / +0x418 = come near,
--     +0x2A0 / +0x414 = walk into) and handed, IN THAT ORDER (methods 3, 2, 1), to 0x80116D30 (method, plane): for
--     every interaction row (0x1C bytes, r13 - 0x795C) of that method, room (0x800FF56C) and plane it calls
--     0x800F7434 (function, 4, the row's four parameters) - which runs the script function AT ONCE, inside the pass
--     (its op loop 0x800F74C8 returns when the script ends);
--   * a house door's come-near row (method 2) names common function 5 = native 92, native 96 (room, door, 0); the
--     same plane's walk-into row (method 1) names common function 4 = native 125 (the warp request, 0x8011388C:
--     target room / entry / sound kept at 0x80407378, sound 0x3F9). Native 96's animated state saves Wes's / Rui's
--     words, ORs 0x80000008 in (0x8012BCA4) and waits a tick at a time (0x800F0308) until the door's clip ends
--     (0x800EC960) - INSIDE native 31, so the room loop (Wes's pad, Rui's follow, the plane pass) is held for the clip;
--     then the words come back and the method-1 rows of the SAME list run: the warp is asked for after the door.
-- PORT: FieldEvents.afterMove asks M.step first: a touched come-near door row whose door is shut opens through
-- Door23.set (state 0) and HOLDS (the pad, the passes, Rui's follow; DoorWalk64's word bits as native 96 sets them)
-- until the door's clip has ended (the ticks Door23.set returns); the walk-into row of that plane then runs (a warp
-- is taken M.WALK_S later, the pad free). Door23.touch (the old per-frame opener outside the pass) is off while
-- this module is on.
-- TIME BASE: the captured frames are the field's rendered frames, 30 a second: the door's clip (20 frames at 0.5 a
-- 1/60 s tick = 40 ticks + 2, field/DoorWalk64) spans 22 captured frames in e10. So the hold is ~0.73 s, the walk on
-- 0.1 s and the fade 0.5 s each way (15 captured frames; FieldEvents.E.FADE) - the common script's own fades
-- (functions 8 / 9, native 28) are 0.5 s too.
-- MEASURED (Dolphin e10, not read in code): the walk on between the door's end and the fade's first frame (the
-- transition the room loop starts from the warp request) and the fade's length.
-- RECONSTRUCTED: the wait = the ticks Door23.set / PropAnim.door return for the clip (0.5 a tick), capped at M.CAP frames.
-- No game data here.

local M = {}
M.ON = true
M.WALK_S = 0.1 -- 3 captured frames (the field renders at 30 a second: see the header)
M.CAP = 180
M.WALK68 = true -- story68: the walk-on ends when Wes crosses the plane (field/Walk68), not after WALK_S
M.stats = { holds = 0, warps = 0, frames = 0, capped = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- is the pass held by a door (Wes stands, no plane is tested)?
function M.holding(ev)
  local h = ev and ev.hold66
  return h ~= nil and not h.walk
end

local function doorOpen(f, row)
  local fl = f.scripts and f.scripts.flags or f.flags
  return fl and row.flag and row.flag > 0 and fl:test(row.flag)
end

-- a touched come-near door row with its door shut: open it and hold (the game's native 96 inside native 31)
local function start(ev, touching, links, fresh)
  local f = ev.f
  local D23 = require("src.colosseum.field.Door23")
  local doors = D23.table(f)
  if not doors then return false end
  for _, t in ipairs(touching) do
    for _, k in ipairs(links) do
      if k.k == "door" and k.m == 2 and k.t == t.id and k.door and fresh[t.id] then
        local row = doors[k.door]
        if row and not doorOpen(f, row) then
          D23.stats.touched = D23.stats.touched + 1
          local _, wait = D23.set(f, k.door, 0)
          if num(wait) > 0 and ev.armed then -- not armed = standing on the plane since a room change (the port's arrival): opened, no hold
            local th = { state = "wait", wait = wait } -- native 96's wait (DoorWalk64 saves / restores the words around it)
            local sc = f.scripts
            if sc then pcall(require("src.colosseum.field.DoorWalk64").begin, sc, th) end
            -- 0x8012BCA4 runs the partner mover 0x8012C660 (0.0, slot) for each controlled slot: speed 0 = the idle kind
            for _, c in ipairs({ f.player, f.partner }) do
              if c and c.setRole and (c.role == "walk" or c.role == "run") then pcall(c.setRole, c, "idle") end
            end
            ev.hold66 = { door = k.door, plane = t.id, th = th, n = 0, t = 0, wait = wait }
            M.stats.holds = M.stats.holds + 1
            return true
          end
        end
      end
    end
  end
  return false
end

-- the walk-into row of the door's plane (method 1), taken after the hold
local function warpLink(ev, plane)
  for _, k in ipairs(ev:links(ev.f.rec)) do
    if k.t == plane and k.m == 1 and k.k == "warp" and k.to then return k end
  end
  return nil
end

-- FieldEvents.afterMove, before its pass: true = the pass is not run this frame
function M.step(ev, dt)
  if not M.ON then return false end
  local h = ev.hold66
  local f = ev.f
  if h then
    if h.walk then
      local W68 = M.WALK68 and require("src.colosseum.field.Walk68")
      if W68 and W68.ON and h.w68 and f.player then -- story68: the warp on the frame Wes's segment crosses the plane (0x801101B4)
        local p = f.player
        local hit = W68.crossed(f.coll, h.plane, h.lx, h.ly, h.lz, p.x, p.y, p.z)
        h.lx, h.ly, h.lz = p.x, p.y, p.z
        h.wt = (h.wt or 0) + num(dt)
        -- coordinator fix 2026-12-20 (user bug): walking AWAY from an opened door left this wait running forever, so the
        -- pass never ran and no other door worked until Wes went back through this one. Give up after M.WALK68_MAX s;
        -- the door stays open and the normal pass (Cross69's crossing test) still warps if he walks through later.
        if not hit and h.wt > (M.WALK68_MAX or 1.5) then ev.hold66 = nil; ev.armed = true; M.stats.abandoned = (M.stats.abandoned or 0) + 1; return false end
        if not hit then return true end
        M.stats.walk68 = h.wt
      else
      h.walk = h.walk - num(dt)
      if h.walk > 1e-6 then return true end
      end
      ev.hold66 = nil
      if ev.phase then return true end
      M.stats.warps = M.stats.warps + 1
      ev:startWarp(h.k)
      return true
    end
    h.n = h.n + 1
    h.t = h.t + num(dt) * 60
    M.stats.frames = M.stats.frames + 1
    if h.t < h.wait and h.n < M.CAP then return true end
    if h.n >= M.CAP then M.stats.capped = M.stats.capped + 1 end
    -- the clip has ended: native 96 gives the words back, the pass goes on with the method-1 rows
    h.th.state = "done"
    if f.scripts then pcall(require("src.colosseum.field.DoorWalk64").tick, f.scripts) end
    local k = warpLink(ev, h.plane)
    if k and not ev.phase then
      h.k, h.walk = k, M.WALK_S
      if M.WALK68 and f.player then -- story68: field/Walk68 (the walk-into test) when the room has the plane's triangles
        local W68 = require("src.colosseum.field.Walk68")
        h.w68 = W68.ON and W68.tris(f.coll, h.plane) ~= nil
        h.lx, h.ly, h.lz, h.wt = f.player.x, f.player.y, f.player.z, 0
      end
      return true
    end
    ev.hold66 = nil
    ev.armed = true -- the pass's own method-1 rows of that plane run now (scripts / lifts / the map)
    return false
  end
  -- the plane's enter (models/PropAnim's rule for Door23.touch: a flagless door row would re-open every frame)
  local prev, now, fresh = ev._dh66 or {}, {}, {}
  for _, t in ipairs(f.touching or {}) do if t.id ~= nil then now[t.id] = true; if not prev[t.id] then fresh[t.id] = true end end end
  ev._dh66 = now
  fresh = require("src.colosseum.field.Near67").fresh(ev, fresh, f.touching, ev:links(f.rec), require("src.colosseum.field.Door23").table(f)) -- story67: come near = every moving frame (0x8011163C), not the plane's enter
  if ev.phase or ev.box or ev.map then return false end
  local cut = f.scripts and f.scripts.cut
  if cut and cut:drivesPlayer() then return false end
  if require("src.colosseum.field.Trig65").held(ev) then return false end
  local touching = f.touching or {}
  if #touching == 0 then return false end
  if not next(fresh) then return false end
  return start(ev, touching, ev:links(f.rec), fresh)
end

function M.line(ev)
  local h = ev and ev.hold66
  if not h then return "-" end
  return ("door %s plane %s n %d walk %s"):format(tostring(h.door), tostring(h.plane), h.n, tostring(h.walk))
end

return M
