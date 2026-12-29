-- cpcoll1 (CPLUS-COLLIDE-1): the catalog's pieces with an ORIGINAL model and their solid shapes, for collsize.py (headless:
-- python tools/run_lua_check.py tools/colosseum_plus/buildright/collsize.lua). COLLSIZE_TYPED=1 = the sizes as typed (assets/TrueColl off).
package.path = "./?.lua;./?/init.lua;" .. package.path
love = love or {}; love.timer = love.timer or { getTime = os.clock }
if os.getenv("COLLSIZE_TYPED") == "1" then require("src.colosseum.plus.assets.TrueColl").ON = false end
local content = require("src.colosseum.plus.PlusContent").load({})
local Cat = require("src.colosseum.plus.assets.Catalog")
Cat.load(function(p) local fh = io.open(p, "rb"); if not fh then return nil end; local s = fh:read("*a"); fh:close(); return s end)
local used = {}
local function count(set)
  for _, p in ipairs(type(set) == "table" and set.props or {}) do if p.piece and p.solid ~= false then used[p.piece] = (used[p.piece] or 0) + 1 end end
end
for _, r in pairs(content.rooms) do count(r) end
for _, o in pairs(content.overlays) do count(o) end
local function shape(c)
  if type(c) ~= "table" then return "none" end
  if c[1] == "cyl" then local r = c.r or 4; return ("cyl:%g,%g,%g,%g"):format(-r, -r, r, r) end
  if c[1] == "box" and c.w then
    local w, d, x, z = c.w, c.d or 4, c.x or 0, c.z or 0
    return ("box:%g,%g,%g,%g"):format(x - w, z - d, x + w, z + d)
  end
  if c[1] == "boxes" then local t = {}; for k = 2, #c do t[#t + 1] = table.concat(c[k], ",") end; return "boxes:" .. table.concat(t, ";") end
  return "auto"
end
for _, e in ipairs(Cat.all()) do
  local d = e.def
  local m = d.model and (content.models or {})[(d.model:gsub("^plus:", ""))]
  if m then print(("COLLSIZE\t%s\t%s\t%g\t%s\t%d"):format(e.ref, m.file, m.scale or 1, shape(d.coll), used[e.ref] or 0)) end
end
