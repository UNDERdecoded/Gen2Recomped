-- Round 134: the Moldworm's mouth against a player item -- collision.c sub_0801802C's PLAYER_ITEM branch.
--
-- PORT GAP (found in round 134 reading the matrix rows of the Moldworm's three hit types): the open mouth (hitType $87)
-- answers hurtType $1B -- PlayerItemGustBig without a child, the Gust Jar's puff of air -- with collision handler 8,
-- like Link himself.  Round 133 ported only Link's side of handler 8; the Gust Jar's shots go through Enemies:hit,
-- whose settings() read the handler entry as "no row" and fell back to DEFAULT_SWORD: a puff into the open mouth took
-- 2 health off the head, and the head never swallowed anything but Link (moldworm.c's type2 1 path had no source).
--
-- CARTRIDGE BEHAVIOUR (collision.c sub_0801802C, org = the item, tgt = the head):
--   PLAYER_ITEM: DirectionNormalize(DirectionTurnAround(org->direction) - Direction8FromAnimationState(tgt->animationState)
--     + 5) <= $A (the item flies into the mouth's face) -> org->health = 0 (PlayerItemGustBig deletes itself: no end
--     animation), sub_080180BC (org iframes -30, tgt iframes -1 when 0, tgt->subAction = -1) -> Moldworm_OnCollision:
--     action 7, timer 1, hitType $85, iframes -8, unk_7f = unk_7b = 0; contactFlags $80 | $1B is neither $80 nor $9E
--     -> type2 1, unk_80 8: the bulge runs down the body 8 frames a part (sub_0802351C starts it at once for type2 1),
--     no Link is held or let out; the tail's end sets unk_7f and the head goes back to action 4.
--   Otherwise (from the side or behind): CollisionDefault with gCollisionMtx[$11AA + org->hurtType] -- $11AA = $85 * 34,
--     the shut mouth's row ($85 / $1B: no damage).
--
-- Hook: GustJar.tick asks shotHit(f, enemy, shot) before Enemies:hit; true = handled here (shot.done when swallowed).
-- Code constants only (hit types, handler number, the window, unk_80 / iframes from the decomp).
local bit = require("bit")
local band = bit.band

local M = {}

M.ID = 0x0F
M.HANDLER = 8
M.HIT_SHUT = 0x85
M.ITEM_UNK80 = 8 -- Moldworm_OnCollision: type2 1
M.ITEM_IFRAMES = 8 -- iframes -8 (the port counts iframes up from 0 as positive numbers)

-- the item's 32-step direction from the shot's unit vector (GustJar: ux, uy of the facing)
function M.shotDir(sh)
  if (sh.uy or 0) < 0 then return 0x00 end
  if (sh.ux or 0) > 0 then return 0x08 end
  if (sh.uy or 0) > 0 then return 0x10 end
  return 0x18
end

-- sub_0801802C's window for a PLAYER_ITEM
function M.inWindow(dir, animationState)
  return band(band(dir + 0x10, 0x1F) - (animationState or 0) * 4 + 5, 0x1F) <= 0xA
end

-- true when the shot was handled here
function M.shotHit(f, o, sh)
  if not o or o.id ~= M.ID or (o.form or 0) ~= 0 or o.dying then return false end
  local E = f:enemies()
  if not E.mtx or E.mtx == "" then return false end
  local HB = require("src.zelda.tmc.Hitboxes")
  if HB.handler(E.mtx, o.hitType or 0, sh.hurt or 0) ~= M.HANDLER then return false end
  if M.inWindow(M.shotDir(sh), o.animationState) then
    sh.done = true -- org->health = 0
    if (o.iframes or 0) <= 0 then o.iframes = 1 end -- sub_080180BC
    -- Moldworm_OnCollision (subAction $FF)
    o.action, o.timer, o.hitType = 7, 1, M.HIT_SHUT
    o.iframes = M.ITEM_IFRAMES
    o.mw7f, o.mw7b = 0, 0
    o.mwType2, o.mw80 = 1, M.ITEM_UNK80
    o.mwSwallowedItem = (o.mwSwallowedItem or 0) + 1
    return true
  end
  -- CollisionDefault with the $85 row
  local ht = o.hitType
  o.hitType = M.HIT_SHUT
  E:hit(o, sh.hurt, sh.x - (sh.ux or 0) * 8, sh.y - (sh.uy or 0) * 8)
  if not o.dying then o.hitType = ht end
  return true
end

return M
