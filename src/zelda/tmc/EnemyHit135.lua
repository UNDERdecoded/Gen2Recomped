-- Round 135: the collision handlers of gCollisionMtx when a player item hits an enemy (Enemies:hit).
--
-- Round 134 found that Enemies:hit read every handler entry of the matrix (first byte $FF) as "no row" and fell
-- back to DEFAULT_SWORD (2 damage, 12 frames' knockback), except handler 10 (the masked Helmasaur) -- so a Pesto
-- took the Cane, a Stalfos took the plain sword and an electrified ChuChu / Spark took the sword without shocking
-- Link back.  This module runs the cartridge's handler for those entries.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc asm/src/intr.s arm_CalcCollision, src/collision.c):
--   * the entry gCollisionMtx[tgt->hitType * 34 + org->hurtType] (org = the player item, tgt = the enemy); first
--     byte $FF -> gCollisionHandlers[the entry's halfword at +2] with the entry itself as the settings, else
--     CollisionDefault.  RESULT_NO_COLLISION: nothing at all (no contactFlags, the item flies on);
--     RESULT_COLLISION: contactFlags = org->hurtType | $80 (the enemy's OnCollision), knockback directions.
--   * 0 CollisionDefault on the $FF entry itself (orgKnockbackSpeed $FF, every other field 0 in the USA matrix):
--     a contact without damage; 1 / 2 CollisionNoOp: no collision; 3 the ground item; 4 the Gust Jar's pull
--     (GustJar.lua); 5 sub_08017EB0: tgt->damage 0 -> no collision, else a contact without damage (the shield's
--     own recoil is the shield's); 6 sub_08017F3C: a contact; 7 sub_08017F40 / 15 sub_08018168: an item is
--     destroyed (org->health 0), no collision; 8 sub_0801802C (Moldworm134); 9 sub_08017DD4: the electric shock --
--     org->contactFlags 0, tgt->damage 4 (or its own with bit 7 cleared), Link's health -= CalculateDamage(Link,
--     tgt), tgt->iframes -12; full-size Link: sub_08079D84 (PLAYER_NORMAL / ROLL only: animation $29C, timer 60,
--     iframes $7C, PutAwayItems, SFX_193 -> sub_0807204C: COLLISION_OFF, the animation, back to PLAYER_NORMAL when
--     the timer and the animation are done) and the item's iframes 90; Minish Link: knocked back (iframes 12,
--     16 frames at 640, away from the enemy); 10 sub_080180E8 (Enemies:hit); 11 / 12 fire / ice (Link's touch:
--     R31); 13 sub_08017D6C: the attacker within +-5 of the enemy's facing -> contactFlags $CB, field_0x78.HI =
--     hurtType, row $AE4 ($52); else row $AC2 ($51); 16 sub_08018228: no collision for an item; 17 sub_08018250:
--     a contact without damage (an arrow flying north: tgt->iframes 16); 18 the shrink ray: the item is destroyed,
--     a contact; 19 sub_080182A8: tgt not confused -> a contact without damage, else row $92A ($45); 20 / 22: the
--     item is knocked back, a contact without damage; 21 sub_08017CBC: from the front a parry, else the enemy
--     knocked back 12 frames at 768 (iframes 16); no damage either way.
--   "iframes -1" (a negative value in the cartridge: the frames without the hurt flash) is one frame here.
-- PORT: one anchored line in Enemies:hit (after the per-enemy r26hit handlers and hitAllowed, so those keep their
--   rules); M.passes for the items that fly on through a no-collision entry (arrows, boomerang, the Cane's bolt,
--   the Gust Jar's shots); the shock's Link frame through ItemsR26.MODULES (first, before the sword skills).
-- SIMPLIFIED: confusedTime is not modelled by the port (handler 19 reads Grab99's e.confused); the item's own
--   iframes after a shock (90) are not kept (the shock puts the sword away); handler 21's parry sparks and handler
--   20 / 22's item recoil are not drawn; entries past hurtType $21 (Minecart's $97) keep the old path.
-- Code constants only (handler numbers, rows $45 / $51 / $52, the shock's 4 / 60 / $7C / $29C / SFX_193).
local bit = require("bit")
local band = bit.band

local M = {}

M.NOOP = { [1] = true, [2] = true, [16] = true }
M.DESTROY = { [7] = true, [15] = true }
M.CONTACT = { [0] = true, [5] = true, [6] = true, [17] = true, [18] = true, [20] = true, [21] = true, [22] = true }
M.SHOCK = 9
M.ROW13_BACK, M.ROW13_FRONT, M.ROW19 = 0x51, 0x52, 0x45
M.SHOCK_DMG, M.SHOCK_TIMER, M.SHOCK_IFR, M.SHOCK_ANIM, M.SFX_193 = 4, 60, 0x7C, 0x29C, 0x193
M.MINISH_KB_DUR, M.MINISH_KB_SPD, M.MINISH_IFR = 16, 640, 12
local SFX_HIT = 0xFE

M.stats = {} -- diagnostics: "id/form/hitType/hurtType/handler" -> count (harness probes read it)
M.OFF = false -- tests / harness before-after runs: true = the old path

local function handlerOf(E, e, hurtType)
  if M.OFF or not E.mtx or E.mtx == "" or hurtType == nil or hurtType > 0x21 or hurtType < 0 then return nil end
  return require("src.zelda.tmc.Hitboxes").handler(E.mtx, e.hitType or 0, hurtType)
end
M.handlerOf = handlerOf

local function dirTo(ax, ay, bx, by)
  local a = math.atan2(bx - ax, -(by - ay))
  return math.floor(a / (2 * math.pi) * 32 + 0.5) % 32
end

local function note(e, hurtType, h)
  local k = string.format("%02X/%d/%02X/%02X/h%d", e.id or 0, e.form or 0, e.hitType or 0, hurtType, h)
  M.stats[k] = (M.stats[k] or 0) + 1
end

-- true when the item passes through this enemy with no collision at all (the caller's item flies on)
function M.passes(f, e, hurtType)
  local E = f and f.enemies and f:enemies()
  if not E then return false end
  local h = handlerOf(E, e, hurtType)
  if h == nil then return false end
  if M.NOOP[h] or M.DESTROY[h] then return true end
  if h == 5 and (e.damage == 0) then return true end
  return false
end

-- a contact without damage (RESULT_COLLISION, nothing from the row): the enemy's OnCollision sees it
local function contact(E, e, hurtType, ifr)
  e.iframes = math.max(e.iframes or 0, ifr or 1)
  if e.onCollision then e.onCollision(E, e, 0x80 + hurtType) end
  return false
end

-- CollisionDefault with a given row, the tail of Enemies:hit (damage, iframes, knockback, OnCollision, death)
local function row(E, e, s, hurtType, fromX, fromY, extraDamage, cf)
  require("src.zelda.tmc.Confuse136").apply(E, e, s) -- round 136: CollisionDefault's tgtConfusedTime
  local dmg = (s.orgDmg or 0) + (extraDamage or 0)
  if dmg <= 0 and (s.tgtKbDur or 0) <= 0 then
    if s.tgtIfr and s.tgtIfr ~= 0 then e.iframes = math.abs(s.tgtIfr) else e.iframes = math.max(e.iframes or 0, 1) end
    if e.onCollision then e.onCollision(E, e, cf or (0x80 + hurtType)) end
    return false
  end
  e.health = e.health - dmg
  e.iframes = (s.tgtIfr and s.tgtIfr > 0) and s.tgtIfr or (s.tgtIfr and s.tgtIfr < 0 and -s.tgtIfr) or 12
  E:knock(e, fromX or e.x, fromY or e.y, s.tgtKbSpd or 24, s.tgtKbDur or 0)
  if e.onCollision and e.health > 0 then e.onCollision(E, e, cf or (0x80 + hurtType)) end
  E.field:sound(SFX_HIT)
  if e.health <= 0 then E:kill(e) end
  return true
end
M.row = row

local SHOCKABLE = { normal = true, sword = true, shield = true, gust = true, roll = true, hurt = true }

-- sub_08017DD4 with a player item as org
local function shock(E, e, hurtType)
  local f = E.field
  local p = f.player
  local dmgSrc = e.damage135 and band(e.damage135, 0x80) ~= 0 and band(e.damage135, 0x7F) or M.SHOCK_DMG
  local C = require("src.zelda.tmc.Charm123")
  local dmg = C.toLink(C.charmOf(f), dmgSrc)
  if p and p.state ~= "dead" then f:modStat("health", -dmg) end
  e.iframes = 12
  if not p or p.state == "dead" then return false end
  if p.minish then
    local ks = M.MINISH_KB_SPD / 256
    local dx, dy = p.x - e.x, p.y - e.y
    local d = math.max(0.01, math.sqrt(dx * dx + dy * dy))
    p.kbx, p.kby = dx / d * ks, dy / d * ks
    p.invuln = M.MINISH_IFR
    if SHOCKABLE[p.state] then p.state = "hurt"; p.timer = M.MINISH_KB_DUR end
    return false
  end
  require("src.zelda.tmc.Shock136").prepare(p) -- round 136: the boots' dash is PLAYER_NORMAL (PutAwayItems ends it)
  local inSkill = p.ss ~= nil
  if SHOCKABLE[p.state] or inSkill then
    require("src.zelda.tmc.SwordSkills").finish(p)
    if p.carried then f:objects():dropCarried(p) end
    p.state = "normal"
    p.extUpdate = nil
    p.shock135 = { timer = M.SHOCK_TIMER, n = 0 }
    p.invuln = M.SHOCK_IFR
    p:setAnim(M.SHOCK_ANIM, true)
    f:sound(M.SFX_193)
  else
    require("src.zelda.tmc.Shock136").notShocked(p, hurtType) -- round 136: the sword's 90 iframes move over to Link
  end
  return false
end

M.shock = shock -- round 136: Shock136.touch (Link's own contact is handler 9 too)

-- Enemies:hit (after r26hit / hitAllowed): nil = not a handler entry this module runs (the old path goes on)
function M.hit(E, e, hurtType, fromX, fromY, extraDamage)
  local h = handlerOf(E, e, hurtType)
  if h == nil or h == 3 or h == 4 or h == 8 or h == 10 or h == 11 or h == 12 then return nil end
  note(e, hurtType, h)
  if M.NOOP[h] or M.DESTROY[h] then return false end
  if h == 5 and e.damage == 0 then return false end
  if h == M.SHOCK then return shock(E, e, hurtType) end
  if h == 13 then
    local a = dirTo(e.x, e.y, fromX or e.x, fromY or e.y) -- DirectionTurnAround(direction): the enemy -> the attacker
    local face = ((e.animationState or 0) % 4) * 8
    if band(face - band(a - 5, 0x1F) , 0x1F) >= 0xB then
      local s = E:settings(M.ROW13_BACK, hurtType)
      if s then return row(E, e, s, hurtType, fromX, fromY, extraDamage) end
      return contact(E, e, hurtType)
    end
    e.field78hi = hurtType
    local s = E:settings(M.ROW13_FRONT, hurtType)
    if s then return row(E, e, s, hurtType, fromX, fromY, extraDamage, 0xCB) end
    return contact(E, e, hurtType)
  end
  if h == 19 then
    if (e.confused or 0) > 0 then
      local s = E:settings(M.ROW19, hurtType)
      if s then return row(E, e, s, hurtType, fromX, fromY, extraDamage) end
    end
    return contact(E, e, hurtType)
  end
  if h == 17 then
    -- an arrow flying north (direction 0): tgt->iframes 16, else -1
    local north = fromY and fromX and math.abs((fromX or 0) - e.x) < math.abs((fromY or 0) - e.y) and (fromY or 0) > e.y
    return contact(E, e, hurtType, north and 16 or 1)
  end
  if h == 21 then
    local a = dirTo(e.x, e.y, fromX or e.x, fromY or e.y)
    local v = band(band(a + 0x10, 0x1F) - 0xC, 0x1F) -- DirectionNormalize(DirectionTurnAround(direction) - $C)
    if band((e.dir or 0) - v, 0x1F) < 0x19 then return contact(E, e, hurtType, 12) end
    E:knock(e, fromX or e.x, fromY or e.y, 768 / 16, 12)
    require("src.zelda.tmc.Confuse136").set(E, e, require("src.zelda.tmc.Confuse136").PARRY_TIME) -- round 136: confusedTime = -16
    return contact(E, e, hurtType, 16)
  end
  if M.CONTACT[h] then return contact(E, e, hurtType) end
  return nil
end

-- the shock's Link frame (ItemsR26.frame; sub_0807204C): true = Link's whole frame
function M.frame(p, input)
  local s = p.shock135
  if not s then return nil end
  if p.state == "dead" or p.state == "itemget" then p.shock135 = nil return nil end
  p.anim:update(1)
  s.n = s.n + 1
  if s.timer > 0 then s.timer = s.timer - 1 return true end
  if not p.anim.done and s.n < 600 then return true end -- (600: a cap for an animation that never ends; never reached with the ROM's)
  p.shock135 = nil
  p.state = "normal"
  p.animId = -1
  return true
end

return M
