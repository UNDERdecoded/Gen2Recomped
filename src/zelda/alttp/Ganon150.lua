-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 150: GANON'S ROOM'S BLDY ON THE CURVED COLOURS, WITH THE LCD'S
-- 5-BIT STEPS (r147 / r148 / r149 OURS).
--
-- Read (Dark134 / Bright146 / Order147): the converter 0x08130D9C fills the
-- palette copy 0x02030000 with curved colours once and every palette load
-- reads it, so palette RAM holds curved 5-bit colours; Ganon's room's
-- BLDCNT (Dark134: brightness decrease on its two target maps) and BLDY
-- (+0x99A, written & 0x1F by the VBlank, 0x08068A96) act on those in the
-- LCD: I' = I - ((I * EVY) >> 4) per 5-bit channel, EVY = min(BLDY, 16)
-- (the GBA's brightness-decrease formula, integer, floored).
-- Found: the port multiplied the raw colours by (16 - EVY) / 16 and curved
-- the result at the end (Bright146): curve(raw * k) instead of
-- curve(raw) - floor(curve(raw) * EVY / 16), and no 5-bit floor.
-- Now: a target map is drawn through a shader that takes each texel's 5-bit
-- channels, curves them with Bright146's lookup, subtracts the floored
-- decrease and marks the pixel as curved (alpha 0.5, as Order147) so the
-- final pass leaves it; at the DARK level (no curve) or off Bright146's
-- capture canvas only the 5-bit step is applied.
-- No ROM data (extract returns ok; the numbers are Dark134's / Bright146's).

local M = { NAME = "ganon150" }

function M.extract() return { ok = true } end

-- one 5-bit channel: the curve (a lookup 0..31 -> 0..31, nil = identity), then the brightness decrease
function M.channel(c5, evy, curve)
  local c = curve and curve[c5] or c5
  return c - math.floor(c * evy / 16)
end

local SRC = [[
uniform Image lut;
uniform float evy;
uniform float useLut;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a <= 0.0) discard;
  vec3 lv = floor(p.rgb / p.a * 31.0 + 0.5);
  vec3 c = lv;
  if (useLut > 0.5) {
    c.r = floor(Texel(lut, vec2((lv.r + 0.5) / 32.0, 0.5)).r * 31.0 + 0.5);
    c.g = floor(Texel(lut, vec2((lv.g + 0.5) / 32.0, 0.5)).r * 31.0 + 0.5);
    c.b = floor(Texel(lut, vec2((lv.b + 0.5) / 32.0, 0.5)).r * 31.0 + 0.5);
  }
  c = c - floor(c * evy / 16.0);
  if (useLut > 0.5) return vec4(c / 31.0, 0.5);
  return vec4(c / 31.0, 1.0);
}
]]
local O = {}
local function shader()
  if O.failed then return nil end
  if not O.sh then
    local ok, s = pcall(love.graphics.newShader, SRC)
    if not ok then O.failed = true return nil end
    O.sh = s
  end
  return O.sh
end

function M.install(G)
  if G.ganon150Installed then return end
  G.ganon150Installed = true
  local D = require("src.zelda.alttp.Dark134")
  local bl0 = G.drawBgLayer
  function G:drawBgLayer(im, x, y, blend, ...)
    local lg = love and love.graphics
    if M.disabled or not (lg and D.ganonRoom(self) and self.dark134g and not blend) then return bl0(self, im, x, y, blend, ...) end
    local ri = self.roomImages
    local layer
    if ri then for _, k in ipairs({ "bg1", "bg2", "bg3" }) do if ri[k] == im then layer = k end end end
    local k = layer and D.ganonFactor(self, layer)
    if not k or k >= 1 or not shader() then return bl0(self, im, x, y, blend, ...) end
    local evy = 16 - math.floor(k * 16 + 0.5)
    local B = require("src.zelda.alttp.Bright146")
    local Bd = B.D
    local useLut = self.bright146Cap and Bd and Bd.img and Bd.cv and lg.getCanvas() == Bd.cv
    lg.push("all")
    lg.setShader(O.sh)
    O.sh:send("evy", evy)
    O.sh:send("useLut", useLut and 1 or 0)
    if useLut then
      O.sh:send("lut", Bd.img)
      lg.setBlendMode("replace", "premultiplied")
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(im, x, y)
    lg.pop()
    self.ganon150Draws = (self.ganon150Draws or 0) + 1
    if useLut then self.ganon150Curved = (self.ganon150Curved or 0) + 1 end
  end
end

return M
