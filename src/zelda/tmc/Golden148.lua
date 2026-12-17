-- Round 148: OCTOROK_GOLDEN ($3C) and ROPE_GOLDEN ($3E) run their own code, and the Golden Tektite's parts round 147
-- left SIMPLIFIED (the boomerang reset, the confused gravity, the sprite priority swap).
--
-- Round 147 (Golden147) gave the three golden enemies their init / death (the global flag, the 100 / 200 Rupee drop)
-- and TEKTITE_GOLDEN its actions; the golden Octoroks and Ropes of world events 1 .. 6, 8 and 9 still walked as
-- Enemies:generic (no aim, no rocks, no charge).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/enemy/octorokGolden.c, ropeGolden.c, tektiteGolden.c):
--   * OCTOROK_GOLDEN, OnTick's actions:
--       0 (sub_08037CE4): Golden147's flag test, the home (sub_0804A720), action 1, animationState $FF, sub_08037E14.
--       1 (sub_08037D0C): subtimer counts down; at 0, Link lined up within 8 (sub_0804A044) -> action 2, timer 3,
--         that direction, animation state + 4.  Else the animation at double speed, ProcessMovement0: blocked or
--         timer 8 run out -> sub_08037E14.
--       2 (sub_08037D54): the animation at double speed; a keyframe with frame bit 0: frame ^= 2, and when bit 1 is
--         now set, a ROCK_PROJECTILE in the direction, offset gUnk_080CF490 (0,-3 / 4,0 / 0,2 / -4,0), z -3,
--         SFX_124 (the frame byte is only re-read when a keyframe loads, so a held bit-0 keyframe toggles each
--         frame); else at ANIM_DONE: --timer = 0 -> action 1, subtimer 60, sub_08037E14; else face Link again
--         ((GetFacingDirection + 4) & $18) and restart animation state + 4.
--       sub_08037E14: timer 8; Link's rounded direction unless the tile 12 px that way (gUnk_080CF498) is solid
--         (IsTileCollision type 0) -> Random() & $18; a new animation only when the state changes.
--   * ROPE_GOLDEN, OnTick's actions:
--       0 (sub_08038258): the flag test, the home, animationState $FF, sub_080383AC.
--       1 (sub_0803827C): subtimer counts down; at 0, Link lined up within 8 or within $24 px -> sub_080383E4.  Else
--         the animation at double speed, ProcessMovement0: blocked or timer 8 run out -> sub_080383AC.
--       2 (sub_080382EC): timer 8 down -> action 3.
--       3 (sub_08038304): the animation at double speed, ProcessMovement0 at $280.  Blocked: on its charge line
--         (unk_78) -> subtimer 90 (USA; EU 30), sub_080383AC; off it -> back onto the line.  Moving: every 10 frames
--         on the line -> a side step +-8 ((Random() & 2) - 1) * 8, flipped when the last two were the same side
--         (unk_79 / unk_7a); off the line -> back onto it; animation state + 4 restarted each time.
--       sub_080383AC: action 1, timer 8, speed $100, DirectionRoundUp(Link); sub_080383E4: action 2, timer 8, speed
--         $280, the line = DirectionRoundUp(Link), unk_79 = unk_7a = $FF, animation state + 4.
--   * TEKTITE_GOLDEN: OnCollision's contactFlags == CONTACT_NOW | $14 (the boomerang) -> action 1, subAction 0,
--     timer 20, subtimer 0, unk_80 0, zVelocity >> 2 in the air (else 0), animation 0; OnConfused = GenericConfused
--     + GravityUpdate(48.0) while z != 0; action 2: z above -12 -> spriteRendering.b3 1, else 2.
-- PORT: the hits, knockback, confusion (Confuse136) and death (Golden147 / Death137) stay with the shared code.
-- SIMPLIFIED: sub_0804A044 through EnemyBeetle.linedUp (gEnemyTarget, not gPlayerEntity: no shot / charge at a
-- Minish or busy Link); the tektite's spriteOrientation.flipY (kept with b3 on the cartridge) is not modelled.
-- Code constants only (enemy ids, speeds, timers, offsets and SFX ids from the decomp source); no ROM data.
-- Exports R27A's enemy hooks handles / update (only for $3C / $3E) -- no frame / draw hooks.
local bit = require("bit")
local band, bxor = bit.band, bit.bxor

local M = { OFF = false }
M.OCTOROK_GOLDEN, M.ROPE_GOLDEN, M.TEKTITE_GOLDEN = 0x3C, 0x3E, 0x3D
M.SFX_124 = 0x124
M.ROCK_OFS = { [0] = { 0, -3 }, { 4, 0 }, { 0, 2 }, { -4, 0 } }        -- gUnk_080CF490 (octorokGolden.c source)
M.LOOK_OFS = { [0] = { 0, -12 }, { 12, 0 }, { 0, 12 }, { -12, 0 } }    -- gUnk_080CF498 (octorokGolden.c source)
M.ROPE_WALK, M.ROPE_RUN = 0x100, 0x280
M.ROPE_STOP = 90 -- USA (EU: 30)
M.NEAR = 0x24
M.GRAV_CONF, M.GRAV_GOLD = 0x1800, 0x3000 -- GenericConfused's GravityUpdate, TektiteGolden_OnConfused's Q_8_8(48.0)
M.stats = { shots = 0, charges = 0, sides = 0, resets = 0 }

