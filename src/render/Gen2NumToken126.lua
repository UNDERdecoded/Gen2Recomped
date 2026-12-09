-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 126: THE {NUM} SLOT SURVIVES THE TEXT LOADER.
--
-- Polished Crystal's text engine prints numbers with TX_DECIMAL ($04: a dw
-- address and a size byte), and the importer writes that command as {NUM}
-- (RomExtractorGen2:gen2PolishedText / gen2PolishedControls).  The cache
-- kept it -- "{RAM:wPlayerName} got <sign>{NUM}\nfor winning!" -- but
-- Data.lua's sanitizeGen2Text ran every Gen 2 line through cleanGen2String
-- at load, and that pass deletes any {NAME} span it does not know: only
-- PLAYER / RIVAL / RAM were runtime tokens, so every one of Polished's 237
-- number slots was cut out before a single caller could fill it (round 125
-- had to put SentSomeToMomText's slot back by hand, Gen2MomSave125.line).
--
-- NUM is now a runtime token there too (one word in GEN2_RUNTIME_TOKENS), so
-- the slot reaches the caller.  A caller that knows the number fills it
-- (Commands.show_text's `subs` { NUM = n }, Gen2MomSave125.line's gsub);
-- one that does not still prints nothing in its place -- this handler, which
-- TextBox.TOKENS carries, expands an unfilled {NUM} to "" exactly as the
-- loader used to.  Off Gen 2 the token is left as it was (an unknown token
-- stays in the line verbatim, Tokens.expand's rule).  Nothing here holds
-- cartridge data.
local M = {}

function M.token()
  local ok, GV = pcall(require, "src.core.GameVersion")
  if ok and GV.isGen2 and GV.isGen2() then return "" end
  return "{NUM}"
end

return M
