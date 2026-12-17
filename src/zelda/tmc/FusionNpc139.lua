-- Round 139: the fuser's own animation in the Kinstone fusion window (src/menu/kinstoneMenu.c
-- KinstoneMenu_080A4528, src/npc/fusionMenuNPC.c, the NPCs' *_Fusion functions in src/npc/*.c).
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * KinstoneMenu_Type0 makes a copy of the fuser: CreateNPC(id, type, type2), NPCInit, subtimer = the
--     NPC id, id = FUSION_MENU_NPC ($56), at ($CC, $60), drawn.  Each frame FusionMenuNPC runs
--     gNPCFunctions[subtimer][2] -- the NPC's own _Fusion function.
--   * Most of them: action 0 -> InitAnimationForceUpdate(this, n), else UpdateAnimationSingleFrame.  The n per
--     NPC (CODE CONSTANTS from the decomp's source, not ROM data): Gentari 10, Postman 2, Brocco 2 (y - 4),
--     Pina 2 (y - 4), Din / Nayru / Farore 6, Malon $C, Ghost Brothers 2, King Daltus 6, Minister Potho 6,
--     Cat 5, Goron 2, Librari 9, Dampe 2, Gina 2, Gregal 6, Mayor Hagen 8, Cucco 1.
--   * TingleSiblings_Fusion: animation 10 for Tingle (type 0), 6 for his siblings, then sub_08064EE8 --
--     UpdateAnimationSingleFrame, and the frame byte's low nibble (cleared once read): 1 -> FX_CONFETTI,
--     2 -> FX_CONFETTI flipped (spriteSettings.flipX), 3 -> FX_CONFETTI_LARGE, CreateFx(this, fx, 0) at the
--     copy (type2 0: the effect's own sound plays, Fx138).
-- Before round 139 the window showed the field entity's current frame (the standing pose); Tingle's dance and
-- his confetti never appeared.
-- NOT COVERED (kept as before: the field frame): the _Fusion functions that load extra sprite data, run heads or
-- extra frame checks (Smith, Farmers, Blade Brothers, Townsperson, Kid, Forest / Town / Mountain Minish,
-- Sitting Person, Sturgeon, Talon, Mutoh, Carpenter, Castor Wilds statue, Melari, Percy, Mama, Teachers,
-- Wind Tribespeople, NPC 4E, Hurdy-Gurdy Man).
-- Wraps KinstoneMenu.update / .draw at require time (listed in R27A.MODULES); M.OFF = the old picture.
local bit = require("bit")
local band = bit.band

local M = {}
M.OFF = false

M.NPC_KIND = 7
M.TINGLE_SIBLINGS = 0x1B
M.SPECIAL_FX, M.FX_CONFETTI, M.FX_CONFETTI_LARGE = 0x0F, 0x29, 0x2A
M.X, M.Y = 0xCC, 0x60
-- npc id -> { animation, y offset } (code constants, see above)
M.ANIM = {
  [0x01] = { 10 }, [0x04] = { 2 }, [0x12] = { 2, -4 }, [0x14] = { 2, -4 }, [0x17] = { 6 }, [0x18] = { 6 },
  [0x19] = { 6 }, [0x1E] = { 0xC }, [0x21] = { 2 }, [0x24] = { 6 }, [0x25] = { 6 }, [0x2C] = { 5 },
  [0x32] = { 2 }, [0x39] = { 9 }, [0x40] = { 2 }, [0x43] = { 2 }, [0x4A] = { 6 }, [0x4B] = { 8 }, [0x54] = { 1 },
}
M.stats = { started = 0, confetti = 0 }

-- the animation the copy plays (nil = not covered)
function M.animFor(e)
  if not e or e.kind ~= M.NPC_KIND then return nil end
  if e.id == M.TINGLE_SIBLINGS then return ((e.form or 0) == 0) and 10 or 6, 0 end
  local r = M.ANIM[e.id or -1]
  if r then return r[1], r[2] or 0 end
  return nil
end

-- the effect for a frame-byte nibble (sub_08064EE8)
function M.fxFor(nib)
  if nib == 0 then return nil end
  return (nib == 3) and M.FX_CONFETTI_LARGE or M.FX_CONFETTI, nib == 2
end

-- KinstoneMenu_080A4528: the copy
function M.start(km)
  local e = km.opts and km.opts.entity
  local idx, dy = M.animFor(e)
  if not idx or not e.sprite then return nil end
  local A = km.A or (km.field and km.field.assets)
  local spr = A and A:sprite(e.sprite)
  if not (spr and spr.anims and spr.anims[idx]) then return nil end
  local Anim = require("src.zelda.tmc.Anim")
  local c = { src = e, kind = e.kind, id = e.id, form = e.form, sprite = e.sprite, palette = e.palette, gfx = e.gfx,
              def = e.def, x = M.X, y = M.Y + dy, anim = Anim.new(), fx = {} }
  c.anim:set(spr, idx, true) -- InitAnimationForceUpdate
  M.stats.started = M.stats.started + 1
  return c
end

local function newFx(km, c, t, flip)
  local f = km.field
  local O = f and f._objects
  local d = O and O:def(M.SPECIAL_FX, t)
  if not d then return end
  local Anim = require("src.zelda.tmc.Anim")
  local x = { kind = 6, id = M.SPECIAL_FX, form = t, x = c.x, y = c.y, z = 0, fx = true, animationState = 0,
              field82 = 0, interactType = 0, anim = Anim.new(), flip139 = flip }
  O:dress(x, d, t)
  x.objAnim = require("src.zelda.tmc.Fx136").anim(M.SPECIAL_FX, t)
  require("src.zelda.tmc.Fx137").init(f, x, M.SPECIAL_FX, t) -- (Fx138: the row's sound)
  local spr = f.assets:sprite(x.sprite)
  if spr then x.anim:set(spr, x.objAnim or t, true) end
  c.fx[#c.fx + 1] = x
  M.stats.confetti = M.stats.confetti + 1
end

-- FusionMenuNPC each frame
function M.tick(km)
  local c = km.npc139
  if not c then return end
  c.anim:update(1) -- UpdateAnimationSingleFrame
  if c.id == M.TINGLE_SIBLINGS then
    local nib = band(c.anim.flags or 0, 0xF)
    if nib ~= 0 then
      c.anim.flags = c.anim.flags - nib -- this->frame ^= nibble
      local t, flip = M.fxFor(nib)
      newFx(km, c, t, flip)
    end
  end
  local keep = {}
  for _, x in ipairs(c.fx) do
    if not x.deleted then
      local ok, handled = pcall(require("src.zelda.tmc.Fx137").tick, km.field, x)
      if not (ok and handled) then
        x.anim:update(1)
        if x.anim.done then x.deleted = true end
      end
    end
    if not x.deleted then keep[#keep + 1] = x end
  end
  c.fx = keep
end

local function drawOne(km, g, e, frame, flip)
  if not frame or frame == 0xFF then return end
  local img, ox, oy = km.A:spriteFrame(e.sprite, frame, e.palette, "e" .. tostring(e.def and e.def.palette) .. ":" .. tostring(e.kind), e.gfx)
  if not img then return end
  local x, y = math.floor(e.x), math.floor(e.y - (e.z or 0))
  if flip then g.draw(img, x - ox, y + oy, 0, -1, 1) else g.draw(img, x + ox, y + oy) end
end

function M.install()
  local KM = require("src.zelda.tmc.KinstoneMenu")
  if KM._fusion139 then return end
  KM._fusion139 = true
  local update0, draw0 = KM.update, KM.draw
  KM.update = function(self, input, ...)
    if not M.OFF then
      if self.npc139 == nil then self.npc139 = M.start(self) or false -- action 0: InitAnimationForceUpdate only
      elseif self.npc139 then M.tick(self) end
    end
    return update0(self, input, ...)
  end
  KM.draw = function(self, ...)
    local c = (not M.OFF) and self.npc139
    if not c then return draw0(self, ...) end
    -- the copy's frame in place of the field entity's
    local e0 = self.opts.entity
    local flip = c.anim:hflip()
    -- under the white fade the window draws the copy itself (no flip there), so it fades with the rest
    self.opts.entity = self.fade and { sprite = c.sprite, staticFrame = c.anim.frame or 0xFF, palette = c.palette,
                                       def = c.def, kind = c.kind, gfx = c.gfx } or nil
    local r = draw0(self, ...)
    self.opts.entity = e0
    local g = love.graphics
    if not self.fade then
      g.setColor(1, 1, 1, 1)
      drawOne(self, g, c, c.anim.frame, flip)
      for _, x in ipairs(c.fx) do drawOne(self, g, x, x.anim.frame, x.flip139) end
    end
    return r
  end
end

M.install()
return M
