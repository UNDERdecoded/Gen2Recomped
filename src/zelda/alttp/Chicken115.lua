-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 115: THE MAGIC POWDER ON A CUCCO -> THE CHICKEN LADY.
--
--   Powder_ApplyDamageToSprites (GBA 0x0811822C; Items27's powderHits runs
--     the rest of it): for each slot (15 down) with (frame ^ slot) & 3 == 0,
--     state 9, bump & 0x20 clear and the powder's box over the sprite's:
--     type 0x0B (`cmp r0, #0xb` 0x081182A6) -> only when indoors (+0x9B2,
--     literal at 0x081182CE) and the room's low byte (+0xB36, a copy of the
--     room +0x9DA, literal at 0x08118240) == 1 (`cmp r0, #1` 0x081182E0):
--     0x081183C0 = sprite +0x1082 (sprite_head_dir) = 1 and
--     Sprite_SpawnPoofGarnish (0x080CF6C0). Anywhere else a cucco is left
--     alone (the GBA jumps past the damage call; the SNES would have run
--     Ancilla_CheckDamageToSprite_preset). 0x0D / 0xF3 (`cmp r0, #0xd`
--     0x0811829E, `cmp r0, #0xf3` 0x081182C8): +0x1082 == 0 -> the same;
--     the rest: damage class 10 (`movs r1, #0xa` 0x08118304).
--   Sprite_0B_Cucco (0x080EA6B0): +0x1082 set -> type 0x3D (`movs r1, #0x3d`
--     0x080EA6B6), SpritePrep_LoadProperties (0x080CEB84), subtype + 1,
--     delay 0x30 (0x080EA6D2), sound 0x15 (`movs r0, #0x15` 0x080EA6D6,
--     play-by-id 0x0812A324), ignore_projectile 0x15. Ancillae run before
--     the sprites, so the cucco turns in the powder's frame.
--   Sprite 0x3D with a subtype (0x080F1670 -> Sprite_ChickenLady 0x080F16A0):
--     sprite_D = 1 (0x080F16B0), Lady_Draw (0x080F1708), then unless
--     inactive: at delay 1 (`cmp r0, #1` 0x080F16CE) message 0x180 (`movs
--     r0, #0xc0; lsls #1` 0x080F16D2, Sprite_ShowMessageMinimal 0x080C95C0),
--     graphics = frame >> 4 & 1. No barrier, no solicited talk.
--   The poof (Sprite_SpawnPoofGarnish 0x080CF6C0): garnish type 10 (`movs
--     r1, #0xa` 0x080CF71A) at (x, y + 0x10) (`adds r3, #0x10` 0x080CF70E),
--     garnish_sprite = the sprite's floor, countdown 15 (`movs r0, #0xf`
--     0x080CF76C). Garnish0A (0x080CE5B4, the garnish table 0x08172B78
--     entry 10): one 16 x 16 OAM at (x, y - 16) from the camera, char
--     kChar[countdown >> 3] (literal at 0x080CE5DC), flags kFlags[floor] | 4
--     (literal at 0x080CE5EC), gone when the countdown reaches 0.
--
-- Where it happens: the Kakariko house of room 0x101 (its pots: a cucco
-- under one, kSpawnSecretItems). The cuccos of room 0x108 are left alone
-- (low byte 8).
--
-- OURS: the slot used by the (frame ^ slot) & 3 test is the port's actor
-- index (as Items27); the poof is drawn above the room's sprites; the sprite
-- timer runs while no text box / room scroll holds the room.

local bit = require("bit")
local band, bor, bxor, rshift = bit.band, bit.bor, bit.bxor, bit.rshift

local M = { NAME = "chicken115" }

-- (address, opcode high byte) -> the 8-bit immediate
M.IMM = {
  cucco = { 0x081182A6, 0x2800 }, room = { 0x081182E0, 0x2800 }, buzz = { 0x0811829E, 0x2800 },
  buzz2 = { 0x081182C8, 0x2800 }, cls = { 0x08118304, 0x2100 },
  lady = { 0x080EA6B6, 0x2100 }, delay = { 0x080EA6D2, 0x2100 }, sfx = { 0x080EA6D6, 0x2000 },
  ignore = { 0x080EA6E4, 0x2100 }, ladyD = { 0x080F16B0, 0x2100 }, at = { 0x080F16CE, 0x2800 },
  msg = { 0x080F16D2, 0x2000 },
  gType = { 0x080CF71A, 0x2100 }, gCount = { 0x080CF76C, 0x2000 }, gY = { 0x080CF70E, 0x3300 },
}
-- pc-relative loads -> their literals
M.LIT = { indoors = 0x081182CE, roomCopy = 0x08118240, head = 0x08118246, gChar = 0x080CE5DC, gFlags = 0x080CE5EC }
M.GARNISH = { table = 0x08172B78, poof = 0x080CE5B4 }

