-- Round 138: an enemy the Gust Jar finishes dies by EnemyCreateDeathFX's own Gust Jar rows.
--
-- PORT GAP (round 137 SIMPLIFIED): Death137 gave every enemy death the plain DEATH_FX path.  enemyUtils.c
-- EnemyCreateDeathFX, after CreateObject(DEATH_FX, id): if the enemy's last contact was the Gust Jar
-- ((contactFlags & $7F) == $13) then, by gustJarFlags & $F,
--   1 (PL_JAR_SUCK: swallowed -- keese.c, rope.c, crow.c, ghini.c ... after sub_0806F3E4 reached the mouth):
--       unk6c |= 4 -> DeathFx_Action0 runs sub_08081790 (the drop) and deletes itself at once: no animation, no
--       SFX_FF, the drop where the enemy was (at the jar's mouth);
--   2 (PL_JAR_2: caught and fired -- octorok.c, peahat.c, rollobite.c, pesto.c ...: the PLAYER_ITEM_GUST_BIG's
--       child gets health 0 where the shot ends): unk6c |= 2 -> InitializeAnimation(2) (no per-id pick, no
--       spritePriority 3), SFX_FF, the drop at the animation's end;
--   other: the usual animation by id, but no parent timer;
-- and in every case deathFx->parent = NULL, DeleteThisEntity(): the enemy is gone at once (no 17 frames on screen,
-- no blink -- GenericDeath's timer is never set).
-- PORT: wraps Death137.kill at require time.  The swallow is Jar97.swallowed (GustJar's jarSub 4), the fired enemy
-- is the child of a Gust Jar shot (f._gustShots) -- the same split sub_0806F3E4 makes by gustJarFlags.  Listed in
-- R27A.MODULES.  The Ghini / ENEMY_50 swallow also makes SPECIAL_FX FX_DEATH first (ghini.c / enemy50.c SubAction2).
-- Code constants only (the unk6c bits, animation 2, SFX $FF, FX_DEATH, the two enemy ids).
local M = {}

M.OFF = false -- tests / harness before-after runs: true = round 137's plain path for these deaths too
M.ANIM_FIRED = 2
M.SPECIAL_FX, M.FX_DEATH = 0x0F, 0x02
M.FX_FIRST = { [0x4E] = true, [0x50] = true } -- GHINI, ENEMY_50 (include/enemy.h): their swallow makes FX_DEATH first
M.stats = { swallowed = 0, fired = 0 }

-- 1 = swallowed, 2 = fired, nil = not a Gust Jar death
function M.kind(E, e)
  if e.jarSwallow138 then return 1 end
  local f = E.field
  for _, sh in ipairs((f and f._gustShots) or {}) do
    if sh.child == e then return 2 end
  end
  return nil
end

local function wrapKill(D)
  local kill0 = D.kill
  D.kill = function(E, e)
    if M.OFF or D.OFF or e.boss then return kill0(E, e) end
    local k = M.kind(E, e)
    e.jarSwallow138 = nil
    if not k then return kill0(E, e) end
    if k == 1 then
      -- ghini.c / enemy50.c SubAction2: CreateFx(FX_DEATH) before GenericDeath (Jar97 deletes the ENEMY_50 copies itself)
      local f = E.field
      if M.FX_FIRST[e.id] and f and f.addFx then f:addFx(e.x, e.y, M.SPECIAL_FX, M.FX_DEATH) end
      -- unk6c 4: the drop at once, no DEATH_FX drawn, no SFX_FF
      require("src.zelda.tmc.Fx137").detach(e)
      e.deathFx137 = { deleted = false, stub138 = true }
      e.deathFx137Done = true
      e.deathShow137, e.deathT137 = false, 0
      e.dying = 1
      e.hidden138 = true
      M.stats.swallowed = M.stats.swallowed + 1
      return true
    end
    -- unk6c 2: animation 2, SFX_FF, the enemy gone at once
    if not kill0(E, e) then return false end
    local fx = e.deathFx137
    local f = E.field
    if fx and fx.anim then
      fx.objAnim, fx.forceAnim, fx.field80, fx.animIndex = M.ANIM_FIRED, M.ANIM_FIRED, M.ANIM_FIRED, M.ANIM_FIRED
      if f and f.assets and fx.anim.set then fx.anim:set(f.assets:sprite(fx.sprite), M.ANIM_FIRED, true) end
      fx.spritePriority = nil
    end
    e.deathShow137, e.deathT137 = false, 0
    M.stats.fired = M.stats.fired + 1
    return true
  end
end

local function wrapSwallow(J)
  local sw0 = J.swallowed
  J.swallowed = function(E, e)
    if e and not e.deleted and not e.dying then e.jarSwallow138 = true end
    local r = sw0(E, e)
    if e then e.jarSwallow138 = nil end
    return r
  end
end

function M.install()
  local ok, D = pcall(require, "src.zelda.tmc.Death137")
  if ok and type(D) == "table" and not D.death138Installed then
    D.death138Installed = true
    wrapKill(D)
  end
  local okJ, J = pcall(require, "src.zelda.tmc.Jar97")
  if okJ and type(J) == "table" and not J.death138Installed then
    J.death138Installed = true
    wrapSwallow(J)
  end
end
M.install()

return M
