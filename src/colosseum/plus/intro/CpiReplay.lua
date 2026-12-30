-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS REGISTRY (cpintro5). The launcher's COLOSSEUM+ slot menu has one "CINEMATICS" row; it lists
-- every entry registered here (the opening THE AERIE, the post-credits montage, ...). Choosing one boots that slot and
-- plays the entry from the game's front end (CpIntro.wrapFront: the first title call), then the top menu follows.
-- Pure: no love.* and no other module at load, so the launcher can list the entries without the game.
--
-- API (one line per entry; a later register with the same id replaces it in place, keeping its position):
--   M.register(id, label, fn, unlockFlag, detail)
--     fn = function(fe) -> true when it took over the front end, OR a module path string whose .replay(fe) is called
--     unlockFlag = a + save flag (PlusSave store doc.flags) that must be set in the slot, or nil = always open
--   M.list() -> the entries in order; M.get(id); M.unlocked(entry, flags); M.play(id, fe) -> bool
-- Original code. -- cpintro5

local M = {}
M.entries = {}
M.stats = { plays = 0, err = nil }

function M.register(id, label, fn, unlockFlag, detail)
  assert(type(id) == "string" and id ~= "", "CpiReplay.register: id")
  local e
  for _, x in ipairs(M.entries) do if x.id == id then e = x end end
  if not e then e = { id = id }; M.entries[#M.entries + 1] = e end
  e.label, e.fn, e.flag, e.detail = tostring(label or id), fn, unlockFlag, detail
  return e
end

function M.get(id) for _, e in ipairs(M.entries) do if e.id == id then return e end end return nil end
function M.list() return M.entries end

-- flags = the slot's store doc.flags table (nil when the slot has no + state)
function M.unlocked(e, flags)
  if not (e and e.fn) then return false end
  if not e.flag then return true end
  return type(flags) == "table" and flags[e.flag] == true
end

function M.play(id, fe)
  local e = M.get(id)
  if not (e and e.fn) then return false end
  local ok, r = pcall(function()
    if type(e.fn) == "string" then return require(e.fn).replay(fe) end
    return e.fn(fe)
  end)
  if not ok then M.stats.err = tostring(r); return false end
  if r then M.stats.plays = M.stats.plays + 1 end
  return r and true or false
end

-- ==== the entries ===============================================================================================================
M.register("intro", "THE AERIE", "src.colosseum.plus.intro.CpIntro", nil, "the opening: Mew and Mewtwo, the floating lab")
-- the post-credits montage (CPLUS-CREDITS-1's CpCredits; its seen flag is set when it plays after the story's credits)
M.register("postcredits", "POST-CREDITS", "src.colosseum.plus.intro.CpCredits", "cpcred1.seen", "the legendary hunt after the story's ending credits")

return M