local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not rom then return {} end
  local A113 = require("src.zelda.alttp.Ambient113")
  local imm8, lit = A113.imm8, A113.lit
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  -- the garnish table's entry 10 is the poof routine; the lsl after the message's movs
  ok = ok and v.gType and rom:u32(off(M.GARNISH.table + (v.gType - 1) * 4)) == M.GARNISH.poof + 1
       and rom:u16(off(M.IMM.msg[1] + 2)) == 0x0040
  ok = ok and L.indoors == 0x9B2 and L.roomCopy == 0xB36 and L.head == 0x1082
       and band(L.gChar, 0xFF000000) == 0x08000000 and band(L.gFlags, 0xFF000000) == 0x08000000
  if not ok then check(false, "chicken115: the powder's cucco rule / Sprite_0B's turn / the chicken lady / the poof (immediates / literals)") return {} end
  local t = {
    cucco = v.cucco, room = v.room, buzz = { v.buzz, v.buzz2 }, cls = v.cls,
    lady = v.lady, delay = v.delay, sfx = v.sfx, ignore = v.ignore, ladyD = v.ladyD, at = v.at,
    msg = v.msg * 2, garnish = v.gType, count = v.gCount, gy = v.gY,
    chars = { rom:u8(off(L.gChar)), rom:u8(off(L.gChar) + 1) },
    flags = { rom:u8(off(L.gFlags)), rom:u8(off(L.gFlags) + 1) },
  }
  ok = t.cucco ~= t.lady and t.buzz[1] ~= t.cucco and t.cls > 0 and t.delay > t.at and t.count >= 8 and t.count < 32
  check(ok, "chicken115: the numbers agree (types, delay, countdown)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.lady and t
end
M.T = T

-- ------------------------------------------------------------ the powder's cucco rule
-- the room test: indoors and the room's low byte
function M.roomOk(game, t)
  local inside = game.interior
  return game.state == "room" and inside ~= nil and band(inside.room or -1, 0xFF) == t.room
end

-- the poof garnish at the sprite (Sprite_SpawnPoofGarnish)
function M.poof(game, t, s)
  game.poofs115 = game.poofs115 or {}
  local l = game.poofs115
  l[#l + 1] = { x = s.x, y = s.y + t.gy, cd = t.count, floor = (s.lower and 1 or 0),
                room = game.interior and game.interior.room }
  game.chickenPoofs115 = (game.chickenPoofs115 or 0) + 1
end

-- Sprite_0B_Cucco's turn (in the same frame: the ancillae run first)
function M.turn(game, t, s)
  local cb = game.data.roomIdx and game.data.roomIdx.combat
  s.type = t.lady
  s.hp = cb and cb.health and cb.health[t.lady + 1] or s.hp
  s.sub = (s.sub or 0) + 1
  s.npc = true
  s.chicken115 = true
  s.delay115 = t.delay
  s.ignore115 = t.ignore
  s.state, s.vx, s.vy, s.zv = "idle", 0, 0, 0
  s.npcD = t.ladyD
  s.turn115 = game.frame or 0   -- its timer runs from the next frame (decremented before the routine)
  pcall(require("src.zelda.alttp.Sfx").start, game, t.sfx, "chicken115")
  game.chickenLadies115 = (game.chickenLadies115 or 0) + 1
end

-- one powder ancilla's cucco pass (the rest of Powder_ApplyDamageToSprites is Items27's)
function M.powderFrame(game, t, a)
  local acts = game.interior and game.actors
  if not acts or not M.roomOk(game, t) then return end
  local cb = game.data.roomIdx.combat
  local Actors = require("src.zelda.alttp.Actors")
  for i, s in ipairs(acts.list) do
    local k = s.index or i
    if s.type == t.cucco and not s.dead and band(bxor(game.frame or 0, k), 3) == 0
       and band(cb.bump and cb.bump[s.type + 1] or 0, 0x20) == 0 and (s.lower or false) == (a.lower or false) then
      local bx, by, bw, bh = Actors.hitbox(cb, s)
      if Actors.overlapCart(a.x - 8, a.y - 8, 15, 15, bx, by - (s.z or 0), bw, bh) then
        s.head115 = 1
        M.poof(game, t, s)
        M.turn(game, t, s)
      end
    end
  end
