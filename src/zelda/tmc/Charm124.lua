-- Round 124: Din's / Farore's Charm on the bosses' own sword / arrow / bomb paths (collision.c CalculateDamage).
--
-- Round 123 (Charm123) scaled the damage a player item deals through Enemies:hit -- which also covers the per-enemy
-- e.r26hit handlers (EnemyDHC's Darknut shield / slash / wisp / mimic: they read E:settings inside Enemies:hit, under
-- Charm123's override).  The bosses' parts do not go through Enemies:hit: Enemies:swordHits and SwordSkills.hitBox
-- hand a boss to its own swordHit (BossChuchu, BossGleerok2, BossGyorg, BossMadderpillar, BossVaati3 / Hurt106's
-- swordOn, Mazaal's Impl), and arrows / bombs reach Mazaal's parts through BossMazaal.hit; each of these reads the
-- matrix entry's orgDmg itself.  On the cartridge every one of them is CollisionDefault -> CalculateDamage with the
-- sword / arrow / bomb as the PLAYER_ITEM, so the charm applies there too (Farore 3 * d / 2, Din d * 2).
-- Played this round (r124 kit, Royal Valley): Din's Charm drunk from the bottle, the Blue Sword on a Ghini (matrix
-- orgDmg 3) took 9 -> 3; Nayru's Charm drunk, a Ghini's touch (tgtDmg 2) took 1.
--
-- PORT: while one of those boss paths runs (a depth counter around Enemies.swordHits, SwordSkills.hitBox and
--   BossMazaal.hit), Enemies:settings returns the entry with orgDmg scaled by Charm123.byItem.  Inside Enemies:hit
--   Charm123 has put its own per-instance settings on the Enemies object, so this wrapper steps aside there (no
--   double scaling).  Only orgDmg changes; tgtDmg (what a part does to Link) is Charm123's Player:hurt rule.
-- SIMPLIFIED: BossOctorok's sword rule is its own health - 1 (no matrix damage, as its port reads it) and is left
--   alone; a boss path that reads a matrix entry outside these three entry points is not scaled.
local M = {}

M.depth = 0

local C123 = require("src.zelda.tmc.Charm123")

local function scoped(fn)
  return function(...)
    M.depth = M.depth + 1
    local ok, a, b, c = pcall(fn, ...)
    M.depth = M.depth - 1
    if not ok then error(a, 0) end
    return a, b, c
  end
end
M.scoped = scoped

-- the entry as Enemies:settings gave it, orgDmg scaled for the active charm (a copy; nil stays nil)
function M.scale(field, s)
  if not s then return s end
  local c = C123.charmOf(field)
  if c ~= C123.FARORE and c ~= C123.DIN then return s end
  local o = {}
  for k, v in pairs(s) do o[k] = v end
  o.orgDmg = C123.byItem(c, s.orgDmg or 0)
  return o
end

function M.install()
  local Enemies = require("src.zelda.tmc.Enemies")
  if not Enemies._charm124 then
    Enemies._charm124 = true
    local set0 = Enemies.settings
    M.settings0 = set0
    Enemies.settings = function(self, hitType, hurtType, ...)
      local s = set0(self, hitType, hurtType, ...)
      if M.depth > 0 and rawget(self, "settings") == nil then return M.scale(self.field, s) end
      return s
    end
    if Enemies.swordHits then Enemies.swordHits = scoped(Enemies.swordHits) end
  end
  local okS, S = pcall(require, "src.zelda.tmc.SwordSkills")
  if okS and type(S) == "table" and S.hitBox and not S._charm124 then
    S._charm124 = true
    S.hitBox = scoped(S.hitBox)
  end
  local okM, BM = pcall(require, "src.zelda.tmc.BossMazaal")
  if okM and type(BM) == "table" and BM.hit and not BM._charm124 then
    BM._charm124 = true
    BM.hit = scoped(BM.hit)
  end
end

M.install()

return M
