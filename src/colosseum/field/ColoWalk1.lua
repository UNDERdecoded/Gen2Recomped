-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON COLOSSEUM, round colowalk1 (after XD-WALK-1: "are vanilla Colosseum's walk / run / NPC speeds 2x too fast
-- like XD's were?"). ANSWER: NO - Colosseum's speeds are per VI, not per 30 Hz frame. What was wrong is smaller:
--
-- CODE-DERIVED (start.dol USA, read from Dolphin RAM; r13 = 0x80480820, r2 = 0x804836A0):
--   * 0x80188214 (the move speed, field/Path44.velocity) ends with position += RotY(heading) x (0, 0, v) x N, where
--     N = 0x800D3088 = *(r13-0x5DA0)+0x54 = the VIs since the last game frame (+0x4C counted by the VI callback
--     0x800D3F5C, +0x54 = +0x4C - +0x50, at least +0x58). The field runs at 30 Hz -> N = 2 -> units a second = v x 60.
--     (XD's step is v x 30 x nVI / 60 instead -> XD was 2x in the port, Colosseum is not: Path44.FPS 60 is right.)
--   * the player's pad speed (0x8012E388): the stick components clamped to +-56 (0x38), s = |stick| / 28.0
--     (r2-0x65EC), capped at 2.0 (r2-0x661C), then 0x80188214 -> full tilt = the run speed.
-- MEASURED (Dolphin, kit scratch_claude/colosseum/colowalk1, Phenac M1_out, state m4; 4 DTM records = 1 game frame):
--   * the character objects (0x809E5220 + k x 0xDC: +0x34 walk, +0x38 run, +0x9C position) hold walk = 9 / 31 and
--     run = 13 / 18 for Wes (row stride 9 / 13): the game's clip length = the port's decoded frame count + 1
--     (walk 30, run 17 decoded), as XD-WALK-1 found for XD. Path44 divided by the decoded count: +3% walk, +6% run.
--   * Wes full stick 1.4444 a frame = 43.33 u/s (13 / 18 x 60); the port's player used FieldActor.clipSpeed (the feet:
--     Wes 51.1 run / 18.95 walk) and an all-or-nothing stick.
--   * stick tilt t (raw - 128): 22 -> 9.12 u/s, 43 -> 22.05 u/s; both fit s = (t - 10) / 28 (K 28 from code, the
--     deadzone 10 FITTED from these two points; the SDK clamp is not read).
--   * a Phenac pond runner (native 69 s 2.0) 43.23 u/s = the run speed; Rui (partner) follows with Path44's speeds.
-- COLOWALK1=0 (env) or M.ON = false: the old speeds. XD rows (row.xdRow) are left to src/xd/XdWalk1.

local M = {}
M.ON = not (os.getenv and os.getenv("COLOWALK1") == "0")
M.FRAME_ADD = 1      -- MEASURED (RAM +0x34 / +0x38 vs the port's decoded clip frames)
M.STICK_K = 28.0     -- CODE (r2-0x65EC)
M.STICK_DZ = 10.0    -- FITTED (two Dolphin tilts)
M.S_MAX = 2.0        -- CODE (r2-0x661C)
M.stats = { player = 0 }

local function colRow(a)
  local row = a and type(a.crow) == "table" and a.crow or nil
  if row and not row.xdRow then return row end
end
M.colRow = colRow

-- the frames to add to a decoded clip's count for an actor's row (Path44.speeds)
function M.frameAdd(row)
  if M.ON and type(row) == "table" and not row.xdRow then return M.FRAME_ADD end
  return 0
end

-- a stick magnitude (0..1, LOVE) -> the script speed s (0..2); t = 127 x magnitude
function M.stickS(mag)
  local s = ((mag or 0) * 127 - M.STICK_DZ) / M.STICK_K
  return math.max(0, math.min(M.S_MAX, s))
end

-- Field:update hook (Colosseum rows only): units a second + the clip role, nil = the old way
function M.playerSpeed(f, p, mag, walk)
  if not (M.ON and colRow(p)) then return nil end
  local P = require("src.colosseum.field.Path44")
  if P.ENABLED == false then return nil end
  local w, r = P.speeds(p)
  if not w then return nil end
  local s
  if (mag or 0) >= 0.999 then s = walk and 1 or M.S_MAX -- the keyboard (SHIFT = the walk speed) / a full tilt
  else s = M.stickS(mag) end
  local v = P.velocity(s, w, r)
  local role = P.role(P.normalised(v, w, r))
  if role == "idle" and v > 0 then role = "walk" end -- under n 0.4 the game shows idle; the port keeps the walk clip
  M.stats.player = M.stats.player + 1
  return v * (P.FPS or 60), role
end

return M
