-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ PLUS UX round 2: OBJECT PROMPTS and DISTANCE ICONS (user request 2026-12-19: "When standing close to an
-- intractable object for the new quests have the player have a yellow ! Above his head and when standing next to and
-- looking at the object have a green A appear above his head. Also have a icon that appears on the interactable objects
-- from far away so they can tell what they need to do").
--
-- THE PROMPT over WES's head (COLOSSEUM+ objects only, from plus/ux/ObjectHints' registry):
--   * a YELLOW spiky "!" bubble (QuestMarkers' own art) while Wes is within ObjectHints.NEAR (30 u, 2x A's reach) of an
--     interactable object's footprint;
--   * a GREEN bubble with the A glyph when A would take that object NOW: M.aTarget walks PlusField:pressA's own order
--     (hm/HmObstacles: SURF's deep patch / a lift / a light shaft / HmObstacles.facing - the same function A calls; the
--     dark / fog offer; road/RoadFinds.pick on the room's + placement finds; a + person / the counter / any person in
--     front; then an object TRIGGER by M.facingTrigger - the same function the A hook below calls), so it never lies.
--     The glyph follows the device in use (ColoInput9): pad -> the button that makes A (front/Remap13), keyboard -> the key
--     that makes A ("ENTER" by default), touch -> "TAP" - and on touch the bubble itself is tappable (PlusField.touchpressed
--     wrapped once: a tap inside it = A).
--   Hidden in scenes (SceneCam), message boxes, menus, battles, fades, the room editor (QuestMarkers.quiet), and for spent /
--   solved / story-locked objects (ObjectHints: `when`, `once`, the script's own guard, a solved puzzle, a taken box).
-- A FOR OBJECT TRIGGERS: a trigger the registry calls an object (a lever / valve / crank box ...) also runs its script on A
--   while Wes faces it within HmObstacles.REACH (PlusField.pressA wrapped once, after every other taker); the walk-in stays,
--   and a walk-in right after an A press is held back until Wes steps away (no double run).
-- DISTANCE ICONS: a small camera-facing badge over each interactable object of the room (hand / gear / item / heal / "?" /
--   the HM's symbol - greyed with a lock while the party cannot use it - / the TYPE a type puzzle needs / the Light tier),
--   full up to M.ICON_FULL from Wes, faded out by M.ICON_FAR (signs sooner), depth-tested in the 3D pass (walls hide them),
--   a floor / ceiling on their screen size (phones), ONE batched draw (one atlas, one mesh). OPTIONS > TEXT & GAMEPLAY >
--   OBJECT ICONS (ColoOptionsSettings `objectIcons`, ON by default). All art is ORIGINAL, drawn at run time (no files).
-- Called from QuestMarkers.tick / draw3d (no shared file edited for the draw); vanilla runs never reach it (PlusBoot only).

local OH = require("src.colosseum.plus.ux.ObjectHints")

local M = {}
M.ON = true
M.RECHECK = 0.25
M.NEAR = OH.NEAR          -- u beyond a footprint: the yellow "!"
M.REACH = 15              -- = HmObstacles.REACH (an object trigger's A reach beyond its box)
M.FACE_DEG = 55           -- = HmObstacles.FACE_DEG
M.ICON_FULL = 300         -- u from Wes: full alpha
M.ICON_FAR = 560          -- u from Wes: gone
M.ICON_SIZE = 7.5         -- room units near the camera
M.ICON_MIN = 0.055        -- the smallest height as a share of the view's height (played: 0.034 / 0.045 read too small)
M.ICON_MAX = 0.085
M.MAX_ICONS = 40
M.BUBBLE_SIZE = 9.5
M.BUBBLE_MIN, M.BUBBLE_MAX = 0.085, 0.12 -- (played: at 0.06 the ENTER key cap was unreadable)
M.UNSUPPRESS = 12         -- u outside a trigger box before its walk-in runs again after an A press
M.stats = { ticks = 0, entries = 0, icons = 0, draws = 0, prompt = "-", greens = 0, aRuns = 0, taps = 0, held = 0, texErr = nil }
M.state = nil
M.suppress = {}
M.tapRect = nil

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ ux2: %s", s) end) end

-- ---- the option ---------------------------------------------------------------------------------------------------------
function M.iconsOn()
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "objectIcons")
  end)
  return not (ok and v == false)
end

-- ---- geometry ------------------------------------------------------------------------------------------------------------
local sqrt, abs, deg, atan2, max, min = math.sqrt, math.abs, math.deg, math.atan2, math.max, math.min

-- distance from (x, z) to an axis box { x0, z0, x1, z1 } and the vector to its nearest point
local function boxDist(b, x, z)
  local cx = max(b[1], min(b[3], x))
  local cz = max(b[2], min(b[4], z))
  local dx, dz = cx - x, cz - z
  return sqrt(dx * dx + dz * dz), dx, dz
end
M.boxDist = boxDist

-- the object trigger Wes faces within reach (the A hook's own test): list of entries with src == "trigger"
function M.facingTrigger(list, p)
  local best, bd
  for _, e in ipairs(list or {}) do
    if e.src == "trigger" and e.live then
      local t = e.ref
      if abs((p.y or 0) - (t.y or p.y or 0)) <= (t.h or 30) then
        local d, dx, dz = boxDist(e.box, p.x, p.z)
        if d <= M.REACH then
          local diff = abs((deg(atan2(dx, dz)) - (p.facing or 0) + 540) % 360 - 180)
          if d < 1 or diff <= M.FACE_DEG then if not bd or d < bd then best, bd = e, d end end
        end
      end
    end
  end
  return best
end

-- ---- the room's interactable objects --------------------------------------------------------------------------------------
local function cond(pf, f, c) if c == nil then return true end; local ok, v = pcall(pf.cond, pf, c, f); return ok and v and true or false end

local function floorY(f, x, z, y0)
  local c = f.coll
  if c and c.floorAt then local ok, y = pcall(c.floorAt, c, x, z, (y0 or 0) + 80, 300); if ok and type(y) == "number" then return y end end
  return y0 or 0
end

local function polyCentre(poly)
  local sx, sz, n = 0, 0, 0
  for _, v in ipairs(poly or {}) do local x, z = v.x or v[1], v.z or v[2]; if type(x) == "number" and type(z) == "number" then sx, sz, n = sx + x, sz + z, n + 1 end end
  if n == 0 then return nil end
  return sx / n, sz / n
end

-- an obstacle's footprint for the "!" (HmObstacles.facing's shapes: p14box, the kind's radius, a pool's radius)
local function obstacleBox(o, HO)
  if o.p14box then return o.p14box end
  local r = (o.kind == "water" or o.kind == "deep" or o.kind == "shaft") and (o.def.r or 24) or ((HO and HO.R and HO.R[o.kind]) or 8)
  if r < 0 then r = 8 end
  if o.kind == "climb" or o.kind == "gate" then r = max(r, (o.def.w or 48) / 2) end
  return { o.x - r, o.z - r, o.x + r, o.z + r }
end

local function obstacleSpent(o)
  if not o.alive then return true end
  if o.kind == "switch" and (o.pressed or o.latched) then return true end
  if o.kind == "type" and o.solved then return true end
  if (o.kind == "receiver" or o.kind == "statue") and o.lit and o.latched then return true end
  if o.kind == "statue" and o.lit then return true end -- play1: a glowing statue has nothing more to do (it is asked for again when a wrong one darkens it)
  return false
end

local function guardsHold(store, g)
  for _, x in ipairs(g or {}) do if (store:flag(x.flag) and true or false) ~= x.want then return false end end
  return true
end

-- a SEA: a pool wider than M.SEA_SPAN (its r, or its outline's extent - plusux3: a small pool can carry an outline too;
-- played: the HM canyon's 28 u pool got no "!" in round 2)
M.SEA_SPAN = 240
function M.isSea(def)
  if (tonumber(def.r) or 0) * 2 > M.SEA_SPAN then return true end
  if type(def.poly) == "table" then
    local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
    for _, v in ipairs(def.poly) do
      local x, z = v.x or v[1], v.z or v[2]
      if type(x) == "number" and type(z) == "number" then x0, z0, x1, z1 = min(x0, x), min(z0, z), max(x1, x), max(z1, z) end
    end
    return x1 > x0 and (x1 - x0 > M.SEA_SPAN or z1 - z0 > M.SEA_SPAN)
  end
  return false
end

-- league3: a RANGER CALL that can stand in for the HM (RangerCall.standIn's rule: built, unlocked, the party lacks the move
-- but holds the badge) or that clears the obstacle's kind lifts the padlock - A works there, the call answers
function M.callCan(session, f, hmId, o)
  local ok, r = pcall(function()
    local u = require("src.colosseum.plus.hm.HmObstacles").canUse(session, f, hmId)
    if u and (u.why == "no_badge" or u.why == "no_def") then return false end
    local Calls = require("src.colosseum.plus.ranger.RangerCalls")
    local c = hmId and Calls.forHm(hmId)
    if not (c and Calls.BUILT[c.id]) then c = o and Calls.forKind(o.kind) end
    return c ~= nil and Calls.BUILT[c.id] and Calls.unlocked(session.store, c.id) == true
  end)
  return ok and r == true
end

-- every live entry of the room on screen: { src, ref, hint, cell, x, y, z, box, live, locked, far, key }
-- lakebadge1 (user's R8, 2026-12-30): a lake is many water obstacles (one per piece of shore): its SURF badges stood in a row
-- of a dozen and more over each other. Only the nearest keeps its badge; another water's shows from WATER_APART u on.
M.WATER_APART = 900
function M.oneShoreBadge(list, p)
  if not p then return 0 end
  local w = {}
  for _, e in ipairs(list) do
    if e.src == "obstacle" and e.ref and e.ref.kind == "water" and not e.noIcon then w[#w + 1] = { e = e, d = (e.x - p.x) ^ 2 + (e.z - p.z) ^ 2 } end
  end
  table.sort(w, function(a, b) return a.d < b.d end)
  local kept, n = {}, 0
  for _, c in ipairs(w) do
    for _, k in ipairs(kept) do if (k.x - c.e.x) ^ 2 + (k.z - c.e.z) ^ 2 < M.WATER_APART ^ 2 then c.e.noIcon = true; n = n + 1; break end end
    if not c.e.noIcon then kept[#kept + 1] = c.e end
  end
  return n
end
function M.collect(session, f)
  local pf = session.field
  local store = session.store
  local c = session.watcher and session.watcher.content
  local out = {}
  local p = f.player
  local hmOk = {}
  local function canHm(id)
    if hmOk[id] == nil then
      local ok, u = pcall(function() return require("src.colosseum.plus.hm.HmObstacles").canUse(session, f, id) end)
      hmOk[id] = ok and u and u.ok and true or false
    end
    return hmOk[id]
  end
  -- obstacles (hm/HmObstacles' build of this room)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if st and st.f == f then
    for _, o in ipairs(st.list or {}) do
      local h = OH.forObstacle(o.def)
      local riding = o.kind == "water" and M.moving(f) == "surf" -- plusux3: no SURF badge over the water Wes is already riding
      if h and not riding and not obstacleSpent(o) and not (h.spent ~= nil and cond(pf, f, h.spent)) then
        local x, z = o.x, o.z
        if (type(x) ~= "number" or type(z) ~= "number") and o.def.poly then x, z = polyCentre(o.def.poly) end
        if type(x) == "number" and type(z) == "number" then
          local e = { src = "obstacle", ref = o, hint = h, cell = OH.cellOf(h), x = x, z = z, y = (o.y or 0) + (h.y or 20), far = h.far }
          e.box = (o.x == x and o.z == z) and obstacleBox(o, HO) or { x - 24, z - 24, x + 24, z + 24 }
          if h.icon == "hm" then e.locked = not canHm(h.hm) and not M.callCan(session, f, h.hm, o) end -- league3: a ranger call stands in = no padlock
          if h.icon == "type" and o.def.lend == false then
            local okC, list = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").candidates(f, o.def) end)
            e.locked = okC and type(list) == "table" and #list == 0
          end
          -- a SEA (an outline, or a pool wider than a room): no badge in mid-water and no "!" along every shore; the green A
          -- still shows while Wes faces the water (A asks SURF there)
          if (o.kind == "water" or o.kind == "deep") and M.isSea(o.def) then e.noIcon, e.noNear = true, true end
          e.live = true
          out[#out + 1] = e
        end
      end
    end
  end
  local set = pf and pf.roomSet and pf:roomSet(f)
  if set then
    -- object triggers
    for _, t in ipairs(set.triggers or {}) do
      local h = OH.forTrigger(t, (f.rec and f.rec.plusRoom) or set, c) -- plusux3: + the lava / deep-lab parts, the Light read
      if h and type(t.x) == "number" and type(t.z) == "number" then
        local live = cond(pf, f, t.when)
        if live and t.once then
          local onceKey = (t.script:match("^([^%.]+)") or "?") .. "._once_" .. tostring(t.id)
          if store:flag(onceKey) then live = false end
        end
        if live and h.spent ~= nil and cond(pf, f, h.spent) then live = false end
        if live and c then live = guardsHold(store, OH.triggerGuards(c, t)) end
        if live then
          local y0 = type(t.y) == "number" and t.y or floorY(f, t.x, t.z, p and p.y)
          out[#out + 1] = { src = "trigger", ref = t, hint = h, cell = OH.cellOf(h), x = t.x, z = t.z, y = y0 + (h.y or OH.TRIGGER_Y),
            box = { t.x - (t.w or 8), t.z - (t.d or 8), t.x + (t.w or 8), t.z + (t.d or 8) }, live = true, far = h.far }
        end
      end
    end
    -- finds (+ the items placement's extra finds of this room, as PlusItems' RoadFinds wrap reads them)
    local finds = {}
    for _, e in ipairs(set.finds or {}) do finds[#finds + 1] = e end
    do
      local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
      local pl = okP and PI and PI.placement and PI.placement()
      local def = f.rec and f.rec.plusRoom
      local extra = pl and pl.finds and def and pl.finds[def.id]
      for _, e in ipairs(extra or {}) do finds[#finds + 1] = e end
    end
    local RF = package.loaded["src.colosseum.plus.road.RoadFinds"]
    for _, e in ipairs(finds) do
      local h = OH.forFind(e)
      if h and type(e.x) == "number" and type(e.z) == "number" then
        local taken = RF and RF.flag and store:flag(RF.flag(e.id))
        if not taken and not (h.spent ~= nil and cond(pf, f, h.spent)) then
          local y0 = type(e.y) == "number" and e.y or floorY(f, e.x, e.z, p and p.y)
          out[#out + 1] = { src = "find", ref = e, hint = h, cell = OH.cellOf(h), x = e.x, z = e.z, y = y0 + (h.y or 14),
            box = { e.x - 7, e.z - 7, e.x + 7, e.z + 7 }, live = true, far = h.far }
        end
      end
    end
  end
  -- PLUSUX r3: the room's CLAIMED POKeMON (wild/WildField.interactables, WILDMON's seam, doc 33.9): their own uxHint, and
  -- their own A test (canA = WildField.facingRec - the one pressA uses)
  do
    local WF = package.loaded["src.colosseum.plus.wild.WildField"]
    local okW, list = pcall(function() return WF and WF.interactables and WF.interactables(f) or {} end)
    for _, it in ipairs(okW and list or {}) do
      local h = OH.override(it.uxHint or it.hint)
      if h and type(it.x) == "number" and type(it.z) == "number" then
        h.y = 0
        out[#out + 1] = { src = "claimed", ref = it, id = it.id, hint = h, cell = OH.cellOf(h), x = it.x, z = it.z,
          y = (it.y or (p and p.y) or 0) + ((it.uxHint or it.hint or {}).y or 18), box = { it.x - 8, it.z - 8, it.x + 8, it.z + 8 }, live = true, canA = it.canA }
      end
    end
  end
  do local OPo = package.loaded["src.colosseum.plus.outpost.Outpost"]; local okO, list = pcall(function() return OPo and OPo.interactables(f) or {} end); for _, it in ipairs(okO and list or {}) do local h = OH.override(it.uxHint); if h then h.y = 0; out[#out + 1] = { src = "claimed", ref = it, id = it.id, hint = h, cell = OH.cellOf(h), x = it.x, z = it.z, y = (it.y or 0) + (it.uxHint.y or 18), box = { it.x - 10, it.z - 10, it.x + 10, it.z + 10 }, live = true, canA = it.canA } end end end -- build1: outpost nodes / pieces (plus/outpost; their A test = Outpost.pick)
  M.oneShoreBadge(out, p)
  return out
end

-- ---- what A would take now (PlusField:pressA's order) ------------------------------------------------------------------
-- -> { kind = "obstacle" | "find" | "trigger" | "person" | "offer" | "other", ref } | nil
function M.aTarget(session, f, entries)
  local pf = session.field
  if not (f and f.player and pf and pf.idle) then return nil end
  local okI, idle = pcall(pf.idle, pf, f)
  if not (okI and idle) then return nil end
  local p = f.player
  -- (WildField's wrap first: the field POKeMON A faces, and whether A acts on it - WILDMON's own picker, doc 33.9; a
  -- repelled wild one / the bike / a scene: A falls through to the next taker, so does the prompt)
  do
    local WF = package.loaded["src.colosseum.plus.wild.WildField"]
    if WF and WF.inFront and WF.aWouldAct and not WF.OFF and WF.state and WF.state.f == f then
      local okR, rec = pcall(WF.inFront, WF.state, p)
      rec = okR and rec or nil
      local okA, act = pcall(WF.aWouldAct, session, f, rec)
      if okA and act == "talk" then return { kind = "claimed", ref = rec } end
      if okA and act then return { kind = "other", ref = rec } end
    end
  end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  local Anim = package.loaded["src.colosseum.plus.hm.HmAnim"]
  if st and st.f == f and not (Anim and Anim.busy and Anim.busy()) then
    local Surf = package.loaded["src.colosseum.plus.hm.HmSurf"]
    local surfing = Surf and Surf.surfing and Surf.surfing(f)
    if surfing then
      local d = Surf.deepAt and Surf.waterDefs and Surf.deepAt(Surf.waterDefs(st), p.x, p.z)
      if d then return { kind = "obstacle", ref = d.o } end
    else
      for _, l in ipairs(st.list or {}) do
        if l.kind == "lift" and not l.to and HO.liftBox then
          local bx = HO.liftBox(l)
          if p.x >= bx[1] and p.x <= bx[3] and p.z >= bx[2] and p.z <= bx[4] and abs((p.y or 0) - l.h) <= 6 then
            local o = HO.facing(st, p)
            if not o or o.kind == "lift" then return { kind = "obstacle", ref = l } end
          end
        end
      end
      for _, sh in ipairs(st.list or {}) do
        if sh.kind == "shaft" and sh.alive and (p.x - sh.x) ^ 2 + (p.z - sh.z) ^ 2 <= (sh.def.r or 14) ^ 2 then return { kind = "obstacle", ref = sh } end
      end
      local o = HO.facing(st, p)
      if o and (o.kind == "deep" or o.kind == "shaft") then o = nil end
      if o then return { kind = "obstacle", ref = o } end
      if (st.dark and not st.dark.lit) or (st.fog and not st.fog.cleared) then
        local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
        if okN and n then return { kind = "person", ref = n } end
        return { kind = "offer" }
      end
    end
  end
  -- road/RoadFinds (+ the items placement's finds)
  local RF = package.loaded["src.colosseum.plus.road.RoadFinds"]
  local set = pf:roomSet(f)
  if RF and RF.pick and set then
    local list = {}
    for _, e in ipairs(set.finds or {}) do list[#list + 1] = e end
    for _, e in ipairs(entries or {}) do if e.src == "find" then local dup = false; for _, x in ipairs(list) do if x == e.ref then dup = true end end; if not dup then list[#list + 1] = e.ref end end end
    local store = session.store
    local e, done = RF.pick(list, p, function(id) return store:flag(RF.flag(id)) end)
    if e and not (done and e.hidden) then return { kind = "find", ref = e } end
  end
  -- a person in front (a + person, the counter, or the field's own)
  local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
  if okN and n and n.plusKind ~= "props" then return { kind = "person", ref = n } end -- legends21: a + prop is no person (played: a crate or a switch box beside a trigger took the A)
  do local okC, cn = pcall(function() return require("src.colosseum.plus.assets.Counter").facing(f) end); if okC and cn then return { kind = "person", ref = cn } end end
  -- an object trigger
  local tr = M.facingTrigger(entries, p)
  if tr then return { kind = "trigger", ref = tr.ref, entry = tr } end
  do local OPo = package.loaded["src.colosseum.plus.outpost.Outpost"]; local tg = OPo and OPo.target; if tg then return { kind = "claimed", ref = tg } end end -- build1: the outpost node / piece A takes (plus/outpost)
  do local FW = package.loaded["src.colosseum.follow.Follow"]; if FW and FW.uxTarget then local okF, ft = pcall(FW.uxTarget, f); if okF and ft then return ft end end end -- follow3: the walking POKeMON A would talk to (follow/Follow.uxTarget; FieldEvents.pressA takes it after every other taker)
  return nil
end

-- ---- the A hook for object triggers, the walk-in hold, the bubble tap ----------------------------------------------------
function M.pressTrigger(pf)
  local f = pf:field()
  if not (f and f.player and pf:idle(f)) then return false end
  local session = pf.s
  local st = M.state
  if not (st and st.f == f) then return false end
  local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
  if okN and n and n.plusKind ~= "props" then return false end -- legends21: a + prop in front never blocks an object trigger
  local e = M.facingTrigger(st.entries, f.player)
  if not e then return false end
  local t = e.ref
  if t.once then
    local onceKey = (t.script:match("^([^%.]+)") or "?") .. "._once_" .. tostring(t.id)
    if session.store:flag(onceKey) then return false end
    session.store:setFlag(onceKey, true)
  end
  pf.triggers = (pf.triggers or 0) + 1
  M.stats.aRuns = M.stats.aRuns + 1
  M.suppress[t.id] = { t = t, rec = f.rec }
  log(("A on object trigger %s (%s)"):format(tostring(t.id), tostring(t.script)))
  session.runner:start(t.script, { interactive = true, arg = { trigger = t.id, byA = true } })
  return true
end

function M.install()
  if M._installed then return true end
  local ok, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not ok or type(PF) ~= "table" or not PF.pressA then return false end
  M._installed = true
  local oA = PF.pressA
  PF.pressA = function(self, ...)
    if oA(self, ...) then return true end
    local okT, took = pcall(M.pressTrigger, self)
    if not okT then M.lastError = tostring(took) end
    return okT and took or false
  end
  local oT = PF.touchpressed
  PF.touchpressed = function(self, x, y, ...)
    local r = M.tapRect
    local st = M.state
    if r and st and st.prompt == "a" and st.alpha > 0.5 and x >= r[1] and y >= r[2] and x <= r[3] and y <= r[4] then
      M.stats.taps = M.stats.taps + 1
      if self:pressA() then return true end
    end
    return oT(self, x, y, ...)
  end
  return true
end

local function holdWalkIns(pf, f)
  for id, s in pairs(M.suppress) do
    local t = s.t
    if s.rec ~= f.rec then M.suppress[id] = nil
    else
      local p = f.player
      local out = abs(p.x - t.x) > (t.w or 8) + M.UNSUPPRESS or abs(p.z - t.z) > (t.d or 8) + M.UNSUPPRESS
      if out then M.suppress[id] = nil
      else pf.inside = pf.inside or {}; pf.inside[id] = true; M.stats.held = M.stats.held + 1 end
    end
  end
end

-- ---- the glyph (device in use) ------------------------------------------------------------------------------------------
M.PAD_SHORT = { a = "A", b = "B", x = "X", y = "Y", rightshoulder = "RB", leftshoulder = "LB", triggerleft = "LT", triggerright = "RT",
  start = "START", back = "SELECT", leftstick = "L3", rightstick = "R3" }
function M.device()
  local I = package.loaded["src.colosseum.ColoInput9"]
  local ok, d = pcall(function() return I and I.current() end)
  return ok and d or "key"
end
function M.glyph(dev)
  dev = dev or M.device()
  if dev == "touch" then return "touch", "TAP" end
  local R = package.loaded["src.colosseum.front.Remap13"]
  if dev == "pad" then
    local okP, src = pcall(function() local d = R and R.doc(); return d and d.pad and d.pad.a end)
    return "pad", M.PAD_SHORT[okP and src or "a"] or "A"
  end
  local okK, k = pcall(function() local d = R and R.doc(); return d and d.key and d.key.a end)
  local name = "ENTER"
  if okK and k and R and R.sourceName then local okN, s = pcall(R.sourceName, "key", k); if okN and s then name = s end end
  return "key", name
end

-- PLUSUX r3: surfing, diving or on the bike - the yellow "!" never shows then (only the green A, when A would act)
function M.moving(f)
  local Surf = package.loaded["src.colosseum.plus.hm.HmSurf"]
  if Surf and Surf.surfing then local ok, v = pcall(Surf.surfing, f); if ok and v then return "surf" end end
  local Anim = package.loaded["src.colosseum.plus.hm.HmAnim"]
  if Anim and Anim.busy then local ok, v = pcall(Anim.busy); if ok and v then return "anim" end end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if rs and (rs.mode == "ride" or (type(rs.v) == "number" and math.abs(rs.v) > 1)) then return "ride" end
  return nil
end

-- ---- per frame ------------------------------------------------------------------------------------------------------------
function M.tick(session, f, dt)
  M.stats.ticks = M.stats.ticks + 1
  dt = dt or 0
  if not M.ON then M.state = nil; return end
  M.install()
  local st = M.state
  if not (f and session and f.player) then if st then st.visible = false end return end
  if not st or st.f ~= f or st.session ~= session then st = { f = f, session = session, entries = {}, t = M.RECHECK, clock = 0, alpha = 0, prompt = nil, iconA = 0 }; M.state = st end
  if st.rec ~= f.rec then st.rec = f.rec; st.entries = {}; st.t = M.RECHECK end
  st.clock = (st.clock or 0) + dt
  st.t, st.alpha, st.iconA, st.entries = st.t or M.RECHECK, st.alpha or 0, st.iconA or 0, st.entries or {}
  local pf = session.field
  pcall(holdWalkIns, pf, f)
  st.t = st.t + dt
  if st.t >= M.RECHECK then
    st.t = 0
    local okC, list = pcall(M.collect, session, f)
    st.entries = okC and list or {}
    if not okC then M.lastError = tostring(list) end
    M.stats.entries = #st.entries
  end
  local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"]
  local quiet = (QM and QM.quiet and QM.quiet(session, f)) or false
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.holds then local okH, h = pcall(SC.holds, f); if okH and h then quiet = true end end end
  st.quiet = quiet
  -- the prompt
  local prompt, target = nil, nil
  if not quiet and #st.entries > 0 then
    local p = f.player
    local okT, tg = pcall(M.aTarget, session, f, st.entries)
    tg = okT and tg or nil
    if tg and tg.ref then for _, e in ipairs(st.entries) do if e.ref == tg.ref then target = e; break end end end
    if tg and tg.kind == "claimed" and not target then
      for _, e in ipairs(st.entries) do if e.src == "claimed" and e.canA then local okC, yes = pcall(e.canA); if okC and yes then target = e; break end end end
    end
    if target and target.hint.prompt ~= false then prompt = "a"
    elseif not (tg and (tg.kind == "person" or tg.kind == "other" or tg.kind == "claimed")) and not M.moving(f) then
      for _, e in ipairs(st.entries) do
        if e.hint.prompt ~= false and not e.noNear and abs((p.y or 0) - (e.y or 0)) < 60 then
          local d = boxDist(e.box, p.x, p.z)
          if d <= (e.hint.near or M.NEAR) then prompt = "near"; st.nearId = e.ref.id; break end
        end
      end
    end
  end
  if prompt then st.shown = prompt end
  st.prompt = prompt
  st.target = target
  local want = prompt and 1 or 0
  if prompt ~= st.lastPrompt then st.pop = 1; st.lastPrompt = prompt end
  st.pop = max(0, (st.pop or 0) - dt * 4)
  if st.alpha < want then st.alpha = min(want, st.alpha + 8 * dt) else st.alpha = max(want, st.alpha - 8 * dt) end
  local iw = (not quiet and M.iconsOn()) and 1 or 0
  if st.iconA < iw then st.iconA = min(iw, st.iconA + 5 * dt) else st.iconA = max(iw, st.iconA - 5 * dt) end
  M.stats.prompt = prompt or "-"
  if prompt == "a" then M.stats.greens = M.stats.greens + 1 end
  local kind, label = M.glyph()
  do local vb = target and target.hint and target.hint.verb; if prompt == "a" and type(vb) == "string" and vb ~= "" then label = label .. "\n" .. vb end end -- sanddig1: an object's verb under the glyph ("DIG")
  st.glyphKind, st.glyphLabel = kind, label
  M.ensureArt(kind, label)
end

-- ---- the art (original, drawn once into canvases outside any canvas pass) -------------------------------------------------
M.CELL = 128
M.COLS, M.ROWS = 8, 4
M.TYPE_COLOURS = {
  NORMAL = { 0.66, 0.65, 0.52 }, FIGHTING = { 0.75, 0.22, 0.17 }, FLYING = { 0.62, 0.56, 0.95 }, POISON = { 0.62, 0.25, 0.63 },
  GROUND = { 0.86, 0.73, 0.40 }, ROCK = { 0.72, 0.62, 0.24 }, BUG = { 0.65, 0.73, 0.13 }, GHOST = { 0.44, 0.35, 0.60 },
  STEEL = { 0.72, 0.72, 0.82 }, FIRE = { 0.94, 0.50, 0.19 }, WATER = { 0.39, 0.56, 0.94 }, GRASS = { 0.47, 0.78, 0.31 },
  ELECTRIC = { 0.97, 0.82, 0.19 }, PSYCHIC = { 0.97, 0.35, 0.53 }, ICE = { 0.60, 0.85, 0.85 }, DRAGON = { 0.44, 0.22, 0.97 },
  DARK = { 0.44, 0.35, 0.28 },
}
M.TYPE_ABBR = { NORMAL = "NRM", FIGHTING = "FGT", FLYING = "FLY", POISON = "PSN", GROUND = "GRD", ROCK = "RCK", BUG = "BUG",
  GHOST = "GHO", STEEL = "STL", FIRE = "FIR", WATER = "WAT", GRASS = "GRS", ELECTRIC = "ELE", PSYCHIC = "PSY", ICE = "ICE",
  DRAGON = "DRG", DARK = "DRK" }
M.CELLS = { "hand", "gear", "item", "heal", "clue", "light", "lock",
  "hm_rock_smash", "hm_strength", "hm_flash", "hm_surf", "hm_rock_climb", "hm_defog", "hm_dive", "hm_fly" }
for _, t in ipairs({ "NORMAL", "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL", "FIRE", "WATER", "GRASS",
  "ELECTRIC", "PSYCHIC", "ICE", "DRAGON", "DARK" }) do M.CELLS[#M.CELLS + 1] = "type_" .. t end
M.CELL_IX = {}
for i, n in ipairs(M.CELLS) do M.CELL_IX[n] = i end
M.atlas = nil
M.bubbles = {}

local fonts = {}
local function font(n)
  if not fonts[n] then local ok, ft = pcall(love.graphics.newFont, n); fonts[n] = ok and ft or love.graphics.getFont() end
  return fonts[n]
end
local function centreText(g, s, cx, cy, size)
  local ft = font(size)
  g.setFont(ft)
  g.print(s, math.floor(cx - ft:getWidth(s) / 2 + 0.5), math.floor(cy - ft:getHeight() / 2 + 0.5))
end
local function rgb(g, c, a) g.setColor(c[1], c[2], c[3], a or 1) end

-- one icon: a round badge (rim, fill, a soft highlight) with a white symbol; cx, cy = the cell's centre, R = 56
local BADGE = {
  hand = { 0.93, 0.55, 0.16 }, gear = { 0.38, 0.50, 0.62 }, item = { 0.86, 0.24, 0.22 }, heal = { 0.20, 0.66, 0.42 },
  clue = { 0.48, 0.34, 0.78 }, light = { 0.98, 0.80, 0.28 }, hm = { 0.16, 0.42, 0.78 },
}
local function badge(g, cx, cy, col)
  g.setColor(0.08, 0.06, 0.05, 0.9); g.circle("fill", cx, cy + 3, 58)
  g.setColor(1, 1, 1, 1); g.circle("fill", cx, cy, 57)
  rgb(g, col); g.circle("fill", cx, cy, 50)
  g.setColor(1, 1, 1, 0.18); g.ellipse("fill", cx - 8, cy - 22, 34, 18)
end

local function sym(g, name, cx, cy)
  g.setColor(1, 1, 1, 1)
  g.setLineJoin("bevel")
  if name == "hand" then
    -- an open hand reaching: palm + four fingers + thumb
    g.rectangle("fill", cx - 20, cy - 4, 40, 34, 10, 10)
    for i = 0, 3 do g.rectangle("fill", cx - 20 + i * 10.5, cy - 34 + (i == 0 and 8 or (i == 3 and 10 or 0)), 9, 36, 4.5, 4.5) end
    g.push(); g.translate(cx - 20, cy + 6); g.rotate(-0.75); g.rectangle("fill", -26, -5, 28, 10, 5, 5); g.pop()
  elseif name == "gear" then
    for i = 0, 7 do
      g.push(); g.translate(cx, cy); g.rotate(i * math.pi / 4); g.rectangle("fill", -7, -36, 14, 16, 2, 2); g.pop()
    end
    g.circle("fill", cx, cy, 26)
    rgb(g, BADGE.gear); g.circle("fill", cx, cy, 10)
  elseif name == "item" then
    g.setColor(1, 1, 1, 1); g.circle("fill", cx, cy, 32)
    g.setColor(0.95, 0.25, 0.22, 1); g.arc("fill", cx, cy, 32, math.pi, 2 * math.pi)
    g.setColor(0.12, 0.1, 0.1, 1); g.rectangle("fill", cx - 32, cy - 4, 64, 8); g.circle("fill", cx, cy, 11)
    g.setColor(1, 1, 1, 1); g.circle("fill", cx, cy, 6.5)
    g.setLineWidth(3); g.setColor(0.12, 0.1, 0.1, 1); g.circle("line", cx, cy, 32)
  elseif name == "heal" then
    g.rectangle("fill", cx - 30, cy - 24, 60, 48, 8, 8)
    g.setColor(0.20, 0.66, 0.42, 1); g.rectangle("fill", cx - 6, cy - 18, 12, 36, 2); g.rectangle("fill", cx - 18, cy - 6, 36, 12, 2)
    g.setColor(1, 1, 1, 1); g.rectangle("fill", cx - 10, cy - 32, 20, 9, 3)
  elseif name == "clue" then
    centreText(g, "?", cx, cy + 2, 76)
  elseif name == "light" then
    for i = 0, 11 do g.push(); g.translate(cx, cy); g.rotate(i * math.pi / 6); g.polygon("fill", -5, -24, 5, -24, 0, -42); g.pop() end
    g.circle("fill", cx, cy, 20)
    g.setColor(0.98, 0.80, 0.28, 1); g.circle("fill", cx, cy, 11)
  elseif name == "lock" then
    g.setColor(0.1, 0.08, 0.06, 1); g.circle("fill", cx, cy, 44)
    g.setColor(0.95, 0.9, 0.8, 1)
    g.setLineWidth(9); g.arc("line", "open", cx, cy - 6, 16, math.pi, 2 * math.pi); g.line(cx - 16, cy - 6, cx - 16, cy + 2); g.line(cx + 16, cy - 6, cx + 16, cy + 2)
    g.rectangle("fill", cx - 25, cy, 50, 32, 5, 5)
    g.setColor(0.1, 0.08, 0.06, 1); g.circle("fill", cx, cy + 13, 5); g.rectangle("fill", cx - 2.5, cy + 13, 5, 11)
  elseif name == "hm_rock_smash" then
    g.polygon("fill", cx - 30, cy + 22, cx - 34, cy - 4, cx - 16, cy - 28, cx + 14, cy - 30, cx + 34, cy - 8, cx + 30, cy + 22)
    rgb(g, BADGE.hm); g.setLineWidth(5); g.line(cx + 2, cy - 30, cx - 6, cy - 10, cx + 8, cy + 2, cx - 4, cy + 22)
    g.line(cx - 6, cy - 10, cx - 22, cy - 2)
  elseif name == "hm_strength" then
    g.circle("fill", cx - 8, cy + 4, 26)
    g.polygon("fill", cx + 22, cy - 14, cx + 40, cy + 4, cx + 22, cy + 22)
    g.rectangle("fill", cx + 10, cy - 2, 14, 12)
    rgb(g, BADGE.hm); g.setLineWidth(3); g.arc("line", "open", cx - 8, cy + 4, 15, 3.6, 4.6)
  elseif name == "hm_flash" then
    for i = 0, 7 do g.push(); g.translate(cx, cy); g.rotate(i * math.pi / 4); g.polygon("fill", -7, 0, 7, 0, 0, -40); g.pop() end
    g.circle("fill", cx, cy, 15)
  elseif name == "hm_surf" then
    g.setLineWidth(8)
    for k = 0, 1 do
      local y = cy - 10 + k * 22
      local pts = {}
      for i = 0, 16 do local x = cx - 34 + i * 68 / 16; pts[#pts + 1] = x; pts[#pts + 1] = y + math.sin(i / 16 * math.pi * 2.5) * 8 end
      g.line(pts)
    end
  elseif name == "hm_rock_climb" then
    g.polygon("fill", cx - 34, cy + 30, cx - 34, cy + 10, cx - 12, cy + 10, cx - 12, cy - 8, cx + 10, cy - 8, cx + 10, cy - 26, cx + 34, cy - 26, cx + 34, cy + 30)
    rgb(g, BADGE.hm); g.polygon("fill", cx - 20, cy - 16, cx - 6, cy - 36, cx + 8, cy - 16); g.rectangle("fill", cx - 10, cy - 18, 8, 22)
    g.setColor(1, 1, 1, 1); g.setLineWidth(4); g.polygon("line", cx - 20, cy - 16, cx - 6, cy - 36, cx + 8, cy - 16)
  elseif name == "hm_defog" then
    g.setLineWidth(8)
    g.line(cx - 34, cy - 18, cx + 18, cy - 18); g.arc("line", "open", cx + 18, cy - 26, 8, math.pi / 2, -math.pi * 0.9)
    g.line(cx - 26, cy, cx + 30, cy)
    g.line(cx - 34, cy + 18, cx + 10, cy + 18); g.arc("line", "open", cx + 10, cy + 26, 8, -math.pi / 2, math.pi * 0.9)
  elseif name == "hm_dive" then
    g.setLineWidth(7)
    local pts = {}
    for i = 0, 16 do local x = cx - 34 + i * 68 / 16; pts[#pts + 1] = x; pts[#pts + 1] = cy - 22 + math.sin(i / 16 * math.pi * 2.5) * 6 end
    g.line(pts)
    g.rectangle("fill", cx - 7, cy - 10, 14, 24)
    g.polygon("fill", cx - 20, cy + 10, cx + 20, cy + 10, cx, cy + 34)
  elseif name == "hm_fly" then
    for i = 0, 3 do g.push(); g.translate(cx - 18, cy + 12); g.rotate(-0.4 - i * 0.28); g.ellipse("fill", 26, 0, 30 - i * 3, 7); g.pop() end
  elseif name:sub(1, 5) == "type_" then
    local t = name:sub(6)
    if t == "FIRE" then
      g.polygon("fill", cx, cy - 36, cx + 22, cy - 2, cx + 18, cy + 24, cx - 18, cy + 24, cx - 22, cy - 4, cx - 10, cy - 14)
      g.setColor(1, 0.85, 0.3, 1); g.polygon("fill", cx, cy - 6, cx + 10, cy + 10, cx + 6, cy + 22, cx - 6, cy + 22, cx - 10, cy + 10)
    elseif t == "WATER" then
      g.polygon("fill", cx, cy - 36, cx + 22, cy + 2, cx - 22, cy + 2); g.circle("fill", cx, cy + 8, 22)
    elseif t == "ELECTRIC" then
      g.polygon("fill", cx + 8, cy - 38, cx - 20, cy + 4, cx - 2, cy + 4, cx - 10, cy + 38, cx + 20, cy - 6, cx + 2, cy - 6)
    elseif t == "GRASS" then
      g.push(); g.translate(cx, cy); g.rotate(-0.6); g.ellipse("fill", 0, 0, 16, 34); g.pop()
      M._tc = M.TYPE_COLOURS.GRASS; rgb(g, M._tc); g.setLineWidth(3); g.line(cx - 16, cy + 22, cx + 14, cy - 20)
    elseif t == "ICE" then
      g.setLineWidth(6)
      for i = 0, 2 do g.push(); g.translate(cx, cy); g.rotate(i * math.pi / 3); g.line(0, -34, 0, 34); g.line(-9, -24, 0, -16, 9, -24); g.line(-9, 24, 0, 16, 9, 24); g.pop() end
    else
      local tc = M.TYPE_COLOURS[t] or BADGE.clue
      if tc[1] * 0.3 + tc[2] * 0.59 + tc[3] * 0.11 > 0.6 then g.setColor(0.12, 0.1, 0.12, 1) end -- (played: white on STEEL's pale grey did not read)
      centreText(g, M.TYPE_ABBR[t] or "?", cx, cy, 38)
    end
  end
  g.setLineWidth(1)
end

local function drawAtlas()
  local g = love.graphics
  local W, H = M.CELL * M.COLS, M.CELL * M.ROWS
  local okC, cv = pcall(g.newCanvas, W, H, { mipmaps = "auto" })
  if not okC then okC, cv = pcall(g.newCanvas, W, H) end
  if not okC then M.stats.texErr = tostring(cv); return nil end
  g.push("all")
  g.setCanvas(cv)
  g.clear(0, 0, 0, 0)
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  for i, n in ipairs(M.CELLS) do
    local cx = ((i - 1) % M.COLS) * M.CELL + M.CELL / 2
    local cy = math.floor((i - 1) / M.COLS) * M.CELL + M.CELL / 2
    if n ~= "lock" then
      local col = BADGE[n] or (n:sub(1, 3) == "hm_" and BADGE.hm) or (n:sub(1, 5) == "type_" and M.TYPE_COLOURS[n:sub(6)]) or BADGE.clue
      badge(g, cx, cy, col)
    end
    pcall(sym, g, n, cx, cy)
  end
  g.setCanvas()
  g.pop()
  pcall(function() cv:setFilter("linear", "linear"); if cv.setMipmapFilter then cv:setMipmapFilter("linear") end end)
  return cv
end

-- the green bubble with the A glyph for a device / label
local function drawBubble(kind, label)
  local verb; do local a, b = tostring(label):match("^(.-)\n(.+)$"); if a then label, verb = a, b end end -- sanddig1
  local QM = require("src.colosseum.plus.ux.QuestMarkers")
  local g = love.graphics
  local W, H = QM.ART_W, QM.ART_H
  local okC, cv = pcall(g.newCanvas, W, H, { mipmaps = "auto" })
  if not okC then okC, cv = pcall(g.newCanvas, W, H) end
  if not okC then M.stats.texErr = tostring(cv); return nil end
  local col = QM.COLOURS.green
  g.push("all")
  g.setCanvas(cv)
  g.clear(0, 0, 0, 0)
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  local cx, cy = W / 2, 132
  local function fan(pts) for i = 1, #pts do local a, b = pts[i], pts[i % #pts + 1]; g.polygon("fill", cx, cy, a[1], a[2], b[1], b[2]) end end
  local tail = { cx - 40, H - 14 }
  rgb(g, col.edge); fan(QM.spikes(cx, cy, 124, 96, 13, 0.92, { tail[1], tail[2] }))
  rgb(g, col.fill); fan(QM.spikes(cx, cy, 108, 84, 13, 0.92, { tail[1] + 7, tail[2] - 22 }))
  rgb(g, col.light); fan(QM.spikes(cx, cy, 82, 70, 13, 0.92, nil))
  rgb(g, col.fill); g.ellipse("fill", cx, cy + 4, 70, 62)
  if kind == "pad" then
    -- a round pad button: dark rim, bright face, the letter
    g.setColor(0.02, 0.12, 0.03, 1); g.circle("fill", cx, cy + 6, 62)
    g.setColor(0.93, 1, 0.93, 1); g.circle("fill", cx, cy + 2, 56)
    g.setColor(0.16, 0.62, 0.22, 1); g.circle("fill", cx, cy + 2, 49)
    g.setColor(1, 1, 1, 1); centreText(g, label, cx, cy + 2, #label > 1 and 44 or 76)
  elseif kind == "touch" then
    -- a touch button (ripple rings round a pale disc) with "TAP" on it - the bubble itself is the tap target
    g.setColor(0.02, 0.17, 0.04, 1); g.setLineWidth(5); g.circle("line", cx, cy + 2, 70)
    g.setColor(0.02, 0.12, 0.03, 1); g.circle("fill", cx, cy + 4, 60)
    g.setColor(0.93, 1, 0.93, 1); g.circle("fill", cx, cy + 2, 55)
    g.setColor(0.03, 0.2, 0.05, 1); centreText(g, label, cx, cy + 2, 46)
  else
    -- a key cap with the key's name
    local size = #label <= 1 and 84 or (#label <= 3 and 64 or 50)
    local ft = font(size)
    while ft:getWidth(label) > 196 and size > 24 do size = size - 4; ft = font(size) end
    local w = math.max(104, ft:getWidth(label) + 30)
    g.setColor(0.02, 0.12, 0.03, 1); g.rectangle("fill", cx - w / 2, cy - 48, w, 104, 16, 16)
    g.setColor(0.93, 1, 0.93, 1); g.rectangle("fill", cx - w / 2 + 6, cy - 44, w - 12, 88, 12, 12)
    g.setColor(0.03, 0.2, 0.05, 1); centreText(g, label, cx, cy, size)
  end
  if verb then -- sanddig1: the verb ribbon under the glyph
    local ft = font(40); g.setFont(ft); local tw = math.max(96, ft:getWidth(verb) + 28)
    g.setColor(0.02, 0.12, 0.03, 1); g.rectangle("fill", cx - tw / 2 - 3, 205, tw + 6, 50, 14, 14)
    g.setColor(0.16, 0.62, 0.22, 1); g.rectangle("fill", cx - tw / 2, 208, tw, 44, 12, 12)
    g.setColor(1, 1, 1, 1); centreText(g, verb, cx, 230, 40)
  end
  g.setLineWidth(1)
  g.setCanvas()
  g.pop()
  pcall(function() cv:setFilter("linear", "linear"); if cv.setMipmapFilter then cv:setMipmapFilter("linear") end end)
  return cv
end

function M.ensureArt(kind, label)
  if not (love and love.graphics and love.graphics.newCanvas) then return false end
  if love.graphics.getCanvas and love.graphics.getCanvas() then return false end
  if not M.atlas then M.atlas = drawAtlas() end
  local key = tostring(kind) .. ":" .. tostring(label)
  if kind and not M.bubbles[key] then M.bubbles[key] = drawBubble(kind, label) or false end
  return M.atlas ~= nil
end

-- ---- the 3D pass (from QuestMarkers.draw3d) -------------------------------------------------------------------------------
local SH = [[
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 t = Texel(tex, uv);
    vec4 c = t * color;
    if (color.b < 0.004 && color.r > 0.5) {
        // the GREY flag (vertex colour 1, 1, 0): a locked icon, desaturated and dimmed
        float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
        c = vec4(vec3(0.25 + l * 0.55), t.a * color.a);
    }
    if (c.a < 0.02) discard;
    return c;
}
#endif
]]
local shader
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.stats.texErr = tostring(sh) end
  end
  return shader or nil
end
local iconMesh, bubbleMesh
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local function getIconMesh()
  if not iconMesh then iconMesh = love.graphics.newMesh(FMT, (M.MAX_ICONS * 2) * 6, "triangles", "dynamic") end
  return iconMesh
end
local function getBubbleMesh()
  if not bubbleMesh then
    bubbleMesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 } },
      { { 0, 0, 0, 0, 0 }, { 1, 0, 0, 1, 0 }, { 1, 1, 0, 1, 1 }, { 0, 1, 0, 0, 1 } }, "fan", "dynamic")
  end
  return bubbleMesh
end

-- screen point of a world point (the field's view rectangle; nil behind the camera)
local function project(vp, L, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 1e-4 then return nil end
  return L.x + (cx / cw * 0.5 + 0.5) * L.w, L.y + (0.5 - cy / cw * 0.5) * L.h
end
M.project = project

function M.draw3d(f, vp, view)
  local st = M.state
  if not (st and st.f == f) then return end
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  if not (B and B.active == st.session) then return end
  if st.session.editor and st.session.editor.active then return end
  if st.quiet and st.alpha <= 0.01 and st.iconA <= 0.01 then M.tapRect = nil; return end
  local sh = getShader()
  if not sh then return end
  local g = love.graphics
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local ex = -(view[1] * view[4] + view[5] * view[8] + view[9] * view[12])
  local ey = -(view[2] * view[4] + view[6] * view[8] + view[10] * view[12])
  local ez = -(view[3] * view[4] + view[7] * view[8] + view[11] * view[12])
  local tanHalf = math.tan(math.rad(22.5))
  local p = f.player
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  -- a camera-facing quad: centre, half width / height
  local function corners(cx, cy, cz, hw, hh)
    return cx - rx * hw + ux * hh, cy - ry * hw + uy * hh, cz - rz * hw + uz * hh,
      cx + rx * hw + ux * hh, cy + ry * hw + uy * hh, cz + rz * hw + uz * hh,
      cx + rx * hw - ux * hh, cy + ry * hw - uy * hh, cz + rz * hw - uz * hh,
      cx - rx * hw - ux * hh, cy - ry * hw - uy * hh, cz - rz * hw - uz * hh
  end
  local function sized(x, y, z, size, mn, mx)
    local d = sqrt((x - ex) ^ 2 + (y - ey) ^ 2 + (z - ez) ^ 2)
    local h = size
    local lo, hi = mn * 2 * d * tanHalf, mx * 2 * d * tanHalf
    if h < lo then h = lo elseif h > hi then h = hi end
    return h, d
  end
  -- 1) the distance icons: one mesh, one draw
  local drawn = 0
  if M.atlas and st.iconA > 0.01 and #st.entries > 0 then
    local verts = {}
    local list = {}
    for _, e in ipairs(st.entries) do
      local dd = sqrt((e.x - p.x) ^ 2 + (e.z - p.z) ^ 2)
      local far = e.far or M.ICON_FAR
      local full = math.min(M.ICON_FULL, far * 0.55)
      if dd < far and not e.noIcon then list[#list + 1] = { e = e, d = dd, a = dd <= full and 1 or (1 - (dd - full) / (far - full)) } end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    local cw, ch = 1 / M.COLS, 1 / M.ROWS
    local function quad(ix, x, y, z, hw, hh, r, gr, b, a)
      local i0 = ix - 1
      local u0, v0 = (i0 % M.COLS) * cw, math.floor(i0 / M.COLS) * ch
      local u1, v1 = u0 + cw, v0 + ch
      local ax, ay, az, bx, by, bz, cx2, cy2, cz2, dx, dy, dz = corners(x, y, z, hw, hh)
      local R, G, Bb, A = math.floor(r * 255), math.floor(gr * 255), math.floor(b * 255), math.floor(a * 255)
      verts[#verts + 1] = { ax, ay, az, u0, v0, R, G, Bb, A }
      verts[#verts + 1] = { bx, by, bz, u1, v0, R, G, Bb, A }
      verts[#verts + 1] = { cx2, cy2, cz2, u1, v1, R, G, Bb, A }
      verts[#verts + 1] = { ax, ay, az, u0, v0, R, G, Bb, A }
      verts[#verts + 1] = { cx2, cy2, cz2, u1, v1, R, G, Bb, A }
      verts[#verts + 1] = { dx, dy, dz, u0, v1, R, G, Bb, A }
    end
    for i = 1, math.min(#list, M.MAX_ICONS) do
      local it = list[i]
      local e = it.e
      local ix = M.CELL_IX[e.cell or ""] or M.CELL_IX.clue
      local h = sized(e.x, e.y, e.z, M.ICON_SIZE, M.ICON_MIN, M.ICON_MAX)
      local bob = math.sin(st.clock * 2.4 + e.x * 0.03) * h * 0.04
      -- pulled a little toward the camera (never inside its own object)
      local tx, ty, tz = ex - e.x, ey - (e.y + bob), ez - e.z
      local tl = sqrt(tx * tx + ty * ty + tz * tz)
      local pull = math.min(6, tl * 0.4)
      if tl < 1e-3 then tl = 1 end
      local k = (tl - pull) / tl
      local x, y, z = e.x + tx / tl * pull, e.y + bob + ty / tl * pull, e.z + tz / tl * pull
      local hh = h * k / 2
      local a = it.a * st.iconA * ((st.target == e and st.alpha > 0.5) and 0.55 or 1)
      if e.locked then
        quad(ix, x, y, z, hh, hh, 1, 1, 0, a) -- (the shader's grey flag)
        quad(M.CELL_IX.lock, x + rx * hh * 0.6 - ux * hh * 0.45, y + ry * hh * 0.6 - uy * hh * 0.45, z + rz * hh * 0.6 - uz * hh * 0.45,
          hh * 0.62, hh * 0.62, 1, 1, 1, a)
      else
        quad(ix, x, y, z, hh, hh, 1, 1, 1, a)
      end
      drawn = drawn + 1
    end
    if #verts > 0 then
      local mesh = getIconMesh()
      mesh:setVertices(verts, 1)
      mesh:setDrawRange(1, #verts)
      mesh:setTexture(M.atlas)
      g.setColor(1, 1, 1, 1)
      g.setDepthMode("lequal", false) -- walls in front hide them
      g.draw(mesh)
    end
  end
  M.stats.icons = drawn
  -- 2) the prompt over Wes (always on top: his own model never covers it)
  M.tapRect = nil
  local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"]
  if st.alpha > 0.01 and st.shown and QM then
    local tex
    if st.shown == "a" then tex = M.bubbles[tostring(st.glyphKind) .. ":" .. tostring(st.glyphLabel)] or QM.art.green
    else tex = QM.art and QM.art.side end
    if tex then
      -- Wes's head: his rig's posed head joint when it reads sane, else his height (played: the rig's top floated it ~6 u high)
      local ht = (p.m and QM.headTop and QM.headTop(p)) or p.height or 16
      if ht > 17 or ht < 10 then ht = math.min(p.height or 16, 17) end
      M.stats.headTop = ht
      local top = p.y + ht + 0.5
      local hgt = sized(p.x, top, p.z, M.BUBBLE_SIZE * 1.25, M.BUBBLE_MIN, M.BUBBLE_MAX)
      hgt = hgt * (1 + 0.2 * math.sin(math.min(1, st.pop or 0) * math.pi))
      local lift = hgt * 0.5 + math.sin(st.clock * 3.2) * hgt * 0.03
      local cx, cy, cz = p.x + ux * lift, top + uy * lift, p.z + uz * lift
      local wdt = hgt * (QM.ART_W / QM.ART_H)
      local mesh = getBubbleMesh()
      local ax, ay, az, bx, by, bz, cx2, cy2, cz2, dx, dy, dz = corners(cx, cy, cz, wdt / 2, hgt / 2)
      mesh:setVertex(1, ax, ay, az, 0, 0)
      mesh:setVertex(2, bx, by, bz, 1, 0)
      mesh:setVertex(3, cx2, cy2, cz2, 1, 1)
      mesh:setVertex(4, dx, dy, dz, 0, 1)
      mesh:setTexture(tex)
      g.setDepthMode("always", false)
      g.setColor(1, 1, 1, st.alpha)
      g.draw(mesh)
      -- its rectangle on screen (the tap target, padded)
      local okL, Lw = pcall(function() return f:layout().view end)
      if okL and Lw then
        local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
        for _, q in ipairs({ { ax, ay, az }, { bx, by, bz }, { cx2, cy2, cz2 }, { dx, dy, dz } }) do
          local sx, sy = project(vp, Lw, q[1], q[2], q[3])
          if sx then x0, y0, x1, y1 = min(x0, sx), min(y0, sy), max(x1, sx), max(y1, sy) end
        end
        if x1 > x0 then
          local pad = math.max(10, (x1 - x0) * 0.25)
          M.tapRect = { x0 - pad, y0 - pad, x1 + pad, y1 + pad }
          do local HF = package.loaded["src.colosseum.plus.finds.FindSparkle"]; if HF and HF.drawOver then g.setDepthMode("lequal", false); pcall(HF.drawOver, f, vp, view, { x0, y0, x1, y1 }, Lw) end end -- csys3: a ground sparkle the bubble covers is drawn again over it (the game's finds have no bubble; the glint stays seen)
        end
      end
    end
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

-- a line for logs / harnesses
function M.describe()
  local st = M.state
  if not st then return "no state" end
  local t = st.target
  local near = {}
  for _, e in ipairs(st.entries or {}) do near[#near + 1] = ("%s:%s%s"):format(tostring(e.ref.id), e.cell, e.locked and "/LOCK" or "") end
  table.sort(near)
  return ("prompt %s%s (alpha %.2f, glyph %s %s) target %s quiet %s | %d objects [%s]"):format(tostring(st.prompt),
    st.prompt == "near" and (" by " .. tostring(st.nearId)) or "", st.alpha or 0,
    tostring(st.glyphKind), tostring(st.glyphLabel), t and tostring(t.ref.id) or "-", tostring(st.quiet), #(st.entries or {}),
    table.concat(near, " "))
end

return M
