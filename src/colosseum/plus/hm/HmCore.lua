-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: BADGES, HMs, TEACHING (COLOSSEUM_PLUS.md 16.1, 16.6, 16.7).
--
-- Pure rules over the + state and a party list (no love.*, tests drive it):
--   * badges     + flags hm.badge_<n> (+ var hm.badge_<n>_day)
--   * HMs owned  + flags hm.has_<id>
--   * field use  the HM's badge AND a party POKeMON that knows its move (kyogre2: a fainted one too, Gen 3's rule;
--                a run that forbids it passes opts.fainted = false)
--   * learning   the disc's TM / HM compatibility once the import piece
--                exists (16.6); until then the HM's fallback type list
--                (`learn.types` in hm/hms.lua; empty = anyone)
--   * teaching   a free slot, or the forget flow (an HM move is never the
--                one forgotten there)
-- The HM definitions are + data (kind "hms"): { id, move, badge, title,
-- obstacle, learn = { types = { type ids } } }.

local M = {}
M.NS = "hm"
M.BADGES = 8
-- Gen 3 type ids (the disc's type table order)
M.TYPES = { NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14, ICE = 15, DRAGON = 16, DARK = 17 }

function M.badgeKey(n) return ("hm.badge_%d"):format(n) end
function M.hmKey(id) return "hm.has_" .. tostring(id) end

function M.hasBadge(store, n) return store:flag(M.badgeKey(n)) end
function M.badgeCount(store)
  local k = 0
  for n = 1, M.BADGES do if store:flag(M.badgeKey(n)) then k = k + 1 end end
  return k
end
function M.giveBadge(store, n, day)
  local had = store:flag(M.badgeKey(n))
  store:setFlag(M.badgeKey(n), true)
  if not had then store:setVar(M.badgeKey(n) .. "_day", day or (os.date and os.date("%Y-%m-%d")) or "?") end
  return not had
end
function M.hasHm(store, id) return store:flag(M.hmKey(id)) end
function M.giveHm(store, id)
  local had = store:flag(M.hmKey(id))
  store:setFlag(M.hmKey(id), true)
  return not had
end

-- the HM list (badge order) and one HM
function M.list(content) return content and content.hms or {} end
function M.def(content, id)
  for _, h in ipairs(M.list(content)) do if h.id == id then return h end end
  return nil
end
function M.forObstacle(content, kind)
  for _, h in ipairs(M.list(content)) do if h.obstacle == kind then return h end end
  return nil
end
-- round 9: a + move ("plus:<id>") as the number a POKeMON's move list holds (plus/PlusMoves: 0x200 + n)
function M.moveId(move)
  if type(move) == "string" then
    local ok, PM = pcall(require, "src.colosseum.plus.PlusMoves")
    return ok and PM.idOf(move) or move
  end
  return move
end

function M.isHmMove(content, move)
  move = M.moveId(move)
  for _, h in ipairs(M.list(content)) do if M.moveId(h.move) == move then return h end end
  return nil
end

-- does member know `move`?
function M.knows(member, move)
  move = M.moveId(move)
  for _, mv in ipairs(member and member.moves or {}) do if mv == move or (type(mv) == "table" and mv.id == move) then return true end end
  return false
end

-- can member learn HM def? types = the member's { t1, t2 } (nil = unknown: allowed)
function M.canLearn(def, member, types, compat)
  if not (def and member) then return false end
  -- round 8 (D-G2): the other imported games' TM / HM compatibility (hm/HmCompat), when one covers the
  -- species; `compat.learn(member, def, types)` -> true / false / nil (nil: the type rule below)
  if type(compat) == "table" and type(compat.learn) == "function" then
    local v = compat.learn(member, def, types)
    if v ~= nil then return v end
  -- the disc's own compatibility (16.6), when the import piece provided it
  elseif compat and compat[member.species] ~= nil and def.compatBit then
    return math.floor(compat[member.species] / 2 ^ def.compatBit) % 2 == 1
  end
  local want = def.learn and def.learn.types
  if not want or #want == 0 or not types then return true end
  for _, t in ipairs(want) do if types[1] == t or types[2] == t then return true end end
  return false
end

-- field use: { ok, member, index, why = "no_hm" | "no_badge" | "no_mon" }
function M.canUse(store, content, party, id, opts)
  local def = M.def(content, id)
  if not def then return { ok = false, why = "no_def" } end
  if not M.hasBadge(store, def.badge) then return { ok = false, why = "no_badge", def = def } end
  local fainted, fi
  for i, m in ipairs(party or {}) do
    if M.knows(m, def.move) and (m.hp or 1) > 0 and not m.egg then
      return { ok = true, member = m, index = i, def = def }
    end
    if M.knows(m, def.move) and not m.egg and not fainted then fainted, fi = m, i end
  end
  -- kyogre2 (user 2026-12-19: "hms should work even if a pokemon is fainted" - Gen 3's rule): a fainted POKeMON that
  -- knows the move uses it in the field (an awake one first); only a run that forbids it (opts.fainted == false) refuses
  if fainted and not (opts and opts.fainted == false) then return { ok = true, member = fainted, index = fi, def = def, fainted = true } end
  -- round 8: someone knows it but has fainted (the line said "none knows it", user feedback)
  if fainted then return { ok = false, why = "fainted", def = def, member = fainted } end
  return { ok = false, why = "no_mon", def = def }
end

-- teaching: "known" | "learned" (into a free slot) | "full" (the forget flow must run)
function M.teach(member, move)
  move = M.moveId(move)
  member.moves = member.moves or {}
  if M.knows(member, move) then return "known" end
  if #member.moves < 4 then
    member.moves[#member.moves + 1] = move
    if member.pp then member.pp[#member.moves] = nil end
    return "learned"
  end
  return "full"
end

-- replace slot k with move (the forget flow's pick); an HM move cannot be forgotten here
function M.replace(content, member, k, move)
  local old = member.moves and member.moves[k]
  if not old then return false, "no_slot" end
  if M.isHmMove(content, old) then return false, "hm_locked", old end
  member.moves[k] = M.moveId(move)
  if member.pp then member.pp[k] = nil end
  return true, nil, old
end

-- the Move Deleter: any move, HM moves included (16.6); keeps at least one move
function M.delete(member, k)
  if not (member.moves and member.moves[k]) or #member.moves <= 1 then return false end
  table.remove(member.moves, k)
  if member.pp then table.remove(member.pp, k) end
  return true
end

-- a status table for the journal's BADGES tab
function M.status(store, content, party)
  local out = { badges = {}, hms = {} }
  for n = 1, M.BADGES do out.badges[n] = { n = n, got = M.hasBadge(store, n), day = store:var(M.badgeKey(n) .. "_day") } end
  for _, h in ipairs(M.list(content)) do
    local u = M.canUse(store, content, party, h.id)
    local who
    for _, m in ipairs(party or {}) do if M.knows(m, h.move) then who = m.name; break end end
    out.hms[#out.hms + 1] = { id = h.id, def = h, owned = M.hasHm(store, h.id), badge = M.hasBadge(store, h.badge), usable = u.ok, who = who }
  end
  return out
end

return M
