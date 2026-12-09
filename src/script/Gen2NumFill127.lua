-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 127: FILLING POLISHED CRYSTAL'S NUMBER SLOTS.
--
-- The importer now writes TX_DECIMAL as {NUM:<source symbol>}
-- (src/import/Gen2NumText127.lua).  A number the cartridge prints is always
-- one some routine left at that address, and the port already keeps most of
-- them under its own names; this file is the bridge, symbol -> game state:
--
--   hMoneyTemp                  ctx.g2MoneyTemp   (the item maniacs' prices)
--   hScriptVar / wScriptVar     ctx.g2Var         (readvar, LyraPhone_*)
--   wItemQuantityChangeBuffer   ctx.g2ItemQuantity (setquantity)
--   wTempDexOwn / wTempDexSeen  the dex counts Pokedex_CountSeenOwn writes
--   wBugContest*PlaceScore      the judged board (src/world/BugContest.lua)
--   wCoins / wBlueCardBalance   the save's coins / Blue Card points
--   anything else               ctx.g2RamValues[name], where a command that
--                               computed the number recorded it
--
-- A slot nothing knows stays as it was and the round-126 handler prints it as
-- nothing (src/render/Gen2NumToken126.lua).
--
-- Two of the cartridge's routines that fill a slot had no port yet and are
-- added here (install):
--   callasm LyraPhone_GetFirstMonNextMove   the first non-egg party mon's
--       next level-up move (GetNextMove: the first learnset row whose level is
--       above the mon's): hScriptVar = that level (0 none, $FF an egg), the
--       move's name in wStringBuffer1, the species' in wStringBuffer3
--   special BugContestJudging               _BugContestJudging PRINTS the
--       placings before it answers: third, second, then first -- each the
--       contestant line (trainer class + name, or the player; the species
--       caught) and then the score line.  Shown when the cartridge's texts
--       carry their name slot (Polished); a cache whose first-place line was
--       cut short at its text_pause (Gold / Crystal) keeps the old silence.
-- Nothing here holds cartridge data.
local M = {}

-- names the runtime fills; the importer prefers one of these over another
-- label at the same address (wMartItem2BCD is wBugContestFirstPlaceScore)
M.KNOWN = {
  hMoneyTemp = true, hScriptVar = true, wScriptVar = true,
  wItemQuantityChangeBuffer = true, wTempDexOwn = true, wTempDexSeen = true,
  wBugContestFirstPlaceScore = true, wBugContestSecondPlaceScore = true,
  wBugContestThirdPlaceScore = true, wCoins = true, wBlueCardBalance = true,
  wBattleReward = true, wPayDayMoney = true, wCurPartyLevel = true,
  wCurWingQuantity = true,
}

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

local function dexCount(save, key)
  local dex = save and save.pokedex
  local n = 0
  for _ in pairs(dex and dex[key] or {}) do n = n + 1 end
  return n
end

local function contestScore(save, place)
  local ok, BC = pcall(require, "src.world.BugContest")
  local s = ok and BC.state and BC.state(save)
  local row = s and s.board and s.board[place]
  return row and row.score or nil
end

-- the value behind {NUM:name}, or nil
function M.value(ctx, game, name)
  if type(name) ~= "string" then return nil end
  game = game or (ctx and ctx.game)
  local save = (ctx and ctx.save) or (game and game.save)
  local named = ctx and ctx.g2RamValues and ctx.g2RamValues[name]
  if named ~= nil then return named end
  if name == "hMoneyTemp" then return ctx and ctx.g2MoneyTemp end
  if name == "hScriptVar" or name == "wScriptVar" then return ctx and ctx.g2Var end
  if name == "wItemQuantityChangeBuffer" then return ctx and ctx.g2ItemQuantity end
  if name == "wTempDexOwn" then return dexCount(save, "owned") end
  if name == "wTempDexSeen" then return dexCount(save, "seen") end
  if name == "wBugContestFirstPlaceScore" then return contestScore(save, 1) end
  if name == "wBugContestSecondPlaceScore" then return contestScore(save, 2) end
  if name == "wBugContestThirdPlaceScore" then return contestScore(save, 3) end
  if name == "wCoins" then return save and tonumber(save.coins) end
  if name == "wBlueCardBalance" then return save and tonumber(save.g2BlueCard) end
  return nil
end

local function digits(v)
  v = tonumber(v)
  if not v then return nil end
  return tostring(math.floor(v))
end

-- <PLURAL>: nothing for exactly one, else the first rule whose ending the
-- text so far ends in has that ending replaced (src/import/Gen2Parity127.lua)
function M.plural(rules, before, count)
  if tonumber(count) == 1 then return before end
  for _, r in ipairs(type(rules) == "table" and rules or {}) do
    local ending, repl = r[1] or "", r[2] or ""
    if ending == "" or before:sub(-#ending) == ending then
      return before:sub(1, #before - #ending) .. repl
    end
  end
  return before
end

local function pluralRules(game)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  return t and t.plural127 or nil
end

-- show_text's pass: every {NUM:name} the state knows, as its digits, and
-- each {PLURAL} against the count its rules name
function M.fill(ctx, text)
  if type(text) ~= "string" or not isGen2() then return text end
  if text:find("{NUM:", 1, true) then
    text = text:gsub("{NUM:([%w_]+)}", function(name)
      return digits(M.value(ctx, nil, name))
    end)
  end
  local P = text:find("{PLURAL}", 1, true) and pluralRules(ctx and ctx.game)
  if P then
    local count = M.value(ctx, nil, P.source)
    if count ~= nil then
      for _ = 1, 16 do
        local i = text:find("{PLURAL}", 1, true)
        if not i then break end
        text = M.plural(P.rules, text:sub(1, i - 1), count) .. text:sub(i + #"{PLURAL}")
      end
    end
  end
  return text
end

-- an unfilled {PLURAL} prints nothing on Gen 2, as the loader used to make it
function M.pluralToken()
  if isGen2() then return "" end
  return "{PLURAL}"
end

-- TextBox's {NUM} handler, for a line no script shows (no ctx)
function M.wrap(base)
  return function(game, arg)
    if arg and isGen2() then
      local v = digits(M.value(nil, game, arg))
      if v then return v end
    end
    return base and base(game, arg) or ""
  end
end

-- ------------------------------------------- LyraPhone_GetFirstMonNextMove
function M.nextMove(data, mon)
  if type(mon) ~= "table" then return 0 end
  if mon.isEgg then return 0xFF end
  local def = data and data.pokemon and data.pokemon[mon.species]
  local level = tonumber(mon.level) or 0
  for _, row in ipairs(def and def.learnset or {}) do
    local l = tonumber(row.level) or 0
    if l > level then return l, row.move end
  end
  return 0
end

local function lyraNextMove(ctx)
  local game = ctx.game
  local data = game and game.data
  local mon
  for _, m in ipairs(ctx.save and ctx.save.party or {}) do
    if not m.isEgg then mon = m break end
  end
  local level, move = M.nextMove(data, mon)
  ctx.g2Var = level
  ctx.lastCheck = level ~= 0
  if not mon then return end
  local def = data.pokemon and data.pokemon[mon.species]
  local md = move and data.moves and data.moves[move]
  game.stringBuffers = game.stringBuffers or {}
  if md then game.stringBuffers[1] = md.name or tostring(move) end
  if def then game.stringBuffers[3] = def.name end
end

-- ------------------------------------------------------ BugContestJudging
local function contestantName(game, def, id)
  if id == 1 then return game.save and game.save.player and game.save.player.name or "" end
  local c
  for _, row in ipairs(def and def.contestants or {}) do
    if row.id == id then c = row break end
  end
  if not c then return "" end
  local cls
  for _, t in pairs(game.data.trainers or {}) do
    if tonumber(t.index) == tonumber(c.trainerClass) then cls = t break end
  end
  local name = cls and cls.partyNames and cls.partyNames[c.trainerId]
  local parts = {}
  if cls and cls.name then parts[#parts + 1] = cls.name end
  if name then parts[#parts + 1] = name end
  return table.concat(parts, " ")
end

-- the three lines of a placing, filled; nil when a text lacks its name slot
function M.placeLines(game, row, place)
  local T = game.data.text or {}
  local keys = { "First", "Second", "Third" }
  local nameText = T["ContestJudging_" .. keys[place] .. "PlaceText"]
  local scoreText = T["ContestJudging_" .. keys[place] .. "PlaceScoreText"]
  if type(nameText) ~= "string" or type(scoreText) ~= "string" then return nil end
  local slot
  for n in nameText:gmatch("{RAM:([%w_]+)}") do
    if n ~= "wStringBuffer1" and n ~= "wPlayerName" then slot = n end
  end
  if not slot then return nil end
  local def = game.data.field and game.data.field.gen2BugContest
  local who = contestantName(game, def, row.id)
  local sp = row.species and game.data.pokemon and game.data.pokemon[row.species]
  local spName = sp and sp.name or ""
  local function esc(s) return (tostring(s):gsub("%%", "%%%%")) end
  local a = nameText:gsub("{RAM:" .. slot .. "}", esc(who)):gsub("{RAM:wStringBuffer1}", esc(spName))
  local score = tostring(row.score or 0)
  local b = scoreText:gsub("{NUM:[%w_]+}", score):gsub("{RAM:[%w_]+}", score)
  return a, b
end

local function announce(ctx)
  local game, runner = ctx.game, ctx.runner
  if not (game and runner and game.data) then return end
  local ok, BC = pcall(require, "src.world.BugContest")
  local s = ok and BC.state(ctx.save)
  local board = s and s.board
  if type(board) ~= "table" or #board < 3 then return end
  local lines = {}
  for _, place in ipairs({ 3, 2, 1 }) do
    local a, b = M.placeLines(game, board[place], place)
    if not a then return end
    lines[#lines + 1] = a
    lines[#lines + 1] = b
  end
  local TextBox = require("src.render.TextBox")
  for _, line in ipairs(lines) do
    game.stack:push(TextBox.new(game, line, function() runner:resume() end))
    runner:yield()
  end
end

-- Polished's BugContestJudging leaves the prize in a WRAM byte the results
-- script `readmem`s (src/import/Gen2Parity127.lua prizes127): first place by
-- the hour (GetValueByTimeOfDay), second / third fixed, anyone else the
-- consolation item.  Without it the script read 0 and offered "ITEM_000".
function M.prizeFor(P, placing, hour)
  if type(P) ~= "table" then return nil end
  if placing == 1 then
    local h = tonumber(hour) or 12
    local H = P.hours or {}
    if H[1] and h < H[1] then h = H[2] or h end
    local slot = 4
    if H[3] and h < H[3] then slot = 1
    elseif H[4] and h < H[4] then slot = 2
    elseif H[5] and h < H[5] then slot = 3 end
    return P.first and P.first[slot]
  elseif placing == 2 then return P.second
  elseif placing == 3 then return P.third end
  return P.other
end

function M.officerPrize(ctx, placing)
  local def = ctx.game and ctx.game.data and ctx.game.data.field and ctx.game.data.field.gen2BugContest
  local P = def and def.prizes127
  if not (P and P.addr and ctx.save) then return end
  local item = M.prizeFor(P, placing, tonumber(os.date("%H")))
  if not item then return end
  ctx.save.g2Wram = ctx.save.g2Wram or {}
  ctx.save.g2Wram[P.addr] = item
end

function M.install(H)
  local Commands = require("src.script.Commands")
  Commands.g2_lyra_next_move = lyraNextMove
  H.ASM.LyraPhone_GetFirstMonNextMove = H.ASM.LyraPhone_GetFirstMonNextMove or { "g2_lyra_next_move" }
  -- `takeitem ITEM_FROM_MEM ($FF), n`: the item is the script variable (the
  -- maniacs' `readmem wCurItem / takeitem $FF, 1`); lowered as ITEM_255, it
  -- took nothing, so the sold item stayed in the bag
  local take = Commands.take_item
  if take and not Commands._take127 then
    Commands._take127 = take
    Commands.take_item = function(ctx, itemId, count, ...)
      -- (the name table's row 255 is the CANCEL placeholder, never a bag item)
      if itemId == "ITEM_255" and isGen2() and ctx and ctx.save
         and ((ctx.save.inventory or {})[itemId] or 0) == 0 then
        itemId = string.format("ITEM_%03d", math.floor(tonumber(ctx.g2Var) or 0) % 256)
      end
      return take(ctx, itemId, count, ...)
    end
  end
  local judging = Commands.g2_bug_contest_judging
  if judging and not Commands._judging127 then
    Commands._judging127 = judging
    Commands.g2_bug_contest_judging = function(ctx, ...)
      local okB, BC = pcall(require, "src.world.BugContest")
      -- judge first (the cartridge prints the placings, then answers)
      local placing
      if okB and BC.judge and ctx.game then
        local okJ, p = pcall(BC.judge, ctx.game)
        placing = okJ and p or nil
      end
      M.officerPrize(ctx, placing)
      announce(ctx)
      return judging(ctx, ...)
    end
  end
end

return M
