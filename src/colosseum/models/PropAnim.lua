-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ROOMS' SMALL SETS AND DOORS AS THE GAME ANIMATES THEM (models round 5). No disc data here.
--
-- FROM CODE (start.dol):
--   * The room loader (models/RoomAnim, 0x801134E4) makes every model set of a room an object and
--     LOOPS its first clip at 0.5 a tick - small sets (rec.props) as much as the big ones. Nothing in
--     the floor load stops a set that is not a door: the windmill's gears (M2_windmill_1F), the PCs'
--     screens (the 23-joint one-clip sets), Phenac's one-clip sets keep moving.
--   * A door row of the global door table (field/Door23, Door23Import) names its set by object id:
--     row +0x14 = (the room DAT's file id << 16) | 0x1000 | k, the id floorReadMapPostFunc
--     (0x80114AE0) gives scene_data model set k (0-based) - so a door IS set k+1 of its room, exactly
--     (round 8 guessed it as the set nearest the door's trigger plane).
--   * The floor load (0x80113B84) calls native 96 for every door row of the room: kinds 1 / 3 with
--     their open flag -> state 1, else state 3; kind 2 -> state 3. Native 96 (0x80116958) then plays
--     the row's clip on that object: state 0 the OPEN clip (row +0), 2 the CLOSE clip (+1), from frame 0;
--     state 1 the OPENED clip (+2) from 0 or, when it is -1, the open clip at its end (end - 1.0);
--     state 3 the CLOSED clip (+3) or the close clip at its end - always at 0.5 a tick (sda2 -0x66FC)
--     and LOOP MODE 0 (0x800ECB74(obj, 0): play once and hold the last frame). This is how a door
--     escapes the loader's clip-0 loop. A row whose clip is -1 returns -1 before touching the object:
--     that set keeps looping its first clip (D4_out_2's 27-clip set). States 0 / 2 block the script
--     until the clip ends (0x800EC960 polled once a tick) - at 0.5 a tick, twice the clip's frames.
--     Sounds: 0x44 (kinds 1 / 2) or 0x4BE (kind 3) on the animated states.
--   * Native 97 (room, door, mode, character, character), 0x80116470: the same row's set, more clips:
--     mode 1 / 2 / 0x81 / 0x82 = open (+0), wait, the character steps through (its joint +8; mode 1 / 2
--     differ in how), close (+1), wait (0x80: sound 0x44 each); 0xC0 = wait for the set's clip (0x80:
--     sound 0x45, then 0x46); any other mode: clip = +5 (mode 0x04) or +6 (0x08), 0x10 = at its end at
--     once, 0x20 = the character is put on the set's joint +8 first, 0x40 = then wait like 0xC0, else
--     0x80 = sound 0x45. Played at 0.5 a tick, loop mode 0.
-- ROUND 6 (from code): native 96 tests a row's open flag only when the row HAS one (+0x0E != 0): state 0 on a
-- flagless door always opens, state 2 always closes (Door23 refused the close - those 29 kind-2 doors never shut);
-- a come-near door row on the same plane as a warp row opens on the touch that starts the warp (both scripts start
-- together). Lift rides: models/LiftDoors.
-- RECONSTRUCTED / NOT DONE: native 97's character parts (0x20, the step of modes 1 / 2: the character
-- calls 0x801845E4 / 0x8018AACC belong to the field's character code) are logged, not acted; the door
-- sounds are left to the existing sound hooks.
--
-- Installed by one "-- models r5" line at the end of field/FieldProps.lua (wraps load / play / update /
-- natives there and field/Door23's set).

local M = {}
M.OFF = false
M.RATE = 0.5 * 60 -- clip frames per second (0.5 a 60 Hz tick)
M.stats = { looping = 0, doorsBySet = 0, remapped = 0, n97 = 0, n97char = 0, held = 0 }

local floor = math.floor
-- the game's sound call (0x80166A28(id)): the same ids ColosseumAudio.play takes
function M.sound(f, id)
  M.stats.sounds = (M.stats.sounds or 0) + 1
  pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end)
end
local function num(v) return type(v) == "number" and v or 0 end

-- the room set (1-based) a door row's object id names
function M.setOf(row)
  local m = row and row.model
  if type(m) ~= "number" or m <= 0 then return nil end
  local low = m % 0x10000
  if low < 0x1000 or low >= 0x2000 then return nil end
  return low - 0x1000 + 1
end

local function doorTable(f)
  local ok, t = pcall(function() return require("src.colosseum.field.Door23").table(f) end)
  return ok and t or nil
end

local function roomId(f) return f and f.rec and f.rec.field and f.rec.field.rid end

-- story64: a play-once clip ends AT its end frame (HSD's end frame = c.frames, the last key's frame): loop mode 0
-- holds that frame. Round 5 stopped one frame short (frames - 1): Pyrite's gate (M2_enter_1F set 1, two leaves
-- turned 0.07 rad about a pivot 185 units away) stayed 1.6 units ajar and showed what stood behind it.
M.END64 = true
local function clipFrames(c) return c and math.max(0, (c.frames or 1) - (M.END64 and 0 or 1)) or 0 end

-- play clip k (0-based, the disc's numbering) once and hold; atEnd = start at its last frame
function M.hold(a, k, atEnd)
  local Actor = require("src.colosseum.field.FieldActor")
  local c = k and k >= 0 and Actor.clip(a.m, k + 1) or nil
  if not c then return nil end
  a.loop = nil
  a.clip, a.clipIx, a.frame = c, k + 1, atEnd and math.max(0, clipFrames(c) - (M.END64 and 1 or 0)) or 0 -- story64: "at its end" = end - 1.0 (0x80116B54), played on to the end
  a.hold = true
  if a.ambSet then a.paHeld = true; if a.matFrame then a.matFrame = nil end end -- a big set: models/Ambient stops looping it
  M.stats.held = M.stats.held + 1
  return c
end

-- after FieldProps:load - doors by set index, every other set loops its first clip
function M.load(P)
  if M.OFF then return end
  local f = P.f
  local bySet = {}
  for _, a in ipairs(P.list) do if a.prop and a.prop.set then bySet[a.prop.set] = a end end
  -- r5 (lift doors): a door row may name a BIG set (the tower lift's doors are one of the room's moving big
  -- sets, models/Ambient, looping its first clip until the floor load / native 96 / 97 holds it)
  for _, a in ipairs(P.ambient or {}) do if a.ambSet and not bySet[a.ambSet] then bySet[a.ambSet] = a end end
  local rid = roomId(f)
  local doors = doorTable(f)
  local taken = {}
  if doors and rid then
    for id, row in pairs(doors) do
      if row.room == rid then
        local a = bySet[M.setOf(row) or -1]
        if a then
          a.doorRow = row
          if row.open >= 0 or row.close >= 0 or row.opened >= 0 or row.closed >= 0 then taken[a] = true end
          local d = P.doors[id]
          if d and d.a ~= a then
            if d.a.door == id then d.a.door = nil end
            d.a = a
            M.stats.remapped = M.stats.remapped + 1
          elseif not d then
            P.doors[id] = { a = a, x = 0, y = -1e9, z = 0, set = true } -- no trigger plane: scripts / the floor load only
          end
          a.door = id
          M.stats.doorsBySet = M.stats.doorsBySet + 1
        end
      end
    end
  end
  local Actor = require("src.colosseum.field.FieldActor")
  for _, a in ipairs(P.list) do
    if not taken[a] then
      local c = Actor.clip(a.m, 1)
      if c and (c.frames or 0) > 1 then
        a.loop, a.clip, a.clipIx, a.frame, a.state = true, c, 1, 0, "loop"
        M.stats.looping = M.stats.looping + 1
      end
    end
  end
end

-- the clip stepping of every prop at 0.5 a tick (FieldProps:update's own stepping ran at 1 a tick)
local stepList = {}
function M.step(P, dt)
  for i = #stepList, 1, -1 do stepList[i] = nil end
  for _, a in ipairs(P.list) do stepList[#stepList + 1] = a end
  for _, a in ipairs(P.ambient or {}) do if a.paHeld then stepList[#stepList + 1] = a end end
  for _, a in ipairs(stepList) do
    local c = a.clip
    if c then
      local last = clipFrames(c)
      local rk = a.rate29 or 1 -- xdcut10: XD 45.29's script rate (x 0.5 a tick); nil (= 1) for every Colosseum set
      if a.loop then
        a.frame = (a.frame + dt * M.RATE * rk) % math.max(1, last + (M.END64 and 0 or 1)) -- story64: the loop period stays c.frames
      else
        a.frame = math.min(last, a.frame + dt * M.RATE * rk)
        if a.frame >= last and not a.hold then
          a.state = a.after or a.state
          if a.state == "closed" and not a.doorRow then a.clip = false; a.frame = 0 end
        end
      end
    end
  end
end

-- native 96 per the row's clips (after Door23.set did the flags / collision); returns the ticks to wait
function M.door(f, id, state, did)
  local P = f.props
  local d = P and P.doors and P.doors[id]
  local a = d and d.a
  local row = a and a.doorRow
  if not (row and did) then return nil end
  local c
  if state == 0 then c = M.hold(a, row.open, false)
  elseif state == 2 then c = M.hold(a, row.close, false)
  elseif state == 1 then if row.opened >= 0 then c = M.hold(a, row.opened, false) else M.hold(a, row.open, true) end
  elseif state == 3 then if row.closed >= 0 then c = M.hold(a, row.closed, false) else M.hold(a, row.close, true) end end
  a.state = (state == 0 or state == 1) and "open" or "closed"
  if c and (state == 0 or state == 2) then M.sound(f, row.kind == 3 and 0x4BE or 0x44) end
  if c and (state == 0 or state == 2) then return floor(clipFrames(c) * 60 / M.RATE + 0.5) end
  return 0
end

-- native 97 (see the header); returns result, ticks to wait
function M.n97(f, a, log)
  M.stats.n97 = M.stats.n97 + 1
  local id, mode = num(a[3]), num(a[4]) % 0x10000
  local doors = doorTable(f)
  local row = doors and doors[id]
  local P = f.props
  local d = P and P.doors and P.doors[id]
  local act = d and d.a
  if not row or row.model == 0 then return -1, 0 end
  if not act then
    if log then log(("native 97 door %d mode 0x%X: no set in this room"):format(id, mode)) end
    return -1, 0
  end
  local Actor = require("src.colosseum.field.FieldActor")
  local function ticks(c) return c and floor(clipFrames(c) * 60 / M.RATE + 0.5) or 0 end
  if (mode >= 1 and mode <= 2) or (mode >= 0x81 and mode <= 0x82) then
    -- open, (the character steps through: not acted), close; waits for both clips
    local c1 = row.open >= 0 and Actor.clip(act.m, row.open + 1) or nil
    local c2 = row.close >= 0 and Actor.clip(act.m, row.close + 1) or nil
    M.stats.n97char = M.stats.n97char + 1
    if c1 then M.hold(act, row.open, false) end
    if mode >= 0x80 then M.sound(f, 0x44) end
    if c2 then act.queue = { k = row.close, delay = clipFrames(c1) } end
    return 0, ticks(c1) + ticks(c2)
  elseif mode == 0xC0 then
    local c = act.clip
    if c and not act.loop then return 0, floor(math.max(0, clipFrames(c) - act.frame) * 60 / M.RATE + 0.5) end
    return 0, 0
  end
  local k = (floor(mode / 4) % 2 == 1) and row.clip5 or ((floor(mode / 8) % 2 == 1) and row.clip6 or -1)
  if not k or k < 0 then return -1, 0 end
  if floor(mode / 0x20) % 2 == 1 then
    M.stats.n97char = M.stats.n97char + 1
    if log then log(("native 97 door %d mode 0x%X: the character is put on joint %s (not acted)"):format(id, mode, tostring(row.joint))) end
  end
  local c = M.hold(act, k, floor(mode / 0x10) % 2 == 1)
  if not c then return -1, 0 end
  if floor(mode / 0x40) % 2 == 1 then
    if mode >= 0x80 then M.sound(f, 0x45); M.sound(f, 0x46) end
    if floor(mode / 0x10) % 2 == 0 then return 0, ticks(c) end
  elseif mode >= 0x80 then M.sound(f, 0x45) end
  return 0, 0
end

-- a queued second clip (native 97's close after open)
local function queued(P, dt)
  for _, a in ipairs(P.list) do
    local q = a.queue
    if q then
      q.delay = q.delay - dt * M.RATE
      if q.delay <= 0 then a.queue = nil; M.hold(a, q.k, false) end
    end
  end
end

function M.install(P)
  if type(P) ~= "table" or P._propAnim then return end
  P._propAnim = true
  pcall(function() require("src.colosseum.models.ScenePose").install() end) -- r5: no T-pose from a bind-pose clip (models/ScenePose)
  pcall(function() require("src.colosseum.models.LiftDoors").install() end) -- r6: lift rides open / close / ride their door sets (models/LiftDoors)
  pcall(function() require("src.colosseum.models.RideRoom7").wrapDraw(P) end) -- r7: native 114 hides / shows a set (models/RideRoom7)
  pcall(function() require("src.colosseum.models.RuiRoute8").install() end) -- r8: Rui's lift route in 3D + floor follow (models/RuiRoute8)
  pcall(function() require("src.colosseum.models.LockIdle8").install() end) -- r8: native 32 stands Wes / Rui on idle (0x8012BCA4 -> pad mover), models/LockIdle8
  pcall(function() require("src.colosseum.models.Ride9").install() end) -- r9: native 70 / 168 a character rides another's joint (the Stand thugs in the truck), models/Ride9
  local oLoad, oUpdate, oNat, oPlay = P.load, P.update, P.natives, P.play
  P.load = function(self, rec, ...)
    local r = oLoad(self, rec, ...)
    pcall(function() require("src.colosseum.models.DoorArea15").floorChange(self.f) end) -- r15: the floor start clears area-1 / area-2 door flags (models/DoorArea15), before the setup's floor load
    local ok, e = pcall(M.load, self)
    if not ok then M.stats.lastError = e end
    return r
  end
  P.play = function(self, a, ...)
    a.loop, a.hold, a.queue = nil, nil, nil
    return oPlay(self, a, ...)
  end
  P.update = function(self, dt, ...)
    pcall(function() require("src.colosseum.models.SkyFar").field(self.f) end) -- the room's sky past the field's far plane (models/SkyFar)
    if M.OFF then return oUpdate(self, dt, ...) end
    -- FieldProps' own pass: the ambient sets + round 8's distance rule; its clip stepping sees no clips
    local saved = {}
    for i, a in ipairs(self.list) do saved[i] = a.clip; a.clip = false end
    local r = oUpdate(self, dt, ...)
    for i, a in ipairs(self.list) do if a.clip == false then a.clip = saved[i] end end
    pcall(queued, self, dt)
    M.step(self, dt)
    pcall(function() require("src.colosseum.models.RideRoom7").update(self, dt) end) -- r7: the ride room's riders, native 34's queued call
    return r
  end
  P.natives = function(self, t, log, ...)
    local r = oNat(self, t, log, ...)
    local f = self.f
    t[97] = function(_, th, a)
      local ok, res, wait = pcall(M.n97, f, a, log)
      if not ok then M.stats.lastError = res; return -1 end
      if wait and wait > 0 and th then th.wait, th.state = wait, "wait" end
      return res
    end
    pcall(function() require("src.colosseum.models.RideRoom7").natives(self, t, log) end) -- r7: natives 31 / 34 / 114 / 197
    pcall(function() require("src.colosseum.models.SetClip11").natives(self, t, log) end) -- r11: natives 115 / 116 / 117 on field-room sets (models/SetClip11)
    return r
  end
  -- Door23's native 96: its flags / collision, then the row's own clips at 0.5 a tick
  local okD, D23 = pcall(require, "src.colosseum.field.Door23")
  if okD and D23 and not D23._propAnim then
    D23._propAnim = true
    -- a come-near door row fires when Wes STEPS ONTO its plane (the trigger's enter), not every frame he stands
    -- in it: the 31 door rows without an open flag (the labs', tower's, casino's, M4's lift and inner doors,
    -- kind 2) re-ran native 96 state 0 each frame - with a script's close (state 2) the lift doors closed and
    -- reopened over and over (user bug)
    local oTouch = D23.touch
    D23.touch = function(f, ...)
      if M.OFF or type(f) ~= "table" or type(f.touching) ~= "table" then return oTouch(f, ...) end
      local prev = f._paTouch or {}
      local now, fresh = {}, {}
      for _, t in ipairs(f.touching) do
        if t.id ~= nil then now[t.id] = true; if not prev[t.id] then fresh[#fresh + 1] = t end end
      end
      f._paTouch = now
      local all = f.touching
      f.touching = fresh
      -- r6: a house door's come-near row (method 2) shares its plane with the WARP row (method 1): the game starts
      -- both scripts on the same touch (common fn 5 opens the door while fn 4's fade runs); Door23.touch skipped
      -- every touch once the warp's fade had begun, so no house / shop door ever opened on the way in
      local ev = f.events
      local ph = ev and ev.phase
      if ph == "out" and #fresh > 0 then ev.phase = nil end
      local ok, e = pcall(oTouch, f, ...)
      if ev and ph and ev.phase == nil then ev.phase = ph end
      f.touching = all
      if not ok then error(e, 0) end
    end
    local oSet = D23.set
    D23.set = function(f, id, state, ...)
      -- r6 (from code, 0x80116A3C): state 2 tests the open flag only when the row HAS one (+0x0E != 0); a flagless
      -- door (the 29 lift / lab / tower rows) always closes - Door23 returned at once, so those doors never closed
      if not M.OFF and state == 2 then
        local doors = D23.table(f)
        local row = doors and doors[id]
        if row and (row.flag or 0) == 0 then
          if row.obj and row.obj >= 0 then
            local sc = f.scripts
            if sc and sc.objects21 then sc.objects21[row.obj] = true end
            pcall(require("src.colosseum.field.Field21").setObject, f, row.obj, true)
          end
          D23.stats.closed = D23.stats.closed + 1
          M.stats.flaglessCloses = (M.stats.flaglessCloses or 0) + 1
          local ok, w = pcall(M.door, f, id, 2, true)
          return 0, ok and w or 0
        end
      end
      local s0 = D23.stats.opened + D23.stats.closed
      local res, wait = oSet(f, id, state, ...)
      local did = D23.stats.opened + D23.stats.closed ~= s0
      if not M.OFF then
        local ok, w = pcall(M.door, f, id, state, did)
        if ok and w then wait = w end
      end
      return res, wait
    end
  end
end

function M.hudLine()
  local s = M.stats
  return ("propanim looping %d doorsBySet %d remapped %d held %d n97 %d (char %d)"):format(s.looping, s.doorsBySet, s.remapped, s.held, s.n97, s.n97char)
end

return M
