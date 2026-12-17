-- Round 145: the shield's knockback on Link (src/playerItem/playerItemShield.c, src/collision.c, src/playerUtils.c).
--
-- CARTRIDGE BEHAVIOUR:
--   * A contact on PLAYER_ITEM_SHIELD goes through CollisionDefault with the shield as org: the matrix row
--     gCollisionMtx[hitType * 34 + 2] gives the SHIELD orgKnockbackDuration / orgIframes (0 -> -1), the attacker
--     its tgtKnockbackSpeed / tgtKnockbackDuration, and Link's iframes are set to $80 (no hit on his body); the
--     shield's knockbackDirection is the collision direction turned round (away from the attacker; arm_CollideAll
--     stores direction ^ $10 on one side).
--   * PlayerItemShield_Action1 (every frame): when Link's iframes are 0 or $81 (the $80 a frame later), Link takes
--     the shield's iframes, knockbackDirection and knockbackDuration.
--   * sub_080792D8 (each player frame): knockbackDuration counts down first (nothing more when it reaches 0); then
--     LinearMoveDirectionOLD(0x280, knockbackDirection) -- 2.5 px a frame whatever the row's speed -- and, only
--     when the iframes are > 0, ResetActiveItems + ANIM_BOUNCE.  The usual rows give the shield iframes -10 (s8),
--     so Link keeps the shield up and slides back; PlayerNormal reads no walking keys while it runs.  The slide
--     ends early on a dash / jump / swim / roll / fall / carried object (the duration is zeroed).
--   * The port's shield only blocked: the attacker took a fixed 24 / 8 knockback and Link never moved.
-- Code constants only (0x280, the direction rule, the hurtType 2 row index); the rows are read from the ROM's
-- matrix through Enemies:settings at run time.  OFF = the round-144 behaviour (tests, before / after).
-- Negative iframes keep Link from being hit without the blink of Player:draw (that blink is for iframes > 0).
-- No R27A hook names are exported (round 142).
local bit = require("bit")
local band = bit.band

local M = { OFF = false, SHIELD_HURT = 2, SPEED = 0x280 / 256, stats = { knocks = 0, bounces = 0, slides = 0 } }

local function s8(v) v = band(v or 0, 0xFF) if v >= 128 then return v - 256 end return v end
M.s8 = s8

-- arm_CalcCollisionDirection: the 32-step direction of (dx, dy) (screen axes, $00 up, $08 right): the major axis,
-- or its diagonal when 8 * min >= 7 * max
function M.dir8(dx, dy)
  local ax, ay = math.abs(dx), math.abs(dy)
  local mn, mx = math.min(ax, ay), math.max(ax, ay)
  local right, up = dx >= 0, dy <= 0
  if mx == 0 then return 0x10 end
  if 8 * mn >= 7 * mx then
    if right and up then return 0x04 elseif right then return 0x0C elseif not up then return 0x14 else return 0x1C end
  end
  if ax >= ay then return right and 0x08 or 0x18 end
  return up and 0x00 or 0x10
end

-- LinearMoveDirectionOLD's step for a direction
function M.vec(dir, speed)
  local a = (dir % 32) * math.pi / 16
  local vx, vy = math.sin(a) * speed, -math.cos(a) * speed
  if math.abs(vx) < 1e-9 then vx = 0 end
  if math.abs(vy) < 1e-9 then vy = 0 end
  return vx, vy
end

-- the shield's org values copied to Link (PlayerItemShield_Action1); sx, sy = the attacker
function M.linkKnock(f, p, sx, sy, st)
  if M.OFF or not p or not st then return false end
  local dur = st.orgKbDur or 0
  if dur <= 0 then return false end
  local ifr = s8(st.orgIfr)
  if ifr == 0 then ifr = -1 end
  local dir = M.dir8(p.x - sx, p.y - sy)
  local vx, vy = M.vec(dir, M.SPEED)
  M.stats.knocks = M.stats.knocks + 1
  if ifr > 0 then
    -- iframes > 0: ResetActiveItems + ANIM_BOUNCE (the shield goes down) while the slide runs
    if p.state == "shield" or p.state == "normal" or p.state == "sword" or p.state == "gust" then
      if p.state == "gust" and f.items then pcall(function() f:items():gustRelease(p) end) end
      p.state, p.timer, p.kbx, p.kby = "hurt", dur - 1, vx, vy
      p.invuln = math.max(p.invuln or 0, ifr)
      M.stats.bounces = M.stats.bounces + 1
    end
    return true
  end
  p.kb145 = { t = dur, vx = vx, vy = vy, dir = dir }
  p.invuln = math.max(p.invuln or 0, -ifr)
  p.neg145 = -ifr -- negative iframes: no hit, but no blink either (the blink is for iframes > 0)
  return true
