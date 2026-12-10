-- Round 104: BUSINESS_SCRUB_PROLOGUE (enemy $5B, src/enemy/businessScrubPrologue.c), the shield
-- lesson outside the castle (North Hyrule Field $03:06, progress 1, not SOUGEN_06_AKINDO).
--
-- Why: gate101 made the field load the cartridge's sub_StateChange_HyruleField_OutsideCastle list
-- gUnk_080F7D70 (two CUTSCENE_ORCHESTRATORs, Zelda's script_ZeldaIntroBusinessScrub, this enemy).
-- The enemy was never ported, so script_080157AC waited for ever on sync $20 (the scrub's first nut)
-- with Link idle: a new game could no longer reach the castle garden.
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * Action0 sub_08045C3C: home = (x, y), direction $10, action 5, timer 120, drawn, animation
--     (direction >> 3) | gUnk_080D1A38[n] = {0, 4, 8, 12, 16, 20}, script_BusinessScrubIntro; its
--     child CUTSCENE_MISC_OBJECT $19 (the leaves in the ground) is drawn while the scrub is not.
--   * Action5 sub_08045EC8: ExecuteScriptAndHandleAnimation (the script runs only in this action).
--   * Action7 sub_08045EDC: the shake (sub_0804604C: spriteOffsetY = gUnk_080D1A3E[timer] for the
--     last 16 frames), on the frame bit a CUTSCENE_MISC_OBJECT $1A at the scrub running
--     script_08015B14 (sub_080954AC; MoveTo $248,$218, sync $20), SFX_18D; animation done -> action 5.
--   * Action6 sub_08045ED4 = sub_08045FA0: under the ground (action 1, collision off, home position).
--   * Action1 sub_08045CA4: hidden; timer, then Link inside $50 but not inside $20 (sub_08045F54) ->
--     sub_08045FF0 (action 3, collision on, animation 1).
--   * Action3 sub_08045CE0: as the field scrub but always facing south (sub_08045F98: direction $10):
--     60 frames, the shake, the DEKU_SEED_PROJECTILE on the frame bit, back, 80 frames; Link out of
--     $50 / $58 (or inside $20) -> under the ground.
--   * OnCollision: its own seed bounced back (contact $42) -> action 4, timer 40, collision off,
--     animation 4, FX_BUSH (z -8), SFX_EM_DEKUSCRUB_HIT.  Action4 sub_08045E14: animation 4 then 5,
--     then action 5 (animation 0) with FX_STARS (z -12): the script goes on (SetRoomFlag 0 ...).
--   * sub_08046078 (the script's end): five FX_DEATH at gUnk_080D1A4E, SFX_16E, RestorePrevTileEntity
--     on (34 / 35 / 37 / 38 / 39, 30) (the TILE_TYPE_372 the room code set), FX_BIG_EXPLOSION2 at the
--     scrub, SFX_184.
-- SIMPLIFIED: gPlayerState.field_0x27[0] = $FF (written every frame of action 4) is not modelled.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift
local Anim = require("src.zelda.tmc.Anim")
local Assets = require("src.zelda.tmc.Assets")
local BS = require("src.zelda.tmc.BusinessScrub")

local M = {}
M.ID = 0x5B
M.ANIM = { [0] = 0, 4, 8, 12, 16, 20 }                         -- gUnk_080D1A38
M.SHAKE = { [0] = 0, -1, -2, -3, -4, -5, -6, -7, -7, -6, -5, -4, -3, -2, -1, 0 } -- gUnk_080D1A3E
M.DEATH_FX = { { 0x228, 0x1E8 }, { 0x238, 0x1E8 }, { 0x258, 0x1E8 }, { 0x268, 0x1E8 }, { 0x278, 0x1E8 } } -- gUnk_080D1A4E
M.TILES = { 34, 35, 37, 38, 39 } -- row 30, layer 1 (TILE_POS 0x7A2 .. 0x7A7)
-- script_BusinessScrubIntro = $08015AC4 (data/scripts.s: it ends right before script_08015B14; 40 halfwords)
local SCRIPT_INTRO, SCRIPT_NUT = 0x08015AC4, 0x08015B14
local SFX_HIT, SFX_18D, SFX_16E, SFX_184 = 0x1BB, 0x18D, 0x16E, 0x184
local FX_DEATH, FX_BUSH, FX_STARS, FX_BIG_EXPLOSION2 = 0x02, 0x03, 0x1C, 0x43

local Impl = {}
Impl.__index = Impl
M.Impl = Impl

function M.new(field, enemies)
  return setmetatable({ field = field, en = enemies, A = field.assets, bs = BS.new(field, enemies) }, Impl)
end

function Impl:anim(e, n)
  local idx = bor(rshift(e.direction, 3), M.ANIM[n])
  e.animIndex = idx
  e.anim:set(self.A:sprite(e.sprite), idx, true)
end

-- sub_08045F54: Link inside r of it (r = $50, $58 with arg 1, none with arg 2) and not inside $20
function M.inRange(e, p, mode)
  local dx, dy = math.abs(p.x - e.x), math.abs(p.y - e.y)
  if dx < 0x20 and dy < 0x20 then return false end
  if mode == 2 then return true end
  local r = mode ~= 0 and 0x58 or 0x50
  return dx < r and dy < r
end

-- sub_08045FA0: under the ground
function Impl:hide(e)
  e.action = 1
  e.collide = false
  e.drawn = false
  e.x, e.y = e.homeX, e.homeY
  e.spriteOY = 0
  self:anim(e, 0)
end

-- sub_08045FF0: out, facing south
function Impl:popOut(e)
  e.action = 3
  e.collide = true
  e.drawn = true
  e.direction = 0x10
  self:anim(e, 1)
end

-- sub_0804604C
local function shake(e)
  if e.timer ~= 0 then
    e.timer = e.timer - 1
    if e.timer <= 15 then e.spriteOY = M.SHAKE[e.timer] end
  end
end

function Impl:spawn(dat, def)
  local f = self.field
  if not def then return nil end
  local e = {
    kind = 3, id = dat.id, form = dat.paramA or 0, x = dat.x, y = dat.y, z = 0, boss = true, enemy = true, impl = self,
    prologue = true, hitType = def.damageType or 1, hitbox = def.hitbox or { x = 0, y = 0, w = 6, h = 6 },
    def = def, health = def.health or 1, anim = Anim.new(), literalAnim = true, field80 = 0, field82 = 0,
    interactType = 0, action = 0, subAction = 0, timer = 0, subtimer = 0, iframes = 0, direction = 0x10,
    animationState = 0, homeX = dat.x, homeY = dat.y, layer = 1, spriteOY = 0, drawn = true,
    sprite = def.sprite, gfx = Assets.gfxSource("enemy", def.gfx),
    palette = self.A:objPalette(def.palette, f.room.atlas and f.room.atlas.palettes),
  }
  return e
end

function Impl:runScript(e)
  local f = self.field
  if not e.scr then return end
  e.scr:run(e, f)
  e.scr:postActions(e)
  if e.deleted then return end
  -- sub_0807DE80
  local idx = e.field80 or 0
  if idx < 8 then idx = band(idx, 0xFC) + rshift(e.animationState or 0, 1) end
  if idx ~= e.animIndex then e.animIndex = idx; e.anim:set(self.A:sprite(e.sprite), idx, true) end
  e.anim:update(band(e.field82 or 0, 4) ~= 0 and 2 or 1)
end

function Impl:update(e)
  local f = self.field
  local p = f.player
  if e.iframes > 0 then e.iframes = e.iframes - 1 end
  if e.action ~= 4 then e.drawn = true end -- OnTick: spriteSettings.draw = 1
  local a = e.action
  if a == 0 then
    -- sub_08045C3C
    e.subtimer = 0
    e.homeX, e.homeY = e.x, e.y
    e.animationState, e.direction, e.action, e.timer = 0, 0x10, 5, 120
    e.drawn = true
    self:anim(e, 0)
    local S = require("src.zelda.tmc.Script")
    local ip = M.introScript(f)
    if ip and f.mem and f.mem:valid(ip) then e.scr = S.new(f.mem, ip) end
  elseif a == 5 then
    self:runScript(e)
  elseif a == 7 then
    if e.subAction == 0 then
      e.subAction, e.timer, e.subtimer = 1, 32, 0
      e.direction = 0x10
      self:anim(e, 2)
    end
    e.anim:update(1)
    shake(e)
    if band(e.anim.flags or 0, 1) ~= 0 and e._nutKey ~= e.anim.key then
      e._nutKey = e.anim.key
      M.nut(f, e)
      f:sound(SFX_18D)
    elseif e.anim.done then
      e.action, e.subAction = 5, 0
      self:anim(e, 1)
    end
  elseif a == 6 then
    self:hide(e)
  elseif a == 1 then
    e.drawn = false
    if e.timer ~= 0 then e.timer = e.timer - 1
    elseif M.inRange(e, p, 0) then
      self:popOut(e)
      e.subAction, e.subtimer = 0, 1
    end
  elseif a == 3 then
    e.anim:update(1)
    local r6 = 1
    local s = e.subAction
    if s == 0 then
      if e.anim.done then e.subAction, e.timer, e.subtimer = 1, 60, 16; e.direction = 0x10; self:anim(e, 1) end
    elseif s == 1 then
      e.timer = e.timer - 1
      if e.timer == 0 then e.subAction, e.timer, e.subtimer = 2, 32, 0; e.direction = 0x10; self:anim(e, 2) end
    elseif s == 2 then
      shake(e)
      if band(e.anim.flags or 0, 1) ~= 0 and e._seedKey ~= e.anim.key then
        e._seedKey = e.anim.key
        self.bs:seed(e)
        e.subAction = 3
      end
    elseif s == 3 then
      r6 = 2
      e._seedKey = nil
      if e.anim.done then e.subAction, e.timer = 4, 80; self:anim(e, 1) end
    elseif s == 4 then
      r6 = 2
      e.timer = e.timer - 1
      if e.timer == 0 then
        if M.inRange(e, p, 0) then e.subAction, e.timer, e.subtimer = 1, 60, 16; e.direction = 0x10
        else self:hide(e); e.timer, e.subtimer = 80, 0 end
      end
    end
    if e.action == 3 and not M.inRange(e, p, r6) then
      self:hide(e)
      e.subAction, e.timer, e.subtimer = 0, 0, 0
    end
  elseif a == 4 then
    if e.subAction == 0 then
      if e.timer == 0 then
        if e.anim.done then e.subAction = 1; e.direction = 0x10; self:anim(e, 5) end
      else e.timer = e.timer - 1 end
    elseif e.anim.done then
      e.action, e.subAction = 5, 0
      self:anim(e, 0)
      f:addFx(e.x, e.y - 12, 0x0F, FX_STARS)
    end
    e.anim:update(1)
  end
end

-- OnCollision with its own seed bounced back (BusinessScrub.updateSeed calls BS.onCollision)
function M.onSeed(f, e)
  local self = e.impl
  e.action, e.subAction, e.timer = 4, 0, 40
  e.collide = false
  self:anim(e, 4)
  f:addFx(e.x, e.y - 8, 0x0F, FX_BUSH)
  f:sound(SFX_HIT)
end

-- sub_080954AC: CUTSCENE_MISC_OBJECT $1A (Type12: z -16) running script_08015B14
function M.nut(f, e)
  local o = f:spawn({ kind = 6, id = 0x6A, paramA = 0x1A, paramB = 0, x = e.x, y = e.y, paramC = SCRIPT_NUT, pool = 0x4F })
  if o then o.z = 16 end
  return o
end

M.SCRIPT_INTRO, M.SCRIPT_NUT = SCRIPT_INTRO, SCRIPT_NUT
function M.introScript(f) return SCRIPT_INTRO end

function Impl:swordHit(e, box) return false end

function Impl:draw(e, camX, camY)
  if e.drawn == false then
    -- CUTSCENE_MISC_OBJECT $19: the leaves (sprite $A7 at vram $E8, palette 2) while the scrub is not drawn
    local img, ox, oy = self.A:spriteFrame(0xA7, 0, self.A:objPalette(2), "scrub104h", { vram = 0xE8 })
    if img then love.graphics.draw(img, math.floor(e.homeX - camX + ox), math.floor(e.homeY - camY + oy)) end
    return
  end
  local frame = e.anim.frame
  if not e.sprite or not frame or frame == 0xFF then return end
  local img, ox, oy = self.A:spriteFrame(e.sprite, frame, e.palette, "scrub104", e.gfx)
  if not img then return end
  local x, y = math.floor(e.x - camX), math.floor(e.y - camY - (e.z or 0) + (e.spriteOY or 0))
  if e.anim:hflip() then love.graphics.draw(img, x - ox, y + oy, 0, -1, 1)
  else love.graphics.draw(img, x + ox, y + oy) end
end

-- ------------------------------------------------------------------ hooks
function M.spawnEnemy(E, dat, def)
  if dat.id ~= M.ID then return nil end
  return M.new(E.field, E):spawn(dat, def) or false
end

-- the seed's hit on its scrub
if not BS.scrub104Installed then
  BS.scrub104Installed = true
  local on0 = BS.onCollision
  BS.onCollision = function(f, e)
    if e.prologue then return M.onSeed(f, e) end
    return on0(f, e)
  end
end

-- sub_08046078
local N = require("src.zelda.tmc.Native").N
N[0x08046078] = function(f, e)
  for _, q in ipairs(M.DEATH_FX) do require("src.zelda.tmc.Fx138").quietFx(f, q[1], q[2], FX_DEATH) end -- round 138: businessScrubPrologue.c CreateFx(.., $40)
  f:sound(SFX_16E)
  local saved = f.room and f.room.scrub104
  if saved then for _, x in ipairs(M.TILES) do if saved[x] then f.room:setTile(1, x, 30, saved[x]) end end end
  require("src.zelda.tmc.Fx138").quietFx(f, e.x, e.y, FX_BIG_EXPLOSION2) -- round 138: businessScrubPrologue.c CreateFx(.., $40)
  f:sound(SFX_184)
end

-- the tiles under the room code's TILE_TYPE_372 (kept for RestorePrevTileEntity)
do
  local G = require("src.zelda.tmc.Gate101")
  if G.rooms and not G.scrub104Installed then
    G.scrub104Installed = true
    local fn = G.rooms[0x0306]
    if fn then
      G.rooms[0x0306] = function(f)
        local r = f.room
        local saved = {}
        for _, x in ipairs(M.TILES) do saved[x] = r.maps.bottom[30 * r.tw + x] end
        fn(f)
        r.scrub104 = saved
      end
    end
  end
end

return M
