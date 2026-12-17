-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: TEACHING AN HM (COLOSSEUM_PLUS.md 16.6) as a + script
-- step (p.teachHm): pick a party POKeMON, check that it can learn the move,
-- learn it into a free slot or run the forget flow - in which an HM move can
-- never be the one forgotten (the other games' rule). Original lines (+ text
-- ns "hm"). io = { say(key, vars), choose(key, vars, labels) -> i, yesno(key,
-- vars) -> bool, party(), moveName(id), types(species), compat(), saved() }.

local Core = require("src.colosseum.plus.hm.HmCore")

local M = {}
M.MAX_TRIES = 8 -- forget-flow rounds before it gives up (a loop cap)
M.stats = { runs = 0, learned = 0, cancelled = 0, cant = 0, locked = 0 }

function M.run(io, content, id, who)
  M.stats.runs = M.stats.runs + 1
  local def = Core.def(content, id)
  if not def then return "no_def" end
  local mvName = io.moveName(Core.moveId(def.move))
  local party = io.party() or {}
  if #party == 0 then return "no_party" end
  local labels = {}
  for i, m in ipairs(party) do labels[i] = tostring(m.name or ("#" .. tostring(m.species))) end
  labels[#labels + 1] = "CANCEL"
  -- round 8: the HM item used on a POKeMON from the bag names it already
  local i = who or io.choose("hm.teach_who", { move = mvName }, labels)
  local m = party[i or 0]
  if not m then M.stats.cancelled = M.stats.cancelled + 1; return "cancel" end
  local v = { mon = tostring(m.name), move = mvName }
  if m.egg or not Core.canLearn(def, m, io.types(m.species), io.compat and io.compat()) then
    M.stats.cant = M.stats.cant + 1
    io.say("hm.teach_cant", v)
    return "cant"
  end
  local r = Core.teach(m, def.move)
  if r == "known" then io.say("hm.teach_known", v); return "known" end
  if r == "learned" then
    M.stats.learned = M.stats.learned + 1
    io.say("hm.teach_learned", v)
    if io.saved then io.saved() end
    return "learned"
  end
  -- four moves: the forget flow
  for _ = 1, M.MAX_TRIES do
    if not io.yesno("hm.teach_full", v) then
      M.stats.cancelled = M.stats.cancelled + 1
      io.say("hm.teach_gave_up", v)
      return "cancel"
    end
    local names = {}
    for k, mv in ipairs(m.moves) do names[k] = io.moveName(mv) end
    names[#names + 1] = "CANCEL"
    local k = io.choose("hm.teach_which", v, names)
    if k and k <= #m.moves then
      local ok, why, old = Core.replace(content, m, k, def.move)
      if ok then
        io.say("hm.teach_forgot", { mon = v.mon, move = v.move, old = io.moveName(old) })
        io.say("hm.teach_learned", v)
        M.stats.learned = M.stats.learned + 1
        if io.saved then io.saved() end
        return "learned"
      end
      M.stats.locked = M.stats.locked + 1
      io.say("hm.teach_locked", { mon = v.mon, move = v.move, old = io.moveName(old) })
    end
  end
  return "cancel"
end

return M
