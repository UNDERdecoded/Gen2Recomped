-- Round 136: the electric shock (collision handler 9, sub_08017DD4) when Link is not in a plain swing.
--
-- Round 135 (EnemyHit135) shocked Link only in the port states normal / sword / shield / gust / roll / hurt and a
-- sword skill, and left the attacking item's own 90 iframes out ("the shock puts the sword away").  Checked
-- against the cartridge this round:
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * src/collision.c sub_08017DD4: Link's health -= CalculateDamage; full-size Link: sub_08079D84() and
--     org->iframes = 90 (org = the attacking player item); Minish Link: knocked back.
--   * src/playerUtils.c sub_08079D84: only when gPlayerEntity.action is PLAYER_NORMAL or PLAYER_ROLL -- the shock
--     pose (queued PLAYER_0807204C), iframes $7C, PutAwayItems (ResetActiveItems: gPlayerState.item = NULL,
--     attack_status / sword_state / **dash_state** = 0 ...), SFX_193.  The Pegasus Boots' dash is PLAYER_NORMAL
--     with dash_state (itemPegasusBoots.c), so a dash's blade into a Spark shocks Link and ends the dash.
--   * asm/src/intr.s ram_CollideAll: after a RESULT_COLLISION both entities get CONTACT_NOW (the handler's
--     org->contactFlags = 0 is written over).  src/playerItem/playerItemSword.c sub_080A78B8: the sword with
--     CONTACT_NOW, Link's iframes 0 (or $81) -> Link.iframes = the sword's iframes (90), the sword's back to 0;
--     then (no PL_SWORD_THRUST) sword_state = 0, attack_status = 0, item = NULL: the swing ends.  So: shocked
--     (NORMAL / ROLL) -> Link's iframes are already $7C, nothing moves over and the sword is gone with the put-away
--     items; not shocked (any other action) -> **Link gets the sword's 90 iframes** and the swing ends -- no
--     second shock for 90 frames.
--   * Link's own contact: the Spark's hitType $48 against Link's hurtType 0 / 1 (and the electrified ChuChu $7E,
--     the Lakitu $A5 / $A6 against 0) is handler 9 as well, with org = Link: the same damage and shock, then
--     org->iframes = 90 lands on Link himself (after sub_08079D84's $7C) -- **90 iframes after a touch shock**.
--     The port's touch test read the handler entry as "no row" and used DEFAULT_TOUCH (2 damage, 30 iframes, 8
--     frames' knockback, no shock).
-- PORT: EnemyHit135's shock asks M.prepare first (the dash ends, so the port's "normal" state is shocked like
--   PLAYER_NORMAL) and M.notShocked in its other branch (two anchored lines); Enemies:update's touch test hands
--   handler 9 to M.touch (one anchored line; EnemyHit135 exports its shock).
-- SIMPLIFIED: a Roc's Cape jump (PLAYER_NORMAL with jump_status on the cartridge) is still not shocked in the air
--   here -- the port's shock pose has no fall; it takes the 90-iframe branch instead.
-- Code constants only (90 iframes, the sword hurt types 4 .. $D).
local M = {}

M.SWORD_IFR = 90
M.OFF = false -- tests / harness before-after runs: true = round 135's behaviour
M.stats = { dashEnded = 0, iframes = 0 }

local function isSword(hurtType) return hurtType and hurtType >= 4 and hurtType <= 0x0D end
M.isSword = isSword

-- before the shockable test: the boots' dash is PLAYER_NORMAL (dash_state) -- PutAwayItems ends it
function M.prepare(p)
  if M.OFF or not p then return end
  if p.dash and p.state == "ext" then
    p.dash = nil
    p.state = "normal"
    p.extUpdate = nil
    p.animId = -1
    M.stats.dashEnded = M.stats.dashEnded + 1
  end
end

-- Link not shocked (not PLAYER_NORMAL / ROLL): the sword's 90 iframes move over to him when he has none
function M.notShocked(p, hurtType)
  if M.OFF or not p or p.minish or not isSword(hurtType) then return end
  if (p.invuln or 0) == 0 then
    p.invuln = M.SWORD_IFR
    M.stats.iframes = M.stats.iframes + 1
  end
  if p.ss then require("src.zelda.tmc.SwordSkills").finish(p) end
end

-- Link's own contact with a handler-9 enemy (the Spark, an electrified ChuChu, a Lakitu): sub_08017DD4 with org =
-- Link -- the damage and sub_08079D84 as for the sword (EnemyHit135.shock), then org->iframes = 90 on Link himself
-- (it writes over sub_08079D84's $7C); Minish Link only the knockback (iframes 12).  true = handled (no row damage).
function M.touch(E, e, hurtType)
  if M.OFF then return false end
  local f = E.field
  local p = f.player
  require("src.zelda.tmc.EnemyHit135").shock(E, e, hurtType)
  if p and not p.minish and p.state ~= "dead" then p.invuln = M.SWORD_IFR end
  if e.onCollision then e.onCollision(E, e, 0x80 + (hurtType or 0)) end
  M.stats.touches = (M.stats.touches or 0) + 1
  return true
end

return M
