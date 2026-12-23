-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 34 (XD evolution vs Dolphin, -- xd34): the constants a sequence's CAMERA ANIMATION is placed with,
-- read from the player's start.dol at import (import side; no love.*). No game data here.
--   * 0x801A6EA8 (XD's shot of a sequence; Colosseum's 0x801D30BC): a head with a camera animation plays it at the acting
--     POKeMON: position (vtable +0x10), rotation (+0x14) and a SCALE: 1 when the head's flags hold 0x20000000, else
--     0x801D42C4 (handler, 1) = the handler's SIZE CLASS (+0x50, from the .pkx header +0x14: 0x801D843C) through a switch of
--     `lfs f1, d(r2)` (-2 / -1 / 1 / 2 / 3 / else); with flags 0x4000 the position moves to the model's box centre:
--     pos + (box min + max) x the float at `lfs f1, d(r2)` 0x801A718C (0x800B35E4 = the vector scale).
--   * The offsets are taken from the instructions themselves (each must be `lfs f1, d(r2)`), the values from r2 + d.
-- Written into colosseum_cam36.lua as `evo34 = { box = K, size = { [-2] .. [3] = scale, [0] = the default } }` by one
-- tagged line in Xd17Import (an older cache has no evo34: Xd30Evo keeps K = 0.5 and no scale).

local M = {}
M.BOX_LFS = 0x801A718C
M.SIZE_LFS = { [-2] = 0x801D4310, [-1] = 0x801D4318, [1] = 0x801D4320, [2] = 0x801D4328, [3] = 0x801D4330, [0] = 0x801D4338 }

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 or e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
local function q(v) return v and math.floor(v * 1e6 + 0.5) / 1e6 or nil end

-- (pure) `lfs f1, d(r2)` -> d (nil for any other instruction)
function M.lfsR2(w)
  if not w or math.floor(w / 0x4000000) ~= 48 then return nil end
  local rest = w % 0x4000000
  local rd, ra, d = math.floor(rest / 0x200000), math.floor(rest / 0x10000) % 32, rest % 0x10000
  if rd ~= 1 or ra ~= 2 then return nil end
  return d >= 0x8000 and d - 0x10000 or d
end

function M.constants(dol)
  if type(dol) ~= "string" then return nil end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r2 = require("src.colosseum.PkxImport").findR2(dol, secs)
  if not r2 then return nil end
  local function read(at)
    local o = UL.offsetOf(secs, at)
    local d = o and M.lfsR2(u32(dol, o))
    local v = d and UL.offsetOf(secs, r2 + d)
    return v and q(f32(dol, v)) or nil
  end
  local out = { box = read(M.BOX_LFS), size = {} }
  if not out.box then return nil end
  for cls, at in pairs(M.SIZE_LFS) do
    local v = read(at)
    if not v then return nil end
    out.size[cls] = v
  end
  return out
end

return M
