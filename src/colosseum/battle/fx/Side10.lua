-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE CAMERA'S SIGN IS THE BATTLE'S, NOT THE SIDE'S (move fx round 10; user-visible: WES stood behind-RIGHT of
-- his POKeMON in the send-out's OUT shot and in front procedural shots, behind-LEFT in Dolphin).
--
-- FROM CODE (start.dol):
--   * the battle set-up 0x8020D1FC gets the battle's MODE index once (0x801F76B8 kind 5, before its side loop) and,
--     per side, 0x801F72B0(mode, sides, side, &flag, &sign): flag = the mode table's row +0x00 u16 (0x801F7870 ->
--     0x801F7858; the table is common_rel's, r13 - 0x78E4) - the SAME for every side; only the sign (+0x0F) flips
--     per side (two sides: flag 1 -> side 0 +1 / side 1 -1, flag 0 the reverse);
--   * 0x801C3FBC stores flag / sign in the trainer row (+0x0E / +0x0F) and the trainer handler's +0x76 = -1 when the
--     flag is set, else +1; 0x801C3E3C (a POKeMON handler joining a row) and 0x801C3430's placement loop write
--     +0x76 the same way from the row's +0x0E. So EVERY handler of a battle has the same +0x76 - the sign the shot
--     code 0x801D30BC reads as "mirror the camera animation" and 0x801D349C as the procedural yaw's sign.
--   * the USA disc's mode table (5 rows): rows 2 / 4 have flag 1, rows 0 / 1 / 3 flag 0 (rows 1 / 3 and 2 / 4 carry
--     the same four ids swapped in pairs).
-- Round 36 took +0x76 for "the foe's side" (handler.far = side 2): the player's shots were the game's mirrored
-- across the POKeMON's forward axis (the trainer seen on the wrong side), the foe's right.
-- RECONSTRUCTED: which mode row a port battle is (the battle object's +0x00 index is not traced); Dolphin's BATTLE
-- NOW (Ludicolo vs Shuckle, fx5 movies: OUT, RAIN DANCE, ASTONISH) shows the player's shots mirrored and the foe's
-- unchanged = flag 1 for both, so the port uses flag 1 for every battle (M.FLAG). World-placed camera animations
-- (sequence flag 4: the snag's land / shake / miss, weather "_all") keep the side rule CamAxes3 was matched with.

local M = {}
M.OFF = false
M.FLAG = true            -- the battle's mode flag (+0x76 = -1 for every handler)
-- cbfx2 (COLO-BFX-2, Dolphin RAM of battle 17 TRUDLY, states cb2d / cb2f): the six handlers' +0x76 are NOT all the same -
-- the player's trainer and both POKeMON (placed at game -x, turned +pi/2) hold -1, the foe's three (+x, -pi/2) hold +1;
-- the shot record 0x804673A0 agrees (player shots yaw = turn - a, foe shots turn + a). So with the flag set only the
-- player's side is "far" (round 36 had the foe's). M.PER_SIDE = false restores round 10's every-handler rule.
M.PER_SIDE = true        -- cbfx2
M.stats = { shots = 0, flipped = 0 }

local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end
M.has = has

-- the handler's +0x76 < 0 for a shot (h = Cam36Battle.handler's table, seq = the sequence or nil)
function M.far(h, seq)
  if M.OFF or not h then return h and h.far end
  if seq and seq.cam and has(seq.flags, 4) then return h.far end -- world-placed: unchanged (see above)
  if M.PER_SIDE then return (M.FLAG and not h.far) and true or false end -- cbfx2: flag 1 = the player's side only
  return M.FLAG and true or false
end

function M.install()
  local Cam = require("src.colosseum.battle.BattleCam36")
  if Cam._fx10side then return end
  Cam._fx10side = true
  local oShot = Cam.shot
  Cam.shot = function(D, cam, h, seq, ...)
    if h and not M.OFF then
      local f = M.far(h, seq)
      if f ~= h.far then M.stats.flipped = M.stats.flipped + 1 end
      h.sideFar, h.far = h.far, f
    end
    M.stats.shots = M.stats.shots + 1
    return oShot(D, cam, h, seq, ...)
  end
end

return M
