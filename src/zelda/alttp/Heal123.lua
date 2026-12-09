-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 123: THE BOSS'S HEART CONTAINER AND THE VICTORY HEALS COUNT UP.
--
-- The heart container (sprite 0xEA, its routine from the sprite table):
-- touching it, when its +0xF62 is not 0 (`cmp r4, #0` 0x080F2912 -- the boss
-- spawner 0x080CE8D4 gives it `movs r1, #n` 0x080CE91E there, n not 0), sets
-- the receipt method (+0x1776, the literal of 0x080F2916) = `movs r0, #2`
-- (0x080F291A) and calls Link_ReceiveItem(`movs r0, #n` 0x080F291E, bl at
-- 0x080F2920): method 2 -- no pose (Pose123), the chest's receipt timer
-- (Gift121) before the item's message -- and sets the room's boss bit. When
-- the receipt ends (after the message; the receipt logic 0x081183E4) that
-- item (`cmp r0, #n` 0x08118586) gives: capacity (the literal of 0x08118592)
-- not `cmp r0, #max` (0x08118596) -> capacity += `adds r0, #n` (0x0811859A),
-- the hearts filler (capacity + `adds r1, #6` 0x0811859E) += `adds r0, #n`
-- (0x081185A2) -- one heart, counted by the HUD (Fill121) --, sound `movs r0,
-- #id` (0x081185DA, player bl at 0x081185DE); at the cap nothing. (The other
-- branch, +0xF62 = 0: method 0, item `movs r0, #n` 0x080F2976, whose end
-- `cmp r1, #n` 0x0811857C fills to the capacity: read and checked, no port
-- sprite takes it.)
-- The victory heals: the both-refill routine 0x0806AE18 (Hud_RefillMagic and
-- Hud_RefillHealth every frame with the game held, Refill122's "both", then
-- Link faces down, `movs r0, #2` 0x0806AE62) is entry `heal` of module 0x15's table (the literal of
-- 0x0806C1AA; after the warp, the landing and its texts) and entry 0 of
-- module 0x13's (the literal of 0x0806C09A: a pendant's victory, after the
-- prize's message). All read at import (data.t.heal123) and checked.
-- The port gave the heart container at once (Palace.takeHeart: capacity + 8
-- and full health, no receipt) and filled health at once after Agahnim
-- (Agahnim.exitFromBoss) and nothing after a pendant. Now: the receipt, the
-- message, then the capacity and the filler; after Agahnim the held refill
-- once Link has landed on the pyramid and its texts are closed; after a
-- pendant the held refill before Link leaves the palace.
-- OURS: the victory spin after the heal is not played (as before).

local bit = require("bit")
local band = bit.band

local M = { NAME = "heal123" }

