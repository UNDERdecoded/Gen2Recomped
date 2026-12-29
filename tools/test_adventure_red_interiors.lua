-- tools/test_adventure_red_interiors.lua  (headless; POKEPORT_DATA_DIR = data/generated)
-- Phase 12b: the interior plan (AdventureRedSetPieces.planInterior) on the 7 imported interiors,
-- from the static map layouts and the interior labels: walls, front blocks, floor objects and
-- raised void cells per map (measured once, asserted), no cell claimed twice, every front block
-- standing directly in front of its column's wall line, every wall at least its own wall cells.
package.path = './?.lua;./?/init.lua;' .. package.path
local n = 0
local function check(ok, msg) assert(ok, 'FAIL ' .. msg); n = n + 1 end
local GEN = assert(os.getenv('POKEPORT_DATA_DIR'), 'POKEPORT_DATA_DIR')
local maps = dofile(GEN .. '/maps.lua'); local layouts = dofile(GEN .. '/map_layouts.lua')
local L = dofile('src/import/adventure_red_3d/TileLabels.lua')
local SP = assert(loadfile('mods/DRAMATIC_SHAPE/lib/AdventureRedSetPieces.lua'))(nil)
-- walls, fronts, objects, voids (static layout: Red's room's TV top is placed by a script)
local WANT = {
  MAP_G04_N00 = { 12, 6, 0, 0 }, MAP_G04_N01 = { 11, 7, 1, 0 }, MAP_G04_N02 = { 13, 10, 0, 0 },
  MAP_G04_N03 = { 36, 9, 0, 65 }, MAP_G04_N07 = { 13, 10, 0, 0 }, MAP_G04_N08 = { 13, 7, 0, 6 },
  MAP_G04_N09 = { 29, 8, 0, 0 },
}
local WALL = { back_wall = true, window = true, door = true }
for id, want in pairs(WANT) do
  local m = maps[id]; check(type(m) == 'table', id .. ' present')
  local lab = L[m.tileset]; check(lab ~= nil, id .. ' has interior labels')
  local lay = layouts[m.layoutId]; local b = (lay and lay.blocks) or m.blocks
  local W, H = m.width, m.height
  local function kindAt(cx, cy)
    if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
    local i = (cy * W + cx) * 2 + 1
    local e = lab[(b:byte(i) + b:byte(i + 1) * 256) % 1024]
    return e and e.kind or 'unlabelled'
  end
  local plan = SP.planInterior(kindAt, W, H)
  local got = { #plan.walls, #plan.fronts, #plan.objects, #plan.voids }
  check(table.concat(got, ',') == table.concat(want, ','),
        id .. ' walls/fronts/objects/voids ' .. table.concat(got, ',') .. ' (want ' .. table.concat(want, ',') .. ')')
  local owner = {}
  local function own(cx, cy, what)
    local k = cy * 8192 + cx
    check(owner[k] == nil, id .. (' (%d,%d) claimed once (%s, %s)'):format(cx, cy, tostring(owner[k]), what))
    owner[k] = what
  end
  local wallEnd = {}
  for _, w in ipairs(plan.walls) do
    check(w.a <= w.b and w.b <= w.e and (w.e <= w.wl or w.ext), id .. ' wall rows ordered at column ' .. w.cx)  -- ext: wall cells below the run's line (12e)
    for r = w.a, w.b do check(WALL[kindAt(w.cx, r)], id .. ' wall cell is wall-kind') end
    for r = w.a, w.e do own(w.cx, r, 'wall') end
    wallEnd[w.cx .. ':' .. w.e] = true
  end
  for _, f in ipairs(plan.fronts) do
    check(f.z0 == f.z1, id .. ' front block one cell deep')
    check(wallEnd[f.cx .. ':' .. (f.z0 - 1)], id .. ' front block against its wall line at column ' .. f.cx)
    own(f.cx, f.z0, 'front')
  end
  for _, o in ipairs(plan.objects) do
    for cy = o.y0, o.y1 do for cx = o.x0, o.x1 do own(cx, cy, 'object') end end
  end
  for _, v in ipairs(plan.voids) do
    check(kindAt(v.cx, v.cy) == 'void', id .. ' raised cell is void')
    own(v.cx, v.cy, 'void')
  end
end
print('ALL ' .. n .. ' CHECKS PASSED')
