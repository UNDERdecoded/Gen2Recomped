-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS round 2 (BUILD r2, COLOSSEUM_PLUS.md 43.15): THROW-TO-HARVEST (user 2026-12-22: "Have left bumper or right
-- mouse button throw a pokemon out and if it's type matches and gets thrown near an object it can harvest have it do that").
--
-- BINDINGS (checked first): in the + field the RIGHT MOUSE button did nothing (the mouse reaches the field only as touch id
-- "mouse" = the left button: the left half a stick, the right half the camera) and pad LB only acts with the dev bar open
-- (room skip). So: RIGHT MOUSE CLICK / pad LB / the touch THROW button = THROW (again while it is out = RECALL); the
-- mouse wheel... stays the camera zoom; CHOOSE: keyboard G / pad: the OUTPOST menu's BAG row "POKeMON TO THROW" (L3 stays free for JUMP's jump) / tap the POKeMON chip cycles the party
-- member to throw (default: the lead); its name rides on the HUD chip.
-- THE THROW: Wes's procedural throw (outpost/OutpostRig, every look), a ball (red over white, original billboard art) on a
-- short arc 80 u along his facing with a landing ring, the open burst (a white flash) and the disc's release jingle by
-- reference; the POKeMON appears there (follow/Follow's builder, its own disc model).
-- THE WORK: if a live node within 70 u of the landing takes help from its TYPE (OutpostData.NODES[kind].help.types - the
-- same table the base workers and the gathering helpers use), it walks there and works it on the SHARED harvest path
-- (Outpost.gather -> OutpostState.hit with { thrown }): one hit every THROWN_RATE s (2.2 s: about a stone tool's pace,
-- slower than any tool tier, + its type's +1), a hop and its attack clip's beat each hit, the node shrinking as with tools,
-- the yield popup. It stops when the node is spent, when RECALLED, or when Wes is 320 u away; then it runs back and returns
-- in a flash. No match: "<NAME> can't work this." - it plays by the landing spot a moment and comes back. Never a battle,
-- never on a door / person / HM site (they are not nodes), roads only (the outpost field).

-- harvfollow1 (user 2026-12-30: "when I have my pokemon following me and then throw it out to harvest something it throws a
-- second one out instead of just directing the pokemon I have out already to harvest it"): when the POKeMON to throw is the
-- one walking behind Wes (follow/Follow), no ball: M.out.own - the follower itself runs to the work and back (Follow.lend).

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.USE_FOLLOWER = true -- harvfollow1: false = always a ball and a second body, as before
M.out = nil       -- { member, phase, t, x, y, z, ..., fo, node }
M.pick = 1        -- the party index to throw
M.stats = { throws = 0, works = 0, hits = 0, refusals = 0, recalls = 0, mouse = 0, pad = 0, touch = 0 }
M.RANGE = 80
M.NEAR = 70
M.FAR = 320
M.SPEED = 55
local floor, max, min, abs, sqrt, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function Rig() return require("src.colosseum.plus.outpost.OutpostRig") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function Fol() return require("src.colosseum.follow.Follow") end -- harvfollow1
local function party(f) local shop = f.scripts and f.scripts.shop; return shop and shop.st and shop.st.party or {} end

function M.member(f)
  local p = party(f)
  local n = #p
  if n == 0 then return nil end
  for k = 0, n - 1 do
    local i = (M.pick - 1 + k) % n + 1
    local m = p[i]
    if m and not m.egg and (m.hp or 1) > 0 then M.pick = i; return m end
  end
  return nil
end

function M.cycle(f)
  local p = party(f)
  if #p == 0 then return end
  M.pick = M.pick % #p + 1
  M.member(f)
  sound(f, 0x44)
end

-- does a member's type work node kind? (the shared help table)
function M.works(f, member, kind)
  local def = D.NODES[kind]
  if not (def and def.help and member) then return false end
  if def.mines and def.mines > 1 then return false end -- (veins need a tool)
  local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
  local W = require("src.colosseum.plus.outpost.OutpostWork")
  local types = TP.speciesTypes(f, member.species)
  for _, t in ipairs(def.help.types or {}) do
    if types and (types[1] == W.TYPE_ID[t] or types[2] == W.TYPE_ID[t]) then return true end
  end
  return false
end

-- build3 (CAMP r2's request): THROW TARGETS - other modules register fn(f, o, what, x, z) -> taken: what = "can" (o nil:
-- would a throw landing at road-world x, z be yours? - lets the throw run on roads without an outpost field), or at the
-- landing (o = the throw: o.member, o.tx / ty / tz) "land" -> true takes it: the POKeMON then stands and hops for
-- o.targetSecs (default 2.5 s) and returns; the module runs its own scene.
M.TARGETS = M.TARGETS or {}
function M.landing(f)
  local p = f.player
  local r = rad(p.facing or 0)
  return p.x + sin(r) * M.RANGE, p.z + cos(r) * M.RANGE
end
function M.targetsCan(f)
  local x, z = M.landing(f)
  for _, fn in ipairs(M.TARGETS) do local ok, yes = pcall(fn, f, nil, "can", x, z); if ok and yes then return true end end
  return false
end
-- THROW (or RECALL when one is out) -> true when taken
function M.request(f, why)
  local st = OP().st or (OP().road(f) and (M.out or M.targetsCan(f)) and OP().road(f)) -- build3: + any road where a throw target says yes
  if not (st and st.mode ~= "ride") then return false end
  if M.out then
    if M.out.phase ~= "return" and M.out.phase ~= "fly" then M.out.phase = "return"; M.stats.recalls = M.stats.recalls + 1; sound(f, 0x44) end
    return true
  end
  local mem = M.member(f)
  if not mem then return false end
  local p = f.player
  local r = rad(p.facing or 0)
  local tx, tz = p.x + sin(r) * M.RANGE, p.z + cos(r) * M.RANGE
  local ty = (f.coll and f.coll.sample and f.coll:sample(tx, tz)) or p.y
  if M.sendFollower(f, mem, tx, ty, tz, why) then return true end -- harvfollow1
  M.out = { member = mem, phase = "wind", t = 0, sx = p.x, sy = p.y + 14, sz = p.z, tx = tx, ty = ty, tz = tz, why = why }
  M.stats.throws = M.stats.throws + 1
  M.stats[why] = (M.stats[why] or 0) + 1
  return true
end

function M.live(n) -- harvfollow1: still a node of this road? (built over, the field remade)
  for _, k in ipairs(OP().nodes) do if k == n then return true end end
  return false
end
local function nodeNear(x, z, r)
  local best, bd
  for _, n in ipairs(OP().nodes) do
    if not n.spent and n.x then
      local d = sqrt((n.x - x) ^ 2 + (n.z - z) ^ 2)
      if d <= r and (not bd or d < bd) then best, bd = n, d end
    end
  end
  return best
end

-- what the POKeMON does where it is: a throw target's scene, the node it can work, or nothing (the landing's own lines; o.fo stands there)
local function decide(f, o, targets) -- harvfollow1: out of M.tick, for the follower too
  local fo = o.fo
  for _, fn in ipairs(targets and M.TARGETS or {}) do local okT, took = pcall(fn, f, o, "land", o.tx, o.tz); if okT and took then o.plan = "target"; M.stats.targets = (M.stats.targets or 0) + 1; break end end -- build3: a throw target (CAMP: a cage)
  o.node = o.plan ~= "target" and nodeNear(o.tx, o.tz, M.NEAR) or nil
  if o.plan == "target" then
    -- (the target runs its own scene)
  elseif o.node and M.works(f, o.member, o.node.kind) then
    o.plan = "work"
    M.stats.works = M.stats.works + 1
    OP().float(fo.x, fo.y + 24, fo.z, (tostring(o.member.name or "POKeMON")):upper() .. " GETS TO WORK!", { 0.6, 1, 0.6 })
  else
    o.plan = "play"
    M.stats.refusals = M.stats.refusals + 1
    OP().session():toast((tostring(o.member.name or "POKeMON")):upper() .. (o.node and " can't work this." or " found nothing to work here."), 3)
  end
end

-- harvfollow1: the follower goes itself -> true. A throw target in reach (a camp's cage): to the landing spot first ("go")
function M.sendFollower(f, mem, tx, ty, tz, why)
  if not M.USE_FOLLOWER then return false end
  local o = { member = mem, own = true, phase = "go", t = 0, tx = tx, ty = ty, tz = tz, why = why }
  local ok, fo = pcall(Fol().lend, f, o)
  if not (ok and fo) then return false end
  o.fo = fo
  M.out = o
  M.stats.sent = (M.stats.sent or 0) + 1
  M.stats[why] = (M.stats[why] or 0) + 1
  if not M.targetsCan(f) then decide(f, o, false); o.phase = o.plan end
  sound(f, 0x44)
  return true
end
-- harvfollow1: is this party member out by a BALL now? (Follow hides its own body of it meanwhile; dt: a throw nobody ticks any more does not count)
function M.hasOut(member, dt)
  local o = M.out
  if not (M.USE_FOLLOWER and o and not o.own and Fol().same(o.member, member)) then return false end
  o.idle = (o.idle or 0) + (dt or 0)
  return o.idle < 1
end

local function ensureBody(f, o)
  if o.fo.body or o.failed then return end
  local F = require("src.colosseum.follow.Follow")
  local Load = require("src.colosseum.follow.FollowLoad")
  local fake = { species = o.member.species, pid = o.member.pid or 0, shiny = o.member.shiny, name = o.member.name }
  local okR, rec = pcall(F.recFor, f, fake)
  if okR and rec and not Load.ready(f, rec) and not F.SYNC_LOAD then pcall(Load.request, f, rec); return end
  local okB, body = pcall(F.build, f, fake)
  if okB and body then o.fo.body = body else o.failed = true end
end

function M.tick(f, dt)
  local o = M.out
  local body = Rig().bodyOf(f)
  local sk = Rig().skeletonOf(body)
  if not o then return end
  local F = require("src.colosseum.follow.Follow")
  local p = f.player
  o.t = o.t + dt
  o.idle = 0 -- harvfollow1
  if o.own and not F.holds(f, o) then M.out = nil; return end -- harvfollow1: back in its ball / a new room / a new lead: Follow has it again
  if M.USE_FOLLOWER and o.plan == "target" and not o.own then -- harvfollow1: the cage's break scene shows this POKeMON itself
    local okW, whyH = pcall(F.hiddenWhy, f)
    if okW and (whyH == "scene" or whyH == "scene camera") then M.out = nil; return end
  end
  if o.phase == "wind" then
    if sk then sk.outpost2 = { act = "throw", t = min(1, o.t / 0.7), name = body.m and body.m.rec and body.m.rec.name } end
    if o.t >= 0.38 then o.phase, o.t = "fly", 0; sound(f, 0x44) end
  elseif o.phase == "fly" then
    if sk then sk.outpost2 = { act = "throw", t = min(1, (0.38 + o.t) / 0.7), name = body.m and body.m.rec and body.m.rec.name } end
    local u = min(1, o.t / 0.7)
    o.bx = o.sx + (o.tx - o.sx) * u
    o.bz = o.sz + (o.tz - o.sz) * u
    o.by = o.sy + (o.ty + 4 - o.sy) * u + sin(u * math.pi) * 34
    if u >= 1 then
      if sk then sk.outpost2 = nil end
      o.phase, o.t = "burst", 0
      sound(f, 0x3CA)
      OP().burst(o.tx, o.ty + 6, o.tz, { 1, 1, 1 }, 14, 40, true)
      o.fo = { trail = {}, visible = true, appear = 0, x = o.tx, y = o.ty, z = o.tz, facing = p.facing or 0 }
      decide(f, o, true) -- harvfollow1: (the same lines, shared)
    end
  else
    ensureBody(f, o)
    local fo = o.fo
    local moved = 0
    local function face(want) -- harvfollow1: the follower turns, it does not snap round
      if not o.own then fo.facing = want; return end
      local df = (want - (fo.facing or 0) + 180) % 360 - 180
      fo.facing = (fo.facing or 0) + max(-540 * dt, min(540 * dt, df))
    end
    local function walkTo(x, z, stop)
      local dx, dz = x - fo.x, z - fo.z
      local d = sqrt(dx * dx + dz * dz)
      if d <= stop + 0.05 then return true end -- harvfollow1: + 0.05 (rounding at road coordinates left it standing by the node for good)
      local step = min(d - stop, M.SPEED * dt)
      fo.x, fo.z = fo.x + dx / d * step, fo.z + dz / d * step
      face(deg(atan2(dx, dz)))
      moved = step
      return false
    end
    if o.phase == "go" then -- harvfollow1: to the throw target, then the landing's own test
      if walkTo(o.tx, o.tz, 14) or o.t > 4 then decide(f, o, true); o.phase, o.t = o.plan, 0 end
    elseif o.phase == "burst" then
      fo.appear = min(1, o.t / 0.4)
      if o.t >= 0.45 then o.phase, o.t = o.plan, 0 end
    elseif o.phase == "work" then
      local n = o.node
      if not n or n.spent or (o.own and not M.live(n)) then o.phase, o.t = "return", 0
      elseif walkTo(n.x, n.z, (D.NODES[n.kind].r or 10) + 8) then
        face(deg(atan2(n.x - fo.x, n.z - fo.z)))
        o.workT = (o.workT or 0) + dt
        if o.workT >= D.THROWN_RATE then
          o.workT = 0
          fo.hop = 0.45
          if o.own then F.attackPose(fo) -- harvfollow1: (its resting clip comes back)
          elseif fo.body and fo.body.actor then pcall(function() fo.body.actor:setRole("attack") end) end
          local gopts = { thrown = { name = o.member.name } }
          OP().pendingOpts = gopts
          OP().gather(f, n, gopts)
          OP().pendingOpts = nil
          M.stats.hits = M.stats.hits + 1
          if n.spent then o.phase, o.t = "return", 0 end
        end
      end
    elseif o.phase == "play" or o.phase == "target" then -- build3: a throw target's POKeMON stands and hops too
      if o.t > (o.phase == "target" and (o.targetSecs or 2.5) or 2.5) then o.phase, o.t = "return", 0 end
      if floor(o.t * 2) ~= floor((o.t - dt) * 2) then fo.hop = 0.45 end
    elseif o.phase == "return" and o.own then -- harvfollow1: back to its place behind Wes; Follow walks it from there
      F.restPose(fo)
      if walkTo(p.x, p.z, F.gapFor(fo.body, f.partner ~= nil)) or o.t > 8 then F.giveBack(F.state); M.out = nil; return end
    elseif o.phase == "return" then
      if walkTo(p.x, p.z, 16) or o.t > 6 then
        OP().burst(fo.x, fo.y + 6, fo.z, { 1, 0.5, 0.5 }, 10, 30, true)
        sound(f, 0x44)
        M.out = nil
        return
      end
    end
    if o.own then fo.y = F.floorFor(f, fo.x, fo.z, fo.y) -- harvfollow1: the follower's own floor
    else fo.y = (f.coll and f.coll.sample and f.coll:sample(fo.x, fo.z)) or fo.y end
    fo.speedS = moved / max(1e-3, dt)
    if fo.body then pcall(F.animate, fo, dt, moved) end
    if o.phase ~= "return" and sqrt((p.x - fo.x) ^ 2 + (p.z - fo.z) ^ 2) > M.FAR then o.phase, o.t = "return", 0 end
  end
end

function M.draw3d(f, vp, view, opts)
  local o = M.out
  if not o or o.own then return end -- harvfollow1: Follow draws its own
  local F = require("src.colosseum.follow.Follow")
  if o.phase == "fly" and o.bx then
    -- the ball: red over white (original billboards), its landing ring
    local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp3: a shaded ball and a ring that closes on the landing spot (three soft dots)
    if K9.on() then -- cpfxp3
      K9.sprite("ball", o.bx, o.by - 2, o.bz, 2.2, 0.3, 0.96, 0.96, 0.94, 1, 3); K9.sprite("ball", o.bx, o.by - 0.35, o.bz, 1.62, 0.3, 0.92, 0.17, 0.13, 1, 3)
      K9.sprite("ring", o.tx, o.ty + 0.8, o.tz, 7, 0.95 - (o.t * 1.6) % 0.8, 1, 0.88, 0.45, 1, 3); K9.sprite("glow", o.tx, o.ty + 1, o.tz, 5, 0.5, 1, 0.85, 0.4, 0.35, 3)
      return
    end
    F.billboard(vp, o.bx, o.by, o.bz, 4.2, 0.95, 0.95, 0.95, 1, false)
    F.billboard(vp, o.bx, o.by + 1.1, o.bz, 3.0, 0.9, 0.15, 0.12, 1, false)
    F.billboard(vp, o.tx, o.ty + 1, o.tz, 10, 1, 0.9, 0.4, 0.5 + 0.3 * sin(o.t * 20), true)
  elseif o.fo and o.fo.body and o.fo.x then
    pcall(F.drawFollower, f, o.fo, vp, view, opts)
  end
end

-- the POKeMON chip (bottom left, over the tool chip) + the THROW button (touch)
M.throwRect, M.chipRect = nil, nil
-- build7: while the touch controls are up, the THROW button's rect just under the touch pad's L button (its saved place /
-- size from front/TouchLayout13, the + profile); nil when touch is not the input (throw1: THROW hidden then); L hidden -> the safe rect's top-left corner
-- throw1 (user, phone: "the touch THROW button is still in the bottom right... top left, and only showing when the touch
-- screen input is active"): THROW is a TOUCH button only - drawn (and tappable) only while touch is the input in use
-- (ColoInput9.touchUi: a phone starts in touch; a pad / key press hides it, the next finger on the screen brings it back).
-- With a pad or the keyboard the POKeMON chip's legend (LB / R-CLICK) is the hint. The old bottom-right place is gone.
function M.touchOn()
  local okC, CI = pcall(require, "src.colosseum.ColoInput9")
  return okC and CI.touchUi and CI.touchUi() == true or false
end
-- the top-left corner of the safe rect (the fallback when L is hidden in the player's layout)
function M.topLeft(bw, bh)
  local okS, ox, oy, sw = pcall(function() return require("src.core.SafeArea").rect() end)
  if not (okS and sw and sw > 0) then ox, oy = 0, 0 end
  local pad = math.max(10, math.floor(bh * 0.25))
  return { ox + pad, oy + pad, bw, bh }
end
function M.underL(bw, bh)
  if not M.touchOn() then return nil end -- throw1 (same test as before, one place)
  local ok, c, st = pcall(function() -- throw1: + the stick (st)
    local TL = require("src.colosseum.front.TouchLayout13")
    local okS, ox, oy, sw, sh = pcall(function() return require("src.core.SafeArea").rect() end)
    if not (okS and sw and sw > 0) then ox, oy = 0, 0; sw, sh = love.graphics.getDimensions() end
    local lay = TL.layout((TL.profile(TL.doc(), "plus")), ox, oy, sw, sh)
    return lay and lay.l, lay and lay.stick
  end)
  if not (ok and c and not c.hidden) then return M.topLeft(bw, bh) end -- throw1: L hidden / no layout: still top left, never the old bottom-right place
  local w = math.max(bw * 0.8, math.min(bw, c.w * 1.1))
  local h = math.min(bh, w * 0.56)
  local r = { c.cx - w / 2, c.cy + c.h * 0.6 + 6, w, h } -- (below L's touch slop, Touch13.SLOP 1.2, so a tap never presses L)
  -- throw1: portrait (L sits low, over the stick) / a moved stick: when "under L" would cover the stick's touch zone, just above L
  if st and not st.hidden then
    local zw, zh = st.w * 1.2, st.h * 1.2
    local z = { st.cx - zw / 2, st.cy - zh / 2, zw, zh }
    if r[1] < z[1] + z[3] and z[1] < r[1] + r[3] and r[2] < z[2] + z[4] and z[2] < r[2] + r[4] then
      r[2] = c.cy - c.h * 0.6 - 6 - h
    end
  end
  return r
end
function M.draw(f, L, sc)
  local g = love.graphics
  local O = OP()
  local mem = M.member(f)
  g.push("all")
  local sc0 = sc -- hud3: the THROW button keeps the HUD scale; the chip is compact in a portrait touch view
  M.hudSc = sc0 -- hud3: OutpostHudPos measures THROW at this scale
  do local okS, s2 = pcall(require("src.colosseum.plus.outpost.OutpostHudPos").chipScale, L, sc); if okS and s2 then sc = s2 end end -- hud3
  local ft = O.uiFont(13 * sc)
  g.setFont(ft)
  local x, y, w, h = L.view.x + 12 * sc, L.view.y + L.view.h - 190 * sc, 200 * sc, 34 * sc
  do local okH, t = pcall(require("src.colosseum.plus.outpost.OutpostHudPos").chips, L, sc, w, h); if okH and t then x, y = t[1], t[2] end end -- build10: clear of the touch stick
  M.chipRect = { x, y, w, h }
  require("src.colosseum.plus.outpost.OutpostSkin").card(f, x, y, w, h) -- build3: the game's panel
  g.setColor(0.95, 0.25, 0.2); g.circle("fill", x + 17 * sc, y + 17 * sc, 10 * sc)
  g.setColor(0.95, 0.95, 0.95); g.arc("fill", x + 17 * sc, y + 17 * sc, 10 * sc, 0, math.pi)
  g.setColor(0.1, 0.1, 0.1); g.circle("line", x + 17 * sc, y + 17 * sc, 10 * sc)
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  local key = dev == "pad" and "LB" or (dev == "touch" and "" or "R-CLICK")
  local label = mem and (tostring(mem.name or "?"):upper()) or "-"
  if M.out then label = label .. (M.out.phase == "work" and "  WORKING" or "  OUT") end
  g.setColor(1, 0.9, 0.7); g.print(label, x + 34 * sc, y + 3 * sc)
  g.setColor(0.65, 0.6, 0.55); g.print((M.out and "RECALL " or "THROW ") .. key, x + 34 * sc, y + 18 * sc)
  -- THROW (touch / legend)
  sc = sc0 -- hud3
  local bw, bh = 96 * sc, 54 * sc
  M.throwRect = nil -- throw1: no THROW (and no tap target) unless touch is the input
  local lr = M.touchOn() and (M.underL(bw, bh) or M.topLeft(bw, bh)) -- build7 (user): THROW sits just under the L touch button -- throw1: touch only, never bottom right
  if lr then
    local bx, by
    bx, by, bw, bh = lr[1], lr[2], lr[3], lr[4]
    M.throwRect = { bx, by, bw, bh }
    require("src.colosseum.plus.outpost.OutpostSkin").button(f, bx, by, bw, bh, M.out and "RECALL" or "THROW", sc * 1.1, false) -- build3: the game's button
  end
  g.pop()
end

return M
