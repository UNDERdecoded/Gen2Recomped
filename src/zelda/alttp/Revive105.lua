-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 105: THE FAIRY IN A BOTTLE REVIVES LINK.
--
-- The cartridge's game over (module 0x12, its state table at GBA 0x0816E924,
-- 16 entries) checks the bottles once Link's death spin is over: state 5
-- (0x080B0EB8; zelda3 GameOver_DelayBeforeIris) reads the four bottle bytes
-- (`ldr r0, =0x02002325 / 2B / 31 / 37` at 0x080B0F06 / 10 / 1A / 24 -- the
-- port's inventory index is the address - 0x02002300) and compares each with
-- 6, the fairy (`cmp r0, #6` 0x080B0F0A..). The first one found is emptied
-- (`movs r0, #2` 0x080B0F6C, stored through the pointer table 0x0817276C) and
-- the module goes on at state 10 (`movs r0, #0xa` 0x080B0F8E) instead of the
-- iris: 0x080B1880 sets up the revival fairy (bl 0x080B054C), plays sound
-- 0x1D (`movs r0, #0x1d` 0x080B1886) and puts 0x38 into the hearts filler
-- (`ldr r1, =0x02002352` 0x080B188E, `movs r0, #0x38` 0x080B1890); states
-- 11..14 fly the fairy and give the main module back (0x080B1918: +0x1AC6 ->
-- +0x9B5). The fight, the room and every sprite are as they were: module 0x12
-- only paused them.
--
-- The port had no revival: a fairy in a bottle never saved Link (Escape's
-- game over always faded out and continued). Now the game over's first frame
-- looks for the bottle value read at import in the bottle bytes read at
-- import, empties it, and holds the world for the revival, then gives Link
-- the filler's health and lets the game run on where it stopped.
-- OURS: the death spin and the revival fairy's flight (the ancilla set up by
-- 0x080B054C) are not decoded -- a fairy (the drop's picture) rises over Link
-- for HOLD frames; the filler's 0x38 is given at once at the end (the
-- cartridge counts it up afterwards); the sound is not played.

local bit = require("bit")
local band = bit.band

local M = { NAME = "revive105" }

M.CODE = {
  stateTab = 0x0816E924,                                   -- module 0x12's states (literal data, 16 words)
  bottles = { 0x080B0F06, 0x080B0F10, 0x080B0F1A, 0x080B0F24 },   -- ldr r0, =bottle byte
  cmps = { 0x080B0F0A, 0x080B0F14, 0x080B0F1E, 0x080B0F28 },      -- cmp r0, #fairy
  empty = 0x080B0F6C,     -- movs r0, #empty
  nextState = 0x080B0F8E, -- movs r0, #10
  fillLit = 0x080B188E,   -- ldr r1, =link_hearts_filler
  fill = 0x080B1890,      -- movs r0, #0x38
  sfx = 0x080B1886,       -- movs r0, #0x1d
  initCall = 0x080B1882,  -- bl 0x080B054C (the revival fairy)
}
M.INV_BASE = 0x02002300   -- the port's inventory index = GBA address - this
M.HOLD = 160              -- OURS: frames the revival holds the world

