-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 1: E2 RECOVERY SQUAD - "every missed Shadow returns here" (COLOSSEUM_PLUS.md 3.5 E2, 3.7).
--
-- The 3.7 rule (PlusShadow, legends r7): a + Shadow KNOCKED OUT instead of snagged returns ONCE with a later holder
-- (`reissue = { slots, chapter }`), about 5 levels higher; knocked out AGAIN it is "gone" ("shadow.gone_<key>") and
-- "anything still missing at the credits joins E2". This module is that last part:
--   * an E2 cell holder's `reissue` carries `recover = true`: besides the rows PlusShadow.owed() gives it (knocked out
--     once, not yet re-issued), it fields the GONE ones too - re-issued, knocked out again, never snagged - in the
--     roster's order, `levels` above the roster level (the recovery cells' own pace, default 5);
--   * every cell holder fields up to `slots` of them, so they come back cell by cell until each one is snagged; a
--     recovery-cell battle that is won spends nothing extra: a gone row that is knocked out a THIRD time stays gone
--     and is fielded again by the next cell (E2 is the catch-all; BRASK's last cell takes whatever is left);
--   * E2 is the catch-all, so its OWN cells' Shadows count too: one knocked out in cell 1 comes back with a later cell
--     boss (3.7's "never in the chapter it was lost in" is for the interludes' single re-issue);
--   * legendary rows keep their own quests' re-snag scripts (never fielded here), as in PlusShadow.owed.
-- Hooked from PlusShadow.reissueExpand (one "-- postgame1" line). Pure on the + store's flags: nothing of the disc is
-- read or written. The disc's own 48 Shadows (and its three beasts) keep the disc's rules - see 3.5 "as built".

local M = {}
M.stats = { extended = 0, added = 0 }

local function rank(ch)
  local ok, S = pcall(require, "src.colosseum.plus.PlusShadow")
  return ok and S.chapterRank and S.chapterRank(ch) or nil
end

-- the GONE rows a recovery holder of chapter `ch` may field (roster entries, the roster's order): re-issued, knocked
-- out again, never snagged, from a chapter before `ch` - or knocked out in an earlier cell of `ch` itself
function M.gone(store, ch, roster)
  local out = {}
  local limit = rank(ch)
  if not (store and store.flag and roster and limit) then return out end
  for _, e in ipairs(roster.list or {}) do
    local rk = rank(e.chapter)
    if not e.legend and rk and not store:flag("shadow.snag_" .. e.id) then
      if rk < limit and store:flag("shadow.gone_" .. e.id) then out[#out + 1] = e
      -- E2 is the catch-all: a Shadow of E2's OWN cells knocked out in an earlier cell comes back with a later boss too
      elseif rk == limit and (store:flag("shadow.ko_" .. e.id) or store:flag("shadow.gone_" .. e.id)) then out[#out + 1] = e end
    end
  end
  return out
end

-- every + Shadow still OUT THERE for E2 (owed or gone, before E2): SABLE's count, the journal line, the tests
function M.missing(store, roster)
  local ok, S = pcall(require, "src.colosseum.plus.PlusShadow")
  if not ok then return {} end
  roster = roster or S.roster()
  local out, seen = {}, {}
  for _, e in ipairs(S.owed(store, "E2", roster)) do out[#out + 1] = e; seen[e.id] = true end
  for _, e in ipairs(M.gone(store, "E2", roster)) do if not seen[e.id] then out[#out + 1] = e; seen[e.id] = true end end
  return out
end

-- PlusShadow.reissueExpand's owed list -> the list a recovery holder fields (owed first, then gone; no duplicates)
function M.extend(owed, store, r, roster)
  if type(r) ~= "table" or not r.recover then return owed end
  M.stats.extended = M.stats.extended + 1
  local out, seen = {}, {}
  for _, e in ipairs(owed or {}) do out[#out + 1] = e; seen[e.id] = true end
  for _, e in ipairs(M.gone(store, r.chapter, roster)) do
    if not seen[e.id] then out[#out + 1] = e; seen[e.id] = true; M.stats.added = M.stats.added + 1 end
  end
  return out
end

return M
