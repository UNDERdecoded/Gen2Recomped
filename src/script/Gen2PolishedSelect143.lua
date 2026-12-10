-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 143: BT_PARTYSELECT AND BT_SWAPRENTALS AS THE
-- CARTRIDGE RUNS THEM.
--
-- Round 142 picked the three with a bare party list: A toggled a mon in or
-- out, three made the team.  engine/events/battle_tower BT_PartySelect is a
-- menu loop instead:
--   * the party menu in its BTLTower mode -- each row Able / Banned / First /
--     Second / Third (BT_CheckEnterState), "Choose 3 battle PkMn" below;
--   * A on a mon already picked takes it back out (BT_RemoveCurSelection);
--   * A on any other opens Enter / Summary / Cancel at (10,11)-(19,17), or
--     Summary / Cancel at (10,13)-(19,17) for a banned one (an egg or an
--     UberMons species); Enter adds it (the "too many" line past three),
--     Summary opens the stats screen, Cancel / B goes back to the list;
--   * the third Enter runs BT_LegalityCheck (same species; same held item
--     outside rental mode) -- an error line clears all three -- and then
--     BT_ConfirmPartySelection: "Enter battle?" in the box with Yes / No at
--     (14,13)-(19,17); No / B goes back with the three still picked;
--   * B on the list leaves (wScriptVar 0).
-- BT_SwapRentals: the six rentals in the same mode (yours First / Second /
-- Third, the beaten trainer's three Last foe), "Trade which PKMN?"; A picks
-- one (the hollow swap arrow), B on the second pick goes BACK TO THE FIRST
-- rather than out; the same mon twice resets; two from one side print
-- "You must trade PKMN between the teams!"; then the legality check and the
-- same Yes / No, a No (or an error) swapping the two back and looping.
-- Menus, cells and lines are the ROM's (field.gen2RomTables.polishedBT143,
-- party143, polishedTower142.lines).  Nothing here holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

local function log(msg) pcall(function() require("src.core.Logger").info("select143: " .. msg) end) end

function M.tables(game)
  local f = game and game.data and game.data.field
  local B = f and f.gen2RomTables and f.gen2RomTables.polishedBT143
  return type(B) == "table" and B.menu and B.yesNo and B or nil
end

