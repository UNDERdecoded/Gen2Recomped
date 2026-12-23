-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 47 (XD-MENUS, -- xd47m): THE P*DA'S TOP PAGE AND MEMO AGAINST DOLPHIN, part 2.
--   * THE LIT LAMP: pda_model's part 15 holds the four lamp caps (the r43hide sweep). Dolphin p44 f451 / 851 / 1301
--     lights the chosen row's WHOLE cap pure green (0, 255, 0), the others stay the model's dark green (0, ~89, 0).
--     The port drew a small additive ellipse on top of the cap; now the cap's own pixels are lit: the device is drawn
--     again with part 15 alone into the stencil (alpha-tested), cut to a disc round the chosen lamp, and filled
--     green there, with a soft glow (RECONSTRUCTED: the game's lamp material switch is not read).
--   * THE LID'S INNER RING AND HUB SPHERE: part 4 (the h45a / h46 part sweeps: hiding it removes the inner grey ring
--     round the card's screen AND the sphere between the memo's grid and list) is left out with parts 2 / 3, so the
--     olive screen reaches the lamp rim as Dolphin f451 (RECONSTRUCTED as the lid assembly: the game's hide call is
--     not read).
--   * THE CARD'S TEXT (window 0x6B's 18-high elements): the labels are font 1 (the narrow 18 px font) drawn
--     condensed (Dolphin f451: "POKeMON Dollars" ~148 px, "Play Time" ~84, "ID No." ~62 - LABEL_SX by eye), the
--     values / the name font 0 at its own 22 px; text tops at the element's y + 1 (Dolphin), the ID number from x + 25.
--   * THE MEMO'S GRID (window 0x7F elements 173..184, uv_pda_all_01 parts 377 / 378 / 380, texels (102, 255, 255)
--     at alpha <= 182): Dolphin f961..1101 peaks at G ~169 over the screen's 47, the port at 217 - drawn at
--     GRID_A of its alpha (RECONSTRUCTED: measured, the TEV / blend the game uses for it not read).

local M = {}
M.ON = true
M.LAMP_PART = 15
M.LAMP_R = 15 -- the cut disc round a lamp's centre (640 x 480)
M.LAMP_COL = { 0.02, 1.0, 0.02 }
M.LABEL_FONT, M.LABEL_SIZE, M.LABEL_SX = 1, 18, 0.8
M.VALUE_SIZE, M.ID_INDENT, M.TEXT_DY = 22, 25, 1
M.GRID_A = 0.72
M.GRID_EL = { lo = 173, hi = 184 }
M.stats = { lamp = 0, stencil = 0, label = 0 }

local SHADER
local function alphaTest()
  if SHADER == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 c = Texel(tex, tc);
  if (c.a < 0.4) discard;
  return c * color;
}]])
    SHADER = ok and sh or false
  end
  return SHADER or nil
end

-- the chosen lamp's cap lit (p = the XdPda screen, k = the lamp 1..4); true = drawn
function M.drawLamp(p, ox, oy, s, k)
  local X46 = require("src.xd.Xd46Pda")
  local c = k and X46.LAMPS[k]
  if not (M.ON and c and p.dev and p.drawDevice44) then return false end
  local g = love.graphics
  local P = require("src.xd.XdPda")
  local keep = P.DEV44
  local d = {}
  for a, b in pairs(keep) do d[a] = b end
  d.hide = {}
  for i = 1, 64 do if i ~= M.LAMP_PART then d.hide[i] = true end end
  d.noBlit = true
  local sh = alphaTest()
  P.DEV44 = d
  local okD = sh and pcall(p.drawDevice44, p, nil, ox, oy, s) -- the caps alone, left in p.canvas44
  P.DEV44 = keep
  local okS = okD and p.canvas44 and pcall(function()
    g.stencil(function() g.circle("fill", ox + c[1] * s, oy + c[2] * s, M.LAMP_R * s) end, "replace", 1)
    g.stencil(function()
      local prev = g.getShader()
      g.setShader(sh)
      g.setColor(1, 1, 1, 1)
      g.draw(p.canvas44, ox, oy)
      g.setShader(prev)
    end, "increment", 1, true)
  end)
  g.push("all")
  if okS then
    g.setStencilTest("greater", 1)
    g.setColor(M.LAMP_COL[1], M.LAMP_COL[2], M.LAMP_COL[3], 1)
    g.rectangle("fill", ox + (c[1] - 20) * s, oy + (c[2] - 20) * s, 40 * s, 40 * s)
    g.setStencilTest()
    M.stats.stencil = M.stats.stencil + 1
  else -- no stencil: round 46's ellipse
    g.setBlendMode("add")
    for i, r in ipairs({ 13, 10, 7 }) do
      g.setColor(0.05, 0.42 + 0.12 * i, 0.05, 1)
      g.ellipse("fill", ox + c[1] * s, oy + c[2] * s, r * s, (r - 2) * s)
    end
  end
  g.setBlendMode("add") -- the glow round the lit cap (Dolphin's soft edge)
  for i, r in ipairs({ 17, 14 }) do
    g.setColor(0.0, 0.18 * i, 0.0, 1)
    g.ellipse("fill", ox + c[1] * s, oy + (c[2] + 1) * s, r * s, (r - 2) * s)
  end
  g.pop()
  M.stats.lamp = k
  return true
end

-- a card label: font 1, condensed (x, y in screen units; s = the 640 x 480 scale); true = drawn
function M.label(p, t, x, y, s, col)
  local ui = p.xui and p:xui()
  if not (M.ON and ui) then return false end
  local g = love.graphics
  g.push()
  g.translate(x, y)
  g.scale(M.LABEL_SX, 1)
  ui.g:text(M.LABEL_FONT, t or "", 0, 0, { scale = M.LABEL_SIZE / 18 * s, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
  g.pop()
  M.stats.label = M.stats.label + 1
  return true
end

-- THE FIELD BEHIND START / THE P*DA: Dolphin p44 halves it as START opens (f20 top strip (63, 70, 72) -> f60 (31, 34, 35),
-- in ~20 frames) and keeps it so under the P*DA's top page (f451). owner = a table to keep the start time on (nil: at once).
M.DIM_A, M.DIM_T = 0.5, 20 / 60
function M.dimField(owner, L)
  if not (M.ON and L and L.view) then return false end
  local k = 1
  if type(owner) == "table" then
    local now = love.timer.getTime()
    owner._dim47 = owner._dim47 or now
    k = math.min(1, (now - owner._dim47) / M.DIM_T)
  end
  local v = L.view
  local g = love.graphics
  g.setColor(0, 0, 0, M.DIM_A * k)
  g.rectangle("fill", v.x, v.y, v.w, v.h)
  g.setColor(1, 1, 1, 1)
  return true
end

-- the memo grid's elements at GRID_A of their alpha (once per window instance)
function M.dimGrid(inst)
  if not (M.ON and inst) or inst._dim47 then return false end
  for _, el in ipairs(inst.els or {}) do
    if el.i >= M.GRID_EL.lo and el.i <= M.GRID_EL.hi and el.obj and el.obj.col then
      el.obj.col[4] = math.floor((el.obj.col[4] or 255) * M.GRID_A)
    end
  end
  inst._dim47 = true
  return true
end

return M
