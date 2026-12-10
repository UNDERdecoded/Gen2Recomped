-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 131: TEXT THAT ENDS AT THE EDGE OF ITS BANK.
--
-- A section never crosses a bank, so a text's last byte can sit at $7FFF --
-- Polished Crystal's _BargainShopThanksText is six bytes at 13:$7FFA, its
-- terminator the bank's final byte.  The three text readers (Gen 2's
-- decodeGen2TextAt, Polished's gen2PolishedText, Prism's
-- gen2PrismDecodeTextAt) stopped three bytes short of the window so their
-- operand / "@"-peek look-aheads could never assert in Rom.offset, and the
-- line came out as "Thank".  Here the whole window is read: the decode runs
-- with x.rom swapped for a view whose reads past the bank answer nil (what a
-- look-ahead off the end needs), and with `x._textBank131` set, which is what
-- tells the three loops to use the full window.  If that run raises, the old
-- short-window read is what the caller gets, so nothing that decoded before
-- decodes worse.  Nothing here holds cartridge data.
local M = {}

local function view(rom)
  local v = {}
  local function inside(bank, a)
    if type(a) ~= "number" then return false end
    if bank == 0 then return a >= 0 and a < 0x4000 end
    return a >= 0x4000 and a < 0x8000
  end
  local data = rom.data
  function v.byte(_, bank, a)
    if not inside(bank, a) then return nil end
    if type(data) ~= "string" then
      local ok, b = pcall(rom.byte, rom, bank, a)
      return ok and b or nil
    end
    return data:byte((bank == 0 and a or bank * 0x4000 + a - 0x4000) + 1)
  end
  function v.word(_, bank, a)
    local lo, hi = v.byte(v, bank, a), v.byte(v, bank, a + 1)
    if not (lo and hi) then return nil end
    return lo + hi * 256
  end
  return setmetatable(v, { __index = rom })
end

-- run `fn(x, ...)` over the full bank window; nil, err when it raised
function M.full(x, fn, ...)
  if x._textBank131 then return true, fn(x, ...) end
  local rom = x.rom
  if not (x._textView131 and x._textView131Of == rom) then
    x._textView131, x._textView131Of = view(rom), rom
  end
  x.rom, x._textBank131 = x._textView131, true
  local res = { pcall(fn, x, ...) }
  x.rom, x._textBank131 = rom, nil
  if res[1] then return true, unpack(res, 2) end
  return false, res[2]
end

-- the trim a reader keeps off the window end: none inside M.full
function M.trim(x)
  return x and x._textBank131 and 0 or 3
end

return M
