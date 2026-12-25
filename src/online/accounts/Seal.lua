-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: THE CODE SEAL (docs/online-accounts.md "Every signed-in device sees
-- the current code"). When a code is regenerated, the hub keeps
-- seal = Enc(key(old code), new code) and forgets both codes; a device that
-- still holds the old code opens the seal at its next sign-in. Someone with
-- the hub's files has neither code, so a seal tells them nothing.
--
--   Seal.close(oldCode, newCode, accountId, randomBytes) -> text
--   Seal.open(oldCode, text, accountId) -> newCode | nil
--
-- key = PBKDF2(old, "acct-seal:" .. id, Kdf.SEAL_ITERS) (a different salt
-- from the hub's verify hash); a keystream HMAC(key, "s" .. nonce .. i),
-- an HMAC tag (16 bytes) over nonce .. ciphertext.

local Kdf = require("src.online.accounts.Kdf")
local Crypto = require("src.online.discord.Crypto")
local bit = require("bit")

local Seal = {}

local function key(code, id) return Kdf.pbkdf2(code, "acct-seal:" .. tostring(id), Kdf.SEAL_ITERS) end

local function xorStream(k, nonce, data)
  local out, stream, pos = {}, "", 1
  local block = 0
  for i = 1, #data do
    if pos > #stream then
      block = block + 1
      stream, pos = Kdf.hmac(k, "s" .. nonce .. block), 1
    end
    out[i] = string.char(bit.bxor(data:byte(i), stream:byte(pos)))
    pos = pos + 1
  end
  return table.concat(out)
end

function Seal.close(oldCode, newCode, id, randomBytes)
  local k = key(oldCode, id)
  local nonce = (randomBytes or Crypto.randomBytes)(12)
  local ct = xorStream(k, nonce, newCode)
  local tag = Kdf.hmac(k, "t" .. nonce .. ct):sub(1, 16)
  return Crypto.b64(nonce .. ct .. tag)
end

function Seal.open(oldCode, text, id)
  local raw = type(text) == "string" and Crypto.unb64(text) or nil
  if not raw or #raw < 12 + 1 + 16 or #raw > 12 + 64 + 16 then return nil end
  local nonce, ct, tag = raw:sub(1, 12), raw:sub(13, -17), raw:sub(-16)
  local k = key(oldCode, id)
  if not Crypto.equal(Kdf.hmac(k, "t" .. nonce .. ct):sub(1, 16), tag) then return nil end
  return xorStream(k, nonce, ct)
end

return Seal