local function off(a) return a - 0x08000000 end
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
M.litOf = litOf
-- `movs rD, #imm` (Thumb 0x2000 | rD << 8 | imm) -> imm, rD
local function movs(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x2000 then return nil end
  return band(h, 0xFF), band(bit.rshift(h, 8), 7)
end
-- `cmp rN, #imm` (0x2800 | rN << 8 | imm)
local function cmpImm(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x2800 then return nil end
  return band(h, 0xFF)
end
-- the target of a Thumb bl pair at a
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h1, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(h2, 0x7FF) * 2
end
M.movs, M.cmpImm, M.blTarget = movs, cmpImm, blTarget

-- read at import; {} (no revival, the old game over) on any mismatch
function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = { bottles = {} }
  local ok = true
  local fairy
  for i, at in ipairs(C.bottles) do
    local a = litOf(rom, at)
    local v = cmpImm(rom, C.cmps[i])
    if not a or not v or a < M.INV_BASE or a > M.INV_BASE + 0xFF then ok = false break end
    if fairy and v ~= fairy then ok = false break end
    fairy = v
    t.bottles[i] = a - M.INV_BASE
  end
  local empty, er = movs(rom, C.empty)
  local nxt = movs(rom, C.nextState)
  local fill = movs(rom, C.fill)
  local fillAt = litOf(rom, C.fillLit)
  local sfx = movs(rom, C.sfx)
  -- the state the bottle check jumps to is the routine that fills the hearts
  local tabOk = false
  if nxt and nxt < 16 then
    local p = off(C.stateTab) + nxt * 4
    local e = rom:u16(p) + rom:u16(p + 2) * 65536
    tabOk = e == bit.bor(C.initCall - 2, 1) and blTarget(rom, C.initCall) ~= nil
  end
  ok = ok and fairy ~= nil and empty ~= nil and er == 0 and fill ~= nil and fillAt == M.INV_BASE + 0x52
       and sfx ~= nil and tabOk
  check(ok, "revive105: module 0x12's bottle check / revival (literals, compares, immediates, state table)")
  if not ok then return {} end
  t.fairy, t.empty, t.fill, t.sfx, t.state = fairy, empty, fill, sfx, nxt
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.fairy and t
end
M.T = T

-- the inventory index of the first bottle holding a fairy (the cartridge's order), or nil
function M.fairyBottle(game)
  local t = T(game)
  if not t then return nil end
  local ok, inv = pcall(function() return require("src.zelda.alttp.Menu").inventory(game) end)
  if not ok then return nil end
  for _, k in ipairs(t.bottles) do
    if (inv[k] or 0) == t.fairy then return k end
  end
  return nil
end

local function setInv(game, k, v)
  local p = game.progress
  p.inv = p.inv or {}
  p.inv[k] = v
  p.inv[tostring(k)] = nil
end

-- the game over's first frame: a fairy in a bottle -> the revival instead
function M.start(game)
  if M.disabled or not game.gameOver or game.gameOver.revive105 then return false end
  local k = M.fairyBottle(game)
  if not k then return false end
  local t = T(game)
  setInv(game, k, t.empty)
  local r = { t = 0, bottle = k }
  game.gameOver.revive105 = r
  -- OURS: the revival fairy is drawn as the fairy drop (Sprite_E3's picture) rising over Link
  local lk = game.link
  if lk then
    local d = { type = 0xE3, kind = "fairy", x = lk.x, y = lk.y + 8, z = 0, zsub = 0, zvel = 0, xvel = 0, yvel = 0,
                ai = 0, t = 0, revive105 = true, world = lk.world, room = game.interior and game.interior.room or nil,
                lower = game.interior and game.interior.lower or false }
    game.drops = game.drops or {}
    game.drops[#game.drops + 1] = d
    r.drop = d
  end
  game.revives105 = (game.revives105 or 0) + 1
  M.count = (M.count or 0) + 1
  return true
end

-- one held frame; true when the revival ended this frame
function M.tick(game)
  local go = game.gameOver
  local r = go and go.revive105
  if not r then return false end
  r.t = r.t + 1
  local d, lk = r.drop, game.link
  if d and lk then
    d.z = math.min(32, math.floor(r.t / 3))
    d.x = lk.x + math.floor(math.sin(r.t / 6) * 6 + 0.5)
  end
  if r.t < M.HOLD then return false end
  if d then
    for i = #(game.drops or {}), 1, -1 do if game.drops[i] == d then table.remove(game.drops, i) end end
  end
  local t = T(game)
  local st = game.stats
  st.health = math.min(st.healthMax or t.fill, (st.health or 0) + t.fill)
  game.gameOver = nil
  game.recoil = nil
  if game.deaths and game.deaths > 0 then game.deaths = game.deaths - 1 end
  return true
end

function M.install(G)
  if G.revive105Installed then return end
  G.revive105Installed = true
  local go0 = G.updateGameOver
  if not go0 then return end
  function G:updateGameOver(...)
    local go = self.gameOver
    if go and not go.revive105 and (go.t or 0) == 0 and T(self) then M.start(self) end
    if go and go.revive105 then
      M.tick(self)
      return
    end
    return go0(self, ...)
  end
  local dg0 = G.drawGameOver
  function G:drawGameOver(...)
    local go = self.gameOver
    if go and go.revive105 then return M.draw(self) end
    if dg0 then return dg0(self, ...) end
  end
end

-- the world stays drawn (no fade) while the fairy rises
function M.draw(game) end

return M
