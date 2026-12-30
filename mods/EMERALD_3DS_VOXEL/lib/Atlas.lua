-- The metatile atlas: one composite texture per tileset pair.
--
-- Emerald 3DS composes every metatile's two layers into one 16x16 slot
-- (voxel_atlas.c).  This engine already bakes the two layers as two sheets
-- (TileRenderer.gen3SheetsFor: `bottom`, opaque, colour 0 the backdrop; and
-- `top`, colour 0 clear), slot = metatile id, with every animated metatile's
-- other frames in extra slots past the statics.  So the atlas here is a
-- canvas the size of the static grid plus one slot per ground variant:
--
--   slot id            the metatile (0..511 primary, 512.. secondary)
--   statics + v        ground variant v of buildings.bin, drawn only when
--                      its layout's tileset is this pair's (atlas id 1024+v)
--
-- and each frame the animated metatiles (and the variants made from them)
-- are redrawn into their slots from the frame the engine is showing, which
-- is how the sea keeps moving under a rock modelled in it.

local V = ...
local Data = V.require("Data")
local TreeArt = V.require("TreeArt")                                     -- e3ds14: the tufts

local Atlas = {}
Atlas.TUFT_FIRST = 1152 + 512                                            -- e3ds14: after the 512 cut ids

local atlases = setmetatable({}, { __mode = "k" })

local function cols()
  return require("src.render.Gen3Tiles").SHEET_COLS
end

-- The engine's sheet record for a map: the one its own renderer draws with.
local function recordOf(map)
  local r = map and map.renderer
  return r and r.gen3 or nil
end

local function quadFor(record, slot, qx, qy, size)
  local c = cols()
  return love.graphics.newQuad((slot % c) * 16 + (qx or 0), math.floor(slot / c) * 16 + (qy or 0),
                               size or 16, size or 16, record.width, record.height)
end

-- Draw metatile `from` (a sheet slot) into the canvas at slot `to`, hiding
-- the upper-layer quadrants set in `hidden` (bit 2*row + col).
local function compose(atlas, from, to, hidden)
  local record, c = atlas.record, atlas.cols
  local tx, ty = (to % c) * 16, math.floor(to / c) * 16
  love.graphics.draw(record.bottom, quadFor(record, from), tx, ty)
  if not hidden or hidden == 0 then
    love.graphics.draw(record.top, quadFor(record, from), tx, ty)
    return
  end
  for q = 0, 3 do
    if math.floor(hidden / 2 ^ q) % 2 == 0 then
      local qx, qy = (q % 2) * 8, math.floor(q / 2) * 8
      love.graphics.draw(record.top, quadFor(record, from, qx, qy, 8), tx + qx, ty + qy)
    end
  end
end

