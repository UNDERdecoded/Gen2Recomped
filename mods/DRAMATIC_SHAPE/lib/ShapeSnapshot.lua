-- A map's finished shape analysis as bytes, so a map whose 3D file is already on disk does not have to be worked out again.
--
-- `Structures.forMap` costs 0.3 to 1.3 seconds a map, and a town with its neighbours is ten of them.  The finished quads
-- (`objectQuads`, millions of entries) and the placed models are only read while a mesh is built; everything the running
-- game asks (heights, stamps, grass, flowers) is small.  This keeps the small part: `S.light` marks an analysis without
-- the quads, and `ChunkMesher` works the map out in full before it builds from one.
--
-- Tables referenced more than once (one shape record on a thousand cells, one crown on every tree) stay ONE table: the
-- hull templates are keyed by that identity.
local V = ...
local Budget = V.require("BuildBudget")
local ok, buffer = pcall(require, "string.buffer")
local okF, ffi = pcall(require, "ffi")
local M = { available = ok and type(buffer) == "table", CHUNK = 256 }

local DROP = { objectQuads = true, setpieces = true, flightCache = true }

-- bytes, or nil and the reason (something in the analysis cannot be written: a function, a metatable, a texture)
function M.encode(S, extra)
  if not M.available then return nil, "no string.buffer" end
  local ids, list = {}, {}
  local function idOf(t)
    local id = ids[t]
    if not id then
      if getmetatable(t) then error("metatable", 0) end
      id = #list + 1; ids[t] = id; list[id] = t
    end
    return id
  end
  -- a hull's corners are packed as short[4] / double[4], a texture corner as double[3] (all counted from 1)
  local packed = {}
  local function corner(c)
    local t = packed[tostring(c)]
    if not t then
      local n = tonumber(tostring(ffi.typeof(c)):match("%[(%d+)%]"))
      if not n then error("cdata " .. tostring(c), 0) end
      t = {}; for i = 1, n - 1 do t[i] = tonumber(c[i]) end
      packed[tostring(c)] = t
    end
    return t
  end
  local top = {}
  for k, v in pairs(S) do if not DROP[k] then top[k] = v end end
  for k, v in pairs(extra or {}) do top[k] = v end
  top.light = true
  local good, res = pcall(function()
    idOf(top)
    local out, plain, refs = {}, {}, {}
    local i = 1
    while i <= #list do
      local p, r = {}, false
      for k, v in pairs(list[i]) do
        local tk, tv = type(k), type(v)
        if tk ~= "number" and tk ~= "string" and tk ~= "boolean" then error("key " .. tk, 0) end
        if tv == "cdata" then v = corner(v); tv = "table" end
        if tv == "table" then r = r or {}; r[k] = idOf(v)
        elseif tv == "number" or tv == "string" or tv == "boolean" then p[k] = v
        else error(tostring(k) .. " is a " .. tv, 0) end
      end
      plain[#plain + 1] = p; refs[#refs + 1] = r
      if #plain == M.CHUNK or i == #list then
        out[#out + 1] = buffer.encode({ plain, refs }); plain, refs = {}, {}
        Budget.check()
      end
      i = i + 1
    end
    return buffer.encode(out)
  end)
  if not good then return nil, res end
  return res
end

function M.decode(bytes)
  if not M.available then return nil end
  local good, chunks = pcall(buffer.decode, bytes)
  if not good or type(chunks) ~= "table" then return nil end
  local list, refs, n = {}, {}, 0
  for _, chunk in ipairs(chunks) do
    local okC, c = pcall(buffer.decode, chunk)
    if not okC then return nil end
    for i, p in ipairs(c[1]) do n = n + 1; list[n] = p; refs[n] = c[2][i] end
    Budget.check()
  end
  for i = 1, n do
    local r = refs[i]
    if r then local t = list[i]; for k, id in pairs(r) do t[k] = list[id] end end
    if i % 256 == 0 then Budget.check() end
  end
  return list[1]
end

return M
