-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE GAME STATE THE SCRIPTS READ AND WRITE (round 3). No love.* at load.
--
-- The scripts' core natives (docs/xd/FORMATS.md "Natives", class 0):
--   0.129 (id) a flag on      0.130 (id) a flag off     0.132 (id) -> the flag
--   0.131 (id, value) a game value (the story value, counters ...)
--   0.133 (id) -> the value
-- (ids in the scripts' own source order: the first argument is the one
-- pushed LAST, start.dol reads it at +8 of the native's arguments).
-- A new game is every flag and value 0. The store also keeps the player's
-- name (the name entry's default from the disc unless typed) and where the
-- player stood (CONTINUE).
--
-- Saved in xd_save/ (XdRuntime.SAVE_DIR) as a Lua table, never over a
-- Colosseum save; written after changes, at most once a second (the
-- field's update) and when a room is left.

local S = {}
S.PATH = "xd_save/xd_state.lua"
S.VERSION = 1

function S.new()
  return { version = S.VERSION, flags = {}, vals = {}, name = nil, at = nil, dirty = false }
end

-- ---- flags / values ----------------------------------------------------------------------
-- xd10: ONE STORE. start.dol keeps flags and values in one table by id (0x801A0364 gets,
-- 0x801A03A4 sets, through a 6-byte descriptor per id): 0.132 / 0.133 read the same entry,
-- 0.129 / 0.131 write it. M3_shrine_1F's hero_main reads EAGUN's battle as VALUE 1178 that
-- talk_128_logan sets as a FLAG: read apart, the battle scene replayed on every crossing.
function S.flag(st, id) return (st.flags[id] or (st.vals[id] or 0) ~= 0) and 1 or 0 end
function S.setFlag(st, id, on)
  on = on and true or nil
  if st.flags[id] ~= on then st.flags[id] = on; st.dirty = true end
  if not on and st.vals[id] then st.vals[id] = nil; st.dirty = true end -- xd10
end
function S.val(st, id) return st.vals[id] or (st.flags[id] and 1) or 0 end -- xd10: one store
-- xd5: a game id set either way (XD keeps flags and values in one store: start.dol
-- 0x801A0364 reads both; the speaker names' "known" ids are set as values of 1)
function S.known(st, id) return (st.flags[id] and true) or ((st.vals[id] or 0) ~= 0) end
function S.setVal(st, id, v)
  if v == 0 then v = nil end
  if st.vals[id] ~= v then st.vals[id] = v; st.dirty = true end
  if not v and st.flags[id] then st.flags[id] = nil; st.dirty = true end -- xd10: one store
end

-- ---- names --------------------------------------------------------------------------------
S.FALLBACK_NAME = "PLAYER"
-- The name entry's default names (the name entry menu's message table, cached at
-- import: data/generated/xd_text/name_entry_menu.lua): the first run of three
-- consecutive one-word capital names; the first is the default. Returns the
-- list or nil.
function S.defaultNames(t)
  if type(t) ~= "table" then return nil end
  local ids = {}
  for id, s in pairs(t) do if type(id) == "number" and type(s) == "string" then ids[#ids + 1] = id end end
  table.sort(ids)
  local function plain(s) return type(s) == "string" and #s >= 2 and #s <= 10 and s:match("^[A-Z]+$") ~= nil end
  for i = 1, #ids - 2 do
    local ok = true
    for k = 0, 2 do
      if ids[i + k] ~= ids[i] + k or not plain(t[ids[i + k]]) then ok = false; break end
    end
    if ok then
      local out = {}
      local k = 0
      while ids[i + k] == ids[i] + k and plain(t[ids[i + k]]) do out[#out + 1] = t[ids[i + k]]; k = k + 1 end
      return out
    end
  end
  return nil
end
S.NAMES_PATH = "data/generated/xd_text/name_entry_menu.lua"

-- the player's name: typed, else the disc's default, else a fallback
function S.playerName(st, cache)
  if st and type(st.name) == "string" and st.name ~= "" then return st.name end
  if cache then
    local ok, t = pcall(cache.loadLua, cache, S.NAMES_PATH)
    local list = S.defaultNames(ok and t or nil)
    if list and list[1] then return list[1] end
  end
  return S.FALLBACK_NAME
end

-- ---- save / load ----------------------------------------------------------------------------
local function ser(v, out)
  local t = type(v)
  if t == "number" then out[#out + 1] = (v == math.floor(v) and ("%d"):format(v) or ("%.6g"):format(v))
  elseif t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    out[#out + 1] = "{"
    local keys = {}
    for k in pairs(v) do if type(k) == "number" or type(k) == "string" then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b)
      if type(a) == type(b) then return a < b end
      return type(a) == "number"
    end)
    for _, k in ipairs(keys) do
      if k ~= "dirty" then
        out[#out + 1] = type(k) == "number" and ("[%d]="):format(k) or ("[%q]="):format(k)
        ser(v[k], out)
        out[#out + 1] = ","
      end
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "nil" end
end
function S.encode(st)
  local out = { "return " }
  ser(st, out)
  out[#out + 1] = "\n"
  return table.concat(out)
end

function S.decode(src)
  if type(src) ~= "string" then return nil end
  local fn = loadstring and loadstring(src) or load(src)
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  if not ok or type(t) ~= "table" or t.version ~= S.VERSION then return nil end
  t.flags, t.vals = type(t.flags) == "table" and t.flags or {}, type(t.vals) == "table" and t.vals or {}
  t.dirty = false
  return t
end

-- fs: love.filesystem-like (getInfo, read, write, createDirectory); nil = love.filesystem
local function fsOf(fs) return fs or (love and love.filesystem) end

function S.exists(fs)
  fs = fsOf(fs)
  return fs ~= nil and fs.getInfo(S.PATH) ~= nil
end

function S.load(fs)
  fs = fsOf(fs)
  if not fs or not fs.getInfo(S.PATH) then return nil end
  return S.decode(fs.read(S.PATH))
end

function S.save(st, fs)
  fs = fsOf(fs)
  if not fs then return false end
  pcall(fs.createDirectory, S.PATH:match("^(.*)/"))
  local ok = pcall(fs.write, S.PATH, S.encode(st))
  if ok then st.dirty = false end
  return ok
end

-- xd4: the party (members { species, level, moves, hp, max }); a new game starts with start.dol's
-- POKeMON (XdBattleImport.starter: xd_battle4.lua's starter), its stats from the species row
function S.starterParty(cache)
  local ok, doc = pcall(cache.loadLua, cache, "data/generated/xd_battle4.lua")
  local s = ok and type(doc) == "table" and doc.starter
  if not s then return {} end
  local sp = doc.species and doc.species[s.species]
  local R = require("src.colosseum.battle.BattleRules")
  local st = R.stats(sp and sp.b or { 50, 50, 50, 50, 50, 50 }, s.level)
  return { { species = s.species, level = s.level, moves = s.moves, hp = st.hp, max = st.hp } }
end

-- the one store of a running XD game (XdApp: NEW GAME = S.new(), CONTINUE = S.load())
S.current = nil
function S.get()
  if not S.current then S.current = S.load() or S.new() end
  return S.current
end
function S.begin(st) S.current = st or S.new(); return S.current end

return S
