-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 12: IMPACT CRATERS shaped into a road segment's own GROUND (R13's METEOR SCAR).
--   segment.craters = { { x, z, r = <bowl radius to the rim's crest>, depth, rim = <crest height>, rimW, ejecta = <u the
--     thrown ground reaches past the rim>, rays = <dark streak count>, seed } }   (ROAD units)
-- The land's height gets a BOWL (smooth, deepest at the centre), a RAISED RIM of ground round it (jagged by angle - shattered,
-- not a ring wall) and an EJECTA apron that fades into the sand; the vertex colour gets SOOT (dark at the centre, fading
-- outward), a fused-glass tinge on the bowl's floor and dark EJECTA RAYS streaking out across the apron. One line in
-- road/Terrain.segment ("-- postgame12") installs it after OFFROAD's shaping, so collision, the worker's chunks and the
-- drawn ground all read the same land. Pure Lua (no love.*): it runs in the terrain worker too.

local M = {}
M.OFF = false

local exp, sqrt, atan2, sin, cos, abs = math.exp, math.sqrt, math.atan2, math.sin, math.cos, math.abs
local function sstep(e0, e1, x) local t = (x - e0) / (e1 - e0); if t < 0 then t = 0 elseif t > 1 then t = 1 end; return t * t * (3 - 2 * t) end

-- the shattered crest: a sum of a few angular waves (seeded), 0.55 .. 1.35
local function jag(cr, a)
  local s = cr.seed or 1
  return 0.95 + 0.22 * sin(a * 5 + s) + 0.14 * sin(a * 11 + s * 2.3) + 0.08 * sin(a * 23 + s * 0.7)
end
M.jag = jag

-- the height offset of crater `cr` at road point (x, z) over land height h (the bowl flattens the land's own relief)
function M.offset(cr, x, z, h)
  local dx, dz = x - cr.x, z - cr.z
  local d = sqrt(dx * dx + dz * dz)
  local R = cr.r or 230
  local W = cr.rimW or 40
  local reach = R + W * 2 + (cr.ejecta or 220)
  if d > reach then return h end
  local a = atan2(dx, dz)
  local rim = (cr.rim or 24) * jag(cr, a)
  local depth = cr.depth or 46
  -- the bowl: the land's relief smoothed away toward the centre, the floor dropped (a parabola up to the crest)
  local inner = 1 - sstep(R * 0.55, R * 1.02, d)
  local base = h * (1 - inner * 0.85)
  local bowl = (d < R) and (-depth * (1 - (d / R) ^ 2)) or 0
  local crest = rim * exp(-((d - R) / W) ^ 2)
  local apron = (d > R) and (rim * 0.35 * exp(-(d - R) / (cr.ejecta or 220))) or 0
  return base + bowl + crest + apron
end

-- the soot / glass / ray colour factor at (x, z): returns dark (0..1) and glass (0..1)
function M.tint(cr, x, z)
  local dx, dz = x - cr.x, z - cr.z
  local d = sqrt(dx * dx + dz * dz)
  local R = cr.r or 230
  local far = R + (cr.ejecta or 220) * 1.6
  if d > far then return 0, 0 end
  local soot = (1 - sstep(R * 0.2, R * 1.35, d)) * 0.62
  local a = atan2(dx, dz)
  local n = cr.rays or 9
  local ray = abs(cos(a * n * 0.5 + (cr.seed or 1))) ^ 10 * sstep(far, R * 0.8, d) * 0.45
  local glass = (1 - sstep(R * 0.15, R * 0.55, d)) * (0.5 + 0.5 * sin(a * 7 + d / 23))
  return math.min(0.8, soot + ray), glass
end

function M.install(s, def, T, fr)
  local list = type(def.craters) == "table" and def.craters or nil
  if M.OFF or not list or #list == 0 then return false end
  s.craters = list
  local oOff = s.offroad
  s.offroad = function(x, z, h, d, wx, wz)
    if oOff then h = oOff(x, z, h, d, wx, wz) end
    for _, cr in ipairs(list) do h = M.offset(cr, x, z, h) end
    return h
  end
  local oCol = s.colourVar
  s.colourVar = function(c, wx, wz, here)
    if oCol then c = oCol(c, wx, wz, here) end
    local x, z = wx, wz
    if fr and fr.toLocal then x, z = fr:toLocal(wx, wz) end -- (the colour pass works in world units)
    for _, cr in ipairs(list) do
      local dk, gl = M.tint(cr, x, z)
      if dk > 0 or gl > 0 then
        local k = 1 - dk
        local r, g, b = c[1] * k, c[2] * k, c[3] * k
        if gl > 0 then r, g, b = r * (1 - 0.3 * gl), g * (1 + 0.08 * gl), b * (1 + 0.12 * gl) end -- (fused glass: a cold green-grey sheen)
        c = { r, g, b, c[4] }
      end
    end
    return c
  end
  return true
end

return M
