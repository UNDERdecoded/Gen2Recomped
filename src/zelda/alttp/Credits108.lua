-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 108: THE CREDIT SCENES' OWN SPRITES (the ones the cartridge runs
-- through the sprite's own routine).
--
-- Credits107 drew a scene's "preexisting" sprites only when the port had a
-- drawing for the type, so the smiths, the lumberjacks, King Zora, the fairy
-- queen, the Master Sword and the flute boy's animals were missing. The GBA
-- (traced, kit r108/py108):
--
--   * HOW THEY RUN. A case sets the slot's type / OAM flags / graphics and
--     calls the sprite's main through the sprite table (0x080C33FC: `ldr r2,
--     =0x08174138`, type * 4): the main draws the sprite with those graphics;
--     its AI returns at the inactive check. The smithy's case (0x080BA540)
--     instead clears the module byte and sets state 9 around the call
--     (Credits_SpriteDraw_ActivateAndRunSprite): Smithy_Main runs.
--   * THE SMITHS (scene 11, R <= 0x16F). Smithy_Main's hammer (0x080D30D8):
--     B (+0xF72) counts down; at 0 the step A (+0xF62) goes on (& 7),
--     graphics = kSmithy_Gfx[A], B = kSmithy_B[A]; step 1 hops (z speed 16),
--     drawn by kSmithy_Dmd[graphics * 2 + D] (Smiths.lua's tables). After the
--     call the case (0x080BA66A) starts the spark: B == 0x0F and A == 4 ->
--     delay of slot k + 2 = 0x0F (`cmp r1, #0xf`, `cmp r0, #4`), drawn by
--     Credits107's spark (kEnding_Case11_Gfx[delay]).
--   * THE LUMBERJACKS (scene 8): Lumberjacks_Draw (0x080F22AC): 11 records
--     (`movs r2, #0xb`) of graphics * 0x58 (`movs r1, #0x58`) from `ldr r2,
--     =0x081790CC`.
--   * THE FLUTE BOY'S RABBITS / BIRDS (0x9F / 0xA0, scene 9): OAM flags =
--     (flags & 0xBF) | kFlip[D] (`ldr r3, =0x08174B54` / `=0x08174B68`), one
--     large OAM by the sprite's single-draw tables (0x080C6240).
--   * KING ZORA (scene 6, state 3, graphics 0 / 1): Zora52's tables; the
--     Master Sword (scene 15): Grove's pedestal OAMs; the fairy queen (scene
--     10): Sprites31's queen.
--   * LINK'S SWORD AND SHIELD (scene 5, 0x080B9E94): link_dma_var3 (+0x1742)
--     = 0 and var4 (+0x1743) = kEnding_Case5_Tab0[j] (`ldr r0, =0x08170FAC`):
--     chars 5 / 0x25 / 7 from the weapon strip (Weapon.lua, the player's
--     sword and shield types).
--
-- Every number above is read at import ({} -> Credits107's own drawing).
-- OURS: the witch (0x36: her stirring draw 0x080D17F4 is not ported), the
-- fairies (0xE3) and the Zora splashes (0x55) are still not drawn; the
-- smiths' shadow (0x080C6230) is not drawn; the spark the smith's own AI also
-- spawns into a free slot is not run by the credits (not drawn on the GBA).

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "credits108" }

