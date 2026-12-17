-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CO-OP BATTLE WIRE (online round 11): a battle's events and state as ONE string.
--
-- The world's wire is JSON (src/online/net/Wire: depth 16, string keys only).
-- A battle event is a nested table with NUMBER keys (the text variables
-- vars[0x0D] ...) and references to the battle's POKeMON, so a co-op turn
-- travels as a single string field in this small format instead:
--
--   z            nil          t / f        true / false
--   n<num>;      a number     s<len>:<bytes>   a string
--   m<k>,<i>;    the POKeMON at b.sides[k].party[i] (a reference, not a copy)
--   {  key value key value ...  }   a table
--
-- encode(v, refOf) -> string     refOf(tbl) -> k, i when tbl is a battle POKeMON
-- decode(s, monAt) -> v | nil, why   monAt(k, i) -> the receiving side's POKeMON
-- Functions, userdata and keys starting with "_" are left out; tables nest at
-- most MAX_DEPTH deep and a string is at most MAX_BYTES long. The parser never
-- runs code (no load()). Game-neutral: nothing here knows Colosseum.

local W = {}

W.MAX_DEPTH = 24
W.MAX_BYTES = 60000
W.MAX_NODES = 40000

local function encodeInto(out, v, refOf, depth, seen)
  local t = type(v)
  if v == nil then out[#out + 1] = "z"
  elseif t == "boolean" then out[#out + 1] = v and "t" or "f"
  elseif t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then out[#out + 1] = "z"
    elseif v == math.floor(v) and v > -2 ^ 53 and v < 2 ^ 53 then out[#out + 1] = ("n%d;"):format(v)
    else out[#out + 1] = ("n%.17g;"):format(v) end
  elseif t == "string" then out[#out + 1] = ("s%d:"):format(#v); out[#out + 1] = v
  elseif t == "table" then
    local k, i
    if refOf then k, i = refOf(v) end
    if k then out[#out + 1] = ("m%d,%d;"):format(k, i); return end
    if depth >= W.MAX_DEPTH or seen[v] then out[#out + 1] = "z"; return end
    seen[v] = true
    out[#out + 1] = "{"
    for key, val in pairs(v) do
      local kt = type(key)
      local ok = (kt == "number" and key == key) or (kt == "string" and key:sub(1, 1) ~= "_")
      local vt = type(val)
      if ok and vt ~= "function" and vt ~= "userdata" and vt ~= "thread" then
        encodeInto(out, key, nil, depth + 1, seen)
        encodeInto(out, val, refOf, depth + 1, seen)
      end
    end
    out[#out + 1] = "}"
    seen[v] = nil
  else
    out[#out + 1] = "z"
  end
end

function W.encode(v, refOf)
  local out = {}
  encodeInto(out, v, refOf, 0, {})
  return table.concat(out)
end

function W.decode(s, monAt)
  if type(s) ~= "string" then return nil, "not a string" end
  if #s > W.MAX_BYTES then return nil, "too long" end
  local pos, nodes = 1, 0
  local function fail(why) error({ why = why .. " at " .. pos }, 0) end
  local function num(stop)
    local e = s:find(stop, pos, true)
    if not e then fail("unterminated number") end
    local v = tonumber(s:sub(pos, e - 1))
    if not v then fail("bad number") end
    pos = e + 1
    return v
  end
  local value
  value = function(depth)
    nodes = nodes + 1
    if nodes > W.MAX_NODES then fail("too many nodes") end
    local c = s:sub(pos, pos)
    pos = pos + 1
    if c == "z" then return nil
    elseif c == "t" then return true
    elseif c == "f" then return false
    elseif c == "n" then return num(";")
    elseif c == "s" then
      local len = num(":")
      if len < 0 or len ~= math.floor(len) or pos + len - 1 > #s then fail("bad string") end
      local v = s:sub(pos, pos + len - 1)
      pos = pos + len
      return v
    elseif c == "m" then
      local k = num(",")
      local i = num(";")
      return monAt and monAt(k, i) or nil
    elseif c == "{" then
      if depth >= W.MAX_DEPTH then fail("nested too deeply") end
      local t = {}
      for _ = 1, W.MAX_NODES do
        if pos > #s then fail("unterminated table") end
        if s:sub(pos, pos) == "}" then pos = pos + 1; return t end
        local k = value(depth + 1)
        local v = value(depth + 1)
        if type(k) == "number" or type(k) == "string" then t[k] = v end
      end
      fail("table too long")
    end
    fail("bad tag " .. tostring(c))
  end
  local ok, v = pcall(value, 0)
  if not ok then return nil, type(v) == "table" and v.why or tostring(v) end
  if pos <= #s then return nil, "trailing bytes at " .. pos end
  return v
end

return W