end

-- ------------------------------------------------------------ one frame (after the game's)
function M.frame(game)
  local t = T(game)
  if not t or M.disabled then return end
  -- the garnishes: countdown (gone at 0)
  local l = game.poofs115
  if l then
    local room = game.interior and game.interior.room
    local held = game.textBox ~= nil
    for i = #l, 1, -1 do
      local p = l[i]
      if p.room ~= room then table.remove(l, i)
      elseif not held then
        p.cd = p.cd - 1
        if p.cd <= 0 then table.remove(l, i) end
      end
    end
    if #l == 0 then game.poofs115 = nil end
  end
  -- the chicken ladies: sprite_D, the delay, the message
  if game.state ~= "room" or not game.actors then return end
  local inactive = game.textBox ~= nil or game.roomScroll ~= nil
  for _, s in ipairs(game.actors.list or {}) do
    if s.chicken115 and not s.dead then
      s.npcD = t.ladyD
      if not inactive and (s.delay115 or 0) > 0 and s.turn115 ~= (game.frame or 0) then
        s.delay115 = s.delay115 - 1
        if s.delay115 == t.at then
          if game:showMessage(require("src.zelda.alttp.Text").bmgIndex(t.msg)) then   -- the runtime id -> the table index
            game.chickenTalks115 = (game.chickenTalks115 or 0) + 1
          end
        end
      end
    end
  end
end

-- Garnish0A
function M.draw(game)
  local t = T(game)
  local l = game.poofs115
  if not (t and l) then return end
  local spr = game.shadowSprites and game:shadowSprites()
  if not (spr and spr.oam) then return end
  local cam = (game.state == "room" and game.interior and game.roomCam) or game.cam
  if not cam then return end
  local bx0, by0, bx1, by1 = require("src.zelda.alttp.Wide117").bounds(game, 0, 0, 256, 256)   -- r117: a wide / zoomed view's own edges
  for _, p in ipairs(l) do
    local x, y = p.x - cam.x, p.y - cam.y
    if x >= bx0 and x < bx1 and y >= by0 and y < by1 then
      local ch = t.chars[rshift(p.cd, 3) + 1] or t.chars[2]
      spr:oam(x, y - 16, ch, bor(t.flags[p.floor + 1] or t.flags[1], 4), 2)
      game.chickenPoofDraws115 = (game.chickenPoofDraws115 or 0) + 1
    end
  end
end

function M.install(G)
  if G.chicken115Installed then return end
  G.chicken115Installed = true
  -- the powder's pass (before Items27's: the same frame, the same boxes)
  local updAnc0 = G.updateAncillae
  function G:updateAncillae(...)
    local t = T(self)
    if t and not M.disabled and self.anc then
      for _, a in ipairs(self.anc) do
        if a.kind == "powder" and not a.gone then pcall(M.powderFrame, self, t, a) end
      end
    end
    return updAnc0(self, ...)
  end
  local up0 = G.update
  function G:update(dt, ...)
    local r = up0(self, dt, ...)
    pcall(M.frame, self)
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.poofs115 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
  -- the chicken lady: no barrier, no solicited talk
  local A = require("src.zelda.alttp.Actors")
  local solid0 = A.solidAt
  function A:solidAt(x, y)
    local hid
    for _, a in ipairs(self.list or {}) do
      if a.chicken115 and not a.dead then hid = hid or {}; hid[#hid + 1] = a; a.dead = true end
    end
    if not hid then return solid0(self, x, y) end
    local ok, r = pcall(solid0, self, x, y)
    for _, a in ipairs(hid) do a.dead = false end
    if not ok then error(r) end
    return r
  end
  local N = require("src.zelda.alttp.Npc")
  local talk0 = N.talk
  function N.talk(game, a)
    if a and a.chicken115 then return false end
    return talk0(game, a)
  end
end

return M
