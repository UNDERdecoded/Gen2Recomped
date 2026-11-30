-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S `special MoveTutor` (Special_MoveTutor), round 115.
--
-- Crystal's tutor is handed MOVETUTOR_* (1..3, an index into three fixed
-- moves).  This cartridge's scripts `setval <move>` and call the same label,
-- so wScriptVar arrives as the MOVE ITSELF; 0 turns the routine into the
-- move reminder (CheckCanLearnMoveTutorMove.reminder -> ChooseMoveToRelearn).
-- Read through Crystal's table every one of the hack's tutors taught the
-- fallback move.  The routine leaves wScriptVar 0 when a move was taught and
-- $FF when the player backed out, as Crystal's does.
--
-- Learnability is CanLearnTMHMMove's bitfield (the species record's `tmhm`,
-- tutor slots included, by form through Gen4Forms.definition).  The reminder
-- lists the level-up moves up to the mon's level it does not know.
local Commands = require("src.script.Commands")
local Strings = require("src.core.Strings")

local M = {}

function M.active()
  return require("src.core.GameVersion").get() == "polishedcrystal"
end

-- move index (MoveNames order) -> move id
function M.moveByIndex(data, index)
  index = tonumber(index)
  if not index then return nil end
  for id, def in pairs((data and data.moves) or {}) do
    if type(def) == "table" and def.index == index then return id end
  end
  return nil
end

local function knows(mon, id)
  for _, mv in ipairs(mon.moves or {}) do
    if mv.id == id then return true end
  end
  return false
end

function M.canLearn(data, mon, id)
  local def = require("src.pokemon.Gen4Forms").definition(data, mon)
  for _, m in ipairs((def and def.tmhm) or {}) do
    if m == id then return true end
  end
  return false
end

-- level-up moves at or under the mon's level it does not know, in learnset
-- order, each once
function M.remindable(data, mon)
  local def = require("src.pokemon.Gen4Forms").definition(data, mon)
  local rows, seen = {}, {}
  for _, entry in ipairs((def and def.learnset) or {}) do
    local id = entry.move or entry[2]
    local level = entry.level or entry[1] or 1
    if id and level <= (mon.level or 1) and not knows(mon, id) and not seen[id] then
      seen[id] = true
      rows[#rows + 1] = id
    end
  end
  return rows
end

function M.install(H)
  -- returns nothing: ScriptRunner reads a numeric return as a jump row
  local function answer(ctx, v)
    v = v % 256
    ctx.g2Var = v
    ctx.lastCheck = v ~= 0
  end

  local function say(ctx, text)
    if ctx.runner then Commands.show_text(ctx, text) end
  end

  local function name(ctx, mon)
    local def = ((ctx.game.data or {}).pokemon or {})[mon.species]
    return mon.nickname or (def and def.name) or tostring(mon.species)
  end

  local function teach(ctx, mon, id)
    -- LearnMove: straight in when there is a free slot (round 116; the
    -- forget menu asked even then)
    local def = ((ctx.game.data or {}).moves or {})[id]
    mon.moves = mon.moves or {}
    if def and #mon.moves < 4 then
      table.insert(mon.moves, { id = id, pp = def.pp or 0, ppUps = 0 })
      require("src.script.Commands").show_text(ctx, require("src.core.Strings")("%s: new move\n%s.", name(ctx, mon), def.name or id))
      return true
    end
    local learned = false
    require("src.ui.Screens").push(ctx.game, "MoveLearnMenu", mon, id, function(ok)
      learned = ok and true or false
      ctx.runner:resume()
    end)
    ctx.runner:yield()
    return learned
  end

  local function pickMove(ctx, rows)
    local runner, chosen, done = ctx.runner, nil, false
    local function finish() if not done then done = true runner:resume() end end
    local items = {}
    for _, id in ipairs(rows) do
      items[#items + 1] = { label = ((ctx.game.data.moves or {})[id] or {}).name or id,
                            onSelect = function() chosen = id finish() end }
    end
    items[#items + 1] = { label = Strings("CANCEL"), onSelect = finish }
    require("src.ui.Screens").push(ctx.game, "Menu", items,
      { tx = 8, ty = 0, tw = 12, maxVisible = 4, onCancel = finish })
    runner:yield()
    return chosen
  end

  local base = Commands.g2_move_tutor
  function Commands.g2_move_tutor(ctx, ...)
    if not M.active() then return base(ctx, ...) end
    local data = ctx.game and ctx.game.data
    if not (data and ctx.runner) then return answer(ctx, 0xFF) end
    local id
    if (ctx.g2Var or 0) ~= 0 then
      id = M.moveByIndex(data, ctx.g2Var)
      if not id then return answer(ctx, 0xFF) end
      ctx.game.stringBuffer = (data.moves[id] or {}).name or id
    end
    while true do
      local mon = H.pickPartyMon(ctx)
      if not mon then return answer(ctx, 0xFF) end
      if require("src.pokemon.Party").isEgg(mon) then
        require("src.core.Sound").play(data, "Denied")
      elseif id then
        if not M.canLearn(data, mon, id) then
          require("src.core.Sound").play(data, "Denied")
          say(ctx, Strings("%s can't\nlearn that move!", name(ctx, mon)))
        elseif knows(mon, id) then
          say(ctx, Strings("%s already\nknows that move.", name(ctx, mon)))
        elseif teach(ctx, mon, id) then
          return answer(ctx, 0)
        end
      else
        local rows = M.remindable(data, mon)
        if #rows == 0 then
          require("src.core.Sound").play(data, "Denied")
          say(ctx, Strings("%s has no\nmoves to remember.", name(ctx, mon)))
        else
          local pick = pickMove(ctx, rows)
          if pick then
            ctx.game.stringBuffer = (data.moves[pick] or {}).name or pick
            if teach(ctx, mon, pick) then return answer(ctx, 0) end
          end
        end
      end
    end
  end
end

return M
