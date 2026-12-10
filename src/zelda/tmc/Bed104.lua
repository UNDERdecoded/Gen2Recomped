-- Round 104: Link asleep in bed (user report: "link doesn't show laying in the bed at the right
-- location").  The new file's wake-up in Link's room and the castle wake-up after the ceremony
-- (both sub_080751E8(0, 6, script)).
--
-- What was wrong:
--   * Field.new's safeContinue (round 38: a continue spot over a hole / water goes to the nearest
--     safe floor) took the bed under the new file's start (0x90, 0x38) for unsafe ground and moved
--     Link to (136, 72), off the bed, before the intro began.
--   * The intro (Field:startIntro, round 2) drew Link facing south over every layer, ran the whole
--     of script_PlayerIntro first and then stood him up with a 22-px jump south; no BED_COVER, no
--     sleep bubble.
--
-- CARTRIDGE BEHAVIOUR (src/player.c, src/object/bedCover.c, ported):
--   * sub_080751E8(0, a2, script): the player script, queued action PLAYER_SLEEP, field_0x38 1,
--     field_0x39 0, field_0x3a = a2, PL_NO_CAP; BED_COVER ($5B) type 2 at Link running
--     script_BedInLinksRoom (frameIndex 2; on sync 4 frameIndex 3) -- type 2 makes a type-4 child
--     (spritePriority 7); both spriteRendering.b3 3, spritePriority 6; CreateSpeechBubbleSleep(-14, -28).
--   * PlayerSleep sub_08074C68: drawn, animationState IdleNorth, ANIM_SLEEP_NOCAP ($73A).
--     sub_08074F2C: the script runs while he sleeps (unk_68 1).
--   * The script's DoPostScriptAction $14 (bit $100000) -> the wake (unk_68 2): sub_08074F44 deletes
--     the bubble, ANIM_WAKEUP_NOCAP ($73B); sub_08074F8C: the keyframe byte 1 -> sync |= 4 (the cover
--     to frame 3); the animation done -> 8 frames IdleSouth ANIM_DEFAULT_NOCAP ($400);
--     sub_08074FEC: animationState = a2, 4 frames; sub_0807501C: ANIM_HOP_NOCAP ($41C), direction
--     from a2, speed 200, zVelocity 2.0, SFX_PLY_JUMP; sub_0807508C: GravityUpdate($2000) +
--     LinearMoveUpdate in the air, ANIM_DEFAULT_NOCAP on the ground, 8 frames, IdleSouth,
--     SFX_PLY_LAND, subAction 1: the script goes on (Wait $1E, sub_08053250, EnablePlayerControl ...).
local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = {}
M.BED_COVER = 0x5B
M.ANIM_SLEEP, M.ANIM_WAKEUP, M.ANIM_DEFAULT, M.ANIM_HOP = 0x73A, 0x73B, 0x400, 0x41C
M.SFX_JUMP, M.SFX_LAND = 0x7C, 0x7D
M.SCRIPTS = { [0x08009B30] = 6, [0x08009E88] = 6 } -- script_PlayerIntro, script_PlayerWakingUpInHyruleCastle: a2
-- round 108: sub_080751E8(1, 2, script): the Inn's rooms (script_PlayerSleepingInn) and Simon's (script_PlayerWakingUpAtSimons):
-- field_0x39 1 -> BED_COVER type 0 (no child) running script_BedAtSimons (frame 0 throughout), the capped animations
-- (ANIM_SLEEP $736, ANIM_WAKEUP $737, ANIM_DEFAULT $100, ANIM_HOP $80C) and PL_NO_CAP cleared on the landing
M.SCRIPTS[0x08010A5C], M.SCRIPTS[0x08011C50] = 2, 2
M.AT_SIMONS = { [0x08010A5C] = true, [0x08011C50] = true }
M.CAP_ANIM = { sleep = 0x736, wakeup = 0x737, default = 0x100, hop = 0x80C }
M.NOCAP_ANIM = { sleep = 0x73A, wakeup = 0x73B, default = 0x400, hop = 0x41C }
local function an(b, k) return (b and b.cap and M.CAP_ANIM or M.NOCAP_ANIM)[k] end

