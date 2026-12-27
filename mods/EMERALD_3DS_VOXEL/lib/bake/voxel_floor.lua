-- e3ds3: port of 3ds_port/scripts/voxel_floor.py (Emerald 3DS dev 3410f93):
-- match a room's pixels against its repeating 16x16 floor tiles.
--
-- match_floor_pixels(art, floors) -> 1-based rows of 1-based booleans
-- (Python's mask[y][x] is mask[y + 1][x + 1]). A pixel is compared with
-- alpha (an RGBA pixel never equals an RGB one, as tuples of other lengths).

local V, S, M = ...
M = M or {}
local Image = V.require("bake/Image")

local function pixel_key(im, x, y)
  local r, g, b, a = im:get(x, y)
  if im.mode == "RGBA" then return Image.rgba(r, g, b, a) end
  if im.mode == "RGB" then return -1 - Image.rgb(r, g, b) end
  return -1e9 - r          -- L: a 1-value pixel
end

function M.match_floor_pixels(art, floors)
  local colours = {}       -- [y*16 + x] = {[key] = true}
  for y = 0, 15 do
    for x = 0, 15 do
      local set = {}
      for _, tile in ipairs(floors) do set[pixel_key(tile, x, y)] = true end
      colours[y * 16 + x] = set
    end
  end
  local width, height = art.width, art.height
  local rows = {}
  for y = 0, height - 1 do
    local row = {}
    for x = 0, width - 1 do
      row[x + 1] = colours[(y % 16) * 16 + (x % 16)][pixel_key(art, x, y)] == true
    end
    rows[y + 1] = row
  end
  return rows
end

return M
