-- Round 142: TREE_THORNS ($9E), the thorny vines over a tree's door until
-- its Kinstone fusion (WORLD_EVENT_TYPE_7 with an entity: the Minish Woods
-- tree, the Hyrule Field trees).  An R27A module (spawnObject).  Before
-- this round the object was only a picture (ObjStatic's frame 1): no tiles,
-- no top part, no contact -- Link walked through the vines into the tree.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/treeThorns.c, kinstone.c
-- sub_0801876C, worldEvent/worldEvent7.c):
--   * Type 0 (loaded by sub_0801876C while the event's Kinstone is not
--     fused): spritePriority.b0 6, COLLISION_ON, frameIndex 1, collision
--     layer 1, collisionFlags 7, hurtType $48, hitType $7A, collisionMask 1,
--     hitbox gHitbox_1; SetTile(SPECIAL_TILE_102) one tile left of its own
--     tile and SetTile(SPECIAL_TILE_101) on it (bottom layer: solid, the
--     door is shut); a TREE_THORNS type 1 child at the same position.
--   * Type 1: frameIndex 0, layer 2 (the vines' top over Link), b0 6.
--   * Contact: gCollisionMtx[$7A * 34 + Link's hurtType] (read from the
--     player's ROM) -- Link pressing into the vines is hurt and knocked
--     back.  Nothing of Link's removes them (no code path in treeThorns.c);
--     WorldEvent_7_2 deletes the thorns and their child when the Kinstone
--     is fused, and a later load does not create them.
-- SIMPLIFIED: the shield is not a separate contact (Link's body is tested).
-- No ROM data here: the ids, tile numbers, offsets, hit / hurt types and
-- the Wisp's enemy id (whose definition carries gHitbox_1, read from the
-- import) are code constants of the decomp's functions.
local M = {}

M.OBJ = 0x9E
M.SPECIAL_TILE_101, M.SPECIAL_TILE_102 = 0x4065, 0x4066
M.HIT_TYPE, M.HURT_TYPE = 0x7A, 0x48
M.WISP = 0x22 -- gEnemyDefinition_34 uses gHitbox_1
M.OFF = false

local function hitbox1(f)
  local okE, en = pcall(function() return f:enemies() end)
  local d = okE and en and en.def and en:def(M.WISP, 0)
  local hb = d and d.hitbox
  if hb and hb.w then return { x = hb.x or 0, y = hb.y or 0, w = hb.w, h = hb.h } end
  return nil
end

local function setTile(f, e, tx, ty, t)
  local r = f.room
  if tx < 0 or ty < 0 or tx >= r.tw or ty >= r.th then return end
  local i = ty * r.tw + tx
  e.t142tiles[#e.t142tiles + 1] = { tx = tx, ty = ty, i = i, map = r.maps.bottom[i], coll = r.coll[1][i],
    typeOnly = r.typeOnly and r.typeOnly["bottom" .. i], keep = r.keepGfx and r.keepGfx["bottom" .. i] }
  r:setTile(1, tx, ty, t)
end

function M.spawnObject(D, e)
  if e.id ~= M.OBJ or M.OFF then return nil end
  local f = D.field
  local O = f:objects()
  local def = O:def(M.OBJ, e.form or 0) or O:def(M.OBJ, 0)
  if not def then return nil end
  O:dress(e, def, 0)
  e.t142 = true
  e.spritePriority = 6
  if (e.form or 0) ~= 0 then
    e.staticFrame, e.layer = 0, 2
    D:track(e)
    return e
  end
  e.staticFrame, e.layer = 1, 1
  e.hitType, e.hurtType, e.collisionMask = M.HIT_TYPE, M.HURT_TYPE, 1
  e.hitbox = hitbox1(f)
  e.t142tiles, e.t142room = {}, f.room
  local tx, ty = math.floor(e.x / 16), math.floor(e.y / 16)
  setTile(f, e, tx - 1, ty, M.SPECIAL_TILE_102)
  setTile(f, e, tx, ty, M.SPECIAL_TILE_101)
  -- CreateObject(TREE_THORNS, 1, 0) + CopyPosition
  local cdef = O:def(M.OBJ, 1) or def
  local c = { kind = 6, id = M.OBJ, form = 1, x = e.x, y = e.y, z = 0, animationState = 0, field80 = 0, field82 = 0,
              interactType = 0, dungeon = true, layer = 2, spritePriority = 6, t142 = true }
  O:dress(c, cdef, 0)
  c.staticFrame = 0
  e.child = c
  f.entities[#f.entities + 1] = c
  e.extUpdate = M.update
  D:track(e)
  return e
end

-- arm_CalcCollision's contact with Link and the matrix entry's effect on him
function M.update(D, e)
  local f = D.field
  if e.t142room ~= f.room then return end
  if e.deleted or e.hidden then return end
  local p = f.player
  if not p or p.state == "dead" or (p.invuln or 0) > 0 or (p.z or 0) > 8 then return end
  local HB = require("src.zelda.tmc.Hitboxes")
  local pb = HB.player(f, p)
  local hb = e.hitbox
  if not pb or not hb then return end
  if (p.layer or 1) ~= 1 and (p.layer or 1) ~= 3 then return end -- collision layer 1 only
  local dx = (math.floor(p.x) + pb.x) - (math.floor(e.x) + hb.x)
  local dy = (math.floor(p.y) + pb.y) - (math.floor(e.y) + hb.y)
  if math.abs(dx) > pb.w + hb.w or math.abs(dy) > pb.h + hb.h then return end
  local okE, en = pcall(function() return f:enemies() end)
  if not (okE and en and en.mtx and en.mtx ~= "") then return end
  local ht = HB.hurtType(p)
  if HB.handler(en.mtx, M.HIT_TYPE, ht) then return end -- a handler entry: none for this row's Link columns
  local s = en:settings(M.HIT_TYPE, ht)
  if not s or (s.tgtDmg == 0 and s.orgKbDur == 0) then return end
  e.t142touch = (e.t142touch or 0) + 1
  if p:hurt(math.max(s.tgtDmg, 1), e.x, e.y) then
    p.invuln = math.max(s.orgIfr, 30)
    p.timer = math.max(s.orgKbDur, 4)
    local ks = (s.orgKbSpd * 16) / 256
    local ddx, ddy = p.x - e.x, p.y - e.y
    local d = math.max(0.01, math.sqrt(ddx * ddx + ddy * ddy))
    p.kbx, p.kby = ddx / d * ks, ddy / d * ks
  end
end

return M
