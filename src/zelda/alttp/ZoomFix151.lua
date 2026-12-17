-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ZOOM FIX (after round 150; OURS -- the cartridge has no zoom; no ROM reads).
--
-- User report: zoomed out in some rooms the view did not keep Link centred,
-- and zoomed in he could leave the view. Cause: Zoom.lua's viewOrigin
-- centred every zoomed view on the CARTRIDGE's 240 x 160 camera, and that
-- camera does not centre Link: round 150's dungeon camera (Cam150) holds x
-- at the quadrant's left + 8 and moves y only past its triggers, the
-- overworld camera stops at the area's edges. Zoomed out, Link sat off
-- centre by as much as the cartridge window allowed; zoomed in (a view
-- smaller than 240 x 160 around the window's centre) he walked out of it.
--
-- Now, only while the zoom level is not the default (level 0 -- the
-- cartridge's own picture, and the widescreen field at level 0 -- is left
-- exactly as before), per axis, with p = Link's centre (x + 8, y + 12, the
-- cartridge camera's own reference point) and v = the view's length:
--   * zoomed in (v <= the cartridge's 240 / 160): the view is centred on
--     Link and kept inside the cartridge's window (it never shows what the
--     cartridge's camera does not);
--   * zoomed out (v > 240 / 160): the view is centred on Link and kept
--     inside the area the zoom draws around him: indoors the room's
--     512 px map plus the connected rooms in Link's row / column (Zoom's
--     connectedRooms, the rooms drawn beside it), outdoors the 8 x 8 world
--     (a special area: its own rectangle). A region shorter than the view
--     is centred in it, as the cartridge centres a room smaller than its
--     screen (all of it is then on view, Link included).
--   * The view's offset from the cartridge camera eases (at most
--     max(6, 1/8 of the gap) px a frame) when it jumps (room / quadrant
--     changes, stairs); Link is always kept at least MARGIN px inside it.

local M = { NAME = "zf151" }

M.MARGIN = 12
M.EASE = 6

-- no ROM reads: nothing is stored at import (the import's output is unchanged)
function M.extract() return nil end

-- one axis: p = Link's centre, v = the view, c / base = the cartridge window, lo..hi = the region
function M.axis(p, v, c, base, lo, hi)
  local t = p - math.floor(v / 2)
  if v <= base then return math.max(c, math.min(c + base - v, t)) end
  -- a region at least as long as the view holds the view inside it, a shorter one is centred in it
  if hi - lo >= v then return math.max(lo, math.min(hi - v, t)) end
  return lo - math.floor((v - (hi - lo)) / 2)
end

-- the region (x0, y0, x1, y1) the zoomed view may show
function M.region(g)
  if g.state == "room" and g.interior then
    local base = g.interior.room
    local list = g.nbList
    if base ~= nil and g.connectedRooms and (g.nbBase ~= base or not list) then
      local Z = require("src.zelda.alttp.Zoom")
      local ok, l = pcall(g.connectedRooms, g, base, Z.ROOM_DEPTH)
      if ok and l then g.nbBase, g.nbList, list = base, l, l end
    end
    local at = {}
    for _, d in pairs(list or {}) do at[d[1] .. "," .. d[2]] = true end
    local x0, x1, y0, y1 = 0, 1, 0, 1
    for _ = 1, 16 do if at[(x0 - 1) .. ",0"] then x0 = x0 - 1 else break end end
    for _ = 1, 16 do if at[x1 .. ",0"] then x1 = x1 + 1 else break end end
    for _ = 1, 16 do if at["0," .. (y0 - 1)] then y0 = y0 - 1 else break end end
    for _ = 1, 16 do if at["0," .. y1] then y1 = y1 + 1 else break end end
    return x0 * 512, y0 * 512, x1 * 512, y1 * 512
  end
  if g.link and g.link.world == "sp" and g.area then
    local a = g.area
    return a.x, a.y, a.x + a.w, a.y + a.h
  end
  return 0, 0, 4096, 4096
end

-- the zoomed view's top-left for the cartridge camera (cx, cy) (pure: no easing)
function M.target(g, cx, cy, vw, vh)
  local lk = g.link
  local px, py = lk.x + 8, lk.y + 12
  local x0, y0, x1, y1 = M.region(g)
  return M.axis(px, vw, cx, 240, x0, x1), M.axis(py, vh, cy, 160, y0, y1)
end

local function ease(o, t)
  local d = t - o
  local a = math.abs(d)
  if a <= M.EASE then return t end
  local s = math.max(M.EASE, math.ceil(a / 8))
  return o + (d > 0 and s or -s)
end

function M.install(G)
  if G.zf151Installed then return end
  G.zf151Installed = true
  local up0 = G.update
  function G:update(...)
    self.zf151Tick = (self.zf151Tick or 0) + 1
    return up0(self, ...)
  end
  local vo0 = G.viewOrigin
  function G:viewOrigin(cx, cy)
    local vw, vh = self.viewW or 240, self.viewH or 160
    local bw = self.wideW or 240
    if M.disabled or not self.link or (vw == bw and vh == 160) or not self:zoomable() then
      self.zf151, self.zoomView151 = nil, nil
      return vo0(self, cx, cy)
    end
    local key = (self.zf151Tick or 0) .. ":" .. cx .. ":" .. cy .. ":" .. vw .. ":" .. vh .. ":" .. self.state
    local st = self.zf151
    if st and st.key == key then return st.x, st.y end
    local tx, ty = M.target(self, cx, cy, vw, vh)
    local ox, oy = tx - cx, ty - cy
    if st and st.vw == vw and st.vh == vh and st.state == self.state then
      ox, oy = ease(st.ox, ox), ease(st.oy, oy)
    end
    local x, y = cx + ox, cy + oy
    -- Link stays on view, MARGIN px inside it
    local lk = self.link
    local m = M.MARGIN
    x = math.max(lk.x + 16 + m - vw, math.min(lk.x - m, x))
    y = math.max(lk.y + 24 + m - vh, math.min(lk.y - m, y))
    x, y = math.floor(x), math.floor(y)
    self.zf151 = { key = key, x = x, y = y, ox = x - cx, oy = y - cy, vw = vw, vh = vh, state = self.state }
    self.zoomView151 = { x = x, y = y }
    self.zf151Count = (self.zf151Count or 0) + 1
    return x, y
  end
end

return M