local function D() return require("src.zelda.tmc.EnemyDeepwood") end
local function Rnd(f) local Dr = require("src.zelda.tmc.Drops") return Dr.random(Dr.rngOf(f)) end
local function setAnim(E, e, i) e.animIndex = nil; E:setAnim(e, i) end
-- the cartridge's frame byte: read again only when a keyframe loads (FrameZero)
local function frameByte(e)
  local a = e.anim
  if a and a.loads ~= e.gLoads148 then e.gLoads148 = a.loads; e.gFrame148 = a.flags or 0 end
  return e.gFrame148 or 0
end
local function facing(E, e) -- GetFacingDirection(this, &gPlayerEntity)
  local p = E.field.player
  return D().dirTo(e.x, e.y, p.x, p.y)
end
local function roundUp(d) return band(d + 4, 0x18) end
local function lined(E, e) return require("src.zelda.tmc.EnemyBeetle").linedUp(E, e, 8) end
local function step(E, e, speed) -- ProcessMovement0 (a cardinal direction): false = blocked
  local hx, hy = D().move0(E, e, e.dir, speed)
  return not (hx or hy)
end

function M.handles(e) return not M.OFF and (e.id == M.OCTOROK_GOLDEN or e.id == M.ROPE_GOLDEN) end

-- ---------------------------------------------------------------- OCTOROK_GOLDEN
function M.octoTurn(E, e) -- sub_08037E14
  local f = E.field
  e.timer = 8
  local d = roundUp(facing(E, e))
  local o = M.LOOK_OFS[d / 8]
  local L = (e.layer == 2) and 2 or 1
  if f.room:isSolid(e.x + o[1], e.y + o[2], L) then e.dir = band(Rnd(f), 0x18) else e.dir = d end
  local s = e.dir / 8
  if s ~= e.animationState then e.animationState = s; setAnim(E, e, s) end
end

