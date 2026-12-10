-- Round 109: BIG_GORON ($4C, src/npc/bigGoron.c), the Veil Falls top's room code and the Mirror Shield trade.
--
-- Before this round the Veil Falls top ($1A:00) spawned the Biggoron's entities with no code: the import dropped his
-- NPC definition (ExtractR109.lua), so nothing of him was drawn, his parts never moved and the trade's natives
-- (sub_0806D5D4 / D600 / D620, the parts' sub_0806D6D0 .. D788, the flying shield's sub_0806D7C4 / D804) were missing.
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * sub_StateChange_VeilFallsTop_Main: LoadStaticBackground(2) (the same STATIC_BACKGROUND_MANAGER as the room's
--     list 1) and sub_0806D0B0(0): gMapTop.bgSettings = 0 -- the room's top layer is not shown, BG1 becomes the
--     Biggoron's layer (control $1D47: priority 3, characters at $4000, 4bpp), cleared until his body draws into it.
--   * BigGoron type 0 (the body, sub_0806CF30): on init sub_0806D0B0(self): LoadGfxGroup($30) puts a 64 x 32 map in
--     gMapDataTopSpecial, sub_0806D110 lays it out as two 32-column halves of a 128-wide buffer; every frame
--     sub_0806D164 copies the 32 columns under the camera (bg1 xOffset = scroll_x - x + $A0, yOffset = scroll_y - y +
--     $B0) and window 1 limits BG1 to that 256-line band: the picture sits at (x - $A0, y - $B0), 512 x 256, over BG3
--     and under BG2 (the cliff).  subAction 0 / 1: every 4th frame one pixel towards Link's x, at most 32 from the
--     spawn x; 2 (the hiding Biggoron): u8 timer, at 0 a random goronSounds[r % 4] and timer = (r & 7) * 16 + 128.
--   * type 1 (eyes, OBJ priority 3, b0 7, frame 0): blink -- timer 30, at 0 timer = (Random & $7F) + 48 and frame 1
--     for 8 frames; subAction 1: frame 1; 2: not drawn.  Type 2 (mouth, frame 2): makes type 3 (child = the mouth);
--     subAction 0 / 1: frame 2 with no message, else 2 <-> 3 every 8 frames; 2: 2 <-> 3 always; 3: frame 4; 4: frame 2.
--     Type 3 (b0 6, frame 5) is drawn only while the mouth shows frame 4.  All follow the body's position.
--   * type 4 (the talk box): gHitbox_3 (gNPCHitboxes[4]), x = the body's x, script_BigGoron3.
--   * types 5 / 10 (the hands, 10 flipped): frame 6, four fingers (types 6 .. 9, sorted above, same position); every
--     2nd frame Link in (x - $20, y, $40, $40) lifts the hand (spriteOffsetY down to -8), else it sinks back to 0.
--     A finger (k = type - 6): base = gUnk_08114100[k] + 6; with subAction != 0 or Link in (x - $10 k + $C, y, $18,
--     $40) it counts up to base + 2 every 8 frames, else back to base; it copies the hand's position / offsets /
--     priority.
--   * natives: sub_0806D5D4 (InitBiggoronTimer: 36000; the Shield off its button, inventory 0), sub_0806D600
--     (condition = biggoron_timer == 0), sub_0806D620 (Shield 0, InitItemGetSequence(MIRROR_SHIELD)), sub_0806D67C
--     (11 FX_WHITE_PUFFs, gUnk_08114104, speed $100), sub_0806D6D0 / D70C / D74C / D788 (the eyes' / mouth's
--     subActions), sub_0806D7C4 / D804 (the flying shield's start + LookAt), sub_0806D0F8.  Fixed in Rooms108:
--     sub_0806D640 only resets interactType (it also cleared `talkable`: the Biggoron answered once a visit) and
--     sub_0806D660 / 66C set the OAM priority (spriteOrientation.flipY), not a vertical flip.
--   * BiggoronTimerHandler (UpdateTimerCallbacks, every field frame): counts down outside AREA_VEIL_FALLS_TOP.
--   * CUTSCENE_MISC_OBJECT types $29 / $2A (sub_0809629C): the script, GravityUpdate(Q_8_8(16)), drawn as item $D /
--     $E (sub_08080CB4 with type = the item).
-- Tables read from the player's ROM at import (RomTables): Biggoron109.SOUNDS / FINGERS / PUFFS.
-- Round 110: spritePriority.b1 (sub_0806D804 / D858) is kept on the entity (e.spriteB1).  The draw code reads it only as
-- the surface overlay at the feet (intr.s _080B1BC0: bit 3 with z >= 0 -> sub_080B1BCC, surface $19 / $2F), and the
-- flying shields never stand on those surfaces at the Veil Falls top, so nothing more is drawn.  BG1's mosaic bit
-- ($1D47 bit 6) only shows with a non-zero mosaic size, which no Biggoron scene sets (no mosaic fade: the port has none).
-- SIMPLIFIED: the columns past the
-- 64-tile picture (the buffer's unwritten half) draw nothing.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = {}
M.ID = 0x4C
M.AREA, M.ROOM = 0x1A, 0x00              -- AREA_VEIL_FALLS_TOP
M.GROUP = 0x30                           -- sub_0806D0B0: LoadGfxGroup($30)
M.STATIC_BG = 2                          -- LoadStaticBackground(2)
M.ITEM_SHIELD, M.ITEM_MIRROR = 0x0D, 0x0E
M.TIMER = 36000                          -- InitBiggoronTimer
M.MISC = 0x6A                            -- CUTSCENE_MISC_OBJECT
M.MISC_ITEM = { [0x29] = 0x0D, [0x2A] = 0x0E } -- CutsceneMiscObject_Type41 / 42 -> sub_0809629C(type)
M.SPECIAL_FX = 0x0F
M.GRAVITY = 0x1000 / 0x10000             -- Q_8_8(16.0) in px / frame^2
M.NPC_HITBOX_3 = 4                       -- gNPCHitboxes[4] == &gHitbox_3

local RT = require("src.zelda.tmc.RomTables")
local function tbl(name)
  local ok, t = pcall(RT.t, name)
  if not ok then return nil end
  local ok2, v = pcall(function() return t[0] end)
  if not ok2 or v == nil then return nil end
  return t
end

local function rand(f) local D = require("src.zelda.tmc.Drops") return D.random(D.rngOf(f)) end

-- FindEntity(NPC, BIG_GORON, 7, type, 0)
function M.find(f, ty)
  for _, e in ipairs(f.entities or {}) do
    if e.kind == 7 and e.id == M.ID and (e.form or 0) == ty and not e.deleted then return e end
  end
  return nil
end

-- CheckPlayerProximity(x, y, w, h): 0 <= Link.x - x < w and 0 <= Link.y - y < h
function M.near(f, x, y, w, h)
  local p = f.player
  local dx, dy = math.floor(p.x) - x, math.floor(p.y) - y
  return dx >= 0 and dx < w and dy >= 0 and dy < h
end

function M.spawnPart(f, ty, x, y)
  return f:spawn({ kind = 7, id = M.ID, paramA = ty, paramB = 0, x = x, y = y, pool = 0x0F, paramC = 0, collision = 0 })
end

-- sub_0806D0B0 (no entity): the room's BG1 becomes the Biggoron's layer, empty
function M.bg1(f)
  local r = f.room
  if not r then return end
  r.hideTop = true
  r.biggoron109 = r.biggoron109 or { body = nil }
end

-- ------------------------------------------------------------------ the parts
local function follow(e, p) if p then e.x, e.y = p.x, p.y end end

local function part(e)
  e.talkable, e.solid = false, false -- NPCInit gives no interaction; the box is type 4's
end

local step = {}
step[0] = function(f, e)
  local s = e.b109
  if not s.init then
    s.init = true
    e.action, e.subAction = 1, 1
    s.x0 = math.floor(e.x)
    s.timer = 0
    part(e)
    e.hidden = true
    M.bg1(f)
    f.room.biggoron109.body = e
  end
  local sa = e.subAction or 0
  if sa == 0 or sa == 1 then
    if (f.frame or 0) % 4 == 0 then
      local px, x = math.floor(f.player.x), math.floor(e.x)
      if px < x and s.x0 - 32 < x then e.x = e.x - 1 end
      if px > x and s.x0 + 32 > x then e.x = e.x + 1 end
    end
  elseif sa == 2 then
    s.timer = band(s.timer - 1, 0xFF)
    if s.timer == 0 then
      local r = rand(f)
      local S = tbl("Biggoron109.SOUNDS")
      if S and f.sound then f:sound(S[r % 4]) end
      s.timer = band(r, 7) * 16 + 128
    end
  end
  if f.room.biggoron109 then f.room.biggoron109.body = e end
end
step[1] = function(f, e)
  local s = e.b109
  local p = M.find(f, 0)
  if not s.init then
    if not p then e.deleted = true return end
    s.init = true
    part(e)
    e.oamPrio, e.spritePriority, e.staticFrame = 3, 7, 0
    s.timer, s.sub = 30, 0
    e.subAction = e.subAction or 0
  end
  local sa = e.subAction or 0
  if sa == 1 then e.staticFrame = 1
  elseif sa == 2 then e.hidden = true
  else
    s.timer = s.timer - 1
    if s.timer == 0 then s.timer = band(rand(f), 0x7F) + 48 s.sub = 8 e.staticFrame = 1 end
    if s.sub ~= 0 then s.sub = s.sub - 1 if s.sub == 0 then e.staticFrame = 0 end end
  end
  follow(e, p)
end
step[2] = function(f, e)
  local s = e.b109
  local p = M.find(f, 0)
  if not s.init then
    if not p then e.deleted = true return end
    s.init = true
    part(e)
    e.oamPrio, e.spritePriority, e.staticFrame = 3, 7, 2
    s.timer = 8
    local c = M.spawnPart(f, 3, e.x, e.y)
    if c then c.b109 = { child = e } end
    e.subAction = e.subAction or 0
  end
  local sa = e.subAction or 0
  local function toggle()
    s.timer = s.timer - 1
    if s.timer == 0 then s.timer = 8 e.staticFrame = bit.bxor(e.staticFrame or 2, 1) end
  end
  if sa == 2 then toggle()
  elseif sa == 3 then e.staticFrame = 4
  elseif sa == 4 then e.staticFrame = 2
  else
    if not (f.messageActive and f:messageActive()) then e.staticFrame = 2 else toggle() end
  end
  follow(e, p)
end
step[3] = function(f, e)
  local s = e.b109
  local p = M.find(f, 0)
  if not s.init then
    if not p then e.deleted = true return end
    s.init = true
    part(e)
    e.oamPrio, e.spritePriority, e.staticFrame = 3, 6, 5
  end
  e.hidden = not (s.child and not s.child.deleted and s.child.staticFrame == 4)
  follow(e, p)
end
step[4] = function(f, e)
  local s = e.b109
  local p = M.find(f, 0)
  if not s.init then
    if not p then e.deleted = true return end
    s.init = true
    e.def = e.def or { hitbox = M.NPC_HITBOX_3 }
    e.solid = false
    return
  end
  if p then e.x = p.x end
end
local function hand(f, e, flip)
  local s = e.b109
  if not s.init then
    s.init = true
    part(e)
    e.staticFrame = 6
    e.flipX = flip or nil
    e.spriteOY = 0
    for k = 0, 3 do
      local c = M.spawnPart(f, k + 6, e.x, e.y)
      if c then c.b109 = { parent = e } c.spritePriority = (e.spritePriority or 4) - 1 end
    end
  end
  if (f.frame or 0) % 2 == 0 then
    if M.near(f, math.floor(e.x) - 0x20, math.floor(e.y), 0x40, 0x40) then
      if (e.spriteOY or 0) > -8 then e.spriteOY = (e.spriteOY or 0) - 1 end
    elseif (e.spriteOY or 0) < 0 then e.spriteOY = e.spriteOY + 1 end
  end
end
step[5] = function(f, e) hand(f, e, false) end
step[10] = function(f, e) hand(f, e, true) end
local function finger(f, e, k)
  local s = e.b109
  local p = s.parent
  if not s.init then
    if not p then e.deleted = true return end
    s.init = true
    part(e)
    local F = tbl("Biggoron109.FINGERS")
    s.base = (F and F[k] or 0) + 6
    e.staticFrame = s.base
    s.timer = 8
  end
  if p.deleted then e.deleted = true return end
  e.x, e.y = p.x, p.y
  e.spriteOX, e.spriteOY = p.spriteOX, p.spriteOY
  e.oamPrio = p.oamPrio
  if (e.subAction or 0) ~= 0 or M.near(f, math.floor(e.x) - 0x10 * k + 0xC, math.floor(e.y), 0x18, 0x40) then
    if e.staticFrame >= s.base + 2 then return end
    s.timer = s.timer - 1
    if s.timer ~= 0 then return end
    s.timer = 8
    e.staticFrame = e.staticFrame + 1
  else
    if e.staticFrame <= s.base then return end
    s.timer = s.timer - 1
    if s.timer ~= 0 then return end
    s.timer = 8
    e.staticFrame = e.staticFrame - 1
  end
end
for k = 0, 3 do step[6 + k] = function(f, e) finger(f, e, k) end end
M.step = step

-- CUTSCENE_MISC_OBJECT $29 / $2A (sub_0809629C)
function M.miscItem(f, e)
  local it = M.MISC_ITEM[e.form or -1]
  if not e.b109 then
    e.b109 = {}
    local O = f:objects()
    local def = O and O:def(M.MISC, e.form)
    if def then O:dress(e, def, it) e.objAnim, e.animIndex = it, nil end
    e.cz, e.czv = 0, 0
  end
  if e.zVelocity and e.zVelocity ~= e.b109.zv then
    e.b109.zv = e.zVelocity
    e.czv = e.zVelocity / 0x10000
  end
  local nz = (e.cz or 0) - (e.czv or 0)
  if nz >= 0 then e.cz, e.czv = 0, 0 else e.cz, e.czv = nz, (e.czv or 0) - M.GRAVITY end
  e.z = -(e.cz or 0)
end

-- the puffs' motion (CreateFx with direction / speed $100)
local function puffs(f)
  for _, e in ipairs(f.entities) do
    if e.puff109 and not e.deleted then
      local a = e.puff109 / 32 * 2 * math.pi
      e.x, e.y = e.x + math.sin(a), e.y - math.cos(a)
    end
  end
end

-- ------------------------------------------------------------------ the timer
function M.timerFrame(f)
  local s = f.save
  if not s then return end
  local t = s.biggoronTimer
  if t and t > 0 and not (f.room and f.room.area == M.AREA) then s.biggoronTimer = t - 1 end
end

-- ------------------------------------------------------------------ R27A hooks
function M.frame(f)
  M.timerFrame(f)
  if not f.entities then return nil end
  for _, e in ipairs(f.entities) do
    if not e.deleted then
      if e.kind == 7 and e.id == M.ID then
        e.b109 = e.b109 or {}
        local fn = step[e.form or 0]
        if fn then fn(f, e) end
      elseif e.kind == 6 and e.id == M.MISC and M.MISC_ITEM[e.form or -1] and e.script then
        M.miscItem(f, e)
      end
    end
  end
  puffs(f)
  return nil
end

function M.roomInit(f)
  local r = f.room
  if not r or f.isAux107 then return end
  if r.area == M.AREA and r.room == M.ROOM then
    -- sub_StateChange_VeilFallsTop_Main: LoadStaticBackground(2); sub_0806D0B0(0)
    if not r.bg3 then
      local Bg3 = require("src.zelda.tmc.Bg3")
      pcall(Bg3.spawn, f, { id = Bg3.STATIC, type = M.STATIC_BG })
    end
    M.bg1(f)
  end
end

-- ------------------------------------------------------------------ the BG1 picture
local function u16(s, o) return (s:byte(o + 1) or 0) + (s:byte(o + 2) or 0) * 256 end
function M.picture(f)
  local r = f.room
  if r.biggoron109pic ~= nil then return r.biggoron109pic or nil end
  local ok, img = pcall(function()
    local A = r.assets or f.assets
    local h = r.maps.header
    local info = A:area(r.area)
    local ts = info and info.tilesets and info.tilesets[h.ts]
    if not ts then return nil end
    local vram = A.store:read(ts.file) or ""
    A.gfxBlob = A.gfxBlob or A.store:read("gfxgroups.bin") or ""
    local map
    for _, it in ipairs(A.manifest.gfxGroups and A.manifest.gfxGroups[M.GROUP] or {}) do
      if it[3] and it[3] >= 0x1000 then map = A.gfxBlob:sub(it[2] + 1, it[2] + it[3]) end
    end
    if not map or #map < 0x1000 then return nil end
    local pals = r.atlas and r.atlas.palettes or A:areaPalettes(r.area, h.ts)
    local imgd, ptr = A.newPixels(512, 256)
    for ty = 0, 31 do
      for tx = 0, 63 do
        -- sub_0806D110: the map's first 32 x 32 block is columns 0 .. 31, the second 32 .. 63
        local se = u16(map, (rshift(tx, 5) * 1024 + ty * 32 + band(tx, 31)) * 2)
        local tile = band(se, 0x3FF)
        local hf, vf = band(se, 0x400) ~= 0, band(se, 0x800) ~= 0
        local pal = pals[rshift(se, 12)]
        local tb = 0x4000 + tile * 32
        for py = 0, 7 do
          local sy = vf and (7 - py) or py
          for px = 0, 7 do
            local sx = hf and (7 - px) or px
            local byte = vram:byte(tb + sy * 4 + rshift(sx, 1) + 1) or 0
            local ci = (sx % 2 == 0) and band(byte, 15) or rshift(byte, 4)
            local col = ci ~= 0 and pal and pal[ci]
            if col then A.putPixel(imgd, ptr, 512, tx * 8 + px, ty * 8 + py, col[1], col[2], col[3], 255) end
          end
        end
      end
    end
    M.lastData = imgd
    local image = love.graphics.newImage(imgd)
    image:setFilter("nearest", "nearest")
    return image
  end)
  if not ok then if f.game and f.game.log then f.game:log("biggoron109: " .. tostring(img)) end img = nil end
  r.biggoron109pic = img or false
  return img
end

-- the picture's top-left in room pixels (sub_0806D164: xOffset = scroll_x - x + $A0, yOffset = scroll_y - y + $B0)
function M.origin(body) return math.floor(body.x) - 0xA0, math.floor(body.y) - 0xB0 end

function M.draw(f, r, camX, camY)
  local st = r.biggoron109
  local body = st and st.body
  if not body or body.deleted then return end
  local img = M.picture(f)
  if not img then return end
  local ox, oy = M.origin(body)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, ox - math.floor(camX), oy - math.floor(camY))
end

-- BG1 at priority 3: after BG3 (Bg3.draw), before BG2 and the OBJs of priority 3
do
  local R37 = require("src.zelda.tmc.R37")
  if not R37._biggoron109 then
    R37._biggoron109 = true
    local bp0 = R37.bgPass
    R37.bgPass = function(f, r, p, camX, camY)
      bp0(f, r, p, camX, camY)
      if p == 3 and r == f.room and r.biggoron109 then M.draw(f, r, camX, camY) end
    end
  end
end

-- ------------------------------------------------------------------ the natives
do
  local N = require("src.zelda.tmc.Native").N
  pcall(require, "src.zelda.tmc.Rooms108") -- its small Biggoron natives (sub_0806D638 .. 66C; D640 / D660 / D66C corrected there)
  local function setSub(f, ty, v) local e = M.find(f, ty) if e then e.subAction = v end return e end
  -- sub_0806D5D4: InitBiggoronTimer; the Shield off its button; SetInventoryValue(ITEM_SHIELD, 0)
  N[0x0806D5D4] = function(f)
    f.save.biggoronTimer = M.TIMER
    local eq = f.save.equip or {}
    if eq.a == M.ITEM_SHIELD then eq.a = nil end
    if eq.b == M.ITEM_SHIELD then eq.b = nil end
    f:setInventory(M.ITEM_SHIELD, 0)
  end
  -- sub_0806D600: condition = biggoron_timer == 0
  N[0x0806D600] = function(f, e, ctx)
    if ctx then ctx.condition = ((f.save.biggoronTimer or 0) == 0) and 1 or 0 end
  end
  -- sub_0806D620: SetInventoryValue(ITEM_SHIELD, 0); InitItemGetSequence(ITEM_MIRROR_SHIELD, 0, 0)
  N[0x0806D620] = function(f)
    f:setInventory(M.ITEM_SHIELD, 0)
    f:giveItem(M.ITEM_MIRROR, 0)
  end
  -- sub_0806D67C: the puffs
  N[0x0806D67C] = function(f, e)
    local P = tbl("Biggoron109.PUFFS")
    if not (P and f.addFx) then return end
    for i = 0, 10 do
      local row = P[i]
      if not row or row.type == -1 then break end
      local n0 = #f.entities
      f:addFx(math.floor(e.x) + row.x, math.floor(e.y) + row.y, M.SPECIAL_FX, row.type)
      local fx = f.entities[n0 + 1]
      if fx and n0 + 1 == #f.entities then fx.puff109 = row.dir end
    end
  end
  N[0x0806D6D0] = function(f) setSub(f, 2, 2) setSub(f, 1, 1) end
  N[0x0806D70C] = function(f)
    setSub(f, 2, 0)
    local e = setSub(f, 1, 0)
    if e then e.hidden = false end
  end
  N[0x0806D74C] = function(f) setSub(f, 2, 3) setSub(f, 1, 2) end
  N[0x0806D788] = function(f) setSub(f, 2, 4) setSub(f, 1, 1) end
  -- LookAt (ScriptCommand_LookAt's context)
  local function lookAt(e, ctx, x, y)
    if not ctx then return end
    local Script = require("src.zelda.tmc.Script")
    ctx.unk19 = 8
    ctx.postScriptActions = bor(ctx.postScriptActions or 0, 2)
    ctx.condition = 0
    ctx.tx, ctx.ty = x, y
    e.angle = Script.angleTo(x - e.x, y - e.y)
  end
  -- sub_0806D7C4: at Link (y - $18), towards the mouth
  N[0x0806D7C4] = function(f, e, ctx)
    e.x, e.y = math.floor(f.player.x), math.floor(f.player.y) - 0x18
    local m = M.find(f, 2)
    if m then lookAt(e, ctx, math.floor(m.x), math.floor(m.y)) end
  end
  -- sub_0806D804: at the mouth (y - $10), towards Link (y - $10)
  N[0x0806D804] = function(f, e, ctx)
    local m = M.find(f, 2)
    if m then e.x, e.y = math.floor(m.x), math.floor(m.y) - 0x10 end
    if m then e.spriteB1 = 0 end -- round 110: spritePriority.b1 = 0
    lookAt(e, ctx, math.floor(f.player.x), math.floor(f.player.y) - 0x10)
  end
  N[0x0806D858] = function(f, e) if e then e.spriteB1 = 1 end end -- spritePriority.b1 = 1 (round 110: kept; see the header)
  -- sub_0806D0F8: sub_0806D0B0 on the body
  N[0x0806D0F8] = function(f) if M.find(f, 0) then M.bg1(f) end end
end

return M
