-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 127: THE MONEY SIGN IN A LINE OF TEXT.
--
-- Polished Crystal's money lines ("<PLAYER> got <sign><NUM> for winning!",
-- the mart's prices, Mom, Pay Day, the blackout fee) carry the same tile
-- PrintNum writes for PRINTNUM_MONEY -- $EA there, a Pokedollar.  The
-- cartridge's charmap has no entry at that code (its e-acute is a different
-- one), so the text decoder fell back to Gold's table, where $EA IS e-acute:
-- every price drew as "e2440".
--
-- textGlyph asks here only for a code the version's own charmap leaves
-- unnamed.  If that code is the one PrintNum writes as the money sign (read
-- off the ROM by Gen2Parity124's yen reader), the glyph is "¥", which the
-- font maps back to that same tile (src/render/Gen2YenSign124.lua).  Gold,
-- Silver, Crystal and Prism name their sign in the charmap ($F0 = "¥"), so
-- nothing changes for them; a real e-acute (named in the charmap) is never
-- touched.  Nothing here holds cartridge data.
local M = {}

M.SEQ = "\194\165"

function M.code(x)
  if type(x) ~= "table" then return nil end
  if x._yen127 == nil then
    local ok, P = pcall(require, "src.import.Gen2Parity124")
    local okR, r = false, nil
    if ok and type(P) == "table" and P._yen124 then okR, r = pcall(P._yen124, x) end
    x._yen127 = (okR and type(r) == "table" and tonumber(r.code)) or false
  end
  return x._yen127 or nil
end

-- the glyph for a code the version's charmap leaves unnamed, or nil
function M.glyph(x, value)
  local c = M.code(x)
  if c and value == c then return M.SEQ end
  return nil
end

return M
