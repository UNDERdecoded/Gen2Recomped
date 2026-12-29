-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: what is unlocked, per game (ach1).
--
-- One small file per game, saves/achievements/<game>.lua, beside the save
-- slots but never inside one: no achievement code writes to a game save. It
-- lives under saves/ so every whole-folder backup (RecompLauncher's, the data
-- folder move, portable installs) already carries it.
--
--   { format = 1, game = "red",
--     unlocked = { [key] = { t = os.time, earlier = true?, casual = true?, save = "hash"? } },
--     counters = { [key] = n },
--     casual   = { ["save hash"] = "imported" } }
--
-- Written with SaveSafety.atomicWrite (temp file, read back, .bak kept). An
-- unreadable file falls back to its .tmp / .bak; one written by a newer
-- version is shown but never written over.

local SaveSerializer = require("src.core.SaveSerializer")
local SaveSafety = require("src.core.SaveSafety")

local Store = { FORMAT = 1, DIR = "saves/achievements" }

local fsOverride
function Store._setFs(fs) fsOverride = fs end -- tests
local function fsNow()
  return fsOverride or require("src.core.SaveData").persistenceFs()
end

function Store.path(game) return Store.DIR .. "/" .. game .. ".lua" end

local function validId(game) return type(game) == "string" and game:match("^[%w_]+$") ~= nil end

function Store.blank(game)
  return { format = Store.FORMAT, game = game, unlocked = {}, counters = {}, casual = {} }
end

-- bytes -> a clean table, or nil. Every field is checked: the file can come
-- back from a sync folder.
function Store.decode(bytes, game)
  if type(bytes) ~= "string" or bytes == "" or #bytes > 1024 * 1024 then return nil end
  local ok, t = pcall(SaveSerializer.decode, bytes)
  if not ok or type(t) ~= "table" or type(t.unlocked) ~= "table" then return nil end
  if game and t.game ~= game then return nil end
  local out = Store.blank(t.game)
  out.format = tonumber(t.format) or 1
  for k, u in pairs(t.unlocked) do
    if type(k) == "string" and type(u) == "table" then
      out.unlocked[k] = {
        t = tonumber(u.t) or 0, earlier = u.earlier == true or nil, casual = u.casual == true or nil,
        save = type(u.save) == "string" and u.save or nil,
      }
    end
  end
  for k, n in pairs(type(t.counters) == "table" and t.counters or {}) do
    if type(k) == "string" and type(n) == "number" and n == n and n >= 0 then out.counters[k] = n end
  end
  for k, why in pairs(type(t.casual) == "table" and t.casual or {}) do
    if type(k) == "string" then out.casual[k] = tostring(why) end
  end
  return out
end

function Store.load(game)
  if not validId(game) then return Store.blank(game) end
  Store.wait()
  local fs, name = fsNow(), Store.path(game)
  for _, f in ipairs({ name, name .. ".tmp", name .. ".bak" }) do
    local bytes = SaveSafety.read(fs, f)
    local t = Store.decode(bytes, game)
    -- a file that does not read: the next write is the careful one (it is set
    -- aside there, and never replaces the good copy)
    if not t and bytes and bytes ~= "" then Store.careful[game] = true end
    if t then return t end
  end
  return Store.blank(game)
end

-- THE SAME WRITE ON A THREAD, for an unlock in the middle of play: a slow disk
-- took 85 ms here, which is a visible hitch. Same steps as atomicWrite (temp
-- file, read back, previous copy kept, rename). One at a time; nil = not
-- possible here, use Store.save.
Store.careful = {}
local job
local WORKER = [[
local dir, name, bytes, out = ...
local function read(p) local f = io.open(p, "rb"); if not f then return nil end; local s = f:read("*a"); f:close(); return s end
local function write(p, s) local f = io.open(p, "wb"); if not f then return false end; local ok = f:write(s); return f:close() and ok and true or false end
local main = dir .. name
local ok = write(main .. ".tmp", bytes) and read(main .. ".tmp") == bytes
if ok then
  local prev = read(main)
  if prev and prev ~= "" and prev ~= bytes then write(main .. ".bak", prev) end
  if not os.rename(main .. ".tmp", main) then os.remove(main); os.rename(main .. ".tmp", main) end
  ok = read(main) == bytes
end
out:push(ok and "ok" or "could not write")
]]

function Store.saveAsync(t)
  if job or not (love and love.thread and love.thread.newThread) then return nil end
  if type(t) ~= "table" or not validId(t.game) or Store.careful[t.game] or (t.format or 1) > Store.FORMAT then return nil end
  local fs, name = fsNow(), Store.path(t.game)
  local real = SaveSafety.realPath(fs, name)
  if not real then return nil end
  if fs.createDirectory then fs.createDirectory(Store.DIR) end
  local ok, started = pcall(function()
    local out, th = love.thread.newChannel(), love.thread.newThread(WORKER)
    th:start(real:sub(1, #real - #name), name, SaveSerializer.encode(t), out)
    return { th = th, out = out }
  end)
  if not ok then return nil end
  job = started
  return true
end

-- nil = still writing, or nothing was; true / false, why = it finished
function Store.poll()
  if not job then return nil end
  local r = job.out:pop()
  if not r and job.th:isRunning() then return nil end
  r = r or job.out:pop() or tostring(job.th:getError() or "the writer stopped")
  job = nil
  return r == "ok", r
end
function Store.busy() return job ~= nil end
function Store.wait()
  if not job then return nil end
  job.th:wait()
  return Store.poll()
end

function Store.save(t)
  if type(t) ~= "table" or not validId(t.game) then return false, "no game" end
  Store.wait()
  Store.careful[t.game] = nil
  if (t.format or 1) > Store.FORMAT then return false, "written by a newer version" end
  local fs, name = fsNow(), Store.path(t.game)
  if fs.createDirectory then fs.createDirectory(Store.DIR) end
  return SaveSafety.atomicWrite(fs, name, SaveSerializer.encode(t), {
    bak = name .. ".bak", decode = function(b) return Store.decode(b, t.game) end,
  })
end

-- an unlock the player keeps: a clean one beats a casual one, then the first
local function better(a, b)
  if not a then return b end
  if not b then return a end
  if (a.casual or false) ~= (b.casual or false) then return a.casual and b or a end
  return (b.t or 0) < (a.t or 0) and b or a
end

-- two devices' files -> one (union: nothing earned is ever lost)
function Store.merge(a, b)
  local out = Store.blank(a.game)
  out.format = math.max(a.format or 1, b.format or 1)
  for _, s in ipairs({ a, b }) do
    for k, u in pairs(s.unlocked) do out.unlocked[k] = better(out.unlocked[k], u) end
    for k, n in pairs(s.counters) do out.counters[k] = math.max(out.counters[k] or 0, n) end
    for k, w in pairs(s.casual) do out.casual[k] = out.casual[k] or w end
  end
  return out
end

-- CloudSync.syncVersions: the same file in the cloud store, merged both ways
function Store.syncCloud(store, game)
  if not validId(game) then return end
  local rel = "achievements/" .. game .. ".lua"
  local mine = Store.load(game)
  local theirs = Store.decode(store.read(rel), game)
  local both = theirs and Store.merge(mine, theirs) or mine
  if next(both.unlocked) == nil and next(both.casual) == nil then return end
  local bytes = SaveSerializer.encode(both)
  if bytes ~= SaveSerializer.encode(mine) then Store.save(both) end
  if not theirs or bytes ~= SaveSerializer.encode(theirs) then store.write(rel, bytes) end
  return true
end

return Store
