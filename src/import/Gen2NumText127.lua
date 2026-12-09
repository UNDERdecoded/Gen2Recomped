-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 127: WHERE A POLISHED NUMBER COMES FROM.
--
-- Polished Crystal's TX_DECIMAL ($04) is `dw source, db size`, and the
-- importer wrote it as a bare {NUM}: the slot survived (round 126) but the
-- runtime could not tell a prize from a level from a contest score, so almost
-- no caller filled it.  Gold / Crystal's text_decimal already decodes as
-- {RAM:<symbol>} and the Gen 1 port writes its own as {NUM:<symbol>}
-- ({NUM:hDexRatingNumMonsSeen}); Polished now does the same: {NUM:<symbol>},
-- the label the cartridge's own symbol file gives the source address (WRAM
-- or HRAM; a bare address in hex when it has none).  Tokens.expand, the
-- show_text `subs` gsub ({NUM:?[%w_]*}) and the round-126 unfilled-slot
-- handler all read that shape already.  The width byte is not kept: the
-- text engine's DECIMAL command always left-aligns, so it only says how
-- many bytes the number has, which the runtime's own value already knows.
-- Nothing here holds cartridge data.
local M = {}

local function shortest(x, address, lo, hi, prefix)
  x._numNames127 = x._numNames127 or {}
  local cache = x._numNames127
  if cache[address] ~= nil then return cache[address] or nil end
  local best
  for name, loc in pairs(x.symbols or {}) do
    local a = type(loc) == "table" and tonumber(loc.address or loc[2]) or nil
    local b = type(loc) == "table" and tonumber(loc.bank or loc[1]) or nil
    if a == address and type(name) == "string" and name:sub(1, 1) == prefix
       and not name:find("%.") and a >= lo and a <= hi
       and (prefix ~= "w" or a < 0xD000 or b == nil or b <= 1) then
      if not best or #name < #best or (#name == #best and name < best) then best = name end
    end
  end
  cache[address] = best or false
  return best
end

-- the symbol a TX_DECIMAL source address carries
function M.name(x, address)
  address = tonumber(address)
  if not address then return nil end
  if address >= 0xFF80 and address <= 0xFFFE then
    return shortest(x, address, 0xFF80, 0xFFFE, "h")
  end
  if address >= 0xC000 and address < 0xE000 then
    local ok, n = pcall(x.gen2WramName, x, address)
    n = ok and n or shortest(x, address, 0xC000, 0xDFFF, "w")
    -- a union label the runtime does not fill gives way to one at the same
    -- address it does (wMartItem2BCD -> wBugContestFirstPlaceScore); a string
    -- buffer keeps its own name, being several things at once
    if n and not n:match("^wStringBuffer%d$") then
      local okK, F = pcall(require, "src.script.Gen2NumFill127")
      local known = okK and F.KNOWN or {}
      if not known[n] then
        local best
        for name, loc in pairs(x.symbols or {}) do
          local a = type(loc) == "table" and tonumber(loc.address or loc[2]) or nil
          local b = type(loc) == "table" and tonumber(loc.bank or loc[1]) or nil
          if a == address and known[name] and (a < 0xD000 or b == nil or b <= 1)
             and (not best or name < best) then
            best = name
          end
        end
        n = best or n
      end
    end
    return n
  end
  return nil
end

-- the token for `dw lo hi`
function M.token(x, lo, hi)
  local address = (tonumber(lo) or 0) + (tonumber(hi) or 0) * 256
  local n = M.name(x, address)
  return "{NUM:" .. (n or string.format("%04X", address)) .. "}"
end

return M