-- the cover objects (BED_COVER types 2 and 4)
local function cover(f, p, ty, prio)
  local O = f:objects()
  local d = O:def(M.BED_COVER, ty)
  local e = { kind = 6, id = M.BED_COVER, form = ty, x = p.x, y = p.y, z = 0, animationState = 0, field80 = 0, field82 = 0,
              interactType = 0, layer = p.layer or 1, bed104 = true }
  e.anim = require("src.zelda.tmc.Anim").new()
  if d then O:dress(e, d, 0) end
  e.staticFrame = ty      -- frameIndex = type
  e.spritePriority = prio -- spritePriority.b0
  e.oamPrio = 3           -- spriteRendering.b3 = 3
  f.entities[#f.entities + 1] = e
  return e
end

function M.start(f, script, x, y)
  local a2 = M.SCRIPTS[script]
  if not a2 then return false end
  local p = f.player
  if x then p.x, p.y = x, y end
  f.intro = nil
  local simons = M.AT_SIMONS[script] -- round 108: sub_080751E8(1, ...)
  f.bed104 = { sub = "sleep", a2 = a2, t = 0, cap = simons }
  p.animationState = 0
  p.scriptAnim = an(f.bed104, "sleep")
  p.hasCap = false
  if simons then
    local c = cover(f, p, 0, 6) -- type 0: script_BedAtSimons keeps frame 0, no child
    c.wakeFrame = 0
    f.bed104.cover = c
  else
  local c = cover(f, p, 2, 6)
  c.coverScript = true -- script_BedInLinksRoom: frame 2, sync 4 -> frame 3
  f.bed104.cover = c
  f.bed104.child = cover(f, p, 4, 7)
  end
  f:bubble(p, 2, -14, -28)
  f:startPlayerScript(script)
  return true
end

-- the script's postScriptActions: bit $100000 (DoPostScriptAction $14) starts the wake
do
  local S = require("src.zelda.tmc.Script")
  if not S.bed104Installed then
    S.bed104Installed = true
    local pa = S.postActions
    S.postActions = function(self, e)
      local a = self.postScriptActions or 0
      if band(a, 0x100000) ~= 0 and e and e.bed104Watch then e.bed104Wake = true end
      return pa(self, e)
    end
  end
end

-- true: the player script must not run this frame (PlayerSleep's unk_68 >= 2)
function M.holdScript(f)
  local b = f.bed104
  return b ~= nil and b.sub ~= "sleep" and b.sub ~= "script"
end

local function gravity(p)
  -- GravityUpdate(kGravityRate): p.cz negative up
  local nz = (p.cz or 0) - (p.czv or 0)
  if nz >= 0 then p.cz, p.czv = 0, 0 return false end
  p.cz, p.czv = nz, (p.czv or 0) - 0.125
  return true
end

local DIRV = { [0] = { 0, -1 }, [2] = { 1, 0 }, [4] = { 0, 1 }, [6] = { -1, 0 } }

-- called every frame from Field:update (before the player script)
function M.update(f)
  local b = f.bed104
  if not b then return false end
  local p = f.player
  p.bed104Watch = true
  local c = b.cover
  if c and not c.deleted and band(require("src.zelda.tmc.Script").active.syncFlags or 0, 4) ~= 0 and b.coverFrame ~= 3 then
    -- script_BedInLinksRoom: WaitForSyncFlagAndClear 4, frame 3
    local S = require("src.zelda.tmc.Script")
    S.active.syncFlags = band(S.active.syncFlags, bit.bnot(4))
    c.staticFrame, b.coverFrame = c.wakeFrame or 3, 3
  end
  if b.sub == "sleep" then
    if p.bed104Wake then
      p.bed104Wake = nil
      b.sub = "wakeup"
      p.bubbleKind = nil -- the sleep bubble deleted
      p.scriptAnim = an(b, "wakeup")
      b.key = nil
    end
  elseif b.sub == "wakeup" then
    local a = p.anim
    if a and band(a.flags or 0, 0x7F) == 1 and b.key ~= a.key then
      b.key = a.key
      local S = require("src.zelda.tmc.Script")
      S.active.syncFlags = bor(S.active.syncFlags or 0, 4)
    end
    if a and a.done and p.animId == an(b, "wakeup") then
      b.sub, b.t = "stand", 8
      p.animationState = 4
      p.scriptAnim = an(b, "default")
    end
  elseif b.sub == "stand" then
    b.t = b.t - 1
    if b.t <= 0 then b.sub, b.t = "turn", 4; p.animationState = b.a2 end
  elseif b.sub == "turn" then
    b.t = b.t - 1
    if b.t <= 0 then
      p.animationState = b.a2
      p.scriptAnim = an(b, "hop")
      b.dir = DIRV[b.a2] or { 0, 1 }
      p.cz, p.czv = 0, 2.0
      b.t, b.sub = 8, "hop"
      f:sound(M.SFX_JUMP)
    end
  elseif b.sub == "hop" then
    if gravity(p) then
      local s = 200 / 256
      p.x, p.y = p.x + b.dir[1] * s, p.y + b.dir[2] * s
    else
      p.scriptAnim = an(b, "default")
      if b.cap then p.hasCap = true end -- round 108: field_0x39 -> PL_NO_CAP cleared
      b.t = b.t - 1
      if b.t <= 0 then
        p.animationState = 4
        b.sub = "script"
        f:sound(M.SFX_LAND)
      end
    end
    p.z = -(p.cz or 0)
  elseif b.sub == "script" then
    if not f.playerScript then
      f.bed104 = nil
      p.bed104Watch = nil
      p.scriptAnim = nil
      p.z, p.cz, p.czv = 0, nil, nil
      p.animId = -1
      -- round 114: the standing animation at once -- a message opened right after the script (the bed rest's Ezlo line,
      -- TEXT_SMITH 9) stops the player update, and animId -1 (sprite $FF) drew no Link until it closed
      if p.setAnim then p:setAnim(p.hasCap == false and 0x400 or 0x100) end
      return false
    end
  end
  return true
end

return M
