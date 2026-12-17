-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE'S RULES CHECK (front round 6), start.dol's 0x80076054 (the team
-- page's check, returns the first failing check's message) over
-- 0x80076398 (per POKeMON), 0x800774D4-style member rules and 0x80076F2C
-- (the team); 0x800776E4 is the same checks as a yes / no. FORMATS "Front
-- end round 6". The rule rows / item list / messages come from the disc
-- (BattleMode6Import); only the ORDER and the comparisons are here.
--
-- A slot whose species is 0 is skipped everywhere (the +0x6E check).
--   per POKeMON, k = 0..5 (messages monMsgs[k]), every member, in k order:
--     0 legal data: stats no higher than recomputed, EV sum <= 510, each EV <= 255
--       (the port's members are made by its own code: only the EV part is checked);
--       Mew / Deoxys need the obedience ("event") flag - not modelled, passes;
--     1 not a Shadow POKeMON (field 0xC2);  2 not an EGG;
--     3 the held item: none, or not item 0xAF and a real item;
--     4 every move a row of the move table;  5 a valid POKeMON (not a BAD EGG);
--   then, when a rule row is given, per member (memberMsgs[c]):
--     0 level >= lowest;  1 level <= highest;  2 the item rule (mode 1: no
--       item; mode 2: not a banned ITEMS row);
--   then the team (teamMsgs[k]): 0 the level sum <= the cap (EGGS / bad slots
--     not counted); 1 no two of one species unless allowed; 2 no two of one
--     held item unless allowed (no item = never a clash); 3 at least the
--     fewest members.

local R = {}

R.EV_SUM, R.EV_MAX = 510, 255
R.BAD_ITEM = 0xAF

local function present(m) return type(m) == "table" and (m.species or 0) ~= 0 end
function R.isShadow(m)
  if not m then return false end
  local s = m.shadow or m.shadowId
  if not s or s == 0 or s == false then return false end
  return not m.purified
end
local function item(m) local i = m.item; return (type(i) == "number" and i > 0) and i or 0 end

-- per-POKeMON check k (true = passes)
function R.monCheck(m, k, o)
  if not present(m) then return true end
  o = o or {}
  if k == 0 then
    local sum = 0
    for _, v in pairs(m.evs or {}) do
      if type(v) == "number" then
        if v > R.EV_MAX then return false end
        sum = sum + v
      end
    end
    return sum <= R.EV_SUM
  elseif k == 1 then return not R.isShadow(m)
  elseif k == 2 then return not m.egg
  elseif k == 3 then
    local i = item(m)
    if i == 0 then return true end
    if i == R.BAD_ITEM then return false end
    return not (o.itemValid and not o.itemValid(i))
  elseif k == 4 then
    for _, mv in pairs(m.moves or {}) do
      local id = type(mv) == "table" and (mv.id or mv.move) or mv
      if type(id) == "number" and id ~= 0 and o.moveCount and id >= o.moveCount then return false end
    end
    return true
  elseif k == 5 then return not m.badEgg
  end
  return true
end

-- per-member rule c under rule row r (true = passes)
function R.memberCheck(m, c, r, items)
  if not present(m) or m.egg then return true end
  local lv = m.level or 1
  if c == 0 then return lv >= (r.minLv or 1)
  elseif c == 1 then return lv <= (r.maxLv or 100)
  elseif c == 2 then
    local i = item(m)
    if i == 0 then return true end
    if (r.itemMode or 0) == 1 then return false end
    if (r.itemMode or 0) == 2 then
      for j, id in pairs(items or {}) do if id == i then return not (r.ban and r.ban[j]) end end
    end
    return true
  end
  return true
end

-- the member breaks a member rule (the team page draws its level red: 0x8006CCC0 kind 3)
function R.memberBreaks(m, r, items)
  if not r then return false end
  return not (R.memberCheck(m, 0, r, items) and R.memberCheck(m, 1, r, items))
end

-- team rule k under rule row r (true = passes)
function R.teamCheck(team, k, r)
  local sum, count, sp, it = 0, 0, {}, {}
  local spOk, itOk = true, true
  for i = 1, 6 do
    local m = team[i]
    if present(m) then
      count = count + 1
      if not m.egg then
        sum = sum + (m.level or 1)
        local s = m.species
        if sp[s] then spOk = false end
        sp[s] = true
        local ii = item(m)
        if ii ~= 0 then if it[ii] then itOk = false end; it[ii] = true end
      end
    end
  end
  if k == 0 then return sum <= (r.sumMax or 600)
  elseif k == 1 then return r.speciesOk or spOk
  elseif k == 2 then return r.itemOk or itOk
  elseif k == 3 then return count >= (r.minCount or 1)
  end
  return true
end

-- 0x80076054: nil when the team may enter, else the message id of the first failing check (and a tag)
function R.check(team, r, doc, o)
  team = team or {}
  doc = doc or {}
  for k = 0, 5 do
    for i = 1, 6 do
      if not R.monCheck(team[i], k, o) then return (doc.monMsgs or {})[k], "mon" .. k, i end
    end
  end
  if not r then return nil end
  for c = 0, 2 do
    for i = 1, 6 do
      if not R.memberCheck(team[i], c, r, doc.items) then return (doc.memberMsgs or {})[c], "member" .. c, i end
    end
  end
  for k = 0, 3 do
    if not R.teamCheck(team, k, r) then return (doc.teamMsgs or {})[k], "team" .. k end
  end
  return nil
end

return R
