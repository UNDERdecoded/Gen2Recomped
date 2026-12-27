-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (-- xdparty3, user request 2026-12-25: "the party menu shows Pokemon that are Shadow like the game does, both
-- in battle and from the start menu"). What the game does, filmed in Dolphin (kit xd/bag2, states sh1in / sh2in / sh4in = a
-- Shadow TEDDIURSA poked into the party: +0xBA = Shadow id 1, its Shadow record state 3, gauge 1000 of 3000):
--   * the PARTY SCREEN (START menu POKeMON, the battle's POKeMON command, big and small panels): a Shadow member's panel is
--     the purple one (pocket_menu uv_pkm_panel_01) - and nothing else changes: the face, the name's colour, "Lv N", the HP
--     bar and numbers are a normal member's; no heart gauge or SHADOW tag on the panel. The member window's rows are the
--     usual ones (field SUMMARY / SWITCH / ITEM / CANCEL, battle SHIFT / SUMMARY / CANCEL). Xd11Party already drew this.
--   * the field's small panels (members 3 .. 6) have the battle's small-panel rows (name + "Lv N" on one row, the HP mark +
--     bar + numbers on the second) and reach x 626 - the port's had no HP bar and Lv under the name (Dolphin sh2 f350).
--   * the SUMMARY: the model in its box is NOT tinted; blue-violet flame wisps with lilac streaks and a few white specks
--     rise over and round it, thickest over the lower half (Dolphin sh2 f650 .. f1050, sh3 f940 .. f1260). The info / heart
--     gauge / Shadow move rows were already Xd38Summary's.
-- RECONSTRUCTED: the summary's aura is the game's particle effect (not decoded); this draws wisps of the same colours,
-- density and motion by the clock. XDSHADOW3=0 = the old pink aura + tint and the old field small panels.

local M = {}
M.ON = os.getenv("XDSHADOW3") ~= "0"
M.stats = { auras = 0 }

-- the field's small panels: the battle's rows (Xd11Party.SMALL2) on a wider panel (Dolphin sh2 f350: x 283 .. 626)
M.FIELD_SMALL_W = 343
M.FIELD_SMALL2 = { lv = { 200, 6 }, hp = { 66, 29 }, bar = { 93, 35, 136, 7 }, numR = 16 }

M.TINT = { 1, 1, 1 }
M.WISP = { 0.46, 0.24, 1.0 }   -- the wisps' blue-violet (Dolphin f750: ~ (120, 60, 250) at the thick parts)
M.STREAK = { 0.78, 0.62, 1.0 } -- the lilac streaks along the wisps' edges
M.BACK = { 0.36, 0.14, 0.85 }  -- the silhouette's glow behind the model
M.WISPS, M.WISP_A, M.GLOW_A, M.BACK_A, M.STREAK_A = 44, 0.4, 0.14, 0.32, 0.5 -- xdparty3 r2: by eye against Dolphin sh2 f750 (r1's 0.2 was too faint)
M.WISPS, M.WISP_A, M.GLOW_A, M.BACK_A, M.STREAK_A, M.SIL_A = 56, 0.55, 0.22, 0.3, 0.45, 0.1 -- xdparty3 r3: soft sprites (r2's hard ellipses covered the model)
M.WISP_W, M.WISP_H = { 3, 5 }, { 9, 14 } -- xdparty3 r3: half-widths (x s): thin rising wisps
M.WISPS, M.WISP_A, M.GLOW_A, M.STREAK_A, M.SIL_A = 96, 0.95, 0.4, 0.4, 0.07 -- xdparty3 r4: r3's soft sprites too faint by eye (Dolphin f650 / f750)
M.WISP_W, M.WISP_H = { 6, 8 }, { 12, 18 } -- xdparty3 r4
M.STREAK = { 0.86, 0.56, 1.0 } -- xdparty3 r4: pinker lilac (r3's read as white hairs)

local function rnd(k) return (k * 7919 % 997) / 997 end

-- xdparty3 r3: a soft round sprite (alpha (1 - r)^2) the wisps are drawn with - hard ellipses read as blobs, not smoke
local soft = nil
local function softSprite()
  if soft == nil then
    soft = false
    pcall(function()
      local n = 64
      local d = love.image.newImageData(n, n)
      d:mapPixel(function(px, py)
        local dx, dy = (px + 0.5) / n * 2 - 1, (py + 0.5) / n * 2 - 1
        local r = math.min(1, math.sqrt(dx * dx + dy * dy))
        return 1, 1, 1, (1 - r) ^ 2
      end)
      soft = love.graphics.newImage(d)
    end)
  end
  return soft or nil
end
local function blob(px, py, rw, rh, rot)
  local g = love.graphics
  local img = softSprite()
  if img then g.draw(img, px, py, rot or 0, 2 * rw / 64, 2 * rh / 64, 32, 32)
  else g.push(); g.translate(px, py); g.rotate(rot or 0); g.ellipse("fill", 0, 0, rw * 0.6, rh * 0.6); g.pop() end
end

-- the aura (behind = before the model is drawn, front = after); cv = the model's canvas, x, y, w, h its box
function M.aura(cv, x, y, w, h, alpha, s, front)
  local g = love.graphics
  local t = love.timer.getTime()
  alpha = alpha or 1
  g.push("all")
  g.setScissor(math.floor(x), math.floor(y), math.max(1, math.floor(w)), math.max(1, math.floor(h)))
  if not front then
    g.setBlendMode("add") -- xdparty3 r4: a violet halo, not r3's dark copies (they read as dark ears over the head)
    for k = 1, 6 do -- the model's silhouette, spread upward, faint
      local sc = 1 + 0.05 * k
      local wob = math.sin(t * 2.1 + k) * 3 * s
      g.setColor(M.BACK[1], M.BACK[2], M.BACK[3], M.SIL_A * alpha) -- xdparty3 r3
      g.draw(cv, x + w / 2 + wob, y + h / 2 - k * 2.5 * s, 0, sc, sc, w / 2, h / 2)
    end
    g.setBlendMode("alpha") -- xdparty3 r4
    for k = 1, 18 do -- wisps behind the model
      local sd = rnd(k + 40)
      local life = 2.2 + 1.4 * sd
      local ph = ((t + sd * 11) % life) / life
      local px = x + w * (0.12 + 0.76 * ((k * 0.618) % 1)) + math.sin(t * 1.3 + k * 2) * 8 * s
      local py = y + h * (1.0 - 0.95 * ph)
      local rw, rh = (10 + 12 * sd) * s, (22 + 26 * sd) * s * (0.7 + ph)
      g.setColor(M.WISP[1], M.WISP[2], M.WISP[3], M.BACK_A * alpha * math.sin(ph * math.pi))
      blob(px, py, rw, rh, 0) -- xdparty3 r3: soft
    end
  else
    g.setBlendMode("alpha")
    for pass = 1, 2 do -- wisps in front, thickest over the lower half (pass 2 = an additive glow over the same wisps) -- xdparty3 r2: thicker, as Dolphin f750
      if pass == 2 then g.setBlendMode("add") end
      for k = 1, M.WISPS do
        local sd = rnd(k)
        local life = 1.8 + 1.2 * sd
        local ph = ((t + sd * 9) % life) / life
        local lo = (k % 3 ~= 0) -- two of three start low
        local px = x + w * (0.16 + 0.68 * ((k * 0.618) % 1)) + math.sin(t * 1.7 + k) * 7 * s
        local py = y + h * ((lo and 1.02 or 0.8) - (lo and 0.6 or 0.75) * ph)
        local rw, rh = (M.WISP_W[1] + M.WISP_W[2] * sd) * s, (M.WISP_H[1] + M.WISP_H[2] * sd) * s * (0.6 + ph) -- xdparty3 r3: thinner
        local a = math.sin(ph * math.pi)
        g.setColor(M.WISP[1], M.WISP[2], M.WISP[3], (pass == 1 and M.WISP_A or M.GLOW_A) * alpha * a)
        blob(px, py, rw, rh, math.sin(t * 0.9 + k) * 0.35) -- xdparty3 r3: soft
      end
    end
    g.setBlendMode("add")
    g.setLineWidth(math.max(1, 1.4 * s))
    for k = 1, 14 do -- lilac streaks (curling wisp edges)
      local sd = rnd(k + 90)
      local life = 1.5 + sd
      local ph = ((t + sd * 7) % life) / life
      local px = x + w * (0.15 + 0.7 * ((k * 0.382) % 1))
      local py = y + h * (0.98 - 0.85 * ph)
      local len = (14 + 20 * sd) * s
      g.setColor(M.STREAK[1], M.STREAK[2], M.STREAK[3], M.STREAK_A * alpha * math.sin(ph * math.pi))
      local pts = {} -- xdparty3 r3: a curling filament (6 points), not a chevron
      for j = 0, 5 do pts[#pts + 1] = px + math.sin(t * 2 + k + j * 0.9) * 4 * s * (j / 5); pts[#pts + 1] = py - len * j / 5 end
      g.line(pts)
    end
    for k = 1, 10 do -- white specks
      local sd = rnd(k + 300)
      local life = 1.2 + sd
      local ph = ((t + sd * 5) % life) / life
      local px = x + w * (0.1 + 0.8 * ((k * 0.732) % 1))
      local py = y + h * (0.9 - 0.85 * ph)
      g.setColor(1, 1, 1, 0.55 * alpha * math.sin(ph * math.pi))
      g.circle("fill", px, py, 1.1 * s)
    end
  end
  g.pop()
  M.stats.auras = M.stats.auras + 1
end

return M
