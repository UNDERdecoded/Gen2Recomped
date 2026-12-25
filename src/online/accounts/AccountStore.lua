-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: WHERE THIS DEVICE'S LINK HUB ACCOUNT LIVES: the player's own save
-- folder, accounts/account.dat. It holds the account id, the name, this
-- device's key and the recovery code (so LINK SETTINGS can show it again).
-- On Windows the file is locked to this Windows user (DPAPI,
-- CryptProtectData: another user or another PC can't read it; copied
-- elsewhere it just reads as "signed out"); on Android / iOS the save folder
-- is the app's private storage. Never logged (AccountStore.redact), never
-- sent anywhere but the hub that issued it.
--
--   AccountStore.load() -> rec | nil     AccountStore.save(rec) -> ok
--   AccountStore.clear()                 AccountStore.normalize(rec) (pure)
--   AccountStore.redact(text)            hide keys / codes in any text
--
-- rec = { v = 1, hub = "host:port" | nil, id, name, key, code = "<20 symbols>" | nil,
--         gen = <the code's generation>, codeStale = true | nil, discord = true | nil }
--
-- AccountStore.fs (tests): { read, write, remove }; AccountStore.protect
-- (tests / other systems): { seal(text) -> bytes | nil, open(bytes) -> text | nil }.

local Json = require("src.link.Json")

local S = {}

S.DIR = "accounts"
S.PATH = "accounts/account.dat"
S.VERSION = 1

local memory = {}

local function loveFs()
  local fs = love and love.filesystem
  if not (fs and fs.write) then return nil end
  return {
    read = function(path)
      local ok, info = pcall(fs.getInfo, path)
      if not (ok and info) then return nil end
      local okR, text = pcall(fs.read, path)
      return okR and text or nil
    end,
    write = function(path, text)
      pcall(fs.createDirectory, S.DIR)
      local ok, res = pcall(fs.write, path, text)
      return ok and res and true or false
    end,
    remove = function(path) pcall(fs.remove, path) return true end,
  }
end

S.fs = nil

local function fsys()
  if S.fs then return S.fs end
  return loveFs() or {
    read = function(path) return memory[path] end,
    write = function(path, text) memory[path] = text return true end,
    remove = function(path) memory[path] = nil return true end,
  }
end

---------------------------------------------------------------- DPAPI (Windows)

local dpapi -- false: not here
local function windowsProtect()
  if dpapi ~= nil then return dpapi or nil end
  dpapi = false
  local okF, ffi = pcall(require, "ffi")
  if not okF or ffi.os ~= "Windows" then return nil end
  local ok = pcall(function()
    ffi.cdef([[
      typedef struct { unsigned long cbData; unsigned char *pbData; } ACCT1_BLOB;
      int CryptProtectData(ACCT1_BLOB *pDataIn, const void *szDataDescr, ACCT1_BLOB *pOptionalEntropy,
                           void *pvReserved, void *pPromptStruct, unsigned long dwFlags, ACCT1_BLOB *pDataOut);
      int CryptUnprotectData(ACCT1_BLOB *pDataIn, void *ppszDataDescr, ACCT1_BLOB *pOptionalEntropy,
                             void *pvReserved, void *pPromptStruct, unsigned long dwFlags, ACCT1_BLOB *pDataOut);
      void *LocalFree(void *hMem);
    ]])
  end)
  if not ok then return nil end
  local okL, crypt = pcall(ffi.load, "crypt32")
  if not okL then return nil end
  local entropyText = "gen2recomped-acct1"
  local function blob(s)
    local b = ffi.new("ACCT1_BLOB")
    local buf = ffi.new("unsigned char[?]", #s)
    ffi.copy(buf, s, #s)
    b.cbData, b.pbData = #s, buf
    return b, buf
  end
  local function run(fn, s)
    local inB, inBuf = blob(s)
    local enB, enBuf = blob(entropyText)
    local out = ffi.new("ACCT1_BLOB")
    local UI_FORBIDDEN = 1
    local okC, r = pcall(fn, inB, nil, enB, nil, nil, UI_FORBIDDEN, out)
    local _ = inBuf, enBuf -- keep the buffers alive through the call
    if not okC or r == 0 or out.pbData == nil then return nil end
    local res = ffi.string(out.pbData, out.cbData)
    ffi.C.LocalFree(out.pbData)
    return res
  end
  dpapi = {
    seal = function(text) return run(crypt.CryptProtectData, text) end,
    open = function(bytes) return run(crypt.CryptUnprotectData, bytes) end,
  }
  return dpapi
end

S.protect = nil
local function protector()
  if S.protect ~= nil then return S.protect or nil end
  return windowsProtect()
end

---------------------------------------------------------------- the record

local function str(v, max, pat)
  if type(v) ~= "string" or v == "" or #v > max then return nil end
  if pat and not v:match(pat) then return nil end
  return v
end

function S.normalize(rec)
  if type(rec) ~= "table" then return nil end
  local id, key, name = str(rec.id, 40, "^[%w%-_]+$"), str(rec.key, 128, "^[%w%-_]+$"), str(rec.name, 32)
  if not (id and key and name) then return nil end
  return {
    v = S.VERSION, hub = str(rec.hub, 120), id = id, name = name, key = key,
    code = str(rec.code, 20, "^[2-9A-Z]+$"), gen = math.floor(tonumber(rec.gen) or 0),
    codeStale = rec.codeStale == true or nil, discord = rec.discord == true or nil,
  }
end

-- menus ask every frame: on the real file system the record is read (and
-- DPAPI-opened) again at most once a second; saves and clears drop the copy
local cached = { at = nil, rec = nil }
function S.forget() cached.at, cached.rec = nil, nil end

local function copyRec(r)
  if not r then return nil end
  local c = {}
  for k, v in pairs(r) do c[k] = v end
  return c
end

function S.load()
  if S.fs or not (love and love.timer and love.timer.getTime) then return S.loadNow() end
  local now = love.timer.getTime()
  if cached.at and now - cached.at < 1 and now >= cached.at then return copyRec(cached.rec) end
  cached.rec, cached.at = S.loadNow(), now
  return copyRec(cached.rec)
end

function S.loadNow()
  local raw = fsys().read(S.PATH)
  if type(raw) ~= "string" or raw == "" then return nil end
  local text
  if raw:sub(1, 3) == "P1:" then
    local p = protector()
    text = p and p.open(raw:sub(4)) or nil
  elseif raw:sub(1, 3) == "J1:" then
    text = raw:sub(4)
  end
  if not text then return nil end
  local ok, t = pcall(Json.decode, text)
  if not ok then return nil end
  return S.normalize(t)
end

function S.save(rec)
  local n = S.normalize(rec)
  if not n then return false end
  local ok, text = pcall(Json.encode, n)
  if not ok then return false end
  S.forget()
  local p = protector()
  local sealed = p and p.seal(text)
  return fsys().write(S.PATH, sealed and ("P1:" .. sealed) or ("J1:" .. text))
end

function S.clear()
  S.forget()
  fsys().remove(S.PATH)
  return true
end

-- hide anything key- or code-shaped before it reaches a log line or a report
function S.redact(text)
  text = tostring(text or "")
  text = text:gsub('("key"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("code"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("old"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("recovery"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("discord"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub("%w%w%w%w%w%-%w%w%w%w%w%-%w%w%w%w%w%-%w%w%w%w%w", "<hidden>")
  return text
end

return S
