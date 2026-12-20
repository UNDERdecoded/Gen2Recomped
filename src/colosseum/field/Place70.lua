-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHERE RUI STANDS WHEN A ROOM STARTS (story round 70, start.dol USA).
--
-- Round 69 (Pyrite's windmill): the port put Rui 16 units behind Wes on arrival (FieldCutscene's FOLLOW_GAP;
-- Partner44 moved her only when that spot was inside a wall) - the exit corridor, past the exit plane - and blamed
-- her for Wes stopping 0.2 short of it. With the game's spot (below) and her step back inside 9.0 (Partner44.MIN_GAP,
-- story r70) she is 9.4 away and Wes still stops there (r70d): Cross69.KEEP_ARM stays on for another reason.
-- FROM CODE: the room set-up 0x80113B84 puts the leader at the room's entry (0x8012FCD4 -> 0x8018BF24) and then runs
-- 0x8012F610 for the follow table at 0x80426BD0 (two 0x20-byte slots, +0x00 = the leader's slot, +0x04 bit 0 = on):
--   * the leader's position (0x800E3D98) and rotation (0x800E3D6C, the y angle);
--   * for every slot that is on and not the leader, in slot order, the spot D behind the leader:
--     x - sin(ry) * D, z - cos(ry) * D (sin 0x800CE148, cos 0x800CDBE0), D = 9.0 (sda2 -0x65F4), then D += 9.0
--     (a second follower stands 18 behind);
--   * its height from the floor list under that spot (0x8010E138: every floor hit): the highest hit below the
--     leader's y + 10.0 (sda2 -0x6624); none below that -> the highest hit of all; no hit -> the leader's y;
--   * 0x8018C0A8 puts the follower there and 0x800E4170 gives it the leader's rotation. No wall test.
--   (Skipped while 0x800FF548 says so - the same test skips the follow set-up.) The trail is emptied (+0x44 / +0x48 = 0).
-- PORT: after FieldCutscene.afterLoad (and Partner44's wall check), the partner is put on that spot instead.
-- RECONSTRUCTED: the floor list is FieldCollision.floorAt (the highest walkable floor at or below a height) - the
-- port's collision has no every-hit list; "highest below y + 10, else the highest" is floorAt(y + 10) then floorAt(huge).
-- No game data here.

local M = {}
M.ON = true
M.D = 9.0      -- sda2 -0x65F4 (also the follow's minimum distance)
M.UP = 10.0    -- sda2 -0x6624
M.stats = { placed = 0, noFloor = 0 }
M.PRINT = false -- harness: one stdout line per placement

-- pure: the spot D behind a leader facing `facing` degrees (the port's facing: x += sin, z += cos going forward)
function M.spot(x, z, facing, d)
  local r = math.rad(facing or 0)
  return x - math.sin(r) * (d or M.D), z - math.cos(r) * (d or M.D)
end

-- pure: the game's floor choice from a list of hit heights (0x8012F7A0..0x8012F818)
function M.pickY(hits, y, up)
  if not hits or #hits == 0 then return y end
  if #hits == 1 then return hits[1] end
  local best, top = nil, -1000000
  for _, h in ipairs(hits) do
    if h > top then top = h end
    if h - y < (up or M.UP) and (not best or h > best) then best = h end
  end
  return best or top
end

-- the field: put the partner on the game's arrival spot
function M.place(f, pa, p)
  if not (f and pa and p) then return false end
  local x, z = M.spot(p.x, p.z, p.facing, M.D)
  local y = p.y
  local coll = f.coll
  if coll then
    local below = coll:floorAt(x, z, p.y, M.UP)
    local any = below or coll:floorAt(x, z, p.y, 1000000)
    if any then y = below or any else M.stats.noFloor = M.stats.noFloor + 1 end
  end
  pa.x, pa.y, pa.z = x, y, z
  pa.facing = p.facing
  M.stats.placed = M.stats.placed + 1
  if M.PRINT then print(("Place70: Rui at %.1f %.1f %.1f (Wes %.1f %.1f %.1f facing %.0f) room %s"):format(x, y, z, p.x, p.y, p.z, p.facing or 0, tostring(f.rec and f.rec.archive))) end
  return true
end

function M.install()
  local C = require("src.colosseum.field.FieldCutscene")
  if C._place70 then return end
  C._place70 = true
  local oAfter = C.afterLoad
  function C:afterLoad(...)
    local r = oAfter(self, ...)
    if M.ON then
      local f = self.f
      local pa, p = f and f.partner, f and f.player
      if pa and p and self:partnerShown() then M.place(f, pa, p) end
    end
    return r
  end
end

return M
