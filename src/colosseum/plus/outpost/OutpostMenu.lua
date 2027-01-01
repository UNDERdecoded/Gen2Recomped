-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43.7): the OUTPOST MENU - tabs BAG / CRAFT / BUILD / BASE, the MACHINE
-- panel (queue a recipe, collect, assign a worker, work by hand) and the WORKER panel (the party with each one's work rate).
-- Opened with U (keyboard), X (pad), the OUTPOST chip (touch) on a buildable road on foot, or by A at a workbench / machine /
-- chest / PC / the claim marker. Wes is held still while it is open (f.autoMove).
-- KEYBOARD: up / down (W / S) pick, left / right (A / D, Q / E, TAB) tabs, ENTER / SPACE / Z = do, ESC / BACKSPACE / U = back.
-- PAD: d-pad, shoulders = tabs, A = do, B / X = back.  TOUCH: tap a tab, tap a row (again = do), the BACK / CLOSE button.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local W = require("src.colosseum.plus.outpost.OutpostWork")

local M = {}
M.TABS = { "BAG", "CRAFT", "BUILD", "BASE", "UNLOCK", "MISSIONS", "HUB" } -- build2: + the blueprint / unlock grid, the missions -- build5: + HUB (shared blueprints online)
M.m = nil
M.stats = { opens = 0, crafts = 0, assigns = 0, queued = 0, collected = 0 }
local floor, max, min = math.floor, math.max, math.min

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.isOpen() return M.m ~= nil end

function M.open(f, opts)
  opts = opts or {}
  local tab = 1
  for i, t in ipairs(M.TABS) do if t == opts.tab then tab = i end end
  M.m = { tab = tab, sel = 1, scroll = 0, bench = opts.bench, pc = opts.pc, panel = nil, f = f, t0 = love.timer.getTime() } -- build3: t0 (the windows' grow-in)
  if opts.panel then M.m.panel = { kind = opts.panel, n = opts.n, sel = 1, scroll = 0 }; M.m.direct = true end
  M.lock = { 0, 0, 0, false }
  f.autoMove = M.lock
  M.m.cam = { f.camYaw, f.camPitch, f.camDist } -- cpopux1: the field camera stays put while the menu is open (M.tick)
  M.trig = { held = true } -- cpopux1: a trigger already down when the menu opens waits for its release
  M.stats.opens = M.stats.opens + 1
  for _, g in pairs(M.grids or {}) do g.dirty = true end -- obuild2: the kept card lists (OutpostCards.LIST_TTL2) start fresh
  sound(f, 0x3CA)
end

function M.close()
  local m = M.m
  M.m = nil
  if m and m.f and m.f.autoMove == M.lock then m.f.autoMove = nil end
end

-- is Wes at a workbench (within 40 u of a placed one)?
function M.atBench(f)
  local p = f.player
  for _, rec in pairs(OP().pieces) do
    if rec.bd.id == "workbench" and rec.x and (rec.x - p.x) ^ 2 + (rec.z - p.z) ^ 2 < 46 * 46 then return true end
  end
  return false
end

local function needText(need, o)
  local parts = {}
  local keys = {}
  for k in pairs(need or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local have = S.count(o, k)
    parts[#parts + 1] = ("%d %s%s"):format(need[k], OP().matName(k), have < need[k] and ("(" .. have .. ")") or "")
  end
  return table.concat(parts, ", ")
end
M.needText = needText

local function base()
  local o = OP().state()
  return o and OP().st and S.base(o, OP().roomName(OP().st)), o
end

local function partyOf(f)
  local shop = f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end

local function typesOf(f, sp)
  local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
  return TP.speciesTypes(f, sp)
end
local function typeNames(types)
  local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
  local out = {}
  for _, t in ipairs(types or {}) do if t and not (out[1] == TP.typeName(t)) then out[#out + 1] = TP.typeName(t) end end
  return table.concat(out, "/")
end

-- ---- the rows of the current view: { text, right, on (enabled), act = fn(f), desc } --------------------------------------
function M.rows(f)
  local m = M.m
  local o = OP().state()
  local rows = {}
  local b = base()
  if m.panel and m.panel.kind == "statue" then local okS, rS = pcall(function() return require("src.colosseum.plus.statue.StatueDecor").panelRows(f, m, o) end); if okS and rS then return rS end; m.panel = nil end -- cpstat2: a statue pedestal's POKeMON choice (plus/statue/StatueDecor)
  if m.panel and m.panel.kind == "machine" then
    local rec = OP().pieces[m.panel.n]
    local mm = b and b.machines[m.panel.n]
    if not (rec and mm) then m.panel = nil; return M.rows(f) end
    local mc = D.MACHINES[rec.bd.machine]
    m.title = rec.bd.name
    if mc.generator then
      local pw = W.power(b)
      rows[#rows + 1] = { text = ("POWER: supply %d / demand %d"):format(pw.supply, pw.demand), right = (pw.supply >= pw.demand and pw.demand > 0) and "ALL ON" or (pw.supply == 0 and "NO POWER" or "SHORT"), on = false,
        desc = ("Each powered piece within %d u draws power: LANTERN 2, PC 3, COOLER 3, SIGN 1, RADIO 1."):format(D.POWER.RANGE) }
    else
      for _, rid in ipairs(mc.recipes) do
        local r = D.RECIPE[rid]
        rows[#rows + 1] = { text = "ADD: " .. OP().matName(r.out[1]) .. " x" .. (r.out[2] or 1), right = needText(r.need, o) .. ((r.fuel or 0) > 0 and " + fuel" or ""),
          on = #mm.q < 9, desc = ("Queue it (%d s at rate 1). Inputs are taken from your bag when it starts.%s"):format(r.secs or 10, (r.fuel or 0) > 0 and " Burns CHARCOAL or TIMBER." or ""),
          act = function() mm.q[#mm.q + 1] = rid; M.stats.queued = M.stats.queued + 1; OP().store().dirty = true; sound(f, 0x44) end }
      end
      if not mc.grows then
        local qn = {}
        for _, id in ipairs(mm.q) do qn[#qn + 1] = OP().matName(D.RECIPE[id].out[1]) end
        rows[#rows + 1] = { text = "QUEUE: " .. (#qn > 0 and table.concat(qn, ", ") or "(empty)"), right = mm.cur and (floor(W.progress(mm) * 100) .. "%") or tostring(mm.status or ""), on = #mm.q > 0,
          desc = "A clears the queue (the recipe in progress finishes).", act = function() mm.q = {}; OP().store().dirty = true end }
      end
      local outs = {}
      for k, n in pairs(mm.out or {}) do if n > 0 then outs[#outs + 1] = ("%d %s"):format(n, OP().matName(k)) end end
      rows[#rows + 1] = { text = "COLLECT", right = #outs > 0 and table.concat(outs, ", ") or "nothing yet", on = #outs > 0,
        act = function() local got = W.collect(o, mm); M.stats.collected = M.stats.collected + 1; OP().store().dirty = true; sound(f, 0x3CA)
          for k, n in pairs(got) do pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(o, "collect", k, n) end) end
          local parts = {}; for k, n in pairs(got) do parts[#parts + 1] = ("+%d %s"):format(n, OP().matName(k)) end
          OP().float(rec.x, rec.y + rec.bd.h + 10, rec.z, table.concat(parts, "  "), { 0.6, 1, 0.9 }) end }
    end
    local wk = mm.worker
    local rate, why = W.rate(rec.bd.machine, wk, mm.hand)
    rows[#rows + 1] = { text = "WORKER: " .. (wk and (tostring(wk.name):upper() .. " Lv" .. tostring(wk.level)) or "none"), right = wk and ("rate %.2f%s"):format(rate * (mm.boost or 1), (wk.shift or 0) >= D.WORK.tire and " TIRED" or "") or "",
      on = true, desc = ("%s runs on %s (helpers: %s). A chooses a party POKeMON."):format(mc.title, table.concat(mc.power, "/"), #mc.alt > 0 and table.concat(mc.alt, "/") or "none"),
      act = function() m.panel = { kind = "assign", n = m.panel.n, sel = 1, scroll = 0, back = m.panel } end }
    if not mc.generator and not mc.grows then
      rows[#rows + 1] = { text = "WORK BY HAND: " .. (mm.hand and "ON" or "OFF"), right = ("rate %.2f while you stay near"):format(D.WORK.hand), on = true,
        act = function() mm.hand = not mm.hand end }
    end
    return rows
  end
  if m.panel and m.panel.kind == "assign" then
    local rec = OP().pieces[m.panel.n]
    local mm = b and b.machines[m.panel.n]
    if not (rec and mm) then m.panel = nil; return M.rows(f) end
    m.title = "WORKER FOR THE " .. rec.bd.name
    for _, mem in ipairs(partyOf(f)) do
      if not mem.egg then
        local types = typesOf(f, mem.species)
        local wk = W.workerOf(mem, types)
        local rate, why = W.rate(rec.bd.machine, wk, false)
        rows[#rows + 1] = { text = ("%s Lv%d"):format(tostring(mem.name or "?"):upper(), mem.level or 0), right = ("%s  %s"):format(typeNames(types), rate > 0 and ("rate %.2f"):format(rate) or "can't"), on = rate > 0,
          act = function() mm.worker = wk; mm.real = os.time(); M.stats.assigns = M.stats.assigns + 1; OP().store().dirty = true; sound(f, 0x3CA)
            OP().float(rec.x, rec.y + rec.bd.h + 16, rec.z, tostring(wk.name):upper() .. " GETS TO WORK!", { 0.6, 1, 0.6 }); m.panel = m.panel.back end }
      end
    end
    rows[#rows + 1] = { text = "NONE (send the worker back)", right = "", on = mm.worker ~= nil, act = function() mm.worker = nil; OP().store().dirty = true; m.panel = m.panel.back end }
    return rows
  end
  local tab = M.TABS[m.tab]
  m.title = "OUTPOST - " .. tab
  if tab == "BAG" then
    do -- build2: the POKeMON THROW sends (pad: pick it here; keyboard G, touch: tap the chip)
      local Th = require("src.colosseum.plus.outpost.OutpostThrow")
      local mem = Th.member(f)
      rows[#rows + 1] = { text = "POKeMON TO THROW: " .. (mem and tostring(mem.name):upper() or "-"), right = "A: next", on = mem ~= nil,
        desc = "LB / RIGHT CLICK / THROW sends it; near a node its type can work, it harvests.", act = function() Th.cycle(f) end }
    end
    do local lv = S.levelOf(o.xp or 0); rows[#rows + 1] = { text = ("BUILDER LEVEL %d"):format(lv), right = ("%d / %d XP"):format(o.xp or 0, S.xpFor(lv + 1)), on = false,
      desc = "XP for gathering, crafting, building your outposts bigger, wild wins, catches, snags and missions. Levels unlock recipes." } end
    for _, mt in ipairs(D.MATS) do
      local n = o.bag[mt.id] or 0
      if n > 0 then rows[#rows + 1] = { text = mt.name, right = "x" .. n, on = false, desc = mt.desc, mat = mt.id, count = n } end
    end
    for _, t in ipairs(D.TOOLS) do
      local left = o.tools[t.id]
      if left ~= nil then
        local tl = (left == true) and t.dur or left
        rows[#rows + 1] = { tool = t.id, text = t.name .. (o.equip == t.id and "  (IN HAND)" or ""), right = tl > 0 and ("%d / %d"):format(tl, t.dur) or "BROKEN", on = tl > 0,
          desc = "A: take it in hand (the right tool for a node is also picked for you). Works " .. table.concat(t.for_, " / ") .. ".",
          act = function() o.equip = t.id; OP().store().dirty = true; sound(f, 0x44); require("src.colosseum.plus.outpost.OutpostTools").held = { id = t.id, t = 2.5 } end }
      end
    end
    for _, bd in ipairs(D.BUILDS) do local n = o.kits[bd.id] or 0; if n > 0 then rows[#rows + 1] = { text = bd.name, right = "KIT x" .. n, on = false, desc = "Place it from the BUILD tab.", kit = bd.id, count = n } end end
    if #rows == 0 then rows[1] = { text = "(empty - gather at marked trees, ore rocks, boulders, scrub)", on = false } end
  elseif tab == "CRAFT" then
    local bench = m.bench or M.atBench(f)
    for _, r in ipairs(D.RECIPES) do
      if r.at == "hand" or r.at == "bench" then
        local ok, why = S.canCraft(o, r, { bench = bench })
        local where = r.at == "bench" and (bench and "" or "  [WORKBENCH]") or ""
        local locked = not S.unlocked(o, r)
        rows[#rows + 1] = { text = OP().matName(r.out[1]) .. ((r.out[2] or 1) > 1 and (" x" .. r.out[2]) or "") .. where, right = locked and ("LOCKED - BUILDER LV %d"):format(S.recipeLevel(r)) or (why == "have" and "OWNED" or needText(r.need, o)), on = ok,
          locked = locked, recipe = r,
          desc = locked and ("Unlocks at BUILDER LEVEL %d (or early with a BLUEPRINT TOKEN in the UNLOCK tab)."):format(S.recipeLevel(r)) or ((r.at == "bench" and not bench) and "Made at a WORKBENCH (craft one by hand, place it, and use it)." or nil),
          act = function()
            local ok2 = S.craft(o, r, { bench = bench })
            if ok2 then
              M.stats.crafts = M.stats.crafts + 1; OP().stats.crafts = OP().stats.crafts + 1; OP().store().dirty = true; sound(f, 0x3CA)
              pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(o, "craft", r.id, 1) end)
              pcall(function() require("src.colosseum.plus.outpost.OutpostTools").craftPose(f) end)
              local p = f.player; OP().float(p.x, p.y + 24, p.z, "MADE: " .. OP().matName(r.out[1]), { 0.6, 1, 0.9 })
              pcall(function() local ref, scl = M.previewRef(r); local mm = M.MAT_MODEL[r.out[1]]; if not ref and mm then ref, scl = mm[1], mm[2] end
                require("src.colosseum.plus.outpost.OutpostMade1").push("made", OP().matName(r.out[1]), r.need, { ref = ref, scale = scl, mat = r.out[1], n = r.out[2] or 1, sound = false }) end) -- cpopux1: the MADE! toast (name, model, what it took)
            else sound(f, 0x47) end
          end }
      end
    end
    -- build2: REPAIR rows for worn / broken tools (at a bench)
    for _, t in ipairs(D.TOOLS) do
      local left = o.tools[t.id]
      if type(left) == "number" and left < t.dur then
        local need = D.repairCost(t.id)
        rows[#rows + 1] = { text = "REPAIR " .. t.name, right = needText(need, o) .. ("  (%d / %d)"):format(left, t.dur), on = bench and S.has(o, need),
          desc = "Restores it to full at a WORKBENCH: half its head's materials.", act = function()
            local okR = S.repair(o, t.id); if okR then sound(f, 0x3CA); OP().store().dirty = true; pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").push("repaired", t.name, need, { ref = t.model, scale = 2.2, sound = false }) end); --[[ cpopux1 ]] require("src.colosseum.plus.outpost.OutpostTools").stats.repairs = require("src.colosseum.plus.outpost.OutpostTools").stats.repairs + 1 else sound(f, 0x47) end end }
      end
    end
  elseif tab == "UNLOCK" then
    rows = M.unlockRows(f, o)
  elseif tab == "MISSIONS" then
    rows = M.missionRows(f, o)
  elseif tab == "BUILD" then
    local hasBase = b ~= nil
    if not hasBase then
      local n = o.kits.claim or 0
      rows[#rows + 1] = { kit = "claim", text = "CLAIM MARKER", right = n > 0 and ("KIT x" .. n) or "craft one (CRAFT tab)", on = n > 0,
        desc = ("Plant it to claim a %d x %d u plot anywhere on this road's open land, a short way off the road and clear of settlements, hideouts, camps, doors, people, water and steep ground. Widen it later (BIG CLAIM)."):format(D.RULES.plot * 2, D.RULES.plot * 2), -- build8: claim anywhere
        act = function() M.close(); require("src.colosseum.plus.outpost.OutpostPlace").start(f, "claim") end }
    else
      for _, bd in ipairs(D.BUILDS) do
        local n = o.kits[bd.id] or 0
        if n > 0 and bd.id ~= "claim" then
          rows[#rows + 1] = { kit = bd.id, count = n, text = bd.name, right = "KIT x" .. n .. (D.POWER.use[bd.id] and ("  uses %d power"):format(D.POWER.use[bd.id]) or ""), on = true,
            act = function() M.close(); require("src.colosseum.plus.outpost.OutpostPlace").start(f, bd.id) end }
        end
      end
      rows[#rows + 1] = { pick = true, text = "PICK UP A PIECE", right = "kit back to the bag", on = #b.pieces > 0,
        act = function() M.close(); require("src.colosseum.plus.outpost.OutpostPlace").start(f, nil, "pick") end }
      if #rows == 1 then table.insert(rows, 1, { text = "(no kits - craft them at a WORKBENCH)", on = false }) end
      do local okB, rowB = pcall(function() return require("src.colosseum.plus.outpost.ClaimBig8").menuRow(f, o, b, M.close) end); if okB and rowB then rows[#rows + 1] = rowB end end -- build8: the BIG CLAIM upgrade (outpost/ClaimBig8)
      -- build3: THE EDITOR (free building: the modular kit, gizmos, levels, undo) - first in the BUILD tab
      table.insert(rows, 1, { editor = true, text = "OPEN THE EDITOR", right = "free building inside your plot", on = true,
        desc = "Walls, floors, stairs, roofs, details - placed anywhere in the plot, snapped or free, on several floors and a basement. Costs materials from your bag.",
        act = function() M.close(); local okE, why = require("src.colosseum.plus.outpost.OutpostEditor").open(f); if not okE then OP().session():toast(why == "far" and "Walk into your plot to open the editor." or "Plant a CLAIM MARKER first.", 3) end end })
    end
  elseif tab == "BASE" then
    if not b then rows[1] = { text = "(no outpost on this road - plant a CLAIM MARKER)", on = false }
    else
      local pw = W.power(b)
      rows[#rows + 1] = { text = ("POWER  supply %d  /  demand %d"):format(pw.supply, pw.demand), right = pw.supply == 0 and "NO POWER" or (pw.used >= pw.demand and "ALL ON" or "SHORT"), on = false, power = pw,
        desc = "A SPARK DYNAMO run by an ELECTRIC POKeMON supplies power to lanterns, the PC, the radio, the cooler and signs in range." }
      for _, p in ipairs(b.pieces) do
        local bd = D.BUILD[p.b]
        local mm = b.machines[p.n]
        if bd and mm then
          local st = mm.status or "idle"
          local what = bd.machine == "dynamo" and (("supply %d"):format(pw.gens[p.n] or 0)) or (mm.cur and (OP().matName(D.RECIPE[mm.cur].out[1]) .. " " .. floor(W.progress(mm) * 100) .. "%") or st)
          rows[#rows + 1] = { text = bd.name .. (mm.worker and ("  - " .. tostring(mm.worker.name):upper()) or ""), right = what, on = true,
            baseBd = bd, machine = mm, frac = (not (bd.machine == "dynamo")) and mm.cur and W.progress(mm) or nil, -- build12: the BASE tab's cards
            act = function() m.panel = { kind = "machine", n = p.n, sel = 1, scroll = 0 } end }
        elseif bd and D.POWER.use[bd.id] then
          rows[#rows + 1] = { text = bd.name, right = (pw.on[p.n] and "ON" or (pw.fed[p.n] and "OFF (short)" or "OFF (no dynamo in range)")) .. ("  %d"):format(D.POWER.use[bd.id]), on = false, powered = pw.on[p.n], baseBd = bd }
        end
      end
      rows[#rows + 1] = { text = ("PIECES %d / %d"):format(#b.pieces, D.RULES.maxPieces), right = "", on = false, piecesRow = { #b.pieces, D.RULES.maxPieces } } -- build12
      do -- build5: ONLINE (outpost/OutpostOnline): your base on other players' roads, theirs on yours
        local On = require("src.colosseum.plus.outpost.OutpostOnline")
        local on = On.enabled()
        local mine = On.mine[OP().roomName(OP().st)] or {}
        rows[#rows + 1] = { text = "ONLINE OUTPOSTS: " .. (on and "ON" or "OFF"), right = on and On.mask(On.status) or "A: turn on", on = true, online = on and "on" or "off", -- build12
          desc = "ON: this outpost is shared through " .. On.hubName() .. " and other players' outposts appear, ghosted, on this road's free lots (A at a marker: friend / hide / report).",
          act = function() On.setOn(not on) end }
        if on then rows[#rows + 1] = { text = "YOUR OUTPOST ONLINE", right = mine.sentSig and (mine.sentSig == mine.sig and "SHARED" or "UPDATING") or (mine.why and On.mask(mine.why) or "SOON"), on = false, online = "mine" } end -- build12: + online
      end
    end
  end
  return rows
end

-- ---- build2: the UNLOCK grid (blueprints by builder level) and the MISSIONS board ------------------------------------------
-- the piece / tool model a recipe makes (for the turntable)
function M.previewRef(r)
  local out = r and r.out and r.out[1]
  if not out then return nil end
  if out:sub(1, 2) == "b:" then local bd = D.BUILD[out:sub(3)]; return bd and bd.piece, bd and bd.scale end
  if out:sub(1, 2) == "t:" then local td = D.TOOL[out:sub(3)]; return td and td.model, 2.2 end
  return nil
end

function M.unlockRows(f, o)
  local rows = {}
  local lv = S.levelOf(o.xp or 0)
  rows[#rows + 1] = { text = ("BUILDER LEVEL %d   %d / %d XP"):format(lv, o.xp or 0, S.xpFor(lv + 1)), right = ("TOKENS %d"):format(o.bag.token or 0), on = false,
    desc = "Levels unlock blueprints. A BLUEPRINT TOKEN (missions) unlocks one up to 5 levels early: pick a LOCKED row and press A." }
  local list = {}
  for _, r in ipairs(D.RECIPES) do if r.at == "hand" or r.at == "bench" then list[#list + 1] = r end end
  table.sort(list, function(a, b) local la, lb = S.recipeLevel(a), S.recipeLevel(b); if la ~= lb then return la < lb end return a.ix < b.ix end)
  local curL
  for _, r in ipairs(list) do
    local L = S.recipeLevel(r)
    if L ~= curL then curL = L; rows[#rows + 1] = { text = ("- LEVEL %d -"):format(L), on = false, head = true } end
    local open = S.unlocked(o, r)
    local reach = (L - lv) <= (D.TOKEN_REACH or 5)
    rows[#rows + 1] = { text = "   " .. OP().matName(r.out[1]), right = open and "UNLOCKED" or (reach and (o.bag.token or 0) > 0 and "LOCKED - A: 1 TOKEN" or "LOCKED"), on = not open and reach and (o.bag.token or 0) > 0,
      unlockedRow = open, recipe = r, desc = (open and "Craft it at a WORKBENCH: " or "Needs: ") .. needText(r.need, o),
      act = function() local ok = S.unlockWithToken(o, r); if ok then sound(f, 0x3CA); OP().store().dirty = true else sound(f, 0x47) end end }
  end
  return rows
end

function M.missionRows(f, o)
  local P = require("src.colosseum.plus.outpost.OutpostProgress")
  local rows = {}
  local lv = S.levelOf(o.xp or 0)
  rows[#rows + 1] = { text = ("BUILDER LEVEL %d"):format(lv), right = ("%d / %d XP"):format(o.xp or 0, S.xpFor(lv + 1)), on = false }
  for _, m in ipairs(P.active(o)) do
    local n, need = P.progress(o, m)
    local rw = {}
    if (m.reward.xp or 0) > 0 then rw[#rw + 1] = m.reward.xp .. " XP" end
    if (m.reward.token or 0) > 0 then rw[#rw + 1] = m.reward.token .. " TOKEN" end
    for k, v in pairs(m.reward.mats or {}) do rw[#rw + 1] = v .. " " .. OP().matName(k) end
    rows[#rows + 1] = { text = ("[%s] %s"):format(m.kind:upper(), m.title), right = ("%d / %d"):format(n, need), on = false,
      desc = m.text .. "  Reward: " .. table.concat(rw, ", ") .. ".", mission = m, frac = n / need }
  end
  local done = 0
  for _ in pairs(P.state(o).done) do done = done + 1 end
  rows[#rows + 1] = { text = ("MISSIONS DONE: %d"):format(done), right = "dailies change each day", on = false }
  return rows
end

-- the turntable: the selected blueprint's model, turning, drawn into a small canvas (as the summary's POKeMON)
function M.turntable(f, ref, scale, x, y, w, h)
  if not ref then return end
  local g = love.graphics
  M.tt = M.tt or {}
  local okP, m = true, M.tt[ref]
  if m == nil then local okW, w = pcall(function() return require("src.colosseum.plus.assets.PieceStore3").want(f, ref, scale or 1) end); if okW and w == "pending" then return end end -- obuild3: the worker is cutting it
  if m == nil then okP, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, ref, scale or 1, OP().session().watcher.content); m = (okP and m and m.mesh) and m or false; M.tt[ref] = m end
  if not m then return end
  local cw, ch = math.floor(w), math.floor(h)
  if not M.ttCanvas or M.ttCanvas:getWidth() ~= cw or M.ttCanvas:getHeight() ~= ch then M.ttCanvas = g.newCanvas(cw, ch, { dpiscale = 1 }) end
  local MM = require("src.colosseum.render.ModelMesh")
  local info = (m.piece and m.piece.info) or m.rec or {}
  local bmin, bmax = info.bmin or { -10, 0, -10 }, info.bmax or { 10, 20, 10 }
  local cx, cy, cz = (bmin[1] + bmax[1]) / 2, (bmin[2] + bmax[2]) / 2, (bmin[3] + bmax[3]) / 2
  local r = math.max(bmax[1] - bmin[1], bmax[2] - bmin[2], bmax[3] - bmin[3]) * (scale or 1)
  local dist = r * 1.9 + 6
  local ang = love.timer.getTime() * 0.8
  local ex, ez = cx + math.sin(ang) * dist, cz + math.cos(ang) * dist
  local view = MM.lookAt(ex, cy + r * 0.45, ez, cx, cy, cz)
  local proj = MM.perspective(math.rad(40), cw / ch, 0.5, dist * 4 + 50)
  local lights = { amb = { 0.55, 0.55, 0.55 }, inf = { { 0.4, 0.7, 0.5, 0.75, 0.72, 0.65 } } }
  require("src.core.GfxStack").run(function() -- canvasleak1
    g.origin(); g.setScissor()
    g.setCanvas({ M.ttCanvas, depth = true })
    g.clear(0.12, 0.1, 0.08, 1, true, 1)
    g.setColor(1, 1, 1, 1)
    m.mesh:draw(MM.mul4(proj, view), { flipY = -1, texMatrix = true, view = view, lights = lights })
  end)
  g.setColor(1, 1, 1, 1)
  g.draw(M.ttCanvas, x, y)
  M.stats.turntable = (M.stats.turntable or 0) + 1
end

-- ---- input -------------------------------------------------------------------------------------------------------------------
local function back(f)
  local m = M.m
  if m.panel then
    if m.panel.back then m.panel = m.panel.back
    elseif m.direct then M.close() -- (opened by A at the machine: BACK leaves the menu)
    else m.panel = nil end
    return
  end
  M.close()
end

local function move(f, d)
  local m = M.m
  local rows = M.rows(f)
  local ps = m.panel or m
  ps.sel = max(1, min(#rows, (ps.sel or 1) + d))
end

local function tab(f, d)
  local m = M.m
  if m.panel then return end
  m.tab = (m.tab - 1 + d) % #M.TABS + 1
  m.sel = 1
  m.scroll = 0
  sound(f, 0x44)
end

M.tab = tab -- cpopux1

-- cpopux1 (user 2026-12-28: "use the triggers to move from bag craft build base etc and the bumpers to move between all
-- houses walls etc like it is already so we don't have to use Y"): per frame while the menu is open (Outpost.tick3) -
--   * LT / RT (the gamepad's trigger AXES, pressed past TRIG_ON, released under TRIG_OFF) = previous / next TAB; a trigger
--     held when the menu opened waits for its release; the on-screen keyboard keeps them
--   * the field camera stays where it was (the right stick / the triggers' zoom / Q E under the menu do not move it)
M.TRIG_ON, M.TRIG_OFF = 0.6, 0.3
M.stats.trigTabs = 0
function M.trigEdge(lt, rt)
  local tg = M.trig or {}
  M.trig = tg
  if tg.held then if lt < M.TRIG_OFF and rt < M.TRIG_OFF then tg.held = nil end; return 0 end
  local d = 0
  if lt >= M.TRIG_ON and not tg.l then tg.l = true; d = -1 elseif lt < M.TRIG_OFF then tg.l = nil end
  if rt >= M.TRIG_ON and not tg.r then tg.r = true; d = 1 elseif rt < M.TRIG_OFF then tg.r = nil end
  return d
end
function M.tick(f, dt)
  local m = M.m
  if not m then M.trig = nil; return end
  if m.cam and f == m.f then f.camYaw, f.camPitch, f.camDist = m.cam[1] or f.camYaw, m.cam[2] or f.camPitch, m.cam[3] or f.camDist end
  local lt, rt = 0, 0
  pcall(function()
    for _, j in ipairs(love.joystick.getJoysticks()) do
      if j:isGamepad() then lt, rt = math.max(lt, j:getGamepadAxis("triggerleft") or 0), math.max(rt, j:getGamepadAxis("triggerright") or 0) end
    end
  end)
  local d = M.trigEdge(lt, rt)
  local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]
  if d ~= 0 and not (K and K.active()) and not m.panel then
    tab(f, d); m.t0 = love.timer.getTime(); M.stats.trigTabs = M.stats.trigTabs + 1
    pcall(function() require("src.colosseum.ColoInput9").note("pad") end)
  end
end

local function act(f)
  local m = M.m
  local rows = M.rows(f)
  local ps = m.panel or m
  local r = rows[ps.sel or 1]
  if r and r.on and r.act then r.act(f) elseif r then sound(f, 0x47) end
end
M.act = act

function M.key(f, key)
  if M.cardMode() then return M.cardKey(f, key) end -- build3: the CARD GRID tabs
  if key == "up" or key == "w" then move(f, -1)
  elseif key == "down" or key == "s" then move(f, 1)
  elseif key == "left" or key == "a" or key == "q" then tab(f, -1)
  elseif key == "right" or key == "d" or key == "e" or key == "tab" then tab(f, 1)
  elseif key == "return" or key == "space" or key == "kpenter" or key == "z" then act(f)
  elseif key == "escape" or key == "backspace" or key == "u" or key == "x" then back(f) end
  return true
end

function M.pad(f, b)
  if M.cardMode() then return M.cardPad(f, b) end -- build3
  if b == "dpup" then move(f, -1)
  elseif b == "dpdown" then move(f, 1)
  elseif b == "dpleft" or b == "leftshoulder" then tab(f, -1)
  elseif b == "dpright" or b == "rightshoulder" then tab(f, 1)
  elseif b == "triggerleft" then tab(f, -1) elseif b == "triggerright" then tab(f, 1) -- cpopux1
  elseif b == "a" then act(f)
  elseif b == "b" or b == "x" or b == "start" then back(f) end
  return true
end

local function inside(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
function M.touch(f, x, y)
  if M.cardMode() then return M.cardPress(f, x, y) end -- build3
  local m = M.m
  local h = M.hits or {}
  if inside(h.close, x, y) then back(f); return true end
  for i, r in ipairs(h.tabs or {}) do if inside(r, x, y) and not m.panel then m.tab = i; m.sel = 1; m.scroll = 0; return true end end
  for _, r in ipairs(h.rows or {}) do
    if inside(r, x, y) then
      local ps = m.panel or m
      if ps.sel == r.ix then act(f) else ps.sel = r.ix end
      return true
    end
  end
  if inside(h.up, x, y) then move(f, -5); return true end
  if inside(h.down, x, y) then move(f, 5); return true end
  return true
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------------
local COL = { bg = { 0.07, 0.06, 0.05, 0.9 }, edge = { 0.85, 0.62, 0.3, 1 }, title = { 1, 0.82, 0.45 }, text = { 0.95, 0.92, 0.85 },
  dim = { 0.55, 0.52, 0.48 }, sel = { 0.85, 0.55, 0.22, 0.35 }, ok = { 0.55, 1, 0.65 }, bad = { 1, 0.5, 0.4 } }
local function rgb(g, c, a) g.setColor(c[1], c[2], c[3], (c[4] or 1) * (a or 1)) end

function M.deviceHint()
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  if dev == "pad" then return "D-PAD pick   L/R tabs   A do   B back" end
  if dev == "touch" then return "TAP a row to pick, again to do" end
  return "UP/DOWN pick   LEFT/RIGHT tabs   ENTER do   ESC back"
end

function M.draw(f, L, sc)
  local m = M.m
  if not m then return end
  if M.cardMode() then return M.drawCards(f, L, sc) end -- build3: BAG / CRAFT / BUILD / UNLOCK as card grids
  local g = love.graphics
  local rows = M.rows(f)
  local ps = m.panel or m
  local O = OP()
  local W0 = min(L.view.w - 32, 760 * sc)
  local rowH = floor(26 * sc)
  local maxRows = max(4, floor((L.view.h * 0.62) / rowH))
  local H = rowH * (min(#rows, maxRows) + 4) + 30 * sc
  local x0 = L.view.x + (L.view.w - W0) / 2
  local y0 = L.view.y + max(16, (L.view.h - H) / 2 - 20 * sc)
  g.push("all")
  local ft = O.uiFont(15 * sc)
  local fb = O.uiFont(18 * sc)
  local fs = O.uiFont(12 * sc)
  require("src.colosseum.plus.outpost.OutpostSkin").window(f, x0, y0, W0, H, love.timer.getTime() - (m.t0 or 0)) -- build3: the game's window
  M.hits = { rows = {}, tabs = {} }
  -- tabs / title
  local ty = y0 + 8 * sc
  if m.panel then
    g.setFont(fb); rgb(g, COL.title); g.print(m.title or "", x0 + 14 * sc, ty)
  else
    local tw = (W0 - 120 * sc) / #M.TABS
    for i, t in ipairs(M.TABS) do
      local tx = x0 + 10 * sc + (i - 1) * tw
      if i == m.tab then rgb(g, COL.sel); g.rectangle("fill", tx, ty - 2, tw - 6, rowH, 5, 5) end
      g.setFont(fb); rgb(g, i == m.tab and COL.title or COL.dim)
      g.printf(t, tx, ty + 2, tw - 6, "center")
      M.hits.tabs[i] = { tx, ty - 2, tw - 6, rowH }
    end
  end
  -- close / back button
  local cw = 96 * sc
  local cr = { x0 + W0 - cw - 10 * sc, ty - 2, cw, rowH }
  rgb(g, COL.edge, 0.25); g.rectangle("fill", cr[1], cr[2], cr[3], cr[4], 5, 5)
  g.setFont(ft); rgb(g, COL.text); g.printf(m.panel and "BACK" or "CLOSE", cr[1], cr[2] + 4 * sc, cr[3], "center")
  M.hits.close = cr
  -- rows
  local sel = ps.sel or 1
  if sel > #rows then sel = #rows; ps.sel = sel end
  ps.scroll = ps.scroll or 0
  if sel - ps.scroll > maxRows then ps.scroll = sel - maxRows end
  if sel <= ps.scroll then ps.scroll = sel - 1 end
  local ry = ty + rowH + 10 * sc
  g.setFont(ft)
  for i = ps.scroll + 1, min(#rows, ps.scroll + maxRows) do
    local r = rows[i]
    local rr = { x0 + 8 * sc, ry, W0 - 16 * sc, rowH - 2, ix = i }
    M.hits.rows[#M.hits.rows + 1] = rr
    if i == sel then rgb(g, COL.sel); g.rectangle("fill", rr[1], rr[2], rr[3], rr[4], 4, 4); require("src.colosseum.plus.outpost.OutpostSkin").hand(f, rr[1] + 4, rr[2] + rr[4] / 2, sc) end -- build3: the game's hand
    rgb(g, r.on and COL.text or COL.dim)
    if r.power then
      -- the power budget bar: supply vs demand
      local pw = r.power
      g.print(r.text, rr[1] + 8 * sc, ry + 4 * sc)
      local bx, bw = rr[1] + W0 * 0.46, W0 * 0.42
      local top = max(1, pw.supply, pw.demand)
      rgb(g, { 0.2, 0.2, 0.2 }); g.rectangle("fill", bx, ry + 5 * sc, bw, rowH * 0.32)
      rgb(g, { 0.95, 0.85, 0.3 }); g.rectangle("fill", bx, ry + 5 * sc, bw * pw.supply / top, rowH * 0.32)
      rgb(g, pw.used >= pw.demand and COL.ok or COL.bad); g.rectangle("fill", bx, ry + 5 * sc + rowH * 0.36, bw * pw.demand / top, rowH * 0.22)
      g.setFont(fs); rgb(g, COL.text); g.print(r.right or "", bx + bw + 6 * sc, ry + 4 * sc); g.setFont(ft)
    else
      g.print(r.text, rr[1] + 8 * sc, ry + 4 * sc)
      if r.right then
        rgb(g, r.on and COL.title or COL.dim)
        if r.powered ~= nil then rgb(g, r.powered and COL.ok or COL.bad) end
        g.printf(r.right, rr[1] + rr[3] * 0.45, ry + 4 * sc, rr[3] * 0.55 - 8 * sc, "right")
      end
    end
    ry = ry + rowH
  end
  if #rows > maxRows then
    M.hits.up = { x0 + W0 - 40 * sc, ty + rowH + 10 * sc, 30 * sc, rowH }
    M.hits.down = { x0 + W0 - 40 * sc, ry - rowH, 30 * sc, rowH }
    rgb(g, COL.dim); g.print(ps.scroll > 0 and "^" or "", M.hits.up[1] + 8 * sc, M.hits.up[2]); g.print(ps.scroll + maxRows < #rows and "v" or "", M.hits.down[1] + 8 * sc, M.hits.down[2])
  end
  -- build2: the selected blueprint turning (UNLOCK / CRAFT rows that make a piece or a tool)
  do
    local rr = rows[sel]
    local ref, scl = M.previewRef(rr and rr.recipe)
    if ref then
      local tw = math.floor(190 * sc)
      local tx = (L.view.x + L.view.w - (x0 + W0) > tw + 20) and (x0 + W0 + 10) or nil -- build3 (review d): no turntable over the rows on a narrow screen
      local ty = y0 + rowH + 14 * sc
      if tx then pcall(M.turntable, f, ref, scl, tx, ty, tw, tw)
      g.setColor(0.85, 0.62, 0.3); g.setLineWidth(2); g.rectangle("line", tx, ty, tw, tw, 6, 6) end
    end
  end
  -- the description and the controls
  local r = rows[sel]
  g.setFont(fs)
  rgb(g, COL.text)
  g.printf((r and r.desc) or "", x0 + 14 * sc, ry + 6 * sc, W0 - 28 * sc, "left")
  rgb(g, COL.dim)
  g.printf(M.deviceHint(), x0 + 14 * sc, y0 + H - 20 * sc, W0 - 28 * sc, "right")
  g.pop()
end

-- the OUTPOST chip (top right of the view; touch opens the menu) and the key hint
M.chipRect = nil
function M.drawChip(f, L, sc)
  local O = OP()
  if M.isOpen() or not O.st or O.st.mode == "ride" then M.chipRect = nil; return end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl and Pl.active() then M.chipRect = nil; return end
  local g = love.graphics
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  local label = "OUTPOST" .. (dev == "pad" and " [X]" or dev == "touch" and "" or " [U]")
  g.push("all")
  local ft = O.uiFont(14 * sc)
  g.setFont(ft)
  local w, h = ft:getWidth(label) + 22 * sc, 28 * sc
  local x, y = L.view.x + L.view.w - w - 12 * sc, L.view.y + 64 * sc
  do local okH, r = pcall(require("src.colosseum.plus.outpost.OutpostHudPos").outpostChip, L, sc, w, h); if okH and r then x, y = r[1], r[2] end end -- hud3: clear of the touch controls (it sat under R in landscape)
  M.chipRect = { x, y, w, h }
  require("src.colosseum.plus.outpost.OutpostSkin").button(f, x, y, w, h, label, sc * 0.85, false) -- build3: the game's button
  g.pop()
end

-- the little status tag over a machine (Outpost.draw)
function M.machineTag(g, sx, sy, sc, rec, mm, b)
  local O = OP()
  local mc = D.MACHINES[rec.bd.machine]
  local text, col
  if mc.generator then
    local pw = O.powerNow or W.power(b)
    text = mm.worker and ("POWER %d/%d"):format(pw.supply, pw.demand) or "NO WORKER"
    col = mm.worker and COL.ok or COL.bad
  elseif mm.status == "work" and mm.cur then text = ("%s %d%%"):format(O.matName(D.RECIPE[mm.cur].out[1]), floor(W.progress(mm) * 100)); col = COL.ok
  elseif mm.status == "fuel" then text = "NO FUEL"; col = COL.bad
  elseif mm.status == "nopower" then text = "NO WORKER"; col = COL.bad
  elseif mc.grows then text = ("%s %d"):format(mc.grows == "berry" and "BERRIES" or O.matName(mc.grows), (mm.out or {})[mc.grows] or 0); col = COL.ok
  else text = (mm.status == "mats") and "NEEDS MATERIALS" or "IDLE"; col = COL.dim end
  local n = 0
  for _, k in pairs(mm.out or {}) do n = n + k end
  if n > 0 and not mc.grows then text = text .. ("  [%d READY]"):format(n) end
  local ft = O.uiFont(12 * sc)
  g.setFont(ft)
  local w = ft:getWidth(text) + 12
  rgb(g, COL.bg, 0.75); g.rectangle("fill", sx - w / 2, sy - 9 * sc, w, 18 * sc, 4, 4)
  rgb(g, col); g.print(text, sx - w / 2 + 6, sy - 7 * sc)
  if mm.cur then rgb(g, COL.ok, 0.8); g.rectangle("fill", sx - w / 2, sy + 9 * sc, w * W.progress(mm), 3 * sc) end
end

-- ---- build3 (user 2026-12-22): THE CARD GRIDS - BAG, CRAFT, BUILD and UNLOCK as rotating-model cards with category chips, a
-- search box and a detail panel (outpost/OutpostCards), in the game's own window art (outpost/OutpostSkin) ----------------------
M.CARD_TABS = { BAG = true, CRAFT = true, BUILD = true, UNLOCK = true, HUB = true, BASE = true, MISSIONS = true } -- build5: + HUB -- build12: + BASE, MISSIONS
local function Sk() return require("src.colosseum.plus.outpost.OutpostSkin") end -- build12
-- the chips per tab, and which chip a build belongs to
M.CAT_OF = { foundation = "FLOORS", floor_plank = "FLOORS", wall_timber = "WALLS", wall_adobe = "WALLS", fence = "WALLS", roof_tin = "ROOFS",
  wall_window = "DOORS & WINDOWS", wall_door = "DOORS & WINDOWS", lamp = "LIGHTING", sign = "DECOR", crates = "DECOR", barrel = "DECOR",
  chest = "FURNITURE", cot = "FURNITURE", nest = "FURNITURE", workbench = "MACHINES", furnace = "MACHINES", kiln = "MACHINES", sawmill = "MACHINES",
  crusher = "MACHINES", berry_plot = "MACHINES", dynamo = "POWER", pc = "POWER", radio = "POWER", cooler = "POWER", claim = "WALLS" }
local function chips(list) local out = {}; for _, n in ipairs(list) do out[#out + 1] = { id = n, label = n } end; return out end
M.CHIPS = {
  BAG = chips({ "ALL", "MATERIALS", "TOOLS", "KITS" }),
  CRAFT = chips({ "ALL", "WALLS", "FLOORS", "ROOFS", "DOORS & WINDOWS", "FURNITURE", "LIGHTING", "MACHINES", "POWER", "DECOR", "TOOLS", "MATERIALS" }),
  BUILD = chips({ "ALL", "WALLS", "FLOORS", "ROOFS", "DOORS & WINDOWS", "FURNITURE", "LIGHTING", "MACHINES", "POWER", "DECOR" }),
  UNLOCK = chips({ "ALL", "WALLS", "FLOORS", "ROOFS", "DOORS & WINDOWS", "FURNITURE", "LIGHTING", "MACHINES", "POWER", "DECOR", "TOOLS", "MATERIALS" }),
  HUB = chips({ "NEWEST", "TOP", "MINE", "PUBLISH" }), -- build5: the hub's blueprint board (outpost/OutpostHubCards)
  BASE = chips({ "ALL", "MACHINES", "POWER", "ONLINE" }), -- build12
  MISSIONS = chips({ "ALL", "STARTER", "DAILY", "MILESTONE" }), -- build12
}
-- a stand-in model for a material card (the place it comes from / the thing it makes)
M.MAT_MODEL = { wood = { "outbuild1.tree_stump", 1 }, stone = { "desert.rock_shards", 0.6 }, ore = { "outbuild3.ore_rock", 0.7 }, clay = { "outbuild1.clay_bank", 0.7 },
  sand = { "outbuild1.sand_sift", 0.7 }, fibre = { "offroad1.scrub_patch", 0.8 }, berry = { "outbuild1.berry_plot", 0.7 }, plank = { "outbuild1.floor_plank", 0.5 },
  glass = { "outbuild3.window", 1 }, brick = { "outbuild3.wall_brick", 0.4 }, diamond = { "outbuild3.vein_diamond", 0.6 }, emerald = { "outbuild3.vein_emerald", 0.6 },
  starshard = { "outbuild3.vein_star", 0.6 }, metal = { "pyrite.barrel", 0.8 } }
function M.catOfOut(out)
  if type(out) ~= "string" then return "MATERIALS" end
  if out:sub(1, 2) == "t:" then return "TOOLS" end
  if out:sub(1, 2) == "b:" then return M.CAT_OF[out:sub(3)] or "DECOR" end
  return "MATERIALS"
end

function M.cardMode()
  local m = M.m
  return m and not m.panel and M.CARD_TABS[M.TABS[m.tab]] and true or false
end
function M.grid(tab)
  M.grids = M.grids or {}
  local g = M.grids[tab]
  if not g then
    local Cards = require("src.colosseum.plus.outpost.OutpostCards")
    g = Cards.new({ id = tab, chips = M.CHIPS[tab], items = function(chip, f) return M.cardItems(f, tab, chip) end })
    if tab == "HUB" then g.cardW = 190 end -- build6 (r5 review: two small cards in a big empty panel): the board's cards are bigger - whole buildings read
    M.grids[tab] = g
  end
  return g
end

-- the cards of a tab (from the tab's rows: one model of the data, two looks)
function M.cardItems(f, tab, chip)
  if tab == "HUB" then return require("src.colosseum.plus.outpost.OutpostHubCards").items(f, chip, M.grid("HUB")) end -- build5
  local m = M.m
  local o = OP().state()
  local rows = M.rows(f)
  local out = {}
  local verb = ({ BAG = "USE", CRAFT = "CRAFT", BUILD = "PLACE", UNLOCK = "UNLOCK" })[tab]
  for _, r in ipairs(rows) do
    local it = { title = (tostring(r.text or ""):gsub("^%s+", ""):gsub("%s*%[WORKBENCH%]", "")), detail = { r.desc }, info = {} }
    local cat = "ALL"
    if r.editor then it.ref, it.scale, it.icon = "outbuild3.wall_frame", 0.7, "EDIT"; it.action = { label = "OPEN THE EDITOR", fn = r.act, ok = true }; cat = "*"
    elseif r.pick then it.icon = "UP"; it.ref, it.scale = "outbuild1.claim_post", 0.6; it.action = { label = "PICK UP", fn = r.act, ok = r.on }; cat = "*"
    elseif r.kit then
      local bd = D.BUILD[r.kit]
      it.ref, it.scale = bd and bd.piece, bd and (bd.scale or 1)
      it.badge = r.count and ("x" .. r.count) or nil
      cat = tab == "BAG" and "KITS" or (M.CAT_OF[r.kit] or "DECOR")
      if bd and D.POWER.use[bd.id] then it.info[#it.info + 1] = { kind = "text", text = "POWER " .. D.POWER.use[bd.id], col = { 1, 0.86, 0.35, 1 } } end
      if bd and bd.machine and D.MACHINES[bd.machine] then local mc = D.MACHINES[bd.machine]; it.detail[#it.detail + 1] = "WORKER: " .. table.concat(mc.power, " / ") .. ((#mc.alt > 0) and (" (helpers " .. table.concat(mc.alt, " / ") .. ")") or "") end
      if r.act then it.action = { label = verb, fn = r.act, ok = r.on } end
      if bd and not r.desc then -- build10: the detail panel said only the name: what it is, its size, what it does
        table.insert(it.detail, 1, ("%s - %d x %d u, %d u tall."):format(({ floor = "Floor piece", wall = "Wall piece", roof = "Roof piece", object = "Object" })[bd.layer] or "Piece", bd.w or 0, bd.d or 0, bd.h or 0))
        if bd.light then it.detail[#it.detail + 1] = "Lights the plot at night." end
        if bd.solid == false then it.detail[#it.detail + 1] = "Walkable." end
        if r.count then it.detail[#it.detail + 1] = ("IN YOUR BAG: %d"):format(r.count) end
      end
    elseif r.tool then
      local td = D.TOOL[r.tool]
      it.ref, it.scale = td and td.model, 2.2
      cat = "TOOLS"
      it.info[#it.info + 1] = { kind = "text", text = tostring(r.right or "") }
      if r.act then it.action = { label = "TAKE IN HAND", fn = r.act, ok = r.on } end
    elseif r.mat then
      local mm = M.MAT_MODEL[r.mat]
      if mm then it.ref, it.scale = mm[1], mm[2] else it.mat = r.mat end
      it.badge = "x" .. tostring(r.count or 0)
      cat = "MATERIALS"
    elseif r.recipe then
      local rc = r.recipe
      local ref, scl = M.previewRef(rc)
      if ref then it.ref, it.scale = ref, scl else local mm = M.MAT_MODEL[rc.out[1]]; if mm then it.ref, it.scale = mm[1], mm[2] else it.mat = rc.out[1] end end
      cat = M.catOfOut(rc.out[1])
      local keys = {}
      for k in pairs(rc.need or {}) do keys[#keys + 1] = k end
      table.sort(keys)
      for _, k in ipairs(keys) do it.info[#it.info + 1] = { kind = "cost", id = k, n = rc.need[k], have = S.count(o, k) } end
      local lvl = S.recipeLevel(rc)
      local open = S.unlocked(o, rc)
      if not open then it.locked = lvl end
      it.tags = cat
      if tab == "UNLOCK" then
        if open then it.info = { { kind = "text", text = "UNLOCKED", col = { 0.45, 1, 0.45, 1 } } } end
        it.action = (not open) and { label = "UNLOCK (1 TOKEN)", fn = r.act, ok = r.on } or nil
        it.detail = { open and "Unlocked: craft it in the CRAFT tab." or nil } -- build12: the row's "Needs: ..." text repeated the NEEDS table under it
        it.detail[#it.detail + 1] = ("BUILDER LEVEL %d"):format(lvl)
      else
        it.dim = not r.on
        it.action = { label = (r.right == "OWNED") and "OWNED" or "CRAFT", fn = r.act, ok = r.on }
        if rc.at == "bench" then it.detail[#it.detail + 1] = "MADE AT A WORKBENCH" end
      end
      local out1 = rc.out[1]
      if out1:sub(1, 2) == "b:" then local bd = D.BUILD[out1:sub(3)]; if bd and D.POWER.use[bd.id] then it.info[#it.info + 1] = { kind = "text", text = "PWR " .. D.POWER.use[bd.id], col = { 1, 0.86, 0.35, 1 } } end end
    elseif r.bigClaim then -- build8: the BIG CLAIM card (the claim post, its costs with what you have)
      it.ref, it.scale, it.icon = "outbuild1.claim_post", 0.8, "BIG"; cat = "*"; it.dim = not r.on
      local keys = {}; for k in pairs(r.need or {}) do keys[#keys + 1] = k end; table.sort(keys)
      for _, k in ipairs(keys) do it.info[#it.info + 1] = { kind = "cost", id = k, n = r.need[k], have = S.count(o, k) } end
      if r.act then it.action = { label = "WIDEN", fn = r.act, ok = r.on } else it.info[#it.info + 1] = { kind = "text", text = tostring(r.right or "") } end
    elseif r.baseBd then -- build12: BASE - a machine (its model, worker, job progress) or a powered piece (ON / OFF)
      local bd = r.baseBd
      it.ref, it.scale = bd.piece, bd.scale or 1
      it.title = bd.name
      cat = r.machine and (bd.machine == "dynamo" and "POWER" or "MACHINES") or "POWER"
      if r.machine then
        it.detail = { r.machine.worker and ("WORKER: " .. tostring(r.machine.worker.name):upper()) or "NO WORKER - A: pick one from your team.", "NOW: " .. tostring(r.right or "") }
        local short = r.frac and (math.floor(r.frac * 100) .. "%") or tostring(r.right or ""):upper():gsub("^NOPOWER$", "NO POWER") -- (the card's fact line is narrow: the job's % beside its bar; the detail says what)
        if r.frac then it.info[#it.info + 1] = { kind = "bar", frac = r.frac } end
        it.info[#it.info + 1] = { kind = "text", text = short, col = r.machine.worker and Sk().COL.green or Sk().COL.dim }
        it.detail[2] = "NOW: " .. tostring(r.right or ""):gsub("^nopower$", "no power (needs a SPARK DYNAMO in range)")
        it.badge = r.machine.worker and tostring(r.machine.worker.name):upper() or nil
        it.action = { label = "OPEN", fn = r.act, ok = true }
      else
        it.dim = not r.powered
        it.info[#it.info + 1] = { kind = "text", text = r.powered and "ON" or "OFF", col = r.powered and Sk().COL.green or Sk().COL.red }
        it.detail = { "POWER: " .. tostring(r.right or ""), "Powered by a SPARK DYNAMO in range with an ELECTRIC worker." }
      end
    elseif r.power then -- build12: BASE - the power summary as a gauge card
      local pw = r.power
      it.iconKind, it.ringText = "ring", ("%d/%d"):format(pw.supply, pw.demand)
      it.frac = pw.demand > 0 and math.min(1, pw.supply / pw.demand) or (pw.supply > 0 and 1 or 0)
      it.title = "POWER"
      it.info[#it.info + 1] = { kind = "text", text = tostring(r.right or ""), col = (r.right == "ALL ON") and Sk().COL.green or Sk().COL.red }
      it.detail = { ("SUPPLY %d  /  DEMAND %d"):format(pw.supply, pw.demand), r.desc }
      cat = "POWER"
    elseif r.piecesRow then -- build12: BASE - pieces used / the plot's limit
      it.iconKind, it.ringText = "ring", tostring(r.piecesRow[1])
      it.frac = r.piecesRow[2] > 0 and r.piecesRow[1] / r.piecesRow[2] or 0
      it.title = "PIECES"
      it.info[#it.info + 1] = { kind = "text", text = ("%d / %d"):format(r.piecesRow[1], r.piecesRow[2]) }
      it.detail = { ("%d of %d pieces placed in this plot."):format(r.piecesRow[1], r.piecesRow[2]) }
      cat = "*"
    elseif r.online then -- build12: BASE - the online switch / your outpost's share state
      it.iconKind, it.title = "net", (r.online == "mine") and "YOUR OUTPOST ONLINE" or "ONLINE OUTPOSTS"
      it.netOn = r.online ~= "off"
      local shared = r.online == "on" or r.right == "SHARED"
      it.info[#it.info + 1] = { kind = "text", text = (r.online == "mine") and ((r.right == "SHARED" or r.right == "UPDATING") and r.right or "NOT SHARED") or (r.online == "on" and "ON" or "OFF"), col = shared and Sk().COL.green or Sk().COL.dim }
      if r.online == "mine" then it.netOn = r.right == "SHARED" or r.right == "UPDATING"; it.detail[#it.detail + 1] = "STATUS: " .. tostring(r.right or "") end
      if r.act then it.action = { label = r.online == "on" and "TURN OFF" or "TURN ON", fn = r.act, ok = true } end
      if r.online == "on" then it.detail[#it.detail + 1] = "STATUS: " .. tostring(r.right or "") end
      cat = "ONLINE"
    elseif r.mission then -- build12: MISSIONS - a progress ring, the goal, the reward
      local ms = r.mission
      local n, need = tostring(r.right or ""):match("(%d+) / (%d+)")
      it.iconKind, it.ringText, it.frac = "ring", n or "?", math.max(0, math.min(1, r.frac or 0))
      it.title = ms.title
      it.badge = tostring(ms.kind or ""):upper()
      it.dim = false
      it.info[#it.info + 1] = { kind = "bar", frac = it.frac }
      it.info[#it.info + 1] = { kind = "text", text = tostring(r.right or ""), col = (it.frac >= 1) and Sk().COL.green or Sk().COL.text }
      it.detail = { ms.text, (tostring(r.desc or ""):match("Reward: .*$")) or nil }
      cat = tostring(ms.kind or ""):upper()
    elseif r.act then
      it.icon = "?"; it.action = { label = "OK", fn = r.act, ok = r.on }; cat = "*"
      if tostring(r.text):find("THROW", 1, true) then it.icon = "BALL"; it.iconKind = "ball"; it.action.label = "NEXT POKeMON" end -- build10: a drawn POKe BALL, not the word
      if tostring(r.text):find("^REPAIR") then it.icon = "FIX"; it.action.label = "REPAIR" end -- build10
    else
      it.icon = tostring(r.text):find("LEVEL", 1, true) and "LV" or "-"
      if it.icon == "LV" then local lv = S.levelOf(o.xp or 0); local a, b = S.xpFor(lv), S.xpFor(lv + 1); it.iconKind, it.level = "level", lv; it.frac = (b and a and b > a) and ((o.xp or 0) - a) / (b - a) or 0 end -- build10: a level ring (XP to the next level)
      it.info[#it.info + 1] = { kind = "text", text = tostring(r.right or "") }
      cat = "*"
    end
    if (not chip or chip == "ALL") or cat == chip or cat == "*" then out[#out + 1] = it end
  end
  if tab == "CRAFT" or tab == "UNLOCK" then -- build10: what you can do first (CRAFT: can craft, then short of materials, then locked by level; UNLOCK: the locked by level, the unlocked last)
    local function rank(it)
      if not it.title or it.icon == "FIX" then return tab == "CRAFT" and 1 or 0, 0 end
      if tab == "UNLOCK" then return it.locked and 1 or 2, it.locked or 0 end
      if it.locked then return 3, it.locked end
      return (it.action and it.action.ok) and 0 or 2, 0
    end
    for i, it in ipairs(out) do it._ord = i end
    table.sort(out, function(a, b)
      local ra, la = rank(a); local rb, lb = rank(b)
      if ra ~= rb then return ra < rb end
      if la ~= lb then return la < lb end
      return a._ord < b._ord
    end)
  end
  return out
end

-- drawing: the window, the title bar with the menu's tabs, the grid, the legend
function M.drawCards(f, L, sc)
  local m = M.m
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  local G = love.graphics
  local tab = M.TABS[m.tab]
  local g = M.grid(tab)
  local now = love.timer.getTime()
  local phone = select(2, love.graphics.getDimensions()) < 480 -- build10: a phone (844 x 390): bigger text, flatter cards, no legend line (the menu is all taps there)
  if phone then sc = sc * 1.15 end
  g.short = phone
  local sx, sy, sw, sh = Sk.safe(L, 10 * sc)
  local W0 = min(sw, 1000 * sc)
  local H0 = min(sh, 640 * sc)
  local dy = Sk.slide(now - (m.t0 or 0), 36 * sc)
  local x0, y0 = sx + (sw - W0) / 2, sy + (sh - H0) / 2 + dy
  G.push("all")
  Sk.window(f, x0, y0, W0, H0, now - (m.t0 or 0))
  M.hits = { tabs = {}, rows = {} }
  -- the title bar: the menu's tabs (tap / TAB / Y)
  local th = floor(30 * sc)
  Sk.header(f, x0 + 8 * sc, y0 + 8 * sc, W0 - 16 * sc, th, "", sc)
  local tx = x0 + 44 * sc -- (clear of the title bar's swoosh)
  local cw = floor(84 * sc)
  local closeW = floor(78 * sc)
  local okD0, dev0 = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end) -- cpopux1
  local padTabs = okD0 and dev0 == "pad" -- cpopux1: room for the LT / RT plates at the tab row's ends
  local tw = min(floor(110 * sc), floor((W0 - (padTabs and 120 or 70) * sc - closeW) / #M.TABS))
  for i, t in ipairs(M.TABS) do
    local on = i == m.tab
    -- build6 (r5 review: the tab labels were dim text on the bright title-bar art, unreadable): each tab is its own dark
    -- button plate in the game's art with white text, the open one highlighted with a gold bar under it
    Sk.button(f, tx + 2 * sc, y0 + 10 * sc, tw - 4 * sc, th - 4 * sc, t, sc * 0.92, on)
    if on then G.setColor(1, 0.86, 0.35, 1); G.rectangle("fill", tx + 10 * sc, y0 + 8 * sc + th - 5 * sc, tw - 20 * sc, 3 * sc); G.setColor(1, 1, 1, 1) end
    M.hits.tabs[i] = { tx, y0 + 8 * sc, tw, th }
    tx = tx + tw
  end
  M.hits.close = Sk.button(f, x0 + W0 - closeW - 12 * sc, y0 + 10 * sc, closeW, th - 4 * sc, "CLOSE", sc * 0.85)
  if padTabs then -- cpopux1: the trigger plates at the tab row's ends (LT before the first tab, RT after the last)
    Sk.button(f, x0 + 8 * sc, y0 + 10 * sc, 34 * sc, th - 4 * sc, "LT", sc * 0.8, true)
    Sk.button(f, tx + 4 * sc, y0 + 10 * sc, 34 * sc, th - 4 * sc, "RT", sc * 0.8, true)
  end
  -- the grid (+ chips, search, detail)
  local legendH = phone and 0 or floor(22 * sc) -- build10
  local area = { x0 + 14 * sc, y0 + th + 18 * sc, W0 - 28 * sc, H0 - th - 30 * sc - legendH }
  Cards.budget = Cards.THUMB_BUDGET2 and { ms = 0, n = 0 } or nil -- obuild2: the new-thumbnail budget covers the UNLOCK tab's level rows too (OutpostUnlock13 draws in place of Cards.draw)
  local okC, eC = pcall(Cards.draw, g, f, area, sc, now)
  Cards.budget = nil -- obuild2
  if not okC then OP().lastError = "cards " .. tostring(eC) end
  -- the stick drives the grid (repeat-limited)
  pcall(function()
    for _, j in ipairs(love.joystick.getJoysticks()) do
      if j:isGamepad() then
        local ax, ay = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
        if math.abs(ax) > 0.5 or math.abs(ay) > 0.5 then
          if now - (M.stickT or 0) > 0.18 then M.stickT = now; Cards.stick(g, f, math.abs(ax) > 0.5 and ax or 0, math.abs(ay) > 0.5 and ay or 0) end
        end
      end
    end
  end)
  -- the legend
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  local legend = dev == "pad" and "LT RT tabs   LB RB categories   D-PAD / STICK pick   A do   B back   L3 search" -- cpopux1: the triggers page the tabs (was Y)
    or (dev == "touch" and "TAP a card, again (or its button) to do   DRAG to scroll   tap a tab / category")
    or "ARROWS / WASD pick   Q E categories   TAB next tab (1-" .. #M.TABS .. " a tab)   / search   ENTER do   ESC back   WHEEL scroll" -- ocraft1: the tabs counted
  if tab == "CRAFT" or tab == "SUPPLIES" then legend = legend .. (dev == "pad" and "   Y how many" or (dev ~= "touch" and "   R how many" or "")) end -- ocraft1: x1 / x5 / MAX
  if not phone then Sk.text(f, legend, x0 + 14 * sc, y0 + H0 - legendH - 4 * sc, { scale = sc * 0.72, color = Sk.COL.dim, w = W0 - 28 * sc, fit = true }) end
  G.pop()
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then pcall(K.draw, f, L, sc) end end -- build5: the on-screen keyboard over the grid
end

function M.cardKey(f, key)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.key(f, key) end end -- build5: the on-screen keyboard
  local g = M.grid(M.TABS[M.m.tab])
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  local ctrl = love.keyboard.isDown("lctrl", "rctrl")
  if g.searching then return Cards.key(g, f, key, ctrl) end
  local n = tonumber(key)
  if n and n >= 1 and n <= #M.TABS then M.m.tab = n; M.m.t0 = love.timer.getTime(); require("src.colosseum.plus.outpost.OutpostSkin").sound(f, "cursor"); return true end
  if key == "tab" then tab(f, love.keyboard.isDown("lshift", "rshift") and -1 or 1); return true end
  if key == "escape" or key == "backspace" or key == "u" or key == "x" then require("src.colosseum.plus.outpost.OutpostSkin").sound(f, "cancel"); back(f); return true end
  Cards.key(g, f, key, ctrl)
  return true
end
function M.cardPad(f, b)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.pad(f, b) end end -- build5
  local g = M.grid(M.TABS[M.m.tab])
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  if b == "leftstick" then require("src.colosseum.plus.outpost.OutpostOsk").open("SEARCH", g.search or "", 24, function(t) if t then g.search = t:lower(); g.sel, g.scroll = 1, 0 end end); return true end -- build5: L3 = SEARCH by the on-screen keyboard
  if b == "b" or b == "x" or b == "start" then require("src.colosseum.plus.outpost.OutpostSkin").sound(f, "cancel"); back(f); return true end
  if b == "triggerleft" or b == "triggerright" then tab(f, b == "triggerleft" and -1 or 1); M.m.t0 = love.timer.getTime(); return true end -- cpopux1: the triggers page the TABS (a pad / touch overlay that sends them as buttons; real triggers: M.tick)
  if b == "y" then return true end -- cpopux1: Y no longer pages the tabs (the triggers do)
  Cards.pad(g, f, b)
  return true
end
function M.cardPress(f, x, y)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.touch(f, x, y) end end -- build5
  local m = M.m
  local h = M.hits or {}
  if inside(h.close, x, y) then back(f); return true end
  for i, r in ipairs(h.tabs or {}) do if inside(r, x, y) then m.tab = i; m.t0 = love.timer.getTime(); require("src.colosseum.plus.outpost.OutpostSkin").sound(f, "cursor"); return true end end
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  Cards.press(M.grid(M.TABS[m.tab]), f, x, y)
  return true
end
-- drags / releases / the wheel (Outpost.install2's host wraps while the menu is open)
function M.moved(f, id, x, y) if M.cardMode() then require("src.colosseum.plus.outpost.OutpostCards").moved(M.grid(M.TABS[M.m.tab]), f, x, y, id) end; return M.isOpen() end
function M.released(f, id, x, y) if M.cardMode() then require("src.colosseum.plus.outpost.OutpostCards").released(M.grid(M.TABS[M.m.tab]), f, x, y, id) end; return M.isOpen() end
function M.wheel(f, dy) if M.cardMode() then require("src.colosseum.plus.outpost.OutpostCards").wheel(M.grid(M.TABS[M.m.tab]), f, dy) end; return M.isOpen() end
-- build10 (phone sheet: the touch pad's L / R / stick / A B X Y / START were drawn over the cards and ate their taps): while the
-- OUTPOST menu is open the touch overlay hides (front/Input13.holds); the menu is all taps (tabs, cards, its button, CLOSE)
pcall(function() require("src.colosseum.front.Input13").holds.outpostMenu = function() return M.m ~= nil end end)
pcall(function() require("src.colosseum.plus.outpost.OutpostB13").install(M) end) -- build13: HOUSES chip, hidden game props filtered, UNLOCK = level rows (outpost/OutpostB13, OutpostUnlock13)
return M
