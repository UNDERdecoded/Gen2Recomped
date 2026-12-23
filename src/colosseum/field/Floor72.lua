-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A FLOOR HAS NO SLOPE LIMIT IN THE GAME (story round 72, start.dol USA).
--
-- User-visible bug (round 72, r72k): on Mt. Battle's last area (D2_cloud_4) Wes could not climb the ramp from
-- zone 9's platform to the crater: the ramp's foot is a seam triangle with normal y 0.49, under the port's slope
-- limit (FieldCollision.MIN_FLOOR_NY 0.5, round 4's own rule) - the move was refused at x 1158.6 every frame, so the
-- 100th battle (the crater) was out of reach.
-- FROM CODE: the floor collector 0x8010E138 lists every slot-1 triangle whose XZ outline holds the point (0x8010DEF0:
-- the bounding box, then the three edge signs) with its height (0x8010C8D0); no normal test anywhere. The character
-- step (0x8018E9B4 flag 0x200) then keeps the highest floor below the raised point + 10.0 (sda2 -0x5EA0), else the
-- highest one, else y 0. So any floor triangle is walkable; the walls (slot 2) are what stop a climb.
-- PORT: Field sets coll.anySlope72 on a Colosseum disc floor (not a COLOSSEUM+ room, not an XD floor); Wes's step
-- (Move33.tryMove) and Rui's (Partner44) accept a floor triangle by M.ok - floorAt's ny > 0.02 already. The port's
-- step height (FC.STEP 5) is NOT changed here (the game's 10 above the raised point = 18.5 above the feet is a much
-- bigger change - listed for a later round). No game data here.

local M = {}
M.ON = true
-- story r73: THE STEP HEIGHT. 0x8018E9B4 keeps the highest floor below the RAISED point (+8.5) + 10.0 = the feet + 18.5
-- (the port: + 5, FieldCollision.STEP). On a disc floor (coll.anySlope72) Wes's and Rui's steps now use 18.5.
-- RECONSTRUCTED (held back): the game's fallback when no floor is below that limit (the highest floor of all, however
-- high; y 0 when there is none) - the port keeps refusing the move there. A scan of every disc room (scratch r73
-- lua73/step73.lua: each walkable triangle's centre, 8 neighbours at 2.5, walls respected): the fallback alone would
-- differ in 2 rooms (D4_tower_2F / M3_out: 35-46 up onto a ledge); the 18.5 limit (ported) in 5 (D4_out 11 spots up 7,
-- M1_out 43 up 6-7, M4_subway_1F 1 up 13, M1_gym_1F 1 up 8, M2_building_2F 1 up 7.3 - story r74 corrects round 73,
-- which counted the last two as fallback cases). Dolphin (r74 kit dol2, K10_gym_in): Wes walked from y 0 onto the
-- gym's 8-high side floor - but the port's step 5 also reaches it by another way, so it does not decide the limit;
-- no Dolphin state reaches D4_tower_2F / M3_out (the fallback stays held back). -- r93: checked in Dolphin, ported (below).
M.STEP_DISC = 18.5
M.STEP_ON = true
M.MIN_NY = 0.02 -- FieldCollision.floorAt's own "is a floor" test
M.stats = { steep = 0 }

function M.ok(coll, t)
  if not t then return false end
  local FC = require("src.colosseum.field.FieldCollision")
  if FC.walkable(t) then return true end
  if M.ON and coll and coll.anySlope72 and t.ny and t.ny > M.MIN_NY then M.stats.steep = M.stats.steep + 1; return true end
  return false
end

-- story r93 (-- r93): THE FALLBACK, CHECKED IN DOLPHIN. Kit colosseum/r90 dol90: a state built from K13_gym_done_outside
-- by poking d77a_s20's story flags and asking for a floor change to M3_out (py/colram.py, run w93a), Wes moved to
-- (-22.47, -5.04, 133.5) (py/wesmove.py: every copy of his position), then the stick +z for 25 frames (w93qD): he
-- ended at (-22.5, 41.0, 140.0) - lifted 46 onto the bridge, the scan's case (scratch r90 py/step93b.lua: from
-- (-22.47, -5.04, 134.59) +z, no floor below the feet + 18.5, the highest 41.0). Sheet r90/sheets/dol_w93q_step_fallback.png.
-- So the game's "else the highest floor" is ported (M.FALLBACK). RECONSTRUCTED / held back: "no floor at all -> y 0"
-- (the port still refuses a step onto no floor: its mesh edges stand for walls the port does not have).
M.FALLBACK = true
M.stats.fallback = 0

-- the floor a step lands on (Move33 / Partner44): the game's step limit on a disc floor, the port's elsewhere
function M.floor(coll, x, z, y)
  local FC = require("src.colosseum.field.FieldCollision")
  local disc = M.STEP_ON and coll and coll.anySlope72
  local up = disc and M.STEP_DISC or FC.STEP
  local fy, t = coll:floorAt(x, z, y, up)
  if fy == nil and disc and M.FALLBACK then
    fy, t = coll:floorAt(x, z, y, 1e6)
    if fy ~= nil then M.stats.fallback = M.stats.fallback + 1 end
  end
  return fy, t
end

return M
