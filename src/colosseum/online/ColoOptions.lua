-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COLOSSEUM PLAYER'S ONLINE CHOICES (online round 1), kept beside the
-- game's own files in the save folder: online/colosseum.json.
--
--   { options = { online = { ... } },   -- the same keys every other game
--                                        -- keeps in save.options.online
--                                        -- (OnlineSettings writes them,
--                                        -- LinkState.settings reads them)
--     look = { c = character row, t = { h, k, m } } }   -- MY LOOK
--
-- The Colosseum save (the story's files) is never touched.

local Json = require("src.link.Json")

local O = {}
O.PATH = "online/colosseum.json"

local cached

local function fs() return love and love.filesystem end

function O.load()
  if cached then return cached end
  local doc
  local f = fs()
  if f and f.getInfo and f.getInfo(O.PATH) then
    local ok, text = pcall(f.read, O.PATH)
    if ok and type(text) == "string" then
      local okJ, t = pcall(Json.decode, text)
      if okJ and type(t) == "table" then doc = t end
    end
  end
  doc = type(doc) == "table" and doc or {}
  doc.options = type(doc.options) == "table" and doc.options or {}
  doc.options.online = type(doc.options.online) == "table" and doc.options.online or {}
  if type(doc.look) ~= "table" then doc.look = nil end
  cached = doc
  return doc
end

-- ROUND 8: A SAVE WITHOUT THE DISK SYNC. love.filesystem.write flushes with
-- fsync on close (CacheFs's import note: ~66 ms a file on a hard disk); here
-- it measured 1.8 - 2.9 s per save on a busy disk, and MY LOOK's SAVE (and
-- every option toggle) froze the field that long (round 7's "Wes wears" shot:
-- 830 ms). The same bytes go to the same file through plain io.* (written to
-- a .tmp and renamed over), proven once by reading the first one back through
-- love.filesystem; when io.* cannot reach the save folder (a non-ASCII path,
-- a sandbox) it stays off and love.filesystem.write is used as before.
O.fastDir = nil -- nil: not tried, false: does not work, string: proven
local function fastWrite(f, rel, text)
  if O.fastDir == false or not (f.getSaveDirectory and f.getInfo) then return false end
  local dir = O.fastDir
  if not dir then
    local okD, d = pcall(f.getSaveDirectory)
    if not okD or type(d) ~= "string" or d == "" then O.fastDir = false return false end
    dir = d
  end
  local path = dir .. "/" .. rel
  local tmp = path .. ".tmp"
  local h = io.open(tmp, "wb")
  if not h then if not O.fastDir then O.fastDir = false end return false end
  local okW = h:write(text)
  local okC = h:close()
  if not (okW and okC) then os.remove(tmp) return false end
  -- the proof, before the real file is touched: love.filesystem sees the .tmp io.* wrote
  -- (else it is removed again and this road stays closed)
  if not O.fastDir then
    local info = f.getInfo(rel .. ".tmp", "file")
    if not (info and info.size == #text) then os.remove(tmp); O.fastDir = false return false end
    O.fastDir = dir
  end
  os.remove(path) -- (a rename does not replace a file on Windows)
  if not os.rename(tmp, path) then os.remove(tmp) return false end
  return true
end
O.stats = { fast = 0, slow = 0 }
O.fastWrite = fastWrite -- round 9: the trade journal writes the same way (ColoEscrow)

function O.save()
  local doc = O.load()
  local f = fs()
  if not (f and f.write) then return false end
  pcall(f.createDirectory, "online")
  local ok, text = pcall(Json.encode, doc)
  if not ok then return false end
  local okF, fast = pcall(fastWrite, f, O.PATH, text)
  if okF and fast then O.stats.fast = O.stats.fast + 1 return true end
  O.stats.slow = O.stats.slow + 1
  local okW = pcall(f.write, O.PATH, text)
  return okW
end

-- tests: forget what was read
function O._reset(doc) cached = doc end

function O.online() return O.load().options.online end
function O.options() return O.load().options end

-- a stand-in `game` for code that reads game.save.options (LinkState.settings,
-- OnlineSettings, OnlineWorld.settingsOptions)
function O.fakeGame(name)
  local doc = O.load()
  return { save = { options = doc.options, player = { name = name }, party = {} },
           writeOptions = function() O.save() end }
end

return O
