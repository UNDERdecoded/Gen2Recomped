-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 141: THE ENEMY HIT'S AND THE BOMB'S SOUNDS FROM THEIR SCREEN SPOTS
-- (Pan140's player rules, two more call sites).
--
-- Traced on the GBA:
--   * the sprite damage routine 0x080C4208: `movs r1, #n` 0x080C429A (the hit
--     sound, the port's "enemyHit") and `bl` 0x080C429C to the sprite pan
--     wrapper 0x080CF140 (r0 = the sprite: x +0xEE2 / +0xF02 - BG2HOFS +0x952,
--     y +0xED2 / +0xEF2 - BG2VOFS +0x958, the literals of 0x080CF14E /
--     0x080CF162 / 0x080CF178);
--   * the bomb ancilla 0x0811AC24: `movs r1, #n` 0x0811B106 (the explosion,
--     the port's "explode") and `bl` 0x0811B108 to the ancilla pan wrapper
--     0x080C19F8 (r0 = the ancilla: x +0xDCF / +0xDE3 - BG2HOFS, y +0xDC5 /
--     +0xDD9 - BG2VOFS, the literals of 0x080C1A06 / 0x080C1A0E / 0x080C1A1A /
--     0x080C1A30 / 0x080C1A38 / 0x080C1A44);
--   * the chest's sound (`movs r0, #n` before 0x08083D0A / 0x08083F54 /
--     0x0808469E, the player called directly) gets r1 = &+0x504 after Link's
--     x (+0x16C4) - BG2HOFS is stored at +0x504 and his y - BG2VOFS at +0x506
--     (the literals before each call): Link's screen spot.
-- Found: the port started the three sounds centred at full volume.
-- Now: the hit takes the struck actor's spot, the explosion the bomb's, the
-- chest Link's (the three ids carry the pan / y-volume flags, Pan140.mix
-- decides).
-- OURS: the other wrapper call sites (lift / throw / tink / debris / splash
-- ...) still start without a spot; the sprite's z is not subtracted (the
-- wrapper does not either).

local bit = require("bit")
local band = bit.band

local M = { NAME = "pan141" }

M.SITES = {
  hitId = 0x080C429A, hitCall = 0x080C429C, sprWrap = 0x080CF140,
  sprX = 0x080CF14E, sprH = 0x080CF162, sprY = 0x080CF178,
  boomId = 0x0811B106, boomCall = 0x0811B108, ancWrap = 0x080C19F8,
  ancX = 0x080C1A06, ancXh = 0x080C1A0E, ancH = 0x080C1A1A, ancY = 0x080C1A30, ancYh = 0x080C1A38, ancV = 0x080C1A44,
  chest = { 0x08083D0A, 0x08083F54, 0x0808469E }, player = 0x0812A324,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  t.hit = imm8(rom, S.hitId, 0xFF00, 0x2100)
  t.boom = imm8(rom, S.boomId, 0xFF00, 0x2100)
  local ok = t.hit and t.boom and blTarget(rom, S.hitCall) == S.sprWrap and blTarget(rom, S.boomCall) == S.ancWrap
    and lit(rom, S.sprX) == 0xEE2 and lit(rom, S.sprH) == 0x952 and lit(rom, S.sprY) == 0xED2
    and lit(rom, S.ancX) == 0xDCF and lit(rom, S.ancXh) == 0xDE3 and lit(rom, S.ancH) == 0x952
    and lit(rom, S.ancY) == 0xDC5 and lit(rom, S.ancYh) == 0xDD9 and lit(rom, S.ancV) == 0x958
  if ok then
    t.chest = nil
    for _, a in ipairs(S.chest) do
      -- movs r0, #id ; bl player, r1 = base + the literal 0x504 (ldr rX, =0x504 ; adds r1, ..), 0x506 stored too
      local id = imm8(rom, a - 2, 0xFF00, 0x2000)
      local l4, l6 = false, false
      for k = a - 44, a - 4, 2 do
        local v = band(rom:u16(k - 0x08000000), 0xF800) == 0x4800 and lit(rom, k) or nil
        if v == 0x504 and band(rom:u16(k + 2 - 0x08000000), 0xFE07) == 0x1801 then l4 = true end
        if v == 0x506 then l6 = true end
      end
      if not (id and l4 and l6 and blTarget(rom, a) == S.player) then ok = false break end
      if t.chest and t.chest ~= id then ok = false break end
      t.chest = id
    end
  end
  if check then check(ok == true, "pan141: the hit / explosion sounds' wrappers and spots, the chest's Link spot (immediates / literals / calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- a world spot -> the screen spot the wrappers pass ({ x - BG2HOFS, y - BG2VOFS })
function M.spot(game, x, y)
  if not (x and y) then return nil end
  local vx, vy = require("src.zelda.alttp.Pan140").view(game)
  if not vx then return nil end
  return { x = math.floor(x - vx), y = math.floor(y - vy) }
end

function M.install(G)
  if G.pan141Installed then return end
  G.pan141Installed = true
  local Sfx = require("src.zelda.alttp.Sfx")
  -- a start without a spot takes the pending one of its event
  local start0 = Sfx.start
  Sfx.start = function(game, id, ev, pos)
    local q = game and game.spots141
    if not pos and q and not M.disabled and T(game) then
      local list = q[ev]
      if list and #list > 0 then
        pos = table.remove(list, 1)
        game.pan141Uses = (game.pan141Uses or 0) + 1
      end
    end
    return start0(game, id, ev, pos)
  end
  local function push(game, ev, pos)
    if not pos then return end
    game.spots141 = game.spots141 or {}
    local l = game.spots141[ev] or {}
    game.spots141[ev] = l
    l[#l + 1] = pos
    if #l > 8 then table.remove(l, 1) end
  end
  -- the struck actor's spot for the hit sound
  local A = require("src.zelda.alttp.Actors")
  local take0 = A.takeDamage
  function A:takeDamage(a, ...)
    local g = self.game
    local pushed = false
    if g and type(a) == "table" and not M.disabled and T(g) then
      push(g, "enemyHit", M.spot(g, a.x, a.y))
      pushed = true
    end
    local ok, r = pcall(take0, self, a, ...)
    if pushed and g.spots141 then g.spots141.enemyHit = nil end   -- used or not, it goes with this call
    if not ok then error(r, 0) end
    return r
  end
  -- Link's spot for the chest's sound
  local I = require("src.zelda.alttp.Interior")
  local oc0 = I.openChest
  function I:openChest(c, ...)
    local g = self.game or Sfx.lastGame
    local pushed = false
    if g and g.link and not M.disabled and T(g) then push(g, "chest", M.spot(g, g.link.x, g.link.y)); pushed = true end
    local ok, r = pcall(oc0, self, c, ...)
    if pushed and g.spots141 then g.spots141.chest = nil end
    if not ok then error(r, 0) end
    return r
  end
  -- the bomb's spot for the explosion (played after the frame's update)
  local bf0 = G.bombFrame
  if bf0 then
    function G:bombFrame(a, ...)
      local n0 = self.explosions or 0
      local r = bf0(self, a, ...)
      if (self.explosions or 0) > n0 and not M.disabled and T(self) then push(self, "explode", M.spot(self, a.x, a.y)) end
      return r
    end
  end
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    if self.spots141 then self.spots141.explode = nil end   -- a frame's explosions are heard in that frame
    return r
  end
end

return M
