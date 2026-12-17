-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- AREA MOOD (graphics round 10): a per-area colour balance matched to captures
-- of the real game in Dolphin (docs/colosseum/GRAPHICS.md "Graphics round 10").
--
-- Each entry is a gain per channel, a saturation and a gamma, measured as the
-- ratio of the real game's mean colour to ours over the same surface at the same
-- spot (scratch kit gfx10/py). Only areas that were captured have an entry; the
-- rest stay neutral (gain 1). The balance runs inside the tone-map pass
-- (GfxShaders TONEMAP, patched here), so it applies when that pass runs (HIGH,
-- next-gen; MEDIUM / LOW have no post pass and are unchanged).
--
-- Numbers here are measured ratios (constants), not game data.

local M = {}

M.on = true
M.stats = { area = nil }

-- room name prefix (longest match wins) -> { gain r, g, b; saturation; gamma; source }
M.AREAS = {
  -- Outskirt Stand (S1_out): real game (Dolphin, Wes in front of the stand) sand 220, 219, 155 and
  -- pavement 217, 218, 174; ours at HIGH, no mood: sand 223, 217, 155 / pavement 201, 200, 182
  -- (gfx10 g10_gt6_out3_*). The sand matches; the pavement is cooler and darker than the game's -
  -- a per-material difference: a warm gain (1.03, 1.04, 0.98, tried) moved the sand off by as much as
  -- it brought the pavement in (mean error 7.2 vs 7.5 levels), so the area stays neutral
  S1_out = { 1.0, 1.0, 1.0, 1.0, 1.0, src = "gfx9 s24 / gfx10 gt6 Outskirt Stand captures (measured: neutral)" },
  -- the Outskirt Stand bar (S1_shop_1F): real 118, 92, 44 vs ours 117, 94, 47 (whole-interior mean,
  -- close but not the same framing): a touch warmer
  S1_shop_1F = { 1.01, 0.99, 0.95, 1.0, 1.0, src = "gfx10 bar capture (w1) vs g10_gt3_bard" },
  -- Phenac Stadium (battle): the real floor 236, 229, 203 = ours at GAME COLOURS: neutral on purpose
  M1_water_colo = { 1.0, 1.0, 1.0, 1.0, 1.0, src = "gfx9 Phenac Stadium capture (already matched)" },
}

function M.find(name)
  if type(name) ~= "string" or name == "" then return nil end
  local best, bl
  for k, v in pairs(M.AREAS) do
    if name:sub(1, #k) == k and (not bl or #k > bl) then best, bl = v, #k end
  end
  return best
end

M.GLSL_DECL = "uniform vec4 moodGain; // gfx r10 AREA MOOD: rgb gain, w = on\nuniform vec2 moodSat;  // saturation, gamma\n"
M.GLSL_LINE = [[
    if (moodGain.w > 0.5) { // gfx r10 AREA MOOD
        c = pow(max(c, vec3(0.0)), vec3(moodSat.y)) * moodGain.rgb;
        float ml = dot(c, vec3(0.2126, 0.7152, 0.0722));
        c = mix(vec3(ml), c, moodSat.x);
    }
]]

-- the TONEMAP source with the balance after the tone curve, before the grade
function M.patch(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:find("moodGain", 1, true) then return src end
  local p, n1 = src:gsub("(\n%s*if %(grade > 0%.5%) {)", "\n" .. (M.GLSL_LINE:gsub("%%", "%%%%")) .. "%1", 1)
  if n1 ~= 1 then return nil, "no grade line" end
  local p2, n2 = p:gsub("uniform float grade;", "uniform float grade;\n" .. M.GLSL_DECL, 1)
  if n2 ~= 1 then return nil, "no grade uniform" end
  return p2
end

-- uniforms for a frame: (eff, room name) -> moodGain, moodSat
local OFF_G, OFF_S = { 1, 1, 1, 0 }, { 1, 1 }
function M.uniforms(eff, name)
  if not eff or eff.areaMood == "off" then M.stats.area = nil; return OFF_G, OFF_S end
  local a = M.find(name)
  M.stats.area = a and name or nil
  if not a then return OFF_G, OFF_S end
  return { a[1], a[2], a[3], 1 }, { a[4] or 1, a[5] or 1 }
end

function M.install()
  if M._installed then return end
  M._installed = true
  local Sh = require("src.colosseum.render.gfx.GfxShaders")
  local p, why = M.patch(Sh.TONEMAP)
  if p then Sh.TONEMAP = p; M.stats.patched = true else M.stats.why = why end
end

return M
