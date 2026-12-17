-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A ROOM'S COLLISION (.ccd) AS A DEBUG OVERLAY (round 3, viewer "C").
--
-- One LÖVE mesh of the collision triangles, tinted by part kind (slot,
-- CcdCollision): floors green, walls red, low walls yellow, slot-4 lists
-- blue; slot 5 (a near copy of slot 2) is left out unless asked. Drawn
-- after the room, translucent, depth-tested, with a wire pass on top so the
-- triangle edges read. Lifted a hair (+0.02 up) against z-fighting.

local Ccd = require("src.colosseum.CcdCollision")

local O = {}
O.__index = O

O.COLOURS = {
  [1] = { 0.15, 0.95, 0.25 },
  [2] = { 1.0, 0.2, 0.15 },
  [3] = { 1.0, 0.9, 0.1 },
  [4] = { 0.2, 0.5, 1.0 },
  [5] = { 1.0, 0.3, 0.9 },
}

local SHADER = [[
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform float alpha;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return vec4(colour.rgb, colour.a * alpha);
}
#endif
]]

local shader
local function getShader()
  if shader == nil then
    local ok, made = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(SHADER))
    shader = ok and made or false
    if not ok then print("colosseum collision shader: " .. tostring(made)) end
  end
  return shader or nil
end

-- bytes: the .ccd. opts.slots: set of slots to show (default 1-4).
function O.new(bytes, opts)
  opts = opts or {}
  local res, err = Ccd.decode(bytes)
  if not res then return nil, err end
  local show = opts.slots or { [1] = true, [2] = true, [3] = true, [4] = true }
  local tris = Ccd.triangles(res)
  local verts = {}
  local counts = {}
  for _, t in ipairs(tris) do
    if show[t.slot] then
      local c = O.COLOURS[t.slot] or { 1, 1, 1 }
      -- shade by slope so floors and walls read in one colour
      local k = 0.55 + 0.45 * math.abs(t.ny or 1)
      local ax, ay, az = t[1], t[2] + 0.02, t[3]
      local bx, by, bz = t[4], t[5] + 0.02, t[6]
      local cx, cy, cz = t[7], t[8] + 0.02, t[9]
      local r, g, b = c[1] * k, c[2] * k, c[3] * k
      verts[#verts + 1] = { ax, ay, az, 0, 0, r, g, b, 1 }
      verts[#verts + 1] = { bx, by, bz, 0, 0, r, g, b, 1 }
      verts[#verts + 1] = { cx, cy, cz, 0, 0, r, g, b, 1 }
      counts[t.slot] = (counts[t.slot] or 0) + 1
    end
  end
  local self = setmetatable({ decoded = res, counts = counts, triangles = #verts / 3 }, O)
  if #verts >= 3 then
    local fmt = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
    self.mesh = love.graphics.newMesh(fmt, verts, "triangles", "static")
  end
  return self
end

function O:draw(viewProj, opts)
  local sh = getShader()
  if not (sh and self.mesh) then return 0 end
  opts = opts or {}
  local g = love.graphics
  local vp = viewProj
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", opts.flipY or 1)
  g.setBlendMode("alpha")
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  sh:send("alpha", 0.45)
  g.draw(self.mesh)
  local calls = 1
  -- the edges: the same mesh in wireframe where the backend has it
  -- (desktop GL; not GLES), through walls so hidden parts show
  local okWire = pcall(g.setWireframe, true)
  if okWire then
    g.setDepthMode("always", false)
    sh:send("alpha", 0.35)
    g.draw(self.mesh)
    g.setWireframe(false)
    calls = calls + 1
  end
  g.pop()
  return calls
end

function O:release()
  if self.mesh then self.mesh:release(); self.mesh = nil end
end

return O
