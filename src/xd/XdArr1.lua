-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE SCRIPT ARRAYS (class 7, the core's own natives). -- xdarr1
--
-- FROM CODE (start.dol): the native op (0x8023C2A8 -> 0x8023ACDC) sends class 7 to the core's 0x802426B4
-- (classes 0 / 4 / 7 / 0x36 are the core's; the rest go through the host's vtable). An array IS its TCOD ARRY entry,
-- in place: +0x00 count, +0x04 a cursor (0 in the file), +0x08 an id word, +0x0C 0, then the elements as 8-byte script
-- values {s16 type, s16, u32 value} from +0x10 (the file's {type << 16, value} pairs). The handler first checks the
-- receiver (function 1 excepted): not type 7 or a null pointer -> nothing (result int 0). Then a 27-entry jump table
-- (0x80418A10, functions 0 .. 0x1A):
--   7.3            a debug print of the count (sprintf 0x800DF790 into the string buffer) - no game effect
--   7.16 (i)       GET: i (int, float truncated, else 0x8024206C) >= count -> int 0; else 0x8024213C (i < 0 -> int 0)
--                  -> the element (strings / vectors copied through the script's temp buffers, others type + value)
--   7.17 (i, v)    SET: 0x80242100 - i < 0 or i >= count -> ignored (no growth); else the element = v (type + value)
--   7.18           LENGTH: int count
--   7.19 (n), 7.20 (v), 7.25 (n, v ..) call empty functions (0x802420B4 / 0x802420B0: blr) - no effect
--   7.22           cursor = 0
--   7.23           NEXT: cursor >= count -> int 0; else the element at the cursor, cursor + 1 (0x802420B8)
--   7.24           AT END: int 1 when cursor >= count, else 0
--   every other function: nothing.
-- So arrays start with the values the ARRY entry carries (the script file is loaded per room, so a room load starts
-- them again) and never grow. The scripts' census (234 TCODs): 118 arrays in 38 scripts, every element type 1 (int),
-- 494 non-zero initial values (menu label message ids, DUKING's species name ids, the PC boxes' 2..7 / 1..6 rows ..);
-- calls: 7.16 x111, 7.17 x618 only.
-- Before xdarr1 the port's 7.16 / 7.17 (Xd6Field) started every element at 0 with no bounds: reads of the initial
-- values gave 0 (DUKING: "Have you caught a 0?"). The storage stays the port's s.arr6[k] (plain numbers, 0-based) so
-- Xd28Post / XdCut3 read the same tables. Switch: XDARR1=0 = before (Xd6Field's unseeded 7.16 / 7.17).

local M = { ON = os.getenv("XDARR1") ~= "0" }
M.stats = { get = 0, set = 0, oob = 0, seeded = 0, other = 0 }
M.N = setmetatable({}, { __mode = "k" }) -- table -> count (bounds)
M.CUR = setmetatable({}, { __mode = "k" }) -- table -> cursor (7.22 / 7.23 / 7.24)

local function s32(v) return v >= 2147483648 and v - 4294967296 or v end

-- (pure) the TCOD's arrays: { [k] = { n, id, vals = { [0 ..] = number }, types = { [0 ..] = type } } } or nil
function M.rows(bytes)
  if type(bytes) ~= "string" then return nil end
  local XD = require("src.xd.XdFormats")
  local C = require("src.xd.XdScriptCode")
  local t = XD.tcod(bytes)
  local ar = t and t.by and t.by.ARRY
  if not ar then return {} end
  local out = {}
  for k = 0, math.min(ar.count or 0, 256) - 1 do
    local at = C.u32(bytes, ar.offset + 0x20 + k * 4)
    local h = at and ar.offset + 0x10 + at
    local n = h and C.u32(bytes, h)
    if n and n <= 4096 then
      local row = { n = n, id = C.u32(bytes, h + 8) or 0, vals = {}, types = {} }
      for e = 0, n - 1 do
        local ty = C.u32(bytes, h + 16 + e * 8)
        local v = C.u32(bytes, h + 16 + e * 8 + 4)
        if not ty or not v then row.n = e; break end
        ty = math.floor(ty / 65536)
        row.types[e] = ty
        row.vals[e] = (ty == 2 and C.f32(v)) or s32(v)
      end
      out[k] = row
    end
  end
  return out
end

local function rowsOf(vm)
  if not vm then return nil end
  if vm.arr1rows == nil then
    local ok, r = pcall(M.rows, vm.bytes13)
    vm.arr1rows = (ok and r) or false
  end
  return vm.arr1rows or nil
end

-- seed table t (array k) from vm's ARRY entry once: the initial values + the count
local function seed(t, vm, k)
  if M.N[t] ~= nil then return end
  local rows = rowsOf(vm)
  local row = rows and rows[k]
  if not row then return end
  for e = 0, row.n - 1 do if t[e] == nil then t[e] = row.vals[e] end end -- an earlier unseeded table keeps its writes
  M.N[t] = row.n
  M.stats.seeded = M.stats.seeded + 1
end

-- the floor's s.arr6 (set at each room load): an array table is made (and seeded from the room script s.vm) on its
-- first look-up, so the port's other readers of s.arr6 (Xd28Post 0.151 / 40.29, XdCut3 35.89) see the initial
-- values too
function M.lazy(s)
  return setmetatable({}, { __index = function(t, k)
    if type(k) ~= "number" then return nil end
    local a = {}
    rawset(t, k, a)
    seed(a, s.vm, k)
    return a
  end })
end

-- the runtime array k of the floor (s.arr6[k]), seeded from the calling script's ARRY entry the first time;
-- returns the table and its count (nil = unknown: unbounded, as before)
function M.array(s, vm, k)
  s.arr6 = s.arr6 or {}
  local t = s.arr6[k]
  if t == nil then t = {}; s.arr6[k] = t end
  seed(t, vm, k)
  return t, M.N[t]
end

local function intOf(x) if x >= 0 then return math.floor(x) end return -math.floor(-x) end

-- the class-7 natives over nat (replaces Xd6Field's 7.16 / 7.17 when M.ON)
function M.natives(s, nat)
  nat[7] = nat[7] or {}
  local c7 = nat[7]
  local T = require("src.xd.XdScriptCode").T
  local function num(v) return (v and type(v.v) == "number") and v.v or 0 end
  local function recv(vm, n)
    local r = n.recv
    if r and r.t ~= nil and r.t ~= T.ARRAY then return nil end
    local k = (r and type(r.v) == "number") and r.v or 0
    return M.array(s, vm, k)
  end
  c7[16] = function(vm, _, n)
    M.stats.get = M.stats.get + 1
    local t, cnt = recv(vm, n)
    if not t then return 0 end
    local i = intOf(num(n.top(1)))
    if cnt and (i < 0 or i >= cnt) then M.stats.oob = M.stats.oob + 1; return 0 end
    return t[i] or 0
  end
  c7[17] = function(vm, _, n)
    M.stats.set = M.stats.set + 1
    local t, cnt = recv(vm, n)
    if not t then return 0 end
    local i = intOf(num(n.top(1)))
    if cnt and (i < 0 or i >= cnt) then M.stats.oob = M.stats.oob + 1; return 0 end
    t[i] = num(n.top(2))
    return 0
  end
  c7[18] = function(vm, _, n)
    local t, cnt = recv(vm, n)
    if not t then return 0 end
    if cnt then return cnt end
    local m = 0
    for k in pairs(t) do if type(k) == "number" and k + 1 > m then m = k + 1 end end
    return m
  end
  c7[22] = function(vm, _, n) local t = recv(vm, n); if t then M.CUR[t] = 0 end; return 0 end
  c7[23] = function(vm, _, n)
    local t, cnt = recv(vm, n)
    if not t then return 0 end
    local c = M.CUR[t] or 0
    if cnt and c >= cnt then return 0 end
    M.CUR[t] = c + 1
    return t[c] or 0
  end
  c7[24] = function(vm, _, n)
    local t, cnt = recv(vm, n)
    if not t then return 0 end
    return ((M.CUR[t] or 0) >= (cnt or 0)) and 1 or 0
  end
  for _, f in ipairs({ 3, 19, 20, 25 }) do
    c7[f] = function() M.stats.other = M.stats.other + 1; return 0 end -- empty in the game (a debug print / blr)
  end
end

return M
