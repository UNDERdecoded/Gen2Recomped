-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 10 (user, phone: "the bottom-left POKeMON and tool chips sit under the touch stick"): where
-- the field's two HUD chips go (outpost/OutpostThrow's POKeMON chip above, outpost/OutpostTools' tool chip below).
--   * no touch controls: the old place, bottom left (unchanged on desktop / pad);
--   * touch controls up: the chips stack just ABOVE the control stick's touch zone (its art + the pad's touch slop), under
--     the THROW button (which sits under L since build7); when that gap is too small (a big stick, a moved L, portrait)
--     they stand to the RIGHT of the stick instead, clear of the + pad; read from the player's own saved touch layout
--     (front/TouchLayout13, the + profile), so a moved stick moves the chips with it.
-- -- build10

local M = {}
M.ON = true -- build10: false = the old bottom-left place on every device
M.last = nil -- the last placement (tests / logs): { mode = "above" | "right" | "old", ... }

local function touchLayout()
  local okC, CI = pcall(require, "src.colosseum.ColoInput9")
  if not (okC and CI.touchUi and CI.touchUi()) then return nil end
  local ok, lay = pcall(function()
    local TL = require("src.colosseum.front.TouchLayout13")
    local okS, ox, oy, sw, sh = pcall(function() return require("src.core.SafeArea").rect() end)
    if not (okS and sw and sw > 0) then ox, oy = 0, 0; sw, sh = love.graphics.getDimensions() end
    return TL.layout((TL.profile(TL.doc(), "plus")), ox, oy, sw, sh)
  end)
  return ok and lay or nil
end
M.touchLayout = touchLayout

-- a control's touch zone (art * the pad's slop, as Touch13 hit-tests it)
local SLOP = 1.2
local function zone(c)
  if not c or c.hidden then return nil end
  local w, h = c.w * SLOP, c.h * SLOP
  return { c.cx - w / 2, c.cy - h / 2, w, h }
end
M.zone = zone
local function overlap(a, b) return a and b and a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4] end
M.overlap = overlap

-- the two chips' rects for chip size w x h -> throwChip { x, y, w, h }, toolChip { x, y, w, h }
-- lay (optional) = a TouchLayout13.layout result (tests); throwBtn (optional) = the THROW button's rect
function M.chips(L, sc, w, h, lay, throwBtn)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local oldT, oldU = { vx + 12 * sc, vy + vh - 190 * sc, w, h }, { vx + 12 * sc, vy + vh - 150 * sc, w, h }
  if not M.ON then M.last = { mode = "old" }; return oldT, oldU end
  lay = lay or touchLayout()
  local st = lay and zone(lay.stick)
  if not st then M.last = { mode = "old" }; return oldT, oldU end
  local gap = math.floor(5 * sc)
  local stackH = h * 2 + gap
  -- what sits above the stick on the left: THROW (under L), L itself
  local topLimit = vy + 4
  for _, r in ipairs({ throwBtn or false, zone(lay.l) or false }) do if r then topLimit = math.max(topLimit, r[2] + r[4] + 4) end end
  if not throwBtn then
    local okT, Th = pcall(require, "src.colosseum.plus.outpost.OutpostThrow")
    local tsc = okT and Th.hudSc or sc -- hud3: THROW's own (uncompacted) scale
    local tr = okT and Th.underL and Th.underL(96 * tsc, 54 * tsc)
    if tr then topLimit = math.max(topLimit, tr[2] + tr[4] + 4) end
  end
  local x = math.max(vx + 8 * sc, math.min(st[1], vx + vw - w - 8))
  local yBot = st[2] - 6 -- the tool chip's bottom
  if yBot - stackH >= topLimit then
    local t, u = { x, yBot - stackH, w, h }, { x, yBot - h, w, h }
    if not (overlap(t, zone(lay.dpad)) or overlap(u, zone(lay.dpad))) then
      M.last = { mode = "above", stick = st, top = topLimit }
      return t, u
    end
  end
  -- to the right of the stick, its centre height, clear of the + pad (moved up over it when they meet)
  local rx = st[1] + st[3] + 8
  local ry = st[2] + st[4] / 2 - stackH / 2
  local dp = zone(lay.dpad)
  local t, u = { rx, ry, w, h }, { rx, ry + h + gap, w, h }
  if dp and (overlap(t, dp) or overlap(u, dp)) then ry = math.max(topLimit, dp[2] - 6 - stackH); t, u = { rx, ry, w, h }, { rx, ry + h + gap, w, h } end
  -- hud2 (portrait: the chips beside the stick sat under A / X and ran off the right edge, and a tap on A hit the chip):
  -- "right" only when it is clear of EVERY touch control and inside the view; else the lowest clear spot (nearest the
  -- thumbs) in a right-aligned or a left-aligned column, above the controls
  local obst = M.obstacles(lay, throwBtn, sc)
  if M.clear(t, u, obst, vx, vy, vw, vh) then
    M.last = { mode = "right", stick = st, top = topLimit }
    return t, u
  end
  local best
  for _, cx in ipairs({ vx + vw - w - 8 * sc, vx + 8 * sc }) do
    local y = vy + vh - stackH - 8 * sc
    local yMin = vy + vh * 0.2 -- (clear of the weather / OUTPOST chips at the top)
    while y >= yMin do
      local a, b = { cx, y, w, h }, { cx, y + h + gap, w, h }
      if M.clear(a, b, obst, vx, vy, vw, vh) then
        if not best or y > best[1][2] then best = { a, b } end
        break
      end
      y = y - 4
    end
  end
  if best then
    M.last = { mode = "clear", stick = st, top = topLimit }
    return best[1], best[2]
  end
  M.last = { mode = "right", stick = st, top = topLimit, blocked = true }
  return t, u
