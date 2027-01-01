-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ leave1 (user 2026-12-31: "enemies that should disappear after certain story events should disappear just one example is
-- clearing the waterwork area in phenac"): a quest's VILLAINS (Cipher, Snagem, thieves: by their battle model) are gone once
-- that quest is done. Runs once at content load, on every placed trainer whose own condition never ends.
-- Kept: gym, league, road and facility trainers, anyone with a rematch, honest people; and a holder of a Shadow POKeMON who has not
-- been beaten yet (his Shadow must stay in reach).

local M = {}
M.OFF = false
M.MODELS = { "^pkx_agent_", "^pkx_snach_", "^pkx_boss_s", "^pkx_thief_", "^pkx_kenkyuin", "^pkx_hunter_" }
M.KEEP_NS = { "^gym", "^league", "^r%d", "^roads", "^bt", "^tw", "^wild", "^salv", "^fos1", "^ice$", "^jump1$", "^p1$" } -- p1: the prologue, never visited again
-- villains in work clothes (their look alone does not tell)
M.ALSO = {}
for ref in ([[rt1.tech1 rt1.tech2 i9.branko i9.brisco i9.fenn i9.gramm i9.ilse i9.korvo i9.oriel i9.press_crew i9.siding i9.skarn i9.voss
  i7.colt i6.rowe i6.vance e14.ivo e13.rook e5.brisa lq05.dune lq05.corvo lq05.nerise lq14.isolde lq14.nell mqh.iska mqh.skel
  cpaerie2l.ileana sq22.crash sq22.lugg sq22.kade da2.cutter2
  lq06.cole lq06.dorry lq06.prue lq07.brine lq07.tack lq08.skiff lq08.vane e8.gaul]]):gmatch("%S+") do M.ALSO[ref] = true end
M.CREW = { cpwreck = true }          -- everybody the quest placed works for the other side
M.QUEST = { lq14k = "lq14", lq15k = "lq15" }         -- a crew whose end is another quest's
M.NEVER = {}
M.stats = { npcs = 0, rows = {} }

function M.villain(ref, t)
  if M.NEVER[ref] then return false end
  if M.ALSO[ref] or M.CREW[ref:match("^[^%.]+")] then return true end
  for _, p in ipairs(M.MODELS) do if tostring(t.model):find(p) then return true end end
  return false
end
local function hasDone(q) for _, k in ipairs(type(q) == "table" and q.flags or {}) do if k == "done" then return true end end return false end

-- does a condition of its own already end (a flag that must be unset, a time of day)?
function M.ends(w)
  if type(w) ~= "table" then return false end
  if w.is == false or w.clock ~= nil or w.phase ~= nil or w.raid ~= nil then return true end
  for _, k in ipairs({ "all", "any" }) do for _, x in ipairs(type(w[k]) == "table" and w[k] or {}) do if M.ends(x) then return true end end end
  return false
end

-- pure: the condition for one placed trainer, or nil (he stays)
function M.condFor(c, e)
  if type(e) ~= "table" or type(e.trainer) ~= "string" or (e.when ~= nil and (e._leave1 or M.ends(e.when))) then return nil end
  local ns, id = e.trainer:match("^([^%.]+)%.(.+)$")
  if not ns then return nil end
  for _, p in ipairs(M.KEEP_NS) do if ns:find(p) then return nil end end
  local t = c.trainers and c.trainers[e.trainer]
  local q = M.QUEST[ns] or ns
  if not (t and hasDone(c.quests and c.quests[q])) or t.rematch or not M.villain(e.trainer, t) then return nil end
  local open = { flag = q .. ".done", is = false }
  for _, m in ipairs(t.mons or {}) do if m.shadow then return { any = { open, { flag = ns .. ".beat_" .. id, is = false } } } end end
  return open
end

function M.apply(c)
  M.stats = { npcs = 0, rows = {} }
  if M.OFF then return M.stats end
  local function each(rec)
    for _, e in ipairs(type(rec) == "table" and type(rec.npcs) == "table" and rec.npcs or {}) do
      local w = M.condFor(c, e)
      if w then e.when = e.when and { all = { e.when, w } } or w; -- only a start of its own: the end is added
        e._leave1 = true; M.stats.npcs = M.stats.npcs + 1; M.stats.rows[#M.stats.rows + 1] = e.trainer end
    end
  end
  for _, r in pairs(c.rooms or {}) do each(r) end
  for _, o in pairs(c.overlays or {}) do if type(o) == "table" then each(o); for _, x in ipairs(o) do each(x) end end end
  return M.stats
end

return M
