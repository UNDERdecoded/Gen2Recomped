-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: THE RECOVERY CODE (docs/online-accounts.md). 20 symbols in four
-- groups of five ("7KQ2M-..."), from the 31 invite-code symbols (no 0 O 1 I
-- L), 19 random (about 94 bits) + one check symbol (sum of position x value,
-- mod 31: every single typo and every swap of two neighbours is caught).
--
--   RecoveryCode.new(randomBytes) -> "XXXXX-XXXXX-XXXXX-XXXXX"
--   RecoveryCode.parse(text) -> canonical 20 symbols | nil, words
--   RecoveryCode.group(canonical) -> "XXXXX-XXXXX-XXXXX-XXXXX"
--   RecoveryCode.mask() -> "*****-*****-*****-*****" (the hidden view)

local R = {}

R.ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
R.LENGTH = 20
local N = #R.ALPHABET -- 31

local value = {}
for i = 1, N do value[R.ALPHABET:sub(i, i)] = i - 1 end

local function checkSymbol(body)
  local sum = 0
  for i = 1, #body do sum = sum + i * value[body:sub(i, i)] end
  local v = sum % N
  return R.ALPHABET:sub(v + 1, v + 1)
end

function R.group(c)
  return c:sub(1, 5) .. "-" .. c:sub(6, 10) .. "-" .. c:sub(11, 15) .. "-" .. c:sub(16, 20)
end

function R.new(randomBytes)
  local out = {}
  while #out < R.LENGTH - 1 do
    local bytes = randomBytes(32)
    for i = 1, #bytes do
      local b = bytes:byte(i)
      if b < N * 8 and #out < R.LENGTH - 1 then -- no modulo bias
        local v = b % N
        out[#out + 1] = R.ALPHABET:sub(v + 1, v + 1)
      end
    end
  end
  local body = table.concat(out)
  return R.group(body .. checkSymbol(body))
end

function R.parse(text)
  if type(text) ~= "string" then return nil, "Type the 20-letter code." end
  local s = text:upper():gsub("[%s%-]", "")
  if s:find("[01OIL]") then return nil, "Codes never use 0, O, 1, I or L." end
  if s:find("[^" .. R.ALPHABET .. "]") then return nil, "That isn't a recovery code." end
  if #s ~= R.LENGTH then return nil, "A recovery code is 20 letters and digits (" .. #s .. " typed)." end
  if checkSymbol(s:sub(1, R.LENGTH - 1)) ~= s:sub(R.LENGTH) then
    return nil, "There's a typo in the code: check each group."
  end
  return s
end

function R.mask() return "*****-*****-*****-*****" end -- hidden: nothing of the code shows

return R
