-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 101: knocked sprites fall into pits; sprites keep off tiles they
-- cannot stand on. Traced on the GBA.
--
-- The user's bug: in Agahnim's tower (room 0x40, the walkways over the black
-- pits) knocked knights did not fall and walked on the black. Three port
-- gaps:
--   1. Sprite_ReturnIfRecoiling (0x080C1FD0): on its move frames the recoil
--      speeds become the speeds, and unless the bump byte (+0xEA5) has 0x80
--      Sprite_CheckTileCollision (0x080C79D0) runs; a wall bit (& 0xF) stops
--      that axis' recoil (<= 3: x, else y) and the sprite does not move that
--      frame, else Sprite_MoveXY. The port moved every recoiling sprite with
--      Link's walking test (Actors.recoilStep / walkable: four corner points,
--      pits passable), never the sprite's probe points, and never ran the
--      floor probe.
--   2. The floor probe (SingleLayer's tail, 0x080C70E8): no flier (flags5
--      0x80), z 0, the tile at probe 0x34 is 0x20 and kSpriteInit_Flags bit 0
--      (the pit-fallers 0x0B, 0x13, 0x26, 0x41-0x4B) -> indoors sprite state
--      5 with delay 0x5F (0x3F for 0x13 / 0x26, `movs` at 0x080C7232 /
--      0x080C720C), outdoors Sprite_Func8 (0x080C8094: state 1, delay 0x1F).
--      Only Hera's beetle / Mini Helmasaur had it (SpritePit.lua).
--   3. Guard.lua's pit rule was the wrong way round (r42 fixed Palace.lua's,
--      not the guards'): a guard walked over pits and could not be knocked in.
-- SpriteModule_Fall2 (state 5, 0x080C8784): delay 0 -> gone, death flag (no
-- prize). Delay >= 0x40: the sprite is drawn as it stands (its routine runs
-- and returns: not active) with Sprite_DrawDistress_custom (0x080EA860: four
-- chars at the X / Y tables, while (delay + 0x14) & 0x18); an OAM-flags-5
-- sprite skips to 0x3F. Below: kSpriteFall_Tab1[delay >> 1] (+ Tab4[D] below
-- 12) -> SpriteDraw_FallingHumanoid (0x080C8998: 4 entries when q < 12 and
-- q & 3 == 0, else 1, from the X / Y / Char / Flags / Ext tables), and on
-- frames where (frame & Tab3[delay >> 3]) == 0 the drift at recoil / 4 (the
-- recoil zeroed once probe 0x34 is off the pit). SpriteModule_Fall1 (state
-- 1, outdoors, 0x080C8AD8): delay 0 -> gone; SpriteFall_Draw (0x080C8B88:
-- one 8 x 8 char kSpriteFall_Char[delay >> 2] at +4 / +4).
-- Every table address is read from the routines' literal pools at import;
-- the immediates are checked.
--
-- Also: the round-6 stand-in walkers (Actors.soldier for 0x44-0x4A, the
-- critters, the secret critters) tested Link's collision; with the import's
-- sprite tables they now test the sprite's own probe points (A.walkable101).
-- OURS: no sounds (0x65 / 0x6C / 0x31 / 0x20); the probe runs on every
-- recoil move frame; sloped tiles count as walls (as Guard.lua).

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "fall101" }

