-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 116: THE RIDDLE CARVINGS OF LINK'S HOUSE AND THE MAGIC POWDER (sprite
-- 0xF3, the GBA's own; Sprites31 puts up to three carvings by the riddle
-- count and draws them).
--
--   Powder_ApplyDamageToSprites (0x0811822C): a sprite of type 0xF3 (`cmp r0,
--     #0xf3` 0x081182C8; the Buzzblob 0x0D shares the branch) whose +0x1082 is
--     0 (0x081182F0) -> 0x081183C0: +0x1082 = 1 and the poof garnish (as
--     Chicken115's cucco). Tested every 4th frame per slot ((frame ^ k) & 3),
--     sprite state 9, bump & 0x20 clear, the powder's box over the sprite's.
--   Sprite 0xF3's main (0x0811130C), after its draw: the timer +0xFD2 (the
--     literal of 0x08111320) at 1 (`cmp r0, #1` 0x08111328) clears +0x1082;
--     +0x1082 set and the timer at 0: the picture step +0xF62 (the literal
--     of 0x08111348) goes up while <= 2 (`cmp r0, #2` 0x08111350), else down
--     (so 0 1 2 3 2 3 ...), the timer 0x40 (`movs r1, #0x40` 0x08111374).
--   The draw (0x081114D0): the entry step * 36 + carving * 12 of the table at
--     the literal of 0x081114FA (Sprites31's f3Tab: dmd pointer, count,
--     palette) -- steps 0..3, twelve entries; Sprites31 read the first nine.
--     Step 1 (`cmp r0, #1` 0x08111556) puts a sparkle garnish every 16th
--     frame ((frame ^ k) & 0xF, `movs r1, #0xf` 0x08111564) at a random
--     offset (0x080C9A58).
--
-- OURS: the step-1 sparkle garnish is counted (game.carvingSparkles116), not
-- drawn (the sparkle garnish is not ported); the rest of 0xF3's main (its
-- z bounce, 0x081113B8..) is not followed -- the carvings never move in play.
-- In a normal game the carvings need the riddle count, i.e. the Four Swords
-- link (Sprites31): unreachable without it.

local bit = require("bit")
local band, bxor = bit.band, bit.bxor

local M = { NAME = "carving116" }

M.IMM = {
  powder = { 0x081182C8, 0x2800 },   -- cmp r0, #0xf3
  clearAt = { 0x08111328, 0x2800 },  -- cmp r0, #1
  upTo = { 0x08111350, 0x2800 },     -- cmp r0, #2
  timer = { 0x08111374, 0x2100 },    -- movs r1, #0x40
  sparkAt = { 0x08111556, 0x2800 },  -- cmp r0, #1
  sparkMask = { 0x08111564, 0x2100 },-- movs r1, #0xf
}
M.LIT = { timerOff = 0x08111320, head = 0x08111336, step = 0x08111348, tab = 0x081114FA }
M.CALL = { { 0x081182FC, 0x081183C0 }, { 0x0811131A, 0x081114D0 }, { 0x08111590, 0x080C9A58 } }

