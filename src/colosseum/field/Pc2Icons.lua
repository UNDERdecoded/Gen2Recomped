-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PC'S POKeMON ICONS AND THE SHADOW FLASH (front round 2b, user bug), for field/Pc33Draw
-- (one "-- front" hook in its drawFace: the box grid, the party panel and the held POKeMON).
--
-- FROM THE GAME'S CODE (start.dol, USA):
--   * the box grid's icon elements (2087..2176, 64 x 64; the element -> box / slot table at
--     0x80267518) draw with callback 0x80056084, the PC's party panel (2182, 1583..) with
--     0x80053ED8, the held POKeMON with 0x80056C54: each binds the texture 0x80057F94 gives -
--     NOT the battle HUD's face: species field 0x5A (0x8012640C -> 0x8011E264) = the species
--     row's u32 at +0x110 (+0x118 when shiny, field 0xC1), a 64 x 64 picture of poke_body.fsys
--     (archive 0x48A: body### / body###_c); Unown (species 0xC9) takes its letter's row of the
--     table at 0x802676F0 (28 rows: normal, shiny) by field 0x6F -> 0x80122334 (the letter).
--     The panel on the left (3380, callback 0x80053778) draws the 3D model (kept as it is).
--   * a SHADOW POKeMON's icon (0x80057DE8: 0x8011FC74 non-zero) is drawn with TEV stage 0
--     colour = TEXC + RASC x RASA, alpha = TEXA (0x800DC0D4 / 0x800DBFD4), the vertex colour
--     (0x3C, 0x0C, 0xFF, a): a purple ADDED over the picture's own pixels, a = 255 x k with k
--     a triangle 0 -> 1 -> 0 over one second (phase += 1/60 a frame, wrapping above 1.0;
--     k = 2p below 0.5, else 2 - 2p): r13 - 0x62AC for the grid / held, r13 - 0x62D0 for the
--     party panel (0x800544A8), the same rule. No other menu calls 0x80057DE8 or draws the
--     colour 0x3C / 0x0C / 0xFF (the party menu and the summary do not flash).
-- RECONSTRUCTED: the Unown letter is the Gen 3 rule on the personality (the game's 0x80122334
-- is not read); the icon sits on the port's slot rectangle.

local I = {}
I.OFF = false
I.FLASH = { 0x3C / 255, 0x0C / 255, 0xFF / 255 }
I.PERIOD = 1.0
I.stats = { icons = 0, shadow = 0, missing = 0 }

local function doc(f) return f and f.cache and require("src.colosseum.front.Front1Import").load(f.cache) or nil end

-- pure: the triangle k (0..1) for a phase in [0, 1)
function I.flashK(p)
  p = p % 1
  if p < 0.5 then return 2 * p end
  return 2 - 2 * p
end

-- pure: Unown's letter from the personality (Gen 3 rule)
function I.unownLetter(pid)
  pid = math.floor(pid or 0)
  local function b(sh) return math.floor(pid / 2 ^ sh) % 4 end
  return (b(24) * 64 + b(16) * 16 + b(8) * 4 + b(0)) % 28
end

-- pure: the icon's texture name for a POKeMON (nil when the cache has none)
function I.iconName(d, m)
  if not (d and m and m.species) then return nil end
  local k = m.shiny and 2 or 1
  local ids
  if m.species == 0xC9 and d.unownBody then ids = d.unownBody[I.unownLetter(m.pid)] end
  ids = ids or (d.body and d.body[m.species])
  local id = ids and (ids[k] ~= 0 and ids[k] or ids[1])
  return id and d.bodyById and d.bodyById[id] or nil
end

local shader
local function flashShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
      vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { float a = Texel(t, uv).a; return vec4(c.rgb * a, 0.0); }
    ]])
    shader = ok and sh or false
  end
  return shader or nil
end

-- the hook: draw the icon (and the Shadow flash); true when drawn, nil to let the old face draw
function I.draw(f, ui, m, x, y, size, alpha)
  if I.OFF then return nil end
  local d = doc(f)
  local name = I.iconName(d, m)
  local t = name and d.textures and d.textures[name]
  if not t then I.stats.missing = I.stats.missing + 1; return nil end
  ui.doc.textures[name] = ui.doc.textures[name] or t
  local g = love.graphics
  -- the game's icons are 64 x 64 on 64-pixel slots: the port's call asks 56 inside a 4-pixel margin
  local s = size >= 50 and size + 8 or size
  local ox, oy = x - (s - size) / 2, y - (s - size) / 2
  g.setColor(1, 1, 1, alpha or 1)
  ui:drawRect(name, 0, 0, t.w, t.h, ox, oy, s, s)
  I.stats.icons = I.stats.icons + 1
  if m.shadow then
    local now = love.timer and love.timer.getTime() or 0
    local k = I.flashK(now / I.PERIOD)
    local sh = flashShader()
    if sh and k > 0 then
      g.push("all")
      g.setShader(sh)
      g.setBlendMode("add", "premultiplied")
      g.setColor(I.FLASH[1] * k, I.FLASH[2] * k, I.FLASH[3] * k, 1)
      ui:drawRect(name, 0, 0, t.w, t.h, ox, oy, s, s)
      g.pop()
    end
    I.stats.shadow = I.stats.shadow + 1
  end
  g.setColor(1, 1, 1, 1)
  return true
end

return I
