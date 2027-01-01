-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEEP1 (user 2026-12-31: "Make underwater caves, ravines, etc to explore ..., underwater whirlpools that have to be
-- cleared to pass through, think of some more fitting things to add too"): THE LIVE RULES of the deep places under the SALTWIND
-- SEA (rooms/dp_*.lua, quests/dp1.lua). A + room may carry
--   deep = {
--     clams  = { { id, x, y?, z, f?, item, n?, period?, open?, scale? } },   -- giant clams that open and close by themselves: the
--              pearl can only be taken while the shell stands open (flag dp1.clam_<id>)
--     chests = { { id, x, y?, z, f?, item, n?, key = "<flag>"? } },          -- iron-bound chests; `key` = a flag that must be set
--     shells = { { id, x, y?, z } },                                          -- the spiral shells the diver COBB trades for
--     swim   = { hoops = { { x, z, y?, f? } }, limit = s },                   -- the timed swim: through the rings in their order
--     shy    = { x, z, r, flag, gone },                                       -- somebody shy: `flag` is set while it is night or
--              Wes has moved slowly for a while inside r (the room's legendShow and trigger wait for the flag)
--     grow   = { { pieces = { ... }, n, seed, edge = { a, b }, scale = { a, b }, keep?, h?, solid? } },   -- reef life planted by a
--              seed on the traced floor (ocean.shape), a .. b u from the rock, clear of every door, item, person and way in;
--              tall = true: only with the rock right behind it (north), never between the camera and Wes
--   }
-- DeepSea.apply(c) (PlusContent.load) turns the lists into the props and A-press triggers the rest of the game understands.
-- UNDERWATER WHIRLPOOLS are type puzzles (puzzle/TypePuzzle `thing = "whirl"`, one flag each, calmed for good; the RANGERS' loan
-- POKeMON helps a party without a WATER type or WHIRLPOOL). Here: the turning funnel, and the throw when Wes swims into it.
-- Nothing reads or writes disc data; the geometry is original.

local M = {}
M.stats = { applied = 0, triggers = 0, thrown = 0, taken = 0, runs = 0, draws = 0 }
M.NS = "dp1"
M.PERIOD, M.OPEN = 7.0, 3.6     -- a clam's round (s), how long of it the shell stands open
M.SWING = 58                    -- degrees the lid opens
M.WHIRL_R = 32                  -- a funnel's radius at the roof
M.WHIRL_H = 92
M.THROW_IN = 17                 -- nearer than this past the whirl's box: taken (u from the middle of a square one: see hit())
M.THROW_T = 0.9
M.THROW_D = 74
M.SLOW_V = 34                   -- u / s: swimming slower than this is "slowly"
M.SLOW_T = 3.5
local sin, cos, pi, floor, sqrt, min, max, atan2 = math.sin, math.cos, math.pi, math.floor, math.sqrt, math.min, math.max, math.atan2

-- ---- content (pure on the tables; tests/colosseum_deep1_test.lua) --------------------------------------------------
local function has(list, id) for _, e in ipairs(list or {}) do if e.id == id then return true end end return false end
local function put(room, list, e) room[list] = room[list] or {}; if not has(room[list], e.id) then room[list][#room[list] + 1] = e end end
function M.expand(room)
  local d = type(room) == "table" and room.deep
  if type(d) ~= "table" or d._done then return 0 end
  d._done = true
  local n = 0
  local function trig(id, x, y, z, r, script, when) put(room, "triggers", { id = id, x = x, y = y or 0, z = z, w = r, d = r, h = 30, script = script, when = when, uxHint = "clue" }); n = n + 1 end
  for _, c in ipairs(d.clams or {}) do
    local s, y = c.scale or 1, c.y or 0
    put(room, "props", { id = "clam_" .. c.id, piece = "deep1.clam_base", x = c.x, y = y, z = c.z, f = c.f or 0, scale = s })
    put(room, "props", { id = "clamlid_" .. c.id, piece = "deep1.clam_lid", x = c.x, y = y + 7.6 * s, z = c.z, f = c.f or 0, scale = s, solid = false, seat = false })
    put(room, "props", { id = "clampearl_" .. c.id, piece = "deep1.clam_pearl", x = c.x + sin(math.rad(c.f or 0)) * 6.6 * s, y = y + 5.6 * s, z = c.z + cos(math.rad(c.f or 0)) * 6.6 * s, f = 0, scale = s, solid = false, seat = false, when = { flag = "dp1.clam_" .. c.id, is = false } })
    if room.ocean then room.ocean.glows = room.ocean.glows or {}; table.insert(room.ocean.glows, { c.x + sin(math.rad(c.f or 0)) * 9 * s, y + 7 * s, c.z + cos(math.rad(c.f or 0)) * 9 * s, 9 * s, c = { 0.45, 1.0, 0.95 }, pulse = 1.2 }) end -- (the rim shimmers)
    trig("clamt_" .. c.id, c.x + sin(math.rad(c.f or 0)) * 22 * s, y, c.z + cos(math.rad(c.f or 0)) * 22 * s, 30, "dp1.clam_" .. c.id, { flag = "dp1.clam_" .. c.id, is = false })
  end
  for _, c in ipairs(d.chests or {}) do
    put(room, "props", { id = "chest_" .. c.id, piece = "deep1.lock_chest", x = c.x, y = c.y or 0, z = c.z, f = c.f or 0, when = { flag = "dp1.chest_" .. c.id, is = false } })
    put(room, "props", { id = "chesto_" .. c.id, piece = "deep1.lock_chest_open", x = c.x, y = c.y or 0, z = c.z, f = c.f or 0, when = { flag = "dp1.chest_" .. c.id } })
    trig("chestt_" .. c.id, c.x + sin(math.rad(c.f or 0)) * 18, c.y, c.z + cos(math.rad(c.f or 0)) * 18, 28, "dp1.chest_" .. c.id, { flag = "dp1.chest_" .. c.id, is = false })
  end
  for _, c in ipairs(d.shells or {}) do
    put(room, "props", { id = "shell_" .. c.id, piece = c.piece or "fossil1.fossil_shell", x = c.x, y = c.y or 0, z = c.z, f = c.f or 20, scale = 0.42, solid = false, when = { flag = "dp1.shell_" .. c.id, is = false } })
    trig("shellt_" .. c.id, c.x, c.y, c.z, 22, "dp1.shell_" .. c.id, { flag = "dp1.shell_" .. c.id, is = false })
  end
  for i, h in ipairs(d.swim and d.swim.hoops or {}) do put(room, "props", { id = "hoop_" .. i, piece = "deep1.swim_hoop", x = h.x or h[1], y = h.y or 0, z = h.z or h[2], f = h.f or 0, solid = false }) end
  M.stats.triggers = M.stats.triggers + n
  return n
end
-- how far (u) from the rock or a change of level the floor at (x, z) is, up to 72 (0 = no floor here)
function M.edge(g, x, z, tierAt)
  local h = tierAt(g, x, z)
  if not h then return 0 end
  for r = 8, 72, 8 do
    for k = 0, 11 do local a = k / 12 * 2 * pi; if tierAt(g, x + sin(a) * r, z + cos(a) * r) ~= h then return r - 8, h end end
  end
  return 72, h
end
function M.grow(room)
  local d = room.deep
  local g = room.ocean and room.ocean._grid
  if not (d and d.grow and g) or d._grown then return 0 end
  d._grown = true
  local tierAt = require("src.colosseum.plus.ocean.OceanShape").tierAt
  local avoid, n = {}, 0
  local function no(x, z, r) if x and z then avoid[#avoid + 1] = { x, z, r } end end
  for _, e in ipairs(room.entries or {}) do no(e[1], e[3], 34) end
  for _, e in ipairs(room.doors or {}) do no(e.x, e.z, 40) end
  for _, e in ipairs(room.obstacles or {}) do no(e.x, e.z, e.thing and 46 or 30) end
  for _, e in ipairs(room.triggers or {}) do no(e.x, e.z, 22) end
  for _, e in ipairs(room.npcs or {}) do no(e.x, e.z, 30) end
  for _, e in ipairs(room.finds or {}) do no(e.x, e.z, 20) end
  for _, e in ipairs(room.props or {}) do no(e.x, e.z, e.keep or 24) end
  for _, e in ipairs(d.clear or {}) do no(e[1], e[2], e[3]) end
  for gi, w in ipairs(d.grow) do
    local seed = (w.seed or gi) * 7919 % 2147483647
    local function rnd() seed = (seed * 16807 + 11) % 2147483647; return seed / 2147483647 end
    for _ = 1, 5 do rnd() end
    local made, tries = 0, 0
    while made < (w.n or 0) and tries < (w.n or 0) * 40 do
      tries = tries + 1
      local x, z = floor(g.x0 + rnd() * g.nx * g.c), floor(g.z0 + rnd() * g.nz * g.c)
      local e, h = M.edge(g, x, z, tierAt)
      if h and e >= (w.edge and w.edge[1] or 8) and e <= (w.edge and w.edge[2] or 24) and (w.h == nil or w.h == h) and not (w.box and (x < w.box[1] or z < w.box[2] or x > w.box[3] or z > w.box[4])) then
        local ok = not w.tall or (tierAt(g, x, z - 20) ~= h and tierAt(g, x, z + 30) == h)
        for _, q in ipairs(avoid) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < q[3] ^ 2 then ok = false; break end end
        for _, r in ipairs(room.ocean.shape.ramps or {}) do if x > r[1] - 14 and x < r[3] + 14 and z > r[2] - 14 and z < r[4] + 14 then ok = false end end
        if ok then
          made, n = made + 1, n + 1
          local sc = w.scale or { 0.8, 1.2 }
          put(room, "props", { id = ("dg%d_%d"):format(gi, made), piece = w.pieces[1 + floor(rnd() * #w.pieces) % #w.pieces], x = x, y = h, z = z, f = floor(rnd() * 360), scale = floor((sc[1] + (sc[2] - sc[1]) * rnd()) * 100 + 0.5) / 100, solid = w.solid == true and nil or false })
          avoid[#avoid + 1] = { x, z, w.keep or 20 }
        end
      end
    end
  end
  M.stats.grown = (M.stats.grown or 0) + n
  return n
end
function M.apply(c)
  for _, room in pairs(c and c.rooms or {}) do if type(room) == "table" and type(room.deep) == "table" then M.expand(room); M.grow(room); M.stats.applied = M.stats.applied + 1 end end
  return true
end

-- a clam's lid at time t: 0 shut .. 1 open
function M.lid(c, t)
  local P, O = c.period or M.PERIOD, c.open or M.OPEN
  local u = (t + (c.phase or 0)) % P
  if u < 0.5 then return u / 0.5 elseif u < O then return 1 elseif u < O + 0.35 then return 1 - (u - O) / 0.35 end
  return 0
end
-- does Wes at (x, z) touch the whirl's box { x0, z0, x1, z1 } (his radius r and a hair more)?
function M.hit(box, x, z, r) local e = (r or 6) + 1.2; return x > box[1] - e and x < box[3] + e and z > box[2] - e and z < box[4] + e end

-- ---- the field side --------------------------------------------------------------------------------------------------
local function def(f) local pr = f and f.rec and f.rec.plusRoom; return pr and type(pr.deep) == "table" and pr.deep or nil end
M.def = def
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function whirls(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (st and st.f == f) then return nil end
  local out
  for _, o in ipairs(st.list) do if o.kind == "type" and o.def.thing == "whirl" then out = out or {}; out[#out + 1] = o end end
  return out, st
end
local function actor(f, id) for _, a in ipairs(f.npcs or {}) do if a.plusId == id then return a end end return nil end

local function say(session, f, key)
  if not (f and f.events) or f.events.box or f.events.choiceBox then return end
  pcall(function()
    local C = require("src.colosseum.plus.PlusContent")
    local s = C.text(session.watcher.content, M.NS, key, "en")
    f.events.box = { pages = require("src.colosseum.plus.PlusScript").pages(type(s) == "table" and s or { s or key }, {}), page = 1, shown = 0, plus = true }
  end)
end

-- where the whirl throws him: straight away from it, stopped by the rock
function M.away(f, o, from)
  local p, d = f.player, from
  local l = sqrt(d[1] * d[1] + d[2] * d[2]); if l < 1e-3 then d, l = { 0, 1 }, 1 end
  local dx, dz = d[1] / l, d[2] / l
  local x, z, y = o.x + dx * l, o.z + dz * l, p.y
  for _ = 1, floor(M.THROW_D / 4) do
    local nx, nz = x + dx * 4, z + dz * 4
    local fy = f.coll and f.coll.floorAt and f.coll:floorAt(nx, nz, (y or 0) + 6, 6)
    if not fy or math.abs(fy - (y or 0)) > 8 then break end
    local px, pz = nx, nz
    if f.coll.pushWalls then px, pz = f.coll:pushWalls(nx, fy, nz, p.radius or 6, p.height or 17) end
    if math.abs(px - nx) + math.abs(pz - nz) > 1.2 then break end
    x, z, y = nx, nz, fy
  end
  return x, z, y
end

function M.held(s, p)
  if s.throw then return true end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]; local st = HO and HO.state
  if not (st and st.f == s.f) then return false end
  if st.g14 and st.g14.ride then return true end
  for _, o in ipairs(st.list or {}) do if o.kind == "rider" and o.def.auto and (o.x - p.x) ^ 2 + (o.z - p.z) ^ 2 < ((o.def.r or 12) + 16) ^ 2 then return true end end
  return false
end

function M.enter(session, f)
  local s = { f = f, def = def(f), t = 0, slow = 0, seen = {}, whirl = {} }
  M.state = s
  return s
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f and f.player and f.rec) then return end
  M.session = session
  local d = def(f)
  local list, hs = whirls(f)
  if not d and not list then M.state = nil; return end
  local s = M.state
  if not s or s.f ~= f or s.rec ~= f.rec then s = M.enter(session, f); s.rec = f.rec end
  dt = min(dt or 0, 0.1)
  s.t = s.t + dt
  s.list = list
  local p = f.player
  local idle = session.field and session.field:idle(f)
  -- WHIRLPOOLS: he is caught, turned once round the outside and thrown back the way he came
  local th = s.throw
  if th then
    th.t = th.t + dt
    local u = min(1, th.t / M.THROW_T)
    if u < 0.55 then
      local a = th.a + u / 0.55 * 2 * pi * th.dir
      local r = th.r + 5 * sin(u / 0.55 * pi)
      p.x, p.z = th.o.x + sin(a) * r, th.o.z + cos(a) * r
      if th.wide then p.x, p.z = th.sx + sin(th.t * 24) * 4, th.sz + cos(th.t * 24) * 4 end -- (rock close by: he is spun on the spot)
      p.facing = (p.facing or 0) + dt * 900 * th.dir
    else
      local v = (u - 0.55) / 0.45; v = 1 - (1 - v) ^ 2
      p.x, p.z = th.sx + (th.x - th.sx) * v, th.sz + (th.z - th.sz) * v
      p.y = (th.y0 or p.y) + ((th.y or p.y) - (th.y0 or p.y)) * v
      p.facing = math.deg(atan2(th.o.x - p.x, th.o.z - p.z))
    end
    if u >= 1 then
      p.x, p.z, p.y = th.x, th.z, th.y or p.y
      s.throw = nil
      if th.locked and f.autoMove == true then f.autoMove = nil end
      if not s.seen.whirl then s.seen.whirl = true; say(session, f, "whirl_thrown") end
    end
  elseif list and idle and hs then
    local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
    for _, o in ipairs(list) do
      if not o.solved and math.abs((p.y or 0) - (o.y or 0)) < 20 then
        local b = TP.box(o.def)
        local on = M.hit(b, p.x, p.z, p.radius) and (f.speed or 0) > 0
        o._press = on and (o._press or 0) + dt or 0
        if o._press > 0.22 then -- (he swims against it: a short touch still lets A ask for help)
          o._press = 0
          local from = { p.x - o.x, p.z - o.z }
          local x, z, y = M.away(f, o, from)
          local r = sqrt(from[1] ^ 2 + from[2] ^ 2)
          local wide = false
          for k = 1, 6 do local a = k / 6 * 2 * pi; local qx, qz = o.x + sin(a) * r, o.z + cos(a) * r; local fy = f.coll.floorAt and f.coll:floorAt(qx, qz, (p.y or 0) + 6, 6); if not fy or math.abs(fy - (p.y or 0)) > 8 then wide = true end end
          s.throw = { o = o, t = 0, a = atan2(from[1], from[2]), r = r, dir = (o.def.f or 0) >= 180 and -1 or 1, x = x, z = z, y = y, y0 = p.y, sx = p.x, sz = p.z, wide = wide }
          M.stats.thrown = M.stats.thrown + 1
          sound(f, 0x47)
          break
        end
      end
    end
  end
  for _, o in ipairs(list or {}) do -- (a calmed one sinks away)
    local k = s.whirl[o.id]; if k == nil then k = o.solved and 0 or 1 end
    s.whirl[o.id] = o.solved and max(0, k - dt / 2.2) or 1
  end
  if not d then return end
  -- no wild POKeMON rolls while a stream carries him, or from the moment he nears its mouth (PlusField.startWild lets go of the hold a ride has on
  -- him: a battle that began in mid-stream left both running at once), nor while a whirl has him
  if M.held(s, p) and session.field then session.field.zoneCool = max(session.field.zoneCool or 0, 1.5) end
  -- CLAMS
  if d.clams then
    s.clam = s.clam or {}
    for i, c in ipairs(d.clams) do
      local q = s.clam[c.id]
      if not q then q = { phase = i * 2.3 }; s.clam[c.id] = q end
      if not (q.a and q.a.alive ~= false and q.n == f.npcs) or s.t - (q.look or -9) > 1 then q.a, q.n, q.look = actor(f, "clamlid_" .. c.id), f.npcs, s.t; q.pearl = actor(f, "clampearl_" .. c.id) end
      local want = session.store:flag("dp1.clam_" .. c.id) and 0.35 or M.lid({ period = c.period, open = c.open, phase = q.phase }, s.t)
      if q.hold and s.t < q.hold then want = q.holdAt or 1 end
      if q.v == 1 and want < 1 then q.snap = true elseif want == 0 and q.snap then q.snap = nil; if (p.x - c.x) ^ 2 + (p.z - c.z) ^ 2 < 90 ^ 2 then sound(f, 0x44) end end
      q.v = want
      local a = q.a
      if a then
        if a._deep1 ~= q then
          a._deep1 = q
          local sc = c.scale or 1
          a.world = function(me)
            local r, pr = math.rad(me.facing or 0), -math.rad(M.SWING * (q.v or 0))
            local cc, ss, cp, sp = cos(r) * sc, sin(r) * sc, cos(pr), sin(pr)
            return { cc, ss * sp, ss * cp, me.x, 0, cp * sc, -sp * sc, me.y, -ss, cc * sp, cc * cp, me.z, 0, 0, 0, 1 }
          end
        end
      end
      if q.pearl then q.pearl.hidden = (q.v or 0) < 0.08 end
    end
  end
  -- SOMEBODY SHY
  local sh = d.shy
  if sh and not session.store:flag(sh.gone or "dp1.none") then
    local vx, vz = p.x - (s.lx or p.x), p.z - (s.lz or p.z)
    s.v = (s.v or 0) + ((dt > 0 and sqrt(vx * vx + vz * vz) / dt or 0) - (s.v or 0)) * min(1, dt * 3)
    local near = (p.x - sh.x) ^ 2 + (p.z - sh.z) ^ 2 < (sh.r or 120) ^ 2
    s.slow = (near and s.v < M.SLOW_V) and s.slow + dt or (s.v > M.SLOW_V * 1.6 and 0 or s.slow)
    local night = false
    pcall(function() local ph = require("src.colosseum.plus.daynight.DayClock").phase(); night = ph == "night" end)
    local out = (night or s.slow > M.SLOW_T) and near or false
    if s.shyOut and near and s.v < M.SLOW_V * 2.6 then out = true end
    if out ~= (s.shyOut or false) then s.shyOut = out; session.store:setFlag(sh.flag, out); if out and not s.seen.shy then s.seen.shy = true; say(session, f, "shy_peek") end end
  end
  s.lx, s.lz = p.x, p.z
  -- THE TIMED SWIM
  local sw = d.swim
  if sw and sw.hoops and #sw.hoops > 1 then
    local r = s.run
    if r and idle then r.t = r.t + dt end
    local want = r and r.next or 1
    local h = sw.hoops[want]
    local hx, hz = h.x or h[1], h.z or h[2]
    if idle and (p.x - hx) ^ 2 + (p.z - hz) ^ 2 < 19 ^ 2 then
      if not r then
        if (s.runWait or 0) <= 0 then s.run = { t = 0, next = 2 }; M.stats.runs = M.stats.runs + 1; sound(f, 0x3CA); s.flash = { want, s.t } end
      elseif want == #sw.hoops then
        local tenths = floor(r.t * 10 + 0.5)
        s.run, s.runWait = nil, 4
        session.store:setVar("dp1.last", tenths)
        sound(f, 0x3CA)
        session.runner:start("dp1.swim_done", { interactive = true })
      else r.next = want + 1; sound(f, 0x47); s.flash = { want, s.t } end
    end
    if (p.x - hx) ^ 2 + (p.z - hz) ^ 2 > 60 ^ 2 or not s.runWait then s.runWait = max(0, (s.runWait or 0) - dt) end
    if s.run and s.run.t > (sw.limit or 90) then s.run = nil; say(session, f, "swim_late") end
  end
end

-- ---- the script calls (PlusScript) ------------------------------------------------------------------------------------
function M.api(p)
  p.deepClam = function(id) -- "open" (then it stays open while he reaches in) | "shut"
    local s = M.state; local q = s and s.clam and s.clam[id]
    if not q then return "open" end
    if (q.v or 0) > 0.6 then q.hold, q.holdAt = s.t + 4, 1; return "open" end
    return "shut"
  end
  p.deepSnap = function(id) local s = M.state; local q = s and s.clam and s.clam[id]; if q then q.hold = nil end; M.stats.taken = M.stats.taken + 1 end
  p.deepRun = function() return M.state and M.state.run and true or false end
end

-- ---- drawing ------------------------------------------------------------------------------------------------------------
-- a funnel = strips and motes whose place is worked out on the GPU from the clock: angle, height, kind
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local SH = [[
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform vec3 at;
uniform float t;
uniform float k;
uniform vec2 size;
vec4 position(mat4 transform_projection, vec4 vp)
{
  float h = vp.y;
  float wide = 0.34 + 0.66 * pow(h, 1.2);
  float r = size.x * wide * vp.z * (0.35 + 0.65 * k);
  float a = vp.x + t * 2.6 + 0.5 * sin(t * 0.9 + h * 3.0); // (one speed for the whole height: a faster foot wound the bands up into nothing)
  float lean = sin(t * 0.7 + h * 2.2) * 5.0 * h * (1.0 - 0.4 * h);
  vec4 w = vec4(at.x + sin(a) * r + lean, at.y + h * size.y * k + VertexTexCoord.y, at.z + cos(a) * r + cos(t * 0.6 + h * 2.0) * 4.0 * h, 1.0);
  vec4 q = viewProj * w;
  q.y *= flipY;
  return q;
}
#endif
#ifdef PIXEL
uniform float k2;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
  float e = 1.0 - abs(uv.x * 2.0 - 1.0);
  float a = color.a * smoothstep(0.0, 0.55, e) * k2;
  if (a < 0.004) discard;
  return vec4(color.rgb, a);
}
#endif
]]
local mesh, shader, white
-- pure: the funnel's triangles (angle, height 0..1, radius factor / across, lift / colour)
function M.funnel()
  local v = {}
  local function add(a, h, r, u, y, c) v[#v + 1] = { a, h, r, u, y, c[1], c[2], c[3], c[4] } end
  local function ribbon(a0, h0, h1, turns, w, c, r)
    local n = 26
    for i = 0, n - 1 do
      local u0, u1 = i / n, (i + 1) / n
      local a, b = a0 + u0 * turns * 2 * pi, a0 + u1 * turns * 2 * pi
      local p, q = h0 + (h1 - h0) * u0, h0 + (h1 - h0) * u1
      local f0, f1 = sin(pi * min(1, u0 * 1.02)) ^ 0.6, sin(pi * min(1, u1 * 1.02)) ^ 0.6
      local c0, c1 = { c[1], c[2], c[3], c[4] * f0 }, { c[1], c[2], c[3], c[4] * f1 }
      local w0, w1 = w * (0.45 + p), w * (0.45 + q)
      add(a, p, r, 0, -w0, c0); add(b, q, r, 0, -w1, c1); add(b, q, r, 1, w1, c1)
      add(a, p, r, 0, -w0, c0); add(b, q, r, 1, w1, c1); add(a, p, r, 1, w0, c0)
    end
  end
  local FOAM, BLUE, SAND, DEEP = { 0.94, 1.0, 1.0, 0.85 }, { 0.50, 0.86, 0.96, 0.66 }, { 0.86, 0.76, 0.56, 0.80 }, { 0.10, 0.34, 0.48, 0.62 }
  for i = 0, 7 do ribbon(i / 8 * 2 * pi, 0, 1, 1.25, 13, DEEP, 0.92) end
  for i = 0, 4 do ribbon(i / 5 * 2 * pi + 0.3, 0.02, 1, 1.5, 4.2, BLUE, 1.0) end
  for i = 0, 5 do ribbon(i / 6 * 2 * pi + 0.9, 0.03, 0.98, 1.6, 2.8, FOAM, 1.04) end
  for i = 0, 3 do ribbon(i / 4 * 2 * pi, 0, 0.30, 0.9, 3.4, SAND, 1.25 + 0.15 * (i % 2)) end
  -- bubbles and grains: small diamonds
  local seed = 7
  local function rnd() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end
  for i = 1, 150 do
    local a, h, r, s = rnd() * 2 * pi, rnd() ^ 0.8, 0.85 + rnd() * 0.55, 0.7 + rnd() * 1.5
    local c = h < 0.25 and { 0.84, 0.74, 0.54, 0.8 } or { 0.92, 1.0, 1.0, 0.75 }
    local w = s / (6 + 20 * h) / max(0.4, r)
    add(a - w, h, r, 0.2, 0, c); add(a, h, r, 0.5, s, c); add(a + w, h, r, 0.2, 0, c)
    add(a - w, h, r, 0.2, 0, c); add(a, h, r, 0.5, -s, c); add(a + w, h, r, 0.2, 0, c)
  end
  return v
end
local function ready()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.shaderError = tostring(sh) end
    if shader then
      local okM, m = pcall(love.graphics.newMesh, FMT, M.funnel(), "triangles", "static")
      mesh = okM and m or nil
    end
  end
  return shader and mesh
end
function M.draw3d(f, vp)
  local s = M.state
  if M.OFF or not (s and s.f == f and s.list) then return end
  local any = false
  for _, o in ipairs(s.list) do if (s.whirl[o.id] or 0) > 0.01 then any = true end end
  if not any or not ready() then return end
  local g = love.graphics
  g.push("all")
  g.setShader(shader)
  shader:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  shader:send("flipY", -1)
  shader:send("t", s.t % 3600)
  g.setDepthMode("lequal", false); g.setBlendMode("alpha"); g.setMeshCullMode("none"); g.setColor(1, 1, 1, 1)
  for _, o in ipairs(s.list) do
    local k = s.whirl[o.id] or 0
    if k > 0.01 then
      shader:send("at", { o.x, (o.y or 0) + 0.5, o.z }); shader:send("k", k); shader:send("k2", min(1, k * 1.6))
      shader:send("size", { o.def.look_r or M.WHIRL_R, o.def.h or M.WHIRL_H })
      g.draw(mesh); M.stats.draws = M.stats.draws + 1
    end
  end
  g.pop()
end
-- the timed swim's clock and the next ring's mark
function M.text(tenths) return ("%d.%d"):format(floor(tenths / 10), tenths % 10) end
local fonts = {}
function M.drawScreen(f, vw, vh)
  local s = M.state
  if M.OFF or not (s and s.f == f and s.run and s.def and s.def.swim) then return end
  local g = love.graphics
  g.push("all"); g.origin(); g.setShader(); g.setBlendMode("alpha")
  local size = max(12, floor(vh / 20))
  fonts[size] = fonts[size] or g.newFont(size)
  g.setFont(fonts[size])
  local txt = M.text(floor(s.run.t * 10)) .. "   " .. (s.run.next - 1) .. " / " .. #s.def.swim.hoops
  local w = fonts[size]:getWidth(txt)
  g.setColor(0.02, 0.12, 0.18, 0.62); g.rectangle("fill", vw / 2 - w / 2 - size, vh * 0.10, w + 2 * size, size * 1.7, size * 0.5)
  g.setColor(0.85, 1, 1, 1); g.print(txt, floor(vw / 2 - w / 2), floor(vh * 0.10 + size * 0.2))
  g.pop()
end

return M
