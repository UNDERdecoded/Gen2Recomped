-- Round 123: the charms' damage rules (collision.c CalculateDamage).
--
-- Found while checking the Spear Moblin's damage (round 122 saw 8 when Link walked into one and 2 in another run):
-- that difference is the cartridge's own -- the moblin's body (hit type $8A) and its MOBLIN_SPEAR (projectile
-- definition 3, damage type $8B) are two entities with two matrix rows, and the port reads both rows from the
-- imported gCollisionMtx (r123 out/mh1.txt: the body's entry deals 2, the spear's 8).  TMC has no armour and no
-- difficulty or progress scaling; the only modifier of contact damage is the charm in gSave.stats.charm, which the
-- port stored (SideQuests27: the bottle's pour, 3600 frames) but never applied.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/collision.c CalculateDamage, include/item.h; checked against the USA build):
--   * Link hurt (org == PLAYER): damage = the matrix's tgtDamage; Nayru's Charm (BOTTLE_CHARM_NAYRU) damage / 4,
--     Farore's Charm damage / 2 (C integer division); then at least 1; ModHealth(-damage).
--   * An entity hurt by a PLAYER_ITEM (the sword, arrows, bombs, the boomerang ...): damage = the matrix's
--     orgDamage; Farore's Charm 3 * damage / 2, Din's Charm damage * 2.  No minimum on this side.
--   * Anything that is not a PLAYER_ITEM (a thrown pot is an OBJECT) is not scaled.
-- PORT: Player:hurt is wrapped (every port caller of it is collision damage); Enemies:hit is wrapped so that its
--   matrix entry's orgDmg (plus the port's extraDamage) is scaled for the call; Enemies:hitByObject (the thrown pot)
--   is marked unscaled.  Listed in R27A.MODULES.
-- SIMPLIFIED: bosses' own hit paths (Boss*.lua) and per-enemy r26hit handlers are not scaled by Din's / Farore's
--   Charm; the charm's palette (GetPlayerPalette $17 .. $19) is Field's.
--   (Round 124: the r26hit handlers read E:settings inside Enemies:hit, so this override does scale them; the
--   bosses' own paths are scaled by Charm124.)
local M = {}

M.NAYRU, M.FARORE, M.DIN = 0x2F, 0x30, 0x31 -- include/item.h BOTTLE_CHARM_*

local function charmOf(f)
  local s = f and f.save and f.save.stats
  return s and s.charm or 0
end
M.charmOf = charmOf

-- CalculateDamage, org == PLAYER
function M.toLink(charm, dmg)
  local d = dmg
  if charm == M.NAYRU then d = math.floor(d / 4)
  elseif charm == M.FARORE then d = math.floor(d / 2) end
  if d <= 0 then d = 1 end
  return d
end

-- CalculateDamage, tgt->kind == PLAYER_ITEM
function M.byItem(charm, dmg)
  if charm == M.FARORE then return math.floor(3 * dmg / 2) end
  if charm == M.DIN then return dmg * 2 end
  return dmg
end

function M.install()
  local Player = require("src.zelda.tmc.Player")
  if not Player._charm123 then
    Player._charm123 = true
    local hurt0 = Player.hurt
    M.hurt0 = hurt0
    Player.hurt = function(self, damage, sx, sy, ...)
      local c = charmOf(self.field)
      if c ~= 0 and type(damage) == "number" then damage = M.toLink(c, damage) end
      return hurt0(self, damage, sx, sy, ...)
    end
  end
  local Enemies = require("src.zelda.tmc.Enemies")
  if not Enemies._charm123 then
    Enemies._charm123 = true
    local hit0, obj0 = Enemies.hit, Enemies.hitByObject
    M.hit0, M.hitByObject0 = hit0, obj0
    Enemies.hit = function(self, e, hurtType, fromX, fromY, extraDamage, ...)
      local c = charmOf(self.field)
      if (c ~= M.FARORE and c ~= M.DIN) or self._object123 then return hit0(self, e, hurtType, fromX, fromY, extraDamage, ...) end
      local raw, set0 = rawget(self, "settings"), self.settings
      local extra = extraDamage or 0
      self.settings = function(me, ht, hu)
        local s = set0(me, ht, hu)
        if not s then return s end
        local o = {}
        for k, v in pairs(s) do o[k] = v end
        o.orgDmg = M.byItem(c, (s.orgDmg or 0) + extra) - extra
        return o
      end
      local ok, r = pcall(hit0, self, e, hurtType, fromX, fromY, extraDamage, ...)
      self.settings = raw -- back to the instance's own field (nil: the class's method)
      if not ok then error(r, 0) end
      return r
    end
    if obj0 then
      Enemies.hitByObject = function(self, ...)
        self._object123 = true
        local ok, r = pcall(obj0, self, ...)
        self._object123 = nil
        if not ok then error(r, 0) end
        return r
      end
    end
  end
end

M.install()

return M
