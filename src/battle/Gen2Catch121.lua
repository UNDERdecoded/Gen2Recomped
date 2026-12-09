-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 CATCH, ROUND 121: two things src/battle/Gen2Catch120.lua left on the
-- older assumption.  The rules are field.gen2RomTables (src/import/
-- Gen2Parity121.lua); nothing here holds cartridge data.
--
-- POLISHED CRYSTAL'S HEAVY AND MOON BALLS are form-aware.  GetSpeciesWeight
-- and GetEvosAttacksPointer both go through GetSpeciesAndFormIndex, so an
-- Alolan or Galarian form weighs what ITS row says and evolves the way ITS
-- row says (catchForms121.weight / .moon, by species then form).  A form
-- with no row of its own (cosmetic forms, the plain form) keeps the
-- species' value, exactly as the index function falls back to species - 1.
--
-- PRISM'S BALLS EACH HAVE THEIR OWN RANDOM STREAM.  Every random byte of a
-- Prism throw -- IsCriticalCapture's and both bytes of each GetPokeBallWobble
-- check -- comes from BallRandomBasedOnBall: StableRandom on an 8-byte state
-- the ball picks (its place in the ROM's ball list; any other ball shares
-- the default slot).  The states live in WRAM and FinishContinueFunction
-- refills them from Random every time the game is loaded, so here they live
-- with the loaded save (weak-keyed: a reload starts fresh, as on the
-- cartridge) and are filled from the app's random source on first use.
--
-- StableRandom itself, as the routine computes it (state s0..s7):
--   s0..s3  a 32-bit xorshift-style step (reseeded from s7's LCG when all
--           four are zero)
--   s4..s6  a multiply-with-carry step (s4:s5 = s4 mod M + s6 * K, s6 = s5),
--           with the cycle table / low-byte table fix-ups before it and an
--           LCG reseed when it would stick
--   s7      an 8-bit LCG: x * 73 + add
-- and the byte returned mixes one of s0..s3 (picked by the LCG's top bits)
-- with s5 by add / xor / sub / reverse sub (picked by the next two bits).
local M = {}

local floor = math.floor
local function band(a, b) return require("bit").band(a, b) end
local function bxor(a, b) return require("bit").bxor(a, b) end

local function tables(data, name)
  local f = data and data.field
  local t = f and f.gen2RomTables
  return t and t[name] or nil
end

-- ------------------------------------------------------------ StableRandom
local function lcg(s, P)
  local x = s[8]
  local v = (x * 8) % 256 + (x % 4) * 64 + x + (P.lcgAdd or 0)
  s[8] = v % 256
  return s[8]
end

-- one StableRandom call on state s (1-based: s[1] = s0 .. s[8] = s7)
function M.stable(s, P)
  -- the xorshift head
  local e, d, c, b = s[1], s[2], s[3], s[4]
  if b == 0 and c == 0 and d == 0 and e == 0 then
    b = lcg(s, P) c = lcg(s, P) d = lcg(s, P) e = lcg(s, P)
    s[4] = b
  end
  e = bxor(e, d) d = bxor(d, c) c = bxor(c, b)
  s[3], s[2], s[1] = c, d, e
  local e2 = (e * 2) % 256
  local d2 = (d * 2) % 256 + floor(e / 128)
  local c2 = (c * 2) % 256 + floor(d / 128)
  s[2] = bxor(s[2], e2)
  s[3] = bxor(s[3], d2)
  s[4] = bxor(s[4], c2)
  local nb, nc = s[4], s[3]
  local b2 = (nb * 2) % 256 + floor(nc / 128)
  local carry = floor(nb / 128)
  s[2] = bxor(carry, s[2])
  s[1] = bxor(s[1], b2)
  -- the s4..s6 fix-ups
  local cyc, low = P.cycle or {}, P.low or {}
  local k6, k5, k4 = s[7], s[6], s[5]
  if k5 ~= 0 or k6 ~= 0 then
    for i = 0, floor((#cyc - 3) / 3) - 1 do
      local p = i * 3 + 1
      if cyc[p] == k6 and cyc[p + 1] == k5 and cyc[p + 2] == k4 then
        s[7], s[6], s[5] = cyc[p + 3], cyc[p + 4], cyc[p + 5]
        break
      end
    end
  else
    for i = 1, #low do
      local a = low[i]
      if a == nil or a == 0 then break end
      if a == k4 then
        local v = low[i + 1]
        if v and v ~= 0 then s[5] = v
        else
          lcg(s, P)
          s[7], s[6], s[5] = cyc[1], cyc[2], cyc[3]
        end
        break
      end
    end
  end
  -- the multiply-with-carry step
  local mod, top, mul = P.mod or 256, P.top, P.mul or 1
  local dd = s[5]
  if dd >= mod then dd = dd - mod end
  local ee, cc = s[6], s[7]
  if (ee == 0 and cc == 0 and dd == 0) or (band(cc, ee) == 255 and dd == top) then
    cc = lcg(s, P)
    dd = lcg(s, P)
    if dd >= mod then dd = dd - mod end
    ee = lcg(s, P)
  end
  s[7] = ee
  local v = (dd + cc * mul) % 65536
  s[6] = v % 256
  s[5] = floor(v / 256)
  -- the output
  local r = lcg(s, P)
  local rot = (r * 4) % 256 + floor(r / 64)
  local pick = s[(rot % 4) + 1]
  local sel = floor(rot / 64)
  local q = s[6]
  if sel == 0 then return (pick + q) % 256
  elseif sel == 1 then return bxor(pick, q)
  elseif sel == 2 then return (pick - q) % 256
  else return (q - pick) % 256 end
end

-- --------------------------------------------------------- the streams
M.streams = setmetatable({}, { __mode = "k" })

function M.slotOf(P, item)
  local s = P.slots and P.slots[item]
  if s == nil then s = P.default end
  return s
end

-- the state for a ball, filled on first use (SeedStableRNGSeedsWith
-- TemporaryValues: Random bytes)
function M.state(save, P, item, seed)
  local key = type(save) == "table" and save or M
  local per = M.streams[key]
  if not per then per = {} M.streams[key] = per end
  local slot = M.slotOf(P, item)
  if slot == nil then return nil end
  local s = per[slot]
  if not s then
    s = {}
    local r = seed or function() return love.math.random(0, 255) end
    for i = 1, 8 do s[i] = r() % 256 end
    per[slot] = s
  end
  return s
end

-- an rng(lo, hi) drawing from the ball's stream (the catch only ever asks
-- for a byte; a wider range still comes from the stream, folded)
function M.rngFor(save, P, item)
  local s = M.state(save, P, item)
  if not s then return nil end
  return function(lo, hi)
    local v = M.stable(s, P)
    lo, hi = lo or 0, hi or 255
    if lo == 0 and hi == 255 then return v end
    return lo + v % (hi - lo + 1)
  end
end

-- ------------------------------------------------------------- the hooks
local installed = false
function M.install()
  if installed then return end
  installed = true
  local C = require("src.battle.Gen2Catch120")
  -- the enemy's form and the tables the throw needs
  local rawContext = C.context
  C.context = function(battle, ball)
    local c = rawContext(battle, ball)
    local mon = battle and battle.enemy and battle.enemy.mon
    c.form = mon and tonumber(mon.form) or nil
    c.forms121 = tables(battle and battle.data, "catchForms121")
    local P = tables(battle and battle.data, "ballRng121")
    if P then
      local item = C.itemIndex(battle, ball)
      c.ballRng121 = item and M.rngFor(battle.game and battle.game.save, P, item) or nil
    end
    return c
  end
  -- Polished: the form's own weight / evolutions
  local rawPolished = C.polished
  C.polished = function(R, item, c, rng)
    local F = c and c.forms121
    local rec = R and R.balls and R.balls[item]
    local form = c and c.form
    if F and rec and form and c.species then
      local over
      if rec.kind == "heavy" and F.weight and F.weight[c.species] and F.weight[c.species][form] ~= nil then
        over = {}
        for k, v in pairs(rec) do over[k] = v end
        over.weight = { [c.species] = F.weight[c.species][form] }
      elseif rec.kind == "moon" and F.moon and F.moon[c.species] and F.moon[c.species][form] ~= nil then
        over = {}
        for k, v in pairs(rec) do over[k] = v end
        over.species = F.moon[c.species][form] and { c.species } or {}
      end
      if over then
        local R2 = {}
        for k, v in pairs(R) do R2[k] = v end
        R2.balls = setmetatable({ [item] = over }, { __index = R.balls })
        return rawPolished(R2, item, c, rng)
      end
    end
    return rawPolished(R, item, c, rng)
  end
  -- Prism: the ball's own stream for every random byte of the throw
  local rawPrism = C.prism
  C.prism = function(R, item, c, rng)
    if c and c.ballRng121 then rng = c.ballRng121 end
    return rawPrism(R, item, c, rng)
  end
end

return M
