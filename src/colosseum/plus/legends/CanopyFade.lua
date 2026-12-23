-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 17: THE CAMERA-OCCLUDER FADE for leafy cover. A forest room needs its canopies, boughs and
-- tall trees (round 16 removed them over the walk and the grove read as a park from the high camera), but one standing
-- between the camera and Wes hides him. Here such a piece FADES OUT while it is in the way and back in once clear.
-- No shared fade existed: polish/PolishCamGuard and field/CamWalls pull the camera IN (walls, rock), SceneCam frames
-- subjects; neither can thin a tree (a pull-in under a canopy would put the eye inside the leaves).
--
--   which pieces: + room props whose piece is a canopy / bough / tall tree (M.PIECES patterns) or that say `fade = true`;
--     `fade = false` opts one out; a room opts IN with ground.canopyFade = true (the forest rooms of LEGENDS).
--   the line: the camera's eye (from the field's last view matrix: the follow camera AND a scene's SceneCam camera)
--     to Wes (body + head) and to RUI when she is on screen; a piece is "in the way" when that line passes through its
--     bounds (the cut's scaled box as a vertical cylinder, the canopy's radius), or the eye itself is inside it.
--   the fade: per actor a._cf17 eases to 0 (in the way: cut away) or 1 (clear) over ~0.2 s; drawn alpha-blended between
--     (the parts made translucent for that one draw, then restored: the meshes are shared per piece). The SHADOW pass
--     draws them whole, so the dappled shade stays on the floor.
-- Called from legends/LegendField.tick (one line); installs one FieldActor.draw wrapper (no file edits).
--
-- LEGENDS round 20 (user: "some trees in Colosseum+ areas are turning invisible when Wes walks near them"): the round-17
-- fade cut WHOLE pieces (trunk included) to nothing whenever the line to Wes crossed the piece's full-height cylinder - a
-- tree right beside Wes (the line ends at him, inside the cylinder) vanished. Now:
--   * the cut is SCREEN-DOOR (a 4x4 ordered dither, no blending, no dark facets) and only where it hides Wes: a fragment
--     is dropped only inside an ellipse round Wes's own screen silhouette (his feet-to-head box projected this frame),
--     IN FRONT of him (window depth), and LEAFY (green-dominant colour) - never a trunk, a stump, a tree beside or behind;
--     one exception (played: the camera close behind a tree, its trunk right on the line to Wes hid him whole): that
--     trunk's pixels over his silhouette are stippled too (cfAll) - thinned, never cut away;
--   * at most M.LEVEL of the pixels go (the leaves stay readable), easing in / out (M.RATE) with hysteresis on the
--     in-the-way test (enter at the canopy's radius, leave at M.HYST x it; the canopy band only, the line's far end - Wes
--     himself - left out);
--   * the shader part is a few lines added to CmdlMesh's pixel stage (installShader, from render/gfx/Gfx.installGlobal's
--     "-- legends20" line, before any scene shader is built) and the uniforms ride CmdlMesh.partHook (wrapped): zero = off.

local M = {}
M.LEVEL = 0.62    -- legends20: the most of the leaves' pixels the screen door drops (the rest keep the canopy readable)
M.RATE = 7        -- per second (in / out ~0.35 s)
M.HYST = 1.25     -- the in-the-way test leaves at this x the radius it enters at (no flicker at the edge)
M.BAND = 0.35     -- the canopy band: the top (1 - BAND) of a piece's height (a trunk's foot never counts)
M.ON = true
M.PIECES = { "canopy", "bough", "%.tree_", "spire_tree", "%.trunk_", "root_arch" } -- (relic_forest pines / clumps / boughs, agate spire trees, any library tree_)
M.stats = { checks = 0, inWay = 0, fadedDraws = 0, installs = 0, shader = false, sends = 0 }
M.state = { f = nil, eye = nil, targets = {} }
M.current = nil   -- during one faded draw: { level, wes = { px, py, depth }, rad = { rx, ry } }