M.SITES = {
  sprite = 0x08174138, heartType = 0xEA, aCmp = 0x080F2912, methodLit = 0x080F2916, method = 0x080F291A, item = 0x080F291E, rcv = 0x080F2920,
  spawnType = 0x080CE8EC, spawnALit = 0x080CE918, spawnA = 0x080CE91E,
  endCmp = 0x08118586, capLit = 0x08118592, capCmp = 0x08118596, capAdd = 0x0811859A, fillOff = 0x0811859E, fillAdd = 0x081185A2,
  sfx = 0x081185DA, sfxCall = 0x081185DE,
  item0 = 0x080F2976, rcv0 = 0x080F2978, endCmp0 = 0x0811857C,
  both = 0x0806AE18, face = 0x0806AE62, m15Lit = 0x0806C1AA, m13Lit = 0x0806C09A,
}
M.RECEIVE, M.PLAYER, M.HEARTS_FILLER, M.CAPACITY, M.METHOD, M.A = 0x080A1588, 0x0812A324, 0x02002352, 0x0200234C, 0x1776, 0xF62

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    item = imm8(rom, S.item, 0xF800, 0x2000), endItem = imm8(rom, S.endCmp, 0xF800, 0x2800),
    method = imm8(rom, S.method, 0xF800, 0x2000),
    cap = imm8(rom, S.capCmp, 0xF800, 0x2800), add = imm8(rom, S.capAdd, 0xF800, 0x3000),
    fill = imm8(rom, S.fillAdd, 0xF800, 0x3000), sfx = imm8(rom, S.sfx, 0xF800, 0x2000),
    item0 = imm8(rom, S.item0, 0xF800, 0x2000),
  }
  local main = rom:u32(S.sprite - 0x08000000 + S.heartType * 4)
  local ok = t.item and t.item == t.endItem and t.method and t.cap and t.add and t.add > 0 and t.fill and t.fill > 0 and t.sfx
    and t.item0 and t.item0 == imm8(rom, S.endCmp0, 0xF800, 0x2800) and t.item0 ~= t.item
    and main and band(main, 0xFFFFFFFE) < S.aCmp and S.aCmp - band(main, 0xFFFFFFFE) < 0x400
    and imm8(rom, S.aCmp, 0xFF00, 0x2C00) == 0
    and lit(rom, S.methodLit) == M.METHOD and blTarget(rom, S.rcv) == M.RECEIVE and blTarget(rom, S.rcv0) == M.RECEIVE
    and lit(rom, S.capLit) == M.CAPACITY and imm8(rom, S.fillOff, 0xFF00, 0x3100) == M.HEARTS_FILLER - M.CAPACITY
    and blTarget(rom, S.sfxCall) == M.PLAYER
    -- the boss's spawner gives the container a +0xF62 that is not 0 (the method-2 branch)
    and imm8(rom, S.spawnType, 0xF800, 0x2000) == S.heartType and lit(rom, S.spawnALit) == M.A
    and (imm8(rom, S.spawnA, 0xF800, 0x2000) or 0) ~= 0
  -- the victory heals: the both-refill routine's place in module 0x15's / 0x13's tables, and its two calls
  if ok then
    local R122 = require("src.zelda.alttp.Refill122")
    ok = blTarget(rom, S.both + 2) == R122.MAGIC
    local function find(tabLit)
      local tab = lit(rom, tabLit)
      if not tab then return nil end
      for i = 0, 15 do
        if band(rom:u32(tab - 0x08000000 + i * 4), 0xFFFFFFFE) == S.both then return i end
      end
    end
    t.heal15, t.heal13 = find(S.m15Lit), find(S.m13Lit)
    t.face = imm8(rom, S.face, 0xF800, 0x2000)
    ok = ok and t.heal15 ~= nil and t.heal13 ~= nil and t.face ~= nil
  end
  if not ok then check(false, "heal123: the heart container's receipt and the victory heals") return {} end
  check(true, "heal123: the heart container's receipt and the victory heals")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.item and t
end
M.T = T
local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "heal123") end end

-- the receipt's end for the boss's heart container: capacity and one heart in the filler
function M.heartEnd(game)
  local t = T(game)
  local st = game.stats
  if not (t and st) then return end
  local cap = st.healthMax or 24
  if cap ~= t.cap then
    st.healthMax = cap + t.add
    game.heartFill = band((game.heartFill or 0) + t.fill, 0xFF)
    sfx(game, t.sfx)
  end
  game.heartEnds123 = (game.heartEnds123 or 0) + 1
end

local function G121() return require("src.zelda.alttp.Gift121") end
local function R122() return require("src.zelda.alttp.Refill122") end
M.available = function(game)
  return not M.disabled and T(game) ~= nil and not G121().disabled and G121().T(game) ~= nil and R122().available(game)
end

-- the boss's heart container taken: the receipt (method 2: no pose, the chest's timer), its message,
-- then the capacity (true when so)
function M.takeHeart(game, take0)
  local st = game.stats
  local mx, hp = st.healthMax, st.health
  take0(game)                               -- the boss marked beaten (and the port's at-once gift, undone here)
  if not M.available(game) or game.receipt or game.textBox then return false end
  st.healthMax, st.health = mx, hp
  local t = T(game)
  local lk = game.link
  -- OURS: the item starts over Link's head (as Gift121's spot) and rises as the port's chest receipt
  game.receipt = { item = t.item, x = lk.x, y = lk.y - 12, sub = 0, vel = 0, t = G121().timer(G121().T(game), t.item, t.method ~= 0),
                   heart123 = true }
  game.receipts = (game.receipts or 0) + 1
  game.heart123 = game.receipt
  game.heartReceipts123 = (game.heartReceipts123 or 0) + 1
  return true