end

-- the shield met an enemy's body (Enemies' block branch): the enemy's knockback from the row, Link's from the shield
function M.block(E, e, p)
  local f = E.field
  local st = E:settings(e.hitType or 0, M.SHIELD_HURT)
  local frame = f.frame or 0
  if e.shieldCool145 and frame < e.shieldCool145 then return true end
  if st then
    if (st.tgtKbDur or 0) > 0 then E:knock(e, p.x, p.y, st.tgtKbSpd or 0, st.tgtKbDur) end
    local ti = s8(st.tgtIfr)
    e.shieldCool145 = frame + math.max(1, math.abs(ti == 0 and 1 or ti)) -- the attacker's iframes: no contact meanwhile
  else
    E:knock(e, p.x, p.y, 24, 8)
  end
  M.linkKnock(f, p, e.x, e.y, st)
  return true
end

local CANCEL = { roll = true, dead = true, itemget = true, ext = true, carry = true, throw = true, portal = true }

-- Player:update in front of the original: sub_080792D8's slide
function M.playerUpdate(p, input, up0)
  if p.neg145 then p.neg145 = p.neg145 - 1 if p.neg145 <= 0 then p.neg145 = nil end end
  local k = p.kb145
  if M.OFF or not k then return up0(p, input) end
  if CANCEL[p.state] or (p.z or 0) > 0 or p.swimming or p.fall or p.para then p.kb145 = nil return up0(p, input) end
  if p.state == "hurt" then p.kb145 = nil return up0(p, input) end
  k.t = k.t - 1
  if k.t <= 0 then p.kb145 = nil return up0(p, input) end
  p:moveBy(k.vx, k.vy)
  M.stats.slides = M.stats.slides + 1
  -- PlayerNormal with knockbackDuration != 0: no walking keys and no new item; the rest of the frame runs
  -- (the shield stays while its button is held)
  return up0(p, M.slideInput(input))
end

local DIRS = { up = true, down = true, left = true, right = true }
function M.slideInput(input)
  return setmetatable({
    down = function(k) if DIRS[k] then return false end return input.down(k) end,
    pressed = function() return false end,
  }, { __index = input })
end

function M.install()
  local okP, Player = pcall(require, "src.zelda.tmc.Player")
  if okP and type(Player) == "table" and not Player.r145shield then
    Player.r145shield = true
    local up0 = Player.update
    Player.update = function(self, input) return M.playerUpdate(self, input, up0) end
    local dr0 = Player.draw
    if dr0 then
      Player.draw = function(self, ...)
        if not M.OFF and self.neg145 and (self.invuln or 0) > 0 and self.invuln <= self.neg145 + 1 then
          local inv = self.invuln
          self.invuln = 0
          local ok, err = pcall(dr0, self, ...)
          self.invuln = inv
          if not ok then error(err, 0) end
          return
        end
        return dr0(self, ...)
      end
    end
  end
  local okS, S141 = pcall(require, "src.zelda.tmc.Seed141")
  if okS and type(S141) == "table" and not S141.r145shield then
    S141.r145shield = true
    local t0 = S141.touchLink
    S141.touchLink = function(f, s)
      local r = t0(f, s)
      if r == "shield" and not M.OFF then
        local E = f:enemies()
        M.linkKnock(f, f.player, s.x, s.y, E and E:settings(s.hitType or 0, M.SHIELD_HURT))
      end
      return r
    end
  end
end

M.install()
return M