-- A cut tile: metatile `from` composed at `slot`, then every background
-- pixel (bit x of rows[y] set) cleared to transparent.  Drawn into the
-- canvas that is already bound.
function Atlas.composeCut(atlas, from, slot, rows)
  compose(atlas, from, slot, 0)
  local c = atlas.cols
  local tx, ty = (slot % c) * 16, math.floor(slot / c) * 16
  local pts = {}
  for y = 0, 15 do
    local r = rows[y]
    for x = 0, 15 do
      if math.floor(r / 2 ^ x) % 2 == 1 then
        pts[#pts + 1] = tx + x + 0.5
        pts[#pts + 1] = ty + y + 0.5
      end
    end
  end
  if #pts > 0 then
    love.graphics.push("all")
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(0, 0, 0, 0)
    love.graphics.points(pts)
    love.graphics.pop()
  end
end

-- e3ds26: a relief cut tile as voxel_atlas.c CutPlanOf composes it: clear
-- only where its straight diagonals leave the background (CutClear), and the
-- background pixels they take in drawn with the rock pixel beside (CutFringe).
local fringeQuad26                                                       -- e3ds26
function Atlas.composeCutDiag(atlas, from, slot, rows)                   -- e3ds26
  local CutDiag = V.require("CutDiag")
  if not CutDiag.on() then return Atlas.composeCut(atlas, from, slot, rows) end
  local plan = CutDiag.plan(rows)
  Atlas.composeCut(atlas, from, slot, plan.clear)
  if #plan.fringe == 0 then return end
  local record, c, sc = atlas.record, atlas.cols, cols()
  local tx, ty = (slot % c) * 16, math.floor(slot / c) * 16
  local fx, fy = (from % sc) * 16, math.floor(from / sc) * 16
  fringeQuad26 = fringeQuad26 or love.graphics.newQuad(0, 0, 1, 1, record.width, record.height)
  love.graphics.push("all")
  for _, f in ipairs(plan.fringe) do
    fringeQuad26:setViewport(fx + f[3], fy + f[4], 1, 1, record.width, record.height)
    love.graphics.setBlendMode("replace")
    love.graphics.draw(record.bottom, fringeQuad26, tx + f[1], ty + f[2])
    love.graphics.setBlendMode("alpha", "alphamultiply")
    love.graphics.draw(record.top, fringeQuad26, tx + f[1], ty + f[2])
  end
  love.graphics.pop()
end

-- Does ground variant `var` belong to the pair `layout` draws with?  The
-- variant's own layout names the tileset it was made from: its primary for a
-- metatile < 512, else its secondary.
function Atlas.variantFits(var, layout)
  local L = Data.layouts
  local mine, theirs = L and L[layout], L and L[var.layout]
  if not (mine and theirs) then return false end
  if var.metatile < 512 then return mine.primary == theirs.primary end
  return mine.secondary == theirs.secondary
end

function Atlas.forMap(map)
  local record = recordOf(map)
  if not (record and record.bottom and record.top) then return nil end
  local layout = map.def and map.def.layoutId
  local key = record
  local hit = atlases[key]
  if hit then return hit end

  local c = cols()
  local statics = record.metatiles or 0
  local atlas = { record = record, cols = c, statics = statics, variantSlot = {}, layout = layout,
                  byMetatile = {} }
  local slots = statics
  for v, var in pairs((Data.buildings and Data.buildings.variants) or {}) do
    if v < 128 and var.metatile < statics and Atlas.variantFits(var, layout) then
      atlas.variantSlot[v] = slots
      local list = atlas.byMetatile[var.metatile] or {}
      list[#list + 1] = v
      atlas.byMetatile[var.metatile] = list
      slots = slots + 1
    end
  end
  -- the relief's cut tiles: the metatile with its background made clear
  atlas.cutSlot, atlas.cutsByMetatile = {}, {}
  for k, var in pairs((Data.relief and Data.relief.cutVariants) or {}) do
    if var.metatile < statics and Atlas.variantFits(var, layout) then
      atlas.cutSlot[k] = slots
      local list = atlas.cutsByMetatile[var.metatile] or {}
      list[#list + 1] = k
      atlas.cutsByMetatile[var.metatile] = list
      slots = slots + 1
    end
  end
  -- e3ds14: the tufts (voxel_atlas.c TuftSourceOf): a tall grass tile with
  -- the ground it grows on clear, on the pairs that draw it -- the General's
  -- with any secondary, another's with its own (atlas id TUFT_FIRST + i)
  atlas.tuftSlot, atlas.tuftsByMetatile = {}, {}                         -- e3ds14
  local LP = Data.layouts and Data.layouts[layout]                       -- e3ds14
  if LP and LP.primary == "gTileset_General" and statics > TreeArt.TUFT_SHAPE then   -- e3ds14
    for i, t in ipairs(TreeArt.TUFTS) do
      if (t.sec == nil or t.sec == LP.secondary) and t.metatile < statics and t.floor < statics then
        atlas.tuftSlot[i - 1] = slots
        local list = atlas.tuftsByMetatile[t.metatile] or {}
        list[#list + 1] = i - 1
        atlas.tuftsByMetatile[t.metatile] = list
        slots = slots + 1
      end
    end
  end
  -- one slot of flat colours for the parts Emerald 3DS draws untextured
  -- (voxel_atlas.c sSolidColors): a television's grey stand and black body
  atlas.solidSlot = slots
  slots = slots + 1
  atlas.width = c * 16
  atlas.height = math.max(16, math.ceil(slots / c) * 16)
  -- e3ds2: dpiscale 1 -- a texel per atlas pixel.  The default is the
  -- display's (a phone's density), which made this atlas 2-3.5x larger each
  -- way on Android: past the texture limit there (nothing built), and where
  -- it fitted, tiles resampled at a fractional scale.
  local ok, canvas = pcall(love.graphics.newCanvas, atlas.width, atlas.height, { dpiscale = 1 })
  if not ok then
    V.log("atlas %dx%d could not be made: %s", atlas.width, atlas.height, tostring(canvas))   -- e3ds2
    return nil
  end
  canvas:setFilter("nearest", "nearest")
  canvas:setWrap("clamp", "clamp")
  atlas.canvas = canvas

  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setBlendMode("alpha", "alphamultiply")
  -- the static grid in one go: bottom, then top over it, same layout
  local sheetW, sheetH = record.width, record.height
  local staticH = math.ceil(statics / c) * 16
  local q = love.graphics.newQuad(0, 0, sheetW, math.min(staticH, sheetH), sheetW, sheetH)
  love.graphics.draw(record.bottom, q, 0, 0)
  love.graphics.draw(record.top, q, 0, 0)
  do
    local sx, sy = (atlas.solidSlot % c) * 16, math.floor(atlas.solidSlot / c) * 16
    for k, rgb in ipairs(Atlas.SOLIDS) do
      love.graphics.setColor(rgb[1] / 31, rgb[2] / 31, rgb[3] / 31, 1)
      love.graphics.rectangle("fill", sx + ((k - 1) % 4) * 4, sy + math.floor((k - 1) / 4) * 4, 4, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  for v, slot in pairs(atlas.variantSlot) do
    local var = Data.buildings.variants[v]
    compose(atlas, var.metatile, slot, var.quarters)
  end
  for k, slot in pairs(atlas.cutSlot) do
    Atlas.composeCutDiag(atlas, Data.relief.cutVariants[k].metatile, slot, Data.relief.cutVariants[k].rows)   -- e3ds26
  end
  love.graphics.pop()
  -- e3ds14: the tufts, once the General's grass is in the canvas to read
  if next(atlas.tuftSlot) then
    local clear = Atlas.tuftMask or Atlas.readTuftMask(atlas)
    if clear then
      love.graphics.push("all")
      love.graphics.setCanvas(canvas)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.setBlendMode("alpha", "alphamultiply")
      for i, slot in pairs(atlas.tuftSlot) do
        Atlas.composeCut(atlas, TreeArt.TUFTS[i + 1].metatile, slot, clear)
      end
      love.graphics.pop()
    else
      atlas.tuftSlot, atlas.tuftsByMetatile = {}, {}
    end
  end

  atlases[key] = atlas
  return atlas
end

-- e3ds14: TuftClear (voxel_atlas.c): the pixels of a tall grass tile that are
-- the ground it grows on, a bit each (rows[y] bit x): what is reached from the
-- tile's edge through pixels whose colour the grass tile (`floorKey`) has
-- anywhere.  The leaves' highlights share a colour but are closed in by their
-- outline; the ground seen between the leaves stays with the tuft.
-- shapeKey(x, y) / floorKey(x, y): a comparable colour of each 16x16 tile.
function Atlas.tuftClear(shapeKey, floorKey)                             -- e3ds14
  local colours = {}
  for y = 0, 15 do for x = 0, 15 do colours[floorKey(x, y)] = true end end
  local clear, queued, stack = {}, {}, {}
  for y = 0, 15 do clear[y] = 0 end
  for i = 0, 255 do
    local x = i % 16
    if x == 0 or x == 15 or i < 16 or i >= 240 then
      stack[#stack + 1] = i
      queued[i] = true
    end
  end
  local SIDE = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
  while #stack > 0 do
    local at = stack[#stack]
    stack[#stack] = nil
    local x, y = at % 16, math.floor(at / 16)
    if colours[shapeKey(x, y)] then
      clear[y] = clear[y] + 2 ^ x
      for k = 1, 4 do
        local nx, ny = x + SIDE[k][1], y + SIDE[k][2]
        if nx >= 0 and nx < 16 and ny >= 0 and ny < 16 and not queued[ny * 16 + nx] then
          queued[ny * 16 + nx] = true
          stack[#stack + 1] = ny * 16 + nx
        end
      end
    end
  end
  return clear
end

-- e3ds14: the mask read once off the first atlas with the General's grass
-- (the same two primary tiles on every pair): one small read-back per run
function Atlas.readTuftMask(atlas)                                       -- e3ds14
  local c = atlas.cols
  local function tile(id)
    local x, y = (id % c) * 16, math.floor(id / c) * 16
    local ok, data = pcall(atlas.canvas.newImageData, atlas.canvas, 1, 1, x, y, 16, 16)
    if not ok or not data then return nil end
    return function(px, py)
      local r, g, b, a = data:getPixel(px, py)
      return math.floor(r * 255 + 0.5) * 16777216 + math.floor(g * 255 + 0.5) * 65536
           + math.floor(b * 255 + 0.5) * 256 + math.floor(a * 255 + 0.5)
    end
  end
  local shape, ground = tile(TreeArt.TUFT_SHAPE), tile(TreeArt.TUFT_SHAPE_FLOOR)
  if not (shape and ground) then
    V.log("tuft mask could not be read")
    return nil
  end
  Atlas.tuftMask = Atlas.tuftClear(shape, ground)
  return Atlas.tuftMask
end

-- Bring the animated slots to the frame the map's own renderer shows.
function Atlas.animate(atlas, map)
  local record = atlas.record
  if not (record.animSlots and map and map.renderer and map.renderer.gen3AnimFrame) then return end
  local ok, frame = pcall(map.renderer.gen3AnimFrame, map.renderer)
  if not ok or frame == nil or frame == atlas.frame then return end
  if not (pcall(record.bottom.getWidth, record.bottom) and pcall(record.top.getWidth, record.top)) then return end
  atlas.frame = frame
  love.graphics.push("all")
  local okDraw, err = pcall(Atlas.redrawAnimated, atlas, record)
  love.graphics.pop()
  if not okDraw then error(err, 0) end
end

function Atlas.redrawAnimated(atlas, record)
  love.graphics.setCanvas(atlas.canvas)
  love.graphics.setColor(1, 1, 1, 1)
  for id, slots in pairs(record.animSlots) do
    if id < atlas.statics then
      local from = slots[atlas.frame + 1] or id
      local c = atlas.cols
      local tx, ty = (id % c) * 16, math.floor(id / c) * 16
      love.graphics.setScissor(tx, ty, 16, 16)
      love.graphics.clear(0, 0, 0, 0)
      love.graphics.setScissor()
      compose(atlas, from, id, 0)
      for _, v in ipairs(atlas.byMetatile[id] or {}) do
        local slot = atlas.variantSlot[v]
        local sx, sy = (slot % c) * 16, math.floor(slot / c) * 16
        love.graphics.setScissor(sx, sy, 16, 16)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setScissor()
        compose(atlas, from, slot, Data.buildings.variants[v].quarters)
      end
      for _, k in ipairs(atlas.cutsByMetatile[id] or {}) do
        local slot = atlas.cutSlot[k]
        local sx, sy = (slot % c) * 16, math.floor(slot / c) * 16
        love.graphics.setScissor(sx, sy, 16, 16)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setScissor()
        Atlas.composeCutDiag(atlas, from, slot, Data.relief.cutVariants[k].rows)   -- e3ds26
      end
      for _, i in ipairs(atlas.tuftsByMetatile and Atlas.tuftMask and atlas.tuftsByMetatile[id] or {}) do   -- e3ds14
        local slot = atlas.tuftSlot[i]
        local sx, sy = (slot % c) * 16, math.floor(slot / c) * 16
        love.graphics.setScissor(sx, sy, 16, 16)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setScissor()
        Atlas.composeCut(atlas, from, slot, Atlas.tuftMask)
      end
    end
  end
end

-- the flat colours, 5-bit as voxel_atlas.c gives them
Atlas.SOLIDS = { { 18, 13, 8 }, { 13, 9, 6 }, { 14, 14, 15 }, { 8, 8, 9 }, { 26, 24, 22 } }
Atlas.SOLID = { WOOD = 1, WOOD_DARK = 2, GREY = 3, BLACK = 4, SHEET = 5 }

-- A flat colour's UVs: the middle of its 4x4 patch.
function Atlas.solidUV(atlas, k)
  local c = atlas.cols
  local x = (atlas.solidSlot % c) * 16 + ((k - 1) % 4) * 4 + 1
  local y = math.floor(atlas.solidSlot / c) * 16 + math.floor((k - 1) / 4) * 4 + 1
  return x / atlas.width, y / atlas.height, (x + 2) / atlas.width, (y + 2) / atlas.height
end

-- Atlas id -> slot UVs, LOVE's way up: (u0, v0) the slot's north-west texel.
-- nil when the id has no slot on this pair.
function Atlas.uv(atlas, id)
  local slot
  if id < 1024 then
    if id >= atlas.statics then return nil end
    slot = id
  elseif id < 1152 then
    slot = atlas.variantSlot[id - 1024]
    if not slot then return nil end
  elseif id >= Atlas.TUFT_FIRST then                                     -- e3ds14: a tuft
    slot = atlas.tuftSlot and atlas.tuftSlot[id - Atlas.TUFT_FIRST]
    if not slot then return nil end
  else
    slot = atlas.cutSlot and atlas.cutSlot[id - 1152]
    if not slot then return nil end
  end
  local c = atlas.cols
  local x, y = (slot % c) * 16, math.floor(slot / c) * 16
  -- flick2: a cell's UVs sat exactly on its borders, so a fragment whose centre fell on a tile edge (nearest filter)
  -- could fetch the NEIGHBOUR cell's texel; a transparent one is discarded (shader t.a < 0.5) and the black clear
  -- showed through: a 1 px black line along a whole tile row / column for one frame as the camera moved (probe
  -- gfx/flick2 e5: Oldale PC row 388). Pulled in by UV_INSET texels - far below one texel, so no texel moves.
  local k = Atlas.SEAM_INSET2 and Atlas.UV_INSET or 0
  return (x + k) / atlas.width, (y + k) / atlas.height, (x + 16 - k) / atlas.width, (y + 16 - k) / atlas.height
end
Atlas.SEAM_INSET2 = true -- flick2: false = the cell borders as before
Atlas.UV_INSET = 1 / 64  -- flick2: texels

return Atlas
