-- One Minish Cap room: its two BG layers, collision, exits and entity lists.
--
-- Collision follows the cartridge (src/playerUtils.c sub_0807BBE4 and
-- src/movement.c IsTileCollision): every 16x16 metatile of a layer has a
-- collision byte = gMapTileTypeToCollisionData[tileType[metatile]] (or the
-- special-tile table for metatile ids >= $4000, or the room's own collision
-- map when it ships one).  A byte below $10 is four 8x8 quarters (bit 3
-- top-left, 2 top-right, 1 bottom-left, 0 bottom-right, $0F solid); $FF
-- and $10+ pick one of the partial shapes (diagonals, 3/8 strips) through
-- the cartridge's shape lookup, tested per pixel against its masks.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local Room = {}
Room.__index = Room

-- IsPosInTransitionRect's half extents per area-warp shape (scroll.c)
local SHAPE_HALF = require("src.zelda.tmc.RomTables").t("Room.SHAPE_HALF")

function Room.load(assets, area, room)
  local maps = assets:roomMaps(area, room)
  if not maps then return nil, "no room " .. area .. ":" .. room end
  -- round 15: every load starts from the ROM's map, as LoadRoomGfx does
  -- (gMapBottom / gMapTop are reloaded on each room entry).  The cached
  -- tables were edited in place by setTile, so a cut bush stayed cut, and
  -- a special tile ($4000+, drawn from the room's keepGfx) came back
  -- without its graphic on the next visit or in a neighbour (View.lua):
  -- a hole in the floor.
  do
    local c = {}
    for k, v in pairs(maps) do c[k] = v end
    for _, name in ipairs({ "bottom", "top" }) do
      local t = {}
      for i, v in pairs(maps[name] or {}) do t[i] = v end
      c[name] = t
    end
    maps = c
  end
  local h = maps.header
  local self = setmetatable({
    assets = assets, area = area, room = room,
    x = h.x, y = h.y, width = h.w, height = h.h,
    tw = maps.w, th = maps.h, maps = maps,
    exits = h.exits or {}, entities = h.entities or {},
    tileEntities = h.tileEntities or {},
    areaInfo = assets:area(area),
  }, Room)
  self.atlas = assets:atlas(area, h.ts)
  -- round 37: the tile types come from the area's gAreaTiles, not from the
  -- tileset (a room whose tileset index is out of range still collides)
  self.types = self.atlas and self.atlas.types or require("src.zelda.tmc.R37").areaTypes(assets, area)
  self:buildCollision()
  self:buildBatches()
  return self
end

function Room:buildCollision()
  local A = self.assets
  local types = self.types or (self.atlas and self.atlas.types) or { bottom = {}, top = {} }
  self.coll = {}
  for layer, name in ipairs({ "bottom", "top" }) do
    local m = self.maps[name]
    local t = types[name] or {}
    local c = {}
    for i = 0, self.tw * self.th - 1 do
      local mt = m[i] or 0
      local v
      if mt >= 0x4000 then
        v = A.specialCollision[mt - 0x4000] or 0
      else
        v = A.typeCollision[t[mt] or 0] or 0
      end
      c[i] = v
    end
    self.coll[layer] = c
  end
  if self.maps.collisionOverride then
    for i, v in pairs(self.maps.collisionOverride) do self.coll[1][i] = v end
  end
  -- round 29: sub_0807C5B0 (playerUtils.c, end of LoadRoomGfx for the
  -- house-type areas): the top map's collision is merged into the bottom
  -- one (top < $10 ORs into a bottom < $10; top >= $10 replaces it), so
  -- Link on layer 1 is stopped by the furniture drawn on BG1 (beds,
  -- tables, shelves in Link's house could be walked through)
  if Room.MERGE_TOP_AREAS[self.area or -1] and self.coll[2] then
    local bot, top = self.coll[1], self.coll[2]
    for i, ct in pairs(top) do
      if ct ~= 0 then
        if ct >= 0x10 then bot[i] = ct
        else
          local cb = bot[i] or 0
          if cb < 0x10 then bot[i] = bit.bor(ct, cb) end
        end
      end
    end
  end
end
-- AREA_HOUSE_INTERIORS_1..3, TREE_INTERIORS, DOJOS, MINISH_CRACKS,
-- HOUSE_INTERIORS_4, WIND_TRIBE_TOWER, EZLO_CUTSCENE (LoadRoomGfx's switch;
-- same list as Priority.BG1_PRIO2_AREAS)
Room.MERGE_TOP_AREAS = { [0x21] = true, [0x22] = true, [0x23] = true, [0x24] = true, [0x25] = true,
  [0x27] = true, [0x28] = true, [0x30] = true, [0x38] = true }

-- Rebuild one cell after the map changes (a cut bush, an opened chest).
function Room:setTile(layer, tx, ty, metatile)
  local name = layer == 2 and "top" or "bottom"
  local i = ty * self.tw + tx
  -- round 8: a special tile ($4000+) changes the tile's type only; the
  -- cell keeps the graphic it had
  local old = self.maps[name][i]
  if metatile >= 0x4000 and old and old < 0x4000 then
    self.keepGfx = self.keepGfx or {}
    self.keepGfx[name .. i] = old
  end
  self.maps[name][i] = metatile
  if self.typeOnly then self.typeOnly[name .. i] = nil end -- round 41
  local t = (self.types or (self.atlas and self.atlas.types) or {})[name] or {}
  local v
  if metatile >= 0x4000 then v = self.assets.specialCollision[metatile - 0x4000] or 0
  else v = self.assets.typeCollision[t[metatile] or 0] or 0 end
  -- round 149: GetLayerByIndex -- any layer but LAYER_TOP (2) is gMapBottom; Link on layer 3 (both, a bridge's
  -- end) cutting grass crashed here (coll[3] is nil; object error in Castor Wilds)
  self.coll[layer == 2 and 2 or 1][i] = v
  self.dirty = true
end

function Room:tileType(layer, tx, ty)
  local name = layer == 2 and "top" or "bottom"
  if self.typeOnly then -- round 41: Room:setTypeOnly
    local ov = self.typeOnly[name .. (ty * self.tw + tx)]
    if ov then return ov end
  end
  local mt = self.maps[name][ty * self.tw + tx]
  if not mt then return nil end
  if mt >= 0x4000 then return mt end
  local t = (self.types or (self.atlas and self.atlas.types) or {})[name]
  return t and t[mt], mt
end

-- round 41: SetTileType with a type the layer's tileset has no metatile for
-- (LoadRoomTileSet leaves tileIndices[type] = $FFFF): the cell's map entry
-- is $FFFF (nothing drawn here), its collision and act tile still come from
-- the type (gMapTileTypeToCollisionData / ActTile).  A pushed block on the
-- Cave of Flames' top layer leaves TILE_TYPE_32 / 33, which only the bottom
-- tileset has: the block stayed where it was as well ($50:08).
function Room:setTypeOnly(layer, tx, ty, ttype)
  local name = layer == 2 and "top" or "bottom"
  local i = ty * self.tw + tx
  self.maps[name][i] = 0xFFFF
  self.typeOnly = self.typeOnly or {}
  self.typeOnly[name .. i] = ttype
  self.coll[layer == 2 and 2 or 1][i] = self.assets.typeCollision[ttype] or 0
  self.dirty = true
end

-- per-pixel collision for collisionType 0 (the player and most NPCs)
function Room:isSolid(x, y, layer)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or y < 0 or x >= self.width or y >= self.height then return true end
  local c = self.coll[layer or 1] or self.coll[1] -- round 23: a room without a top collision map
  local v = c[rshift(y, 4) * self.tw + rshift(x, 4)] or 0
  if v == 0 then return false end
  if v < 0x10 then
    if v == 0x0F then return true end
    local q = v
    if band(y, 8) == 0 then q = rshift(q, 2) end
    if band(x, 8) == 0 then q = rshift(q, 1) end
    return band(q, 1) ~= 0
  end
  local A = self.assets
  local shape
  if v == 0xFF then shape = 1
  else shape = A.shapeLookup and A.shapeLookup[v - 0x10] or 1 end
  if shape == 0 then return false end
  if shape == 1 or not A.shapeMasks then return true end
  local mask = A.shapeMasks[shape - 2]
  if not mask then return true end
  return band(rshift(mask[band(y, 15)] or 0, band(x, 15)), 1) ~= 0
end

-- round 9: Link's tile test (asm/src/player.s sub_080086D8).  `tab` is the
-- state table (0 normal .. 6, Layout.PLAYER_COLL_SHAPES); `swim` makes
-- every partial value (< $10) count as full, as while swimming.  Falls back
-- to isSolid when the cache has no player tables.
function Room:isSolidPlayer(x, y, layer, tab, swim)
  local A = self.assets
  if not A.playerShapes then return self:isSolid(x, y, layer) end
  x, y = math.floor(x), math.floor(y)
  if x < 0 or y < 0 or x >= self.width or y >= self.height then return true end
  local c = self.coll[layer == 2 and 2 or 1]
  local v = c[rshift(y, 4) * self.tw + rshift(x, 4)] or 0
  if v < 0x10 then
    if v == 0 then return false end
    if swim then v = 0x0F end
    local q = v
    if band(y, 8) == 0 then q = rshift(q, 2) end
    if band(x, 8) == 0 then q = rshift(q, 1) end
    return band(q, 1) ~= 0
  end
  if v == 0xFF then return true end
  local shape = (A.playerShapes[tab or 0] or A.playerShapes[0])[v - 0x10]
  local rows = shape and A.playerMasks[shape]
  if not rows then return true end
  return band(rshift(rows[band(y, 15)] or 0, 15 - band(x, 15)), 1) ~= 0
end

-- ---------------------------------------------------------------------------
-- drawing: one SpriteBatch per layer
-- ---------------------------------------------------------------------------
function Room:buildBatches()
  self.batches = {}
  if self.maps.special and not self.specialImg then -- round 10: SpecialBg.lua
    local ok, img = pcall(require("src.zelda.tmc.SpecialBg").build, self)
    self.specialImg = ok and img or false
  end
  if not self.atlas or self.maps.special then return end
  for _, name in ipairs({ "bottom", "top" }) do
    local img = self.atlas[name]
    local batch = love.graphics.newSpriteBatch(img, self.tw * self.th, "static")
    local quads = self.atlas.quads
    if not quads then
      quads = {}
      self.atlas.quads = quads
    end
    local m = self.maps[name]
    for ty = 0, self.th - 1 do
      for tx = 0, self.tw - 1 do
        local t = m[ty * self.tw + tx] or 0
        if t >= 0x4000 and self.keepGfx then t = self.keepGfx[name .. (ty * self.tw + tx)] or 0 end -- round 8
        if t > 0 and t < 0x800 then
          local q = quads[t]
          if not q then
            q = love.graphics.newQuad((t % 32) * 16, math.floor(t / 32) * 16, 16, 16, 512, 1024)
            quads[t] = q
          end
          batch:add(q, tx * 16, ty * 16)
        end
      end
    end
    self.batches[name] = batch
  end
  self:buildAnimBatches()
  self.dirty = false
end

-- overlay batches for the BG tile animations: the cells whose metatile an
-- animation rewrites, drawn from that animation's packed frame atlas
function Room:buildAnimBatches()
  self.animBatches = {}
  local anims = self.atlas and self.atlas.anims
  if not anims then return end
  self.animState = self.animState or {}
  for ai, anim in ipairs(anims) do
    self.animState[ai] = self.animState[ai] or { frame = 1, timer = anim.timers[1] or 8 }
    for name, L in pairs(anim.layers) do
      local m = self.maps[name]
      local img = L.images[self.animState[ai].frame] or L.images[1]
      local batch
      for ty = 0, self.th - 1 do
        for tx = 0, self.tw - 1 do
          local t = m[ty * self.tw + tx]
          local s = t and L.slots[t]
          if s then
            batch = batch or love.graphics.newSpriteBatch(img, 256, "static")
            local q = love.graphics.newQuad((s % 32) * 16, math.floor(s / 32) * 16, 16, 16, 512, L.h)
            batch:add(q, tx * 16, ty * 16)
          end
        end
      end
      if batch then
        self.animBatches[#self.animBatches + 1] = { anim = ai, layer = name, batch = batch, images = L.images }
      end
    end
  end
end

-- UpdateBgAnimations: each animation counts down and steps to its next
-- frame (looping), one frame per tick
function Room:updateAnims()
  local anims = self.atlas and self.atlas.anims
  if not (anims and self.animState) then return end
  for ai, anim in ipairs(anims) do
    local st = self.animState[ai]
    if st then
      st.timer = st.timer - 1
      if st.timer <= 0 then
        st.frame = st.frame % #anim.timers + 1
        st.timer = anim.timers[st.frame] or 8
        for _, b in ipairs(self.animBatches or {}) do
          if b.anim == ai then b.batch:setTexture(b.images[st.frame] or b.images[1]) end
        end
      end
    end
  end
end

function Room:drawLayer(name, camX, camY)
  if self.dirty then self:buildBatches() end
  local b = self.batches[name]
  if b then love.graphics.draw(b, -math.floor(camX), -math.floor(camY)) end
  if name == (self.specialTop and "top" or "bottom") and self.specialImg then love.graphics.draw(self.specialImg, -math.floor(camX), -math.floor(camY)) end
  for _, ab in ipairs(self.animBatches or {}) do
    if ab.layer == name then love.graphics.draw(ab.batch, -math.floor(camX), -math.floor(camY)) end
  end
end

-- swap in a tileset manager's graphics (Assets:atlas `swap`); same
-- metatiles and collision, new pixels
function Room:applySwap(swap)
  local atlas = self.assets:atlas(self.area, self.maps.header.ts, swap)
  if atlas and atlas ~= self.atlas then
    self.atlas = atlas
    self:buildBatches()
  end
end

function Room:backdrop()
  return self.atlas and self.atlas.backdrop or { 0, 0, 0 }
end

-- ---------------------------------------------------------------------------
-- exits (src/scroll.c)
-- ---------------------------------------------------------------------------
-- area / area2 warps whose rectangle holds (x, y)
function Room:areaExitAt(x, y)
  for _, e in ipairs(self.exits) do
    if e.warpType == 1 or e.warpType == 3 then
      local s = SHAPE_HALF[e.shape] or SHAPE_HALF[0]
      if math.abs(x - e.startX) <= s[1] and math.abs(y - e.startY) <= s[2] then
        return e
      end
    end
  end
  return nil
end

-- border warps for leaving through edge `dir` (0 N, 1 E, 2 S, 3 W)
function Room:borderExit(dir, x, y)
  local mask
  if dir == 0 then mask = (self.width / 2 < x) and 0x02 or 0x01
  elseif dir == 1 then mask = (self.height / 2 < y) and 0x08 or 0x04
  elseif dir == 2 then mask = (self.width / 2 < x) and 0x20 or 0x10
  else mask = (self.height / 2 < y) and 0x80 or 0x40 end
  for _, e in ipairs(self.exits) do
    if (e.warpType == 0 or e.warpType == 2) and band(e.shape, mask) ~= 0 then return e end
  end
  return nil
end

return Room
