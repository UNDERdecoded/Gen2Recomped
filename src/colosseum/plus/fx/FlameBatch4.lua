-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap4 (CPLUS-MAPS-4, 2026-12-29; user: "as optimized as possible so it runs on all platforms"): A FLAME IN ONE DRAW.
-- A fire (fx/FlameFx: campfires, braziers, fire bowls) is ~50 particles and each was a draw of its own with its own depth:
-- the LEAGUE PLAZA's eight bowls alone were 430 of its 560 draws. The same particles, same places, colours, order rules and
-- depth test, gathered into one mesh per picture: the PRIM / ENV colours and the depth ride on the vertices.
--   * added light does not care about order: buckets by picture; any other blend keeps the order (a new picture = a new draw)
--   * battle/fx/ParticleDraw1 still decides everything about a particle; only its last call (g.draw) is caught here
-- M.ON = false, no shader, or an unknown kind of draw: battle/fx/Ptcl12's own way, as before.

local M = {}
M.ON = true
M.MAX = 192 -- quads a mesh
M.stats = { flames = 0, draws = 0, quads = 0, err = nil }

local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 }, { "EnvColour", "float", 4 } }
local shader
local function getShader()
  if shader ~= nil then return shader or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
varying vec4 vEnv;
#ifdef VERTEX
attribute vec4 EnvColour;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vEnv = EnvColour;
  vec4 p = transform_projection * vec4(vertex_position.xy, 0.0, 1.0);
  p.z = vertex_position.z * p.w;
  return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 t = Texel(tex, uv);
  return vec4(mix(vEnv.rgb, colour.rgb, t.rgb), mix(vEnv.a, colour.a, t.a));
}
#endif
]])
  shader = ok and sh or false
  if not ok then M.stats.err = tostring(sh) end
  return shader or nil
end

-- meshes and vertex rows are kept: a frame makes nothing new
local pool, used = {}, 0
function M.begin() used = 0 end
local function nextMesh()
  used = used + 1
  local m = pool[used]
  if not m then
    m = love.graphics.newMesh(FORMAT, M.MAX * 4, "triangles", "stream")
    local map = {}
    for i = 0, M.MAX - 1 do
      local b, k = i * 4, i * 6
      map[k + 1], map[k + 2], map[k + 3], map[k + 4], map[k + 5], map[k + 6] = b + 1, b + 2, b + 3, b + 1, b + 3, b + 4
    end
    m:setVertexMap(map)
    pool[used] = m
  end
  return m
