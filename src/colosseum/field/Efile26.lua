-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE E-FILES' OWN LINES (round 26). start.dol 0x80115E6C, give kind 3 (an
-- e-file): after the common "found" / "put away" lines (Box25) the code
-- switches on the item number (0x80116054):
--   538 -> cover 0x3B33, file 0x3B34      539 -> cover 0x3B39, file 0x3B30
--   540 -> cover 0x3B37, file 0x3B38      541 -> cover 0x3B35, file 0x3B36
--   547 -> cover 0x44C4, file 0x44C5
-- the cover line ("... is written on the cover. Read it?") is shown, then
-- 0x8001E184 asks YES / NO (window 0x12); on YES the file's text follows. Any
-- other number has no case in the switch (its line id stays 0): the port
-- shows nothing more for it. All FROM CODE.

local M = {}
M.LINES = {
  [538] = { 0x3B33, 0x3B34 }, [539] = { 0x3B39, 0x3B30 }, [540] = { 0x3B37, 0x3B38 },
  [541] = { 0x3B35, 0x3B36 }, [547] = { 0x44C4, 0x44C5 },
}
M.stats = { covers = 0, read = 0, declined = 0 }

-- after the box's own lines: the cover question, YES / NO, the file
function M.after(f, item, done)
  local l = M.LINES[item]
  local ev = f and f.events
  if not (l and ev) then return done and done() end
  M.stats.covers = M.stats.covers + 1
  local function choose()
    ev:openChoice(function(pick)
      if pick == 0 then
        M.stats.read = M.stats.read + 1
        if not ev:openText(l[2], nil, done) and done then done() end
      else
        M.stats.declined = M.stats.declined + 1
        if done then done() end
      end
    end)
  end
  if not ev:openText(l[1], nil, choose) then choose() end
end

function M.install()
  local B = require("src.colosseum.field.Box25")
  if B._efile26 then return end
  B._efile26 = true
  local oGive = B.give
  B.give = function(f, row, done)
    if row and row.give == 3 and M.LINES[row.item or -1] then
      return oGive(f, row, function() M.after(f, row.item, done) end)
    end
    return oGive(f, row, done)
  end
end

return M
