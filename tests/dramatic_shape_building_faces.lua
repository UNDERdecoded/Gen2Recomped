-- Buildings' emit() turns a voxel model into merged quads. Whatever it does to
-- get there quickly, cut back into single faces they must be exactly the faces
-- a voxel has towards an empty neighbour, each wearing its own voxel's texel.
-- ROM-free; run with any Lua 5.1+ from the project root.
local f = assert(io.open("mods/DRAMATIC_SHAPE/lib/Buildings.lua")); local text = f:read("*a"); f:close()
local from = assert(text:find("local function emit(", 1, true))
local to = assert(text:find("-- ------------------------------------------------------------- placement --", 1, true))
local emit = assert((loadstring or load)([[
local SHADE = { top = "top", south = "south", north = "north", side = "side", bottom = "bottom" }
local Budget = { check = function() end, tick = function() end }
local function runCap(a) return 8 - a % 8 end
]] .. text:sub(from, to - 1) .. " return emit"))()

local seed = 11
local function rnd(n) seed = (seed * 16807) % 2147483647; return seed % n end
local AW, AH = 32, 32
local faces = 0
for case = 1, 60 do
  local W, H, D, z0 = 1 + rnd(20), rnd(14), 1 + rnd(12), rnd(7) - 4
  local sp = { ax = {}, ay = {} }
  for i = 1, 200 do sp.ax[i] = (i - 1) % 25; sp.ay[i] = math.floor((i - 1) / 25) end
  local solid, v = 20 + rnd(80), {}
  local function key(x, y, z) return x .. "," .. y .. "," .. z end
  for y = 0, H do for z = z0, z0 + D - 1 do for x = 0, W - 1 do
    if rnd(100) < solid then v[key(x, y, z)] = case % 2 == 0 and x + 1 + 25 * (y % 8) or 1 + rnd(3) end
  end end end
  local want, shell, voxels = {}, 0, 0
  for y = 0, H do for z = z0, z0 + D - 1 do for x = 0, W - 1 do
    local i = v[key(x, y, z)]
    if i then
      voxels = voxels + 1
      local open = false
      for dir, d in pairs({ south = { 0, 0, 1 }, north = { 0, 0, -1 }, top = { 0, 1, 0 },
                            bottom = { 0, -1, 0 }, east = { 1, 0, 0 }, west = { -1, 0, 0 } }) do
        if not v[key(x + d[1], y + d[2], z + d[3])] then
          open = true
          if not (dir == "bottom" and y == 0) then want[dir .. key(x, y, z)] = i end
        end
      end
      if open then shell = shell + 1 end
    end
  end end end
  local quads = emit({ W = W, zmin = z0, zmax = z0 + D - 1, ytop = H,
                       at = function(x, y, z) return v[key(x, y, z)] end }, sp, AW, AH)
  assert(quads.shell == shell and quads.voxels == voxels, "voxel counts")
  for _, q in ipairs(quads) do
    local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
    local u0, u1, v0 = 1e9, -1e9, 1e9
    for c = 1, 4 do
      for a = 1, 3 do lo[a] = math.min(lo[a], q[c][a]); hi[a] = math.max(hi[a], q[c][a]) end
      u0 = math.min(u0, q.uv[c][1]); u1 = math.max(u1, q.uv[c][1]); v0 = math.min(v0, q.uv[c][2])
    end
    local dir = q.shade
    if dir == "side" then dir = q[1][3] > q[2][3] and "east" or "west" end
    local along = dir == "east" or dir == "west"
    local n = along and hi[3] - lo[3] or hi[1] - lo[1]
    local wide = (u1 - u0) * AW > 1              -- a strip: a texel a voxel
    for k = 0, n - 1 do
      local x, y, z = lo[1], lo[2], lo[3]
      if along then z = z + k else x = x + k end
      if dir == "east" then x = x - 1 elseif dir == "top" then y = y - 1 elseif dir == "south" then z = z - 1 end
      local at = dir .. key(x, y, z)
      local i = want[at]
      assert(i, "a face that is not there, or twice: " .. at)
      assert(sp.ax[i] == math.floor(u0 * AW) + (wide and k or 0) and sp.ay[i] == math.floor(v0 * AH), "wrong texel on " .. at)
      want[at] = nil; faces = faces + 1
    end
  end
  assert(next(want) == nil, "a face is missing: " .. tostring(next(want)))
end
print("PASS Dramatic Shape building faces (" .. faces .. ")")
