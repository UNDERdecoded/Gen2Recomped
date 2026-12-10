-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128: A YES/NO THAT RIDES A BOX ALREADY ON SCREEN.
--
-- Script_yesorno opens its menu over whatever the text box holds.  The
-- lowering folds `writetext X / yesorno` into one ask(X), but only when the
-- two rows are adjacent.  Every Gen 2 cartridge has prompts with something
-- between them:
--
--   writetext <offer> / special PlaceMoneyTopRight / yesorno     (all five)
--   writetext <ask> / checkitem n / iffalse .no / yesorno         (Polished)
--   writetext <ask> / sendif / yesorno, writetext / addvar / ... (Prism)
--
-- There the fold failed, the writetext printed and waited for A, and the
-- yesorno -- given no text -- re-asked ctx.g2LastText: the same box twice
-- (the item maniacs' "Would you accept ¥20 for it?" was the report).
--
-- Now such a writetext is lowered as g2_show_text_held128: the box types out
-- and STAYS (TextBox opts.stay), the script runs on, and the yesorno that
-- follows opens its ChoiceBox over that same box.  A path that never reaches
-- the yesorno (the iffalse / sendif ones) gets the old behaviour back: the
-- held box waits for A when it is the top screen again, and a following text
-- waits for that A before it opens.  Nothing here holds cartridge data.
local M = {}

local HELD = "g2_show_text_held128"

-- L.yesorno's hook: when its writetext is not the row right before it (that
-- one the old fold handles), hold every writetext the yesorno can be riding:
-- walking back from it to the last row that ends a path or shows another kind
-- of box.  Prism's `sif / writetext A / selse / writetext B / sendif / yesorno`
-- rides A on one path and B on the other.
local STOP = { g2_return = true, g2_yesno = true, g2_show_halfword_text = true,
  g2_ask_cellnum = true, jump = true }
function M.lower(s)
  if not (s and s.out and s.lastTextRow and s.lastTextRow < #s.out) then return end
  local n = 0
  for i = #s.out, 1, -1 do
    local row = s.out[i]
    local op = type(row) == "table" and row[1] or nil
    if op == "show_text" and row[2] ~= nil then
      s.out[i] = { HELD, row[2] }
      n = n + 1
    elseif op == HELD then
      n = n + 1
    elseif STOP[op] and not (op == "jump" and n > 0) then
      break
    end
    if #s.out - i > 24 then break end
  end
end

local function onStack(game, box)
  local st = game and game.stack and game.stack.states
  if not st then return nil end
  for k = #st, 1, -1 do if st[k] == box then return k end end
  return nil
end

local function drop(ctx, box)
  local game = ctx.game
  local k = onStack(game, box)
  if k then
    if k == #game.stack.states then game.stack:pop()
    else
      table.remove(game.stack.states, k)
      if box.exit then box:exit() end
    end
  end
  if ctx.g2HeldBox128 == box then ctx.g2HeldBox128 = nil end
end

-- the held box, if it is still on screen
function M.held(ctx)
  local box = ctx and ctx.g2HeldBox128
  if box and onStack(ctx.game, box) then return box end
  if ctx then ctx.g2HeldBox128 = nil end
  return nil
end

local function showHeld(ctx, textId)
  local Commands = require("src.script.Commands")
  local runner = ctx.runner
  local TextBox = require("src.render.TextBox")
  Commands.show_text(ctx, textId, nil, { stay = { onShown = function()
    local game = ctx.game
    local box = game.stack:top()
    if getmetatable(box) == TextBox then
      ctx.g2HeldBox128 = box
      -- back on top with nothing over it (the path skipped the yesorno):
      -- an ordinary box again -- A or B closes it, and a script parked
      -- on it (M.waitHeld) carries on
      box.update = function(self, dt)
        if self.stayShown and ctx.g2HeldBox128 == self then
          local input = game.input
          if input:wasPressed("a") or input:wasPressed("b") then
            require("src.core.Sound").play(game.data, "Press_AB")
            local resume = self.resume128
            self.resume128 = nil
            drop(ctx, self)
            if resume then resume() end
          end
          return
        end
        return TextBox.update(self, dt)
      end
    end
    runner:resume()
  end } })
end

-- a text (or the script's end) after a held box that is the top screen
-- waits for its A first, as the box would have before this round
function M.waitHeld(ctx)
  local box = M.held(ctx)
  if not box then return end
  local game = ctx.game
  if game.stack:top() == box and ctx.runner then
    local runner = ctx.runner
    box.resume128 = function() runner:resume() end
    runner:yield()
  else
    drop(ctx, box)
  end
end

local function askHeld(ctx, box)
  local game, runner = ctx.game, ctx.runner
  local ChoiceBox = require("src.ui.ChoiceBox")
  local cb = box.choiceBox or {}
  game.stack:push(ChoiceBox.new(game, function(yes)
    drop(ctx, box)
    ctx.lastCheck = yes
    runner:resume()
  end, { anchor = "bottom", tx = cb.tx, ty = cb.ty, tw = cb.tw, th = cb.th }))
  runner:yield()
end

function M.install()
  local Commands = require("src.script.Commands")
  if Commands._yesno128 then return end
  Commands._yesno128 = true
  Commands[HELD] = function(ctx, textId)
    M.waitHeld(ctx)
    showHeld(ctx, textId)
  end
  local yesno = Commands.g2_yesno
  Commands.g2_yesno = function(ctx, textId, ...)
    local box = textId == nil and M.held(ctx)
    if box then return askHeld(ctx, box) end
    M.waitHeld(ctx)
    return yesno(ctx, textId, ...)
  end
  local show = Commands.show_text
  Commands.show_text = function(ctx, ...)
    if ctx and ctx.g2HeldBox128 then M.waitHeld(ctx) end
    return show(ctx, ...)
  end
end

M._lower = M.lower
return M
