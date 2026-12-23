-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.31): PERFORMANCE AT THOUSANDS OF PIECES - the per-piece side.
--   * the device BUDGET (OutpostData4.BUDGETS: desktop / phone - an Android / iOS build, PHONE=1, or a window under 560 px
--     high) that OutpostChunks bakes and draws by;
--   * every piece actor that is NOT in a batch (a machine, a powered piece, a mirrored one, the storey being edited, a
--     basement piece) is wrapped once (Outpost.spawnPiece's -- build4 line): it is CULLED by the view frustum (its bounding
--     sphere) and by its LOD class's distance (OutpostData4.lodClass: furniture / fittings stop drawing first), and a
--     MIRRORED piece draws with face culling off (its winding is reversed by the reflection);
--   * repeated pieces share ONE model (RoadDecor's per-piece model cache: the same mesh, textures and parts for every wall
--     of a kind - instancing by reference) and their batches share the material ranges, so 4,000 pieces cost tens of calls.
-- Stats per frame: drawn / culled / lodSkip.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.stats = { drawn = 0, culled = 0, lodSkip = 0, frame = 0 }
M.force = nil -- "desktop" | "phone" (tests / the kit)
local sqrt, max = math.sqrt, math.max

function M.kind()
  if M.force then return M.force end
  if os.getenv and os.getenv("PHONE") == "1" then return "phone" end
  if love and love.system and love.system.getOS then
    local ok, os_ = pcall(love.system.getOS)
    if ok and (os_ == "Android" or os_ == "iOS") then return "phone" end
  end
  if love and love.graphics and love.graphics.getDimensions then
    local ok, w, h = pcall(love.graphics.getDimensions)
    if ok and h and math.min(w, h) < 560 then return "phone" end
  end
  return "desktop"
end
function M.budget()
  local B = D.BUDGETS or {}
  return B[M.kind()] or B.desktop
end

-- the frame's frustum / eye, computed once per view-projection
local cur = { vp = nil }
local function frame(vp, view)
  if cur.vp == vp and cur.view == view then return cur end
  local CH = require("src.colosseum.plus.outpost.OutpostChunks")
  cur.vp, cur.view = vp, view
  cur.P = CH.planes(vp)
  cur.ex, cur.ey, cur.ez = CH.eyeOf(view)
  cur.B = M.budget()
  M.stats.frame = M.stats.frame + 1
  return cur
end
M.frame = frame

-- may the piece draw this frame? (sphere: centre x, y, z, radius r; its LOD class)
function M.visible(fr, x, y, z, r, cls)
  local B = fr.B or {}
  if fr.ex then
    local far = (cls == "detail" and B.detailFar) or (cls == "small" and B.smallFar) or B.far or 2600
    local dx, dy, dz = x - fr.ex, y - fr.ey, z - fr.ez
    local d = sqrt(dx * dx + dy * dy + dz * dz) - r
    if d > far then return false, "lod" end
  end
  if fr.P and B.cull ~= false then
    for _, p in ipairs(fr.P) do
      local l = sqrt(p[1] * p[1] + p[2] * p[2] + p[3] * p[3])
      if l > 0 and (p[1] * x + p[2] * y + p[3] * z + p[4]) / l < -r then return false, "cull" end
    end
  end
  return true
end

-- wrap a spawned piece's actor once (culling, LOD, the mirrored winding)
function M.wrap(rec)
  local a = rec and rec.actor
  if not a or a._perf4 then return end
  a._perf4 = true
  rec.drawBase = rec.drawBase or a.draw -- (the draw before this wrap: the editor re-wraps a moved piece from it)
  local bd, p = rec.bd, rec.p
  local cls = D.lodClass and D.lodClass(bd.id) or "main"
  local t = require("src.colosseum.plus.outpost.OutpostState").T(p)
  local hw, hh, hd = (bd.w or 8) * t.sx / 2, (bd.h or 8) * t.sy / 2, (bd.d or 8) * t.sz / 2
  local r = sqrt(hw * hw + hh * hh + hd * hd) + 2
  local mirrored = p.mx and true or false
  local d0 = a.draw
  rawset(a, "draw", function(self, vp, view, opts, ...)
    local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
    local shadow = Gx and Gx.frame and Gx.frame.inShadow -- (the shadow passes draw with the light's camera: no culling there)
    if vp and not shadow then
      local fr = frame(vp, view)
      local ok, why = M.visible(fr, self.x or 0, (self.y or 0) + hh, self.z or 0, r, cls)
      if not ok then if why == "lod" then M.stats.lodSkip = M.stats.lodSkip + 1 else M.stats.culled = M.stats.culled + 1 end; return 0 end
    end
    M.stats.drawn = M.stats.drawn + 1
    if mirrored then
      local o = {}
      for k, v in pairs(opts or {}) do o[k] = v end
      o.noCull = true
      return d0(self, vp, view, o, ...)
    end
    return d0(self, vp, view, opts, ...)
  end)
  if mirrored and rec.leaf then M.noCull(rec.leaf) end
end
function M.noCull(a)
  if not a or a._nocull4 then return end
  a._nocull4 = true
  local d0 = a.draw
  rawset(a, "draw", function(self, vp, view, opts, ...)
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.noCull = true
    return d0(self, vp, view, o, ...)
  end)
end

return M