end

function M.install(G)
  if G.heal123Installed then return end
  G.heal123Installed = true
  local P = require("src.zelda.alttp.Palace")
  local take0 = P.takeHeart
  function P.takeHeart(game)
    if M.disabled or not T(game) then return take0(game) end
    M.takeHeart(game, take0)
  end
  -- Agahnim: no at-once heal; the held refill after the landing and its texts
  local A = require("src.zelda.alttp.Agahnim")
  local exit0 = A.exitFromBoss
  function A.exitFromBoss(game)
    local st = game.stats
    local hp = st and st.health
    local room = game.interior and game.interior.room
    local r = exit0(game)
    if room == 0x20 and M.available(game) and st then
      st.health = hp
      game.agaHeal123 = { warps = game.agahnimWarps or 0 }
    end
    return r
  end
  -- a pendant: the held refill after the prize's message, then out of the palace
  local prize0 = P.takePrize
  function P.takePrize(game, a)
    local r = prize0(game, a)
    if M.available(game) and game.textBox and game.onTextDone and not game.crystal27 then   -- r124: not a crystal's text (module 0x16: Heal124)
      local done0 = game.onTextDone
      game.onTextDone = function(g)
        g.holdItem = nil
        R122().start(g, "both")
        g.victoryHeal123 = { after = done0 }
        g.victoryFace123 = true
        g.victoryHeals123 = (g.victoryHeals123 or 0) + 1
      end
    end
    return r
  end
  -- the held heart container drawn with its own sprite (sprite 0xEA's picture; the receipt has no menu icon for it)
  local dr0 = G.drawReceipt
  if dr0 then
    function G:drawReceipt(cx, cy, ...)
      local r, t = self.receipt, T(self)
      if r and t and r.item == t.item and not M.disabled and self.state == "room" and self.spriteGfx
         and not require("src.zelda.alttp.Menu").RECEIPT_SLOT[r.item] then
        local spr = self:spriteGfx()
        if spr and spr.drawActor then
          spr:drawActor({ type = M.SITES.heartType, palace = true, z = 0 }, r.x - cx, r.y - cy, self.frame, self.interior and self.interior.room)
          return
        end
      end
      return dr0(self, cx, cy, ...)
    end
  end
  local up0 = G.update
  function G:update(dt, ...)
    local res = up0(self, dt, ...)
    -- the heart container's receipt is over: capacity and filler
    local h = self.heart123
    if h and self.receipt ~= h then
      self.heart123 = nil
      M.heartEnd(self)
    end
    -- a victory heal is over: Link faces down (0x0806AE62: +0x16D5 = 2)
    if self.victoryFace123 and not self.refill122 then
      self.victoryFace123 = nil
      local t = T(self)
      if self.link and t and t.face then self.link.facing = t.face end
    end
    -- the pendant's heal is over: the prize's own end (out of the palace)
    local v = self.victoryHeal123
    if v and not self.refill122 then
      self.victoryHeal123 = nil
      if v.after then v.after(self) end
    end
    -- Agahnim: on the pyramid, landed, no text (module 0x15's texts first), then the held refill
    local ag = self.agaHeal123
    if ag and self.state == "play" and not self.textBox and not self.roomScroll and (self.exitWalk or 0) == 0 and not self.refill122 then
      local s = self.amb114
      local waiting = s and (s.aga ~= nil or (s.aga0 ~= nil and s.aga0 ~= (self.agahnimWarps or 0)))
      ag.frames = (ag.frames or 0) + 1
      if not waiting and ag.frames > 1 then
        self.agaHeal123 = nil
        R122().start(self, "both")
        self.victoryFace123 = true
        self.agaHeals123 = (self.agaHeals123 or 0) + 1
      end
    end
    return res
  end
end

return M