end
local bags, free = {}, {} -- open buckets { img, n = quads, rows } and spare ones
local function openBag(img)
  local b = table.remove(free) or { rows = {} }
  b.img, b.n = img, 0
  bags[#bags + 1] = b
  return b
end

-- pure: the four corners of a drawn picture (love.graphics.draw's own x, y, r, sx, sy, ox, oy on a w x h picture)
function M.corners(x, y, r, sx, sy, ox, oy, w, h)
  local c, s = math.cos(r or 0), math.sin(r or 0)
  sx = sx or 1; sy = sy or sx; ox, oy = ox or 0, oy or 0
  local l, t, rr, b = -ox * sx, -oy * sy, (w - ox) * sx, (h - oy) * sy
  return x + l * c - t * s, y + l * s + t * c, x + l * c - b * s, y + l * s + b * c,
    x + rr * c - b * s, y + rr * s + b * c, x + rr * c - t * s, y + rr * s + t * c
end

local function row(rows, i, x, y, z, u, v, r, g, b, a, er, eg, eb, ea)
  local q = rows[i]
  if not q then q = {}; rows[i] = q end
  q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8], q[9], q[10], q[11], q[12], q[13] = x, y, z, u, v, r, g, b, a, er, eg, eb, ea
end

-- one flame of Ptcl12's queue; false = not drawn here (the caller draws it the old way)
function M.draw(P, e, cw, ch)
  if not M.ON or not e.st or e.game or e.noz24 then return false end
  local sh = getShader()
  if not sh then return false end
  local vp, g = e.vp, love.graphics
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  local lastZ = 0
  local at = {}
  local function project(x, y, z)
    local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if w <= 0.01 then return nil end
    local sx = ((vp[1] * x + vp[2] * y + vp[3] * z + vp[4]) / w * 0.5 + 0.5) * cw
    local sy = (0.5 - (vp[5] * x + vp[6] * y + vp[7] * z + vp[8]) / w * 0.5) * ch
    at[sx * 8192 + sy] = (vp[9] * x + vp[10] * y + vp[11] * z + vp[12]) / w
    lastZ = at[sx * 8192 + sy]
    return sx, sy, w
  end
  local oDraw, oRect, oSet, oBlend, oEnv = g.draw, g.rectangle, g.setShader, g.setBlendMode, PD.envShader
  local env, blend, alphaMode = nil, nil, nil
  local er, eg, eb, ea = 0, 0, 0, 0
  local function flush()
    if #bags > 0 and blend then -- (ParticleDraw1 pops its state before the last flush: the fire's added light was drawn as plain colour)
      if alphaMode then oBlend(blend, alphaMode) else oBlend(blend) end
    end
    for i = 1, #bags do
      local b = bags[i]
      bags[i] = nil
      if b.n > 0 then
        local m = nextMesh()
        m:setVertices(b.rows, 1, b.n * 4)
        m:setDrawRange(1, b.n * 6)
        m:setTexture(b.img)
        oSet(sh); g.setColor(1, 1, 1, 1)
        local w1, w2 = b.img:getWrap()
        if w1 ~= b.ws or w2 ~= b.wt then b.img:setWrap(b.ws, b.wt) end -- (a mirrored particle's picture is only mirrored while it is drawn)
        oDraw(m)
        if w1 ~= b.ws or w2 ~= b.wt then b.img:setWrap(w1, w2) end
        M.stats.draws = M.stats.draws + 1
      end
      b.img = nil
      free[#free + 1] = b
    end
  end
  local proxy = { send = function(_, name, c) if name == "envColour" then er, eg, eb, ea = c[1], c[2], c[3], c[4] or 1 end end }
  g.push("all")
  g.setDepthMode("lequal", false)
  local ok, err = pcall(function()
    PD.envShader = function() return proxy end
    g.setShader = function(s) env = s == proxy end
    g.setBlendMode = function(b, am)
      if b ~= blend or am ~= alphaMode then flush(); blend, alphaMode = b, am end
      if am then oBlend(b, am) else oBlend(b) end
    end
    g.rectangle = function(...) flush(); oSet(); return oRect(...) end
    g.draw = function(img, a1, ...)
      if not img.getWrap then flush(); oSet(); return oDraw(img, a1, ...) end -- (a mesh of a hook)
      local ws, wt = img:getWrap()
      local x, y, r, sx, sy, ox, oy
      local w, h = 1, 1
      local u0, v0, u1, v1 = 0, 0, 1, 1
      if type(a1) == "number" then
        x = a1; y, r, sx, sy, ox, oy = ...
        w, h = img:getDimensions()
      else
        x, y, r, sx, sy, ox, oy = ...
        local qx, qy, qw, qh = a1:getViewport()
        local tw, th = a1:getTextureDimensions()
        w, h, u0, v0, u1, v1 = qw, qh, qx / tw, qy / th, (qx + qw) / tw, (qy + qh) / th
      end
      local pz = at[x * 8192 + y] or lastZ
      pz = math.max(-1, math.min(1, pz))
      local cr, cg, cb, ca = g.getColor()
      local bag
      if blend == "add" then
        for i = 1, #bags do local b = bags[i]; if b.img == img and b.ws == ws and b.wt == wt and b.n < M.MAX then bag = b end end
      else
        bag = bags[#bags]
        if bag and (bag.img ~= img or bag.ws ~= ws or bag.wt ~= wt or bag.n >= M.MAX) then bag = nil end
      end
      if not bag then bag = openBag(img); bag.ws, bag.wt = ws, wt end
      local ax, ay, bx, by, cx, cy, dx, dy = M.corners(x, y, r, sx, sy, ox, oy, w, h)
      local e1, e2, e3, e4 = 0, 0, 0, 0
      if env then e1, e2, e3, e4 = er, eg, eb, ea end
      local k = bag.n * 4
      row(bag.rows, k + 1, ax, ay, pz, u0, v0, cr, cg, cb, ca, e1, e2, e3, e4)
      row(bag.rows, k + 2, bx, by, pz, u0, v1, cr, cg, cb, ca, e1, e2, e3, e4)
      row(bag.rows, k + 3, cx, cy, pz, u1, v1, cr, cg, cb, ca, e1, e2, e3, e4)
      row(bag.rows, k + 4, dx, dy, pz, u1, v0, cr, cg, cb, ca, e1, e2, e3, e4)
      bag.n = bag.n + 1
      M.stats.quads = M.stats.quads + 1
    end
    P.draw(e.f, e.st, project, false, { screenW = cw })
    flush()
  end)
  for i = #bags, 1, -1 do free[#free + 1] = bags[i]; bags[i] = nil end -- (an error half way: nothing left over)
  g.draw, g.rectangle, g.setShader, g.setBlendMode, PD.envShader = oDraw, oRect, oSet, oBlend, oEnv
  g.setShader()
  g.pop()
  if not ok then M.stats.err = tostring(err) end
  M.stats.flames = M.stats.flames + 1
  return true
end

return M
