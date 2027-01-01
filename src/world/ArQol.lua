-- ADVENTURE RED'S CONVENIENCES, all of them this port's own and none on any other cartridge.
--   options (OPTION screen): AUTO RUN, INSTANT TEXT, MOVE HINTS
--   battle: hold L on the move list for the move's own page, R on the action menu throws a ball in a wild battle
--   everywhere: AUTOSAVE (src/world/ArAutosave.lua);  Start menu: the Poké Finder (src/ui/ArFinder.lua)
--   field: a new Repel is offered when one wears off;  bag: START sorts the open pocket;  Start menu: JOURNAL (with a page of tips) and a clock
local GameVersion = require("src.core.GameVersion")
local M = {}

function M.active() return GameVersion.get() == "adventure_red" end

local function options(game) return (game and game.save and game.save.options) or {} end

-- { save.options field, label, on by default }
M.OPTIONS = { { "arAutoRun", "Auto Run", false }, { "arInstantText", "Instant Text", false }, { "arMoveHints", "Move Hints", true }, { "arAutosave", "Autosave", true } }

function M.on(game, field)
  if not M.active() then return false end
  local v = options(game)[field]
  if v ~= nil then return v == true end
  for _, o in ipairs(M.OPTIONS) do if o[1] == field then return o[3] end end
  return false
end

--- Rows for OptionsMenu.buildRows, in its own shape.
function M.optionRows()
  local rows = {}
  for _, o in ipairs(M.active() and M.OPTIONS or {}) do
    rows[#rows + 1] = { id = o[1], label = o[2], top = true,   -- beside MY LOOK, not under the thirty rows below
      value = function(g) return M.on(g, o[1]) and "On" or "Off" end,
      step = function(g) g.save.options[o[1]] = not M.on(g, o[1]); return true end }
  end
  return rows
end

--- Does the player want to run now?  B runs; with AUTO RUN on, B walks.
function M.wantsRun(game, held)
  if M.on(game, "arAutoRun") then return not held end
  return held
end

-- ---- battle --------------------------------------------------------------------------------------------------------
--- "super" | "ultra" | "weak" | "feeble" | "none" | nil for a damaging move against the one foe standing.  Types only: it
--- gives away no ability and no item.
function M.moveHint(battle, move)
  if not (battle and move and M.on(battle.game, "arMoveHints")) then return nil end
  local def = battle.data.moves[move.id]
  if not def or (def.power or 0) <= 0 then return nil end
  local foe = battle.enemy
  if battle.isDouble and battle:isDouble() then
    foe = nil
    for _, pos in ipairs({ battle.POS.OPPONENT_LEFT, battle.POS.OPPONENT_RIGHT }) do
      local b = battle:battlerAt(pos)
      if b and (b.mon and b.mon.hp or 0) > 0 then
        if foe then return nil end   -- two foes: which one is meant is not known yet
        foe = b
      end
    end
  end
  if not foe or battle.ghost then return nil end
  local x = require("src.battle.TypeChart").effectiveness(def.type, foe.curTypes or foe.types or {})
  if type(x) ~= "number" then return nil end
  if x == 0 then return "none" end
  -- the chart answers in tenths or in whole multiples, by dataset
  local one = require("src.battle.TypeChart").effectiveness(def.type, {}) or 1
  x = x / (one ~= 0 and one or 1)
  return x >= 4 and "ultra" or x > 1 and "super" or x <= 0.25 and "feeble" or x < 1 and "weak" or nil
end

--- The ball R would throw: the last one thrown, else the first in the bag.
function M.quickBall(battle)
  local game = battle and battle.game
  if not (M.active() and game and battle.kind == "wild") or battle.noItems or battle.bugContest or battle.ghost or battle.safari then return nil end
  local save, ItemEffects = game.save, require("src.inventory.ItemEffects")
  local last = save.arLastBall
  if last and (save.inventory[last] or 0) > 0 then return last end
  for _, id in ipairs(require("src.inventory.Bag").order(save)) do
    if ItemEffects.isBall(id, game.data.items[id]) and (save.inventory[id] or 0) > 0 then return id end
  end
end

function M.throwQuickBall(battle)
  local ball = M.quickBall(battle)
  if not ball then return false end
  battle.phase, battle.afterQueue = "messages", "menu"
  require("src.ui.BagMenu").useItem(battle.game, battle, ball, { close = function() end })
  return true
end

