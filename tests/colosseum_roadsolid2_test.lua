-- roadsolid2: a big building on a road is solid as its catalog says (not one circle of 60 u), doors keep their room. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = love or {}
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local CF, TC = require("src.colosseum.plus.assets.CollFit"), require("src.colosseum.plus.road.TerrainCollision")
local Cat, Pcs = require("src.colosseum.plus.assets.Catalog"), require("src.colosseum.plus.assets.Pieces")
local function stand(ref, x, z, f, rec)
  local def = Cat.get(ref); local sh = Pcs.collision(def, { bmin = { -10, 0, -10 }, bmax = { 10, 30, 10 } }, 1)
  local coll = setmetatable({ circles = {} }, { __index = TC }); coll:addCircle(x, z, 60)
  local a = { x = x, z = z, facing = f, pieceRef = ref, m = { piece = { ref = ref, coll = sh } }, collCircle = coll.circles[1] }
  local st = { coll = coll, rec = { plusRoom = rec or {} } }
  return CF.cover(st, a, 1), a, coll, sh
end
local function open(coll, px, pz) local x, z = coll:pushWalls(px, 0, pz, 4, 17); return math.abs(x - px) + math.abs(z - pz) < 0.01 end
-- the tower
local ok, a, c = stand("fossil1.sand_tower", 1000, 500, 270)
check(ok and a.collCircle.r == 0, "the old circle is parked")
for k = 0, 11 do local t = k / 12 * 2 * math.pi; check(not open(c, 1000 + math.cos(t) * 92, 500 + math.sin(t) * 92), "tower wall " .. k); check(open(c, 1000 + math.cos(t) * 106, 500 + math.sin(t) * 106), "free beside it " .. k) end
-- the laboratory, its garage and its porch, turned
for _, f in ipairs({ 0, 90, 270, 33 }) do
  local _, _, c2, sh = stand("fossil1.fossil_lab", 0, 0, f)
  local r = math.rad(f); local cs, sn = math.cos(r), math.sin(r)
  check(#sh.list == 3, "three boxes")
  for i, b in ipairs(sh.list) do for _, u in ipairs({ -0.9, 0, 0.9 }) do for _, v in ipairs({ -0.9, 0, 0.9 }) do local lx, lz = b.cx + u * b.w, b.cz + v * b.d; check(not open(c2, cs * lx + sn * lz, -sn * lx + cs * lz), ("box %d at %d deg"):format(i, f)) end end end
  check(open(c2, cs * 120, -sn * 120), "free beyond the garage")
end
-- a door in front keeps its room
local _, _, c3 = stand("fossil1.fossil_lab", 0, 0, 0, { doors = { { x = -84, z = 9 } } })
check(open(c3, -84, 9), "a door is not closed"); check(not open(c3, 80, 0), "the garage still is")
-- small things keep their one circle; a thin fence is solid all along
check(CF.coverOf({ kind = "cyl", r = 14 }) == nil and CF.coverOf({ kind = "box", w = 6, d = 5 }) == nil, "small things as before")
local thin = CF.coverOf({ kind = "box", w = 40, d = 1 }); local lo, hi = 99, -99; for _, q in ipairs(thin) do lo, hi = math.min(lo, q[1]), math.max(hi, q[1]); check(q[3] >= 2.5, "a fence is thick enough") end; check(lo < -36 and hi > 36, "from end to end")
check(CF.wants("desert.rock_ledge", { "box" }) and not CF.wants("desert.rock_ledge", { "box", w = 5, d = 5 }) and not CF.wants("camp1.tent", { "box" }), "big rocks get their outline")
print(("colosseum_roadsolid2: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
