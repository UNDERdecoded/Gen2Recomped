-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 131: THE MIRROR'S WHITE FILTER STEPS, AND WHAT IS OVER LINK IN A WHITE FILTER.
--
-- 1. The mirror. MirrorWarp_RunAnimationSubmodules (bl 0x08075510 ->
--    0x08133594, PaletteFilter_BlindingWhite) counts +0xC85 down and, at 0,
--    reloads it (`movs r0, #n` 0x081335A8: a step every n frames) and calls the
--    white filter's step (bl 0x081335AC -> 0x08131AF0) -- the same step the
--    Master Sword's filter takes (MSword130): toward white (direction `cmp r0,
--    #n` 0x08131AFE) every component goes up one level, min(c + n, 31) (an
--    additive fill), back down max(c, 31 - m) (lighten), over the same five
--    ranges. DarkWorld.lua drew both halves with lighten; now its fill asks
--    DW.whiteBlend: "add" toward white, "lighten" back, when the import checked
--    the calls / the reload and MSword130's ranges are the port's split.
-- 2. What is over Link. The filter steps the BG rows 2-7 and leaves Link's OBJ
--    row out, so BG1 (canopies, roofs: priority 1 over Link's 2) and a front
--    overlay (Overworld_LoadOverlays2's fog / clouds, priority 0, blended) stay
--    over him -- whitened -- while he keeps his colours. The port's fills
--    (MSword129, DarkWorld) whiten the whole field and then draw Link again on
--    top, so the grove's fog vanished from his sprite during the Master Sword's
--    white steps. Now, after that redraw, Link's pixels get BG1 (unless he is
--    above it) and the front overlay again, both whitened by the frame's level
--    and blend (a shader on BG1, a whitened copy of the overlay's picture).
--
-- All values from the import; ROM addresses as code constants.
-- OURS: the whitening is computed on 8-bit colours rounded to 5-bit levels;
-- the overlay's own blend (Overlay111.blit) is reused unchanged.

local bit = require("bit")
local band = bit.band

local M = { NAME = "white131" }

M.SITES = {
  bwCall = 0x08075510, bw = 0x08133594,    -- MirrorWarp_RunAnimationSubmodules -> PaletteFilter_BlindingWhite
  reload = 0x081335A8,                      -- movs r0, #n (the step's frame count)
  stepCall = 0x081335AC, step = 0x08131AF0, -- the white filter's step
  msStepCall = 0x08132A4A,                  -- the Master Sword's filter takes the same step
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, blTarget = F.imm8, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = { reload = imm8(rom, S.reload, 0xFF00, 0x2000) }
  local ok = t.reload ~= nil and t.reload > 0 and t.reload <= 8
    and blTarget(rom, S.bwCall) == S.bw and blTarget(rom, S.stepCall) == S.step
    and blTarget(rom, S.msStepCall) == S.step
  if not ok then check(false, "white131: the mirror's white filter step") return {} end
  t.ok = true
  check(true, "white131: the mirror's white filter step")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the mirror's fill: "add" toward white, "lighten" back; nil = DarkWorld's own (lighten)
-- (DarkWorld's runAnimation reloads its counter with 2: the import's reload must agree)
function M.mirrorBlend(game, w)
  if M.disabled or not w then return nil end
  local t = T(game)
  local t130 = require("src.zelda.alttp.MSword130").T(game)
  if not (t and t.reload == 2 and t130 and t130.split and t130.dirUp) then return nil end
  if w.dls == t130.dirUp then return "add" end
  return "lighten"
end

-- the frame's white filter over the overworld: level (0..31), blend; nil when none
function M.whiteNow(game)
  if game.state ~= "play" or not game.view then return nil end
  local ms = game.msword129
  if ms and ms.phase == "white" and ms.w then
    local m129 = require("src.zelda.alttp.MSword129")
    local t129 = m129.T(game)
    if t129 and not m129.disabled then
      local lv = m129.whiteLevel(t129, ms.w)
      local bl = (m129.whiteBlend and m129.whiteBlend(t129, ms.w, game)) or "lighten"
      if lv > 0 then return lv, bl end
    end
  end
  local w = game.mirrorWarp
  if w and w.countdown then
    local DW = require("src.zelda.alttp.DarkWorld")
    local lv = DW.whiteLevel(w)
    local bl = (DW.whiteBlend and DW.whiteBlend(w, game)) or "lighten"
    if lv > 0 then return lv, bl end
  end
  return nil
end

-- the 5-bit whitening of one colour (0..1): additive or lighten by lv levels
function M.whiten(c, lv, blend)
  local q = math.floor(c * 31 + 0.5)
  if blend == "add" then q = math.min(31, q + lv) else q = math.max(q, lv) end
  return q / 31
end

local WHITE_SRC = [[
extern number lv;
extern number addm;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 c = Texel(tex, tc) * color;
  if (c.a <= 0.0) discard;
  vec3 q = floor(c.rgb * 31.0 + 0.5);
  vec3 w = mix(max(q, vec3(lv)), min(q + vec3(lv), vec3(31.0)), addm);
  return vec4(w / 31.0, c.a);
}
]]
local MASK_SRC = [[
extern Image mask;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  if (Texel(mask, tc).a < 0.99) discard;
  return Texel(tex, tc) * color;
}
]]
local function shaders()
  if M.shWhite == nil then
    local ok, a = pcall(love.graphics.newShader, WHITE_SRC)
    local ok2, b = pcall(love.graphics.newShader, MASK_SRC)
    M.shWhite, M.shMask = ok and a or false, ok2 and b or false
  end
  return M.shWhite or nil, M.shMask or nil
end

local function canvasOf(game, key, w, h)
  local c = game[key]
  if c and c:getWidth() == w and c:getHeight() == h then return c end
  if c then pcall(c.release, c) end
  c = love.graphics.newCanvas(w, h)
  c:setFilter("nearest", "nearest")
  game[key] = c
  return c
end

-- a whitened copy of an overlay picture (the frame's level / blend)
local function whitePic(game, pic, lv, bl)
  local sh = shaders()
  if not (sh and pic and pic.im) then return pic end
  local w, h = pic.im:getDimensions()
  local c = canvasOf(game, "white131Pic", w, h)
  local lg = love.graphics
  lg.push("all")
  lg.setCanvas(c)
  lg.origin()
  lg.clear(0, 0, 0, 0)
  lg.setBlendMode("replace", "premultiplied")
  lg.setShader(sh)
  sh:send("lv", lv); sh:send("addm", bl == "add" and 1 or 0)
  lg.setColor(1, 1, 1, 1)
  lg.draw(pic.im, 0, 0)
  lg.pop()
  c:setWrap("repeat", "repeat")
  local out = {}
  for k, v in pairs(pic) do out[k] = v end
  out.im = c
  return out
end

-- after the fill and Link's redraw: BG1 and the front overlay again over Link's pixels, whitened
function M.redrawOver(game)
  local lv, bl = M.whiteNow(game)
  if not lv then return false end
  local shW, shM = shaders()
  local lg = love.graphics
  local cur = lg.getCanvas()
  if not (shW and shM and cur) then return false end
  local W, Hh = cur:getDimensions()
  local linkC = canvasOf(game, "white131Link", W, Hh)
  local upC = canvasOf(game, "white131Up", W, Hh)
  local over = game.linkObjPrio and game:linkObjPrio() == 1
  local vis = game.viewScreens and game:viewScreens() or {}
  local okO, O111 = pcall(require, "src.zelda.alttp.Overlay111")
  -- Link alone (his mask: his opaque pixels), then Link with BG1 / the overlay over him
  lg.push("all")
  local okD, errD = pcall(function()
  lg.setCanvas(linkC)
  lg.clear(0, 0, 0, 0)
  lg.setColor(1, 1, 1, 1)
  game:drawLink(game.link)
  lg.setCanvas(upC)
  lg.clear(0, 0, 0, 0)
  lg.push(); lg.origin(); lg.setBlendMode("alpha", "premultiplied"); lg.draw(linkC, 0, 0); lg.pop()
  lg.setBlendMode("alpha")
  if not over then
    lg.setShader(shW)
    shW:send("lv", lv); shW:send("addm", bl == "add" and 1 or 0)
    for _, v in ipairs(vis) do
      local scr = game.view:screen(v.s)
      if scr and scr.bg1 then lg.draw(scr.bg1, v.x, v.y) end
    end
    lg.setShader()
  end
  if okO and O111.T and O111.T(game) and not O111.disabled then
    local im0 = O111.image
    O111.image = function(g2, ov, s) return whitePic(g2, im0(g2, ov, s), lv, bl) end
    local ok = pcall(O111.draw, game, "front")
    O111.image = im0
    if not ok then lg.setShader() end
  end
  end)
  lg.pop()
  if not okD then error(errD) end
  -- onto the field where Link is
  lg.push("all")
  lg.origin()
  lg.setShader(shM)
  shM:send("mask", linkC)
  lg.setBlendMode("alpha", "premultiplied")
  lg.setColor(1, 1, 1, 1)
  lg.draw(upC, 0, 0)
  lg.pop()
  game.white131Draws = (game.white131Draws or 0) + 1
  return true
end

function M.install(G)
  if G.white131Installed then return end
  G.white131Installed = true
  local DW = require("src.zelda.alttp.DarkWorld")
  DW.whiteBlend = function(w, game) return M.mirrorBlend(game, w) end
  local xf0 = G.drawCrossfade
  function G:drawCrossfade(...)
    local r
    if xf0 then r = xf0(self, ...) end
    if not M.disabled and T(self) and self.state == "play" then
      local ok, err = pcall(M.redrawOver, self)
      if not ok then self.white131Err = tostring(err) end
    end
    return r
  end
end

return M
