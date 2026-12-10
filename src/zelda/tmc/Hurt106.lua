-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 106: Vaati's Wrath's parts take the sword's own hurtType (port gap).
--
-- Found checking round 105's "255 -> 254" hit on the downed body against the collision matrix: VaatiWrath's
-- ActionB sets hitType $38 / health 8 when he lands and hitType $39 / health $FF 240 frames later; gCollisionMtx row
-- $38 gives orgDamage 1 for hurtType 4 (the Smith's Sword), 4 for hurtType 6 (the Four Sword, ItemInit's
-- gPlayerItemDefinition_0[5]), 8 for $A (a Four Sword spin), and row $39 gives 0 to every sword column.  The 255 -> 254
-- hit is cartridge behaviour (a hit after VaatiWrath() put health back to $FF while hitType is still $38), but the
-- port's V:swordOn always used column 4: with the Four Sword the cartridge needs two hits per round, the port eight.
-- CollisionDefault (collision.c): the attacker's column is its own hurtType (contactFlags = hurtType | $80); the
-- callers (Items' swing, SwordSkills' spin / thrust, FourSword's clones) already put it in f.swordHurt31.
local M = {}
M.HURT_SWORD = 4

do
  local V = require("src.zelda.tmc.BossVaati3").V
  if V and not V._hurt106 then
    V._hurt106 = true
    V.swordOn = function(self, pt, box)
      if not pt.collide or pt.deleted or (pt.iframes or 0) > 0 then return false end
      local b = { x = box.x, y = box.y, z = -(self.field.player.z or 0), hitbox = { x = 0, y = 0, w = box.w, h = box.h }, depth = 5 }
      if not V.overlap(pt, b) then return false end
      local hurt = self.field.swordHurt31 or M.HURT_SWORD
      local s = self.en:settings(pt.hitType or 0, hurt)
      pt.contact = 0x80 + hurt
      pt.contactBox = box
      if pt.onSword then return pt.onSword(pt, box, s) end
      local dmg = s and s.orgDmg or 0
      if dmg > 0 then
        pt.health = math.max(0, (pt.health or 0) - dmg)
        pt.iframes = (s.tgtIfr and s.tgtIfr > 0) and s.tgtIfr or 12
        self:sfx(0xFE) -- SFX_HIT (V3 SFX.HIT)
      else
        self:sfx(0x118) -- SFX_ITEM_SHIELD_BOUNCE (no damage)
        pt.iframes = 8
      end
      return true
    end
  end
end

return M