M.CODE = {
  lumber = { lit = 0x080F22D0, stride = 0x080F22CC, count = 0x080F22BA },
  flip9F = 0x080D1C0A, flipA0 = 0x080D1C80,
  spark = { b = 0x080BA672, a = 0x080BA67E, slot = 0x080BA682 },   -- cmp r1, #0xf; cmp r0, #4; adds r0, r7, #2
  runMain = 0x080C3412,   -- ldr r2, =the sprite table
  case5 = { zero = 0x080B9E5C, var3 = 0x080B9E94, tab0 = 0x080B9E9A, var4 = 0x080B9EA0 },   -- movs r4, #0; ldr r3, =0x1742; ldr r0, =kEnding_Case5_Tab0; adds r3, #1
}
M.TYPES = { smith = 0x1A, lumber = 0x2C, zora = 0x52, sword = 0x62, queen = 0x72, rabbit = 0x9F, bird = 0xA0 }

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = true
  local tab = ldrLit(rom, C.runMain)
  ok = ok and tab and tab >= 0x08000000 and true or false
  local lp = ldrLit(rom, C.lumber.lit)
  t.lStride, t.lCount = imm(rom, C.lumber.stride, 0x2000), imm(rom, C.lumber.count, 0x2000)
  ok = ok and lp and t.lStride and t.lCount and t.lStride == t.lCount * 8 and true or false
  if ok then
    t.lumber = {}
    for i = 0, t.lCount * 3 - 1 do
      local o = off(lp) + i * 8
      local x, y = rom:u16(o), rom:u16(o + 2)
      t.lumber[i + 1] = { x >= 0x8000 and x - 0x10000 or x, y >= 0x8000 and y - 0x10000 or y, rom:u8(o + 4), rom:u8(o + 5), rom:u8(o + 7) }
    end
  end
  local f9, fa = ldrLit(rom, C.flip9F), ldrLit(rom, C.flipA0)
  ok = ok and f9 and fa and true or false
  if ok then t.flip = { [0x9F] = { rom:u8(off(f9)), rom:u8(off(f9) + 1) }, [0xA0] = { rom:u8(off(fa)), rom:u8(off(fa) + 1) } } end
  t.sparkB, t.sparkA = imm(rom, C.spark.b, 0x2800), imm(rom, C.spark.a, 0x2800)
  local sl = rom:u16(off(C.spark.slot))
  t.sparkSlot = band(sl, 0xFFC0) == 0x1C80 and band(rshift(sl, 6), 7) or nil   -- adds rd, rn, #imm3
  ok = ok and t.sparkB and t.sparkA and t.sparkSlot and true or false
  -- scene 5: link_dma_var3 (+0x1742, the sword) = 0, var4 (+0x1743, the shield) = Case5_Tab0[j]
  local C5 = C.case5
  t.var3 = imm(rom, C5.zero, 0x2000)
  ok = ok and t.var3 ~= nil and band(rom:u16(off(C5.zero)), 0x0700) == 0x0400 and ldrLit(rom, C5.var3) == 0x1742
       and ldrLit(rom, C5.tab0) and rom:u16(off(C5.var4)) == 0x3301 and true or false
  if ok then t.c5Tab0 = { [0] = rom:u8(off(ldrLit(rom, C5.tab0))), rom:u8(off(ldrLit(rom, C5.tab0)) + 1) } end
  -- the sprite table's entries for the types handled here (their mains exist)
  if ok then
    for _, ty in pairs(M.TYPES) do
      local p = rom:u32(off(tab) + ty * 4)
      if p < 0x08000000 or p >= 0x08800000 then ok = false end
    end
  end
  check(ok, "credits108: the credit scenes' own sprites (lumberjacks' records, the animals' flips, the smiths' spark rule)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.lumber and t
end
M.T = T

-- ------------------------------------------------------------ the smiths' hammer
-- one Smithy_Main frame on a credits slot (the port's Smiths.lua rules)
function M.smithStep(s, tb)
  -- z: Sprite_MoveZ with gravity 2 (lands at 0)
  if (s.zv or 0) ~= 0 or (s.z or 0) > 0 then
    s.zv = (s.zv or 0) - 2
    local z = (s.z or 0) * 16 + (s.zf or 0) + s.zv
    s.z, s.zf = math.floor(z / 16), z % 16
    if s.z < 0 then s.z, s.zf, s.zv = 0, 0, 0 end
  end
  if (s.B or 0) == 0 then
    local k = s.A or 0
    s.A = band(k + 1, 7)
    s.gfx, s.B = tb.hammerGfx[k + 1] or 0, tb.hammerB[k + 1] or 0
    if k == 1 then s.zv = 16 end
  else
    s.B = s.B - 1
  end
end

-- ------------------------------------------------------------ drawing
local function lumberDraw(spr, t, a, x, y)
  local f = band(a.oam or 0, 0xCF)
  spr:drawDmd(a, t.lumber, (a.gfx or 0) * t.lCount, t.lCount, x, y, f)
  return true
end
local function animalDraw(spr, t, a, x, y)
  local info = spr.info
  local ch = info.single2[(info.single1[a.type + 1] or 0) + (a.gfx or 0) + 1]
  if not ch then return false end
  local fl = bor(band(a.oam or 0, 0xBF), (t.flip[a.type] or {})[(a.D or 0) + 1] or 0)
  spr:oam(x, y, ch, band(fl, 0xCF), 2)
  return true
end

function M.drawActor(spr, a, x, y, frame)
  local game = M.game
  local t = game and T(game)
  if not t or M.disabled then return nil end
  local ty = a.type
  if ty == M.TYPES.smith then
    local Sm = require("src.zelda.alttp.Smiths")
    return Sm.draw(spr, { sub2 = 0, gfx = a.gfx or 0, D = a.D or 0, z = 0 }, x, y, frame)
  elseif ty == M.TYPES.lumber then return lumberDraw(spr, t, a, x, y)
  elseif ty == M.TYPES.rabbit or ty == M.TYPES.bird then return animalDraw(spr, t, a, x, y)
  elseif ty == M.TYPES.zora then
    return require("src.zelda.alttp.Zora52").draw(spr, { ai = a.ai or 3, gfx = a.gfx or 0 }, x, y, nil)
  elseif ty == M.TYPES.sword then
    return require("src.zelda.alttp.Grove").draw(spr, { sub = 0, ai = 0 }, x, y)
  elseif ty == M.TYPES.queen then
    local S31 = require("src.zelda.alttp.Sprites31")
    return S31.draw(spr, { type = 0x72, queen = true, qgfx = a.gfx or 0, z = 0 }, x, y, frame, nil)
  end
  return nil
end

-- Link's sword / shield chars in scene 5 (Weapon.lua's strip, the player's sword / shield types)
function M.linkWeapon(game, d, x, y)
  local t = T(game)
  local st = game.credits107
  if not (t and st and st.k == 5) or M.disabled then return false end
  local W = require("src.zelda.alttp.Weapon")
  if not W.available(game.data) then return false end
  M._w = M._w and M._w.data == game.data and M._w or W.new(game.data)
  local w = M._w.w
  local j = st.S[2] and st.S[2].gfx or 0
  local d3, d4 = t.var3, t.c5Tab0[j] or 0
  local char, flags = d[4], d[5]
  local td = char + band(flags, 0xC0) * 256
  local sw, sh = game.swordType or 1, game.shieldType or 1
  if W.SWORD_CHARS[char] then
    local src = (w.swordDma[math.floor(d3 / 2) + 1] or w.stripBase) - w.stripBase
    M._w:drawWord(td, x, y, d[6] == 2, W.SWORD_CHARS, src, sw, sh)
  elseif W.SHIELD_CHARS[char] then
    local src = (w.shieldDma[math.floor(d4 / 2) + 1] or (w.stripBase + 0x300)) - w.stripBase - 0x300
    M._w:drawWord(td, x, y, d[6] == 2, W.SHIELD_CHARS, src + 24 * 32, sw, sh)
  else
    return false
  end
  game.credits108Weapon = (game.credits108Weapon or 0) + 1
  return true
end

function M.install(G)
  if G.credits108Installed then return end
  G.credits108Installed = true
  local C7 = require("src.zelda.alttp.Credits107")
  C7.linkWeapon = function(game, d, x, y)
    local ok, r = pcall(M.linkWeapon, game, d, x, y)
    if not ok and not M.err then M.err = tostring(r); print("credits108: " .. M.err) end
    return ok and r
  end
  -- the smithy's case: Smithy_Main on slots 0 / 1, then the spark rule
  local c11 = C7.CASE and C7.CASE[11]
  if c11 then
    C7.CASE[11] = function(c)
      local game = M.game
      local t = game and T(game)
      local sm = game and game.data.t.smith
      if t and sm and sm.hammerGfx and not M.disabled and c.R <= 0x16F then
        for k = 0, 1 do
          local s = c.S[k]
          M.smithStep(s, sm)
          if s.B == t.sparkB and s.A == t.sparkA then c.S[k + t.sparkSlot].dm = t.sparkB end
        end
        game.credits108Smith = (game.credits108Smith or 0) + 1
      end
      return c11(c)
    end
  end
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.endingUpdate
  if up0 then
    function E.endingUpdate(game, ...)
      M.game = game
      return up0(game, ...)
    end
  end
  local S = require("src.zelda.alttp.Sprites")
  local da0 = S.drawActor
  function S:drawActor(a, x, y, frame, room)
    if a.credits then
      local ok, r = pcall(M.drawActor, self, a, x, y, frame)
      if ok and r ~= nil then
        if r and M.game then M.game.credits108Draws = (M.game.credits108Draws or 0) + 1 end
        return r
      end
      if not ok and not M.err then M.err = tostring(r); print("credits108: " .. M.err) end
    end
    return da0(self, a, x, y, frame, room)
  end
end

return M