function M.octorok(E, e)
  local f = E.field
  if e.action == 0 then
    if require("src.zelda.tmc.Golden147").init(E, e) then return end
    e.action, e.animationState, e.subtimer = 1, 0xFF, 0
    M.octoTurn(E, e)
  elseif e.action == 1 then
    if (e.subtimer or 0) > 0 then e.subtimer = e.subtimer - 1
    else
      local d = lined(E, e)
      if d then
        e.action, e.timer, e.dir = 2, 3, d
        e.animationState = d / 8
        setAnim(E, e, e.animationState + 4)
        frameByte(e)
        return
      end
    end
    e.anim:update(2)
    if not step(E, e, (e.speed and e.speed ~= 0) and e.speed or 0x80) then M.octoTurn(E, e)
    else
      e.timer = e.timer - 1
      if e.timer <= 0 then M.octoTurn(E, e) end
    end
  elseif e.action == 2 then
    e.anim:update(2)
    local fr = frameByte(e)
    if band(fr, 1) ~= 0 then
      fr = bxor(fr, 2); e.gFrame148 = fr
      if band(fr, 2) ~= 0 then
        local o = M.ROCK_OFS[band(e.dir, 0x18) / 8]
        E:projectile(e.x + o[1], e.y + o[2], e.dir) -- EnemyCreateProjectile(ROCK_PROJECTILE): z -3 (the port's z 3)
        f:sound(M.SFX_124)
        M.stats.shots = M.stats.shots + 1
      end
    elseif band(fr, 0x80) ~= 0 then
      e.timer = e.timer - 1
      if e.timer <= 0 then
        e.action, e.subtimer, e.animationState = 1, 60, 0xFF
        M.octoTurn(E, e)
      else
        e.dir = roundUp(facing(E, e))
        e.animationState = e.dir / 8
        setAnim(E, e, e.animationState + 4)
        frameByte(e)
      end
    end
  end
end

-- ---------------------------------------------------------------- ROPE_GOLDEN
function M.ropeWalk(E, e) -- sub_080383AC
  e.action, e.timer, e.spd148 = 1, 8, M.ROPE_WALK
  e.dir = roundUp(facing(E, e))
  local s = e.dir / 8
  if s ~= e.animationState then e.animationState = s; setAnim(E, e, s) end
end

function M.ropeCharge(E, e) -- sub_080383E4
  e.action, e.timer, e.spd148 = 2, 8, M.ROPE_RUN
  e.dir = roundUp(facing(E, e))
  e.line148, e.side1, e.side2 = e.dir, 0xFF, 0xFF
  e.animationState = e.dir / 8
  setAnim(E, e, e.animationState + 4)
  M.stats.charges = M.stats.charges + 1
end

local function u8(v) return band(v, 0xFF) end

function M.rope(E, e)
  local f = E.field
  if e.action == 0 then
    if require("src.zelda.tmc.Golden147").init(E, e) then return end
    e.animationState, e.subtimer = 0xFF, 0
    M.ropeWalk(E, e)
  elseif e.action == 1 then
    if (e.subtimer or 0) > 0 then e.subtimer = e.subtimer - 1
    else
      local p = f.player
      local dx, dy = e.x - p.x, e.y - p.y
      if lined(E, e) or (dx * dx + dy * dy <= M.NEAR * M.NEAR) then M.ropeCharge(E, e) return end
    end
    e.anim:update(2)
    if not step(E, e, e.spd148 or M.ROPE_WALK) then M.ropeWalk(E, e)
    else
      e.timer = e.timer - 1
      if e.timer <= 0 then M.ropeWalk(E, e) end
    end
  elseif e.action == 2 then
    e.timer = e.timer - 1
    if e.timer <= 0 then e.action, e.timer = 3, 0 end
  elseif e.action == 3 then
    e.anim:update(2)
    if not step(E, e, e.spd148 or M.ROPE_RUN) then
      if e.line148 == e.dir then e.subtimer = M.ROPE_STOP; M.ropeWalk(E, e)
      else e.dir = e.line148 end
    else
      e.timer = (e.timer or 0) + 1
      if e.timer % 10 == 0 then
        e.timer = 0
        if e.line148 == e.dir then
          local c = (band(Rnd(f), 2) - 1) * 8 -- ((Random() & 2) - 1) << 27 >> 24
          if u8(c) == e.side1 and e.side1 == e.side2 then c = -c end
          e.side2, e.side1 = e.side1, u8(c)
          e.dir = band(e.dir + c, 0x18)
          M.stats.sides = M.stats.sides + 1
        else
          e.dir = e.line148
        end
        e.animationState = e.dir / 8
        setAnim(E, e, e.animationState + 4)
      end
    end
  end
end

function M.update(E, e)
  if e.id == M.OCTOROK_GOLDEN then return M.octorok(E, e) end
  return M.rope(E, e)
end

-- ---------------------------------------------------------------- TEKTITE_GOLDEN extras
-- GravityUpdate on the tektite's own z (cz, negative up) and zVelocity (czv); true while airborne
local function gravity(e, g)
  local z = (e.cz or 0) - (e.czv or 0)
  if z < 0 then e.cz = z; e.czv = (e.czv or 0) - g return true end
  e.cz, e.czv = 0, 0
  return false
end
M.gravity = gravity

-- TektiteGolden_OnCollision's boomerang reset (flags = the port's contactFlags: $80 | hurtType)
function M.tekCollision(E, e, flags)
  if M.OFF or flags ~= 0x80 + 0x14 then return end
  e.action, e.subAction, e.timer, e.subtimer, e.unk80 = 1, 0, 20, 0, 0
  if math.floor((e.cz or 0) / 65536) ~= 0 then e.czv = math.floor((e.czv or 0) / 4) else e.czv = 0 end
  setAnim(E, e, 0)
  M.stats.resets = M.stats.resets + 1
end

-- sub_08038048's priority: z above -12 -> b3 1, else 2 (the port's oamPrio)
function M.tekPrio(e)
  if M.OFF then return end
  if e.action == 2 and e.actPrev148 == 2 then e.oamPrio =(math.floor((e.zPrev148 or 0) / 65536) < -0xC) and 1 or 2 end
end

function M.install()
  local G = require("src.zelda.tmc.Golden147")
  if not G.r148 then
    G.r148 = true
    local up0 = G.update
    G.update = function(E, e)
      if not M.OFF and not e.onCollision then e.onCollision = M.tekCollision end
      e.zPrev148, e.actPrev148 = e.cz or 0, e.action
      local r = up0(E, e)
      M.tekPrio(e)
      return r
    end
  end
  local C = require("src.zelda.tmc.Confuse136")
  if not C.r148 then
    C.r148 = true
    local tick0 = C.tick
    C.tick = function(E, e)
      if M.OFF or e.id ~= M.TEKTITE_GOLDEN or not e.r27a or e.r27a ~= G then return tick0(E, e) end
      -- GenericConfused's GravityUpdate($1800) and the tektite's own GravityUpdate(48.0) on its z / zVelocity
      e.z = 0
      tick0(E, e)
      e.confVz136 = nil
      if gravity(e, M.GRAV_CONF) then gravity(e, M.GRAV_GOLD) end
      e.z = -(e.cz or 0) / 65536
    end
  end
end
M.install()

return M
