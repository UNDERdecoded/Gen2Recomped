-- e3ds3: port of 3ds_port/scripts/voxel_image.py (Emerald 3DS dev 3410f93):
-- Pillow pixel access shared by the voxel generators.
--
--   image_pixels(im) -> 1-based array of PACKED pixels (Image:getdata())
--   opaque_bottom(im) -> exclusive bottom row of alpha >= 128
--   rgb_palette(im)  -> set {[rgb] = true} of the distinct rgb (alpha ignored)

local V, S, M = ...
M = M or {}
local Image = V.require("bake/Image")

function M.image_pixels(image)
  return image:getdata()
end

local function opaque_128(a) return a >= 128 and 255 or 0 end

function M.opaque_bottom(image)
  local box = image:getchannel("A"):point(opaque_128):getbbox()
  if box == nil then error("ValueError: max() arg is an empty sequence") end
  return box[4]
end

function M.rgb_palette(image)
  local out = {}
  local w, h = image.width, image.height
  for y = 0, h - 1 do
    for x = 0, w - 1 do out[image:getrgb(x, y)] = true end
  end
  return out
end

return M