local sqrt, max, min, abs = math.sqrt, math.max, math.min, math.abs

-- pure: does this prop fade?
function M.fades(e)
  if type(e) ~= "table" then return false end
  if e.fade == false then return false end
  if e.fade == true then return true end
  local pc = tostring(e.piece or "")
  if pc == "" then return false end
  for _, pat in ipairs(M.PIECES) do if pc:find(pat) then return true end end
  return false
end

-- pure: the eye of a row-major view matrix (world -> camera, rotation + translation)
function M.eyeOf(v)
  if type(v) ~= "table" or #v < 12 then return nil end
  local a, b, c = v[1], v[2], v[3]
  local d, e, f = v[5], v[6], v[7]
  local g, h, i = v[9], v[10], v[11]
  local det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
  if abs(det) < 1e-9 then return nil end
  local tx, ty, tz = -v[4], -v[8], -v[12]
  -- solve R * p = -t
  local px = (tx * (e * i - f * h) - b * (ty * i - f * tz) + c * (ty * h - e * tz)) / det
  local py = (a * (ty * i - f * tz) - tx * (d * i - f * g) + c * (d * tz - ty * g)) / det
  local pz = (a * (e * tz - ty * h) - b * (d * tz - ty * g) + tx * (d * h - e * g)) / det
  return px, py, pz
end

-- pure: the bounds of an actor as { x, z, r, y0, y1 } (rec.bmin / bmax are the scaled cut's, about the pivot)
function M.boundsOf(a)
  local rec = a and a.m and a.m.rec
  local bn, bx = rec and rec.bmin, rec and rec.bmax
  if not (bn and bx) then return nil end
  local r = max(abs(bn[1]), abs(bx[1]), abs(bn[3]), abs(bx[3])) * 0.85
  local cx, cz = (bn[1] + bx[1]) / 2, (bn[3] + bx[3]) / 2
  local rr = math.rad(a.facing or 0)
  local c, s = math.cos(rr), math.sin(rr)
  return { x = a.x + c * cx + s * cz, z = a.z - s * cx + c * cz, r = max(3, r * 0.9), y0 = a.y + bn[2], y1 = a.y + bx[2] }
end

-- pure: does the segment p -> q pass through the vertical cylinder b (radius x rs; t up to tmax: the far end left out)?
function M.blocks(b, px, py, pz, qx, qy, qz, rs, tmax)
  local n = 28
  local r = b.r * (rs or 1)
  for k = 0, n do
    local t = k / n
    if tmax and t > tmax then break end
    local x, y, z = px + (qx - px) * t, py + (qy - py) * t, pz + (qz - pz) * t
    local dx, dz = x - b.x, z - b.z
    if dx * dx + dz * dz < r * r and y >= b.y0 and y <= b.y1 then return true end
  end
  return false
end

-- pure: the canopy band of a piece's bounds (the top of it: the leaves, not the trunk's foot)
function M.band(b)
  if not b then return nil end
  return { x = b.x, z = b.z, r = b.r, y0 = b.y0 + (b.y1 - b.y0) * M.BAND, y1 = b.y1 }
end

-- pure: the trunk core of a piece's bounds (a thin column up its lower half)
function M.trunk(b)
  if not b then return nil end
  return { x = b.x, z = b.z, r = max(3, b.r * 0.22), y0 = b.y0, y1 = b.y0 + (b.y1 - b.y0) * 0.55 }
end

-- pure: a world point through a row-major viewProj to the drawn image's pixels (top-left origin) and window depth
function M.screenOf(vp, x, y, z, W, H)
  if type(vp) ~= "table" or #vp < 16 then return nil end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cz = vp[9] * x + vp[10] * y + vp[11] * z + vp[12]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 1e-6 then return nil end
  local nx, ny, nz = cx / cw, cy / cw, cz / cw
  return (nx * 0.5 + 0.5) * W, (0.5 - ny * 0.5) * H, nz * 0.5 + 0.5
