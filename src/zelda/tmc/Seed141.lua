-- Round 141: the Business Scrub's Deku seed (DEKU_SEED_PROJECTILE, src/projectile/dekuSeedProjectile.c) against
-- Link's shield, Link and its own scrub, as the cartridge's collision pass does it (intr.s arm_CollideAll /
-- arm_CalcCollision, collision.c CollisionDefault / IsColliding, src/playerItem/playerItemShield.c).
--
-- User report: "the nuts aren't being shot back when using a shield".  The port caught the seed only inside a
-- fixed box round Link's centre (|dx| < 6, |dy + 4| < 8) and then asked Player:blocksFrom's cone; on the cartridge
-- the shield is its own entity (PLAYER_ITEM_SHIELD) with a hitbox in front of Link per facing.
--
-- CARTRIDGE BEHAVIOUR (ported here):
--   * The shield's box (gUnk_08127240[animationState >> 1], read from the ROM: Seed141.SHIELD_HB) at Link's position
--     (sub_08079BD8) is tested before Link's own body: sub_080176E4 puts the shield at the head of the collision
--     list.  Boxes meet when |(xA + offA) - (xB + offB)| <= wA + wB on both axes, and |zA - zB| <= 5 + 5.
--   * The shield's collision direction (BBOX_SOLID on the shield: Link's x / y against the seed's box centre)
--     is arm_CalcCollisionDirection; CollisionDefault ignores the shield when Link's animationState is the
--     opposite of that direction (DirectionRoundUp, the back of the shield).
--   * The seed's OnCollision runs on its next update (contactFlags): $82 / $83 (the shield's hurtType | $80) ->
--     sub_080A8680 (action 2, collision off, timer 3, subtimer 1, SFX_ITEM_SHIELD_BOUNCE) and its direction is
--     DirectionRoundUp(knockbackDirection) -- the cardinal from Link to the seed, not simply "back"; CONTACT_NOW
--     ($80, Link's body) -> deleted (SFX_86 when hitType $68); anything else (Minish Link: $81) -> it bursts.
--   * Link's body (gPlayerHitbox) meets it only when neither has iframes; the matrix row (hitType, Link's
--     hurtType) decides: CollisionNoOp passes through, tgtDamage 0 knocks Link back without damage.
--   * DekuSeedProjectile_Init: hitType $68 until TABIDACHI (the prologue's nut does not hurt), else the
--     definition's.
--   * Action1 with subtimer != 0 (reflected): IsColliding(seed, parent) while the parent exists -- no ENT_COLLIDE
--     test, so a scrub that has gone back under the ground is hit too -- with both hitboxes and z: the seed
--     ends (CONTACT_NOW), the scrub gets contactFlags $C2 (its OnCollision: hitType 1 and $42) and 12 frames of
--     GenericKnockback (speed 0) before its next action.
--   * A wall burst (sub_080A86A0): action 3, collision off, SFX_18E.
-- SIMPLIFIED: action 4 (the drop) stays the port's one-bounce fall without collision; the shield's own
-- knockback on Link (orgKnockbackDuration through PlayerItemShield_Action1) is not modelled; the scrub's hurt
-- palette during its 16 iframes is not drawn; both shields use hurtType 2 for the matrix row (both reflect).
-- M.OFF = round 140's behaviour (before / after runs).
local bit = require("bit")
local band, bxor, rshift = bit.band, bit.bxor, bit.rshift

local M = {}
M.OFF = false

local SFX_86, SFX_BOUNCE, SFX_18E = 0x86, 0x118, 0x18E
local SHIELD_HURT = 2
local DEPTH = 5 -- IsColliding / arm_CalcCollision: the z depth of a box without the 3D flag
local SEED_HB = { x = 0, y = 0, w = 2, h = 2 }
local VEC = { [0x00] = { 0, -1 }, [0x08] = { 1, 0 }, [0x10] = { 0, 1 }, [0x18] = { -1, 0 } }

local shieldTable
function M.shieldBox(state)
  shieldTable = shieldTable or require("src.zelda.tmc.RomTables").t("Seed141.SHIELD_HB")
  return shieldTable[rshift(state or 0, 1) % 4]
end

-- IsColliding's box test (inclusive): positions are whole pixels (x.HALF.HI)
function M.boxes(ax, ay, ab, bx, by, bb)
  local sw, sh = ab.w + bb.w, ab.h + bb.h
  return math.abs((math.floor(ax) + (ab.x or 0)) - (math.floor(bx) + (bb.x or 0))) <= sw
     and math.abs((math.floor(ay) + (ab.y or 0)) - (math.floor(by) + (bb.y or 0))) <= sh
end

function M.depth(za, zb) return math.abs((za or 0) - (zb or 0)) <= DEPTH + DEPTH end

-- arm_CalcCollisionDirection + DirectionRoundUp: the cardinal ($00 up, $08 right, $10 down, $18 left) of the
-- vector (dx, dy) in screen axes.  The 32-step direction is the major axis unless 8 * min >= 7 * max (its
-- fourth step: the diagonal), and DirectionRoundUp turns a diagonal clockwise.
function M.cardinal(dx, dy)
  local ax, ay = math.abs(dx), math.abs(dy)
  local mn, mx = math.min(ax, ay), math.max(ax, ay)
  local right, up = dx >= 0, dy <= 0
  if 8 * mn >= 7 * mx then
    if right and up then return 0x08 elseif right then return 0x10 elseif not up then return 0x18 else return 0x00 end
  end
  if ax >= ay then return right and 0x08 or 0x18 end
  return up and 0x00 or 0x10
end

local function layersMeet(a, b)
  if not a or not b or a == 0 or b == 0 then return true end
  return band(a, b) ~= 0
end

-- the CollideAll pass for one seed against Link's shield, then Link: sets s.cf141 / s.kbdir141 (the seed's
-- contactFlags / knockbackDirection for its next update); returns "shield", "body" or nil
function M.touchLink(f, s)
  local p = f.player
  if not p or p.state == "dead" or p.hidden then return nil end
  if not layersMeet(s.layer, p.layer) or not M.depth(s.z, p.z) then return nil end
  local sb = s.hb141 or SEED_HB
  local E = f:enemies()
  local HBm = require("src.zelda.tmc.Hitboxes")
  -- PLAYER_ITEM_SHIELD first
  if p.state == "shield" and not p.minish then
    local hb = M.shieldBox(p.animationState)
    if hb and M.boxes(p.x, p.y, hb, s.x, s.y, sb) then
      local d = M.cardinal(math.floor(s.x) + (sb.x or 0) - math.floor(p.x), math.floor(s.y) + (sb.y or 0) - math.floor(p.y))
      local handler = E and E.mtx and HBm.handler(E.mtx, s.hitType or 0, SHIELD_HURT)
      if p.animationState ~= bxor(rshift(d, 2), 4) and handler ~= 1 and handler ~= 2 then
        s.cf141, s.kbdir141 = 0x80 + SHIELD_HURT, d
        return "shield"
      end
    end
  end
  -- Link's body (gPlayerHitbox); a pair with iframes on either side is skipped
  if (p.invuln or 0) > 0 or (s.iframes or 0) ~= 0 then return nil end
  local pb = HBm.player(f, p) or { x = 0, y = -3, w = 6, h = 6 }
  if not M.boxes(p.x, p.y, pb, s.x, s.y, sb) then return nil end
  local hurt = HBm.hurtType(p)
  local handler = E and E.mtx and HBm.handler(E.mtx, s.hitType or 0, hurt)
  if handler == 1 or handler == 2 then return nil end -- CollisionNoOp: it passes through
  local st = E and E:settings(s.hitType or 0, hurt)
  s.cf141 = 0x80 + hurt
  s.kbdir141 = M.cardinal(math.floor(s.x) - math.floor(p.x), math.floor(s.y) - math.floor(p.y))
  if st and (st.tgtDmg or 0) > 0 then
    p:hurt(st.tgtDmg, s.x, s.y)
  elseif st and (st.orgKbDur or 0) > 0 then
    -- tgtDamage 0: CollisionDefault knocks Link back without damage (the prologue's $68 nut)
    if p.state == "normal" or p.state == "shield" or p.state == "sword" then
      local O = require("src.zelda.tmc.Octo70")
      local ks = ((st.orgKbSpd or 24) * 16) / 256
      local v = VEC[bxor(s.kbdir141, 0x10)]
      p.state, p.timer = "hurt", st.orgKbDur
      p.kbx, p.kby = v[1] * ks, v[2] * ks
      p.invuln = math.max(p.invuln or 0, math.abs(O.s8(st.orgIfr or 0)))
    end
  elseif not st then
    p:hurt(2, s.x, s.y)
  end
  return "body"
end

-- IsColliding(seed, parent): both hitboxes, the z depth; no ENT_COLLIDE test
function M.hitsParent(s, e)
  if not e or e.deleted then return false end
  if not layersMeet(s.layer, e.layer) or not M.depth(s.z, e.z) then return false end
  return M.boxes(s.x, s.y, s.hb141 or SEED_HB, e.x, e.y, e.hitbox or { x = 0, y = 0, w = 6, h = 6 })
end

local function burst(f, s) -- sub_080A86A0
  s.action, s.collide, s.speed = 3, false, 0
  s.anim:set(f.assets:sprite(s.sprite), 0x19, true)
  s.objAnim, s.animIndex = 0x19, 0x19
  f:sound(SFX_18E)
end

local function setDir(s, d)
  local v = VEC[d]
  s.dir141, s.vx, s.vy = d, v[1], v[2]
end

-- DekuSeedProjectile_Init's part the port's BusinessScrub.seed leaves out
function M.init(f, s)
  local def = f.assets.manifest.projectileDefs and f.assets.manifest.projectileDefs[4]
  if def and def.multi then def = def.forms[0] end
  local Field = require("src.zelda.tmc.Field")
  if not f:flag("global", Field.FLAG_TABIDACHI) then s.hitType = 0x68 end
  s.hb141 = def and def.hitbox or SEED_HB
  s.subtimer, s.collide, s.seed141 = 0, true, true
  s.layer = s.parent and s.parent.layer or s.layer
end

-- the seed's update (OnCollision on the frame after a contact, else its action)
function M.update(f, s)
  if s.cf141 then
    local cf = s.cf141
    s.cf141 = nil
    if cf == 0x80 then
      if s.hitType == 0x68 then f:sound(SFX_86) end
      s.deleted = true
      return
    end
    setDir(s, band((s.kbdir141 or 0) + 4, 0x18)) -- DirectionRoundUp(knockbackDirection)
    if band(cf + 0x7E, 0xFF) < 2 then
      s.action, s.collide, s.timer, s.subtimer, s.reflected = 2, false, 3, 1, true
      f:sound(SFX_BOUNCE)
    else
      burst(f, s)
    end
    return
  end
  s.anim:update(1)
  if s.action == 3 then
    if s.anim.done then s.deleted = true end
    return
  end
  if s.action == 4 then
    s.zv = (s.zv or 0) - 0.25
    s.z = s.z + s.zv
    if s.z <= 0 then s.deleted = true end
    return
  end
  s.x, s.y = s.x + s.vx * s.speed, s.y + s.vy * s.speed
  if require("src.zelda.tmc.Proj147").solid3(f.room, s.x, s.y, s.layer or 1) then burst(f, s) return end -- round 147: ProcessMovement3 = collisionType 3
  if s.action == 2 then
    s.timer = s.timer - 1
    if s.timer <= 0 then s.action, s.timer, s.collide = 1, 256, true end -- action 1's u8 timer wraps from 0
    return
  end
  s.timer = s.timer - 1
  if s.timer <= 0 then s.action, s.zv = 4, 0 return end
  if (s.subtimer or 0) ~= 0 and M.hitsParent(s, s.parent) then
    local e = s.parent
    s.cf141 = 0x80
    s.iframes = 16
    if (e.hitType or 1) == 1 then
      e.kb141 = 12 -- parent->knockbackDuration (GenericKnockback, speed 0) after its OnCollision
      e.iframes = 16
      require("src.zelda.tmc.BusinessScrub").onCollision(f, e)
    end
    return
  end
  if s.collide then M.touchLink(f, s) end
end

-- GenericKnockback after the scrub's OnCollision: its action waits
local function holdUpdate(upd)
  return function(self, e, ...)
    if not M.OFF and (e.kb141 or 0) > 0 then
      e.kb141 = e.kb141 - 1
      if (e.iframes or 0) > 0 then e.iframes = e.iframes - 1 end
      return
    end
    return upd(self, e, ...)
  end
end

function M.install()
  local BS = require("src.zelda.tmc.BusinessScrub")
  if BS.seed141 then return end
  BS.seed141 = true
  local seed0, upd0 = BS.seed, BS.updateSeed
  BS.seed = function(self, e)
    local n0 = #self.field.entities
    local r = seed0(self, e)
    local s = self.field.entities[#self.field.entities]
    if not M.OFF and #self.field.entities > n0 and s and s.parent == e and s.id == 4 then M.init(self.field, s) end
    return r
  end
  BS.updateSeed = function(f, s)
    if M.OFF or not s.seed141 then return upd0(f, s) end
    return M.update(f, s)
  end
  BS.update = holdUpdate(BS.update)
  local ok, S104 = pcall(require, "src.zelda.tmc.Scrub104")
  if ok and S104 and S104.Impl and not S104.Impl.seed141 then
    S104.Impl.seed141 = true
    S104.Impl.update = holdUpdate(S104.Impl.update)
  end
end

M.install()
return M
