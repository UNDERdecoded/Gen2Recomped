-- wallkey1: a collision object shown again in a room whose collision is wrapped (Heart of Orre's obstacles) must not stop the game. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local FC, F21, G = require("src.colosseum.field.FieldCollision"), require("src.colosseum.field.Field21"), require("src.colosseum.plus.hm.HmGround")
pcall(function() require("src.colosseum.field.Move33").install() end)
-- a wall part: two triangles at x = `at`, z -20..20, y 0..40, in a one-cell grid
local function wall(at)
  local function t(...) local p = { ... }; p.nx, p.ny, p.nz, p.attr = -1, 0, 0, 0; return p end
  return { dx = 0, dy = 0, dz = 0, count = 2, tris = { t(at, 0, -20, at, 40, -20, at, 40, 20), t(at, 0, -20, at, 40, 20, at, 0, 20) },
    grid = { ox = -500, oz = -500, cw = 1000, cd = 1000, w = 1, d = 1, cells = { [0] = { 1, 2 } } } }
end
local function room()
  local a, b = wall(50), wall(-50)
  return setmetatable({ slots = { {}, { a, b }, {}, {}, {} }, stamp = {}, stampN = 0, decoded = { objects = { { parts = { [2] = true } }, { parts = { [2] = true } } } } }, FC), a, b
end
for _, wrapped in ipairs({ false, true }) do
  local base, a, b = room()
  local coll = wrapped and G.proxy(base) or base
  local f, w = { coll = coll }, wrapped and "wrapped" or "plain"
  check(F21.setObject(f, 1, false) and #base.slots[2] == 1, w .. ": an object is hidden")
  check(pcall(coll.pushWalls, coll, 0, 0, 0, 4, 17), w .. ": walking gives the keys")
  check(a.key ~= nil and b.key == nil, w .. ": the hidden part has none yet")
  check(F21.setObject(f, 1, true) and #base.slots[2] == 2, w .. ": it is shown again")
  local ok, x = pcall(coll.pushWalls, coll, -48, 0, 0, 4, 17)
  check(ok, w .. ": walking on does not stop the game: " .. tostring(x)); check(b.key ~= nil and b.key ~= a.key, w .. ": it has its own key")
end
-- a part that came in any other way
local base = room(); pcall(base.pushWalls, base, 0, 0, 0, 4, 17); base.slots[2][3] = wall(0)
check(pcall(base.pushWalls, base, 1, 0, 0, 4, 17) and base.slots[2][3].key ~= nil, "a late part gets a key by itself")
print(("colosseum_wallkey1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
