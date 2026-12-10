-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 110: TWO MORE PIECES OF THE CREDIT SCENES.
--
--   * THE SMITHS' SHADOW (scene 11). Smithy_Draw (0x080D37A0, traced with
--     the r110 kit) draws the two records, then SpriteDraw_Shadow (`bl
--     0x080C6230` at 0x080D37E6) = Sprite_DrawShadowEx(k, 10) (`movs r1, #0xa`
--     0x080C6236): the shadow at the sprite's ground spot (the hop's z left
--     out), drawn before the smith here (the GBA's later OAM is behind).
--   * THE ZORA SPLASHES (scene 6, type 0x55, state 1, graphics 5 then 6 from
--     the case's tables): the case runs the sprite's main, Zora_Draw -- the
--     port's OwEnemies27 draw of 0x55 (kSprite_Zora tables, read at import).
--
-- OURS: the ripple of King Zora's own rise is his own draw (Zora52).

local bit = require("bit")
local band = bit.band

local M = { NAME = "credits110" }

M.CODE = {
  smithDraw = 0x080D37A0, shadowCall = { 0x080D37E6, 0x080C6230 },
  shadowAmt = 0x080C6236,   -- movs r1, #0xa
  shadowEx = { 0x080C6238, 0x080C57F8 },
}
M.SMITH, M.ZORA = 0x1A, 0x55

local function off(a) return a - 0x08000000 end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  t.shadow = imm(rom, C.shadowAmt, 0x2000)
  local ok = blTarget(rom, C.shadowCall[1]) == C.shadowCall[2] and blTarget(rom, C.shadowEx[1]) == C.shadowEx[2]
             and t.shadow and t.shadow > 0 and true or false
  check(ok, "credits110: the smiths' shadow (Smithy_Draw -> SpriteDraw_Shadow)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.shadow and t
end
M.T = T

function M.drawActor(spr, a, x, y, frame, game)
  if M.disabled then return nil end
  if a.type == M.SMITH then
    local t = T(game)
    if t and spr.drawShadow then
      local st = game.credits107
      local s = st and st.S and a.k and st.S[a.k]
      pcall(spr.drawShadow, spr, x, y + ((s and s.z) or 0), M.SMITH, t.shadow)
      game.credits110Shadows = (game.credits110Shadows or 0) + 1
    end
    return nil   -- the smith himself: Credits108
  elseif a.type == M.ZORA then
    local OE = require("src.zelda.alttp.OwEnemies27")
    local ok, r = pcall(OE.draw, spr, { type = M.ZORA, ai = a.ai or 1, gfx = a.gfx or 0, oam = a.oam }, x, y, frame)
    if ok and r then
      if game then game.credits110Zora = (game.credits110Zora or 0) + 1 end
      return true
    end
    return nil
  end
  return nil
end

function M.install(G)
  if G.credits110Installed then return end
  G.credits110Installed = true
  local C8 = require("src.zelda.alttp.Credits108")
  local d0 = C8.drawActor
  C8.drawActor = function(spr, a, x, y, frame)
    local r = M.drawActor(spr, a, x, y, frame, C8.game)
    if r ~= nil then return r end
    return d0(spr, a, x, y, frame)
  end
end

return M
