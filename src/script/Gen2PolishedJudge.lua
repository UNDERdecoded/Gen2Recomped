-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: `special JudgeMachine` (13:$5EBC), round 111.
--
--   the machine's event off   OffText, nothing else
--   on                        IntroText + YES/NO (NO: CancelText); WhichMon,
--                             SelectMonFromParty (B: CancelText; an egg:
--                             EggText and out); PrepText, then JudgeSystem's
--                             screen (src/ui/Gen2JudgeScreen.lua) on that
--                             mon; afterwards ContinueText + YES/NO again
--
-- Every line and the screen's art come from field.polished.judge111
-- (src/import/Gen2PolishedJudge.lua).
local Commands = require("src.script.Commands")

local M = {}

local function judge(ctx)
  local data = ctx.game and ctx.game.data
  local f = data and data.field
  local p = f and f.polished
  return p and p.judge111 or nil
end
M.judge = judge

function M.install(H)
  -- returns nothing: ScriptRunner reads a numeric return as a jump row
  local function say(ctx, text)
    if type(text) == "string" and text ~= "" then Commands.show_text(ctx, text) end
  end

  local function ask(ctx, text)
    local yes = false
    if not (ctx.runner and text) then return false end
    Commands.show_text(ctx, text, nil, { choice = function(v) yes = v and true or false ctx.runner:resume() end })
    return yes
  end

  local function screen(ctx, mon)
    local game, runner = ctx.game, ctx.runner
    local party = game.save and game.save.party or {}
    local index = 1
    for i, m in ipairs(party) do if m == mon then index = i end end
    game.stack:push(require("src.ui.Gen2JudgeScreen").new(game, {
      judge = judge(ctx), party = party, index = index,
      onClose = function() runner:resume() end,
    }))
    runner:yield()
  end

  function Commands.g2_pc_judge(ctx)
    local j = judge(ctx)
    if not (j and j.texts and ctx.runner) then return end
    local t = j.texts
    local on = true
    if type(j.onEvent) == "table" and j.onEvent.event then
      on = H.flagSet(ctx, j.onEvent.event)
    elseif type(j.onEvent) == "table" and j.onEvent.engine then
      local name = require("src.script.Gen2Flags").engineFlag(j.onEvent.engine)
      on = require("src.script.Flags").get(ctx.save, name) and true or false
    end
    if not on then say(ctx, t.off) return end
    local prompt = t.intro
    while true do
      if not ask(ctx, prompt) then say(ctx, t.cancel) return end
      say(ctx, t.which)
      local mon = H.pickPartyMon(ctx)
      if not mon then say(ctx, t.cancel) return end
      if require("src.pokemon.Party").isEgg(mon) then say(ctx, t.egg) return end
      say(ctx, t.prep)
      screen(ctx, mon)
      prompt = t.again
    end
  end
  H.SPECIALS.JudgeMachine = "g2_pc_judge"
end

return M
