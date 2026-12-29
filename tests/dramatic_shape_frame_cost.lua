-- Mat4.mul and ShaderState were rewritten for speed. What they compute and
-- what reaches the shader must not have changed: both are compared here with
-- a plain reference. ROM-free; run with any Lua 5.1+ from the project root.
local dir = "mods/DRAMATIC_SHAPE/lib/"
local seed = 7
local function rnd() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end

local Mat4 = assert(loadfile(dir .. "Mat4.lua"))({})
for _ = 1, 2000 do
  local a, b = {}, {}
  for i = 1, 16 do a[i], b[i] = (rnd() - .5) * 1000, (rnd() - .5) * 3 end
  local o = Mat4.mul(a, b)
  assert(#o == 16)
  for r = 0, 3 do for c = 1, 4 do
    local want = a[r*4+1] * b[c] + a[r*4+2] * b[4+c] + a[r*4+3] * b[8+c] + a[r*4+4] * b[12+c]
    assert(o[r*4+c] == want, "Mat4.mul differs")
  end end
end

-- the standing card: VoxelScene's own function, against the products it stands for
do
  local f = assert(io.open(dir .. "VoxelScene.lua")); local text = f:read("*a"); f:close()
  local body = assert(text:match("(local function billboardMatrix%(.-\nend)\n"))
  local make = assert((loadstring or load)("local FirstPerson, Mat4, leanAngle = ... " .. body .. " return billboardMatrix"))
  local lean
  local card = make({ cardBlend = function() return 0 end }, Mat4, function() return lean end)
  for _ = 1, 500 do
    lean = rnd() * 1.5
    local px, py, y, half, anchor = rnd() * 900, rnd() * 900, rnd() * 40, 8 + math.floor(rnd() * 2) * 8, 8
    local mirror = rnd() < .5
    local m = Mat4.mul(Mat4.translate(px + anchor, y, py + anchor), Mat4.rotateX(lean - math.pi / 2))
    if mirror then m = Mat4.mul(m, Mat4.scale(-1, 1, 1)) end
    m = Mat4.mul(m, Mat4.translate(-half, 0, 0))
    local got = card(px, py, y, mirror, half, anchor)
    for i = 1, 16 do assert(math.abs(got[i] - m[i]) < 1e-9, "billboardMatrix differs at " .. i) end
  end
end

-- a shader that remembers what it was last sent, by value
local function flat(...)
  local t = {}
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    t[#t+1] = type(v) == "table" and "{" .. table.concat(v, ",") .. "}" or tostring(v)
  end
  return table.concat(t, ";")
end
local sends = 0
local function shader(lacks)
  return { has = {}, send = function(self, name, ...)
    sends = sends + 1
    if name == lacks then error("no such uniform") end
    self.has[name] = flat(...)
  end }
end
local State = assert(loadfile(dir .. "ShaderState.lua"))({ sharedHulls = true })
local names = { "vp", "model", "pull", "sun", "gone" }
local mats = {}
for i = 1, 4 do mats[i] = {}; for j = 1, 16 do mats[i][j] = j + i end end
local scene, stamp = shader("gone"), shader("pull")
local want = {}
local copies = 0
for step = 1, 20000 do
  local k = rnd()
  if k < .35 then
    -- callers change a matrix in place between two draws
    mats[1 + math.floor(rnd() * 4)][1 + math.floor(rnd() * 16)] = math.floor(rnd() * 3)
  elseif k < .8 then
    local name = names[1 + math.floor(rnd() * 5)]
    local target = rnd() < .85 and scene or stamp
    if name == "pull" or name == "gone" then
      local v = math.floor(rnd() * 2)
      State.send(target, name, v)
      if target == scene then want[name] = flat(v) end
      if name == "pull" and target == scene then assert(scene.has.pull == flat(v)) end
    else
      local m = mats[1 + math.floor(rnd() * 4)]
      State.send(target, name, "row", m)
      assert(target.has[name] == flat("row", m), "a changed uniform was not sent")
      if target == scene then want[name] = flat("row", m) end
    end
  else
    State.copy(scene, stamp); copies = copies + 1
    for name, v in pairs(want) do
      if name ~= "pull" and name ~= "gone" then
        assert(stamp.has[name] == v, "the copy left " .. name .. " behind")
      end
    end
  end
end
sends = 0
State.copy(scene, stamp); State.copy(scene, stamp)
sends = 0
State.copy(scene, stamp)
assert(sends == 0, "a copy with nothing new sent " .. sends)
print("PASS Dramatic Shape frame cost (" .. copies .. " copies)")
