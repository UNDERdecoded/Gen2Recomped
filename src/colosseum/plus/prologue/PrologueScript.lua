-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 17: the prologue's two script calls (PlusScript's api, one "-- plus17" line):
--   p.prologueCard({ "text key", ... })  the chapter card (black, three lines; Prologue.draw) - the keys are the quest's own
--   p.proCam / p.proCamEnd / p.proShake / p.proAlert / p.proWalk / p.proFace / p.proClip / p.proSfx   round 18: the
--                                        prologue's in-engine scenes (prologue/PrologueScene)
--   p.prologueEnd()                      the last beat: hand over to the game's opening (Prologue.handoff, once the
--                                        script has ended) - only while the prologue runs; anywhere else it does nothing

local M = {}

function M.script(p, runner)
  local Prologue = require("src.colosseum.plus.prologue.Prologue")
  function p.prologueCard(keys)
    local Content = require("src.colosseum.plus.PlusContent")
    local lines = {}
    for _, k in ipairs(type(keys) == "table" and keys or { keys }) do
      local s = Content.text(runner.content, p.ns, tostring(k), "en")
      lines[#lines + 1] = type(s) == "table" and table.concat(s, " ") or tostring(s or k)
    end
    Prologue.card(lines)
  end
  function p.prologueEnd() return Prologue.requestHandoff() end
  -- round 18: the scene calls (prologue/PrologueScene: camera glides, shake, "!", Wes's walk / clips, sounds)
  pcall(function() require("src.colosseum.plus.prologue.PrologueScene").script(p) end)
end

return M
