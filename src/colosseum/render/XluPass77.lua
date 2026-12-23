-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- story77: OPAQUE FIRST, TRANSLUCENT LAST (the field's draw order).
--
-- The game draws a scene in two passes: every opaque (OPA) part first, then
-- every translucent (XLU) one. The port drew the room whole (its XLU parts
-- included) and then the props, people and POKeMON. An XLU part writes no
-- depth (render mode bit 29), so anything opaque drawn after it painted
-- over it even when it stood behind. Seen in Realgam's dome 9: the four
-- coloured slot balls (XLU, in the room) lost their front to the white
-- slot plates (opaque props behind them) and looked like hollow shells.
--
-- CmdlMesh:draw(vp, { pass = "opa" | "xlu" }) draws just one of the two
-- sets; Field:draw3d draws the room's OPA parts, then the props and actors,
-- then the room's XLU parts. M.ON = false restores the old order (for
-- comparisons).

local M = {}

M.ON = true

-- the parts of one pass, in the order given (the caller's back-to-front sort is kept)
function M.filter(parts, pass)
  local want = pass == "xlu"
  local out = {}
  for _, p in ipairs(parts) do
    if (p.translucent == true) == want then out[#out + 1] = p end
  end
  return out
end

-- only a plain cached room (CmdlMesh, its own draw): COLOSSEUM+ rooms that replace f.room or wrap
-- its draw (plus/hm/HmGround, plus/road/RoadPatch, plus/prologue/P1Backdrop) keep the one-call order
local function plain(room)
  local CM = package.loaded["src.colosseum.render.CmdlMesh"]
  return room and CM and getmetatable(room) == CM and rawget(room, "draw") == nil
end

-- the pass for the room's first draw (nil = the whole room, the old order)
function M.first(f)
  f.xlu77 = M.ON and plain(f.room) or false
  return f.xlu77 and "opa" or nil
end

-- after the props and actors: the room's translucent parts
function M.last(f, vp, view)
  if not f.xlu77 or not f.room then return end
  f.room:draw(vp, { flipY = -1, texMatrix = true, view = view, noCull = f.noCull, pass = "xlu", lights = f.lights39 }) -- xd39o3: + a scene file's lights (nil = as before)
end

return M
