-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 142: MORE SOUNDS FROM THEIR SCREEN SPOTS (Pan140's player rules,
-- the call sites the cartridge pans), and the shatter / arrow sounds the
-- port never started.
--
-- Traced on the GBA:
--   * the "near Link" wrapper 0x0809E43C: an id `cmp r3, #n` (0x0809E444)
--     goes to the player with no spot, any other with Link's x (+0x16C4, the
--     literal of 0x0809E454) - BG2HOFS (the literal of 0x0809E458) / y
--     (+0x16C0) - BG2VOFS (the literal of 0x0809E46A). Its callers among the
--     port's sounds (`movs` of the id, `bl` 0x0809E43C right after): the arrow
--     shot 0x080A1E4A, the no-arrow "can't" 0x080A1EB0 (the no-spot id), the
--     sword's tink 0x0809D1D8, the ledge hop 0x080946DC, its landing
--     0x0809969A, the pit fall 0x0809AC3E, the swim stroke 0x0809B62E;
--   * a sprite's death (0x080C2320 `movs r1, #n`, `bl` 0x080CF140: the sprite
--     pan wrapper, the dying sprite's spot);
--   * ThrowableScenery_TransmuteToDebris (a cut bush, a broken pot / rock,
--     the thrown thing's shatter): indoors (+0x9B2, the literal of 0x080C515C,
--     `cmp r0, #0` 0x080C5166) index 0, else the thing's kind (+0xF82, the
--     literal of 0x080C516A) into the table at the literal of 0x080C518A,
--     `bl` 0x080CF0AC (the sprite pan wrapper with r1 = the id: the thing's
--     spot) at 0x080C5192;
--   * the arrow's stop (Ancilla09_Arrow, on a sprite or a wall): `movs r1, #n`
--     0x08119A2E, `bl` 0x08119A30 to the ancilla pan wrapper 0x080C19F8 (the
--     arrow's spot), unless the struck sprite is the arrow-catching type (`cmp
--     r0, #n` 0x08119A28);
--   * the key door's opening (`movs r0, #n` 0x08085DE0, `bl` 0x08085DE2 to the
--     player) with r1 = &+0x504 after Link's x - BG2HOFS (the literals of
--     0x08085DB6 / 0x08085DBA / 0x08085DC4) and y - BG2VOFS (the literals of
--     0x08085DD0 / 0x08085DDA) are stored there: Link's spot. (The shutters'
--     sounds, 0x08081158 / 0x080811B4, pass r1 = 0: centred, as the port has
--     them.)
-- Found: the port started these sounds centred at full volume; the shatter
-- (kSprite_Func21_Sfx) and the arrow's stop were never started.
-- Now: the near-Link sounds take Link's spot (not the no-spot id), the death
-- the actor's, a key door Link's, and G:spawnDebris starts the shatter at the
-- debris' spot (not for the hammer's smash, which Tiles119 sounds itself); the
-- arrow's stop at the arrow's spot.
-- OURS: the arrow's stop on a wall skips the type test (the cartridge reads
-- the type at the tile class's index there); the bomb's landing / the
-- hookshot are still not started (their extra conditions not traced).

local bit = require("bit")
local band = bit.band

local M = { NAME = "pan142" }

