-- roadleak1: a road that is left can go: nothing keyed weakly by it (or by a drawn part) may hold it through its value (Lua 5.1). Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local function gone(w) for _ = 1, 4 do collectgarbage() end return next(w) == nil end
love = { graphics = { newMesh = function() return { setTexture = function() end } end } }
local B = require("src.colosseum.plus.road.RoadBore11")
local W = setmetatable({}, { __mode = "k" })
;(function() -- (a function: a local of the file itself would hold it)
  local st = { f = {} }
  st.seg = { roadX = function() return 0 end, heightL = function() return 0 end, owner = st }
  st.frame = { toWorld = function(_, x, z) return x, z, st end }; st.coll = { sample = function() return 0 end }
  local b = { id = "b1", kind = "tunnel", z = 0, r0 = 10, r1 = 60, d0 = 0, d1 = 100, x = 0, st = st }
  local sd, at = B.shellData, B.at; B.at = function() return 0, 0 end; B.shellData = function(_, _, landY) return { verts = { 1, 2, 3 }, keep = landY } end
  local ok, e = pcall(B._shellFor, st, b); B.shellData = sd; B.at = at
  check(ok and st._shells11 and st._shells11.b1 ~= nil, "the shell is kept on the road: " .. tostring(e))
  W[st] = true
end)()
check(gone(W), "the road goes when it is left")
local src = io.open("src/colosseum/render/gfx/GfxBind607.lua", "rb"):read("*a")
check(src:find("setmetatable({ st.drawModel }, WEAKV)", 1, true) and not src:find("r.model ~= st.drawModel", 1, true), "a drawn model is named weakly")
print(("colosseum_roadleak1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
