-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 146: WHAT START -> SAVE SAYS, AND WHERE IT ASKS.
--
-- Round 145 drew the cartridge's save box but kept the port's own words
-- ("Would you like to SAVE the game?", "Now saving...", "<name> saved the
-- game!" with a button press to close) and the shared YES/NO box at the
-- right edge -- which on Prism covered the play time.  Each cartridge asks
-- through its own code: Gold / Silver / Crystal / Prism hand PlaceYesNoBox
-- `ld bc, 0, 7` (the box sits at the LEFT, under the save box's corner);
-- Polished calls YesNoBox (14, 7).  After a YES, Gold / Silver / Crystal
-- print "SAVING... DON'T TURN OFF THE POWER.", wait 16 frames, save, wait 32,
-- print "<PLAYER> saved the game.", play the save sound and wait 30; Prism and
-- Polished save first and print only the second line.  None of those lines
-- waits for a button (they end in `done`), and the menu closes on its own.
-- Every line, position and count is field.gen2RomTables.saveAsk146
-- (src/import/Gen2Parity146.lua).  Nothing here holds cartridge data.
local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.saveAsk146
  return type(T) == "table" and type(T.question) == "string" and type(T.yesNo) == "table" and T or nil
end

-- the line as the TextBox prints it: the player's name spliced in
local function line(game, s)
  local name = tostring(game.save and game.save.player and game.save.player.name or "")
  s = tostring(s or "")
  s = s:gsub("{RAM:wPlayerName}", function() return name end)
  return s
end
M._line = line

local function remove(game, state)
  local st = game.stack.states or {}
  for i = #st, 1, -1 do
    if st[i] == state then table.remove(st, i) return true end
  end
  return false
end

-- run the steps after a YES; `drop` takes the save box down at the end
function M.run(game, T, drop)
  local TextBox = require("src.render.TextBox")
  local steps = T.steps
  if type(steps) ~= "table" or #steps == 0 then
    -- no steps imported: save and close, still silently
    game:writeSave()
    require("src.core.Sound").play(game.data, "Save")
    drop()
    return
  end
  local seq = { isOpaque = false, saveAsk146 = true, i = 0, wait = 0, cur = nil }
  function seq.draw() end
  local function finish()
    remove(game, seq)
    if seq.cur then remove(game, seq.cur) seq.cur = nil end
    drop()
  end
  -- one step per call; false when it handed control to a text box
  local function advance()
    seq.i = seq.i + 1
    local s = steps[seq.i]
    if not s then finish() return false end
    if s.kind == "text" and s.text then
      -- PrintText over the same box: the old line goes, the new one types
      remove(game, seq)
      if seq.cur then remove(game, seq.cur) end
      local box
      box = TextBox.new(game, line(game, s.text), nil, {
        stay = { onShown = function() game.stack:push(seq) end },
      })
      -- r147: the cartridge's forced text speed for this line (src/ui/Gen2Save147.lua)
      pcall(require("src.ui.Gen2Save147").dress, game, box, s.text)
      seq.cur = box
      game.stack:push(box)
      return false
    elseif s.kind == "delay" then
      seq.wait = tonumber(s.frames) or 0
    elseif s.kind == "save" then
      game:writeSave()
    elseif s.kind == "sfx" then
      local okS, src = pcall(require("src.core.Sound").play, game.data, "Save")
      -- WaitSFX: hold until the sound is over (capped: 4 s)
      if okS and type(src) == "userdata" and src.isPlaying then seq.src, seq.srcCap = src, 240 end
    end
    return true
  end
  function seq.update()
    if seq.src then
      seq.srcCap = seq.srcCap - 1
      local okP, playing = pcall(seq.src.isPlaying, seq.src)
      if okP and playing and seq.srcCap > 0 then return end
      seq.src = nil
    end
    if seq.wait > 0 then seq.wait = seq.wait - 1 return end
    for _ = 1, #steps + 1 do
      if not advance() then return end
      if seq.wait > 0 or seq.src then return end
    end
  end
  game.stack:push(seq)
end

-- START -> SAVE after the box is up: the question, the YES/NO where the
-- cartridge puts it, and the steps; true when handled
function M.ask(game, panel, drop)
  local T = M.tables(game)
  if not T then return false end
  local TextBox = require("src.render.TextBox")
  local yn = T.yesNo
  game.stack:push(TextBox.new(game, line(game, T.question), nil, {
    choiceBox = { tx = yn.x, ty = yn.y, tw = yn.w or 6, th = yn.h or 5 },
    choice = function(yes)
      -- r147: NO reopens the START menu (src/ui/Gen2Save147.lua)
      if not yes then drop() require("src.ui.Gen2Save147").refused(game) return end
      -- r148: AskOverwriteSaveFile (src/ui/Gen2Overwrite148.lua)
      require("src.ui.Gen2Overwrite148").check(game, function() M.run(game, T, drop) end,
        function() drop() require("src.ui.Gen2Save147").refused(game) end)
    end,
  }))
  return true
end

return M