-- a MenuHeader as a Menu (outer box y1..y2 / x1..x2, labels two rows apart)
local function menuOf(game, spec, handlers, onCancel)
  local Menu = require("src.ui.Menu")
  local items = {}
  for i, label in ipairs(spec.items) do
    items[i] = { label = label, onSelect = handlers[i] }
  end
  local m = Menu.new(game, items, { tx = spec.x1, ty = spec.y1, tw = spec.x2 - spec.x1 + 1,
                                    th = spec.y2 - spec.y1 + 1, onCancel = onCancel })
  m.index = math.max(1, math.min(#items, tonumber(spec.default) or 1))
  return m
end

-- push a state and wait (runner) until it has left the stack
local function await(game, runner, push)
  local Watch = { isOpaque = false }
  local done = false
  function Watch.update()
    if game.stack:top() == Watch then game.stack:pop() done = true runner:resume() end
  end
  function Watch.draw() end
  game.stack:push(Watch)
  push()
  if not done then runner:yield() end
end

local function partyMenu(game, opts)
  local PM = require("src.ui.PartyMenu")
  local m = PM.new(game, opts)
  m.index = opts.index or 1
  -- the hollow arrow only (PartyMenu's own swapFrom would swap the rows)
  m.hollow143 = opts.swapFrom
  game.stack:push(m)
  return m
end

-- one menu choice: the item index, or nil for B
local function choose(ctx, spec)
  local game, runner = ctx.game, ctx.runner
  local picked
  local handlers = {}
  for i = 1, #spec.items do handlers[i] = function() picked = i runner:resume() end end
  game.stack:push(menuOf(game, spec, handlers, function() runner:resume() end))
  runner:yield()
  return picked
end

-- BT_ConfirmPartySelection over the kept-open list: true for Yes
local function confirm(ctx, B, list)
  local old = list.pickPrompt
  list.pickPrompt = B.enterBattle or old
  local c = choose(ctx, B.yesNo)
  list.pickPrompt = old
  return c == 1
end

local function say(ctx, line)
  if line then Commands.show_text(ctx, line) end
end

-- BT_PartySelect.  P is Gen2PolishedTower142 (its banned / legality / tables).
-- Returns 1 when three were entered (selections into s.ram), 0 when left.
function M.select(ctx, want, rental, P)
  local game, runner = ctx.game, ctx.runner
  local T, s, B = P.tables(game), P.state(ctx.save), M.tables(game)
  want = want or 3
  local party = ctx.save.party
  local sel = {} -- party indices, in pick order
  local function stateOf(i, mon)
    if P._banned(T, game, mon) then return "Banned" end
    for k, j in ipairs(sel) do
      if j == i then return ({ "First", "Second", "Third" })[k] or "Third" end
    end
    return "Able"
  end
  local cursor = 1
  for _ = 1, 120 do
    local picked, list
    list = partyMenu(game, {
      pickOnly = true, keepOpen = true, index = cursor,
      pickPrompt = T.lines and T.lines.choose3 or nil,
      btState = stateOf,
      onCancel = function() runner:resume() end,
      onSwitch = function(mon) picked = mon runner:resume() end,
    })
    runner:yield()
    if not picked then
      log("left the party select")
      return 0
    end
    cursor = list.index
    local i = cursor
    local st = stateOf(i, picked)
    if st ~= "Able" and st ~= "Banned" then
      -- BT_RemoveCurSelection
      for k, j in ipairs(sel) do if j == i then table.remove(sel, k) break end end
      list:close()
    else
      local spec = st == "Banned" and (B.banned or B.menu) or B.menu
      local c = choose(ctx, spec)
      local action = c and (st == "Banned" and ({ "stats", "cancel" })[c] or ({ "enter", "stats", "cancel" })[c]) or "cancel"
      if action == "stats" then
        await(game, runner, function()
          require("src.ui.Screens").push(game, "SummaryMenu", picked, { mons = party, index = i })
        end)
        list:close()
      elseif action == "enter" then
        if #sel >= want then
          say(ctx, T.lines and T.lines.tooMany)
          list:close()
        else
          sel[#sel + 1] = i
          if #sel < want then
            list:close()
          else
            local picks = {}
            for k, j in ipairs(sel) do picks[k] = party[j] end
            local bad = P._legality(game, picks, rental)
            if bad ~= 0 then
              say(ctx, T.lines and (bad == 1 and T.lines.sameSpecies or T.lines.sameItem))
              sel = {}
              list:close()
            else
              local yes = confirm(ctx, B, list)
              list:close()
              if yes then
                local R = T.ram
                s.ram[R.wBT_PartySelectCounter] = want
                for k = 1, 6 do s.ram[R.wBT_PartySelections + k - 1] = 0xFF end
                for k, j in ipairs(sel) do s.ram[R.wBT_PartySelections + k - 1] = j - 1 end
                log("entered " .. table.concat(sel, ","))
                return 1
              end
            end
          end
        end
      else
        list:close()
      end
    end
  end
  log("GAVE UP: the party select ran 120 rounds")
  return 0
end

-- BT_SwapRentals over `six` (yours 1-3, theirs 4-6): the two indices traded
-- (gi in 1..3, ti in 1..3 of theirs), or nil when backed out
function M.swap(ctx, P, T, six)
  local game, runner = ctx.game, ctx.runner
  local B = M.tables(game)
  local real = ctx.save.party
  local order = {}
  for i = 1, #six do order[i] = i end
  local view = {}
  local function refresh() for i, k in ipairs(order) do view[i] = six[k] end end
  refresh()
  -- rental mode: BT_CheckEnterState's counter is $FF, the state slot + 1
  local function stateOf(i) return ({ "First", "Second", "Third" })[i] or "LastFoe" end
  local cursor = 1
  local result
  ctx.save.party = view
  for _ = 1, 120 do
    local first, list
    list = partyMenu(game, { pickOnly = true, keepOpen = true, index = cursor, party = view,
      pickPrompt = B.tradeWhich, btState = stateOf,
      onCancel = function() runner:resume() end,
      onSwitch = function(mon) first = mon runner:resume() end })
    runner:yield()
    if not first then break end
    local a = list.index
    cursor = a
    list:close()
    -- InitPartySwap: the hollow arrow on the first, pick the second
    local second
    list = partyMenu(game, { pickOnly = true, keepOpen = true, index = a, party = view, swapFrom = a,
      pickPrompt = B.tradeWhich, btState = stateOf,
      onCancel = function() runner:resume() end,
      onSwitch = function(mon) second = mon runner:resume() end })
    runner:yield()
    if not second then
      -- B on the second pick: back to the first (`jr c, .loop`)
    else
      local b = list.index
      if b == a then
        list:close() -- .reset_switch
      elseif (a <= 3) == (b <= 3) then
        say(ctx, B.mustSwap)
        list:close()
      else
        order[a], order[b] = order[b], order[a]
        refresh()
        local picks = { view[1], view[2], view[3] }
        local bad = P._legality(game, picks, true)
        local yes = false
        if bad ~= 0 then
          say(ctx, T.lines and (bad == 1 and T.lines.sameSpecies or T.lines.sameItem))
        else
          yes = confirm(ctx, B, list)
        end
        list:close()
        if yes then
          local gi, ti = math.min(a, b), math.max(a, b) - 3
          result = { gi, ti }
          break
        end
        -- .return_to_loop: swap them back
        order[a], order[b] = order[b], order[a]
        refresh()
      end
    end
    if list and game.stack:top() == list then list:close() end
  end
  ctx.save.party = real
  if result then log(("traded slot %d for their %d"):format(result[1], result[2])) end
  return result and result[1], result and result[2]
end

return M
