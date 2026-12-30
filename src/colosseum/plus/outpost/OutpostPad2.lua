-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-PAD-2 (user: "Any other features you think would benefit our building base system and make it work
-- better with controller, possibly"). On top of the controller layout 2 (OutpostPad1): -- opad2
--   1. SWEEP SELECT   SELECT mode: hold A and move the crosshair = a box on the ground; what it touches is selected live.
--                     TRIGGER + A = add / remove one piece (TRIGGER + hold A = the box adds). B while holding puts the old
--                     selection back; B afterwards clears it.
--   2. SAME PIECE     X (PLACE, or SELECT with nothing selected): the piece under the crosshair into the hand - its kind, size,
--                     turn, tilt, mirror and colour. HOLD X = pick that piece up and move it (a tap before this round).
--                     TRIGGER + X = the same piece in every mode, a selection or not.
--   3. LAY A ROW      PLACE mode: hold A and move = pieces edge to edge along the main direction, ghosts + count + cost first,
--                     placed on release as ONE undo step; it stops where the materials, the plot or the limit end. B cancels.
--                     A tap still places one piece (where the crosshair was when A went down).
--   4. TILT / ROLL    LT + LB / RB tilts, RT + LB / RB rolls. The zoom waits a moment, and a trigger used this way does not zoom.
--   5. HINTS          short, per mode, with the player's own button mapping and the pad's own glyphs; HELP (radial MORE, or the
--                     top bar) lists every button and switches the hints off (kept in the save).
--   6. FAVOURITES     X on a palette card (touch: hold the card) = favourite. The radial's FAVS page = favourites + the last
--                     pieces built; TRIGGER + Y opens it at once. Kept in the save (OutpostState: o.ui).
--   TOUCH: hold a finger still, then drag = the box (SELECT) / the row (PLACE); hold and let go on a piece = add / remove it;
--   a second finger cancels. Top bar: SAME (the piece under the crosshair), HELP. KEYBOARD: V = same piece, N = favourite.
-- M.ON = false: OutpostPad1's layout exactly as before.

local M = {}
M.ON = true
M.HOLD_S = 0.22   -- a shorter press of A is a tap (one piece), however fast the crosshair was moving
M.PICK_S = 0.35   -- X held this long = pick up and move
M.TOUCH_S = 0.35  -- a finger held still this long starts a box / a row
M.CARD_S = 0.5    -- a finger held on a palette card = favourite
M.ZOOM_WAIT, M.ZOOM_EASE = 0.12, 0.12
M.ROW_MAX, M.FAV_MAX, M.REC_MAX, M.REC_SHOW = 64, 8, 10, 6
M.TRIG = 0.35
M.stats = { boxes = 0, rows = 0, rowPieces = 0, takes = 0, chords = 0, toggles = 0, cancels = 0, favs = 0, updates = 0 }
local floor, max, min, abs, sqrt, sin, cos, rad, huge = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.huge

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local E = require("src.colosseum.plus.outpost.OutpostEdit")
local P1 = require("src.colosseum.plus.outpost.OutpostPad1")
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

-- ---- the pad, polled --------------------------------------------------------------------------------------------------------
-- (through love.joystick.getJoysticks: the player's button mapping stands in front of it - front/Input13)
local function joysticks() if not (love and love.joystick) then return nil end; local ok, js = pcall(love.joystick.getJoysticks); return ok and js or nil end
function M.down(b)
  for _, j in ipairs(joysticks() or {}) do
    local okG, g = pcall(j.isGamepad, j)
    if okG and g then local ok, d = pcall(j.isGamepadDown, j, b); if ok and d then return true end end
  end
  return false
end
-- a trigger held: "lt" | "rt" | nil
function M.mod()
  for _, j in ipairs(joysticks() or {}) do
    local okG, g = pcall(j.isGamepad, j)
    if okG and g then
      local ok1, l = pcall(j.getGamepadAxis, j, "triggerleft"); local ok2, r = pcall(j.getGamepadAxis, j, "triggerright")
      l, r = ok1 and l or 0, ok2 and r or 0
      if l > M.TRIG or r > M.TRIG then return l >= r and "lt" or "rt" end
    end
  end
  return nil
end

-- ---- 4. the zoom beside the chords --------------------------------------------------------------------------------------------
-- the triggers' zoom (OutpostEditor.tick hands them over) -> what may zoom now: a short wait, an easy start, and nothing at all
-- once the trigger was used with another button (until it is let go)
M.z = { t = 0 }
function M.zoom(Ed, tl, tr, dt)
  local z = M.z
  M.modNow = (tl > M.TRIG or tr > M.TRIG) and (tl >= tr and "lt" or "rt") or nil -- (the hints)
  if tl == 0 and tr == 0 then z.t, z.held = 0, nil; return 0, 0 end
  if z.t == 0 then z.dist0 = Ed.cam.dist; z.back = nil end
  z.t = z.t + dt
  if z.held or z.t < M.ZOOM_WAIT then return 0, 0 end
  local k = min(1, (z.t - M.ZOOM_WAIT) / M.ZOOM_EASE)
  return tl * k, tr * k
end
-- the held trigger belongs to a chord: no zoom, and what it zoomed on the way in glides back (a quick chord only)
function M.chord(Ed)
  local z = M.z
  if z.t > 0 and not z.held and z.t < 0.8 and z.dist0 and Ed.cam and abs(z.dist0 - Ed.cam.dist) > 0.01 then z.back = z.dist0 end
  z.held = true
  M.stats.chords = M.stats.chords + 1
end

-- ---- the ground under the crosshair (or the finger) -------------------------------------------------------------------------------
local function groundAt(Ed, y, sx, sy)
  local ox, oy, oz, dx, dy, dz = Ed.ray(sx, sy)
  if not ox then return nil end
  return E.rayPlane(ox, oy, oz, dx, dy, dz, y)
end
local function isCut(n) local r = OP().pieces[n]; return r and r.cut end

-- ---- a HOLD: { kind = "box" | "row" | "pick", via = "pad" | "touch", t } -------------------------------------------------------------
M.hold = nil

function M.startBox(Ed, f, via, sx, sy, add)
  local n, hit = Ed.pickAt(sx, sy)
  local y = hit and hit.y or E.levelY(Ed.base, Ed.ed.level)
  local x, z
  if hit then x, z = hit.x, hit.z else x, z = groundAt(Ed, y, sx, sy) end
  if not x then return false end
  local fx, fz, rx, rz = Ed.camAxes()
  local sel0 = Ed.ed.sel
  M.hold = { kind = "box", via = via, t = 0, mode = Ed.mode, x = x, y = y, z = z, u = 0, v = 0, fx = fx, fz = fz, rx = rx, rz = rz, n = n, add = add, sel0 = sel0, list = {}, set = {}, was = {}, sx = sx, sy = sy }
  for _, k in ipairs(sel0) do M.hold.was[k] = true end
  return true
end

-- the pieces whose middle lies in the box (grown a little, so a sweep along a wall takes the wall)
M.GROW = 6
function M.updateBox(Ed, h)
  local x, z = groundAt(Ed, h.y, h.sx, h.sy)
  if not x then return end
  local dx, dz = x - h.x, z - h.z
  local u, v = dx * h.rx + dz * h.rz, dx * h.fx + dz * h.fz
  if not h.active then if abs(u) < 4 and abs(v) < 4 then return end; h.active = true; M.stats.boxes = M.stats.boxes + 1
  elseif abs(u - h.u) < 0.5 and abs(v - h.v) < 0.5 then return end
  h.u, h.v = u, v
  M.stats.updates = M.stats.updates + 1
  local u0, u1, v0, v1 = min(0, u) - M.GROW, max(0, u) + M.GROW, min(0, v) - M.GROW, max(0, v) + M.GROW
  local list, set = h.list, h.set
  local count, same = 0, true
  for _, p in ipairs(Ed.base.pieces) do
    local px, pz = p.x - h.x, p.z - h.z
    local pu, pv = px * h.rx + pz * h.rz, px * h.fx + pz * h.fz
    local inside = p.n == h.n or (pu >= u0 and pu <= u1 and pv >= v0 and pv <= v1)
    if inside and p.b ~= "claim" and not isCut(p.n) and not (h.add and h.was[p.n]) then
      count = count + 1
      if set[p.n] ~= true then set[p.n] = true; same = false end
    elseif set[p.n] then set[p.n] = nil; same = false end
  end
  if same and h.count == count then return end
  h.count = count
  for i = #list, 1, -1 do list[i] = nil end
  if h.add then for _, k in ipairs(h.sel0) do list[#list + 1] = k end end
  for _, p in ipairs(Ed.base.pieces) do if set[p.n] then list[#list + 1] = p.n end end
  Ed.ed.sel = list
  Ed._selKey = nil -- (the cached centre / box of the selection)
  h.label = ("%d PIECE%s"):format(#list, #list == 1 and "" or "S")
end

-- ---- 3. the ROW -------------------------------------------------------------------------------------------------------------------
local function costName(id)
  if id:sub(1, 2) == "b:" then return ((D.BUILD[id:sub(3)] or {}).name or id) .. " KIT" end
  return OP().matName(id)
end
function M.startRow(Ed, f, via, sx, sy)
  Ed.updateGhost(sx, sy)
  local g = Ed.ghost
  if not (g and g.p) then return false end
  local c = Ed.cursor
  local bd = D.BUILD[g.p.b]
  local h = { kind = "row", via = via, t = 0, mode = Ed.mode, ghost = g, x = c.x, y = c.y, z = c.z, sx = sx, sy = sy, bd = bd, list = {}, same = {} }
  -- (pieces of the same kind already standing: their spots are skipped)
  for _, p in ipairs(Ed.base.pieces) do if p.b == g.p.b then h.same[#h.same + 1] = p end end
  -- its size along its own two ground axes (a tilted piece: the shadow of its box)
  local t = E.T(g.p)
  local a = rad(t.ry)
  h.ax, h.az = cos(a), -sin(a)   -- its X on the ground
  h.bx, h.bz = sin(a), cos(a)    -- its Z
  local R = E.rot(t.rx, t.ry, t.rz)
  local w, hh, d = bd.w * t.sx, bd.h * t.sy, bd.d * t.sz
  local function along(ux, uz) return w * abs(R[1] * ux + R[7] * uz) + hh * abs(R[2] * ux + R[8] * uz) + d * abs(R[3] * ux + R[9] * uz) end
  h.w, h.d = max(1, along(h.ax, h.az)), max(1, along(h.bx, h.bz))
  M.hold = h
  return true
end

-- the row from the first piece to (x, z): which way, how many, what stops it
function M.planRow(Ed, h, x, z)
  local dx, dz = x - h.x, z - h.z
  local a, b = dx * h.ax + dz * h.az, dx * h.bx + dz * h.bz
  local ux, uz, step, len, turn
  if abs(a) >= abs(b) then ux, uz, step, len = h.ax, h.az, h.w, a else ux, uz, step, len = h.bx, h.bz, h.d, b end
  -- a long thin piece (a wall, a fence, a beam) swept across itself turns to follow the sweep
  if step < max(h.w, h.d) * 0.34 then step = max(h.w, h.d); turn = true end
  local s = len >= 0 and 1 or -1
  local want = min(M.ROW_MAX, 1 + floor(abs(len) / step + 0.5))
  if not h.active then if want < 2 then return end; h.active = true
  elseif h.want == want and h.ux == ux * s and h.uz == uz * s and h.turn == turn then return end
  h.want, h.ux, h.uz, h.turn, h.step = want, ux * s, uz * s, turn, step
  M.stats.updates = M.stats.updates + 1
  local list = {}
  h.list, h.why = list, nil
  local ed, base, o = Ed.ed, Ed.base, Ed.o
  local p0 = h.ghost.p
  local q0 = E.copy(p0)
  if turn then local t = E.T(p0); t.ry = (t.ry + 90) % 360; E.setT(q0, t) end
  local cost = E.cost(q0)
  local room, short = (D.RULES.maxPieces or 80) - #base.pieces, "full"
  if h.bd.unique and room > 1 then room, short = (#h.same == 0) and 1 or 0, "unique" end
  for id, n in pairs(cost) do local k = n > 0 and floor(S.count(o, id) / n) or huge; if k < room then room, short = k, "mat:" .. id end end
  local y0 = E.T(q0).y
  for i = 0, want - 1 do
    local px, pz = p0.x + h.ux * step * i, p0.z + h.uz * step * i
    local twin = false
    for _, q in ipairs(h.same) do if abs(q.x - px) < 1 and abs(q.z - pz) < 1 and (not q.dy or abs(q.dy - y0) < 1) then twin = true; break end end
    if not twin then
      if #list >= room then h.why = short; break end
      local q = E.copy(q0)
      q.x, q.z = floor(px * 100 + 0.5) / 100, floor(pz * 100 + 0.5) / 100
      local ok, why = E.check(ed, q)
      if not ok and why == "dig" and h.bd.layer == "floor" and y0 < -1.5 then ok = true end -- (a basement floor digs its own cells)
      if not ok then h.why = why; break end
      list[#list + 1] = { b = q.b, t = E.T(q), q = q, mx = q.mx }
    end
  end
  local parts = {}
  for id, n in pairs(cost) do parts[#parts + 1] = ("%d %s (HAVE %d)"):format(n * #list, costName(id), S.count(o, id)) end
  table.sort(parts)
  h.short = ("%d"):format(#list)
  h.label = ("ROW OF %d: %s"):format(#list, table.concat(parts, ", "))
  if h.why then h.short = ("%d - %s"):format(#list, Ed.why(h.why)); h.label = h.label .. "  -  STOPS: " .. Ed.why(h.why)
  elseif #list == 0 then h.why = "same"; h.short = "ALREADY BUILT"; h.label = "THOSE SPOTS HAVE ONE ALREADY" end
  h.plan = { list = list, name = "ROW", ok = true, row = true }
end
function M.updateRow(Ed, h) local x, z = groundAt(Ed, h.y, h.sx, h.sy); if x then M.planRow(Ed, h, x, z) end end

-- the row placed: one command, one undo step
function M.placeRow(Ed, f, h)
  local list = h.list
  if #list == 0 then Ed.result(f, false, h.why or "same"); return false end
  local after, base = {}, Ed.base
  for k, it in ipairs(list) do local p = E.copy(it.q); p.n = (base.seq or 0) + k; after[p.n] = p end
  local name = h.bd.name or h.ghost.p.b
  local dig = E.planDig(Ed.ed, list)
  local ok, w = E.run(Ed.ed, ("ROW OF %d %s"):format(#list, name), after, dig and { dig = dig } or nil)
  if Ed.result(f, ok, w, ("ROW OF %d %s"):format(#list, name)) then
    Ed.stats.placed = Ed.stats.placed + #list
    M.stats.rows, M.stats.rowPieces = M.stats.rows + 1, M.stats.rowPieces + #list
    if Ed.o.stats then Ed.o.stats.placed = (Ed.o.stats.placed or 0) + #list end
    pcall(function() local P = require("src.colosseum.plus.outpost.OutpostProgress"); P.event(Ed.o, "place", h.ghost.p.b, #list); P.event(Ed.o, "place", "any", #list) end)
    pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").push("built", name, E.last and E.last.need or {}, { n = #list, ref = h.bd.cardRef or h.bd.piece, scale = h.bd.scale or 1, sound = false }) end)
    M.recent(Ed, M.keyOf(Ed.current()))
  end
  return ok
end

-- ---- a hold ends ---------------------------------------------------------------------------------------------------------------------
function M.cancel(Ed, f, quiet)
  local h = M.hold
  M.hold = nil
  if not h then return end
  if h.kind == "box" and Ed.ed then Ed.ed.sel = h.sel0; Ed._selKey = nil end
  Ed.plan = nil
  M.stats.cancels = M.stats.cancels + 1
  if not quiet then sound(f, 0x25); Ed.say(h.kind == "row" and "ROW CANCELLED" or "CANCELLED", 1.2) end
end
function M.finish(Ed, f)
  local h = M.hold
  M.hold = nil
  if not h then return end
  if h.kind == "box" then
    if h.active then sound(f, 0x44); Ed.say(#Ed.ed.sel == 0 and "NOTHING IN THE BOX" or ("%d SELECTED"):format(#Ed.ed.sel)); return end
    if h.add then return M.toggleOne(Ed, f, h.n) end
    if h.n then Ed.stats.picks = Ed.stats.picks + 1; E.select(Ed.ed, h.n, "set"); sound(f, 0x44) else Ed.ed.sel = {} end
  elseif h.kind == "row" then
    Ed.plan = nil
    if h.active then return M.placeRow(Ed, f, h) end
    Ed.ghost = h.ghost
    return Ed.placeGhost(f)
  elseif h.kind == "pick" then return M.take(Ed, f) end
end
function M.toggleOne(Ed, f, n)
  if not n then Ed.say("NOTHING UNDER THE CROSSHAIR"); sound(f, 0x47); return false end
  E.select(Ed.ed, n, "toggle"); Ed._selKey = nil
  M.stats.toggles = M.stats.toggles + 1
  sound(f, 0x44); Ed.say(#Ed.ed.sel .. " SELECTED")
  return true
end

-- ---- 2. SAME PIECE: the piece under the crosshair into the hand ----------------------------------------------------------------------------
function M.take(Ed, f)
  local n = Ed.pickAt(Ed.cx or 0, Ed.cy or 0)
  local p = n and E.pieceAt(Ed.base, n)
  local bd = p and D.BUILD[p.b]
  if not bd then Ed.say("NOTHING UNDER THE CROSSHAIR"); sound(f, 0x47); return false end
  if bd.id == "claim" or bd.unique then Ed.say("ONLY ONE OF THOSE"); sound(f, 0x47); return false end
  local t = E.T(p)
  local cat, item = M.find(Ed, function(it)
    if it.b ~= p.b then return false end
    local q = it.preset
    return q and abs((q.sx or 1) - t.sx) < 0.02 and abs((q.sy or 1) - t.sy) < 0.02 and abs((q.sz or 1) - t.sz) < 0.02
  end)
  if not cat then cat, item = M.find(Ed, function(it) return it.b == p.b and not it.preset end) end
  Ed.bpPlace, Ed.plan = nil, nil
  if cat then Ed.cat, Ed.item = cat, item end
  Ed.mode = "place"
  local g = Ed.gt
  g.rx, g.ry, g.rz, g.sx, g.sy, g.sz = t.rx, t.ry, t.rz, t.sx, t.sy, t.sz
  M.hand = { b = p.b, name = bd.name, preset = { b = p.b, sx = t.sx, sy = t.sy, sz = t.sz }, mat = p.mat, col = p.col, mx = p.mx, cat = Ed.cat, item = Ed.item, key = p.b }
  M.stats.takes = M.stats.takes + 1
  sound(f, 0x44)
  Ed.say("IN HAND: " .. tostring(bd.name) .. " LIKE THIS ONE")
  return true
end

-- ---- 6. favourites + recent ------------------------------------------------------------------------------------------------------------------
function M.keyOf(it)
  if not it then return nil end
  if it.key then return it.key end
  if it.builder then return "+" .. it.builder .. (it.style and (":" .. it.style) or "") end
  if it.preset and it.preset.id then return "=" .. it.preset.id end
  return it.b
end
function M.find(Ed, fn)
  for c = 1, #D.CATS do for i, it in ipairs(Ed.items(c)) do if fn(it) then return c, i, it end end end
  return nil
end
function M.resolve(Ed, key) return M.find(Ed, function(it) return M.keyOf(it) == key end) end
local function ui(Ed) local o = Ed.o; if not o then return { fav = {}, rec = {} } end; o.ui = o.ui or {}; o.ui.fav, o.ui.rec = o.ui.fav or {}, o.ui.rec or {}; return o.ui end
M.ui = ui
local function dirty() pcall(function() local s = OP().store(); if s then s.dirty = true end end) end
function M.isFav(Ed, key)
  local u = Ed.o and Ed.o.ui
  if not (key and u and u.fav) then return false end
  for i, k in ipairs(u.fav) do if k == key then return i end end
  return false
end
function M.starOf(Ed, it) return M.ON and M.isFav(Ed, M.keyOf(it)) and true or nil end -- (the palette's cards)
function M.label(Ed, key)
  local _, _, it = M.resolve(Ed, key)
  if it then return it.name, it end
  if key:sub(1, 1) == "=" then for _, pr in ipairs(D.PRESETS) do if pr.id == key:sub(2) then return pr.name end end end
  return (D.BUILD[key] or {}).name or key
end
function M.toggleFav(Ed, f, key)
  if not key then return false end
  local fav = ui(Ed).fav
  local i = M.isFav(Ed, key)
  local name = M.label(Ed, key)
  if i then table.remove(fav, i); Ed.say("NOT A FAVOURITE ANY MORE: " .. name)
  elseif #fav >= M.FAV_MAX then sound(f, 0x47); Ed.say(M.FAV_MAX .. " FAVOURITES ALREADY: TAKE ONE OFF FIRST"); return false
  else fav[#fav + 1] = key; Ed.say("FAVOURITE: " .. name) end
  M.stats.favs = M.stats.favs + 1
  if Ed.palGrid then Ed.palGrid.dirty = true end
  M.fillFavs(Ed)
  sound(f, 0x44)
  dirty()
  return true
end
function M.recent(Ed, key)
  if not key then return end
  local rec = ui(Ed).rec
  if rec[1] == key then return end
  for i, k in ipairs(rec) do if k == key then table.remove(rec, i); break end end
  table.insert(rec, 1, key)
  while #rec > M.REC_MAX do rec[#rec] = nil end
end
-- the radial's FAVS page, filled when it opens and when a favourite changes
M.SLICES4 = {}
function M.fillFavs(Ed)
  local out = M.SLICES4
  for i = #out, 1, -1 do out[i] = nil end
  local u = ui(Ed)
  local function add(key, fav)
    local name, it = M.label(Ed, key)
    local bd = it and it.b and D.BUILD[it.b] or D.BUILD[key]
    local ref = bd and (bd.cardRef or bd.piece) or (key:sub(1, 5) == "+roof" and "outbuild3.roof_panel") or (key == "+arc" and "outbuild3.wall_stone") or nil
    out[#out + 1] = { name, "opad2_hand", key, fav = fav, ref = ref, scale = bd and bd.scale or 1 }
  end
  for _, k in ipairs(u.fav) do add(k, true) end
  local n = 0
  for _, k in ipairs(u.rec) do if n < M.REC_SHOW and not M.isFav(Ed, k) then n = n + 1; add(k, false) end end
  if #out == 0 then out[1] = { "PIECES", "opad_palette" } end
  return out
end
function M.inHand(Ed, f, key)
  local c, i, it = M.resolve(Ed, key)
  if not c then sound(f, 0x47); Ed.say("NONE TO PLACE NOW: " .. tostring(M.label(Ed, key)) .. " (CRAFT ONE FIRST)", 3); return false end
  Ed.cat = c
  Ed.pickItem(i)
  Ed.say("IN HAND: " .. tostring(it.name))
  return true
end
local function favPage(Ed) local r = Ed.radial; local p = r and Ed.PAGES[r.page or 1]; return p and p[2] == "SLICES4" end
M.favPage = favPage

-- ---- 5. hints: one fixed list per state (nothing is built while drawing) ------------------------------------------------------------------------
local LBRB, TRIG, STICKS = { "leftshoulder", "rightshoulder" }, { "triggerleft", "triggerright" }, { "leftstick", "rightstick" }
local TAIL = { { "y", "MORE" }, { "start", "PIECES" }, { "back", "MODE" }, { STICKS, "UNDO / REDO" } }
local function L(t) for _, e in ipairs(TAIL) do t[#t + 1] = e end; return t end
M.HINTS = {
  place = L { { "a", "PLACE  (HOLD: ROW)" }, { "x", "SAME PIECE  (HOLD: MOVE IT)" }, { "dplr", "TURN" }, { "dpud", "LEVEL" }, { LBRB, "TAB" }, { TRIG, "ZOOM  (HELD: TILT, ROLL ..)" } },
  select = L { { "a", "SELECT  (HOLD: BOX)" }, { "x", "SAME PIECE  (HOLD: MOVE IT)" }, { TRIG, "+ A: ADD ONE" }, { "dpud", "LEVEL" } },
  selected = L { { "a", "SELECT  (HOLD: BOX)" }, { TRIG, "+ A: ADD / REMOVE" }, { "x", "DELETE" }, { "dplr", "TURN" }, { "dpud", "RAISE / LOWER" }, { "b", "CLEAR" } },
  multi = L { { "a", "ADD / REMOVE  (HOLD: BOX)" }, { "x", "DELETE" }, { "dplr", "TURN" }, { "dpud", "RAISE / LOWER" }, { "b", "CLEAR" } },
  dig = L { { "a", "DIG / FILL" }, { "dpud", "LEVEL" }, { TRIG, "ZOOM" }, { "b", "LEAVE" } },
  modLT = { { LBRB, "TILT" }, { "x", "SAME PIECE" }, { "y", "FAVOURITES" } },
  modRT = { { LBRB, "ROLL" }, { "x", "SAME PIECE" }, { "y", "FAVOURITES" } },
  selLT = { { "a", "ADD / REMOVE  (HOLD: BOX)" }, { LBRB, "TILT" }, { "x", "SAME PIECE" }, { "y", "FAVOURITES" } },
  selRT = { { "a", "ADD / REMOVE  (HOLD: BOX)" }, { LBRB, "ROLL" }, { "x", "SAME PIECE" }, { "y", "FAVOURITES" } },
  row = { { "ls", "MOVE: LONGER ROW" }, { "a", "LET GO: BUILD IT" }, { "b", "CANCEL" } },
  box = { { "ls", "MOVE: BIGGER BOX" }, { "a", "LET GO: SELECT" }, { "b", "CANCEL" } },
  grab = { { "ls", "MOVE IT" }, { "a", "DROP" }, { "dplr", "TURN" }, { "b", "PUT BACK" } },
  bp = { { "ls", "MOVE" }, { "a", "STAMP" }, { "dplr", "TURN" }, { "x", "MIRROR" }, { LBRB, "BLUEPRINT" }, { "b", "CANCEL" } },
  field = { { "dplr", "-/+ STEP" }, { "dpud", "x10" }, { "a", "SET" }, { "b", "CANCEL" } },
  radial = { { "ls", "AIM" }, { "a", "PICK" }, { LBRB, "PAGE" }, { "b", "CLOSE" } },
  favs = { { "ls", "AIM" }, { "a", "IN HAND" }, { "x", "FAVOURITE ON / OFF" }, { LBRB, "PAGE" }, { "b", "CLOSE" } },
  palette = { { "dpad", "PICK" }, { LBRB, "TAB" }, { "a", "TAKE IT" }, { "x", "FAVOURITE" }, { "start", "PANEL" }, { "b", "BACK" } },
  panel = { { "dpad", "MOVE" }, { "a", "PRESS" }, { LBRB, "SECTION" }, { "rs", "SCROLL" }, { "b", "BACK" } },
  help = { { "x", "HINTS ON / OFF" }, { "b", "CLOSE" } },
}
function M.state(Ed)
  if M.help then return "help" end
  if Ed.field and Ed.field.pad then return "field" end
  if Ed.radial then return favPage(Ed) and "favs" or "radial" end
  if Ed.palFocus then return "palette" end
  if Ed.panFocus then return "panel" end
  local h = M.hold
  if h and h.kind ~= "pick" then return h.kind end
  if Ed.grab then return "grab" end
  if Ed.bpPlace then return "bp" end
  if M.modNow then
    if Ed.mode == "select" then return M.modNow == "lt" and "selLT" or "selRT" end
    return M.modNow == "lt" and "modLT" or "modRT"
  end
  if Ed.mode == "dig" then return "dig" end
  if Ed.mode == "place" then return "place" end
  if Ed.padMulti then return "multi" end
  return #Ed.ed.sel > 0 and "selected" or "select"
end
-- the PHYSICAL button that makes a function (the player's own mapping, front/Remap13)
function M.phys(b)
  local R = package.loaded["src.colosseum.front.Remap13"]
  local t = R and R.t
  return t and not t.padIdentity and t.padOf[b] or b
end
local mapped, mappedOf = {}, nil
function M.prompts(Ed)
  local R = package.loaded["src.colosseum.front.Remap13"]
  local t = R and R.t or false
  if mappedOf ~= t then mapped, mappedOf = {}, t end
  local st = M.state(Ed)
  local out = mapped[st]
  if out then return out end
  out = {}
  for i, e in ipairs(M.HINTS[st]) do
    local g = {}
    if type(e[1]) == "table" then for k, b in ipairs(e[1]) do g[k] = M.phys(b) end else g[1] = M.phys(e[1]) end
    out[i] = { g, e[2] }
  end
  mapped[st] = out
  return out
end
function M.hintsOff(Ed) local u = M.ON and Ed.o and Ed.o.ui; return (u and u.hints == false) or false end
function M.setHints(Ed, f, on) local u = ui(Ed); if on then u.hints = nil else u.hints = false end; dirty(); sound(f, 0x44); Ed.say(on and "HINTS ON" or "HINTS OFF") end

function M.touchHint(Ed)
  if M.hold and M.hold.active then return "TOUCH: let go to finish   a second finger cancels" end
  if Ed.mode == "place" then return "TOUCH: tap = place   hold, then drag = a row   1 finger turns the view   2 fingers pan / pinch zoom / twist   SAME = this piece   HELP for all" end
  if Ed.mode == "select" then return "TOUCH: tap = select   hold, then drag = a box   hold on a piece = add / remove   drag the selection to move it   2 fingers pan / zoom / twist   HELP for all" end
  return "TOUCH: tap = dig / fill   1 finger turns the view   2 fingers pan / pinch zoom / twist   HELP for all"
end

-- the hints' row: one line when it fits at a readable size, else two (measured once per list, size and pad)
local lay = {}
local function measure(list, fam, sc, w, k)
  local okF, font = pcall(OP().uiFont, max(9, floor(12 * sc * k)))
  if not okF or not font then font = love.graphics.getFont() end
  local s = 17 * sc * k
  local names = P1.NAMES[fam] or P1.NAMES.xbox
  local ws, tot = {}, 0
  for i, p in ipairs(list) do
    local x = 0
    for _, g in ipairs(p[1]) do local t = names[g]; x = x + ((t and max(s * 1.3, font:getWidth(t) + s * 0.5)) or s) + 3 * sc * k end
    x = x + font:getWidth(p[2]) + 13 * sc * k
    ws[i] = x; tot = tot + x
  end
  return ws, tot, s, font
end
function M.layHints(list, fam, sc, w)
  local l = lay
  if l.list == list and l.fam == fam and l.sc == sc and l.w == w then return l end
  l = { list = list, fam = fam, sc = sc, w = w, k = 1, cut = #list }
  l.ws, l.tot, l.s, l.font = measure(list, fam, sc, w, 1)
  if l.tot > w * 1.12 then
    -- two rows: cut where the halves are nearest
    local acc, best = 0, nil
    for i = 1, #list - 1 do acc = acc + l.ws[i]; local m = max(acc, l.tot - acc); if not best or m < best then best, l.cut = m, i end end
    if best and best > w then l.k = max(0.6, w / best); l.ws, l.tot, l.s, l.font = measure(list, fam, sc, w, l.k) end
  elseif l.tot > w then l.k = w / l.tot; l.ws, l.tot, l.s, l.font = measure(list, fam, sc, w, l.k) end
  lay = l
  return l
end
function M.drawPrompts(Ed, sc, x0, y0, w)
  local G = love.graphics
  local list, fam = M.prompts(Ed), P1.family()
  local l = M.layHints(list, fam, sc, w)
  local two = l.cut < #list
  local x, y = x0, two and y0 - 9 * sc or y0
  for i, p in ipairs(list) do
    if two and i == l.cut + 1 then x, y = x0, y0 + 9.5 * sc end
    local gx = x
    for _, g in ipairs(p[1]) do gx = gx + P1.glyph(G, fam, g, gx, y, l.s, l.font) + 3 * sc * l.k end
    G.setFont(l.font); G.setColor(0.92, 0.92, 0.86, 1)
    G.print(p[2], floor(gx), floor(y - l.font:getHeight() / 2))
    x = x + l.ws[i]
  end
  P1.stats.prompts = P1.stats.prompts + 1
  P1.lastPrompts, P1.lastFamily = list, fam
end

-- the HELP sheet: every button (the pad's own glyphs), or what the fingers / the keyboard do
M.HELP = {
  { "a", "place, select, dig, drop" }, { "a", "HOLD + move, PLACE: lay a row" }, { "a", "HOLD + move, SELECT: box select" },
  { "b", "cancel, clear the selection, twice: leave" }, { "x", "same piece as the one under the crosshair" }, { "x", "HOLD: pick it up and move it" },
  { "x", "with a selection: delete it" }, { "y", "radial menu: edit, tools, more, favourites" }, { "dplr", "turn" }, { "dpud", "raise / lower the selection, or the level" },
  { LBRB, "piece tabs (a blueprint: the next one)" }, { TRIG, "zoom" },
  { { "triggerleft", "leftshoulder", "rightshoulder" }, "tilt" }, { { "triggerright", "leftshoulder", "rightshoulder" }, "roll" },
  { { "triggerleft", "a" }, "SELECT: add / remove one (hold: the box adds)" }, { { "triggerleft", "x" }, "same piece, in every mode" }, { { "triggerleft", "y" }, "favourites + last built" },
  { "ls", "move the crosshair" }, { "rs", "turn the camera" }, { "leftstick", "undo" }, { "rightstick", "redo" },
  { "start", "pieces; again: the panel" }, { "back", "place / select / dig" }, { "x", "on a palette card: favourite" },
}
M.HELP_TOUCH = { "TAP: place, select or dig.", "HOLD, THEN DRAG in PLACE: lay a row of pieces. Let go to build it.", "HOLD, THEN DRAG in SELECT: a box that adds what it touches.",
  "HOLD AND LET GO on a piece in SELECT: add it or take it out.", "DRAG the selection to move it. DRAG anywhere else: turn the camera.", "TWO FINGERS: pan, pinch to zoom, twist to turn. A second finger also cancels a row or a box.",
  "SAME: the piece under the crosshair, just like that one, in your hand.", "HOLD A PIECE'S CARD: favourite. RADIAL, FAVS: favourites and the last pieces built." }

-- ---- pad presses ------------------------------------------------------------------------------------------------------------------------------------
function M.press(Ed, f, b, old)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return old(f, b) end end
  if M.help then
    if b == "x" then M.setHints(Ed, f, M.hintsOff(Ed)) elseif b == "b" or b == "a" or b == "y" or b == "start" then M.help = nil; sound(f, 0x25) end
    return true
  end
  if M.hold then if b == "b" then M.cancel(Ed, f) end; return true end -- (a hold in hand: only B does something)
  if Ed.field and Ed.field.pad then return old(f, b) end
  if Ed.radial then
    if b == "x" and favPage(Ed) then
      Ed.pad, Ed.touchMode = true, false
      local s = Ed.slices()[Ed.radial.sel or 1]
      if s and s[2] == "opad2_hand" then M.toggleFav(Ed, f, s[3]); Ed.radial.sel = min(Ed.radial.sel or 1, #M.SLICES4) end
      return true
    end
    return old(f, b)
  end
  if Ed.palFocus then
    if b == "x" then Ed.pad, Ed.touchMode = true, false; M.toggleFav(Ed, f, M.keyOf(Ed.items()[Ed.item])); return true end
    return old(f, b)
  end
  if Ed.panFocus then return old(f, b) end
  -- the VIEW
  local mod = M.mod()
  if mod and not Ed.bpPlace and not Ed.grab then
    if b == "leftshoulder" or b == "rightshoulder" then
      M.chord(Ed); Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil
      return Ed.cmd(f, mod == "lt" and "tilt" or "roll", b == "leftshoulder" and -1 or 1)
    elseif b == "x" then M.chord(Ed); Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil; return M.take(Ed, f)
    elseif b == "y" then M.chord(Ed); Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil; return M.openFavs(Ed, "pad") end
  end
  if Ed.grab or Ed.bpPlace then return old(f, b) end
  if b == "back" then -- the mode button passes through DIG, which goes down to a basement level: passing on without digging comes back up
    local ed, was = Ed.ed, Ed.mode
    local lv, n = ed.level, E.stats.commands
    local r = old(f, b)
    if was ~= "dig" and Ed.mode == "dig" and lv >= 0 and ed.level < 0 then M.dig0 = { lv = lv, at = ed.level, n = n }
    elseif was == "dig" and Ed.mode ~= "dig" then
      local d0 = M.dig0
      M.dig0 = nil
      if d0 and d0.n == n and ed.level == d0.at then Ed.cmd(f, "level", d0.lv - ed.level); Ed.say("MODE: " .. Ed.mode:upper()) end
    end
    return r
  end
  if b == "a" and Ed.mode == "select" then
    local add = mod ~= nil or Ed.padMulti == true
    if mod then M.chord(Ed) end
    Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil
    if M.down("a") and M.startBox(Ed, f, "pad", Ed.cx or 0, Ed.cy or 0, add) then return true end
    if add then return M.toggleOne(Ed, f, (Ed.pickAt(Ed.cx or 0, Ed.cy or 0))) end
    return old(f, b)
  elseif b == "a" and Ed.mode == "place" then
    local it = Ed.current()
    if it and it.b and M.down("a") then
      Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil
      if M.startRow(Ed, f, "pad", Ed.cx or 0, Ed.cy or 0) then return true end
    end
    return old(f, b)
  elseif b == "x" and not (Ed.mode == "select" and #Ed.ed.sel > 0) then
    Ed.pad, Ed.touchMode, Ed.padExitT = true, false, nil
    if M.down("x") then M.hold = { kind = "pick", via = "pad", t = 0, mode = Ed.mode }; return true end
    return M.take(Ed, f)
  end
  return old(f, b)
end
function M.openFavs(Ed, via)
  Ed.openRadial(via)
  for i, p in ipairs(Ed.PAGES) do if p[2] == "SLICES4" then Ed.radial.page, Ed.radial.sel = i, 1 end end
  return true
end

-- ---- per frame (after the editor's own tick) --------------------------------------------------------------------------------------------------------------
function M.tick(Ed, f, dt)
  local z = M.z
  if z.back then -- (the zoom a chord's trigger made on the way in, undone smoothly)
    local c = Ed.cam
    c.dist = c.dist + (z.back - c.dist) * min(1, dt * 10)
    if abs(z.back - c.dist) < 0.2 then c.dist = z.back; z.back = nil end
  end
  -- touch: a finger held still = a box / a row; held on a card = favourite
  local dr = Ed.drag
  if dr and dr.kind == "pending" and dr.id ~= "mouse" and not M.hold and not Ed.bpPlace and not Ed.radial then
    dr.p2t = (dr.p2t or 0) + dt
    if dr.p2t >= M.TOUCH_S and not dr.p2no then
      dr.p2no = true
      local okS
      if Ed.mode == "select" then
        local n = Ed.pickAt(dr.x0, dr.y0)
        if not (n and E.isSel(Ed.ed, n) and #Ed.ed.sel > 1) then okS = M.startBox(Ed, f, "touch", dr.x0, dr.y0, true) end
      elseif Ed.mode == "place" then local it = Ed.current(); okS = it and it.b and M.startRow(Ed, f, "touch", dr.x0, dr.y0) end
      if okS then dr.kind = "p2hold"; M.hold.t = M.HOLD_S; sound(f, 0x23) end
    end
  end
  local pd = Ed.palDrag and Ed.palGrid and Ed.palGrid.drag
  if pd and pd.card and not pd.moved and pd.id ~= "mouse" then
    pd.p2t = (pd.p2t or 0) + dt
    if pd.p2t >= M.CARD_S then pd.moved = true; M.toggleFav(Ed, f, M.keyOf(Ed.items()[pd.card])) end
  end
  local h = M.hold
  if not h then return end
  h.t = h.t + dt
  if Ed.mode ~= h.mode or Ed.radial or Ed.bpPlace then return M.cancel(Ed, f, true) end
  if h.via == "touch" then
    if not (dr and dr.kind == "p2hold") then return M.cancel(Ed, f, true) end
    h.sx, h.sy = dr.sx or h.sx, dr.sy or h.sy
  else
    h.sx, h.sy = Ed.cx, Ed.cy
    if not M.down(h.kind == "pick" and "x" or "a") then return M.finish(Ed, f) end
  end
  if h.kind == "pick" then if h.t >= M.PICK_S then M.hold = nil; P1.pickUp(Ed, f) end; return end
  if h.t >= M.HOLD_S then if h.kind == "box" then M.updateBox(Ed, h) else M.updateRow(Ed, h) end end
  if h.kind == "row" then
    if h.active then Ed.ghost, Ed.plan = nil, h.plan else Ed.ghost, Ed.plan = h.ghost, nil end
  end
  if h.active and h.label then Ed.msgText, Ed.msgT = h.label, 0.2 end
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------------------------------------------
local quad = {}
local COL_LBL = { 1, 0.95, 0.6, 1 }
local LBL = { scale = 1, color = COL_LBL }
function M.star(G, x, y, r)
  local p = M._star
  if not p then p = {}; for i = 0, 9 do local a = -math.pi / 2 + i * math.pi / 5; local k = i % 2 == 0 and 1 or 0.45; p[#p + 1] = cos(a) * k; p[#p + 1] = sin(a) * k end; M._star = p end
  G.push(); G.translate(x, y); G.scale(r, r)
  for i = 1, 10 do -- (a fan of triangles from the middle: a star is not convex)
    local j = i % 10 + 1
    G.polygon("fill", 0, 0, p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2])
  end
  G.pop()
end
function M.draw(Ed, f, Lay, sc)
  local G = love.graphics
  local h = M.hold
  if not ((h and h.active) or M.help or (Ed.radial and favPage(Ed))) then return end
  G.push("all")
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local v = Lay.view
  if h and h.active then
    local pl, pr = Ed.panels and Ed.panels[1], Ed.panels and Ed.panels[2]
    local x0, x1 = pl and (pl[1] + pl[3]) or v.x, pr and pr[1] or (v.x + v.w)
    local y0, y1 = pl and pl[2] or v.y, pl and (pl[2] + pl[4]) or (v.y + v.h)
    G.setScissor(x0, y0, max(1, x1 - x0), max(1, y1 - y0))
    if h.kind == "box" then
      local n = 0
      for i = 1, 4 do
        local u, w = (i == 2 or i == 3) and h.u or 0, (i >= 3) and h.v or 0
        local sx, sy = Ed.proj(h.x + h.rx * u + h.fx * w, h.y, h.z + h.rz * u + h.fz * w)
        if sx then quad[i * 2 - 1], quad[i * 2] = sx, sy; n = n + 1 end
      end
      if n == 4 then
        G.setColor(1, 0.9, 0.4, 0.2); G.polygon("fill", quad)
        G.setLineWidth(3); G.setColor(1, 0.9, 0.4, 0.95); G.polygon("line", quad)
      end
    end
    LBL.scale = sc * 1.1
    Sk.text(f, h.kind == "row" and h.short or h.label, (h.sx or 0) + 18 * sc, (h.sy or 0) + 10 * sc, LBL)
    G.setScissor()
  end
  if Ed.radial and favPage(Ed) then
    local rects, cx, cy = Ed.radialRects(Lay, sc)
    local Cards = require("src.colosseum.plus.outpost.OutpostCards")
    local s = 46 * sc
    for i, sl in ipairs(M.SLICES4) do
      local r = rects[i]
      if r then
        local mx, ty = r[1] + r[3] / 2, r[2] - s + 4 * sc
        local c = sl.ref and Cards.thumb(f, sl.ref, sl.scale, s, false, false)
        if c then G.setColor(1, 1, 1, 1); G.draw(c, mx - s / 2, ty, 0, s / c:getWidth(), s / c:getHeight()) end
        if sl.fav then G.setColor(1, 0.86, 0.35, 1); M.star(G, r[1] + 7 * sc, r[2] + 2 * sc, 7 * sc) end
      end
    end
    local cur = M.SLICES4[Ed.radial.sel or 1]
    if cur and cur[2] == "opad2_hand" then Sk.text(f, cur[1], cx - 150 * sc, cy + 24 * sc, { scale = sc, align = "center", w = 300 * sc, color = Sk.COL.text, fit = true }) end -- (its whole name: the ring's buttons cut long ones)
    if M.SLICES4[1][2] ~= "opad2_hand" then Sk.text(f, "NO FAVOURITES YET: PIECES, THEN X ON A CARD (TOUCH: HOLD IT)", cx - 170 * sc, cy + 24 * sc, { scale = sc * 0.8, align = "center", w = 340 * sc, color = Sk.COL.text }) end
  end
  if M.help then M.drawHelp(Ed, f, Lay, sc, G, Sk) end
  G.pop()
end
function M.drawHelp(Ed, f, Lay, sc, G, Sk)
  local v = Lay.view
  local w, h = min(v.w - 16, 900 * sc), min(v.h - 16, 430 * sc)
  local k = min(sc, w / 900, h / 430)
  local x, y = v.x + (v.w - w) / 2, v.y + (v.h - h) / 2
  G.setColor(0, 0, 0, 0.55); G.rectangle("fill", v.x, v.y, v.w, v.h); G.setColor(1, 1, 1, 1)
  Sk.window(f, x, y, w, h)
  local off = M.hintsOff(Ed)
  local touch = Ed.touchMode
  Sk.text(f, touch and "BUILDING BY TOUCH" or (Ed.pad and "BUILDING WITH A CONTROLLER" or "BUILDING WITH MOUSE AND KEYBOARD"), x + 16 * k, y + 12 * k, { scale = k * 1.1, color = Sk.COL.gold })
  if touch or not Ed.pad then
    local ty = y + 48 * k
    for _, l in ipairs(touch and M.HELP_TOUCH or Ed.HOTKEYS) do
      for _, wl in ipairs(Sk.wrap(f, l, w - 40 * k, k * 0.95)) do Sk.text(f, wl, x + 20 * k, ty, { scale = k * 0.95 }); ty = ty + Sk.lineH(f, k * 0.95) + 2 * k end
      ty = ty + 6 * k
    end
  else
    local rows = math.ceil(#M.HELP / 2)
    local rh = (h - 96 * k) / rows
    local s = min(22 * k, rh * 0.86)
    local okF, font = pcall(OP().uiFont, max(8, floor(12 * k)))
    if not okF or not font then font = G.getFont() end
    local fam = P1.family()
    for i, e in ipairs(M.HELP) do
      local col, row = i > rows and 1 or 0, (i - 1) % rows
      local gx, gy = x + 18 * k + col * (w / 2 - 8 * k), y + 50 * k + (row + 0.5) * rh
      local gs = e[1]
      if type(gs) ~= "table" then gx = gx + P1.glyph(G, fam, M.phys(gs), gx, gy, s, font) + 4 * k
      else for j, b in ipairs(gs) do
        if j == 2 and M.PLUS[gs[1]] and gs[2] ~= "triggerright" then G.setFont(font); G.setColor(1, 1, 1, 1); G.print("+", floor(gx), floor(gy - font:getHeight() / 2)); gx = gx + 11 * k end
        gx = gx + P1.glyph(G, fam, M.phys(b), gx, gy, s, font) + 4 * k
      end end
      Sk.text(f, e[2], gx + 4 * k, gy - Sk.lineH(f, k * 0.85) / 2, { scale = k * 0.85, w = x + (col + 1) * w / 2 - gx - 8 * k, fit = true })
    end
  end
  local bw, bh = 200 * k, max(30 * k, touch and 34 or 0)
  local by = y + h - bh - 10 * k
  M.helpHint = Sk.button(f, x + 16 * k, by, bw, bh, off and "HINTS: OFF" or "HINTS: ON", k * 0.95, not off)
  M.helpClose = Sk.button(f, x + w - bw - 16 * k, by, bw, bh, "CLOSE", k * 0.95, false)
  if Ed.pad and not touch then
    local okF, font = pcall(OP().uiFont, max(8, floor(12 * k))); if not okF or not font then font = G.getFont() end
    P1.glyph(G, P1.family(), M.phys("x"), x + 22 * k + bw, by + bh / 2, 20 * k, font)
    P1.glyph(G, P1.family(), M.phys("b"), x + w - bw - 44 * k, by + bh / 2, 20 * k, font)
  end
end
M.PLUS = { triggerleft = true, triggerright = true }

-- ---- the commands (radial, top bar, keys) -----------------------------------------------------------------------------------------------------------------------------
function M.cmd(Ed, f, id, arg)
  if id == "opad2_take" then return M.take(Ed, f)
  elseif id == "opad2_hand" then return M.inHand(Ed, f, arg)
  elseif id == "opad2_help" then Ed.radial, Ed.palFocus, Ed.panFocus = nil, nil, nil; M.help = not M.help or nil; sound(f, 0x44); return true
  elseif id == "opad2_fav" then return M.toggleFav(Ed, f, M.keyOf(Ed.items()[Ed.item])) end
  return false
end

local function inR(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end

function M.install(Ed)
  if Ed._opad2 then return end
  Ed._opad2 = true
  Ed.SLICES4 = M.SLICES4
  if M.ON then
    Ed.PAGES[#Ed.PAGES + 1] = { "FAVS", "SLICES4" }
    if Ed.SLICES3 then Ed.SLICES3[#Ed.SLICES3 + 1] = { "HELP", "opad2_help" } end
    M.fillFavs(Ed)
  end
  local o = {}
  for _, k in ipairs({ "cmd", "padPress", "tick", "draw", "close", "open", "current", "pickItem", "ghostFor", "updateGhost", "placeGhost", "openRadial", "press", "released", "key" }) do o[k] = Ed[k] end
  Ed.cmd = function(f, id, arg) if type(id) == "string" and id:sub(1, 6) == "opad2_" then return M.cmd(Ed, f, id, arg) end; return o.cmd(f, id, arg) end
  Ed.padPress = function(f, b) if not (M.ON and P1.ON) then return o.padPress(f, b) end; return M.press(Ed, f, b, o.padPress) end
  Ed.tick = function(f, dt)
    local r = o.tick(f, dt)
    if M.ON and Ed.on then local ok, e = pcall(M.tick, Ed, f, dt); if not ok then M.lastError = tostring(e); M.hold = nil end end
    return r
  end
  Ed.draw = function(f, Lay, sc)
    local r = o.draw(f, Lay, sc)
    if M.ON and Ed.on then local ok, e = pcall(M.draw, Ed, f, Lay, sc); if not ok then M.lastError = tostring(e) end end
    return r
  end
  local function reset() M.hold, M.hand, M.help, M.modNow, M.z = nil, nil, nil, nil, { t = 0 } end
  Ed.close = function(...) if M.hold then M.cancel(Ed, Ed.f, true) end; reset(); return o.close(...) end
  Ed.open = function(...) reset(); return o.open(...) end
  -- the hand: a piece taken by SAME PIECE stands in for the palette's card until another one is picked
  Ed.current = function()
    local h = M.hand
    if h then if M.ON and h.cat == Ed.cat and h.item == Ed.item then return h end; M.hand = nil end
    return o.current()
  end
  Ed.pickItem = function(i) if M.hand then M.hand = nil; if Ed.gt then Ed.gt.rx, Ed.gt.rz = 0, 0 end end; return o.pickItem(i) end -- (its tilt goes with it)
  Ed.ghostFor = function(hit, it)
    local g, ok, why = o.ghostFor(hit, it)
    if g and it and it == M.hand then g.mat, g.col, g.mx = it.mat, it.col, it.mx end
    return g, ok, why
  end
  Ed.updateGhost = function(sx, sy) if M.hold and M.hold.kind == "row" then return end; return o.updateGhost(sx, sy) end -- (the tick shows the row)
  Ed.placeGhost = function(f)
    local it = M.ON and not Ed.bpPlace and Ed.current() or nil
    local r = o.placeGhost(f)
    if r and it then M.recent(Ed, M.keyOf(it)) end
    return r
  end
  Ed.openRadial = function(via) if M.ON then M.fillFavs(Ed) end; return o.openRadial(via) end
  Ed.press = function(f, id, x, y)
    if M.ON and M.help then
      if inR(M.helpHint, x, y) then M.setHints(Ed, f, M.hintsOff(Ed)) else M.help = nil; sound(f, 0x25) end
      return true
    end
    return o.press(f, id, x, y)
  end
  Ed.released = function(f, id, x, y)
    local dr = Ed.drag
    local mine = M.hold and M.hold.via == "touch" and dr and dr.kind == "p2hold" and dr.id == id
    local r = o.released(f, id, x, y)
    if mine then M.finish(Ed, f) end
    return r
  end
  Ed.key = function(f, k)
    if M.ON then
      local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]
      if not (K and K.active()) then
        if M.help then M.help = nil; return true end
        if M.hold then if k == "escape" then M.cancel(Ed, f) end; return true end
        if not Ed.field and (k == "v" or k == "n") then
          local okC, c = pcall(function() return love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui") end)
          if not (okC and c) then Ed.pad, Ed.touchMode = false, false; Ed.cmd(f, k == "v" and "opad2_take" or "opad2_fav"); return true end
        end
      end
    end
    return o.key(f, k)
  end
  -- the hints
  local pr, dp = P1.prompts, P1.drawPrompts
  P1.prompts = function(E2) if M.ON and E2 == Ed then return M.prompts(E2) end; return pr(E2) end
  P1.drawPrompts = function(E2, f, Lay, sc, x0, y0, w)
    if not M.ON then return dp(E2, f, Lay, sc, x0, y0, w) end
    if not M.hintsOff(E2) then return M.drawPrompts(E2, sc, x0, y0, w) end
  end
end

return M
