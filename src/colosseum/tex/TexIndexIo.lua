-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE STORE INDEX ON DISK FOR LARGE GAMES (texwhole1).
--
-- Found by the first whole-game run over Pokemon XD (8,032 entries, 6.3 MB of index.lua): LuaJIT refused the
-- index ("main function has more than 65536 constants"), so TexEnhanceStore's index read failed, the store
-- counted as NONE and no XD texture loaded enhanced. Colosseum's 5,223 entries stayed just under the limit.
--
-- The same data, written so each function stays small: the entries go into the table through closures of
-- CHUNK entries each (every closure has its own constant table), then the usual `return { ... }`. Older stores
-- (one big table) still read the usual way; one past the limit is read by a small parser of the store's own
-- serializer format (strings %q, numbers, booleans, nested tables) - no code runs from the file either way.

local M = {}
M.CHUNK = 400

local function ser(v, ind)
  ind = ind or ""
  local t = type(v)
  if t == "string" then return ("%q"):format(v) end
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    return (math.floor(v) == v and math.abs(v) < 2 ^ 53) and ("%d"):format(v) or ("%.6g"):format(v)
  end
  if t == "boolean" then return tostring(v) end
  if t ~= "table" then return "nil" end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local parts = {}
  local inner = ind .. " "
  for _, k in ipairs(keys) do
    local ks = type(k) == "string" and k:match("^[%a_][%w_]*$") and k or ("[" .. ser(k) .. "]")
    parts[#parts + 1] = inner .. ks .. "=" .. ser(v[k], inner) .. ","
  end
  return "{\n" .. table.concat(parts, "\n") .. "\n" .. ind .. "}"
end
M.ser = ser

-- the index as Lua text: entries in closures of CHUNK entries, the rest as one table
function M.serialize(idx)
  local out = { "local E = {}\n" }
  local keys = {}
  for k in pairs(idx.entries or {}) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for i = 1, #keys, M.CHUNK do
    out[#out + 1] = "do local function f(t)\n"
    for j = i, math.min(#keys, i + M.CHUNK - 1) do
      local k = keys[j]
      out[#out + 1] = "t[" .. ser(k) .. "]=" .. ser(idx.entries[k], "") .. "\n"
    end
    out[#out + 1] = "end f(E) end\n"
  end
  local rest = {}
  for k, v in pairs(idx) do if k ~= "entries" then rest[k] = v end end
  local body = ser(rest, "")
  -- the entries field goes in by name (the closures filled E)
  body = body:gsub("^{\n", "{\n entries=E,\n", 1)
  out[#out + 1] = "return " .. body .. "\n"
  return table.concat(out)
end

-- ---- the fallback reader (the store's own format only) -----------------------------------------------------
function M.parse(src)
  if type(src) ~= "string" then return nil, "no data" end
  local pos = 1
  local n = #src
  local function skip()
    while true do
      local s, e = src:find("^%s+", pos)
      if s then pos = e + 1 end
      if src:sub(pos, pos + 1) == "--" then
        local nl = src:find("\n", pos, true)
        pos = nl and nl + 1 or n + 1
      else return end
    end
  end
  local value
  local function str()
    -- a %q string: \" \\ \n (escaped newline) \ddd
    local q = src:sub(pos, pos)
    pos = pos + 1
    local buf = {}
    while pos <= n do
      local c = src:sub(pos, pos)
      if c == q then pos = pos + 1; return table.concat(buf) end
      if c == "\\" then
        local d = src:sub(pos + 1, pos + 1)
        if d:match("%d") then
          local num = src:match("^%d%d?%d?", pos + 1)
          buf[#buf + 1] = string.char(tonumber(num))
          pos = pos + 1 + #num
        else
          local map = { n = "\n", t = "\t", r = "\r", ["\n"] = "\n", ["\\"] = "\\", ['"'] = '"', ["'"] = "'", a = "\a", b = "\b", f = "\f", v = "\v" }
          buf[#buf + 1] = map[d] or d
          pos = pos + 2
        end
      else
        buf[#buf + 1] = c
        pos = pos + 1
      end
    end
    error("unfinished string")
  end
  local function tbl()
    pos = pos + 1 -- {
    local t = {}
    local ai = 1
    while true do
      skip()
      local c = src:sub(pos, pos)
      if c == "}" then pos = pos + 1; return t end
      if c == "" then error("unfinished table") end
      local k
      if c == "[" then
        pos = pos + 1; skip(); k = value(); skip()
        if src:sub(pos, pos) ~= "]" then error("] expected at " .. pos) end
        pos = pos + 1; skip()
        if src:sub(pos, pos) ~= "=" then error("= expected at " .. pos) end
        pos = pos + 1
      else
        local name = src:match("^[%a_][%w_]*", pos)
        local after = name and src:match("^%s*=", pos + #name)
        if name and after and name ~= "true" and name ~= "false" and name ~= "nil" then
          k = name
          pos = pos + #name + #after
        end
      end
      skip()
      local v = value()
      if k == nil then k = ai; ai = ai + 1 end
      t[k] = v
      skip()
      local d = src:sub(pos, pos)
      if d == "," or d == ";" then pos = pos + 1 end
    end
  end
  value = function()
    skip()
    local c = src:sub(pos, pos)
    if c == "{" then return tbl() end
    if c == '"' or c == "'" then return str() end
    local num = src:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
    if num and #num > 0 and tonumber(num) then pos = pos + #num; return tonumber(num) end
    for _, w in ipairs({ "true", "false", "nil" }) do
      if src:sub(pos, pos + #w - 1) == w then pos = pos + #w; if w == "true" then return true elseif w == "false" then return false end return nil end
    end
    error("unexpected '" .. c .. "' at " .. pos)
  end
  local ok, r = pcall(function()
    skip()
    if src:sub(pos, pos + 5) ~= "return" then error("no return") end
    pos = pos + 6
    return value()
  end)
  if not ok then return nil, r end
  if type(r) ~= "table" then return nil, "not a table" end
  return r
end

return M
