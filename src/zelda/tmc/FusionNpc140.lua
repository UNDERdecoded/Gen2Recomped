-- Round 140: the Kinstone window's fuser for the NPCs FusionNpc139 left out -- the ones whose _Fusion function loads
-- extra sprite data (LoadExtraSpriteData: a body + head drawn from parts) and the Blade Brothers' splash.
--
-- CARTRIDGE BEHAVIOUR (ported; src/npc/*.c *_Fusion, src/npc/fusionMenuNPC.c):
--   * FusionMenuNPC runs gNPCFunctions[id][2] (the _Fusion function) and FusionMenuNPC_Head runs gNPCFunctions[id][1]
--     (the NPC's _Head) every frame on the copy KinstoneMenu_080A4528 made at ($CC, $60).
--   * The part NPCs' _Fusion: action 0 -> LoadExtraSpriteData(list), draw, InitializeAnimation / InitAnimationForce-
--     Update(n); then GetNextFrame / UpdateAnimationSingleFrame.  The list is the same one the field entity loads
--     (NpcParts.SPEC[id].load); the _Head picks the part frames from the animation bytes (NpcParts.SPEC[id].head).
--     n per NPC (CODE CONSTANTS from the decomp's source, not ROM data): Smith 6, Farmers 3 (flipX 0), Townsperson 6
--     (sub_08061CB4: the held keyframe's length, NpcParts' hold), Kid 6 ($16 for type 6, y - 8), Forest / Town /
--     Mountain Minish 6, Talon 6, Carpenter type * 8 + 2, Mutoh 2, Sturgeon 6, Melari 6, Percy 2, Mama 2 (y - 4),
--     Teachers 2, Wind Tribespeople 6, Hurdy-Gurdy Man 10, Dog $23 (sub_08069EF0: the list and the head base).
--   * BladeBrothers_Fusion: animation 4, no parts; a frame byte with bit 0 -> the bit cleared, sub_08068BEC: CreateFx
--     (FX_WHITE_SPLASH $44, type2 0) 16 px above, SoundReq(SFX_FA).
-- NOT COVERED (the field frame as before): Sitting Person (sub_08096208 is asm, not traced), the Castor Wilds statue
-- (ChangeObjPalette $17B), NPC 4E (per-type helpers), Gorman (no _Fusion in the list).
-- Wraps FusionNpc139.start / .tick and KinstoneMenu.draw at require time (R27A.MODULES, after FusionNpc139).
-- M.OFF = round 139's picture for these NPCs.
local bit = require("bit")
local band = bit.band

local M = {}
M.OFF = false

M.BLADE_BROTHERS, M.FX_WHITE_SPLASH, M.SFX_SPLASH = 0x30, 0x44, 0xFA
M.SPECIAL_FX = 0x0F
M.ROM_BASE = 0x8000000 -- a list pointer below the cartridge space = no list
-- npc id -> function(e) -> animation, y offset, flipX cleared  (code constants, see above)
local function k(n, dy, noflip) return function() return n, dy or 0, noflip end end
M.PARTS = {
  [0x22] = k(6),                     -- Smith
  [0x3E] = k(3, 0, true),            -- Farmers
  [0x06] = k(6),                     -- Townsperson
  [0x07] = function(e) return ((e.form or 0) == 6) and 0x16 or 6, -8 end, -- Kid
  [0x03] = k(6), [0x38] = k(6), [0x2D] = k(6), -- Forest / Town / Mountain Minish
  [0x1D] = k(6),                     -- Talon
  [0x2A] = function(e) return (e.form or 0) * 8 + 2, 0 end, -- Carpenter
  [0x29] = k(2),                     -- Mutoh
  [0x1A] = k(6),                     -- Sturgeon
  [0x2F] = k(6),                     -- Melari
  [0x3A] = k(2),                     -- Percy
  [0x46] = k(2, -4),                 -- Mama
  [0x48] = k(2),                     -- Teachers
  [0x49] = k(6),                     -- Wind Tribespeople
  [0x53] = k(10),                    -- Hurdy-Gurdy Man
  [0x35] = k(0x23),                  -- Dog
}
M.stats = { parts = 0, splash = 0 }

local function M139() return require("src.zelda.tmc.FusionNpc139") end
local function Parts() return require("src.zelda.tmc.NpcParts") end

-- the copy for a part NPC (or the Blade Brothers); nil = not covered here
function M.start(km)
  local e = km.opts and km.opts.entity
  if M.OFF or not e or e.kind ~= 7 or not e.sprite then return nil end
  local A = km.A or (km.field and km.field.assets)
  if not A then return nil end
  local Anim = require("src.zelda.tmc.Anim")
  local spr = A:sprite(e.sprite)
  if e.id == M.BLADE_BROTHERS then
    if not (spr and spr.anims and spr.anims[4]) then return nil end
    local c = { src = e, kind = e.kind, id = e.id, form = e.form, sprite = e.sprite, palette = e.palette, gfx = e.gfx,
                def = e.def, x = M139().X, y = M139().Y, anim = Anim.new(), fx = {}, animIndex = 4 }
    c.anim:set(spr, 4, true)
    return c
  end
  local fn = M.PARTS[e.id or -1]
  local spec = Parts().SPEC[e.id or -1]
  if not (fn and spec) then return nil end
  local R = Parts().readers(A)
  if not R then return nil end
  local idx, dy = fn(e)
  if not (spr and spr.anims and spr.anims[idx]) then return nil end
  local c = { src = e, kind = e.kind, id = e.id, form = e.form, sprite = e.sprite, palette = e.palette, gfx = e.gfx,
              def = e.def, x = M139().X, y = M139().Y + dy, anim = Anim.new(), fx = {}, animIndex = idx }
  local addr = spec.load(c, R) -- LoadExtraSpriteData(list)
  if not addr or addr < M.ROM_BASE then return nil end
  local parts = Parts().load(R, addr)
  if #parts == 0 then return nil end
  c.parts, c.partSpec = parts, spec
  c.anim:set(spr, idx, true)
  spec.head(c, R) -- FusionMenuNPC_Head on the first frame
  M.stats.parts = M.stats.parts + 1
  return c
end

local function splash(km, c)
  local f = km.field
  local O = f and f._objects
  local d = O and O:def(M.SPECIAL_FX, M.FX_WHITE_SPLASH)
  M.stats.splash = M.stats.splash + 1
  if f and f.sound then f:sound(M.SFX_SPLASH) end -- SoundReq(SFX_FA)
  if not d then return end
  local Anim = require("src.zelda.tmc.Anim")
  local x = { kind = 6, id = M.SPECIAL_FX, form = M.FX_WHITE_SPLASH, x = c.x, y = c.y - 16, z = 0, fx = true,
              animationState = 0, field82 = 0, interactType = 0, anim = Anim.new(), spritePriority = 1 }
  O:dress(x, d, M.FX_WHITE_SPLASH)
  x.objAnim = require("src.zelda.tmc.Fx136").anim(M.SPECIAL_FX, M.FX_WHITE_SPLASH)
  require("src.zelda.tmc.Fx137").init(f, x, M.SPECIAL_FX, M.FX_WHITE_SPLASH) -- (Fx138: the row's own sound)
  local spr = f.assets:sprite(x.sprite)
  if spr then x.anim:set(spr, x.objAnim or M.FX_WHITE_SPLASH, true) end
  c.fx[#c.fx + 1] = x
end

-- after FusionNpc139.tick (the animation stepped): the _Head, the hold, the Blade Brothers' splash
function M.afterTick(km, c)
  if not c then return end
  if c.parts then
    local R = Parts().readers(km.field.assets)
    if R then
      if c.partSpec.hold and c.anim.timer == 0xFF then c.anim.timer = c.partSpec.hold(c, R) end
      c.partSpec.head(c, R)
    end
  elseif c.id == M.BLADE_BROTHERS then
    local fl = c.anim.flags or 0
    if band(fl, 1) ~= 0 then
      c.anim.flags = fl - 1 -- this->frame &= $FE
      splash(km, c)
    end
  end
end

function M.install()
  local F = M139()
  if F._fusion140 then return end
  F._fusion140 = true
  local start0, tick0 = F.start, F.tick
  F.start = function(km)
    local c = start0(km)
    if c or M.OFF then return c end
    return M.start(km)
  end
  F.tick = function(km)
    tick0(km)
    if not M.OFF then M.afterTick(km, km.npc139) end
  end
  local KM = require("src.zelda.tmc.KinstoneMenu")
  local draw1 = KM.draw -- FusionNpc139's wrapper
  KM.draw = function(self, ...)
    local c = self.npc139
    if M.OFF or not (c and c.parts) then return draw1(self, ...) end
    -- the window without its fuser picture, then the copy's parts (NpcParts.draw, as the field draws them)
    local e0 = self.opts.entity
    self.npc139, self.opts.entity = false, nil
    local r = draw1(self, ...)
    self.npc139, self.opts.entity = c, e0
    local g = love.graphics
    g.setColor(1, 1, 1, 1)
    Parts().draw(self.field, c, math.floor(c.x), math.floor(c.y), c.anim:hflip())
    if self.fade then -- the white fade over the copy too
      g.setColor(1, 1, 1, math.min(1, self.fade / 256))
      g.rectangle("fill", 0, 0, 240, 160)
      g.setColor(1, 1, 1, 1)
    end
    return r
  end
end

M.install()
return M