end

-- pure: Wes's silhouette on screen: centre, half size (px) and depth, from his feet and head
function M.silhouette(vp, p, W, H)
  local fx, fy, fz = M.screenOf(vp, p.x, p.y, p.z, W, H)
  local hx, hy, hz = M.screenOf(vp, p.x, p.y + 19, p.z, W, H)
  if not (fx and hx) then return nil end
  local half = max(6, abs(fy - hy) / 2)
  return { (fx + hx) / 2, (fy + hy) / 2, min(fz, hz) - 0.0005 }, { max(8, half * 0.75), half * 1.15 }
end

-- ---- the shader: a few lines in CmdlMesh's pixel stage (installShader) --------------------------------------------------
M.DECL = [[
// legends20 (plus/legends/CanopyFade): the screen door through the leaves in front of Wes (cfLevel 0 = off)
uniform float cfLevel;
uniform vec3 cfWes;
uniform vec2 cfRad;
uniform float cfAll;   // 1 = a trunk stands right on the line to Wes: its pixels over him go too (stippled, never gone)
float cfB2(vec2 a) { a = floor(a); return fract(dot(a, vec2(0.5, a.y * 0.75))); }
bool cfDither(vec2 sc, vec4 c) {
    if (cfLevel <= 0.0) { return false; }
    vec2 d = (sc - cfWes.xy) / max(cfRad, vec2(1.0));
    float e = dot(d, d);
    if (e > 2.25) { return false; }
    if (gl_FragCoord.z >= cfWes.z) { return false; }
    if (cfAll < 0.5 && !(c.g > c.r * 1.04 && c.g >= c.b * 0.9)) { return false; }
    float lvl = cfLevel * clamp((2.25 - e) / 1.25, 0.0, 1.0);
    float b = cfB2(0.5 * sc) * 0.25 + cfB2(sc);
    return b < lvl;
}
]]
M.EFFECT = "vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)"
M.CUT = "if (c.a < alphaCut) { discard; }"
-- pure: CmdlMesh.PIXEL with the screen door (nil + why when an anchor is missing)
function M.patchPixel(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:find("cfDither", 1, true) then return src end
  local a = src:find(M.EFFECT, 1, true)
  if not a then return nil, "no effect()" end
  local b = src:find(M.CUT, 1, true)
  if not b then return nil, "no alpha cut" end
  local out = src:sub(1, b + #M.CUT - 1) .. "\n    if (cfDither(screen, c)) { discard; }" .. src:sub(b + #M.CUT)
  out = out:sub(1, a - 1) .. M.DECL .. out:sub(a)
  return out
end

local hasCf = setmetatable({}, { __mode = "k" })
local sentLv = setmetatable({}, { __mode = "k" })
function M.installShader()
  if M._shader then return M.stats.shader end
  M._shader = true
  local CM = require("src.colosseum.render.CmdlMesh")
  local p, why = M.patchPixel(CM.PIXEL)
  if not p then M.stats.why = why; return false end
  CM.PIXEL = p
  local prev = CM.partHook
  CM.partHook = function(sh, part)
    if prev then prev(sh, part) end
    local h = hasCf[sh]
    if h == nil then h = (sh.hasUniform and sh:hasUniform("cfLevel")) and true or false; hasCf[sh] = h end
    if not h then return end
    local cur = M.current
    local lv = cur and cur.level or 0
    if cur then
      sh:send("cfLevel", lv); sh:send("cfWes", cur.wes); sh:send("cfRad", cur.rad); sh:send("cfAll", cur.all or 0)
      sentLv[sh] = lv; M.stats.sends = M.stats.sends + 1
    elseif sentLv[sh] ~= 0 then
      sh:send("cfLevel", 0); sentLv[sh] = 0
    end
  end
  M.stats.shader = true
  return true
end

local function targets(f)
  local list = {}
  local p = f.player
  if p then
    list[#list + 1] = { p.x, p.y + 6, p.z }
    list[#list + 1] = { p.x, p.y + 17, p.z }
  end
  return list
end

function M.install()
  local FA = require("src.colosseum.field.FieldActor")
  if FA._cf17installed then return end
  FA._cf17installed = true -- (not `_cf17`: actors read the class table through __index)
  M.stats.installs = M.stats.installs + 1
  local oDraw = FA.draw
  FA.draw = function(self, vp, view, opts)
    local a = rawget(self, "_cf17")
    if type(a) ~= "number" or a >= 0.99 or not M.ON or not M.stats.shader then return oDraw(self, vp, view, opts) end
    local G = package.loaded["src.colosseum.render.gfx.Gfx"]
    if G and G.frame and G.frame.inShadow then return oDraw(self, vp, view, opts) end -- (the shadow pass: whole - the shade stays)
    local f = M.state.f
    local p = f and f.player
    if not p then return oDraw(self, vp, view, opts) end
    local g = love.graphics
    local cv = g.getCanvas()
    local W, H
    if type(cv) == "userdata" and cv.getDimensions then W, H = cv:getDimensions() else W, H = g.getDimensions() end
    local wes, rad = M.silhouette(vp, p, W, H)
    if not wes then return oDraw(self, vp, view, opts) end
    M.current = { level = (1 - a) * M.LEVEL, wes = wes, rad = rad, all = rawget(self, "_cf17all") and 1 or 0 }
    M.stats.fadedDraws = M.stats.fadedDraws + 1
    local ok, r = pcall(oDraw, self, vp, view, opts)
    M.current = nil
    if not ok then error(r, 0) end
    return r
  end
end

-- each field update: which fading pieces stand in the way (the canopy band, with hysteresis), their amount eased
function M.tick(session, f, dt)
  if not (f and f.npcs and f.rec and f.rec.plusRoom) then return end
  local g = f.rec.plusRoom.ground
  if not (g and g.canopyFade) then return end -- (opt-in: ground.canopyFade = true - the forest rooms; other agents' rooms unchanged)
  M.install()
  M.state.f = f
  dt = tonumber(dt) or (1 / 60)
  local ex, ey, ez = M.eyeOf(f.viewMat)
  if not ex then return end
  local ts = targets(f)
  local k = 1 - math.exp(-dt * M.RATE)
  for _, a in ipairs(f.npcs) do
    if a.plusKind == "props" and M.fades(a.plus) then
      local b = a._cf17b
      if not b or a._cf17bx ~= a.x or a._cf17bz ~= a.z then
        local full = M.boundsOf(a)
        b = M.band(full); a._cf17b, a._cf17bx, a._cf17bz = b, a.x, a.z
        a._cf17t = M.trunk(full)
      end
      local was = a._cf17in == true
      local inWay = false
      if b then
        M.stats.checks = M.stats.checks + 1
        local rs = was and M.HYST or 1
        for _, t in ipairs(ts) do
          if M.blocks(b, ex, ey, ez, t[1], t[2], t[3], rs, 0.92) then inWay = true; break end
        end
      end
      a._cf17in = inWay
      -- a trunk right on the line (the camera close behind a tree): its pixels over Wes are stippled too, never cut away
      local tr, all = a._cf17t, false
      if tr then for _, t in ipairs(ts) do if M.blocks(tr, ex, ey, ez, t[1], t[2], t[3], 1, 0.92) then all = true; break end end end
      a._cf17all = all
      if all then inWay = true end
      if inWay then M.stats.inWay = M.stats.inWay + 1 end
      local want = inWay and 0 or 1
      local cur = a._cf17 or 1
      cur = cur + (want - cur) * k
      if abs(cur - want) < 0.01 then cur = want end
      a._cf17 = cur
    end
  end
end

return M