M.SITES = {
  near = 0x0809E43C, nearNone = 0x0809E444, nearX = 0x0809E454, nearH = 0x0809E458, nearV = 0x0809E46A,
  nearEv = { arrow = 0x080A1E4A, tink = 0x0809D1D8, jump = 0x080946DC, land = 0x0809969A, pit = 0x0809AC3E, swim = 0x0809B62E },
  noArrow = 0x080A1EB0,
  die = 0x080C2320, sprWrap = 0x080CF140,
  dbIndoor = 0x080C515C, dbCmp = 0x080C5166, dbKind = 0x080C516A, dbTab = 0x080C518A, dbCall = 0x080C5192, sprWrapAC = 0x080CF0AC,
  arrow = 0x08119A2E, arrowType = 0x08119A28, ancWrap = 0x080C19F8,
  key = 0x08085DE0, keyX = 0x08085DB6, keyH = 0x08085DBA, keyS = 0x08085DC4, keyV = 0x08085DD0, keyS2 = 0x08085DDA, player = 0x0812A324,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = { near = {} }
  local ok = true
  local function need(c, what) if not c then ok = false; check(false, "pan142: " .. what) end end
  local W = 0xF800
  t.nearNone = imm8(rom, S.nearNone, W, 0x2800)
  need(t.nearNone and lit(rom, S.nearX) == 0x16C4 and lit(rom, S.nearH) == 0x952 and lit(rom, S.nearV) == 0x958,
    "the near-Link wrapper (no-spot id, Link / scroll literals)")
  for ev, a in pairs(S.nearEv) do
    local id = imm8(rom, a, W, 0x2000)
    need(id and blTarget(rom, a + 2) == S.near and id ~= t.nearNone, "the near-Link call " .. ev)
    t.near[ev] = id
  end
  t.noArrow = imm8(rom, S.noArrow, W, 0x2000)
  need(t.noArrow and t.noArrow == t.nearNone and blTarget(rom, S.noArrow + 2) == S.near, "the no-arrow call (the no-spot id)")
  t.die = imm8(rom, S.die, W, 0x2000)
  need(t.die and blTarget(rom, S.die + 2) == S.sprWrap, "the death's sprite wrapper call")
  need(lit(rom, S.dbIndoor) == 0x9B2 and imm8(rom, S.dbCmp, W, 0x2800) == 0 and lit(rom, S.dbKind) == 0xF82
       and blTarget(rom, S.dbCall) == S.sprWrapAC, "the shatter's indoor rule / kind / wrapper call")
  t.dbTab = lit(rom, S.dbTab)
  need(t.dbTab and t.dbTab == require("src.zelda.alttp.Sfx").OFF.debris + 0x08000000, "the shatter table is the port's debris table")
  t.arrow = imm8(rom, S.arrow, W, 0x2000)
  t.arrowType = imm8(rom, S.arrowType, W, 0x2800)
  need(t.arrow and t.arrowType and blTarget(rom, S.arrow + 2) == S.ancWrap, "the arrow's stop (id / type / ancilla wrapper)")
  t.key = imm8(rom, S.key, W, 0x2000)
  need(t.key and blTarget(rom, S.key + 2) == S.player and lit(rom, S.keyX) == 0x16C4 and lit(rom, S.keyH) == 0x952
       and lit(rom, S.keyS) == 0x504 and lit(rom, S.keyV) == 0x958 and lit(rom, S.keyS2) == 0x506, "the key door's Link spot")
  if not ok then return {} end
  t.ok = true
  check(true, "pan142: the near-Link / death / shatter / arrow / key door sound spots")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function spot(game, x, y) return require("src.zelda.alttp.Pan141").spot(game, x, y) end

-- the spot a start without one gets (nil: none)
function M.spotFor(game, t, id, ev)
  if id == t.nearNone then return nil end
  if t.near[ev] and t.near[ev] == id and game.link then return spot(game, game.link.x, game.link.y) end
  if ev == "doorOpen" and game.keyDoor142 and id == t.key then return game.keyDoor142 end
  if ev == "enemyDie" and id == t.die then return M.dyingSpot(game) end
  return nil
end

-- the actor whose death Music34 is sounding (hp down to 0 since its last look)
function M.dyingSpot(game)
  local acts = game.actors
  local seen = game.mus34Hp
  if not (acts and acts.list and seen) then return nil end
  game.died142 = game.died142 or setmetatable({}, { __mode = "k" })
  for _, a in ipairs(acts.list) do
    local was = seen[a]
    if a.hp and a.hp <= 0 and was and was > 0 and not game.died142[a] then
      game.died142[a] = true
      return spot(game, a.x, a.y)
    end
  end
  return nil
end

-- the shatter's id for a debris kind (indoors: index 0)
function M.debrisId(game, kind)
  local st = game.data and game.data.t and game.data.t.sfx
  if not (st and st.debris) then return nil end
  local i = (game.state == "room") and 0 or (kind or 0)
  return st.debris[i + 1]
end

function M.install(G)
  if G.pan142Installed then return end
  G.pan142Installed = true
  local Sfx = require("src.zelda.alttp.Sfx")
  local start0 = Sfx.start
  Sfx.start = function(game, id, ev, pos)
    local t = not pos and not M.disabled and T(game)
    if t then
      pos = M.spotFor(game, t, id, ev)
      if pos then game.pan142Uses = (game.pan142Uses or 0) + 1 end
    end
    return start0(game, id, ev, pos)
  end
  -- the shatter (not the hammer's own smash)
  local sd0 = G.spawnDebris
  if sd0 then
    function G:spawnDebris(what, x, y, ...)
      local n0 = self.debris and #self.debris or 0
      local r = sd0(self, what, x, y, ...)
      -- only when debris was laid (a thrown thing that drowns lays none: Catfish79)
      if not M.disabled and T(self) and not self.smash142 and self.debris and #self.debris > n0 then
        local id = M.debrisId(self, what)
        if id then
          pcall(Sfx.start, self, id, "debris142", spot(self, x, y))
          self.shatters142 = (self.shatters142 or 0) + 1
        end
      end
      return r
    end
  end
  local T119 = require("src.zelda.alttp.Tiles119")
  if not T119.pan142Wrapped then
    T119.pan142Wrapped = true
    local sm0 = T119.smash
    T119.smash = function(game, ...)
      game.smash142 = true
      local ok, r = pcall(sm0, game, ...)
      game.smash142 = nil
      if not ok then error(r, 0) end
      return r
    end
  end
  -- the arrow's stop
  local af0 = G.arrowFrame
  if af0 then
    function G:arrowFrame(a, ...)
      local h0, w0 = self.arrowHits or 0, self.arrowWalls or 0
      local r = af0(self, a, ...)
      local t = not M.disabled and T(self)
      if t and ((self.arrowHits or 0) > h0 or (self.arrowWalls or 0) > w0) then
        local on = a.on
        if not (on and on.type == t.arrowType) then
          pcall(Sfx.start, self, t.arrow, "arrowStop142", spot(self, a.x, a.y))
          self.arrowStops142 = (self.arrowStops142 or 0) + 1
        end
      end
      return r
    end
  end
  -- a key door's sound at Link's spot
  local I = require("src.zelda.alttp.Interior")
  if not I.pan142Wrapped then
    I.pan142Wrapped = true
    local ol0 = I.openLock
    function I:openLock(lock, ...)
      local g = Sfx.lastGame
      local set = false
      if g and g.link and lock and (lock.kind == "key" or lock.kind == "bigkey") and not M.disabled and T(g) then
        g.keyDoor142 = spot(g, g.link.x, g.link.y)
        set = true
      end
      local ok, r = pcall(ol0, self, lock, ...)
      if set then g.keyDoor142 = nil end
      if not ok then error(r, 0) end
      return r
    end
  end
end

return M