M.FALL2 = 0x080C8784
M.HUMAN = 0x080C8998
M.FALL1D = 0x080C8B88
M.DISTRESS = 0x080EA860
-- literal loads (ldr rX, [pc, #]) and immediates checked at import
M.LITS = {
  tab1 = 0x080C8890, tab4 = 0x080C889E, tab3 = 0x080C88C6,
  hx = 0x080C8A36, hy = 0x080C8A4C, hchar = 0x080C8A5E, hflags = 0x080C8A64, hext = 0x080C8A78,
  fchar = 0x080C8BAA, dx = 0x080EA894, dy = 0x080EA8A4, dword = 0x080EA8B6,
}
M.IMMS = {   -- address, expected halfword (the value is the low byte)
  stand = { 0x080C87B8, 0x2A3F },    -- cmp r2, #0x3f (delay >= 0x40 stands)
  oam5 = { 0x080C87C4, 0x2805 },     -- cmp r0, #5 (oam flags)
  skip = { 0x080C87C8, 0x203F },     -- movs r0, #0x3f
  delayHH = { 0x080C720C, 0x213F },  -- movs r1, #0x3f (0x13 / 0x26)
  delay = { 0x080C7232, 0x215F },    -- movs r1, #0x5f
  owState = { 0x080C80A2, 0x2201 },  -- movs r2, #1 (Sprite_Func8)
  owDelay = { 0x080C80AC, 0x211F },  -- movs r1, #0x1f
  guardSub = { 0x080E1660, 0x2C04 }, -- SpritePrep_StandardGuard: cmp r4, #4 (subtype & 7 >= 5: the wall followers)
  guardF5 = { 0x080E16DA, 0x217F },  -- movs r1, #0x7f (indoors: flags5 &= 0x7f)
}
M.PROBE, M.PIT = 0x34, 0x20
local SNES_DIR = { [0] = 3, 2, 1, 0 }   -- our directions (0 up, 1 down, 2 left, 3 right) -> sprite_D (Sprites.SNES_DIR)

local function off(a) return a - 0x08000000 end

-- the word an `ldr rX, [pc, #imm]` at `a` loads, or nil
function M.lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(band(off(a) + 4, bit.bnot(3)) + band(h, 0xFF) * 4)
end

local function u8s(rom, a, n, signed)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u8(off(a) + i)
    if signed and v >= 128 then v = v - 256 end
    t[i + 1] = v
  end
  return t
end
local function s16s(rom, a, n)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u16(off(a) + i * 2)
    t[i + 1] = v >= 0x8000 and v - 0x10000 or v
  end
  return t
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local L = {}
  local ok = true
  for k, a in pairs(M.LITS) do
    L[k] = M.lit(rom, a)
    if not L[k] then ok = false end
  end
  local I = {}
  for k, e in pairs(M.IMMS) do
    local h = rom:u16(off(e[1]))
    if h ~= e[2] then ok = false end
    I[k] = band(h, 0xFF)
  end
  if ok then
    ok = L.tab1 >= 0x08000000 and L.dword < 0x10000
  end
  if check then check(ok, "fall101: SpriteModule_Fall2 / FallingHumanoid / Fall1 / distress literals and immediates") end
  if not ok then return {} end
  local t = {
    tab1 = u8s(rom, L.tab1, 32), tab4 = u8s(rom, L.tab4, 4), tab3 = u8s(rom, L.tab3, 16),
    hx = u8s(rom, L.hx, 56, true), hy = u8s(rom, L.hy, 56, true), hchar = u8s(rom, L.hchar, 56),
    hflags = u8s(rom, L.hflags, 56), hext = u8s(rom, L.hext, 56),
    fchar = u8s(rom, L.fchar, 8),
    dx = s16s(rom, L.dx, 4), dy = s16s(rom, L.dy, 4),
    dchar = band(L.dword, 0xFF), dflags = rshift(L.dword, 8),
    stand = I.stand + 1, oam5 = I.oam5, skip = I.skip,
    delayHH = I.delayHH, delay = I.delay, owDelay = I.owDelay,
    guardSub = I.guardSub + 1, guardF5 = I.guardF5,
  }
  if check then
    check(t.tab3[1] == 0xFF and t.tab4[2] ~= 0 and t.tab1[1] > t.tab1[32], "fall101: the fall tables' shapes")
  end
  return t
end

local function tabs(game) local t = game and game.data and game.data.t and game.data.t.fall101 return t and t.tab1 and t or nil end
M.tabs = tabs
local function cbOf(game) return game and game.data and game.data.roomIdx and game.data.roomIdx.combat end
local function palT(game) return game and game.data and game.data.roomIdx and game.data.roomIdx.palace end

-- the sprite tables this needs (kSpriteInit_Flags, kSprite_Func5_X / Y / Tab3)
function M.ready(game)
  local c, P = cbOf(game), palT(game)
  return c ~= nil and P ~= nil and c.sprPointX ~= nil and c.sprTileSolid ~= nil and P.sprFlags ~= nil
end

-- kSpriteInit_Flags bit 0
function M.faller(game, t)
  local P = palT(game)
  return P ~= nil and band(P.sprFlags[t + 1] or 0, 1) ~= 0
end

-- flags5 bit 7 skips the floor probe (SingleLayer 0x080C70F8). Indoors
-- SpritePrep_StandardGuard (0x080E1644) clears it for 0x41-0x43 whose
-- subtype & 7 < 5; the trooper / archer preps (0x44-0x4A) keep the table's
-- value: those (0x44-0x49: 0x80 set) are knocked over pits but never fall.
function M.flier(game, a)
  local c = cbOf(game)
  local f5 = a.flags5 or (c and c.flags5 and c.flags5[a.type + 1]) or 0
  if a.f5clear101 then f5 = band(f5, a.f5clear101) end
  return band(f5, 0x80) ~= 0
end

-- the tile under (x, y) for this sprite (indoors on its level; outdoors the
-- overworld's attributes); nil = out of bounds
function M.attr(actors, a, x, y)
  local game, inside = actors.game, actors.inside
  if inside and inside.attrs then
    if x < 0 or y < 0 or x >= 512 or y >= 512 then return nil end
    local t = a.lower and inside.attrsLo or inside.attrs
    return t and t[math.floor(y / 8) * 64 + math.floor(x / 8)] or 0
  end
  if actors.room == -1 and game and game.ow and game.ow.attrAt then
    local ar = game.area
    if ar and (x < ar.x or y < ar.y or x >= ar.x + ar.w or y >= ar.y + ar.h) then return nil end
    return game.ow:attrAt(game.link.world, x, y) or 0
  end
  return false   -- no attributes (headless stand-ins)
end

-- Sprite_CheckTileProperty at probe j: true = a wall for this sprite
function M.solidAt(actors, a, j)
  local game = actors.game
  local c = cbOf(game)
  local b = M.attr(actors, a, a.x + (c.sprPointX[j + 1] or 8), a.y + (c.sprPointY[j + 1] or 8))
  if b == nil then return true end
  if b == false then return false end
  local w = require("src.zelda.alttp.Sprite56").solid(a, b, c)   -- water sprites (0x080C7694)
  if w ~= nil then return w end
  if (c.sprTileSolid[b + 1] or 0) == 0 then return false end
  if b == M.PIT then return not (a.recoil and M.faller(game, a.type)) end   -- 0x080C7760
  return true
end

-- the floor probe's tile (probe 0x34)
function M.floorTile(actors, a)
  local c = cbOf(actors.game)
  return M.attr(actors, a, a.x + (c.sprPointX[M.PROBE + 1] or 8), a.y + (c.sprPointY[M.PROBE + 1] or 8))
end

-- the floor probe's pit branch: starts the fall; true when it does
function M.floor(actors, a)
  local game = actors.game
  if a.dead or a.pitFall or a.fall101 or not M.ready(game) then return false end
  if M.flier(game, a) or (a.z or 0) ~= 0 then return false end
  if M.floorTile(actors, a) ~= M.PIT or not M.faller(game, a.type) then return false end
  if a.type == 0x13 or a.type == 0x26 then
    return require("src.zelda.alttp.SpritePit").floor(actors, a)   -- Hera.lua runs their fall
  end
  local T = tabs(game)
  if not T then return false end
  local outdoors = actors.room == -1
  a.fall101 = { delay = outdoors and T.owDelay or T.delay, ow = outdoors, D = a.D or SNES_DIR[a.dir or 1] or 0 }
  a.untouchable, a.noTouch = true, true
  a.recoilKeep101 = { a.rvx or 0, a.rvy or 0 }
  a.recoil = nil
  game.spritePitFalls = (game.spritePitFalls or 0) + 1
  M.falls = (M.falls or 0) + 1
  return true
end

local WALLBIT = { [0] = 8, 4, 2, 1 }
-- Sprite_CheckTileCollision (SingleLayer + the floor probe): the velocity's
-- directions (all four in two-layer rooms, Tile86), the push back 1 / 3
-- (only subtype & 7 < 5); returns the wall bits
function M.tileCollision(actors, a)
  local game = actors.game
  local P = palT(game)
  a.wall = 0
  if band(a.flags2 or 0, 0x20) ~= 0 then
    if M.solidAt(actors, a, 0x35) then a.wall = 1 end
    return a.wall
  end
  local base = rshift(band(P.sprFlags[a.type + 1] or 0, 0xF0), 2)
  local push = band(a.subtype or a.sub or 0, 7) < 5
  local n = push and (a.recoil and 3 or 1) or 0
  local T86 = require("src.zelda.alttp.Tile86")
  if actors.inside and actors.inside.attrs and T86.allDirs(game, actors.inside, a) then
    T86.check(a, base, n, function(j) return M.solidAt(actors, a, j) end, WALLBIT)
  else
    if (a.vy or 0) ~= 0 then
      local yy = a.vy < 0 and 0 or 1
      if M.solidAt(actors, a, base + yy) then a.wall = bor(a.wall, WALLBIT[yy]); a.y = a.y + ((yy == 1) and -n or n) end
    end
    if (a.vx or 0) ~= 0 then
      local yy = a.vx < 0 and 2 or 3
      if M.solidAt(actors, a, base + yy) then a.wall = bor(a.wall, WALLBIT[yy]); a.x = a.x + ((yy == 3) and -n or n) end
    end
  end
  M.floor(actors, a)
  return a.wall
end

-- Sprite_ReturnIfRecoiling (0x080C1FD0); returns true while recoiling
function M.recoilStep(actors, a)
  local game = actors.game
  local c = cbOf(game)
  local masks = c.recoilMasks or {}
  local F = a.recoil
  if F == 0 then a.recoil = nil return false end
  if band(F, 0x7F) == 0 then a.recoil = nil return false end
  F = F - 1
  if F == 0 and (math.abs(a.rvx or 0) >= 0x20 or math.abs(a.rvy or 0) >= 0x20) then F = 144 end
  a.recoil = F
  if F < 128 and band(actors.frame or 0, masks[math.floor(F / 4) + 1] or 0) == 0 then
    local vx0, vy0 = a.vx, a.vy
    a.vx, a.vy = a.rvx or 0, a.rvy or 0
    local t = 0
    if band(c.bump and c.bump[a.type + 1] or 0, 0x80) == 0 then
      t = band(M.tileCollision(actors, a), 0xF)
    end
    if a.fall101 or a.pitFall then
      -- the probe started the fall: no move this frame
    elseif t ~= 0 then
      if t <= 3 then a.rvx, a.subx = 0, 0 else a.rvy, a.suby = 0, 0 end
    else
      local sx = (a.subx or 0) + (a.rvx or 0)
      local sy = (a.suby or 0) + (a.rvy or 0)
      local mx = (sx >= 0) and math.floor(sx / 16) or -math.floor(-sx / 16)
      local my = (sy >= 0) and math.floor(sy / 16) or -math.floor(-sy / 16)
      a.subx, a.suby = sx - mx * 16, sy - my * 16
      a.x, a.y = a.x + mx, a.y + my
    end
    a.vx, a.vy = vx0, vy0
  end
  if a.recoil == 0 then a.recoil = nil end
  if a.fall101 then a.recoil = nil end
  return true
end

-- the stand-in walkers' step test (Actors' walkable): the sprite's own
-- probe points in the step's directions at the new spot; nil = no answer
function M.walkable(actors, a, nx, ny)
  local game = actors.game
  if not M.ready(game) or M.flier(game, a) then return nil end
  local P = palT(game)
  local base = rshift(band(P.sprFlags[a.type + 1] or 0, 0xF0), 2)
  local ox, oy = a.x, a.y
  a.x, a.y = nx, ny
  local bad = false
  if ny ~= oy and M.solidAt(actors, a, base + (ny < oy and 0 or 1)) then bad = true end
  if nx ~= ox and M.solidAt(actors, a, base + (nx < ox and 2 or 3)) then bad = true end
  a.x, a.y = ox, oy
  return not bad
end

-- one frame of the fall (the sprite's timers run first)
function M.fallFrame(actors, a)
  local f = a.fall101
  local T = tabs(actors.game)
  if f.delay > 0 then f.delay = f.delay - 1 end
  if f.delay == 0 or not T then
    if not f.ow then
      local km = actors.kills
      if km and a.index and a.index > 0 and actors.room then
        km.dead[actors.room] = km.dead[actors.room] or {}
        km.dead[actors.room][a.index] = true
      end
    end
    a.dead, a.gone, a.fall101 = true, true, nil
    M.gone = (M.gone or 0) + 1
    return
  end
  if f.ow then return end
  local d = f.delay
  if d >= T.stand then
    if band(a.oam or 0, 0xFF) == T.oam5 and a.oam ~= nil then f.delay = T.skip end
    return
  end
  if band(actors.frame or 0, T.tab3[rshift(d, 3) + 1] or 0) == 0 then
    local k = a.recoilKeep101
    if M.floorTile(actors, a) ~= M.PIT then k[1], k[2] = 0, 0 end
    local function q(v) return (v < 0) and -rshift(-v, 2) or rshift(v, 2) end
    local vx, vy = q(k[1]), q(k[2])
    local px = a.x * 16 + (a.fx or 0) + vx
    local py = a.y * 16 + (a.fy or 0) + vy
    a.x, a.fx = math.floor(px / 16), px % 16
    a.y, a.fy = math.floor(py / 16), py % 16
  end
end

-- the picture's frame q (kSpriteFall_Tab1 + Tab4[D]) and its OAM entries
function M.humanEntries(T, delay, D)
  local q = T.tab1[rshift(delay, 1) + 1] or 0
  if q < 12 then q = q + (T.tab4[(D or 0) + 1] or 0) end
  local n = (q < 12 and band(q, 3) == 0) and 3 or 0
  local list = {}
  for i = q * 4 + n, q * 4, -1 do
    list[#list + 1] = { T.hx[i + 1] or 0, T.hy[i + 1] or 0, T.hchar[i + 1] or 0, T.hflags[i + 1] or 0, T.hext[i + 1] or 0 }
  end
  return list, q
end

function M.draw(spr, a, x, y, frame, room, da0)
  local f = a.fall101
  local T = (spr.data and spr.data.t and spr.data.t.fall101) or M.lastTabs
  if T and not T.tab1 then T = nil end
  if not T then return da0(spr, a, x, y, frame, room) end
  local fl = band(spr.info and spr.info.flags3 and spr.info.flags3[a.type + 1] or 0, 0x0F)
  if f.ow then
    spr:oam(x + 4, y + 4, T.fchar[rshift(f.delay, 2) + 1] or 0, bor(band(fl, 0x30), 4), 0)
    return true
  end
  if f.delay >= T.stand then
    local r = da0(spr, a, x, y, frame, room)
    if band(f.delay + 0x14, 0x18) ~= 0 then
      for i = 3, 0, -1 do spr:oam(x + T.dx[i + 1], y - 8 + T.dy[i + 1], T.dchar, T.dflags, 0) end
    end
    return r
  end
  local list = M.humanEntries(T, f.delay, f.D)
  spr:drawDmd(a, list, 0, #list, x, y, fl)
  return true
end

function M.install(G)
  if G.fall101Installed then return end
  G.fall101Installed = true
  local A = require("src.zelda.alttp.Actors")
  local rs0 = A.recoilStep
  function A:recoilStep(a)
    if not (M.ready(self.game) and tabs(self.game)) or M.disabled then return rs0(self, a) end
    return M.recoilStep(self, a)
  end
  A.walkable101 = function(inside, a, nx, ny)
    local actors = A.current101
    if M.disabled or not actors or actors.inside ~= inside then return nil end
    return M.walkable(actors, a, nx, ny)
  end
  local pz0 = A.pause97
  function A:pause97(a, cx, cy)
    if a.fall101 then return true end
    return pz0 and pz0(self, a, cx, cy) or false
  end
  local Guard0 = require("src.zelda.alttp.Guard")
  local gp0 = Guard0.prep
  function Guard0.prep(a, k)
    local r = gp0(a, k)
    -- (Guard.prep runs only indoors: Actors:enterRoom with the room's attributes)
    local T = M.lastTabs
    if T and T.guardSub and band(a.subtype or 0, 7) < T.guardSub then a.f5clear101 = T.guardF5 end
    return r
  end
  local er0 = A.enterRoom
  function A:enterRoom(inside)
    M.lastTabs = tabs(self.game) or M.lastTabs
    return er0(self, inside)
  end
  local up0 = A.update
  function A:update()
    if not M.lastTabs and self.game then M.lastTabs = tabs(self.game) end
    local prev = A.current101
    A.current101 = self
    local r = up0(self)
    A.current101 = prev
    if self.inside then
      for _, a in ipairs(self.list or {}) do
        if a.fall101 and not a.dead then M.fallFrame(self, a) end
      end
    end
    return r
  end
  -- the guards: the floor probe after their tile test (Guard_Main's
  -- Sprite_CheckTileCollision every frame)
  local Guard = require("src.zelda.alttp.Guard")
  local gu0 = Guard.update
  function Guard.update(actors, a, lk, camx, camy)
    local r = gu0(actors, a, lk, camx, camy)
    if not M.disabled and not a.recoil and not a.dead then M.floor(actors, a) end
    return r
  end
  -- the palace sprites: the floor probe at the end of their tile test
  local Palace = require("src.zelda.alttp.Palace")
  Palace.afterTile101 = function(actors, a)
    if not M.disabled then M.floor(actors, a) end
  end
  -- the stand-in soldiers (0x44-0x4A) and the critters: the floor probe after their step
  local so0 = A.soldier
  function A:soldier(a, lk)
    local r = so0(self, a, lk)
    if not M.disabled then M.floor(self, a) end
    return r
  end
  -- the conveyor moves a sprite only from its own tile test (SingleLayer's
  -- Sprite_ApplyConveyor): not while it is paused off screen (Pause97's
  -- Sprite_ReturnIfInactive returns before the test) nor while it falls
  local Mech = require("src.zelda.alttp.Mech27")
  local cv0 = Mech.conveySprites
  function Mech.conveySprites(actors)
    if M.disabled or not actors or not actors.list then return cv0(actors) end
    local inside, game = actors.inside, actors.game
    local camx, camy = 0, 0
    if inside and inside.camera and game and game.link then camx, camy = inside:camera(game.link.x, game.link.y, 240, 160) end
    local held = {}
    for _, a in ipairs(actors.list) do
      if not a.held and not a.dead and (a.fall101 or a.pitFall or (actors.pause97 and pz0 and pz0(actors, a, camx, camy))) then
        a.held = true; held[#held + 1] = a
      end
    end
    local ok, r = pcall(cv0, actors)
    for _, a in ipairs(held) do a.held = nil end
    if not ok then error(r, 0) end
    return r
  end
  local S = require("src.zelda.alttp.Sprites")
  local da0 = S.drawActor
  function S:drawActor(a, x, y, frame, room)
    if a.fall101 and not a.dead then
      M.lastTabs = M.lastTabs or (self.data and self.data.t and self.data.t.fall101)
      return M.draw(self, a, x, y, frame, room, da0)
    end
    return da0(self, a, x, y, frame, room)
  end
end

return M
