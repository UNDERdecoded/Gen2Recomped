-- Round 133: MOLDWORM ($0F, src/enemy/moldworm.c) -- a nine-part worm that comes up out of the ground next to Link,
-- chases him, opens its mouth when he is in front of it, swallows him, carries him down its body and spits him out
-- of its tail (2 hearts).
--
-- PORT GAP (found in play, round 133): no module claimed id $0F, so the two Moldworms of MinishPaths_LonLonRanch
-- ($11:03, the only room that lists them; Link is full size in there -- the room is entered by a TRANSITION_TYPE_NORMAL
-- exit) ran Enemies:generic: one visible head that wandered and hurt Link by touch.
--
-- CARTRIDGE BEHAVIOUR (moldworm.c; the head is type 0, the parts types 1 .. 7, the tail type 8)
--   Head (Moldworm_Functions / gUnk_080CBC50), every frame: action != 0 -> sub_0802390C (a hit part's lost health
--   (255 - health) comes off the head, the part back to 255; iframes copied along the chain), unk_7d = unk_7c.
--   0 sub_080231BC: gEntCount < $40 -> the eight parts (a parent / child chain, the tail's unk_74 = part 7), action 6,
--     timer 30, unk_78 = 30, direction Random & $1F.
--   2 sub_08023288: the full-size target (sub_08049DF4(1)) in the home rectangle and (timer++ & $F) == 0: from
--     idx = Random & $1E, 16 tries of (Link + gUnk_080CBC70[idx], [idx + 1]), idx += 2: the first tile that is
--     TILE_TYPE_26 / 41 or ACT_TILE_9 .. 12 on Link's layer -> sub_08023990 there (action 3, drawn, palette 5,
--     priority 7, Link's layer, animation $16; every part's ring reset and put on the head).
--   3 sub_08023330: the rise animation; done -> action 4, timer 25, COLLISION_ON, unk_78 = 600, direction Random &
--     $1C, animationState = direction >> 2, unk_7b = unk_7f = 0, palette $22 / priority 4 / that animation, FX_ROCK.
--   4 sub_08023398 (out): unk_7c++; unk_7f (the tail is out) and no target in the home -> unk_78 = 1; --unk_78 == 0:
--     on a dirt tile -> action 5 (COLLISION_OFF, hitType $85, child timer 1, palette 5 / animation $17, FX_ROCK),
--     else unk_78 = 40.  unk_7f -> sub_08023AB0 (the mouth).  --timer < 3: a pause (0 -> 25); else ProcessMovement0
--     (not moved: unk_7c--) and every 8th room frame one step toward the target (sub_08004596), the animation by
--     Direction8RoundUp + unk_7b.
--   5 sub_080234A4: unk_7c++, the sink animation; unk_7f (the tail went down) -> action 6, drawn off, unk_78 = 300.
--   6 sub_080234D8: --unk_78 == 0 -> action 2, palette 5, direction Random & $1F, palette $22 / animation.
--   7 sub_0802351C (Link swallowed): timer and (type2 1 or Link not drawn) -> the bulge starts down the body (child
--     action 3, subtimer unk_80, child animation + 1).  unk_7f == 0 and type2 0: Link held on the head
--     (animationState, PositionRelative(0, gUnk_080CBC90[state & 7]), spriteOffsetY); unk_7f -> action 4.
--   sub_08023AB0 (mouth): open (hitType $87, unk_7b 8, unk_7e 10, animation + 8) when unk_78 >= 90 and the target is
--     within $14 of the mouth's point (head + gUnk_080CBCB8[state]); shut (hitType $85, unk_7b 0, unk_7e 30) when it
--     is not or unk_78 <= $1D.
--   Moldworm_OnCollision: subAction $FF (collision.c sub_0801802C, handler 8: Link (hurtType 0 / $1E, PlayerCanBeMoved)
--     within 5 of the mouth's facing -> tgt->subAction = -1, Link's iframes -30; outside it: CollisionDefault with
--     hitType $85's row) -> action 7, timer 1, hitType $85, iframes -8, unk_7f = unk_7b = 0, type2 0 / unk_80 $14 for
--     Link (contactFlags $80 or $9E), else type2 1 / unk_80 8.  health 0 while holding Link (action 7, unk_7f 0): Link
--     let go on the head (zVelocity 1.5, iframes -$14, jump_status $41).
--   Parts: the head's movement goes down the chain through a 16-entry ring of packed (dx + 8, dy + 8) bytes (each
--     entity writes its own move into its child's ring at (unk_7c - 1) & $F of the head's counter when the counter
--     moved; a part reads its ring at unk_7c & $F -- 16 steps late).  Action 1 waits for the first entry that is not
--     $88, then COLLISION_ON + drawn (the tail sets the head's unk_7f: fully out); action 2 follows and hides when it
--     reaches the head while the head sinks (animation $17) and its timer (set by its parent hiding) is set (the tail:
--     unk_7f = 1 again, the head goes to 6).  Action 3: the bulge (subtimer), then the next part's; the tail's lets
--     Link out: PL_MOLDWORM_RELEASED, Link on the tail, direction DirectionRoundUp(GetFacingDirection(part 7, tail)),
--     iframes 12, ModHealth(-$10), SFX_PLY_VO6 -> PlayerUpdate queues PLAYER_ROLL that way.
--
-- PORT NOTES: COLLISION_ON / OFF are noTouch / noHit / collideOn, draw 0 is `hidden`.  Link swallowed is an "ext"
-- state with no update of its own (hidden, PL_MOLDWORM_CAPTURED); the release starts the port's roll.
-- SIMPLIFIED: knockback on the head or a part is dropped (the sword's matrix entries give none); sub_08004596 with no
--   target (direction $FF) is skipped; Link's hurtBlinkSpeed 240 is not ported; the swallowed item (type2 1) path has
--   no source here (handler 8 only answers Link's own hurtTypes in the matrix).
--
-- Hooks: listed in R27A.MODULES (handles / update for id $0F); e.onCollision set here (Enemies.lua calls it on a
-- touch / a hit).  Tables from the ROM through RomTables (Moldworm133.RISE / HOLD_Y / MOUTH); code constants only.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = {}
M.ID = 0x0F
M.PARTS = 8
M.ENT_CAP = 0x40
M.TILE_TYPE_26, M.TILE_TYPE_41 = 26, 41
M.DIRT_ACTS = { [9] = true, [10] = true, [11] = true, [12] = true } -- ACT_TILE_9 .. 12
M.HIT_SHUT, M.HIT_OPEN = 0x85, 0x87
M.A_RISE, M.A_SINK = 0x16, 0x17
M.PAL_DOWN, M.PAL_UP = 5, 0x22
M.SFX_PLY_VO6 = 0x7A
M.SPECIAL_FX, M.FX_ROCK = 0x0F, 0x04

local RT = require("src.zelda.tmc.RomTables")
M.RISE = RT.t("Moldworm133.RISE")
M.HOLD_Y = RT.t("Moldworm133.HOLD_Y")
M.MOUTH = RT.t("Moldworm133.MOUTH")

local function D() return require("src.zelda.tmc.Drops") end
local function rnd(f) return D().random(D().rngOf(f)) end
local function DW() return require("src.zelda.tmc.EnemyDeepwood") end
local function u8(v) return band(v, 0xFF) end

function M.handles(e) return e and e.id == M.ID end

local function colOn(e) e.noTouch, e.noHit, e.collideOn = nil, nil, true end
local function colOff(e) e.noTouch, e.noHit, e.collideOn = true, true, nil end
local function setAnim(E, e, i) e.animIndex = nil; if E.setAnim and e.anim then E:setAnim(e, i) else e.animIndex = i end end
local function frames(e) if e.anim and e.anim.update then e.anim:update(1) end end
local function animDone(e) return e.anim and (e.anim.done or band(e.anim.flags or 0, 0x80) ~= 0) end
local function setPalette(E, e, pal)
  if e.palId == pal then return end
  e.palId = pal
  local f = E.field
  if E.A and E.A.objPalette then e.palette = E.A:objPalette(pal, f.room and f.room.atlas and f.room.atlas.palettes) end
end
local function fx(f, x, y, t) if f.addFx then f:addFx(x, y, M.SPECIAL_FX, t) end end
-- Direction8ToAnimationState(Direction8RoundUp(d))
function M.state8(d) return rshift(band(d + 2, 0x1C), 2) end

-- sub_08049DF4(1) and sub_08049FDC(super, 1)
local function target(f) return DW().target(f) end
function M.targetHome(f, e)
  local t = target(f)
  if not t then return nil end
  local dx, dy = math.floor(t.x) - (e.homeX or 0), math.floor(t.y) - (e.homeY or 0)
  if dx >= 0 and dx <= (e.rangeW or 0) and dy >= 0 and dy <= (e.rangeH or 0) then return t end
  return nil
end

-- sub_08023A38
function M.isDirt(f, tt)
  if not tt then return false end
  if tt == M.TILE_TYPE_26 or tt == M.TILE_TYPE_41 then return true end
  if tt >= 0x4000 then return false end
  local a = f.assets and f.assets.actTile and f.assets.actTile[tt]
  return a ~= nil and M.DIRT_ACTS[a] == true
end
local function tileAt(f, x, y, layer)
  local r = f.room
  if not (r and r.tileType) then return nil end
  return r:tileType(layer == 2 and 2 or 1, math.floor(x / 16), math.floor(y / 16))
end

-- sub_080239F0: the ring (unk_78 .. unk_87) all $88
local function resetRing(e) e.mwRing = {} for i = 0, 15 do e.mwRing[i] = 0x88 end end
M.resetRing = resetRing

local function countEntities(f)
  local n = 0
  for _, x in ipairs(f.entities or {}) do if not x.deleted then n = n + 1 end end
  return n
end

-- the head's onCollision (Moldworm_OnCollision's subAction $FF part; the rest runs in update)
local function canBeMoved(p)
  if not p or p.minish or p.swimming or p.hidden or p.inCart or (p.z or 0) > 0 then return false end
  local s = p.state or "normal"
  return s == "normal" or s == "roll" or s == "sword" or s == "shield"
end
M.canBeMoved = canBeMoved

-- collision.c sub_0801802C against Link: true = swallowed (the touch does no damage)
function M.mouthTakes(E, e, p)
  if e.hitType ~= M.HIT_OPEN or not canBeMoved(p) then return false end
  local toLink = DW().dirTo(e.x, e.y, p.x, p.y)
  return band(toLink - (e.animationState or 0) * 4 + 5, 0x1F) <= 0xA
end

local function onCollision(E, e, flags)
  local f = E.field
  local p = f.player
  local hurt = band(flags or 0, 0x7F)
  if (e.form or 0) ~= 0 then return end
  if (hurt == 0 or hurt == 0x1E) and M.mouthTakes(E, e, p) then
    -- tgt->subAction = -1 -> Moldworm_OnCollision
    p.invuln = math.max(p.invuln or 0, 30)
    e.action, e.timer, e.hitType = 7, 1, M.HIT_SHUT
    e.mw7f, e.mw7b = 0, 0
    e.mwType2, e.mw80 = 0, 0x14
    -- PL_MOLDWORM_CAPTURED: no collision, no update of its own, not drawn once the head holds him
    p.state, p.extUpdate, p.moving = "ext", function() end, false
    p.mwHeld = e
    p.hidden = true
  end
end

-- sub_080231BC: the parts (types 1 .. 8)
local function makeParts(E, e)
  local f = E.field
  if countEntities(f) >= M.ENT_CAP then return false end
  e.mwParts = {}
  local prev = e
  for t = 1, M.PARTS do
    local c
    if E.spawn then
      local ok, r = pcall(E.spawn, E, { id = M.ID, paramA = t, paramB = 0, paramC = 0, x = math.floor(e.x), y = math.floor(e.y) })
      if ok then c = r end
    end
    c = c or { kind = 3, id = M.ID, form = t, x = e.x, y = e.y, z = 0, zv = 0, health = 0xFF, maxHealth = 0xFF,
               hitbox = { x = 0, y = 0, w = 4, h = 4 }, animationState = 2, action = 0, timer = 0, iframes = 0, kbt = 0,
               enemy = true, literalAnim = true, field82 = 0, interactType = 0, def = {} }
    c.form, c.layer, c.action, c.timer, c.subtimer = t, e.layer, 0, 0, 0
    c.health = 0xFF
    c.homeX, c.homeY, c.rangeW, c.rangeH = e.homeX, e.homeY, e.rangeW, e.rangeH
    c.mwHead, c.mwParent = e, prev
    prev.mwChild = c
    colOff(c); c.hidden = true
    resetRing(c)
    e.mwParts[t] = c
    f.entities[#f.entities + 1] = c
    prev = c
  end
  e.mwParts[M.PARTS].mw74 = e.mwParts[M.PARTS - 1] -- the tail's unk_74
  return true
end

-- sub_0802390C
local function relay(E, e)
  local parts = e.mwParts or {}
  if (e.mwSeenHealth or e.health) > e.health then
    for _, c in ipairs(parts) do c.iframes = e.iframes end
  else
    for _, c in ipairs(parts) do
      local lost = 0xFF - (c.health or 0xFF)
      if lost > 0 then
        c.health = 0xFF
        local ifr = c.iframes or 0
        e.health = math.max(0, e.health - lost)
        e.iframes = ifr
        for _, c2 in ipairs(parts) do c2.iframes = ifr end
        break
      end
    end
  end
  for _, c in ipairs(parts) do c.kbt, c.kbx, c.kby = 0, 0, 0 end
  e.mwSeenHealth = e.health
end

-- sub_08023990
local function rise(E, e, x, y)
  local f = E.field
  e.action, e.hidden, e.spritePriority = 3, false, 7
  setPalette(E, e, M.PAL_DOWN)
  e.x, e.y = x, y
  e.layer = f.player.layer or 1
  setAnim(E, e, M.A_RISE)
  local c = e.mwChild
  while c do resetRing(c); c.x, c.y = e.x, e.y; c = c.mwChild end
end

-- sub_08023A68 / sub_08023A88
local function sinkLook(E, e) setPalette(E, e, M.PAL_DOWN); e.spritePriority = 7; setAnim(E, e, M.A_SINK) end
local function upLook(E, e, i) setPalette(E, e, M.PAL_UP); e.spritePriority = 4; setAnim(E, e, i) end

-- sub_08023B38
local function mouthNear(E, e)
  local t = target(E.field)
  if not t then return false end
  local s = band(e.animationState or 0, 7)
  local mx, my = math.floor(e.x) + (M.MOUTH[s * 2] or 0), math.floor(e.y) + (M.MOUTH[s * 2 + 1] or 0)
  local dx, dy = math.floor(t.x) - mx, math.floor(t.y) - my
  return dx >= -0x14 and dx <= 0x14 and dy >= -0x14 and dy <= 0x14
end
-- sub_08023AB0
local function mouth(E, e)
  if (e.mw7b or 0) == 8 then
    if (e.mw7e or 0) > 0 then e.mw7e = e.mw7e - 1
    elseif not mouthNear(E, e) or (e.mw78 or 0) <= 0x1D then
      e.hitType, e.mw7b, e.mw7e = M.HIT_SHUT, 0, 30
      setAnim(E, e, e.animationState)
    end
  elseif (e.mw7e or 0) > 0 then e.mw7e = e.mw7e - 1
  elseif (e.mw78 or 0) >= 90 and mouthNear(E, e) then
    e.hitType, e.mw7b, e.mw7e = M.HIT_OPEN, 8, 10
    setAnim(E, e, e.animationState + 8)
  end
end

-- sub_08004596: one 1/32 step toward `want`
local function turn(e, want)
  local d = band(want - (e.dir or 0), 0x1F)
  if d == 0 then return end
  e.dir = band((e.dir or 0) + (d < 0x10 and 1 or -1), 0x1F)
end

local HEAD = {}
HEAD[0] = function(E, e)
  if not makeParts(E, e) then return end
  e.action, e.timer, e.mw78 = 6, 30, 30
  e.mwHome = e
  setPalette(E, e, M.PAL_DOWN)
  e.dir = band(rnd(E.field), 0x1F)
  e.animationState = M.state8(e.dir)
  setAnim(E, e, e.animationState)
end
HEAD[1] = function() end
HEAD[2] = function(E, e) -- sub_08023288
  local f = E.field
  local t = M.targetHome(f, e)
  if not t then return end
  local t0 = e.timer or 0
  e.timer = u8(t0 + 1)
  if band(t0, 0xF) ~= 0 then return end
  local idx = band(rnd(f), 0x1E)
  for _ = 1, 16 do
    local x, y = math.floor(t.x) + M.RISE[idx], math.floor(t.y) + M.RISE[idx + 1]
    if M.isDirt(f, tileAt(f, x, y, t.layer)) then rise(E, e, x, y) return end
    idx = band(idx + 2, 0x1E)
  end
end
HEAD[3] = function(E, e) -- sub_08023330
  frames(e)
  if animDone(e) then
    local f = E.field
    e.action, e.timer = 4, 25
    colOn(e)
    e.mw78 = 600
    e.dir = band(rnd(f), 0x1C)
    e.animationState = rshift(e.dir, 2)
    e.mw7b, e.mw7f = 0, 0
    upLook(E, e, e.animationState)
    if e.mwChild then e.mwChild.x, e.mwChild.y = e.x, e.y end
    fx(f, e.x, e.y, M.FX_ROCK)
  end
end
HEAD[4] = function(E, e) -- sub_08023398
  local f = E.field
  e.mwC = u8((e.mwC or 0) + 1)
  if (e.mw7f or 0) ~= 0 and not M.targetHome(f, e) then e.mw78 = 1 end
  e.mw78 = (e.mw78 or 1) - 1
  if e.mw78 == 0 then
    if M.isDirt(f, tileAt(f, e.x, e.y, e.layer)) then
      e.action, e.mw7f = 5, 0
      colOff(e)
      e.hitType = M.HIT_SHUT
      if e.mwChild then e.mwChild.timer = 1 end
      sinkLook(E, e)
      fx(f, e.x, e.y, M.FX_ROCK)
      return
    end
    e.mw78 = 0x28
  end
  if (e.mw7f or 0) ~= 0 then mouth(E, e) end
  e.timer = u8((e.timer or 0) - 1)
  if e.timer < 3 then
    if e.timer == 0 then e.timer = 25 end
  else
    local x0, y0 = e.x, e.y
    DW().move0(E, e, e.dir or 0, e.speed ~= 0 and e.speed or 0x80)
    if e.x == x0 and e.y == y0 then e.mwC = u8(e.mwC - 1) end
    if band(f.frame or 0, 7) == 0 then
      local t = target(f)
      if t then turn(e, DW().dirTo(e.x, e.y, t.x, t.y)) end
      local s = M.state8(e.dir or 0)
      if s ~= e.animationState then
        e.animationState = s
        setAnim(E, e, s + (e.mw7b or 0))
      end
    end
  end
end
HEAD[5] = function(E, e) -- sub_080234A4
  e.mwC = u8((e.mwC or 0) + 1)
  frames(e)
  if (e.mw7f or 0) ~= 0 then e.action, e.hidden, e.mw78 = 6, true, 300 end
end
HEAD[6] = function(E, e) -- sub_080234D8
  e.mw78 = (e.mw78 or 1) - 1
  if e.mw78 <= 0 then
    e.action = 2
    setPalette(E, e, M.PAL_DOWN)
    e.dir = band(rnd(E.field), 0x1F)
    e.animationState = M.state8(e.dir)
    upLook(E, e, e.animationState)
  end
end
HEAD[7] = function(E, e) -- sub_0802351C
  local f = E.field
  local p = f.player
  if (e.timer or 0) ~= 0 and ((e.mwType2 or 0) == 1 or p.hidden) then
    e.timer = 0
    local c = e.mwChild
    if c then c.action, c.subtimer = 3, e.mw80; setAnim(E, c, (c.animationState or 0) + 1) end
    setAnim(E, e, e.animationState)
  end
  if (e.mw7f or 0) == 0 then
    if (e.mwType2 or 0) == 0 and p.mwHeld == e then
      p.invuln = math.max(p.invuln or 0, 2) -- PlayerUpdate: COLLISION_OFF while PL_MOLDWORM_CAPTURED
      local s = band(e.animationState or 0, 7)
      p.animationState = s
      local hy = M.HOLD_Y[s] or 0
      p.x, p.y = e.x, e.y + hy
      p.spriteOffsetY = -hy
    end
  else
    e.action = 4
  end
end

-- the parts (sub_080235BC / gUnk_080CBC98) and the tail (sub_08023730 / gUnk_080CBCA8)
local function follow(e, h)
  if (h.mwC or 0) ~= (h.mwD or 0) then
    local v = e.mwRing[band(h.mwC or 0, 0xF)] or 0x88
    e.x = math.floor(e.x) + rshift(v, 4) - 8
    e.y = math.floor(e.y) + band(v, 0xF) - 8
    e.layer = h.layer
  end
end
local function atHeadSinking(e, h)
  return h.animIndex == M.A_SINK and (e.timer or 0) ~= 0 and math.floor(e.x) == math.floor(h.x) and math.floor(e.y) == math.floor(h.y)
end

local PART, TAIL = {}, {}
PART[0] = function(E, e) -- sub_080235D4
  local h = e.mwHead
  e.action, e.x, e.y = 1, math.floor(h.x), math.floor(h.y)
  resetRing(e)
  e.animationState = (e.form == 1) and 0x10 or 0x12
  setAnim(E, e, e.animationState)
end
PART[1] = function(E, e) -- sub_08023604
  if e.mwRing[band(e.mwHead.mwC or 0, 0xF)] ~= 0x88 then
    e.action, e.timer = 2, 0
    colOn(e); e.hidden = false
    PART[2](E, e)
  end
end
PART[2] = function(E, e) -- sub_08023644
  local h = e.mwHead
  if atHeadSinking(e, h) then
    e.action = 1
    colOff(e); e.hidden = true
    if e.mwChild then e.mwChild.timer = 1 end
    resetRing(e)
  end
  follow(e, h)
end
PART[3] = function(E, e) -- sub_080236F8
  e.subtimer = (e.subtimer or 1) - 1
  if e.subtimer <= 0 then
    e.action = 2
    local c = e.mwChild
    if c then c.action, c.subtimer = 3, e.mwHead.mw80; setAnim(E, c, (c.animationState or 0) + 1) end
    setAnim(E, e, e.animationState)
  end
end
TAIL[0] = function(E, e) -- sub_08023748
  local h = e.mwHead
  e.action, e.animationState = 1, 20
  e.x, e.y = math.floor(h.x), math.floor(h.y)
  resetRing(e)
  sinkLook(E, e)
end
TAIL[1] = function(E, e) -- sub_0802376C
  local h = e.mwHead
  if not h.hidden and (h.animIndex or 0) < 0x10 then e.hidden = false; frames(e) end
  if e.mwRing[band(h.mwC or 0, 0xF)] ~= 0x88 then
    e.action, e.timer = 2, 0
    colOn(e)
    h.mw7f = 1
    upLook(E, e, 20)
    TAIL[2](E, e)
  end
end
TAIL[2] = function(E, e) -- sub_080237D8
  local h = e.mwHead
  if atHeadSinking(e, h) then
    e.action = 1
    colOff(e); e.hidden = true
    h.mw7f = 1
    resetRing(e)
    sinkLook(E, e)
  end
  follow(e, h)
end
TAIL[3] = function(E, e) -- sub_08023894
  e.subtimer = (e.subtimer or 1) - 1
  if e.subtimer <= 0 then
    local h = e.mwHead
    local f = E.field
    e.action = 2
    h.mw7f = 1
    setAnim(E, e, e.animationState)
    local p = f.player
    if (h.mwType2 or 0) == 0 and p.mwHeld == h then
      -- PL_MOLDWORM_RELEASED: out of the tail, then PlayerUpdate queues PLAYER_ROLL
      local prev = e.mw74 or e.mwParent or h
      local d = band(DW().dirTo(prev.x, prev.y, e.x, e.y) + 4, 0x18) -- DirectionRoundUp
      p.x, p.y = e.x, e.y
      p.mwHeld, p.hidden, p.spriteOffsetY = nil, false, 0
      p.dir, p.animationState = d, rshift(d, 2)
      p.invuln = 12
      if f.modStat then f:modStat("health", -0x10) end
      if f.sound then f:sound(M.SFX_PLY_VO6) end
      p.extUpdate = nil
      p.state, p.timer = "roll", 16
      if p.setAnim and p.animFor then p:setAnim(p:animFor("roll"), true) end
    end
  end
end

-- the head's death while it holds Link (Moldworm_OnCollision's health 0 branch)
local function letGo(E, e)
  local p = E.field.player
  if p.mwHeld ~= e then return end
  p.mwHeld, p.hidden, p.spriteOffsetY = nil, false, 0
  p.x, p.y = e.x, e.y
  p.state, p.extUpdate = "normal", nil
  p.z, p.zv, p.jumping = 2, 1.5, true -- jump_status $41 (JumpOut112 lands him)
  p.invuln = math.max(p.invuln or 0, 0x14)
end

function M.update(E, e)
  local f = E.field
  if not e.onCollision then e.onCollision = onCollision end
  local x0, y0 = math.floor(e.x), math.floor(e.y)
  local h
  if (e.form or 0) == 0 then
    h = e
    e.kbt = 0
    if e.action ~= 0 then relay(E, e) end
    if (e.health or 0) <= 0 then
      if (e.mw7f or 0) == 0 and e.action == 7 then letGo(E, e) end
      if E.kill then E:kill(e) end
      return
    end
    e.mwD = e.mwC or 0
    if e.action == 0 then colOff(e); e.hidden = true; e.health = e.health or 20; e.mwSeenHealth = e.health end
    local fn = HEAD[e.action]
    if fn then fn(E, e) end
  else
    h = e.mwHead
    if not h or h.deleted or h.dying then e.deleted = true return end -- parent->next == NULL -> DeleteEntity
    e.kbt = 0
    if not e.mwRing then resetRing(e) end
    local tbl = (e.form == M.PARTS) and TAIL or PART
    local fn = tbl[e.action]
    if fn then fn(E, e) end
  end
  -- Moldworm(): this entity's move into its child's ring when the head's counter moved
  if (h.mwC or 0) ~= (h.mwD or 0) and e.mwChild then
    local c = e.mwChild
    if not c.mwRing then resetRing(c) end
    local dx, dy = math.floor(e.x) - x0, math.floor(e.y) - y0
    c.mwRing[band((h.mwC or 0) - 1, 0xF)] = bor(band(dx + 8, 0xF) * 16, band(dy + 8, 0xF))
  end
end

return M
