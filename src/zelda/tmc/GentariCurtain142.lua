-- Round 142: GENTARI_CURTAIN ($58), the red curtain on the west wall of the
-- Minish elder Gentari's house (Minish House Interiors, GentariMain).  An
-- R27A module (spawnObject).  Before this round the object had no code: it
-- fell through to Field's plain-object path, which played its animation as
-- an NPC's, put no tiles under it (Link walked through it whatever the
-- story) and never showed it drawn back.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/gentariCurtain.c, the room's
-- entity lists): the curtain's flags field (+$86) is the list entry's
-- paramC >> 16 (M_ELDER_TALK2ND, set by Gentari's script when he opens it).
--   * Init, flags set: action 3, x + 2, collision layer 2 / priority 3,
--     animation 1 (drawn back) -- nothing else.
--   * Init, flags clear: x + 2, layer 1 / priority 6, the bottom-layer tiles
--     at (x, y + 8) and (x, y - 8) remembered and set to SPECIAL_TILE_34 (a
--     solid tile: the curtain blocks the doorway), animation 0 shown without
--     stepping; the next frame finds the MINISH_SIZED_ARCHWAY type 2 behind
--     it (layer 1, priority 7) and goes to action 1.
--   * Action 1 waits for the flags; action 2 steps animation 0 one frame a
--     frame (UpdateAnimationSingleFrame) until its last keyframe, then puts
--     both tiles back, the archway on layer 2 / priority 4, the curtain on
--     layer 2 / priority 3 and animation 1.  Nothing else opens it: no
--     collision, so the sword, a roll or a push do nothing to it.
-- No ROM data here: SPECIAL_TILE_34, the object ids and the offsets are code
-- constants of the decomp's functions; the sprite and its animations come
-- from the player's ROM import (the object definition).
local M = {}

M.OBJ, M.ARCHWAY, M.ARCHWAY_TYPE = 0x58, 0x6F, 2
M.SPECIAL_TILE_34 = 0x4022
M.OFF = false

local function tileAt(r, x, y)
  local tx, ty = math.floor(x / 16), math.floor(y / 16)
  if tx < 0 or ty < 0 or tx >= r.tw or ty >= r.th then return nil end
  return tx, ty, ty * r.tw + tx
end

-- SetTile(SPECIAL_TILE_34, pos, LAYER_BOTTOM), remembering what was there
local function block(f, e, x, y)
  local r = f.room
  local tx, ty, i = tileAt(r, x, y)
  if not tx then return end
  local saved = { tx = tx, ty = ty, i = i, map = r.maps.bottom[i], coll = r.coll[1][i],
                  typeOnly = r.typeOnly and r.typeOnly["bottom" .. i], keep = r.keepGfx and r.keepGfx["bottom" .. i] }
  e.c142tiles[#e.c142tiles + 1] = saved
  r:setTile(1, tx, ty, M.SPECIAL_TILE_34)
end

-- SetTile(tileIndex, pos, LAYER_BOTTOM): the remembered tile back
local function unblock(f, e)
  local r = f.room
  for _, s in ipairs(e.c142tiles or {}) do
    if r == e.c142room then
      r.maps.bottom[s.i] = s.map
      r.coll[1][s.i] = s.coll
      if r.typeOnly then r.typeOnly["bottom" .. s.i] = s.typeOnly end
      if r.keepGfx then r.keepGfx["bottom" .. s.i] = s.keep end
      r.dirty = true
    end
  end
  e.c142tiles = {}
end

local function findArchway(f)
  for _, o in ipairs(f.entities) do
    if o.kind == 6 and o.id == M.ARCHWAY and (o.form or 0) == M.ARCHWAY_TYPE and not o.deleted then return o end
  end
  return nil
end

-- collisionLayer + spritePriority.b0 + UpdateSpriteForCollisionLayer (the
-- OAM priority follows the layer: Priority.oam).  The archway's own round-7
-- overLink sort is dropped here, so b0 alone orders it against the curtain.
local function setLayer(e, layer, prio)
  e.layer = layer
  e.spritePriority = prio
  e.overLink, e.oamPrio = false, nil
end

local function show(e, anim)
  e.objAnim = anim
  e.forceAnim = anim
  e.animIndex = nil -- InitAnimationForceUpdate: Field sets it again from objAnim
end

function M.spawnObject(D, e)
  if e.id ~= M.OBJ or M.OFF then return nil end
  local f = D.field
  local def = f:objects():def(M.OBJ, e.form or 0)
  if not def then return nil end
  f:objects():dress(e, def, 0)
  e.flagSpec = e.flag -- the entity's flags field: paramC >> 16
  e.c142 = true
  e.c142tiles = {}
  e.c142room = f.room
  e.x = e.x + 2
  if D:check(e.flagSpec) then
    e.c142act = 3
    setLayer(e, 2, 3)
    show(e, 1)
  else
    e.c142act = 0 -- subAction 1: the archway is looked up on the next frame
    setLayer(e, 1, 6)
    block(f, e, e.x, e.y + 8)
    block(f, e, e.x, e.y - 8)
    show(e, 0)
  end
  e.extUpdate = M.update
  D:track(e)
  return e
end

function M.update(D, e)
  local f = D.field
  if e.c142room ~= f.room then return end
  if e.c142act == 3 and not e.c142arch then
    -- opened before the room loaded: the archway keeps its own layer 2 / b0 4 (minishSizedArchway.c),
    -- under the curtain's b0 3
    e.c142arch = true
    local a = findArchway(f)
    if a then setLayer(a, 2, 4) end
  end
  if e.c142act == 0 then
    e.c142act = 1
    e.child = findArchway(f)
    if e.child then setLayer(e.child, 1, 7) end
  elseif e.c142act == 1 then
    if D:check(e.flagSpec) then e.c142act = 2 end
  elseif e.c142act == 2 then
    if e.animIndex ~= 0 then e.anim:set(f.assets:sprite(e.sprite), 0, true); e.animIndex = 0 end
    e.anim:update(1)
    if e.anim.done then
      e.c142act = 3
      unblock(f, e)
      if e.child then setLayer(e.child, 2, 4) end
      e.c142arch = true
      setLayer(e, 2, 3)
      show(e, 1)
    end
  end
end

return M
