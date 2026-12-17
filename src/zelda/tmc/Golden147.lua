-- Round 147: the golden enemies of the Kinstone world events (TEKTITE_GOLDEN $3D, OCTOROK_GOLDEN $3C, ROPE_GOLDEN $3E).
--
-- The port had no code for them: they ran Enemies:generic, died with the room's random drop and came back on the
-- next visit.  Found by playing Tingle's second fusion (Kinstone $0D, offered once the Magic Boomerang is in the bag:
-- tingleSiblings.c TingleSiblings_MakeInteractable) -> world event 7, the Golden Tektite on Mt. Crenel.
--
-- CARTRIDGE BEHAVIOUR:
--   * All three: the init deletes the enemy when CheckGlobalFlag(type2) (sub_08037FA0 / sub_08037CE4 /
--     sub_08038258); OnDeath: SetGlobalFlag(type2) unless the Gust Jar took it (gustJarState & 2), then
--     EnemyCreateDeathFX(.., $FF, item) -- ITEM_RUPEE100, or ITEM_RUPEE200 for a type != 0 Golden Tektite.
--   * TEKTITE_GOLDEN (src/enemy/tektiteGolden.c):
--       action 0: action 1, timer (rand & $1F) + 32, animation 0.
--       action 1: the animation at double speed (UpdateAnimationVariableFrames 2); timer -> 0, then animation 1 with
--         subtimer 64 at the frame's end, its end -> action 2: timer 6, zVelocity 3.5, the aim (sub_08038168),
--         animation 2.
--       action 2: ProcessMovement0, BounceUpdate(48.0): the landing (BOUNCE_INIT_NEXT) -> action 3, timer 20,
--         animation 3; a wall -> sub_0800417E; an ACT_TILE_80 .. 95 tile -> the half turn (Tektite132); every
--         (rand & $F) + 16 frames the aim again; animation 4 once it falls.
--       action 3: at the animation's end unk_80 < 5 -> the next jump (timer 8, zVelocity 3.5, the aim, animation 2)
--         -- unk_80 is never raised on the cartridge, so it hops on and on -- else action 1, timer 192.
--       sub_08038168: outside its home -> toward its middle; Link in its home -> at him; else direction +
--         (rand & $F) + $18.
-- SIMPLIFIED: TektiteGolden_OnCollision's hurt-type $14 reset and the confused gravity; the sprite priority swap
-- above z -12; OCTOROK_GOLDEN / ROPE_GOLDEN keep the port's generic walk (only their init / death are here).
-- Code constants only (enemy ids, item ids $58 / $59, speeds and timers from the decomp source); no ROM data.
-- Exports R27A's enemy hooks handles / update (only for $3D) -- no frame / draw hooks.
local bit = require("bit")
local band = bit.band

local M = { OFF = false }
M.TEKTITE_GOLDEN, M.OCTOROK_GOLDEN, M.ROPE_GOLDEN = 0x3D, 0x3C, 0x3E
M.ITEM_RUPEE100, M.ITEM_RUPEE200 = 0x58, 0x59
M.GOLDEN = { [0x3C] = true, [0x3D] = true, [0x3E] = true }
M.JUMP_ZV, M.GRAV = 0x38000, 0x3000 -- Q_16_16(3.5), Q_8_8(48.0)
M.stats = { deaths = 0, removed = 0 }

local function C() return require("src.zelda.tmc.EnemyCrenel") end
local function Rnd(f) local D = require("src.zelda.tmc.Drops") return D.random(D.rngOf(f)) end
local function dirTo(ax, ay, bx, by)
  local a = math.atan2(bx - ax, -(by - ay))
  return math.floor(a / (2 * math.pi) * 32 + 0.5) % 32
end
local function inHome(e, x, y)
  if not e.homeX then return true end
  return x - e.homeX >= 0 and x - e.homeX <= (e.rangeW or 0) and y - e.homeY >= 0 and y - e.homeY <= (e.rangeH or 0)
end
local function setAnim(E, e, i) e.animIndex = nil; E:setAnim(e, i) end
local function syncZ(e) e.z = -(e.cz or 0) / 65536 end

-- the enemy's type2 (EntityData.type2's low byte = the global flag)
function M.flagOf(e) return band(e.type2 or e.spawnB or 0, 0xFF) end

function M.handles(e) return not M.OFF and e.id == M.TEKTITE_GOLDEN end