end

-- hud2: what the chips must not cover: every shown touch control's touch zone, the THROW button, the OUTPOST chip, the
-- ROOM SIZE chip (outpost/OutpostDoor14, BUILD-14), with a small margin
function M.obstacles(lay, throwBtn, sc, noMenuChip) -- hud3: noMenuChip = the OUTPOST chip's own search (not its own last rect)
  local m = 4 * (sc or 1)
  local out = {}
  local function add(r) if r then out[#out + 1] = { r[1] - m, r[2] - m, r[3] + 2 * m, r[4] + 2 * m } end end
  local okT, TL = pcall(require, "src.colosseum.front.TouchLayout13")
  for _, name in ipairs(okT and TL.CONTROLS or {}) do add(zone(lay and lay[name])) end
  if throwBtn then add(throwBtn) else
    local okH, Th = pcall(require, "src.colosseum.plus.outpost.OutpostThrow")
    local tsc = (okH and type(Th) == "table" and Th.hudSc) or sc or 1 -- hud3: THROW's own (uncompacted) scale
    if okH and Th.underL then add(Th.underL(96 * tsc, 54 * tsc)) end
  end
  local Menu = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]; if Menu and not noMenuChip then add(Menu.chipRect) end -- hud3
  if noMenuChip ~= "tag" then for _, t in pairs(M.tags or {}) do add(t.rect) end end -- roads16: the top-right tags (when moved)
  local R14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; if R14 and type(R14.chip) == "table" then add(R14.chip) end
  return out
end
function M.clear(t, u, obst, vx, vy, vw, vh)
  for _, r in ipairs({ t, u }) do
    if r[1] < vx + 2 or r[2] < vy + 2 or r[1] + r[3] > vx + vw - 2 or r[2] + r[4] > vy + vh - 2 then return false end
    for _, o in ipairs(obst) do if overlap(r, o) then return false end end
  end
  return true
end

-- hud3 (user, phone, portrait: the POKeMON / tool chips were ~280 of 390 px wide, mid-screen): the chips' scale. The HUD
-- scale grows with the view's height, so a tall portrait view drew them ~1.75x their landscape size. With the touch
-- In a portrait view the chips keep about their landscape size (~40% of the width; text still >= 10 px), whatever the
-- input. Landscape: sc unchanged.
M.COMPACT = true -- false = the hud2 size
function M.chipScale(L, sc)
  if not (M.COMPACT and M.ON and L and L.view) then return sc end
  local vw, vh = L.view.w, L.view.h
  if vw >= vh then return sc end -- (any portrait view: with a pad / keys on a phone they were ~280 px wide too)
  return math.min(sc, math.max(0.78, vw * 0.40 / 200))
end

