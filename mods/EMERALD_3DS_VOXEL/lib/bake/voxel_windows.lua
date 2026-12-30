-- e3ds3: port of 3ds_port/scripts/voxel_windows.py (Emerald 3DS dev 3410f93):
-- window and door glass found in a building's own drawing (see the Python
-- docstring for the nine rules; the constants are the same).
--
-- Lua shapes:
--   * art: an RGBA Image (Image.lua); pixel (x, y) 0-based as Pillow's
--   * a pane: {left, top, right, bottom, texels}, texels a 1-based array of
--     {x, y} in the Python list's order (box exclusive at right and bottom)
--   * wall / upright_texels: a set {[M.tk(x, y)] = true} (Python's {(x, y)})
--   * dark: array of {left, top, right, bottom}
--   * mask_of -> a 0-based table of width*height bytes (Python's bytearray)
--   * tris: Mesh.tris of voxel_building.lua, {{a, b, c}, shade, tag} with
--     vertices {x, y, z, u, v}
--   * facade_spans -> sorted array of {x0, x1, z, y}

local V, S, M = ...
M = M or {}
local py = V.require("bake/py")
local floor, sqrt, abs = math.floor, math.sqrt, math.abs

M.FRAME_SUM = 420
M.MIN_SIDE, M.MAX_SIDE = 2, 24
M.MIN_AREA, M.MAX_AREA = 4, 400
M.FILL = 0.80
M.SIDE_FRAMED = 0.70
M.SIDES_NEEDED = 3
M.MAX_ASPECT = 3.0
M.EDGE = 3
M.UPRIGHT = 0.35
M.MAX_DOTS = 0.08
M.STRONG_BLUE = 75
M.FLAT_SMALL = 64
M.ON_WALL = 0.5
M.SPILL_STOREY = 40
M.SPILL_GAP = 3
M.SPILL_MAX = 6

local FRAME_SUM, MIN_SIDE, MAX_SIDE, MIN_AREA, MAX_AREA = 420, 2, 24, 4, 400
local FILL, SIDE_FRAMED, SIDES_NEEDED, MAX_ASPECT, EDGE = 0.80, 0.70, 3, 3.0, 3
local UPRIGHT, MAX_DOTS, STRONG_BLUE, FLAT_SMALL, ON_WALL = 0.35, 0.08, 75, 64, 0.5
local SPILL_STOREY, SPILL_GAP, SPILL_MAX = 40, 3, 6

-- texel set key (x, y >= 0)
local function tk(x, y) return y * 65536 + x end
M.tk = tk

local function is_glass(red, green, blue, alpha)
  return alpha >= 128 and red >= 90 and green > red and blue > red + 12
    and blue >= green - 24 and red + green + blue >= 330
end
M.is_glass = is_glass   -- (r, g, b, a)

function M.level(red, green, blue)
  return math.min(255, 128 + floor((red + green + blue) / 6))
end
local level = M.level

local function frame_like(red, green, blue, alpha)
  return alpha >= 128 and not is_glass(red, green, blue, alpha) and red + green + blue < FRAME_SUM
end

-- all four neighbours inside the pane and of another rgb
local function alone(art, inside, x, y)
  local here = art:getrgb(x, y)
  local around = { { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }
  for i = 1, 4 do
    local n = around[i]
    -- Python: n in inside and pixels[n][:3] != here (pixels only read when inside)
    if not inside[tk(n[1], n[2])] then return false end
    if art:getrgb(n[1], n[2]) == here then return false end
  end
  return true
end

local function windows(found, art, gap)
  gap = gap or 2
  local n = #found
  local group = {}
  for i = 1, n do group[i] = i end
  local function root(i)
    while group[i] ~= i do
      group[i] = group[group[i]]
      i = group[i]
    end
    return i
  end
  for i = 1, n do
    local a = found[i]
    for j = 1, i - 1 do
      local b = found[j]
      if a[1] - gap <= b[3] and b[1] - gap <= a[3]
          and a[2] - gap <= b[4] and b[2] - gap <= a[4] then
        group[root(i)] = root(j)
      end
    end
  end
  local members = py.dict()   -- root -> ids, in first-seen order (Python dict)
  for i = 1, n do
    local r = root(i)
    local ids = members:get(r)
    if not ids then ids = {}; members:set(r, ids) end
    ids[#ids + 1] = i
  end
  local keep = {}
  for _, ids in members:iter() do
    local colours, ncol, strong, area = {}, 0, false, 0
    for _, i in ipairs(ids) do
      local texels = found[i][5]
      area = area + #texels
      for _, t in ipairs(texels) do
        local r, _, b = art:get(t[1], t[2])
        local c = art:getrgb(t[1], t[2])
        if not colours[c] then
          colours[c] = true
          ncol = ncol + 1
          if b - r >= STRONG_BLUE then strong = true end
        end
      end
    end
    if ncol >= 2 or strong or area <= FLAT_SMALL then
      for _, i in ipairs(ids) do keep[#keep + 1] = found[i] end
    end
  end
  return keep
end
M._windows = windows

function M.panes(art, wall, dark)
  dark = dark or {}
  local width, height = art.width, art.height
  local box = art:getchannel("A"):point(function(a) return a >= 128 and 255 or 0 end):getbbox()
    or { 0, 0, width, height }
  local glass = {}
  for y = 0, height - 1 do
    for x = 0, width - 1 do
      if is_glass(art:get(x, y)) then glass[y * width + x] = true end
    end
  end
  local seen = {}
  local found = {}
  for start = 0, width * height - 1 do
    if glass[start] and not seen[start] then
      seen[start] = true
      local pending, texels = { start }, {}
      while #pending > 0 do
        local index = pending[#pending]
        pending[#pending] = nil
        local x, y = index % width, floor(index / width)
        texels[#texels + 1] = { x, y }
        local nb = { { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }
        for k = 1, 4 do
          local nx, ny = nb[k][1], nb[k][2]
          if nx >= 0 and nx < width and ny >= 0 and ny < height then
            local other = ny * width + nx
            if glass[other] and not seen[other] then
              seen[other] = true
              pending[#pending + 1] = other
            end
          end
        end
      end
      local left, right, top, bottom = math.huge, -math.huge, math.huge, -math.huge
      for _, t in ipairs(texels) do
        if t[1] < left then left = t[1] end
        if t[1] > right then right = t[1] end
        if t[2] < top then top = t[2] end
        if t[2] > bottom then bottom = t[2] end
      end
      right, bottom = right + 1, bottom + 1
      local w, h = right - left, bottom - top
      local nt = #texels
      local ok = true
      if left < box[1] + EDGE or right > box[3] - EDGE then ok = false end
      if ok and (w < MIN_SIDE or h < MIN_SIDE or w > MAX_SIDE or h > MAX_SIDE
          or not (MIN_AREA <= nt and nt <= MAX_AREA)
          or math.max(w, h) >= MAX_ASPECT * math.min(w, h)
          or nt < FILL * w * h) then
        ok = false
      end
      local inside
      if ok then
        inside = {}
        for _, t in ipairs(texels) do inside[tk(t[1], t[2])] = true end
        local sides = { { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } }   -- west east north south
        for _, t in ipairs(texels) do
          local x, y = t[1], t[2]
          local nb = { { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }
          for side = 1, 4 do
            local nx, ny = nb[side][1], nb[side][2]
            -- (nx, ny) in inside: inside keys are only in-range texels
            if not (nx >= 0 and ny >= 0 and nx < width and inside[tk(nx, ny)]) then
              sides[side][2] = sides[side][2] + 1
              if nx >= 0 and nx < width and ny >= 0 and ny < height and frame_like(art:get(nx, ny)) then
                sides[side][1] = sides[side][1] + 1
              end
            end
          end
        end
        local framed = 0
        for side = 1, 4 do
          local fr, total = sides[side][1], sides[side][2]
          if total ~= 0 and fr >= SIDE_FRAMED * total then framed = framed + 1 end
        end
        if framed < SIDES_NEEDED then ok = false end
      end
      if ok then
        local dots = 0
        for _, t in ipairs(texels) do
          if alone(art, inside, t[1], t[2]) then dots = dots + 1 end
        end
        if dots > MAX_DOTS * nt then ok = false end
      end
      if ok and wall ~= nil then
        local on = 0
        for _, t in ipairs(texels) do
          if wall[tk(t[1], t[2])] then on = on + 1 end
        end
        if on < ON_WALL * nt then ok = false end
      end
      if ok then found[#found + 1] = { left, top, right, bottom, texels } end
    end
  end
  found = windows(found, art)
  for _, d in ipairs(dark) do
    local left, top, right, bottom = d[1], d[2], d[3], d[4]
    local texels = {}
    for y = top, bottom - 1 do
      for x = left, right - 1 do
        local _, _, _, a = art:get(x, y)
        if a >= 128 then texels[#texels + 1] = { x, y } end
      end
    end
    found[#found + 1] = { left, top, right, bottom, texels }
  end
  return found
end

function M.mask_of(art, wall, dark)
  local width, height = art.width, art.height
  local mask = {}
  for i = 0, width * height - 1 do mask[i] = 0 end
  for _, pane in ipairs(M.panes(art, wall, dark)) do
    for _, t in ipairs(pane[5]) do
      local r, g, b = art:get(t[1], t[2])
      mask[t[2] * width + t[1]] = level(r, g, b)
    end
  end
  return mask
end

-- int(-(-v // 1)) for a float: the ceiling, truncated
local function ceil_int(v) return py.int(0 - floor(0 - v)) end
local function trunc_eps(v) return py.int(v + 1e-4) end

local function normal(a, b, c)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  return nx, ny, nz, sqrt(nx * nx + ny * ny + nz * nz)
end

function M.upright_texels(tris, size)
  local width, height = size[1], size[2]
  local seen = {}
  for _, t in ipairs(tris) do
    local a, b, c = t[1][1], t[1][2], t[1][3]
    local _, ny, _, length = normal(a, b, c)
    if not (length == 0 or abs(ny) / length >= UPRIGHT) then
      local x0, y0, x1, y1, x2, y2 = a[4], a[5], b[4], b[5], c[4], c[5]
      local area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
      local lo_x = math.max(0, trunc_eps(math.min(x0, x1, x2)))
      local hi_x = math.min(width, ceil_int(math.max(x0, x1, x2)))
      local lo_y = math.max(0, trunc_eps(math.min(y0, y1, y2)))
      local hi_y = math.min(height, ceil_int(math.max(y0, y1, y2)))
      for ypos = lo_y, hi_y - 1 do
        for xpos = lo_x, hi_x - 1 do
          if abs(area) < 1e-6 then
            seen[tk(xpos, ypos)] = true
          else
            local px, pyy = xpos + 0.5, ypos + 0.5
            local d1 = (x1 - x0) * (pyy - y0) - (y1 - y0) * (px - x0)
            local d2 = (x2 - x1) * (pyy - y1) - (y2 - y1) * (px - x1)
            local d3 = (x0 - x2) * (pyy - y2) - (y0 - y2) * (px - x2)
            if (d1 >= -1e-6 and d2 >= -1e-6 and d3 >= -1e-6) or (d1 <= 1e-6 and d2 <= 1e-6 and d3 <= 1e-6) then
              seen[tk(xpos, ypos)] = true
            end
          end
        end
      end
    end
  end
  return seen
end

function M.facade_spans(mask, tris, size)
  local width, height = size[1], size[2]
  local best = py.dict()            -- texel key -> {x, y, z} of the south-most face
  for _, t in ipairs(tris) do
    local a, b, c = t[1][1], t[1][2], t[1][3]
    local _, _, nz, length = normal(a, b, c)
    if not (length == 0 or abs(nz) / length < 0.8) then
      local u0, v0, u1, v1, u2, v2 = a[4], a[5], b[4], b[5], c[4], c[5]
      local det = (u1 - u0) * (v2 - v0) - (u2 - u0) * (v1 - v0)
      if not (abs(det) < 1e-6) then
        for ypos = math.max(0, trunc_eps(math.min(v0, v1, v2))), math.min(height, ceil_int(math.max(v0, v1, v2))) - 1 do
          for xpos = math.max(0, trunc_eps(math.min(u0, u1, u2))), math.min(width, ceil_int(math.max(u0, u1, u2))) - 1 do
            if mask[ypos * width + xpos] ~= 0 then
              local pu, pv = xpos + 0.5, ypos + 0.5
              local l1 = ((pu - u0) * (v2 - v0) - (u2 - u0) * (pv - v0)) / det
              local l2 = ((u1 - u0) * (pv - v0) - (pu - u0) * (v1 - v0)) / det
              local l0 = 1.0 - l1 - l2
              if not (math.min(l0, l1, l2) < -1e-6) then
                local point = {
                  l0 * a[1] + l1 * b[1] + l2 * c[1],
                  l0 * a[2] + l1 * b[2] + l2 * c[2],
                  l0 * a[3] + l1 * b[3] + l2 * c[3],
                }
                local k = tk(xpos, ypos)
                local cur = best:get(k)
                if cur == nil or point[3] > cur[3] then best:set(k, point) end
              end
            end
          end
        end
      end
    end
  end
  local walls = py.dict()           -- round(z) -> {{x, y}, ...}
  for _, p in best:iter() do
    local z = py.round(p[3])
    if z == 0 then z = 0 end        -- Python's round() gives the int 0, never -0.0
    local list = walls:get(z)
    if not list then list = {}; walls:set(z, list) end
    list[#list + 1] = { p[1], p[2] }
  end
  local spans = {}
  for z, points in walls:iter() do
    points = py.sorted(points)
    local run = { points[1] }
    for i = 2, #points + 1 do
      local point = points[i]   -- nil = Python's trailing None
      if point ~= nil and point[1] - run[#run][1] <= SPILL_GAP then
        run[#run + 1] = point
      else
        local low, lo_x, hi_x = math.huge, math.huge, -math.huge
        for _, q in ipairs(run) do
          if q[2] < low then low = q[2] end
          if q[1] < lo_x then lo_x = q[1] end
          if q[1] > hi_x then hi_x = q[1] end
        end
        if low <= SPILL_STOREY then
          spans[#spans + 1] = { lo_x - 0.5, hi_x + 0.5, z, low }
        end
        if point ~= nil then run = { point } end
      end
    end
  end
  spans = py.sorted(spans, function(s) return s[1] - s[2] end)
  local top = {}
  for i = 1, math.min(SPILL_MAX, #spans) do top[i] = spans[i] end
  return py.sorted(top)
end

return M
