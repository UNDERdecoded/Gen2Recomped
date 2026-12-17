-- Zoom fix (after round 150; OURS -- the cartridge has no zoom, no ROM reads).
--
-- User report: zoomed out in some rooms (the castle's round rooms) the view
-- did not keep Link centred, and if not zoomed out far enough he was not on
-- the view at all. Cause (View.viewRect, round 14): zoomed out, a room with
-- no rooms drawn around it (View.candidates empty: houses, caves, the
-- castle's rooms that are on no dungeon floor list) was drawn CENTRED ON THE
-- ROOM, wherever Link stood; a room bigger than the view then put Link off
-- it. Zoomed in, the clamp used the cartridge's 240 px half-width, not the
-- (widescreen) view's.
--
-- Now (View.viewRect wrapped; the default zoom 1 -- the cartridge's own
-- camera, Field:snapCamera / Seamless -- is untouched), per axis with
-- p = the camera target's centre (Link: x, y - 8) and v = the view:
--   * zoomed in: centred on p, inside the room (as the cartridge's camera
--     keeps itself inside it); a room shorter than the view is centred;
--   * zoomed out: centred on p, inside the region the zoom draws -- the
--     room, plus the rooms drawn around it (View.candidates: the overworld
--     areas / the dungeon floor); a region shorter than the view is centred
--     in it, as Field:snapCamera centres a room smaller than the screen
--     (all of it is then on view, Link included). Link is always on view.
-- No hook-named exports (R27A runs frame / update / draw as hooks).

local M = {}

local H = 160

local function V() return require("src.zelda.tmc.View") end

-- one axis: p = the target, v = the view, lo..hi = the region: centred on p inside the region, a shorter region
-- centred in the view
function M.axis(p, v, lo, hi)
  local t = p - v / 2
  if hi - lo >= v then return math.max(lo, math.min(hi - v, t)) end
  return lo - (v - (hi - lo)) / 2
end

-- the region (room coordinates) a zoomed-out view may show: the room and the rooms drawn around it
function M.region(f)
  local r = f.room
  local x0, y0, x1, y1 = 0, 0, r.width, r.height
  local ok, list = pcall(V().candidates, f)
  if ok and list then
    for _, c in ipairs(list) do
      local cx, cy = c.x - r.x, c.y - r.y
      x0, y0 = math.min(x0, cx), math.min(y0, cy)
      x1, y1 = math.max(x1, cx + c.w), math.max(y1, cy + c.h)
    end
  end
  return x0, y0, x1, y1
end

function M.viewRect(f, z)
  local t = f.cameraTarget or f.pan or f.player
  local r = f.room
  local vw, vh = V().baseW(f) / z, H / z
  local px, py = t.x, t.y - 8
  local x, y
  if z > 1 then
    x = M.axis(px, vw, 0, r.width)
    y = M.axis(py, vh, 0, r.height)
  else
    local x0, y0, x1, y1 = M.region(f)
    x = M.axis(px, vw, x0, x1)
    y = M.axis(py, vh, y0, y1)
  end
  f.zf151Count = (f.zf151Count or 0) + 1
  return x, y, vw, vh
end

function M.install()
  local View = V()
  if View._viewRect151 then return end
  View._viewRect151 = View.viewRect
  View.viewRect = function(f, z)
    if M.disabled or z == 1 or not (f and f.room and (f.cameraTarget or f.pan or f.player)) then
      return View._viewRect151(f, z)
    end
    return M.viewRect(f, z)
  end
end

M.install()

return M
