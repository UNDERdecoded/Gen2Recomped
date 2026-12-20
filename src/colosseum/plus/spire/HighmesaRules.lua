-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 2: chapter E6 HIGHMESA - the rules of the THREE ELDERS' TRIALS (COLOSSEUM_PLUS.md 3.5 E6, 31.6).
-- Pure (no love.*, no field): the tests run every rule here; plus/spire/SpireField calls it for the scripts (p.hm*).
--
--   THE TRIAL OF THE LIGHT (ELDER IVRA, the WINDWARD CAMP): three WIND-LANTERNS on the camp's three rises. A lantern only
--   catches from a LIGHT POKeMON's glow (party tier >= 1); the wind snuffs it again after the glow's HOLD (LIGHT 30 s,
--   RADIANT 40 s, IRIDESCENT 50 s; round 2 played: the path round the tents runs ~30 s at a walk). All three burning at once = the trial passed. Retry any time (never a soft-lock).
--
--   THE TRIAL OF THE WIND (ELDER ORWIN, THE SINGING CAVE): the WIND ORGAN - five WIND HOLES in a ring round the cave's
--   heart (EAGLE north, then clockwise SERPENT, STAG, OWL, HARE). Pulling a hole's stopper stirs the draught: that hole AND
--   its two ring neighbours flip (singing <-> still). The cave's three LISTENING STONES name the song: EAGLE, STAG and OWL
--   sing, the rest are still. The ring of five is solvable from every state (the toggle matrix is invertible over GF(2):
--   5 is not a multiple of 3), the song's answer from all-still is unique (EAGLE, SERPENT, HARE - pulling the three named
--   holes does NOT make the song), and the STILL STONE puts every stopper back (all still).
--
--   THE TRIAL OF THE GALE (ELDER HALDIS): a trainer battle (data trainers/e6.lua) - no rule here.

local M = {}

-- ---- the wind organ -----------------------------------------------------------------------------------------------------
M.HOLES = { "EAGLE", "SERPENT", "STAG", "OWL", "HARE" }        -- clockwise from north
M.N = #M.HOLES
M.SONG = { EAGLE = true, STAG = true, OWL = true }            -- the listening stones' song

local function bit(i) return 2 ^ (i - 1) end
local function has(mask, i) return math.floor((mask or 0) / bit(i)) % 2 == 1 end
M.has = has

function M.index(name) for i, n in ipairs(M.HOLES) do if n == name then return i end end end

-- the song as a mask
function M.songMask(song)
  local m = 0
  for i, n in ipairs(M.HOLES) do if (song or M.SONG)[n] then m = m + bit(i) end end
  return m
end

-- flip hole i of a mask
local function flip(mask, i) if has(mask, i) then return mask - bit(i) end return mask + bit(i) end

-- pull the stopper of hole i (1..N): that hole and its two neighbours flip -> new mask
function M.pull(mask, i)
  local n = M.N
  local a, b = ((i - 2) % n) + 1, (i % n) + 1
  return flip(flip(flip(mask or 0, i), a), b)
end

-- the holes singing in a mask -> { "EAGLE", ... }
function M.singing(mask)
  local out = {}
  for i, n in ipairs(M.HOLES) do if has(mask, i) then out[#out + 1] = n end end
  return out
end

function M.isSong(mask, song) return (mask or 0) == M.songMask(song) end

-- the fewest pulls from `mask` to the song (breadth first over the 32 states) -> { hole indices } or nil
function M.solve(mask, song)
  local goal = M.songMask(song)
  local start = mask or 0
  if start == goal then return {} end
  local prev, q, h = { [start] = false }, { start }, 1
  while h <= #q do
    local s = q[h]; h = h + 1
    for i = 1, M.N do
      local t = M.pull(s, i)
      if prev[t] == nil then
        prev[t] = { s, i }
        if t == goal then
          local path, c = {}, t
          while prev[c] do table.insert(path, 1, prev[c][2]); c = prev[c][1] end
          return path
        end
        q[#q + 1] = t
      end
    end
  end
  return nil
end

-- every state can reach the song (the check the tests run)
function M.allSolvable(song)
  for s = 0, 2 ^ M.N - 1 do if not M.solve(s, song) then return false, s end end
  return true
end

-- ---- the wind-lanterns ----------------------------------------------------------------------------------------------------
M.LANTERNS = 3
M.HOLD = { [1] = 30, [2] = 40, [3] = 50 }   -- seconds a lantern burns after the glow lit it, by the lead's tier

function M.hold(tier)
  tier = tonumber(tier) or 0
  if tier < 1 then return 0 end
  return M.HOLD[math.min(3, tier)]
end

-- lit = { [k] = { at = seconds, hold = seconds } }; now -> the lanterns burning now (a set) and their count
function M.burning(lit, now)
  local on, n = {}, 0
  for k = 1, M.LANTERNS do
    local l = lit and lit[k]
    if l and l.at and (now - l.at) <= (l.hold or 0) then on[k] = true; n = n + 1 end
  end
  return on, n
end

-- the trial: all three burning at once
function M.lanternsDone(lit, now)
  local _, n = M.burning(lit, now)
  return n >= M.LANTERNS
end

-- the time a route of `dist` units takes at the run speed (the field's 70 u/s) - the tests check the route fits the
-- LIGHT hold with room to spare, and that a plain walk (30 u/s) does not
M.RUN, M.WALK = 70, 30
function M.routeSecs(dist, speed) return (dist or 0) / (speed or M.RUN) end

return M
