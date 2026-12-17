-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: ADJUST BRIGHTNESS'S CURVE BEFORE THE FADES AND THE DARK ROOMS'
-- BLENDS, AS THE CARTRIDGE ORDERS THEM.
--
-- Read on the GBA: the curve is applied once, when the palette converter
-- 0x08130D9C copies the ROM's palettes into 0x02030000 (Bright146); every
-- palette load reads that converted copy (the loaders 0x0813004A ..
-- 0x08130790 take the literal 0x02030000), so the game's working palettes
-- (0x02000C00) already hold curved colours. The fades step those colours
-- (0x08069F08 / 0x08068F38: each channel - 4), and the dark rooms' alpha
-- blend / brightness (BLDCNT / BLDALPHA, Dark133 / Dark141) is the LCD's,
-- on the converted colours in palette RAM.
-- Found (r146 OURS): the port drew the dark rooms' mask / tint and
-- Start143's quit fade before the curve, so a dark room at NORMAL / BRIGHT
-- came out lighter than the cartridge's (curve(x * k) instead of
-- curve(x) * k) and the quit fade stepped raw colours.
-- Now: Start143's fade is drawn after the curve (Bright146.post, an anchored
-- edit in Start143); before a dark room's mask (Dark133.applyMask) or the
-- house's tint (Dark141.applyTint) the picture drawn so far is put through
-- the curve in place and marked (alpha 0.5), the blend then works on curved
-- colours, and Bright146's final pass leaves marked pixels alone (an
-- anchored edit in its shader); what is drawn over them later (sprites over
-- the mask, the HUD) goes through the curve at the end as before.
-- OURS: the mask's EVA add (the lower map's own colours, black in the lamp
-- maps) and Ganon's room's per-layer BLDY are still applied before the
-- curve; a translucent shape drawn over a marked pixel mixes raw and curved
-- colours.

local M = { NAME = "order147" }

function M.extract() return { ok = true } end

local SRC = [[
uniform Image lut;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a <= 0.0) return p;
  if (abs(p.a - 0.5) < 0.02) return p;
  vec3 c = p.rgb / p.a;
  vec3 lv = floor(c * 31.0 + 0.5);
  float r = Texel(lut, vec2((lv.r + 0.5) / 32.0, 0.5)).r;
  float g = Texel(lut, vec2((lv.g + 0.5) / 32.0, 0.5)).r;
  float b = Texel(lut, vec2((lv.b + 0.5) / 32.0, 0.5)).r;
  return vec4(r, g, b, 0.5);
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

-- the picture drawn so far through the curve, in place (only inside Bright146's capture, on its own canvas)
function M.preCurve(game)
  if M.disabled or not game.bright146Cap then return false end
  local B = require("src.zelda.alttp.Bright146")
  local D = B.D
  local lg = love and love.graphics
  local cv = D and D.cv
  if not (cv and D.img and lg and lg.getCanvas and lg.getCanvas() == cv and shader()) then return false end
  local w, h, dpi = cv:getWidth(), cv:getHeight(), cv.getDPIScale and cv:getDPIScale() or 1
  if not O.tmp or O.w ~= w or O.h ~= h or O.dpi ~= dpi then
    local ok, c = pcall(lg.newCanvas, w, h, { dpiscale = dpi })
    if not ok then return false end
    if O.tmp then pcall(O.tmp.release, O.tmp) end
    O.tmp, O.w, O.h, O.dpi = c, w, h, dpi
  end
  lg.push("all")
  lg.setScissor()
  lg.origin()
  lg.setShader()
  lg.setColor(1, 1, 1, 1)
  lg.setCanvas(O.tmp)
  lg.setBlendMode("replace", "premultiplied")
  lg.draw(cv, 0, 0)
  lg.setCanvas({ cv, stencil = true })
  lg.setShader(O.sh)
  O.sh:send("lut", D.img)
  lg.draw(O.tmp, 0, 0)
  lg.pop()
  game.order147Pre = (game.order147Pre or 0) + 1
  return true
end

function M.install(G)
  if G.order147Installed then return end
  G.order147Installed = true
  local D3 = require("src.zelda.alttp.Dark133")
  if not D3.order147 then
    D3.order147 = true
    local am0 = D3.applyMask
    D3.applyMask = function(game, ...)
      if game and game.roomImages and game.roomImages.bg3 and game.dark133 then M.preCurve(game) end
      return am0(game, ...)
    end
  end
  local D1 = require("src.zelda.alttp.Dark141")
  if not D1.order147 then
    D1.order147 = true
    local at0 = D1.applyTint
    D1.applyTint = function(game, ...)
      if game and game.roomImages and game.roomImages.bg3 and game.open141 then M.preCurve(game) end
      return at0(game, ...)
    end
  end
end

return M