-- ---- the story -----------------------------------------------------------------------------------------------------
--- Every message a script shows comes past here: a chapter's title card is written into the journal and saved after.
function M.textShown(ctx, id)
  if not (M.active() and ctx and ctx.save) then return end
  local text = ctx.data and ctx.data.text and ctx.data.text[id] or ctx.game and ctx.game.data.text and ctx.game.data.text[id] or id
  if type(text) == "table" then text = table.concat(text, " ") end
  if require("src.world.AdventureRedJournal").card(ctx.save, text) and M.on(ctx.game, "arAutosave") then require("src.world.ArAutosave").ask() end
end

-- THE WELCOME NOTE: once in a save's life, after the first second in which nothing else goes on, where the Journal is.  A save made
-- before there was a note, or brought in from an emulator, hears it too.
M.WELCOME = require("src.core.Strings").source("Welcome to Adventure Red!\fPress Start and open the Journal\nto see what to do next.\fPress Left there for tips about\nfinding Pokémon, saves and more.")
M.WELCOME_WAIT = 60

function M.welcome(game, ow)
  local save = game.save
  if not save or save.arWelcomed then return end
  if os.getenv("POKEPORT_DRIVER") and not M.FORCE_WELCOME then return end   -- a test run presses its own buttons
  local quiet = require("src.world.ArAutosave").quiet(game, ow)
  -- walking about counts as quiet too (nobody stands still for it), but the note itself waits for the step to end
  local walking = not quiet and ow.player and ow.player.moving and game.stack:top() == ow and not (ow.runner and ow.runner:isRunning())
  M.still = (quiet or walking) and (M.still or 0) + 1 or 0
  if not quiet or M.still < M.WELCOME_WAIT then return end
  save.arWelcomed, M.still = true, 0
  game.stack:push(require("src.render.TextBox").new(game, require("src.core.Strings")(M.WELCOME)))
end

--- Once a frame in the field.
function M.tick(game, ow)
  if M.active() then M.welcome(game, ow) end
  if M.active() and M.on(game, "arAutosave") then require("src.world.ArAutosave").tick(game, ow) end
end

-- ---- field ---------------------------------------------------------------------------------------------------------
M.REPELS = { "REPEL", "SUPER_REPEL", "MAX_REPEL" }

--- The Repel to offer once one wears off: the kind used last, else the weakest in the bag.
function M.nextRepel(save)
  if not M.active() then return nil end
  local inv = save.inventory or {}
  if save.arLastRepel and (inv[save.arLastRepel] or 0) > 0 then return save.arLastRepel end
  for _, id in ipairs(M.REPELS) do if (inv[id] or 0) > 0 then return id end end
end

--- "REPEL's effect wore off." and, with another in the bag, the question.  False = say the plain line.
function M.repelWoreOff(game)
  local id = M.nextRepel(game.save)
  if not id then return false end
  local def = game.data.items[id]
  local TextBox = require("src.render.TextBox")
  game.stack:push(TextBox.new(game, require("src.core.Strings")("The Repel's effect wore off.\nUse another %s?", def and def.name or id), nil, {
    choice = function(yes)
      if yes then require("src.ui.BagMenu").useItem(game, nil, id, { close = function() end }) end
    end }))
  return true
end

-- ---- bag -----------------------------------------------------------------------------------------------------------
--- Sort the ids of one pocket inside save.bagOrder: by name, or by the cartridge's own item order the next time.
function M.sortPocket(game, inPocket)
  local save = game.save
  local order, at, ids = require("src.inventory.Bag").order(save), {}, {}
  for i, id in ipairs(order) do if inPocket(id) then at[#at + 1] = i; ids[#ids + 1] = id end end
  local items = game.data.items or {}
  local function name(id) return tostring(items[id] and items[id].name or id) end
  local function number(id) return tonumber(items[id] and (items[id].index or items[id].id)) or 9999 end
  local function byName(a, b) local x, y = name(a), name(b); if x ~= y then return x < y end return tostring(a) < tostring(b) end
  local function byNumber(a, b) local x, y = number(a), number(b); if x ~= y then return x < y end return byName(a, b) end
  local sorted = true
  for i = 2, #ids do if byName(ids[i], ids[i - 1]) then sorted = false break end end
  table.sort(ids, sorted and byNumber or byName)
  for i, slot in ipairs(at) do order[slot] = ids[i] end
  return sorted and "number" or "name"
end

--- The Start menu's clock: "14:05", "Day".
function M.clock()
  local DayNight = require("src.world.AdventureRedDayNight")
  local hour = DayNight.currentHour()
  local stage = DayNight.stageForHour(hour)
  return ("%02d:%02d"):format(hour, os.date("*t").min), stage:sub(1, 1):upper() .. stage:sub(2)
end

return M