-- R27A spawnEnemy: the three inits' CheckGlobalFlag(type2) -> DeleteThisEntity (false = not made; nil = not mine)
function M.spawnEnemy(E, dat, def)
  if M.OFF or not (dat and M.GOLDEN[dat.id]) then return nil end
  local f = E.field
  if f and f.flag and f:flag("global", band(dat.paramB or 0, 0xFF)) then M.stats.removed = M.stats.removed + 1 return false end
  return nil
end

-- sub_08038168
function M.aim(E, e)
  local f = E.field
  local tgt = require("src.zelda.tmc.EnemyDeepwood").target(f)
  if not inHome(e, e.x, e.y) then e.dir = dirTo(e.x, e.y, e.homeX + (e.rangeW or 0) / 2, e.homeY + (e.rangeH or 0) / 2)
  elseif tgt and inHome(e, tgt.x, tgt.y) then e.dir = dirTo(e.x, e.y, tgt.x, tgt.y)
  else e.dir = band((e.dir or 0) + band(Rnd(f), 0xF) + 0x18, 0x1F) end
end

local function jump(E, e, timer)
  e.action, e.timer, e.czv, e.subAction = 2, timer, M.JUMP_ZV, 0
  M.aim(E, e)
  setAnim(E, e, 2)
end

-- the golden init (all three): gone for good once its flag is set
function M.init(E, e)
  local f = E.field
  if f.flag and f:flag("global", M.flagOf(e)) then e.deleted = true; M.stats.removed = M.stats.removed + 1 return true end
  return false
end

function M.update(E, e)
  local f = E.field
  if e.action == 0 then
    if M.init(E, e) then return end
    e.action, e.subAction, e.subtimer, e.unk80 = 1, 0, 0, 0
    e.timer = band(Rnd(f), 0x1F) + 32
    e.cz, e.czv, e.dir = 0, 0, e.dir or 0
    setAnim(E, e, 0)
  elseif e.action == 1 then
    e.anim:update(2)
    if e.timer ~= 0 then e.timer = e.timer - 1
    elseif e.subtimer ~= 0 then
      if e.anim.done then e.subtimer = 0; jump(E, e, 6) end
    elseif e.anim.done then
      e.subtimer = 64
      setAnim(E, e, 1)
    end
  elseif e.action == 2 then
    e.anim:update(2)
    local hx, hy = require("src.zelda.tmc.EnemyDeepwood").move0(E, e, e.dir, (e.speed and e.speed ~= 0) and e.speed or 0x100)
    local before = e.cz or 0
    local rnd = band(Rnd(f), 0xF)
    if C().bounce(e, M.GRAV) == 1 then
      e.action, e.subAction, e.timer = 3, 0, 20
      setAnim(E, e, 3)
      syncZ(e)
      return
    elseif hx or hy then
      local d = e.dir
      if hx then d = 0x20 - d end
      if hy then d = 0x10 - d end
      e.dir = band(d, 0x1F)
    else
      local T = require("src.zelda.tmc.Tektite132")
      if T.reverses(E, e) then e.dir = T.turn(e.dir) end
    end
    e.timer = e.timer - 1
    if e.timer <= 0 then e.timer = rnd + 16; M.aim(E, e) end
    if e.subAction == 0 and before < (e.cz or 0) then setAnim(E, e, 4); e.subAction = 1 end
  elseif e.action == 3 then
    e.anim:update(2)
    if e.anim.done then
      if (e.unk80 or 0) < 5 then jump(E, e, 8)
      else e.action, e.unk80, e.timer = 1, 0, 192; setAnim(E, e, 0) end
    end
  end
  syncZ(e)
end

-- OnDeath of the three (called from the wrapped Enemies.kill before the death FX)
function M.onDeath(E, e)
  if M.OFF or not M.GOLDEN[e.id] then return end
  local f = E.field
  if not e.jarSwallow138 and f.setFlag then f:setFlag("global", M.flagOf(e), true) end
  e.deathItem30 = (e.id == M.TEKTITE_GOLDEN and (e.form or 0) ~= 0) and M.ITEM_RUPEE200 or M.ITEM_RUPEE100
  M.stats.deaths = M.stats.deaths + 1
end

function M.install()
  local ok, Enemies = pcall(require, "src.zelda.tmc.Enemies")
  if not ok or type(Enemies) ~= "table" or Enemies.golden147 then return end
  Enemies.golden147 = true
  local kill0 = Enemies.kill
  Enemies.kill = function(self, e, ...)
    if not e.dying then M.onDeath(self, e) end
    return kill0(self, e, ...)
  end
end
M.install()

return M
