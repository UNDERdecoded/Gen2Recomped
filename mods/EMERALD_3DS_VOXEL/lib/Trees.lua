-- The tree sheet: Emerald 3DS's own tree art (original art by the Emerald
-- 3DS author -- see LICENSE-EMERALD3DS.md / LICENSE-PORT.md and his personal
-- permission; not shipped with the mod, fetched by the bake into
-- e3ds_voxel/trees/) packed into one 128x256 texture at the coordinates
-- gen_voxel_trees.py packs them at, with the crowns brightened by 1.12 as
-- ctr_voxel.c BrightenCrowns does at load.  The 1.30 saturation grade every
-- world texture gets is the shader's.
-- e3ds12: dev 3410f93's 35 pictures (lib/TreeArt.lua SOURCES) on its 128x256
-- sheet; a folder an older bake made holds only b198c08's six, which sit at
-- the same places -- Trees.full() says which, and lib/TreeArt.lua draws only
-- the trees the sheet has.

local V = ...
local TreeArt = V.require("TreeArt")                                     -- e3ds12

local Trees = {}

Trees.DIM, Trees.HEIGHT = TreeArt.DIM, TreeArt.HEIGHT                    -- e3ds12
function Trees.U(px) return px / Trees.DIM end
function Trees.V(py) return py / Trees.HEIGHT end                        -- e3ds12

local function readArt(name)
  local bytes = V.mod:read("generated/trees/" .. name)
  if not bytes and love.filesystem.getInfo("e3ds_voxel/trees/" .. name) then
    bytes = love.filesystem.read("e3ds_voxel/trees/" .. name)
  end
  return bytes
end

local image, full
function Trees.image()
  if image ~= nil then return image or nil end
  local sheet = love.image.newImageData(Trees.DIM, Trees.HEIGHT)
  local have = 0
  for _, e in ipairs(TreeArt.SOURCES) do                                 -- e3ds12
    local bytes = readArt(e[1])
    if bytes then
      local ok, src = pcall(love.image.newImageData, love.filesystem.newFileData(bytes, e[1]))
      if ok then
        have = have + 1
        local w, h = src:getDimensions()
        sheet:paste(src, e[4], e[5], 0, 0, math.min(w, e[2]), math.min(h, e[3]))
      end
    end
  end
  full = have == #TreeArt.SOURCES
  -- the crowns lighter (the rects BrightenCrowns names), alpha cut at half
  local inCrown = {}
  for _, r in ipairs(TreeArt.CROWNS) do
    for y = r[2], r[2] + r[4] - 1 do
      for x = r[1], r[1] + r[3] - 1 do inCrown[y * 256 + x] = true end
    end
  end
  sheet:mapPixel(function(x, y, r, g, b, a)
    if inCrown[y * 256 + x] then
      r, g, b = math.min(1, r * 1.12), math.min(1, g * 1.12), math.min(1, b * 1.12)
    end
    return r, g, b, a >= 0.5 and 1 or 0
  end)
  local ok, img = pcall(love.graphics.newImage, sheet)
  image = ok and img or false
  if image then
    image:setFilter("nearest", "nearest")
    image:setWrap("clamp", "clamp")
  end
  return image or nil
end

-- e3ds12: every 3410f93 picture is there (else only b198c08's trees draw)
function Trees.full()
  if image == nil then Trees.image() end
  return full == true
end

-- build the sheet again on next use (an in-game bake fetched the art)
function Trees.reset()
  image, full = nil, nil
end

return Trees
