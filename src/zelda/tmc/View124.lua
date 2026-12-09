-- Round 124: the wide view drew the Cloud Tops beside the ground (port gap in a port feature).
--
-- Found in the 1280 x 720 app at the Veil Falls top ($1A:00, round 123's Biggoron shot): a band of blue cloud floor
-- past the room's east edge.  View.candidates (the rooms drawn around the current one in the wide / zoomed view)
-- takes every room of every area flagged overworld ($80) at its RoomHeader map_x / map_y.  The Cloud Tops
-- (AREA_CLOUD_TOPS, include/area.h: 8) are flagged so too, and their three rooms sit in the overworld grid's empty
-- north-east corner (map x 2976, y 0, 1008 x 1008) -- right of the Veil Falls top and Veil Falls, above Lake Hylia's
-- north room.  On the cartridge the sky is reached only by the whirlwinds and the ground's camera stops at the room
-- edge, so nothing of the Cloud Tops is ever seen from the ground (nor the ground from the clouds).
-- PORT: View.candidates keeps the Cloud Tops' rooms only while Link is in the Cloud Tops, and only them there; past
--   the edge the room's backdrop shows, as everywhere else with no neighbour.  The area number is a code constant
--   (the decomp's enum), not ROM data.
local M = {}

M.AREA_CLOUD_TOPS = 0x08 -- include/area.h (code constant)

function M.sky(area) return area == M.AREA_CLOUD_TOPS end

-- the neighbour list as View.candidates built it, without the other world's rooms
function M.filter(f, list)
  local here = (f and f.room and M.sky(f.room.area)) and true or false
  local out, dropped = {}, false
  for _, c in ipairs(list or {}) do
    if M.sky(c.area) == here then out[#out + 1] = c else dropped = true end
  end
  if not dropped then return list end
  return out
end

function M.install()
  local V = require("src.zelda.tmc.View")
  if V._view124 then return end
  V._view124 = true
  local cand0 = V.candidates
  M.candidates0 = cand0
  V.candidates = function(f, ...)
    local list = cand0(f, ...)
    local k = f and f._viewCand
    if k and k.list == list then
      -- filter once per cached list (View caches by room)
      if not k.f124 then k.f124 = M.filter(f, list) end
      return k.f124
    end
    return M.filter(f, list)
  end
end

M.install()

return M
