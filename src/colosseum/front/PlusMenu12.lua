-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTY'S ACTION WINDOW: ONE CURSOR OVER EVERY ROW (front round 12, user bug 2026-12-16: "if a POKeMON is
-- taught an HM, I can't hit DOWN to move to SUMMARY anymore").
-- A + run puts the member's field moves (FLY, SURF ...) in their own window over the game's action window 0x6B
-- (plus/hm/HmPartyMenu, art front/PlusMenu10). Found in a real + run (front12 kit, PART F12):
--   * the arrow keys and the pad's D-pad / stick did walk the rows, but every OTHER key was swallowed while a field
--     move was chosen - the field menus' W / S (up / down everywhere else in FieldBag / the P*DA) did nothing, so the
--     cursor stayed on the field move (and W / S never moved the action window's rows even without HMs);
--   * touch: a tap anywhere on the action window was taken as B (FieldBag:rects has no rows for it), so the rows
--     could not be tapped at all, and the field moves' window neither;
--   * the window's own "move" sound did not play when the cursor entered / left a field move.
-- Now the field moves and the game's rows are ONE list: up / down (keys, W / S, pad, stick repeat) step through it
-- with wrap both ways (the game's window wraps: 0x801028B0's row step), with the move sound; a tap on a row moves the
-- cursor there, a tap on the chosen row is A, a tap outside both windows is B. Outside a + run (no field moves) the
-- same rules hold for the game's four rows. No game data here.

local M = {}
M.stats = { keys = 0, taps = 0, wasd = 0 }
M.DIR = { w = "up", s = "down" } -- the field menus' WASD (FieldBag.keypressed)

-- pure: a key in the action window -> "up" / "down" / the key itself
function M.dir(key) return M.DIR[key] or key end

-- pure: step one row in the joined list (nFm field moves above nRows game rows). cur = { fm = k } or { sel = k };
-- returns fm, sel (one of them nil)
function M.step(nFm, nRows, fm, sel, d)
  local total = nFm + nRows
  if total <= 0 then return fm, sel end
  local idx = fm or (nFm + (sel or 1))
  idx = (idx - 1 + d) % total + 1
  if idx <= nFm then return idx, sel end
  return nil, idx - nFm
end

local function PA() return package.loaded["src.colosseum.field.FieldPartyActions"] or require("src.colosseum.field.FieldPartyActions") end
local function wins(self)
  local ok, GW = pcall(require, "src.colosseum.field.GameWindows")
  local okW, W = false, nil
  if ok then okW, W = pcall(GW.get, self.f) end
  local pa = PA()
  if okW and W and W:window(pa.ACTION) then return W, pa end
  return nil, pa
end

-- HmPartyMenu's key hook: the joined list's up / down (true = handled). list = u.plusMoves
function M.moveKey(self, u, key, list)
  key = M.dir(key)
  if key ~= "up" and key ~= "down" then return false end
  local W, pa = wins(self)
  local nRows = W and #pa.actionRows(W) or #pa.ROWS
  if nRows <= 0 then nRows = #pa.ROWS end
  local fm, sel = M.step(#(list or {}), nRows, u.fm, u.sel, key == "up" and -1 or 1)
  u.fm = fm
  if sel then u.sel = sel end
  M.stats.keys = M.stats.keys + 1
  if W then pa.sound(self, W, pa.ACTION, "move") end
  return true
end

-- the rows a tap can hit, in the 640 x 480 space: { kind = "fm" | "row", i, x, y, w, h } (+ the windows' boxes)
function M.tapRows(self, u)
  local W, pa = wins(self)
  if not W then return {}, {} end
  local out, boxes = {}, {}
  local rows = pa.actionRows(W)
  local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
  for _, el in ipairs(W:elements(pa.ACTION)) do
    local e = el.e
    if e.s and e.s > 0 then x0, x1, y0, y1 = math.min(x0, e.x), math.max(x1, e.x + math.abs(e.w)), math.min(y0, e.y), math.max(y1, e.y + e.h) end
  end
  if x0 < x1 then boxes[#boxes + 1] = { x = x0, y = y0, w = x1 - x0, h = y1 - y0 } end
  for k, el in ipairs(rows) do
    local e = el.e
    local nx = rows[k + 1] and rows[k + 1].e.y or (e.y + e.h + 4)
    local bx, bw = x0 < x1 and x0 or e.x - 24, x0 < x1 and (x1 - x0) or math.max(e.w, 150) + 30
    out[#out + 1] = { kind = "row", i = k, x = bx, y = e.y - 2, w = bw, h = math.max(e.h + 4, nx - e.y) }
  end
  local list = u.plusMoves
  if list and #list > 0 and y0 < y1 then
    local P10 = require("src.colosseum.front.PlusMenu10")
    local top, h = P10.box(#list, y0)
    local fr = P10.frame(W)
    local fx0, fx1 = math.huge, -math.huge
    for _, e in ipairs(fr) do fx0, fx1 = math.min(fx0, e.x), math.max(fx1, e.x + math.abs(e.w)) end
    if fx0 >= fx1 then fx0, fx1 = x0, x1 end
    boxes[#boxes + 1] = { x = fx0, y = top, w = fx1 - fx0, h = h }
    for k = 1, #list do
      local y = top + P10.ROW_TOP + P10.ROW_PITCH * (k - 1)
      out[#out + 1] = { kind = "fm", i = k, x = fx0, y = y - 3, w = fx1 - fx0, h = P10.ROW_PITCH }
    end
  end
  return out, boxes
end

-- a screen point -> the 640 x 480 space (GameUi:begin's transform)
function M.toSpace(L, x, y)
  local v = L.view
  local s = math.min(v.w / 640, v.h / 480)
  local ox, oy = v.x + (v.w - 640 * s) / 2, v.y + (v.h - 480 * s) / 2
  return (x - ox) / s, (y - oy) / s
end

local function inside(r, x, y) return x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

-- FieldBag:touchpressed for the action window (true = handled)
function M.touch(self, L, x, y)
  local u = self.ui
  if not (u and u.kind == "partyAction" and L and L.view) then return false end
  local rows, boxes = M.tapRows(self, u)
  if #rows == 0 then return false end
  local sx, sy = M.toSpace(L, x, y)
  M.stats.taps = M.stats.taps + 1
  for _, r in ipairs(rows) do
    if inside(r, sx, sy) then
      local chosen = (r.kind == "fm" and u.fm == r.i) or (r.kind == "row" and not u.fm and u.sel == r.i)
      if chosen then return self:keypressed("return") or true end
      if r.kind == "fm" then u.fm = r.i else u.fm = nil; u.sel = r.i end
      local W, pa = wins(self)
      if W then pa.sound(self, W, pa.ACTION, "move") end
      return true
    end
  end
  for _, b in ipairs(boxes) do if inside(b, sx, sy) then return true end end -- the frames: nothing
  if self.padUp and self.padUp() then return true end -- coordfix menupad: the on-screen B leaves
  self:keypressed("escape")
  return true
end

-- FieldBag (every run): W / S in the action window as up / down, the rows tappable
function M.install(B)
  if not B or B._front12 then return end
  B._front12 = true
  local oKey, oTouch = B.keypressed, B.touchpressed
  function B:keypressed(key)
    local u = self.ui
    if u and u.kind == "partyAction" and M.DIR[key] then M.stats.wasd = M.stats.wasd + 1; return self:keypressed(M.DIR[key]) end
    return oKey(self, key)
  end
  function B:touchpressed(L, x, y)
    local u = self.ui
    if u and u.kind == "partyAction" then
      local ok, r = pcall(M.touch, self, L, x, y)
      if ok and r then return true end
    end
    return oTouch(self, L, x, y)
  end
end

return M
