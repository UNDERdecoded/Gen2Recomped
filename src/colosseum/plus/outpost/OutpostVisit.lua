-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS ONLINE, BUILD round 5 (COLOSSEUM_PLUS.md 43.36): OTHER PLAYERS' BASES ON YOUR ROAD. -- build5
--   * on a buildable road the Link Hub's bases for it (outpost/OutpostOnline: friends, then players met recently, then the
--     newest) stand on the road's LOTS: each on its own lot when that lot is free, else moved whole onto the next free lot;
--     never on the lot of your own base; at most MAX_BASES a road and a PIECE BUDGET (BUDGET, PHONE_BUDGET on phones) -
--     the rest wait.
--   * READ-ONLY and GHOSTED: the pieces are the same library models, drawn pale and see-through (GHOST tint), with no
--     collision (Wes walks through), no machines, no doors (build6: baked into per-base batches and drawn by the ghost
--     shader with a depth pre-pass - outpost/OutpostGhost); a MARKER over the base: a pin and the owner's name ("RUI'S
--     OUTPOST", FRIEND in gold).
--   * A at the marker (the ObjectPrompts hand; pad A, ENTER, a tap) opens a small window: ADD FRIEND / UNFRIEND, HIDE THIS
--     BASE (never drawn or asked for again), REPORT (to the hub's moderation; hides it for you too), CLOSE.
--   * your own base is sent to the hub a few seconds after it changes (OutpostOnline.syncBase, OB2).

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local On = require("src.colosseum.plus.outpost.OutpostOnline")

local M = {}
M.ON = true
M.MAX_BASES = 4
M.BUDGET = 700
M.PHONE_BUDGET = 260
M.GHOST = { 0.74, 0.88, 1.0, 0.5 }
M.BATCHED = true -- build6: the pieces baked into per-base batches drawn by the ghost shader (outpost/OutpostGhost); false = round 5's tinted single draws
M.SOLID = true -- obase1 (user 2026-12-23: "don't have them ghosted"): visited bases are ordinary SOLID pieces (the road's own draw path, their colours / materials) that Wes walks on and is stopped by (outpost/OutpostVisitSolid1); the name plate stays. false = build6's ghost batches
M.SEAT3 = true -- obuild3: visited kit pieces at their owner's heights (false = on the land under each piece, as before)
M.MARK_NEAR = 900
M.ghosts = {}     -- { id, name, fr, cx, cz, y, top, actors, n, cut }
M.st, M.room, M.built = nil, nil, -1
M.menu = nil
M.stats = { built = 0, pieces = 0, skipped = 0, cut = 0, menus = 0, hides = 0, reports = 0, friends = 0, syncs = 0 }

local floor, max, min, sqrt, deg = math.floor, math.max, math.min, math.sqrt, math.deg
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function phone() local ok, w, h = pcall(function() return love.graphics.getDimensions() end); return ok and h and h < 480 end

function M.clear()
  local st = M.st
  for _, g in ipairs(M.ghosts) do
    for _, a in ipairs(g.actors) do
      if st and st.decor then for i = #st.decor, 1, -1 do if st.decor[i] == a then table.remove(st.decor, i); break end end end
    end
    pcall(function() require("src.colosseum.plus.outpost.OutpostGhost").release(g) end) -- build6: the base's merged ghost batches
    pcall(function() require("src.colosseum.plus.outpost.OutpostVisitBatch3").release(g) end) -- obase3
  end
  M.ghosts = {}
  pcall(function() require("src.colosseum.plus.outpost.OutpostVisitSolid1").clear() end) -- obase1: the visited bases' collision
end

-- build11: an off-lot base's own claim spot (a pseudo lot { id, x, z, own = true }) when it keeps clear of your base and of
-- the visiting bases already placed (plots never overlap: centre distance >= both plots + a gap); nil = take a lot instead
M.OWN_GAP = 40
function M.ownSpot(b, mine, placed, def)
  if not (b and type(b.x) == "number" and type(b.z) == "number") then return nil end
  local P = tonumber(b.plot) or (D.RULES and D.RULES.plot) or 96
  if def and def.bores11 then local okH, H16 = pcall(require, "src.colosseum.plus.road.RoadBoreHill16"); if okH and H16.plotHits(def, b.x, b.z, P + 20) then return nil end end -- roads16: never in a road's outcrop rock (a free lot instead)
  local function clear(x, z, p2)
    local need = P + (tonumber(p2) or (D.RULES and D.RULES.plot) or 96) + M.OWN_GAP
    return math.abs(b.x - x) >= need or math.abs(b.z - z) >= need
  end
  if mine and type(mine.x) == "number" and not clear(mine.x, mine.z, mine.plot) then return nil end
  for _, a in ipairs(placed or {}) do
    local ab = a.e.base
    if not clear(ab.x + a.dx, ab.z + a.dz, ab.plot) then return nil end
  end
  return { id = "own:" .. tostring(b.x) .. "," .. tostring(b.z), x = b.x, z = b.z, own = true }
end

-- which lot each base stands on: { { e, dx, dz, lot } } (pure: tests)
function M.assign(def, mine, list, maxBases)
  local lots = (def and def.buildable) or {}
  local Op = OP()
  local used = {}
  if mine then local l = Op.lotAt(def, mine.x, mine.z, 0); if l then used[l] = true end end
  local out = {}
  for _, e in ipairs(list) do
    if #out >= (maxBases or M.MAX_BASES) then break end
    local b = e.base
    local l0 = Op.lotAt(def, b.x, b.z, 0)
    local pick, dx, dz = nil, 0, 0
    local own = (not l0) and M.ownSpot(b, mine, out, def) or nil -- roads16: def (outcrops); build11: a base claimed off the lots (claim anywhere) stands at its real claim spot when that is clear
    if own then pick = own
    elseif l0 and not used[l0] then pick = l0
    else
      for _, l in ipairs(lots) do if not used[l] then pick = l; break end end
      if pick then
        if l0 then dx, dz = pick.x - l0.x, pick.z - l0.z else dx, dz = pick.x - b.x, pick.z - b.z end
      end
    end
    if pick then used[pick] = true; out[#out + 1] = { e = e, dx = dx, dz = dz, lot = pick } end
  end
  return out
end

local function ghostDraw(a, tint)
  local orig = a.draw
  local G = M.GHOST
  rawset(a, "draw", function(self, ...)
    local r, g, b = 1, 1, 1
    if tint then r, g, b = tint[1], tint[2], tint[3] end
    love.graphics.setColor(r * G[1], g * G[2], b * G[3], G[4])
    local ok, e = pcall(orig, self, ...)
    love.graphics.setColor(1, 1, 1, 1)
    if not ok then error(e, 0) end
  end)
end

function M.build(st, f)
  M.clear()
  M.st = st
  local Op = OP()
  local room = Op.roomName(st)
  local Peer = require("src.colosseum.plus.outpost.OutpostPeer1") -- obase1: the players you are online with first (world service / co-op team), then the hub's
  local list = Peer.merge(Peer.roadBases(room), On.enabled() and On.roadBases(room) or {})
  if #list == 0 then return end
  local solid = M.SOLID
  local okB13, B13 = pcall(require, "src.colosseum.plus.outpost.OutpostB13") -- (BUILD-13's game objects: hidden when this player's cache lacks the model)
  local o = Op.state()
  local mine = o and S.base(o, room)
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local okC, content = pcall(function() return Op.session().watcher.content end)
  local budget = phone() and M.PHONE_BUDGET or M.BUDGET
  local dir = deg(st.frame.dir or 0)
  for _, asg in ipairs(M.assign(st.segDef, mine, list, M.MAX_BASES)) do
    local e, b = asg.e, asg.e.base
    if budget <= 0 then M.stats.skipped = M.stats.skipped + 1; break end
    local cx, cz = b.x + asg.dx, b.z + asg.dz
    local g = { id = e.id, name = e.name, fr = On.isFriend(e.id), cx = cx, cz = cz, actors = {}, n = 0, top = 30, peer = e.peer, solid = solid }
    local datum = Op.datum(st, { x = cx, z = cz, pieces = b.pieces, seatDx = asg.dx, seatDz = asg.dz }) -- cpres1: + the pieces (outpost/OutpostSeat1 seats the lowest storey)
    g.y = datum
    local recs = {} -- obase1: { p, a } for the walk / collision index
    for _, p in ipairs(b.pieces) do
      if budget <= 0 then g.cut = true; M.stats.cut = M.stats.cut + 1; break end
      local bd = D.BUILD[p.b]
      if bd and bd.game and okB13 and B13 and B13.available then local okA, av = pcall(B13.available, f, bd); if okA and not av then bd = nil end end -- obase1: a game object this cache can't draw is skipped
      if bd then
        local px, pz = p.x + asg.dx, p.z + asg.dz
        local a = RD.place(st, f, okC and content or nil, bd.piece, px, pz, (p.r or 0) * 90, bd.scale or 1, false)
        if a and M.BATCHED and not solid then for i = #st.decor, 1, -1 do if st.decor[i] == a then table.remove(st.decor, i); break end end end -- build6: not a road decor piece - drawn by the base's ghost batches (outpost/OutpostGhost) (obase1: solid bases stay in the road's draw)
        if a then
          a.noMerge, a.outpost, a.obGhost = true, true, (not solid) or nil
          a.lodKeep, a.drawFar = true, solid and 2600 or 1600
          if solid then a.obVisit = true; pcall(function() Op.tagKinds(f, a.m) end) end -- obase1
          local q = { x = px, z = pz, r = p.r, ry = p.ry, rx = p.rx, rz = p.rz, sx = p.sx, sy = p.sy, sz = p.sz, mx = p.mx, y = p.y }
          if M.SEAT3 and not p.dy then -- obuild3: a kit piece stands as on its owner's screen (Outpost.spawnPiece): its snapped level, the lift of the floor under it / a roof's height, a stair's foot on the land - it stood on the bare land under its own middle
            local lift = Op.liftAt and Op.liftAt(b, p, bd) or 0
            if p.seatY then a.y = datum + p.seatY + lift; M.stats.seat3 = (M.stats.seat3 or 0) + 1
            elseif bd.walk == "ramp" and Op.RAMP_FOOT12 and Op.rampFootY and lift == 0 then a.y = Op.rampFootY(st, q, bd, a.y)
            else a.y = a.y + lift end
          end
          if p.dy then
            a.y = datum + p.dy
            local W0 = S.matrix(q, a.x, a.y, a.z, dir)
            a.world = function() return W0 end
          elseif not S.plainT(q) then
            if p.y then a.y = a.y + p.y end
            local W0 = S.matrix(q, a.x, a.y, a.z, dir)
            a.world = function() return W0 end
          end
          local tr, tg, tb = D.tintOf(p)
          if solid then
            if tr then local orig = a.draw; rawset(a, "draw", function(self, ...) love.graphics.setColor(tr, tg, tb, 1); local ok, er = pcall(orig, self, ...); love.graphics.setColor(1, 1, 1, 1); if not ok then error(er, 0) end end) end -- obase1: the owner's colour, as on their own base (Outpost.spawnPiece)
          elseif not M.BATCHED then ghostDraw(a, tr and { tr, tg, tb } or nil) end -- (build6: the round-5 tint only when the batches are off)
          recs[#recs + 1] = { p = q, a = a, b = p.b } -- obase1 (q has no build id: it rides beside)
          g.actors[#g.actors + 1] = a
          if solid then g.vb3 = g.vb3 or {}; g.vb3[#g.vb3 + 1] = { a = a, p = p, bd = bd, dy = (a.y or datum) - datum } end -- obase3: the static pieces are baked into per-base batches (outpost/OutpostVisitBatch3)
          if solid and bd.statue and p.sp then local okSt, sa = pcall(function() local qs = {}; for k, v in pairs(q) do qs[k] = v end; qs.sp, qs.sh = p.sp, p.sh; return require("src.colosseum.plus.statue.StatueDecor").statueFor(st, f, a, qs, bd) end); if okSt and sa then g.actors[#g.actors + 1] = sa end end -- cpstat2: the owner's POKeMON statue (none when this cache lacks the model: the pedestal alone)
          g.n = g.n + 1
          budget = budget - 1
          g.top = max(g.top, (a.y - datum) + (bd.h or 14) * (p.sy or 1))
          if p.b == "claim" then g.mx, g.mz = px, pz end
        end
      end
    end
    -- the marker stands at the claim post (else the plot's centre)
    local wx, wz = st.frame:toWorld(g.mx or cx, g.mz or cz)
    g.wx, g.wz = wx, wz
    g.entry = { id = "ob_visit_" .. e.id, x = wx, z = wz, y = datum + 10, uxHint = { icon = "hand", verb = "LOOK", y = 34 }, visit = g }
    g.entry.canA = function() return Op.target == g.entry end
    if M.BATCHED and not solid then require("src.colosseum.plus.outpost.OutpostGhost").queue(g, g.actors) end -- build6: baked into per-base batches over the next frames (tick) (obase1: not for solid bases)
    if solid then local VS = require("src.colosseum.plus.outpost.OutpostVisitSolid1"); VS.add(st, VS.baseOf(g, recs, b.plot, b), datum) end -- obase1: walk / collide (obase2: + b = the dug land)
    pcall(function() require("src.colosseum.plus.outpost.OutpostDoor14").visited(st, g, recs) end) -- build14: the visited base's room furniture draws only inside its room
    if solid then pcall(function() require("src.colosseum.plus.outpost.OutpostVisitBatch3").queue(g) end) end -- obase3: bake queue (phone budget)
    M.ghosts[#M.ghosts + 1] = g
    On.met(e.id)
    M.stats.pieces = M.stats.pieces + g.n
  end
  M.stats.built = M.stats.built + 1
end

-- obuild3: a visitor's base is raised when its disc pieces are ready (assets/PieceStore3's worker), WAIT3 s at most - cutting
-- them inside the build held the frame for each new source room
M.WAIT3 = 5
function M.piecesReady(f, room, dt, hubOn)
  if M.WAIT3 <= 0 then return true end
  M.waitT = (M.waitT or 0) + (dt or 0)
  if M.waitT > M.WAIT3 then M.waitT = 0; return true end
  local pending = false
  local ok = pcall(function()
    local PS = require("src.colosseum.plus.assets.PieceStore3")
    if not (PS.ON and PS.ASYNC) then return end
    local asked = {}
    local Peer = require("src.colosseum.plus.outpost.OutpostPeer1")
    for _, e in ipairs(Peer.merge(Peer.roadBases(room), hubOn and On.roadBases(room) or {})) do
      for _, p in ipairs(e.base and e.base.pieces or {}) do
        local bd = D.BUILD[p.b]
        if bd and bd.piece and not asked[bd.piece] then asked[bd.piece] = true; if PS.want(f, bd.piece, bd.scale or 1) == "pending" then pending = true end end
      end
    end
  end)
  if ok and pending then return false end
  M.waitT = 0
  return true
end

-- per frame (Outpost.tick's "-- build5" line): the queue, the road's bases, your own base's sync
function M.tick(f, dt)
  if not M.ON then return end
  On.install()
  On.tick(dt)
  local Op = OP()
  local st = Op.st
  local onRoad = st and Op.road(f) == st and Op.buildable(st)
  local Peer = require("src.colosseum.plus.outpost.OutpostPeer1")
  do local okP, eP = pcall(Peer.tick, dt, onRoad and Op.roomName(st) or nil); if not okP then Op.lastError = "peer " .. tostring(eP) end end -- obase1: bases of the players you are online with (any world, not only the hub)
  if not onRoad then
    if M.st and M.st ~= st then for _, g in ipairs(M.ghosts) do pcall(function() require("src.colosseum.plus.outpost.OutpostVisitBatch3").release(g) end) end; M.ghosts, M.st, M.built = {}, nil, -1; pcall(function() require("src.colosseum.plus.outpost.OutpostVisitSolid1").clear() end) end -- obase3: (release the batches first)
    M.menu = nil
    return
  end
  local room = Op.roomName(st)
  local hubOn = On.enabled()
  if not hubOn and not Peer.enabled() then if #M.ghosts > 0 then M.clear(); M.built = -1 end; return end -- obase1: the hub off (or none) no longer hides the world players' bases
  if hubOn then On.wantRoad(room) end
  local ver = On.version .. ":" .. Peer.version -- obase1
  if (M.st ~= st or M.built ~= ver) and M.piecesReady(f, room, dt, hubOn) then -- obuild3: (its disc pieces cut by the worker first)
    M.built = ver
    local ok, e = pcall(M.build, st, f)
    if not ok then Op.lastError = "visit " .. tostring(e) end
  end
  if M.BATCHED and not M.SOLID and #M.ghosts > 0 then local okB, eB = pcall(require("src.colosseum.plus.outpost.OutpostGhost").bakeStep, M.ghosts); if not okB then Op.lastError = "ghost bake " .. tostring(eB) end end -- build6
  if M.SOLID and #M.ghosts > 0 then local okV, eV = pcall(require("src.colosseum.plus.outpost.OutpostVisitBatch3").bakeStep, M.ghosts, st); if not okV then Op.lastError = "visit bake " .. tostring(eV) end end -- obase3
  M.syncT = (M.syncT or 0) + dt
  if M.syncT > 2 then
    M.syncT = 0
    local o = Op.state()
    local base = o and S.base(o, room)
    if base and #base.pieces > 0 then
      local sx = 0
      for _, p in ipairs(base.pieces) do sx = sx + (p.x or 0) * 3 + (p.z or 0) * 7 + (p.dy or 0) * 11 + (p.ry or (p.r or 0) * 90) + (p.sx or 1) + (p.sy or 1) * 2 + #tostring(p.col or "") + #tostring(p.mat or "") + ((not p.dy and p.seatY) or 0) * 13 end -- obuild3: + seatY
      On.syncBase(room, base, #base.pieces .. ":" .. floor(sx * 100))
      M.stats.syncs = M.stats.syncs + 1
    end
  end
end

-- Outpost.pick's "-- build5" line: the nearest marker in front of Wes competes with the pieces / nodes
function M.pick(f, facingOk, best, bd)
  if M.menu then return best, bd end
  for _, g in ipairs(M.ghosts) do
    if g.entry then
      local ok, d = facingOk(f.player, g.wx, g.wz, 26)
      if ok and (not bd or d < bd) then best, bd = g.entry, d end
    end
  end
  return best, bd
end

-- ---- the window ----------------------------------------------------------------------------------------------------------------
function M.options(g)
  return {
    { label = On.isFriend(g.id) and "UNFRIEND" or "ADD FRIEND", id = "friend" },
    { label = "HIDE THIS BASE", id = "hide" },
    { label = "REPORT", id = "report" },
    { label = "CLOSE", id = "close" },
  }
end
function M.act(f, e)
  local g = e and e.visit
  if not g then return false end
  local t = love and love.timer and love.timer.getTime() or 0
  if M.closedAt and t - M.closedAt < 0.3 then return true end -- (one A press reaches both the field's A and the pad hook)
  M.menu = { g = g, sel = 1, t0 = love and love.timer and love.timer.getTime() or 0 }
  M.stats.menus = M.stats.menus + 1
  pcall(function() require("src.colosseum.plus.outpost.OutpostSkin").sound(f, "decide") end)
  return true
end
local function toast(t) local s = OP().session(); if s and s.toast then s:toast(t, 3) end end
function M.choose(f, id)
  local m = M.menu
  if not m then return false end
  local g = m.g
  if id == "friend" then
    if On.isFriend(g.id) then On.unfriend(g.id); g.fr = false; toast(g.name .. " is no longer on your friends list.")
    else On.addFriend(g.id, g.name); g.fr = true; M.stats.friends = M.stats.friends + 1; toast(g.name .. " is now a friend: their outposts come first on every road.") end
  elseif id == "hide" then
    On.hide(g.id); M.stats.hides = M.stats.hides + 1; toast(g.name .. "'s outpost is hidden. It will not appear again.")
  elseif id == "report" then
    if not g.peer then On.report("base", g.id) end; On.hide(g.id); -- obase1: a world player's base is hidden for you (not a hub owner id) M.stats.reports = M.stats.reports + 1; toast("Thank you. The report went to the Link Hub, and the outpost is hidden for you.")
  end
  M.menu = nil
  return true
end
-- input while the window is open (Outpost.keypressed / gamepadpressed / touchpressed "-- build5" lines) -> taken
function M.input(f, kind, a, x, y)
  local m = M.menu
  if not m then return false end
  local r = M.input0(f, kind, a, x, y)
  if not M.menu then M.closedAt = love and love.timer and love.timer.getTime() or 0 end
  return r
end
function M.input0(f, kind, a, x, y)
  local m = M.menu
  if (love and love.timer and love.timer.getTime() or 1e9) - (m.t0 or 0) < 0.2 then return true end -- (the press that opened it)
  local opts = M.options(m.g)
  local Sk = package.loaded["src.colosseum.plus.outpost.OutpostSkin"]
  local function mv(d) m.sel = (m.sel - 1 + d) % #opts + 1; if Sk then pcall(Sk.sound, f, "cursor") end end
  if kind == "key" then
    if a == "up" or a == "w" then mv(-1) elseif a == "down" or a == "s" then mv(1)
    elseif a == "return" or a == "space" or a == "z" or a == "kpenter" then M.choose(f, opts[m.sel].id)
    elseif a == "escape" or a == "backspace" or a == "x" then M.menu = nil end
  elseif kind == "pad" then
    if a == "dpup" then mv(-1) elseif a == "dpdown" then mv(1) elseif a == "a" then M.choose(f, opts[m.sel].id) elseif a == "b" or a == "start" then M.menu = nil end
  elseif kind == "touch" then
    for i, r in ipairs(m.hits or {}) do if x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] then m.sel = i; M.choose(f, opts[i].id); return true end end
    M.menu = nil
  end
  return true
end

-- build6: the ghost bases in the 3D pass (Outpost.draw3d's "-- build6" line): per-base batches, ghost shader, depth pre-pass
function M.draw3d(f, vp, view, opts)
  if M.SOLID and #M.ghosts > 0 then return require("src.colosseum.plus.outpost.OutpostVisitBatch3").draw(M.ghosts, vp, view, opts) end -- obase3: solid bases' static pieces as per-base batches (the rest draws with the road)
  if not M.BATCHED or M.SOLID or #M.ghosts == 0 then return 0 end -- (obase1: solid bases draw with the road)
  return require("src.colosseum.plus.outpost.OutpostGhost").draw(M.ghosts, vp, view)
end

-- ---- drawing (Outpost.draw's "-- build5" line) ---------------------------------------------------------------------------------
function M.draw(f, L, sc)
  if #M.ghosts == 0 and not M.menu then return end
  local Op = OP()
  local G = love.graphics
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local p = f.player
  G.push("all")
  local DO14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"] -- obase2: inside a room (high in the pocket) no name plate floats in the black
  for _, g in ipairs(M.ghosts) do
    if g.wx and not (DO14 and DO14.inside) and (g.wx - p.x) ^ 2 + (g.wz - p.z) ^ 2 < M.MARK_NEAR * M.MARK_NEAR then
      local sx, sy = Op.project(f, g.wx, g.y + g.top + 16, g.wz)
      local bx, by = Op.project(f, g.wx, g.y + g.top + 2, g.wz)
      M.lastPlate = { sx, sy, g.top, bx, by }
      local gx, gy = Op.project(f, g.wx, g.y, g.wz)
      if sx and sy < L.view.y + 40 * sc and gy and gy > L.view.y + 40 * sc and gy < L.view.y + L.view.h then sy = L.view.y + 40 * sc; bx, by = nil, nil end -- (a tall base near the screen's top: the plate stays in view, the pin goes)
      if sx and sx > L.view.x and sx < L.view.x + L.view.w and sy > L.view.y and sy < L.view.y + L.view.h then
        M.stats.plates = (M.stats.plates or 0) + 1
        local d = sqrt((g.wx - p.x) ^ 2 + (g.wz - p.z) ^ 2)
        local k = max(0.8, min(1.15, 1.4 - d / 900))
        local title = g.name .. "'S OUTPOST"
        local tw = Sk.width(f, title, sc * 0.8 * k) + 22 * sc * k
        local th = Sk.lineH(f, sc * 0.8 * k) + (g.fr and Sk.lineH(f, sc * 0.6 * k) or 0) + 8 * sc * k
        local tx, ty = sx - tw / 2, sy - th
        -- the pin: a stem down to the roof line and a diamond head
        if bx then G.setColor(1, 0.86, 0.35, 0.8); G.setLineWidth(2 * sc); G.line(sx, sy, bx, by); G.polygon("fill", bx, by + 5 * sc, bx - 5 * sc, by, bx, by - 5 * sc, bx + 5 * sc, by) end
        G.setColor(1, 1, 1, 0.92)
        Sk.window(f, tx, ty, tw, th)
        Sk.text(f, title, tx, ty + 4 * sc * k, { scale = sc * 0.8 * k, align = "center", w = tw, color = Sk.COL.text })
        if g.fr then Sk.text(f, "FRIEND", tx, ty + 4 * sc * k + Sk.lineH(f, sc * 0.8 * k), { scale = sc * 0.6 * k, align = "center", w = tw, color = Sk.COL.gold }) end
      end
    end
  end
  G.pop()
  local m = M.menu
  if m then
    local opts = M.options(m.g)
    local w, bh = floor(300 * sc), floor((phone() and 40 or 32) * sc)
    local h = floor(46 * sc) + #opts * (bh + 6 * sc) + 10 * sc
    local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + (L.view.h - h) / 2
    G.push("all")
    Sk.window(f, x, y, w, h, love.timer.getTime() - (m.t0 or 0))
    Sk.text(f, m.g.name .. "'S OUTPOST", x, y + 10 * sc, { scale = sc * 0.9, align = "center", w = w, color = Sk.COL.gold, fit = true })
    Sk.text(f, ("%d PIECES  -  READ-ONLY%s"):format(m.g.n, m.g.cut and " (PART SHOWN)" or ""), x, y + 10 * sc + Sk.lineH(f, sc * 0.9), { scale = sc * 0.62, align = "center", w = w, color = Sk.COL.dim })
    m.hits = {}
    local yy = y + floor(46 * sc)
    for i, o in ipairs(opts) do
      local r = Sk.button(f, x + 16 * sc, yy, w - 32 * sc, bh, o.label, sc * 0.85, i == m.sel)
      m.hits[i] = { x + 16 * sc, yy, w - 32 * sc, bh }
      if i == m.sel then Sk.hand(f, x + 12 * sc, yy + bh / 2, sc) end
      yy = yy + bh + 6 * sc
    end
    G.pop()
  end
end

return M
