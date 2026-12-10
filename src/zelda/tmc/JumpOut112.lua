-- Round 112: Link let go by a captor (jump_status $41) hops out and lands.  Found in play (r60_d_cave, the Lake
-- Woods Cave): after the Rupee Like let him go Link stayed 2 px up with `jumping` set for the rest of the room -- the
-- Mole Mitts (and every item that waits for the ground) did nothing, and the jump collision table stayed in use.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/enemy/rupeeLike.c sub_080296D8, ghini.c sub_0803F6EC, likeLike.c
-- LikeLike_ReleasePlayer, moldworm.c; src/player.c PlayerNormal / DoJump):
--   * The captor sets jump_status $41, zVelocity Q_16_16(1.5), z -2 (2 px up), Link's direction (the Rupee Like:
--     animationState << 2 at speed $140).
--   * PlayerNormal with jump_status set: DoJump; with bit $40 the direction and speed are kept (no air control,
--     sub_08008926 is skipped), UpdatePlayerMovement moves him.  DoJump 1 (sub_08073968): ANIM_HOP ($80C; no cap
--     $41C), SFX_PLY_JUMP, status 2.  DoJump 2 (sub_080739EC): GravityUpdate(kGravityRate) until he is down ->
--     sub_08073AD4: ANIM_LAND ($820; no cap $424), SFX_PLY_LAND, status 3 (bit $40 dropped: he stops) until the
--     animation is done -> SetPlayerActionNormal.
-- PORT: the release sites set p.z / p.zv / p.jumping (and the Rupee Like p.hop112 = its $140 velocity); nothing
-- moved Link afterwards in the normal state.  M.frame (ItemsR26.frame, wrapped on require) takes over such a Link:
-- an "ext" hop with the gravity above, then the landing.  Listed in R27A.MODULES.  No game data here (animation /
-- sound ids are enum values, as in ItemCape.lua).
-- SIMPLIFIED: the Ghini's and Enemy50's release keep Link's current speed in the cartridge; their sites give no
--   velocity, so Link hops straight up there.
local bit = require("bit")

local M = {}

M.GRAVITY = 0x2000 / 0x10000 -- kGravityRate
M.ANIM_HOP, M.ANIM_HOP_NOCAP = 0x80C, 0x41C
M.ANIM_LAND, M.ANIM_LAND_NOCAP = 0x820, 0x424
M.SFX_JUMP, M.SFX_LAND = 0x7C, 0x7D

local function finish(p)
  p.state, p.extUpdate = "normal", nil
  p.jumping, p.hop112, p.hopPhase112 = nil, nil, nil
  p.z, p.zv = 0, 0
  p.animId = -1
end

-- one frame of DoJump 2 / 3
function M.step(p)
  local h = p.hop112 or { 0, 0 }
  if p.hopPhase112 == 3 then
    if p.anim then p.anim:update(1) end
    local a = p.anim
    if not a or a.done or bit.band(a.flags or 0, 0x80) ~= 0 or p.minish then finish(p) end
    return
  end
  if h[1] ~= 0 or h[2] ~= 0 then p:moveBy(h[1], h[2]) end
  p.z = (p.z or 0) + (p.zv or 0)
  p.zv = (p.zv or 0) - M.GRAVITY
  if p.anim then p.anim:update(1) end
  if p.z <= 0 then
    p.z, p.zv, p.jumping = 0, 0, nil
    p.hopPhase112 = 3
    if p.minish then finish(p) return end
    p:setAnim(p.hasCap and M.ANIM_LAND or M.ANIM_LAND_NOCAP, true)
    if p.field and p.field.sound then p.field:sound(M.SFX_LAND) end
  end
end

-- a Link left in the normal state in the air by a release: start the hop (DoJump 1) and run its first frame
function M.frame(p, input)
  if p.state ~= "normal" or not p.jumping or p.jump or p.hop42 or p.ledge or p.fling then return nil end
  if (p.z or 0) <= 0 then return nil end
  p.hopPhase112 = 2
  p.state, p.extUpdate = "ext", function(pl) M.step(pl) end
  if not p.minish then p:setAnim(p.hasCap and M.ANIM_HOP or M.ANIM_HOP_NOCAP, true) end
  if p.field and p.field.sound then p.field:sound(M.SFX_JUMP) end
  M.step(p)
  return true
end

-- installed on require: ItemsR26.frame (Player:update's per-frame item states) asks M.frame first
do
  local I = require("src.zelda.tmc.ItemsR26")
  if not I.jumpOut112 then
    I.jumpOut112 = true
    local f0 = I.frame
    I.frame = function(p, input)
      if M.frame(p, input) then return true end
      return f0(p, input)
    end
  end
end

return M
