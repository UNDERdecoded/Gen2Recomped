-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44: THE SCRIPTED WALK SPEED FROM THE GAME'S CODE (user report: the
-- pond boy / the D2_out runner run at the run clip's foot speed, not the
-- game's).
--
-- Read in start.dol (USA):
--   * a character's WALK speed (+0x34 of its object) = the character table
--     row's +0x10 / the walk clip's frame count, its RUN speed (+0x38) =
--     +0x14 / the run clip's frame count (0x8018E1C4: 0x8018E5F8 and
--     0x8018E678; the clips are the row's slots 2 and 3, 0x8018F4C8).
--   * 0x80188214 (the move / path step's speed; paths pass the path's +0x58
--     = native 69's value, native 74 resets it to 1.0) turns the script's
--     speed s into units per frame:
--         s <= 0.4        v = s / 0.4 * (walk * 0.5)
--         0.4 < s <= 1.0  v = walk * 0.5 + (s - 0.4) / 0.6 * (walk * 0.5)
--         s > 1.0         v = walk + (s - 1.0) * (run - walk)
--     (x 1.2 on a 50 Hz console - not used here).
--   * the clip follows the distance moved (0x80181D48 -> 0x80185B90): the
--     normalised speed n = v / walk up to walk, 1 + (v - walk) / (run - walk)
--     up to run, 2.0 beyond; n < 0.4 -> the idle clip (kind 1), n < 1.5 ->
--     walk (kind 2), else run (kind 3).
-- So native 69 (s = 2.0 for Phenac's pond runners and D2_out's runner)
-- gives exactly the run speed; the port used the run clip's foot travel.
-- A character without the table's strides (an old cache, a model without
-- clips) keeps the port's old speeds. FieldCutscene.moveActor asks C.speed44.
--
-- No game data here (the thresholds above are the code's constants).

local M = {}
M.stats = { calls = 0, fromCode = 0, fallback = 0 }
M.ENABLED = true
M.FPS = 60 -- the game's frame clock (speeds are per frame)

-- s -> units per frame (0x80188214)
function M.velocity(s, walk, run)
  if s <= 0.4 then return s / 0.4 * (walk * 0.5) end
  if s <= 1.0 then return walk * 0.5 + (s - 0.4) / 0.6 * (walk - walk * 0.5) end
  return walk + (s - 1.0) * (run - walk)
end

-- units per frame -> the normalised speed (0x80181D48)
function M.normalised(v, walk, run)
  if v >= run then return 2.0 end
  if v > walk then return 1.0 + (v - walk) / (run - walk) end
  if walk == 0 then return 0 end
  return v / walk
end

-- the clip kind for a normalised speed (0x80185C34)
function M.role(n)
  if n < 0.4 then return "idle" end
  if n < 1.5 then return "walk" end
  return "run"
end

-- the walk / run speeds (units per frame) of an actor, from its table row
function M.speeds(a)
  local row = type(a.crow) == "table" and a.crow or nil
  local st = row and row.stride
  if not (st and type(st[1]) == "number" and type(st[2]) == "number" and st[1] > 0 and st[2] > 0) then return nil end
  local Actor = require("src.colosseum.field.FieldActor")
  local m = a.m
  if not (m and m.anims) then return nil end
  local wi, ri = Actor.roleClip(m, row, "walk"), Actor.roleClip(m, row, "run")
  local wc, rc = wi and Actor.clip(m, wi), ri and Actor.clip(m, ri)
  if not (wc and rc and (wc.frames or 0) > 0 and (rc.frames or 0) > 0) then return nil end
  local add = require("src.colosseum.field.ColoWalk1").frameAdd(row) -- colowalk1: the game's clip length = decoded frames + 1 (Dolphin RAM 9/31, 13/18); XD rows 0
  return st[1] / (wc.frames + add), st[2] / (rc.frames + add)
end

-- { v = units per second, role } for a scripted move at speed s, or nil
function M.speed(a, s)
  M.stats.calls = M.stats.calls + 1
  if not M.ENABLED then return nil end
  local w, r = M.speeds(a)
  if not w then M.stats.fallback = M.stats.fallback + 1; return nil end
  local v = M.velocity(s or 1, w, r)
  M.stats.fromCode = M.stats.fromCode + 1
  return { v = v * M.FPS, role = M.role(M.normalised(v, w, r)) }
end

function M.install()
  local C = require("src.colosseum.field.FieldCutscene")
  if C.speed44 then return end
  C.speed44 = function(a, k) return M.speed(a, k) end
end

return M