local function off(a) return a - 0x08000000 end
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end
-- `lsls rd, rm, #n` -> n
local function lslImm(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0 then return nil end
  return math.floor(band(h, 0x07C0) / 64)
end

local function dmd(rom, p, n)
  local t = {}
  for i = 0, n - 1 do
    local q = p + i * 8
    local x, y = rom:u16(q), rom:u16(q + 2)
    t[i + 1] = { x >= 0x8000 and x - 0x10000 or x, y >= 0x8000 and y - 0x10000 or y, rom:u8(q + 4), rom:u8(q + 5), rom:u8(q + 7) }
  end
  return t
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local A113 = require("src.zelda.alttp.Ambient113")
  local imm8, lit = A113.imm8, A113.lit
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  for _, c in ipairs(M.CALL) do if blTarget(rom, c[1]) ~= c[2] then ok = false end end
  -- the entry size: step * ((1 << 3) + 1) << 2, carving * ((1 << 1) + 1) << 2
  local s1, s2, c1, c2 = lslImm(rom, 0x081114E6), lslImm(rom, 0x081114EA), lslImm(rom, 0x081114F4), lslImm(rom, 0x081114F8)
  local S31 = require("src.zelda.alttp.Sprites31")
  ok = ok and L.head == 0x1082 and L.step == 0xF62 and L.timerOff == 0xFD2 and s1 and s2 and c1 and c2
       and L.tab == S31.OFF.f3Tab + 0x08000000
  if not ok then check(false, "carving116: the riddle carvings' powder rule / steps (immediates / literals / calls)") return {} end
  local stepSize = ((2 ^ s1) + 1) * (2 ^ s2)
  local entSize = ((2 ^ c1) + 1) * (2 ^ c2)
  local per = stepSize / entSize
  local steps = v.upTo + 2
  local t = { type = v.powder, clearAt = v.clearAt, upTo = v.upTo, timer = v.timer, sparkAt = v.sparkAt,
              sparkMask = v.sparkMask, per = per, steps = steps, f3 = {} }
  for i = 0, steps * per - 1 do
    local p = off(L.tab) + i * entSize
    local n = rom:u32(p + 4)
    local ptr = rom:u32(p)
    if n < 1 or n > 16 or band(ptr, 0xFF000000) ~= 0x08000000 then ok = false break end
    t.f3[i + 1] = { dmd = dmd(rom, off(ptr), n), n = n, pal = rom:u8(p + 8) }
  end
  ok = ok and per == 3 and entSize == 12 and steps == 4 and #t.f3 == steps * per and t.timer > t.clearAt
  check(ok, "carving116: the numbers agree (entry sizes, steps, the twelve pictures)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.f3 and t.type and t
end
M.T = T

-- Sprites31 read nine pictures: the steps past 2 come from here
function M.patch(game, t)
  local s31 = game.data and game.data.t and game.data.t.spr31
  if not (s31 and s31.f3) or game.carving116Patched == s31 then return end
  for i = #s31.f3 + 1, #t.f3 do s31.f3[i] = t.f3[i] end
  game.carving116Patched = s31
end

local function carvings(game, t)
  local l = {}
  if game.state ~= "room" or not game.actors then return l end
  for i, s in ipairs(game.actors.list or {}) do
    if s.type == t.type and s.carving and not s.dead then l[#l + 1] = { s, s.index or i } end
  end
  return l
end

-- the powder's pass (0x081182C8 / 0x081182F0)
function M.powderFrame(game, t, a)
  local cb = game.data.roomIdx and game.data.roomIdx.combat
  if not cb then return end
  local Actors = require("src.zelda.alttp.Actors")
  for _, e in ipairs(carvings(game, t)) do
    local s, k = e[1], e[2]
    if band(bxor(game.frame or 0, k), 3) == 0 and band(cb.bump and cb.bump[s.type + 1] or 0, 0x20) == 0
       and (s.lower or false) == (a.lower or false) then
      local bx, by, bw, bh = Actors.hitbox(cb, s)
      if bx and Actors.overlapCart(a.x - 8, a.y - 8, 15, 15, bx, by - (s.z or 0), bw, bh) and (s.head116 or 0) == 0 then
        s.head116 = 1
        local C = require("src.zelda.alttp.Chicken115")
        local ct = C.T(game)
        if ct then pcall(C.poof, game, ct, s) end
        game.carvingHits116 = (game.carvingHits116 or 0) + 1
      end
    end
  end
end

-- one carving's main (its timer counted down first)
function M.step(game, t, s, k)
  if (s.t116 or 0) > 0 then s.t116 = s.t116 - 1 end
  if s.t116 == t.clearAt then s.head116 = 0 end
  if (s.head116 or 0) ~= 0 and (s.t116 or 0) == 0 then
    local a = s.A or 0
    s.A = (a <= t.upTo) and a + 1 or a - 1
    s.t116 = t.timer
    game.carvingSteps116 = (game.carvingSteps116 or 0) + 1
  end
  if (s.A or 0) == t.sparkAt and band(bxor(game.frame or 0, k), t.sparkMask) == 0 then
    game.carvingSparkles116 = (game.carvingSparkles116 or 0) + 1
  end
end

function M.frame(game)
  local t = T(game)
  if not t or M.disabled then return end
  M.patch(game, t)
  if game.textBox or game.roomScroll then return end
  for _, e in ipairs(carvings(game, t)) do M.step(game, t, e[1], e[2]) end
end

function M.install(G)
  if G.carving116Installed then return end
  G.carving116Installed = true
  local updAnc0 = G.updateAncillae
  function G:updateAncillae(...)
    local t = T(self)
    if t and not M.disabled and self.anc and self.state == "room" then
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
end

return M
