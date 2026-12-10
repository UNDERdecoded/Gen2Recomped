-- Round 137: SPECIAL_FX's per-type action (specialFx.c SpecialFx_Action1) and the random variants of SpecialFx_Init.
--
-- Round 136 (Fx136) gave every special effect the animation of its own type; the port's fx loop still ran one
-- action for all of them: GetNextFrame, deleted at ANIM_DONE (sub_080845DC).  The cartridge picks the action by
-- gUnk_0811F960[type].unk_00 (the low nibble of each row's first byte):
--   0 / 2  sub_080845DC / sub_08084630: GetNextFrame, deleted at ANIM_DONE (2 also counts its child down: not
--          used by the port's callers)
--   1      sub_080845F8: slides toward the middle of its tile (LinearMoveUpdate at its speed; CreateFx gives 0)
--   3      sub_08084694: GetNextFrame for good, deleted only when its parent lets it go (EnemyCreateFX /
--          EnemyDetachFX -- FX_STARS, FX_LIGHTNING_STRIKE, FX_STARS_STRIKE2, FX_SWEAT); without a parent the
--          port keeps the one-cycle path (a caller that does not attach it)
--   5 / 11 sub_08084680 / sub_08084784: z.WORD += 0.25 a frame (the cartridge's z grows downward: the port's z,
--          up positive, goes down 0.25)
--   7      sub_0808471C: at ANIM_DONE four FX_BROWN_SMOKE2 ($24) at (-8, -8) (8, -8) (-8, 8) (8, 8)
--   8      sub_08084770: z.WORD -= 0.25 (rises 0.25 a frame)
--   10     sub_080847BC: z.WORD -= 0.125 (rises 0.125 a frame)
--   12     sub_080847D0: LinearMoveUpdate (direction / speed the caller set) then sub_080845DC
--   13     sub_080847E0: on Link (PositionRelative(player, 0, -3), z -3), gone on a room reload
--   6      sub_080846B0 (FX_STARS_STRIKE): first frame direction $1E (animationState 0 / 2) else 2, speed $300
--          ($280 and a turn with subtimer), then speed -$10 a frame, LinearMoveUpdate, sub_080845DC
--   9      sub_08084798: also gone when its child is (no port caller sets one: plain path)
-- SpecialFx_Init: type 3 (FX_BUSH) and $17 (FX_GRASS_CUT) are first replaced by a random variant (the port's
-- Drops.fxVariant, the manifest's gUnk_0811FAC8 / gUnk_0811FACC); a caller that already picked one passes the
-- variant itself.
--
-- The action column comes from the player's ROM: the import already keeps gUnk_0811F960's rows for
-- Carry95.FX_SFX (RomTables); RT.raw hands out those cached bytes and this module reads byte 0's low nibble.
-- No table values here; code constants only (the action numbers above, FX $24, the +-8 offsets, speeds).
-- SIMPLIFIED: SpecialFx_Init's EnqueueSFX (the callers play their own sounds) and its type2 $80 drop are not
-- run here.  The cache keeps all $58 rows (types 0 .. $57; the decomp's #ifdef EU pair is one row): action 11 is type
-- $4D, 12 type $54, 13 types $56 / $57 (read from the ROM, probe r137/probe/act137.lua).
local bit = require("bit")
local band = bit.band

local M = {}

M.OFF = false -- tests / harness before-after runs: true = the round-136 path (one cycle, no action)
M.SPECIAL_FX = 0x0F
M.FX_BUSH, M.FX_GRASS_CUT, M.FX_BROWN_SMOKE2 = 0x03, 0x17, 0x24
M.SMOKE_OFFS = { { -8, -8 }, { 8, -8 }, { -8, 8 }, { 8, 8 } } -- sub_0808471C gUnk_0811FB08 (code)
M.stats = { acts = {}, spawned = 0 }

local actCache = nil
-- gUnk_0811F960[type].unk_00 from the cached rows (nil before a cache is attached)
function M.action(objType)
  if M.testActs then return M.testActs[objType] or 0 end
  if not actCache then
    local RT = require("src.zelda.tmc.RomTables")
    local get, size = nil, 0
    if RT.raw then get, size = RT.raw("Carry95.FX_SFX") end
    if not get then return 0 end
    actCache = {}
    for t = 0, math.floor(size / 4) - 1 do actCache[t] = band(get(t * 4), 0x0F) end
  end
  return actCache[objType] or 0
end
function M.reset() actCache = nil end

-- Field:addFx: the type after SpecialFx_Init's random pick; the action
function M.init(f, e, obj, objType)
  if M.OFF or obj ~= M.SPECIAL_FX or not objType then return end
  local t = objType
  if t == M.FX_BUSH or t == M.FX_GRASS_CUT then
    local ok, v = pcall(require("src.zelda.tmc.Drops").fxVariant, f, t)
    if ok and v and v ~= t then
      t = v
      e.form, e.objAnim = t, t
    end
  end
  e.fxType137 = t
  e.fxAct137 = M.action(t)
  M.stats.spawned = M.stats.spawned + 1
  M.stats.acts[e.fxAct137] = (M.stats.acts[e.fxAct137] or 0) + 1
  if e.fxAct137 == 6 then e.speed = 0x40 end
end

local function linear(e)
  local sp = e.speed or 0
  if sp == 0 or not e.direction or e.direction >= 0x80 then return end
  local a = (e.direction % 32) * (math.pi / 16)
  e.x = e.x + math.sin(a) * sp / 256
  e.y = e.y - math.cos(a) * sp / 256
end

local function plain(e)
  e.anim:update(1)
  if e.anim.done then e.deleted = true end
end

-- the fx loop (Field:update): true = handled here
function M.tick(f, e)
  if e.onTick137 then return e.onTick137(f, e) end
  if M.OFF then return false end
  local act = e.fxAct137
  if not act or act == 0 or act == 2 or act == 9 then return false end
  if act == 3 then
    if not e.fxParent137 then return false end
    local p = e.fxParent137
    if p.deleted or p.fxChild137 ~= e then e.deleted = true return true end -- parent NULL / parent->next NULL
    e.anim:update(1)
    return true
  elseif act == 5 or act == 11 then
    e.z = (e.z or 0) - 0.25
  elseif act == 8 then
    e.z = (e.z or 0) + 0.25
  elseif act == 10 then
    e.z = (e.z or 0) + 0.125
  elseif act == 12 then
    linear(e)
  elseif act == 13 then
    local p = f.player
    if p then e.x, e.y, e.z = p.x, p.y - 3, 3 end
  elseif act == 1 then
    local dx, dy = 8 - band(math.floor(e.x), 0xF), 8 - band(math.floor(e.y), 0xF)
    if (dx ~= 0 or dy ~= 0) and (e.speed or 0) > 0 then
      local d = math.sqrt(dx * dx + dy * dy)
      e.x, e.y = e.x + dx / d * e.speed / 256, e.y + dy / d * e.speed / 256
    end
  elseif act == 6 then
    if not e.fxT137 then
      e.fxT137 = 1
      local st = e.animationState or 0
      e.direction = (bit.bor(st, 2) == 2) and 0x1E or 2
      if (e.subtimer or 0) ~= 0 then
        e.direction = e.direction + (e.direction > 0x17 and -1 or 1)
        e.speed = 0x280
      else
        e.speed = 0x300
      end
      return true
    end
    if (e.speed or 0) ~= 0 then e.speed = e.speed - 0x10 end
    linear(e)
  elseif act == 7 then
    e.anim:update(1)
    if e.anim.done then
      e.deleted = true
      for _, o in ipairs(M.SMOKE_OFFS) do
        local n0 = #f.entities
        f:addFx(e.x + o[1], e.y + o[2], M.SPECIAL_FX, M.FX_BROWN_SMOKE2)
        local c = f.entities[#f.entities]
        if #f.entities > n0 and c and c.fx then c.z, c.layer = e.z, e.layer end
      end
    end
    return true
  else
    return false
  end
  plain(e)
  return true
end

-- EnemyCreateFX / EnemySetFXOffset / EnemyDetachFX for a per-enemy port (enemyUtils.c): an effect kept on the
-- enemy (action 3 types loop until detached).  Returns the fx or nil (already has one: this->child != NULL).
function M.attach(E, e, fxType, zOff, yOff)
  local f = E.field or E
  if M.OFF then if f.addFx then f:addFx(e.x, e.y - (zOff or 16), M.SPECIAL_FX, fxType) end return nil end
  if e.fxChild137 and not e.fxChild137.deleted then return nil end
  if e.stars136 and not e.stars136.deleted then return nil end -- (one child: Confuse136's stars already on it)
  if not f.addFx then return nil end
  if not f.entities then f:addFx(e.x, e.y - (zOff or 16), M.SPECIAL_FX, fxType) return nil end -- (a field without an entity list: the one-shot)
  local n0 = #f.entities
  f:addFx(e.x, e.y + (yOff or 1), M.SPECIAL_FX, fxType)
  local fx = f.entities[#f.entities]
  if not (#f.entities > n0 and fx and fx.fx) then return nil end
  fx.fxParent137, fx.fxZOff137 = e, zOff or 16
  fx.z, fx.layer = (e.z or 0) + fx.fxZOff137, e.layer
  e.fxChild137 = fx
  return fx
end

-- EnemySetFXOffset(e, 0, 1, -zOff), every frame from the enemy's update
function M.follow(e)
  local fx = e.fxChild137
  if not fx then return end
  if fx.deleted then e.fxChild137 = nil return end
  fx.x, fx.y, fx.z = e.x, e.y + 1, (e.z or 0) + (fx.fxZOff137 or 16)
end

function M.detach(e)
  local fx = e.fxChild137
  if fx then
    fx.fxParent137 = nil
    -- an action-3 effect without its parent is deleted on its next frame (parent == NULL); others play out
    if fx.fxAct137 == 3 then fx.deleted = true end
  end
  e.fxChild137 = nil
end

return M
