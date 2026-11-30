-- Round 104: the Castle Garden ceremony's chest and sword (user report: "the sword in the courtyard
-- isn't in the right spot during the scene where Zelda is abducted, it's in the doorway of the
-- castle").  Round 9 ported the natives that make the objects (Ceremony.lua) but not the objects'
-- own type actions (R10.1i "ceremony visuals: not done"): the chest stayed where the carrying guard
-- stood when it was made (the castle door, (504, 88)), undrawn, and the sword hung over that spot
-- for the whole scene.
--
-- CARTRIDGE BEHAVIOUR (src/object/cutsceneMiscObject.c, ported):
--   * sub_08095244 (script_GuardCarryingChest, the type-0 guard): CUTSCENE_MISC_OBJECT $A, parent =
--     the guard, PositionRelative(+16, -16) (x, y, z, layer), script_CutsceneMiscObjectSwordInChest.
--   * Type10 (the chest): action 0: z = -16, timer 0, InitializeAnimation(3); every frame the script,
--     GetNextFrame, then z == 0 -> parent = NULL (+ SoundReq(230) once); while it has a parent:
--     draw = the parent's draw, x = parent.x + 16, y = parent.y - 16 (it rides on the guard's head
--     until the script's _0807EF3C 0, $20 puts it down: zVelocity 0, gravity $2000, GravityUpdate).
--   * sub_08095330 (the chest's script): CUTSCENE_MISC_OBJECT $B (the sword): child = parent = the
--     chest, CopyPosition, z -16, SortEntityAbove.
--   * Type11 (the sword): action 0: subAction 0, PRIO_NO_BLOCK, InitAnimationForceUpdate(0); flying
--     (subAction 1): BounceUpdate($1800) -- the first touch of the ground (INIT_NEXT / DONE) ends
--     it: subAction 0, SetAffineInfo(.., $C000) -- else SetAffineInfo(.., timer << 8), timer += 10,
--     LinearMoveUpdate; with a child: CopyPosition(child -> sword) (x, y, z, layer);
--     UpdateAnimationSingleFrame; draw = the parent's draw; the parent gone -> deleted.
--   * sub_08095364: the sword flies: frameIndex 2, layer 1, child NULL, subAction 1, z -16,
--     direction 7, zVelocity 3.0, speed $80, InitAnimationForceUpdate(1).
--   * ScriptCommand_0807EF3C on these objects: GravityUpdate with the cartridge's z (negative up).
-- The port keeps the cartridge's z in e.cz (negative up) and draws e.z = -cz.
local bit = require("bit")
local band = bit.band

local M = {}
M.SFX_PUT_DOWN = 230
M.SWORD_BOUNCE = 0x1800 / 0x10000 * 256 / 256 -- Q_8_8(24.0) as px/frame^2: 24/256

local Native = require("src.zelda.tmc.Native")
local N = Native.N
require("src.zelda.tmc.Ceremony") -- the round-9 natives first (wrapped below)

-- GravityUpdate (cz negative up, czv px/frame positive up): false on landing
function M.gravity(e, acc)
  local nz = (e.cz or 0) - (e.czv or 0)
  if nz >= 0 then e.cz, e.czv = 0, 0 return false end
  e.cz, e.czv = nz, (e.czv or 0) - acc
  return true
end
-- BounceUpdate: 2 in the air, 1 bounced (INIT_NEXT), 0 stopped (DONE_ALL)
function M.bounce(e, acc)
  local nz = (e.cz or 0) - (e.czv or 0)
  if nz < 0 then e.cz, e.czv = nz, (e.czv or 0) - acc return 2 end
  e.cz = 0
  local v = -((e.czv or 0) - acc)
  v = v / 2 + v / 8
  if v >= 0.75 then e.czv = v return 1 end
  e.czv = 0
  return 0
end
local function syncZ(e) e.z = -(e.cz or 0) end

-- sub_08095244
N[0x08095244] = function(f, e)
  if (e.form or 0) ~= 0 then return end
  local o = f:spawn({ kind = 6, id = 0x6A, paramA = 0x0A, paramB = 0, x = e.x + 16, y = e.y - 16,
                      paramC = 0x0801183C, pool = 0x4F })
  if o then
    o.parent = e
    o.cer104 = "chest"
    o.layer = e.layer
    o.cz, o.czv = -16, 0 -- Type10 action 0 (it runs before the script on the cartridge)
    -- its definition has draw 0 (the port leaves such objects undressed); Type10 copies the guard's draw
    local O = f:objects()
    local d = O:def(0x6A, 0x0A)
    if d and not o.sprite then O:dress(o, d, 3) end
    o.objAnim = 3        -- InitializeAnimation(3)
    o.literalAnim = true
    o.cerTimer = 0
    o.hidden = e.hidden
    syncZ(o)
  end
end

-- sub_08095330 (e = the chest)
N[0x08095330] = function(f, e)
  local o = f:spawn({ kind = 6, id = 0x6A, paramA = 0x0B, paramB = 0, x = e.x, y = e.y, paramC = 0, pool = 0x0F })
  if o then
    o.parent, o.attach = e, e
    e.child = o
    o.cer104 = "sword"
    o.layer = e.layer
    o.cz, o.czv = -16, 0
    o.objAnim = 0
    o.literalAnim = true
    o.cerSub, o.cerTimer = 0, 0
    o.hidden = e.hidden
    syncZ(o)
  end
end

-- sub_08095364 (e = the chest)
N[0x08095364] = function(f, e)
  local o = e.child
  if o and o.cer104 == "sword" then
    o.layer = 1
    o.attach = nil
    o.cerSub = 1
    o.cz = -16
    o.direction = 7
    o.czv = 3.0
    o.speed = 0x80
    o.objAnim = 1 -- InitAnimationForceUpdate(1)
    syncZ(o)
  end
end

-- ScriptCommand_0807EF3C with the cartridge's z on these objects
local S = require("src.zelda.tmc.Script")
local C = S.commands
if C and not M.installed then
  M.installed = true
  local c78 = C[0x78]
  C[0x78] = function(e, ctx, host)
    if not e.cer104 then return c78(e, ctx, host) end
    local mem = ctx.mem
    if ctx.unk18 == 0 then
      ctx.unk18 = 1
      e.czv = mem:s16(ctx.ip + 2) * 256 / 65536
      ctx.gravity104 = mem:u16(ctx.ip + 4) * 256 / 65536
    end
    local air = M.gravity(e, ctx.gravity104 or 0)
    syncZ(e)
    if air then S.active.commandSize = 0 end
  end

  local CO = require("src.zelda.tmc.CutsceneObj")
  local up0 = CO.update
  CO.update = function(f, e)
    if e.cer104 == "chest" then return M.chest(f, e) end
    if e.cer104 == "sword" then return M.sword(f, e) end
    return up0(f, e)
  end
end

-- Type10's code after the script
function M.chest(f, e)
  if (e.cz or 0) == 0 and e.parent then
    e.parent = nil
    if e.cerTimer == 0 then e.cerTimer = 1; f:sound(M.SFX_PUT_DOWN) end
  end
  local p = e.parent
  if p then
    e.hidden = p.hidden or p.deleted or nil
    e.x, e.y = p.x + 16, p.y - 16
  end
  syncZ(e)
end

-- Type11
function M.sword(f, e)
  if (e.cerSub or 0) ~= 0 then
    if M.bounce(e, 24 / 256) <= 1 then
      e.cerSub = 0
      e.affine = { r = 0xC000, s = 1 }
    else
      e.affine = { r = band(e.cerTimer or 0, 0xFF) * 256, s = 1 }
      e.cerTimer = band((e.cerTimer or 0) + 10, 0xFF)
      S.moveAngle(e, e.speed or 0x80, (e.direction or 0) * 8)
    end
  end
  local c = e.attach
  if c then
    e.x, e.y, e.cz, e.layer = c.x, c.y, c.cz or 0, c.layer
  end
  syncZ(e)
  if not e.script then e.anim:update(1) end
  local p = e.parent
  if p then
    e.hidden = p.hidden
    if p.deleted then e.deleted = true end
  else
    e.deleted = true
  end
end

return M
