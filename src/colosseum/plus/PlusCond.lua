-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: CONDITIONS for + content beyond round 1's { flag } / { story } (user decisions
-- D-G1 / D-G6, COLOSSEUM_PLUS.md 16.12): the circuit's gyms 1-4 open at story points during the
-- interludes and 5-8 after the credits; an HM quest opens when Wes has arrived in its town (or once
-- the town's story events are done); the post-credits quests appear only after the credits.
--
--   { flag = "ns.x", is? }      a + flag                 { story = n }    the disc story point >= n
--   { all = { c, ... } }       every one holds          { any = { c, ... } } one of them holds
--   { credits = true|false }    the credits have rolled (the disc's post-game flag, below)
--   { visited = "<room>" }      Wes has been in that town (the road's visited list, 15.7)
--   { badges = n }              at least n circuit badges
--   { discFlag = id }           a disc story flag is set (READ ONLY)
--   { dev = true }              a developer install (polish6: TEST content hidden from players)
--
-- Pure: the caller hands a context { flag(k), story(), discFlag(id), visited(room), badges() }.

local M = {}
-- the disc's "the credits have rolled" mark: flag 1144 is set by the casino floor's last scene before
-- the credits floor (field/Ending48: the room's post-game reset tests 1144 AND 1143); RECONSTRUCTED as the
-- post-game test (the story point itself is not usable after the credits: the reset clears 1141..1143)
M.CREDITS_FLAG = 1144

function M.test(c, ctx)
  if c == nil then return true end
  if c.clock ~= nil or c.phase ~= nil or c.raid ~= nil then return require("src.colosseum.plus.daynight.DayClock").test(c, ctx) end -- daynight1: the clock / phase / raid conditions (plus/daynight/DayClock)
  if c.gem ~= nil or c.gems ~= nil then return require("src.colosseum.plus.legends.LegendGems").test(c, ctx) end -- cphome1: { gem = species | "lqNN" } / { gems = n } (legends/LegendGems)
  if c.all then
    for _, s in ipairs(c.all) do if not M.test(s, ctx) then return false end end
    return true
  end
  if c.any then
    for _, s in ipairs(c.any) do if M.test(s, ctx) then return true end end
    return false
  end
  if c.credits ~= nil then
    local done = ctx.discFlag and ctx.discFlag(M.CREDITS_FLAG) or false
    if c.credits then return done == true end
    return not done
  end
  if c.visited then return ctx.visited and ctx.visited(c.visited) or false end
  if c.badges then local has = (ctx.badges and ctx.badges() or 0) >= c.badges; if c.is == false then return not has end return has end -- legends r9: { badges = n, is = false } = fewer than n
  if c.discFlag then
    local v = ctx.discFlag and ctx.discFlag(c.discFlag) or false
    if c.is == false then return not v end -- cpcred1: { discFlag = n, is = false } = the disc flag still clear
    return v and true or false
  end
  if c.flag then
    local v = ctx.flag and ctx.flag(c.flag) or false
    if c.is == false then return not v end
    return v and true or false
  end
  if c.story then return (ctx.story and ctx.story() or 0) >= c.story end
  -- polish6: { dev = true } holds only on a developer's install (PlusMode.editorEnabled: colosseum_plus/dev/editor.txt);
  -- TEST content (the Phenac test storeroom's door) stays out of players' games
  if c.dev ~= nil then local v = ctx.dev and ctx.dev() or false; if c.dev then return v and true or false end return not v end
  return true
end

-- the condition in words (journal "NOT YET", the editor's people list); nil when it holds
function M.why(c, ctx)
  if M.test(c, ctx) then return nil end
  if c.clock ~= nil or c.phase ~= nil or c.raid ~= nil then return require("src.colosseum.plus.daynight.DayClock").why(c, ctx) end -- daynight1
  if c.gem ~= nil or c.gems ~= nil then return require("src.colosseum.plus.legends.LegendGems").why(c, ctx) end -- cphome1
  if c.all then
    for _, s in ipairs(c.all) do local w = M.why(s, ctx); if w then return w end end
    return nil
  end
  if c.any then
    local parts = {}
    for _, s in ipairs(c.any) do parts[#parts + 1] = M.why(s, ctx) or "?" end
    return table.concat(parts, " or ")
  end
  if c.credits ~= nil then return c.credits and "after the credits" or "before the credits" end
  if c.visited then return "needs a visit to " .. tostring(c.visited) end
  if c.badges and c.is == false then return ("needs fewer than %d badges"):format(c.badges) end -- legends r9
  if c.badges then return ("needs %d badge%s (has %d)"):format(c.badges, c.badges == 1 and "" or "s", ctx.badges and ctx.badges() or 0) end
  if c.discFlag then return ("needs story flag %d"):format(c.discFlag) end
  if c.flag then return ("needs + flag %s %s"):format(c.flag, c.is == false and "unset" or "set") end
  if c.story then return ("needs story point %d (now %d)"):format(c.story, ctx.story and ctx.story() or 0) end
  if c.dev ~= nil then return c.dev and "developer installs only" or "not on a developer install" end
  return "condition not met"
end

return M