-- hud3 (user, phone, landscape: "the OUTPOST chip is not visible" - its top-right place sat under the R button's art):
-- the OUTPOST chip's rect for size w x h. Desktop / pad / touch with the place clear: the old top-right place. Else the
-- nearest clear spot along the top (sliding left from the right edge), then down the right side, then along the top from
-- the left - clear of every touch control's zone and THROW. lay (optional) = a TouchLayout13.layout result (tests).
function M.outpostChip(L, sc, w, h, lay)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local old = { vx + vw - w - 12 * sc, vy + 64 * sc, w, h }
  M.lastChip = { mode = "old" }
  if not M.ON then return old end
  lay = lay or touchLayout()
  if not lay then return M.padChip(old, L, sc) end -- townfit2: pad / keys: steer round the online pill row (HP.tags.online)
  local obst = M.obstacles(lay, nil, sc, true)
  local function ok(r)
    if r[1] < vx + 2 or r[2] < vy + 2 or r[1] + r[3] > vx + vw - 2 or r[2] + r[4] > vy + vh - 2 then return false end
    for _, o in ipairs(obst) do if overlap(r, o) then return false end end
    return true
  end
  if ok(old) then M.lastChip = { mode = "clear-old" }; return old end
  local step = math.max(4, math.floor(4 * sc))
  -- 1. the same row, sliding left (to the view's middle)
  local x = old[1]
  while x >= vx + vw * 0.5 do
    local r = { x, old[2], w, h }
    if ok(r) then M.lastChip = { mode = "left" }; return r end
    x = x - step
  end
  -- 2. the right edge, sliding down then up from the old row
  for dir = 1, -1, -2 do
    local y = old[2]
    while y >= vy + 2 and y + h <= vy + vh * 0.75 do
      local r = { old[1], y, w, h }
      if ok(r) then M.lastChip = { mode = dir > 0 and "down" or "up" }; return r end
      y = y + dir * step
    end
  end
  -- 3. the top rows, from the right edge to the left one
  for _, y in ipairs({ vy + 8 * sc, old[2] }) do
    x = old[1]
    while x >= vx + 2 do
      local r = { x, y, w, h }
      if ok(r) then M.lastChip = { mode = "top" }; return r end
      x = x - step
    end
  end
  M.lastChip = { mode = "old", blocked = true }
  return old
end

-- townfit2 (HUD-4's find: with a pad / keys in landscape the OUTPOST chip's old place overlapped the ONLINE / CHAT / LINK
-- pill row): no touch layout -> the old place when clear of the row (M.tags.online, tagged by pillRow in pad mode too),
-- else just under the row on the right edge (or, if that runs past the view's middle, left of the row). -- townfit2
function M.padChip(old, L, sc) -- townfit2
  local t = M.tags and M.tags.online
  if not (t and t.rect and overlap(old, { t.rect[1] - 4, t.rect[2] - 4, t.rect[3] + 8, t.rect[4] + 8 })) then return old end
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local r = t.rect
  local below = { old[1], r[2] + r[4] + math.floor(6 * (sc or 1)), old[3], old[4] }
  if below[2] + below[4] <= vy + vh * 0.5 then M.lastChip = { mode = "pad-below" }; return below end
  local left = { math.max(vx + 2, r[1] - old[3] - math.floor(8 * (sc or 1))), old[2], old[3], old[4] }
  M.lastChip = { mode = "pad-left" }
  return left
end

-- townfit2 (HUD-4: the portrait LINK pill was a 35x13 px target): a pill's tap rect { x, y, w, h } padded to a finger's
-- size (M.TAP px, centred) when touch controls are up, but never into a touch control's zone (a padded LINK must not eat
-- taps meant for R again) - each axis padded only if the result stays clear. No touch controls: unchanged. -- townfit2
M.TAP = 44
function M.tapRect(r, lay) -- townfit2
  if not (M.ON and M.PILLS and r and r.w and r.h) then return r end
  lay = lay or touchLayout()
  if not lay then return r end
  local okT, TL = pcall(require, "src.colosseum.front.TouchLayout13")
  local zones = {}
  for _, name in ipairs(okT and TL.CONTROLS or {}) do local z = zone(lay[name]); if z then zones[#zones + 1] = z end end
  local function clear(q) for _, z in ipairs(zones) do if overlap(q, z) then return false end end; return true end
  local q = { x = r.x, y = r.y, w = r.w, h = r.h }
  if q.h < M.TAP then local t = { q.x, q.y - (M.TAP - q.h) / 2, q.w, M.TAP }; if clear(t) then q.y, q.h = t[2], t[4] end end
  if q.w < M.TAP then local t = { q.x - (M.TAP - q.w) / 2, q.y, M.TAP, q.h }; if clear(t) then q.x, q.w = t[1], t[3] end end
  return q
end

-- roads16 (landscape touch: the weather tag "clear   wind from N 12" sat over the top of the R button): the top-right
-- HUD tag (weather/Weather, weather/Weather2) at x, y, size tw x th. No touch controls, or the place is clear: unchanged.
-- Else the nearest clear spot on the same row sliding left (to the screen's left quarter), then down the right edge
-- (to the middle) - clear of every touch control's zone and THROW (not the OUTPOST chip, which steers round this tag).
-- lay (optional) = a TouchLayout13.layout result (tests). M.TAG = false = the old place always. key = which tag
-- ("weather" row 1; DesertStorm / IceRegion's row 2), so the OUTPOST chip can steer round every moved one (M.tags).
M.TAG = true
M.tags = {}
function M.topTag(x, y, tw, th, sc, lay, sw, sh, key)
  key = key or "weather"
  M.tags[key] = nil
  M.lastTag = nil
  local function put(t) M.lastTag = t; if t.rect then M.tags[key] = t end end
  if not (M.ON and M.TAG) then return x, y end
  lay = lay or touchLayout()
  if not lay then return x, y end
  if not (sw and sh) then sw, sh = love.graphics.getDimensions() end
  local obst = M.obstacles(lay, nil, sc, "tag")
  local function ok(r)
    if r[1] < 2 or r[2] < 2 or r[1] + r[3] > sw - 2 or r[2] + r[4] > sh - 2 then return false end
    for _, o in ipairs(obst) do if overlap(r, o) then return false end end
    return true
  end
  if ok({ x, y, tw, th }) then return x, y end
  local step = math.max(4, math.floor(4 * (sc or 1)))
  local nx = x
  while nx >= sw * 0.25 do
    if ok({ nx, y, tw, th }) then put({ mode = "left", rect = { nx, y, tw, th } }); return nx, y end
    nx = nx - step
  end
  local ny = y
  while ny + th <= sh * 0.5 do
    if ok({ x, ny, tw, th }) then put({ mode = "down", rect = { x, ny, tw, th } }); return x, ny end
    ny = ny + step
  end
  put({ mode = "old", blocked = true })
  return x, y
end

-- hud4 (ROADS-16: the online CHAT / LINK pills sat under the touch R button in landscape - a tap there was ambiguous):
-- the pill row (online/ColoOnline.drawStatus) at screen x, y, size rw x rh (right-aligned at x + rw). No touch controls:
-- unchanged and no tag. Touch: the old place if clear, else slide left on the same row (to the screen's left quarter),
-- then down the right edge (to the middle), then down from the row's old x - clear of every control's zone, THROW and the
-- weather tags. The row is kept in M.tags.online so the OUTPOST chip and the POKeMON / tool chips steer round it; the
-- tag is cleared whenever the row is not drawn (M.noPills). M.PILLS = false = the old place always. -- hud4
M.PILLS = true
function M.noPills() M.tags.online = nil; M.lastPill = nil end -- hud4
function M.pillRow(x, y, rw, rh, sc, lay, sw, sh) -- hud4
  M.tags.online = nil
  M.lastPill = nil
  if not (M.ON and M.PILLS) then return x, y end
  lay = lay or touchLayout()
  if not lay then M.tags.online = { mode = "pad", rect = { x, y, rw, rh } }; return x, y end -- townfit2: pad / keys: the row stays, but is tagged so the OUTPOST chip steers round it
  if not (sw and sh) then sw, sh = love.graphics.getDimensions() end
  local obst = M.obstacles(lay, nil, sc, true) -- (not the OUTPOST chip: it steers round this row)
  local function ok(r)
    if r[1] < 2 or r[2] < 2 or r[1] + r[3] > sw - 2 or r[2] + r[4] > sh - 2 then return false end
    for _, o in ipairs(obst) do if overlap(r, o) then return false end end
    return true
  end
  local function put(mode, nx, ny) M.lastPill = { mode = mode }; M.tags.online = { mode = mode, rect = { nx, ny, rw, rh } }; return nx, ny end
  if ok({ x, y, rw, rh }) then return put("clear-old", x, y) end
  local step = math.max(4, math.floor(4 * (sc or 1)))
  local nx = x
  while nx >= sw * 0.25 do
    if ok({ nx, y, rw, rh }) then return put("left", nx, y) end
    nx = nx - step
  end
  for _, cx in ipairs({ sw - rw - 8, x }) do
    local ny = y
    while ny + rh <= sh * 0.5 do
      if ok({ cx, ny, rw, rh }) then return put("down", cx, ny) end
      ny = ny + step
    end
  end
  M.lastPill = { mode = "old", blocked = true }
  M.tags.online = { mode = "old", rect = { x, y, rw, rh } }
  return x, y
end

return M
