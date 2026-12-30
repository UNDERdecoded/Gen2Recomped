-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 3: the run-time seams of I4's last side quests and the elders' board (COLOSSEUM_PLUS.md 4, 6, 7).
--   * SQ25 "Fence for the Yard": the Agate Day-Care's SECOND PEN is unfenced until SQ25 is done (or chapter I5 is done,
--     or the credits have rolled - the pen's "later" opening). A second deposit before that is refused with Della's
--     line `daycare.no_pen`; a save that already has two residents keeps them (only new deposits are checked).
--     DayCareRules.canDeposit is wrapped once (no edit of the Day-Care's files).
--   * SQ29 "Night Glow": the + flag `light.night` follows the road's clock (road/RoadPatch, through LightWild.phase;
--     LightField.tick) - the NIGHTBLOOMS show and answer only while it is set.
-- Pure parts (secondPen, nightTest) are exported for the tests.
-- (M.stats.nightFlips counts the flag's changes.)

local M = {}
M.stats = { penRefused = 0, nightTests = 0 }

-- is the second pen open? store: the + store (flag / quest reads); credits: the post-game mark (bool)
function M.secondPen(store, credits)
  if not store then return true end
  if store:flag("sq25.done") then return true end
  if store.quest and store:quest("i5") == "done" then return true end
  return credits and true or false
end

-- the night condition alone (pure: phase given)
function M.nightTest(c, phase)
  local n = phase == "night"
  if c.night then return n end
  return not n
end

function M.installPen(session)
  local ok, R = pcall(require, "src.colosseum.plus.daycare.DayCareRules")
  if not ok or type(R) ~= "table" or R._light3 or type(R.canDeposit) ~= "function" then return false end
  R._light3 = true
  local o = R.canDeposit
  R.canDeposit = function(party, i, residents)
    local why = o(party, i, residents)
    if why == nil and (residents or 0) >= 1 then
      local s = M.session -- cpqmem1: never the session the wrap was made in (an upvalue: it pinned the first HEART OF ORRE session's whole field after every quit)
      local credits = false
      pcall(function()
        local f = s.field and s.field:field()
        local PC = require("src.colosseum.plus.PlusCond")
        credits = f and f.flags and f.flags.test and f.flags:test(PC.CREDITS_FLAG) and true or false
      end)
      if not M.secondPen(s and s.store, credits) then M.stats.penRefused = M.stats.penRefused + 1; return "pen" end
    end
    return why
  end
  return true
end

-- the + flag light.night follows the clock (set / cleared on a change only): + conditions read it as an ordinary flag,
-- { flag = "light.night" } - the content validator and every cond reader already know flags
M.NIGHT_FLAG = "light.night"
function M.tickNight(store)
  if not store then return nil end
  local n = require("src.colosseum.plus.light.LightWild").phase() == "night"
  if (store:flag(M.NIGHT_FLAG) and true or false) ~= n then store:setFlag(M.NIGHT_FLAG, n); M.stats.nightFlips = (M.stats.nightFlips or 0) + 1 end
  return n
end

function M.install(session)
  M.session = session
  M.installPen(session)
  return true
end

return M
