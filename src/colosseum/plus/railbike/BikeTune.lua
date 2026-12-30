-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAILBIKE round 1: BIKE TUNING (COLOSSEUM_PLUS.md 42.2) - replaces the ORE SPRINGS' "recorded only" placeholder.
--
-- The journey bike gets four SLOTS - SPEED, HANDLING, BOOST, JUMP - and PARTS that fit them (each part: one slot, a level).
-- GREASE's workshop in Pyrite (quest `bike`) fits / swaps them. Parts come from quests, road secrets and (later) BUILD's
-- metal. The fitted levels change the ride (road/RoadPatch's constants, set from their round-start values every frame):
--   SPEED     cruise x (1 + 0.07 L), acceleration x (1 + 0.10 L)
--   HANDLING  turn rate x (1 + 0.15 L), off-road grip pulled toward the road's by 0.15 L
--   BOOST     boost top speed x (1 + 0.08 L), the boost tank refills 25 % faster a level
--   JUMP      JUMP (Space / pad Y / the touch JUMP button) - a hop off the ground at 40+ u/s: lift JUMP_V[L] u/s against
--             GRAVITY; while in the air the JUMP GAPS' edges (dry cracks across a road secret's gate) let the bike over
-- THE JUMP GAPS (M.GAPS): on R1 and R2 an old fenced DIRT TRACK yard off the road whose gate washed out into a crack - the
-- fence (scrap fence runs, colliders all round) and the crack (colliders across the gate, PARKED while the bike is in the
-- air) keep it shut to anyone who cannot jump; a part crate waits inside (quest `bike`'s roadAdds). Never a soft-lock: the
-- bike jumps in, so it is inside to jump out; FLY works there.
-- TIME TRIALS (M.trial*): every land road, end to end on the bike, once GREASE signs Wes up (bike.trials): the clock runs
-- from the gate Wes rode in by to the other end (paused while a road event, a battle or a text box holds the ride); the best per road (either way) is kept, beating the road's MARK the first
-- time anywhere wins the RACING GEARS. The ONLINE LEADERBOARD format (M.trialRecord / encode / decode) is designed here,
-- not wired (a later round posts it through the world hub).
-- Hooks (one tagged line each, "-- railbike1"): road/RoadPatch.update (M.ride), RoadPatch.updateSegment (M.segment),
-- RoadPatch.drawHud (M.hud). Item rows are added to plus/items/PlusItems' table (KEY ITEMS) when this module loads.
-- Original code, no disc data (a disc sound by its number only).

local M = {}
M.SLOTS = { "speed", "handling", "boost", "jump" }
M.SLOT_TITLE = { speed = "SPEED", handling = "HANDLING", boost = "BOOST", jump = "JUMP" }
M.MAX_LEVEL = 3
-- the parts: key -> { slot, level, row (a + item row, KEY ITEMS), owned = a + flag (default items.has_<key>) }
M.PARTS = {
  ore_springs = { slot = "handling", level = 1, owned = "sq18.key" },         -- LEGENDS' SQ18 (TIMEKEEPER PIKE)
  hop_kit = { slot = "jump", level = 1, row = 0x7EA1 },                         -- GREASE's welcome
  rail_bearings = { slot = "speed", level = 1, row = 0x7EA2 },                  -- the rail quest (the depot's dispatcher)
  cipher_nitro = { slot = "boost", level = 1, row = 0x7EA3 },                   -- the first CIPHER hijack foiled
  dune_forks = { slot = "handling", level = 2, row = 0x7EA4 },                  -- R1's DIRT TRACK yard (a jump gap)
  racing_gears = { slot = "speed", level = 2, row = 0x7EA5 },                   -- the first TIME TRIAL mark beaten
  kicker_springs = { slot = "jump", level = 2, row = 0x7EA6 },                  -- R2's DIRT TRACK yard (a jump gap)
  -- railbike2: built by TALLY from ORRE OUTPOSTS' materials (BUILD's bag: plus/outpost/OutpostState, read / take only)
  orre_alloy_frame = { slot = "speed", level = 3, row = 0x7EA7, recipe = { metal = 6, plank = 2 } },
  tuned_turbo = { slot = "boost", level = 2, row = 0x7EA8, recipe = { metal = 4, glass = 2 } },
}
M.PASS_ROW = 0x7EA0     -- the RAIL PASS (quest rail)
M.ORDER = { "hop_kit", "kicker_springs", "rail_bearings", "racing_gears", "orre_alloy_frame", "ore_springs", "dune_forks", "cipher_nitro", "tuned_turbo" }
M.CRAFT = { "orre_alloy_frame", "tuned_turbo" } -- railbike2: TALLY's builds (recipes on the parts)
-- can a recipe be paid from an outpost record o (pure over OutpostState.count)? -> ok, missing material id
function M.canCraft(o, key, count)
  local p = M.PARTS[key]
  if not (p and p.recipe) then return false, nil end
  for id, n in pairs(p.recipe) do if (count(o, id) or 0) < n then return false, id end end
  return true
end
M.JUMP_V = { 95, 125, 150 }
M.GRAVITY = 320
M.JUMP_MIN_SPEED = 40
M.JUMP_SOUND = 0x3C5    -- a short disc sound (by reference)
M.TRIAL_FLAG = "bike.trials"
M.stats = { jumps = 0, landed = 0, gapPasses = 0, gapBlocks = 0, trialsStarted = 0, trialsDone = 0, applied = 0, built = 0, rowsAdded = 0 }

-- ---- the item rows (KEY ITEMS: plus/items/PlusItems' table) -------------------------------------------------------
function M.installRows()
  if M._rows then return end
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if not ok or type(PI) ~= "table" or not PI.ROWS then return end
  M._rows = true
  local function add(row, key)
    if PI.ROWS[row] == nil then PI.ROWS[row] = { key = key, id = row }; PI.BY_KEY[key] = PI.ROWS[row]; M.stats.rowsAdded = M.stats.rowsAdded + 1 end
  end
  add(M.PASS_ROW, "rail_pass")
  for key, p in pairs(M.PARTS) do if p.row then add(p.row, key) end end
end

-- ---- the store -------------------------------------------------------------------------------------------------------
local function session() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end
local function store(s) s = s or session(); return s and s.store end
function M.owns(st, key)
  local p = M.PARTS[key]
  if not (p and st) then return false end
  return st:flag(p.owned or ("items.has_" .. key)) and true or false
end
function M.give(st, key)
  local p = M.PARTS[key]
  if not (p and st) or p.owned then return false end
  local had = M.owns(st, key)
  st:setFlag("items.has_" .. key, true)
  return not had
end
function M.fitted(st, slot)
  local k = st and st:var("bike.fit_" .. slot)
  if type(k) == "string" and M.PARTS[k] and M.PARTS[k].slot == slot and M.owns(st, k) then return k end
  return nil
end
function M.fit(st, slot, key)
  if not st then return false end
  if key == nil or key == false then st:setVar("bike.fit_" .. slot, false); return true end
  local p = M.PARTS[key]
  if not (p and p.slot == slot and M.owns(st, key)) then return false end
  st:setVar("bike.fit_" .. slot, key)
  return true
end
function M.level(st, slot)
  local k = M.fitted(st, slot)
  return k and M.PARTS[k].level or 0
end
function M.levels(st)
  local o = {}
  for _, s in ipairs(M.SLOTS) do o[s] = M.level(st, s) end
  return o
end
-- the parts Wes owns for a slot (in M.ORDER)
function M.ownedFor(st, slot)
  local out = {}
  for _, k in ipairs(M.ORDER) do if M.PARTS[k].slot == slot and M.owns(st, k) then out[#out + 1] = k end end
  return out
end

-- ---- pure: the ride's numbers for a set of levels -------------------------------------------------------------------
-- base = { CRUISE, BOOST, ACCEL, TURN, GRIP = { [kind] = g } } -> the tuned set
function M.tuned(base, lv)
  lv = lv or {}
  local s, h, b = lv.speed or 0, lv.handling or 0, lv.boost or 0
  local o = { CRUISE = base.CRUISE * (1 + 0.07 * s), ACCEL = base.ACCEL * (1 + 0.10 * s), TURN = base.TURN * (1 + 0.15 * h),
    BOOST = base.BOOST * (1 + 0.07 * s) * (1 + 0.08 * b), GRIP = {}, REFILL = 1 + 0.25 * b }
  for k, g in pairs(base.GRIP or {}) do o.GRIP[k] = g + (1 - g) * math.min(1, 0.15 * h) end
  return o
end
function M.jumpV(lv) local j = (lv and lv.jump) or 0; return j > 0 and M.JUMP_V[math.min(#M.JUMP_V, j)] or nil end
-- the air time and the ground covered by a jump at speed v
function M.jumpReach(vy, v) local t = 2 * vy / M.GRAVITY; return t, t * (v or 0) end

-- the stat line for the workshop ("SPEED 1/3  HANDLING 0/3 ...")
function M.statLine(st)
  local lv = M.levels(st)
  local parts = {}
  for _, s in ipairs(M.SLOTS) do parts[#parts + 1] = ("%s %d/%d"):format(M.SLOT_TITLE[s], lv[s], M.MAX_LEVEL) end
  return table.concat(parts, "  ")
end

-- ---- the ride (road/RoadPatch.update, every ride frame on a road segment, after the bike moved) ---------------------
local function RPm() return package.loaded["src.colosseum.plus.road.RoadPatch"] end
function M.base(R)
  if not M.BASE then
    local g = {}
    for k, v in pairs(R.GRIP or {}) do g[k] = v end
    M.BASE = { CRUISE = R.CRUISE, BOOST = R.BOOST, ACCEL = R.ACCEL, TURN = R.TURN, GRIP = g }
  end
  return M.BASE
end
function M.apply(R, lv)
  local t = M.tuned(M.base(R), lv)
  R.CRUISE, R.BOOST, R.ACCEL, R.TURN = t.CRUISE, t.BOOST, t.ACCEL, t.TURN
  for k, g in pairs(t.GRIP) do R.GRIP[k] = g end
  M.stats.applied = M.stats.applied + 1
  return t
end

-- the JUMP button: Space, pad Y, the touch JUMP button (RideInput9's list, wrapped once)
local function jumpHeld()
  local k = love and love.keyboard and love.keyboard.isDown
  if k and k("space") then return true end
  local ok, js = pcall(love.joystick.getJoysticks)
  for _, j in ipairs(ok and js or {}) do
    local okP, pad = pcall(j.isGamepad, j)
    if okP and pad then local okD, d = pcall(j.isGamepadDown, j, "y"); if okD and d then return true end end
  end
  local RI = package.loaded["src.colosseum.plus.road.RideInput9"]
  if RI and RI.touch then for _, which in pairs(RI.touch.held or {}) do if which == "jump" then return true end end end
  return M.injectJump == true
end
function M.installInput()
  if M._input then return end
  local ok, RI = pcall(require, "src.colosseum.plus.road.RideInput9")
  if not ok or type(RI) ~= "table" then return end
  M._input = true
  RI.SWALLOW_PAD.y = true
  local ob = RI.buttons
  RI.buttons = function(L, st, ...)
    local list = ob(L, st, ...)
    if st and st.mode == "ride" and M.jumpV(M.levels(store())) then
      local u = L.u or 1
      local r = math.floor(40 * u)
      local v = L.view
      local x0 = v.x + v.w - r * 2.6
      local yA = v.y + v.h - math.floor(46 * u) * 2.6
      list[#list + 1] = { id = "jump", label = "JUMP", x = x0 - r * 5, y = yA - r * 1.9, w = r * 2, h = r * 2, r = r }
    end
    return list
  end
end

-- railbike2: ENTER on foot by the parked bike: Enter is the keyboard's A (talk / look / open) AND the bike's GET ON. With
-- something to act on in front of Wes (a + object trigger the A would run, a person he faces), Enter goes to it; E (and pad X,
-- touch OFF/ON) still mount. RoadPatch.readRide is wrapped once (the module's function, no edit to its file).
function M.aTargetAhead(f)
  if not f then return false end
  local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
  if okN and n and n ~= (RPm() and RPm().state and RPm().state.rider) then return true end
  local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]
  local st = OP and OP.state
  if st and st.f == f and f.player and OP.facingTrigger then
    local okT, e = pcall(OP.facingTrigger, st.entries, f.player)
    if okT and e then return true end
  end
  return false
end
function M.installEnter()
  local R = RPm()
  if not R or R._rbEnter then return end
  R._rbEnter = true
  local o = R.readRide
  R.readRide = function(f, ...)
    local steer, throttle, brake, boost, act = o(f, ...)
    local st = R.state
    if act and st and st.mode ~= "ride" and not R.inject then
      local k = love and love.keyboard and love.keyboard.isDown
      local onlyEnter = k and (k("return") or k("kpenter")) and not k("e")
      if onlyEnter and M.aTargetAhead(f) then
        act = false
        M.stats.enterToA = (M.stats.enterToA or 0) + 1
        -- (on the press only: Enter is handed to the A - a + person, else the object trigger in front)
      end
    end
    return steer, throttle, brake, boost, act
  end
end

-- the key itself: Enter on foot on a road with an A target ahead runs that A (a + person, else the object trigger) before
-- the field sees the key (the session's keypressed wrapped once, as road/RideInput9 does for the bike's own keys)
function M.installEnterKey(session)
  if type(session) ~= "table" or session._rbEnterKey then return end
  local okK, oKey = pcall(function() return session.keypressed end)
  if not (okK and type(oKey) == "function") then return end
  session._rbEnterKey = true
  M.stats.enterKeyInstalled = true
  session.keypressed = function(self, key, ...)
    M.stats.keysSeen = (M.stats.keysSeen or 0) + 1
    if key == "return" or key == "kpenter" then
      local R = RPm()
      local st = R and R.state
      local s = session and (function() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end)()
      local PF = s and s.field -- (the + field: its pressA / idle; ObjectPrompts takes it as `pf`)
      local okF, f = pcall(function() return PF:field() end)
      M.stats.enterWhy = ("st %s foot %s f %s ahead %s"):format(tostring(st ~= nil), tostring(st and st.mode ~= "ride"), tostring(okF and f == (st and st.f)), tostring(okF and M.aTargetAhead(f)))
      if st and st.isSegment and st.mode ~= "ride" and okF and f == st.f and M.aTargetAhead(f) then
        local okI, idle = pcall(function() return PF:idle(f) end)
        if okI and idle then
          local took = false
          if PF.pressA then local okA, r = pcall(PF.pressA, PF); took = okA and r end
          local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]
          if not took and OP and OP.pressTrigger then local okT, r = pcall(OP.pressTrigger, PF); took = okT and r end
          if took then M.stats.enterA = (M.stats.enterA or 0) + 1; return true end
          M.stats.enterWhy = "idle, not taken"
        else
          local names = {}
          for _, th in ipairs(s.runner and s.runner.threads or {}) do names[#names + 1] = tostring(th.ref) end
          M.stats.enterWhy = ("not idle: battle %s evbusy %s bag %s runner [%s]"):format(tostring(f.battle ~= nil), tostring(f.events and f.events:busy()), tostring(f.bag and f.bag.ui ~= nil), table.concat(names, ","))
        end
      end
    end
    return oKey(self, key, ...)
  end
end

-- one ride frame: tuning, the jump, the gaps' colliders
function M.ride(st, dt, boost)
  if not (st and st.isSegment and st.mode == "ride") then return end
  local R = RPm()
  if not R then return end
  M.installInput()
  local s = store(st.session)
  local lv = M.levels(s)
  local t = M.apply(R, lv)
  if not st.boosting and t.REFILL > 1 then st.boostT = math.min(3, (st.boostT or 0) + dt * 3 / 8 * (t.REFILL - 1)) end
  -- the jump
  local J = st.rbJump
  local held = jumpHeld()
  local vy0 = M.jumpV(lv)
  if not J and held and not st.rbJumpWas and vy0 and math.abs(st.v or 0) >= M.JUMP_MIN_SPEED then
    J = { h = 0, vy = vy0 }
    st.rbJump = J
    M.stats.jumps = M.stats.jumps + 1
    M.park(st, true)
    pcall(function() require("src.colosseum.ColosseumAudio").play(M.JUMP_SOUND, st.f and st.f.cache) end)
  end
  st.rbJumpWas = held
  if J then
    J.vy = J.vy - M.GRAVITY * dt
    J.h = J.h + J.vy * dt
    if J.h <= 0 then
      st.rbJump = nil
      M.stats.landed = M.stats.landed + 1
      M.park(st, false)
      st.pitch = (st.pitch or 0) + 0.04 -- a little nose-down bump on landing (RideFx smooths it out)
    else
      st.y = st.y + J.h
      st.pitch = (st.pitch or 0) - 0.006 * (J.vy > 0 and 1 or -1)
    end
  end
end

-- park (move far off) / restore the jump gaps' crack colliders of this road (the fences stay). A circle of radius 0 still
-- pushes a body of its own radius (TerrainCollision adds the two), so a parked one is moved away, not shrunk; the circle
-- grid keeps it in its old bucket, where it no longer reaches anything.
M.PARK_OFF = 1e7
function M.park(st, on)
  for _, c in ipairs(st.rbCrack or {}) do c.x = on and (c.x0 + M.PARK_OFF) or c.x0 end
end

-- ---- the jump gaps ---------------------------------------------------------------------------------------------------
-- road units: the yard's centre (x across, z along), its radius, the gate's bearing (deg: 0 = toward +z ... measured from
-- the yard centre in road units, 90 = toward -x), the gap's half-width
M.GAPS = {
  { id = "r1_track", road = "plus:road_r1", x = 1104, z = 4000, r = 120, gate = 90, half = 44, part = "dune_forks", crate = { 1194, 4000 } },   -- (the road runs at x ~584 here: the gate faces it; the kit's yard probe: flat free land, relief 16 u; 3,700 u from JUMP's RUNNER'S PILLARS)
  { id = "r2_track", road = "plus:road_r2", x = -997, z = 3500, r = 120, gate = 270, half = 44, part = "kicker_springs", crate = { -1087, 3500 } }, -- (the road at x ~ -477; relief 19 u)
}
M.FENCE = "plus:lib_scrap_fence"
M.FENCE_LEN = 40
function M.gapsFor(room) local o = {}; for _, g in ipairs(M.GAPS) do if g.road == room then o[#o + 1] = g end end; return o end

-- the yard's ring (pure, road units): fence posts / collider points round the circle, leaving the gate open
function M.ringPoints(g, step)
  step = step or 10
  local pts, gate = {}, {}
  local n = math.max(12, math.floor(2 * math.pi * g.r / step))
  local ga = math.rad(g.gate)
  local gx, gz = g.x - math.sin(ga) * g.r, g.z + math.cos(ga) * g.r -- the gate's middle (bearing 90 = -x)
  for i = 0, n - 1 do
    local a = 2 * math.pi * i / n
    local x, z = g.x - math.sin(a) * g.r, g.z + math.cos(a) * g.r
    local d = math.sqrt((x - gx) ^ 2 + (z - gz) ^ 2)
    if d > g.half then pts[#pts + 1] = { x, z, a } end
  end
  -- the crack across the gate (a line of points through the gate's middle, along the ring's tangent)
  local tx, tz = math.cos(ga), math.sin(ga)
  for k = -math.floor(g.half / 8), math.floor(g.half / 8) do gate[#gate + 1] = { gx + tx * k * 8, gz + tz * k * 8 } end
  return pts, gate, { gx, gz }
end

-- build a road's yards (lazily, from M.segment on the first frame): fence models, ramps, the crack, colliders
function M.build(st)
  st.rbBuilt = true
  local f = st.f
  local gaps = M.gapsFor(f.rec and f.rec.name)
  if #gaps == 0 then return end
  local MI = require("src.colosseum.plus.PlusModelImport")
  local Actor = require("src.colosseum.field.FieldActor")
  local content = st.session and st.session.watcher and st.session.watcher.content
  local function model(id)
    local ok, m = pcall(MI.fieldModel, f, id, content)
    return ok and m and m.mesh and m or nil
  end
  local fenceM, gapM, rampM, postM = model(M.FENCE), model("plus:lib_rb1_gap"), model("plus:lib_rb1_ramp"), model("plus:lib_rb1_trial_post")
  local crateM = model("plus:lib_trail_box")
  st.rbCrack = st.rbCrack or {}
  st.decor = st.decor or {}
  local fr = st.frame
  local function put(m, lx, lz, fdeg, scale)
    if not m then return end
    local x, z = fr:toWorld(lx, lz)
    local y = st.coll:sample(x, z)
    local a = Actor.new(m, nil, x, y - 0.5, z, fr:facingToWorld(fdeg))
    a.radius = 0
    if scale then a.scale = scale end
    a.lodKeep = true
    st.decor[#st.decor + 1] = a
    return a
  end
  for _, g in ipairs(gaps) do
    local pts, gate, gm = M.ringPoints(g, 10)
    for _, p in ipairs(pts) do
      local x, z = fr:toWorld(p[1], p[2])
      st.coll:addCircle(x, z, 7)
    end
    -- the fence runs: one every FENCE_LEN along the ring, turned along its tangent
    local n = math.floor(2 * math.pi * g.r / M.FENCE_LEN)
    local ga = math.rad(g.gate)
    for i = 0, n - 1 do
      local a = 2 * math.pi * (i + 0.5) / n
      local lx, lz = g.x - math.sin(a) * g.r, g.z + math.cos(a) * g.r
      if math.sqrt((lx - gm[1]) ^ 2 + (lz - gm[2]) ^ 2) > g.half + 12 then put(fenceM, lx, lz, math.deg(a) + 90) end
    end
    -- the crack across the gate (its model runs along X: turned along the tangent), its colliders (parked in the air)
    put(gapM, gm[1], gm[2], g.gate + 90)
    for _, p in ipairs(gate) do
      local x, z = fr:toWorld(p[1], p[2])
      st.coll:addCircle(x, z, 9)
      local c = st.coll.circles[#st.coll.circles]
      c.r0, c.x0 = c.r, c.x
      st.rbCrack[#st.rbCrack + 1] = c
    end
    -- kicker ramps either side of the crack, a trial post at the yard's middle
    local ox, oz = -math.sin(ga), math.cos(ga) -- outward from the yard through the gate
    put(rampM, gm[1] + ox * 30, gm[2] + oz * 30, g.gate + 180)
    put(rampM, gm[1] - ox * 30, gm[2] - oz * 30, g.gate)
    put(postM, g.x, g.z + 70, 0)
    -- the part crate at the back of the yard, across from the gate (the bike lands and stops in the middle: the parked
    -- bike never stands between Wes and the crate - a person or the bike in front takes the A, ObjectPrompts)
    local crx, crz = (g.crate or { g.x, g.z })[1], (g.crate or { g.x, g.z })[2]
    put(crateM, crx, crz, g.gate)
    local cx, cz = fr:toWorld(crx, crz)
    st.coll:addCircle(cx, cz, 8)
    M.stats.built = M.stats.built + 1
  end
end

-- ---- time trials -------------------------------------------------------------------------------------------------------
-- the bests live in the + state's vars (saved with the slot): bike.best_<road> (s), bike.runs_<road>, bike.day_<road>,
-- bike.line_<road> (the leaderboard line). M.trialRec(s) -> { [road] = { best, runs, day, line } } (read back from them)
function M.trialRec(s)
  local vars = s and s.store and s.store.doc and s.store.doc.vars
  local out = {}
  for k, v in pairs(vars or {}) do
    local road = type(k) == "string" and k:match("^bike%.best_(.+)$")
    if road and type(v) == "number" then
      out[road] = { best = v, runs = vars["bike.runs_" .. road] or 0, day = vars["bike.day_" .. road], line = vars["bike.line_" .. road] }
    end
  end
  return out
end
-- the road's MARK (seconds): its length between the gates at a tuned-but-fair 280 u/s average (cruise is 300, boost 420)
function M.mark(length, gate) return math.floor(((length or 0) - 2 * (gate or 200)) / 280 + 0.5) end
function M.fmt(t)
  if not t then return "--:--.-" end
  local m = math.floor(t / 60)
  return ("%d:%04.1f"):format(m, t - m * 60)
end
-- the leaderboard record (designed for the online world / hub, not wired): one compact line per best
--   TT1|<road>|<dir ab / ba>|<tenths>|<levels s h b j>|<yyyy-mm-dd>|<player tag>
function M.trialRecord(road, dir, t, lv, day, tag)
  lv = lv or {}
  return { v = 1, road = road, dir = dir, tenths = math.floor((t or 0) * 10 + 0.5),
    tune = ("%d%d%d%d"):format(lv.speed or 0, lv.handling or 0, lv.boost or 0, lv.jump or 0), day = day or os.date("%Y-%m-%d"), tag = tag or "" }
end
function M.encode(r)
  local tag = tostring(r.tag or ""):gsub("[|%c]", ""):sub(1, 12)
  return ("TT%d|%s|%s|%d|%s|%s|%s"):format(r.v or 1, r.road, r.dir, r.tenths, r.tune, r.day, tag)
end
function M.decode(sx)
  local v, road, dir, tenths, tune, day, tag = tostring(sx):match("^TT(%d+)|([^|]+)|(%a%a)|(%d+)|(%d%d%d%d)|([%d%-]+)|(.*)$")
  if not v then return nil end
  return { v = tonumber(v), road = road, dir = dir, tenths = tonumber(tenths), tune = tune, day = day, tag = tag }
end
-- the board's order: best first (ties: the earlier day)
function M.rank(list)
  table.sort(list, function(a, b) if a.tenths ~= b.tenths then return a.tenths < b.tenths end return (a.day or "") < (b.day or "") end)
  return list
end

-- one segment frame (road/RoadPatch.updateSegment): build the yards once; run / finish the trial clock
function M.segment(st, dt)
  if not st.rbBuilt then local ok, e = pcall(M.build, st); if not ok then M.stats.buildErr = tostring(e) end end
  M.installRows()
  M.installEnter() -- railbike2
  -- railbike2: the parked bike is no person: ObjectPrompts lets a + PROP in front pass the A on to an object trigger, so the
  -- bike is tagged as one (it took the A off a crate it stood by)
  if st.rider and st.rider.plusKind == nil then st.rider.plusKind = "props" end
  if M.installEnterKey then M.installEnterKey(st.session) end
  if st.rbTrainView then return end -- railbike2: a rail ride's look at R7 (RailView) is no trial
  local s = st.session
  local stor = s and s.store
  if not (stor and stor:flag(M.TRIAL_FLAG)) or st.seg.sea or st.seg.seabed then return end
  local T = st.rbTrial
  if not T and not st.rbTrialSeen then
    st.rbTrialSeen = true
    if (st.startEnd == "a" or st.startEnd == "b") and st.segDef and st.segDef.bike ~= false then
      T = { from = st.startEnd, t = 0, road = (st.segDef.id or st.f.rec.name), mark = M.mark(st.seg.length, st.gateZ) }
      local rec = M.trialRec(s)[T.road]
      T.best = rec and rec.best
      st.rbTrial = T
      M.stats.trialsStarted = M.stats.trialsStarted + 1
    end
  end
  if not T or T.done then return end
  if not st.arriving then
    local f = st.f
    local paused = (s.runner and s.runner:busy()) or f.battle or (f.events and (f.events.box or f.events.choiceBox)) or st.forceStop
    if paused then T.paused = (T.paused or 0) + dt else T.t = T.t + dt end -- (a road event, a sight battle, a text box: the clock waits)
    return
  end
  T.done = true
  if st.arriving == T.from then T.void = true; return end -- (rode back out the way in: no time)
  local rec = M.trialRec(s)[T.road] or {}
  local newBest = not rec.best or T.t < rec.best
  local lv = M.levels(stor)
  if newBest then
    rec.best, rec.dir, rec.day = T.t, T.from == "a" and "ab" or "ba", os.date("%Y-%m-%d")
    rec.line = M.encode(M.trialRecord(T.road, rec.dir, T.t, lv, rec.day, require("src.colosseum.PlayerName").get()))
    stor:setVar("bike.best_" .. T.road, math.floor(T.t * 10 + 0.5) / 10)
    stor:setVar("bike.day_" .. T.road, rec.day)
    stor:setVar("bike.line_" .. T.road, rec.line)
  end
  rec.runs = (rec.runs or 0) + 1
  stor:setVar("bike.runs_" .. T.road, rec.runs)
  M.stats.trialsDone = M.stats.trialsDone + 1
  local beat = T.t <= T.mark
  local first = beat and not stor:flag("bike.mark_beaten")
  if first then stor:setFlag("bike.mark_beaten", true); M.give(stor, "racing_gears") end
  M.lastResult = { road = T.road, t = T.t, best = rec.best, newBest = newBest, mark = T.mark, beat = beat, first = first }
  -- the result is said in the place the road leads to (the road's room is gone by then)
  if s.runner then
    local vars = { road = T.road, time = M.fmt(T.t), best = M.fmt(rec.best), mark = M.fmt(T.mark) }
    s.runner:start("bike.trial_result", { interactive = true, fn = function(p)
      p.wait(1.2)
      p.speaker(nil)
      p.say(newBest and "bike.trial_new_best" or "bike.trial_time", vars)
      if beat then p.say("bike.trial_mark", vars) end
      if first then p.say("bike.trial_gears") end
    end })
  end
end

-- ---- the HUD (road/RoadPatch.drawHud) ----------------------------------------------------------------------------------
function M.hud(st, f, w, h, u)
  local T = st and st.rbTrial
  local g = love.graphics
  if T and not T.done then
    local fnt = f:font(math.floor(16 * (u or 1)))
    g.push("all")
    g.setFont(fnt)
    local lines = { ("TIME TRIAL  %s"):format(T.road), ("%s   MARK %s"):format(M.fmt(T.t), M.fmt(T.mark)), T.best and ("BEST %s"):format(M.fmt(T.best)) or "BEST --" }
    local bw = 0
    for _, l in ipairs(lines) do bw = math.max(bw, fnt:getWidth(l)) end
    local lh = fnt:getHeight() + 2
    local x0, y0 = 24 * (u or 1), 16 * (u or 1) -- (top left: the weather / wind line owns the top right)
    g.setColor(0, 0, 0, 0.5)
    g.rectangle("fill", x0 - 10, y0 - 6, bw + 20, #lines * lh + 12, 6, 6)
    for i, l in ipairs(lines) do
      if i == 2 then g.setColor(T.t <= T.mark and 0.7 or 1, T.t <= T.mark and 1 or 0.6, 0.5, 1) else g.setColor(1, 0.92, 0.7, 1) end
      g.print(l, x0, y0 + (i - 1) * lh)
    end
    g.pop()
  end
  -- the jump's prompt by a yard's gate (riding toward it, the part fitted)
  if st and st.mode == "ride" and st.rbCrack and #st.rbCrack > 0 and M.jumpV(M.levels(store(st.session))) then
    local near = false
    for _, c in ipairs(st.rbCrack) do if ((c.x0 or c.x) - st.x) ^ 2 + ((c.z) - st.z) ^ 2 < 160 * 160 then near = true; break end end
    if near and not st.rbJump then
      local fnt = f:font(math.floor(18 * (u or 1)))
      g.push("all"); g.setFont(fnt)
      local s2 = "JUMP: Space / Y / JUMP"
      local tw = fnt:getWidth(s2) + 30
      g.setColor(0, 0, 0, 0.55); g.rectangle("fill", (w - tw) / 2, h * 0.72, tw, fnt:getHeight() + 12, 6, 6)
      g.setColor(1, 0.86, 0.45, 1); g.print(s2, (w - tw) / 2 + 15, h * 0.72 + 6)
      g.pop()
    end
  end
end

M.installRows()
return M
