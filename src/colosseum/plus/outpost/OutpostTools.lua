-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS round 2 (BUILD r2, COLOSSEUM_PLUS.md 43.14): TOOLS AS REAL ITEMS (user 2026-12-22: "allow users to make axes,
-- pickaxes, etc for resource collection that work with a left mouse click, or the a or rb button and make resource objects
-- shrink as they're depleted" + "different versions like stone, iron, steel, diamond, emerald etc that grant more resources
-- and gather quicker").
--
-- EQUIP: AUTO - the best working tool of the targeted node's kind (axe / pickaxe / shovel / sickle) is taken in hand;
--   a manual pick (the BAG tab: A on a tool; keyboard T, pad RIGHT STICK CLICK, touch: tap the tool chip) sets the kind
--   shown when no node is in front. No tool: the hand (round 1's gather, no bonus; ore and veins refuse).
-- SWING: LEFT MOUSE CLICK on the field (the mouse arrives as touch id "mouse"), pad RB (always), pad A / keyboard ENTER
--   (A keeps its old meaning first: a person in front, an obstacle, an item box take A before a node does), the touch USE
--   button (shown while a node is in front). One press = one swing (RB / the mouse held keep swinging): the body's
--   procedural swing (outpost/OutpostRig, every look), the HIT at 60 % of the swing (the tier's cycle: stone 0.75 s ...
--   starmetal 0.36 s), hit-stop 0.06 s and a small camera shake, chips / dust / sparks by node, the disc's break / gust
--   sounds by reference, the yield popup; a tier's swing counts 1 / swings hits, adds its bonus units and rolls its rare
--   drop (OutpostState.hit, the shared harvest path); each swing wears the tool; at 0 it is BROKEN ("REPAIR at a
--   workbench": the CRAFT tab's REPAIR rows, half the head's materials).
-- The first tool in hand shows a one-time hint (uxHint: LEFT CLICK / RB / A / USE).

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.stats = { swings = 0, hits = 0, broke = 0, repairs = 0, air = 0, mouse = 0, pad = 0, touch = 0, keyA = 0 }
M.sw = nil          -- the swing in progress { t, dur, node, tool, tier, hitDone, stop }
M.held = nil        -- the tool shown in hand { id, t }
M.shake = 0
M.models = {}
local floor, max, min, abs, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sin, math.cos, math.rad, math.deg, math.atan2

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function Rig() return require("src.colosseum.plus.outpost.OutpostRig") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

M.HAND = { swings = 1, cycle = 0.85, bonus = 0, rare = 0, mines = 0, ix = 0 }

-- the tool for a node (auto) or the manual pick -> tool def, tier row, swings left
function M.toolFor(o, node)
  if node then return S.bestTool(o, node.kind) end
  if o.equip then
    local td = D.TOOL[o.equip]
    if td then local left = o.tools[o.equip]; if left and (left == true or left > 0) then return td, D.TOOL_TIERS[td.tier], left end end
  end
  return nil
end

function M.nodeTarget()
  local t = OP().target
  return t and t.node or nil
end

-- cycle the manual pick through the kinds you own a working tool of
function M.cycle(f)
  local o = OP().state()
  local owned = {}
  for _, kind in ipairs(D.TOOL_KIND_ORDER) do
    local best, bt
    for id, left in pairs(o.tools) do local td = D.TOOL[id]; if td and td.kind == kind and (left == true or left > 0) and (not bt or td.tier > bt) then best, bt = id, td.tier end end
    if best then owned[#owned + 1] = best end
  end
  if #owned == 0 then OP().session():toast("No tools yet - craft one at a WORKBENCH.", 3); return end
  local ix = 0
  for i, id in ipairs(owned) do if id == o.equip then ix = i end end
  o.equip = owned[ix % #owned + 1]
  M.held = { id = o.equip, t = 2.5 }
  sound(f, 0x44)
  M.firstHint(f)
end

function M.firstHint(f)
  local o = OP().state()
  if o.hintTool then return end
  o.hintTool = true
  OP().store().dirty = true
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  local how = dev == "pad" and "RB (or A) swings" or (dev == "touch" and "the USE button swings" or "LEFT CLICK or ENTER swings")
  OP().session():toast("TOOL IN HAND: " .. how .. " at a tree, rock, scrub or clay. The right tool is picked for you.", 6)
end

-- a swing request (input) -> true when taken
function M.request(f, why)
  local st = OP().st
  if not (st and st.mode ~= "ride") then return false end
  if M.sw then M.sw.again = true; return true end
  local o = OP().state()
  local node = M.nodeTarget()
  local td, tier, left = M.toolFor(o, node)
  if left ~= nil and left ~= true and left <= 0 then td, tier = nil, nil end
  if not node and not td then return false end
  if node and not td then
    local def = D.NODES[node.kind]
    if def.needsTool then
      sound(f, 0x47)
      local need = D.TOOL_TIERS[math.max(1, def.mines or 1)] or D.TOOL_TIERS[1]
      OP().session():toast(("This %s needs a %s %s or better."):format(def.title, need.name, (D.TOOL_KINDS[def.needsTool] or {}).name or "PICKAXE"), 3)
      return true
    end
  end
  tier = tier or M.HAND
  local dur = (tier.cycle or 0.8)
  M.sw = { t = 0, dur = dur, node = node, tool = td, tier = tier, why = why }
  if td then
    M.held = { id = td.id, t = 2.5 }
    if not o.hintTool then M.firstHint(f) end
  end
  M.stats.swings = M.stats.swings + 1
  M.stats[why] = (M.stats[why] or 0) + 1
  if not node then M.stats.air = M.stats.air + 1 end
  if node then local p = f.player; p.facing = deg(atan2(node.x - p.x, node.z - p.z)) end
  f.autoMove = M.lock or { 0, 0, 0, false }
  M.lock = f.autoMove
  return true
end

M.CHIPS = { tree = { 0.78, 0.58, 0.36 }, scrub = { 0.72, 0.68, 0.4 }, clay = { 0.62, 0.36, 0.28 }, sand = { 0.9, 0.8, 0.58 },
  boulders = { 0.66, 0.62, 0.56 }, ore = { 1, 0.75, 0.35 }, diamond_vein = { 0.8, 0.95, 1 }, emerald_vein = { 0.45, 1, 0.6 }, star_vein = { 0.85, 0.7, 1 } }
M.SPARK = { ore = true, diamond_vein = true, emerald_vein = true, star_vein = true }

function M.hit(f, sw)
  local O = OP()
  local node = sw.node
  if not node or node.spent then return end
  local o = O.state()
  local tier = sw.tool and sw.tier or nil
  local opts = { tool = tier, quiet = true }
  O.pendingOpts = opts
  local ok = O.gather(f, node, opts)
  O.pendingOpts = nil
  M.stats.hits = M.stats.hits + 1
  if sw.tool then
    local left = S.wear(o, sw.tool.id)
    if left == 0 then
      M.stats.broke = M.stats.broke + 1
      sound(f, 0x47)
      O.session():toast(sw.tool.name .. " BROKE! REPAIR it at a WORKBENCH (CRAFT tab).", 4)
    end
  end
  -- feel: hit-stop, a shake, sparks on ore
  sw.stop = 0.06
  M.shake = 0.18
  if M.SPARK[node.kind] then O.burst(node.x, node.y + 8, node.z, { 1, 0.9, 0.5 }, 6, 55, true) end
  return ok
end

-- the bench CRAFT action (a few hammer strokes) when something is made at a workbench
function M.craftPose(f) M.craft = { t = 0, dur = 1.3 } end

function M.tick(f, dt)
  local sw = M.sw
  local body, worn = Rig().bodyOf(f)
  local sk = Rig().skeletonOf(body)
  if M.craft and not sw then
    M.craft.t = M.craft.t + dt / M.craft.dur
    if M.craft.t >= 1 then M.craft = nil; if sk then sk.outpost2 = nil end
    elseif sk then sk.outpost2 = { act = "craft", t = M.craft.t, name = body.m and body.m.rec and body.m.rec.name } end
  end
  if sw then
    if sw.stop and sw.stop > 0 then sw.stop = sw.stop - dt
    else
      sw.t = sw.t + dt / sw.dur
      if not sw.hitDone and sw.t >= 0.6 then sw.hitDone = true; M.hit(f, sw) end
      if sw.t >= 1 then
        local again = sw.again or (M.holding and M.holding())
        M.sw = nil
        if f.autoMove == M.lock then f.autoMove = nil end
        if sk then sk.outpost2 = nil end
        if again and M.nodeTarget() then M.request(f, sw.why) end
      end
    end
    if M.sw and sk then sk.outpost2 = { act = "swing", t = M.sw.t, name = body.m and body.m.rec and body.m.rec.name } end
  end
  if M.held then M.held.t = M.held.t - dt; if M.held.t <= 0 and not M.sw then M.held = nil end end
  -- auto-equip shown near a node
  local node = M.nodeTarget()
  if node and not M.sw then
    local td = S.bestTool(OP().state(), node.kind)
    if td then M.held = { id = td.id, t = 0.5 } end
  end
  if M.shake > 0 then
    M.shake = M.shake - dt
    local c = f.camTarget
    if c then local k = max(0, M.shake) * 6; c[1] = c[1] + sin(M.shake * 90) * k * 0.3; c[2] = c[2] + cos(M.shake * 70) * k * 0.2 end
  end
end

-- the held tool in the 3D pass (Outpost.draw3d)
function M.draw3d(f, vp, view, opts)
  local h = M.held
  if not h then return end
  local td = D.TOOL[h.id]
  if not td then return end
  local body = Rig().bodyOf(f)
  local sk = Rig().skeletonOf(body)
  if not (body and sk) or f.playerHidden then return end
  local mp = Rig().mapOf(sk, body.m and body.m.rec and body.m.rec.name)
  local W = Rig().toolMatrix(body, sk, mp)
  if not W then return end
  local m = M.models[h.id]
  if m == nil then
    local okP, mm = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, td.model, 1, OP().session().watcher.content)
    m = (okP and mm and mm.mesh) and mm or false
    M.models[h.id] = m
  end
  if not m then return end
  local A = require("src.colosseum.field.FieldActor")
  local a = M.actor
  if not a or a.m ~= m then a = A.new(m, nil, 0, 0, 0, 0); a.radius = 0; M.actor = a end
  a.x, a.y, a.z = W[4], W[8], W[12]
  a.world = function() return W end
  pcall(a.draw, a, vp, view, opts)
end

-- the tool chip (bottom left) + the USE button (touch) - Outpost.draw
M.useRect = nil
M.SHOW_USE = false -- build7: the USE button is off (true brings it back)
function M.draw(f, L, sc)
  local g = love.graphics
  local O = OP()
  local o = O.state()
  local node = M.nodeTarget()
  local td, tier, left = M.toolFor(o, node)
  if not td and o.equip and D.TOOL[o.equip] then td = D.TOOL[o.equip]; tier = D.TOOL_TIERS[td.tier]; left = o.tools[o.equip] end
  g.push("all")
  local sc0 = sc -- hud3: the USE button keeps the HUD scale; the chip is compact in a portrait touch view
  do local okS, s2 = pcall(require("src.colosseum.plus.outpost.OutpostHudPos").chipScale, L, sc); if okS and s2 then sc = s2 end end -- hud3
  local ft = O.uiFont(13 * sc)
  g.setFont(ft)
  local x, y, w, h = L.view.x + 12 * sc, L.view.y + L.view.h - 150 * sc, 200 * sc, 34 * sc
  do local okH, _, u = pcall(require("src.colosseum.plus.outpost.OutpostHudPos").chips, L, sc, w, h); if okH and u then x, y = u[1], u[2] end end -- build10: clear of the touch stick
  M.chipRect = { x, y, w, h }
  require("src.colosseum.plus.outpost.OutpostSkin").card(f, x, y, w, h) -- build3: the game's panel
  if td then
    local r, gg, b = D.rgb(tier.head)
    g.setColor(r or 1, gg or 1, b or 1, 1); g.rectangle("fill", x + 6 * sc, y + 6 * sc, 22 * sc, 22 * sc, 4, 4)
    g.setColor(1, 0.9, 0.7); g.print(td.name, x + 34 * sc, y + 3 * sc)
    local frac = (left == true) and 1 or max(0, (left or 0) / td.dur)
    g.setColor(0.25, 0.25, 0.25); g.rectangle("fill", x + 34 * sc, y + 22 * sc, w - 44 * sc, 5 * sc)
    if frac <= 0 then g.setColor(1, 0.35, 0.3) else g.setColor(0.5 + 0.5 * (1 - frac), 0.9 * frac + 0.1, 0.3) end
    g.rectangle("fill", x + 34 * sc, y + 22 * sc, (w - 44 * sc) * frac, 5 * sc)
    if frac <= 0 then g.setColor(1, 0.5, 0.4); g.print("BROKEN", x + w - 70 * sc, y + 3 * sc) end
  else
    g.setColor(0.7, 0.66, 0.6); g.print("BARE HANDS", x + 10 * sc, y + 9 * sc)
  end
  -- USE (touch / a legend) while a node is in front
  M.useRect = nil
  sc = sc0 -- hud3
  if node and M.SHOW_USE then -- build7 (user): no USE pop-up near mineables (A / RB / a click still work the node)
    local bw, bh = 96 * sc, 54 * sc
    local bx, by = L.view.x + L.view.w - bw - 16 * sc, L.view.y + L.view.h - bh - 190 * sc
    M.useRect = { bx, by, bw, bh }
    require("src.colosseum.plus.outpost.OutpostSkin").button(f, bx, by, bw, bh, "USE", sc * 1.1, true) -- build3: the game's button
  end
  g.pop()
end

return M
