-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NUZLOCKE FOR COLOSSEUM: THE RULES (pure: no love, no field). ColoRun.lua
-- feeds them what the Colosseum seams report; tests drive them with tables.
--
-- The run record lives in the Colosseum save (colosseum_field_state.lua,
-- `runModes`, the same shape as save.runModes of the Gen 1-5 engine:
-- src/runmodes/RunModes.lua) - absent = every mode off (every older save).
--
--   rm = { v = 1, nuzlocke = true, seed = n,
--          opts = { giftsCount = bool, nicknames = bool, levelCap = bool, noItems = bool },
--          areas = { [areaKey] = { state = "used", species =, name =, by = "snag"|"gift" } },
--          graveyard = { { mon =, area =, cause =, at = } },   -- the fallen (never deleted)
--          released = { { mon =, area =, why = } },             -- set aside (never deleted)
--          snags = n, refused = n, runOver = bool, rulesOff = bool }
--
-- THE COLOSSEUM RULES (user decision 2026-12-15):
--   * ONE POKeMON PER AREA, the player's choice. Colosseum has no wild
--     POKeMON: what can be caught is a Shadow POKeMON snagged from a trainer.
--     In each area any ONE of them may be kept - the first SNAG that succeeds
--     there uses the area. Failing a snag (the POKeMON fainted, the battle
--     ended) does NOT use it. Once used, every further snag in that area is
--     REFUSED: the ball is not thrown (not used up) and the battle says why.
--   * GIFTS COUNT TOWARD THE AREA (option): ON = a gift POKeMON uses its
--     area like a snag; a gift received in an area that is already used is
--     SET ASIDE (released list: kept in the save, never usable, never
--     deleted). OFF = gifts are free. The new game's two POKeMON (the
--     starters) are always free.
--   * FAINTED = DEAD: a party POKeMON at 0 HP when a battle ends is flagged
--     dead and moved to the run's GRAVEYARD on the next field frame (never
--     deleted). A dead POKeMON can't be sent out, traded or linked; a dead
--     Shadow POKeMON can never be purified (it is not in the party or PC).
--   * RUN OVER when no usable POKeMON is left: KEEP PLAYING (every fallen
--     POKeMON back, healed, rules off for this save) or END RUN (save, title).
--   * LEVEL CAP (option): EXP never lifts a POKeMON above the highest level
--     on the foe's side of the battle being fought.
--   * NO ITEMS IN BATTLE (option): the battle bag's items are refused (snag
--     balls still work).
--   * SET MODE: the game never offers a switch after a KO - always set.
--
-- AREAS: a room's archive name starts with its place group ("M2_out",
-- "M2_cave_1F_1", "M2_earth_colo" -> "M2"); every room of a group is one area.

local R = {}

R.DEAD = "nuzDead"
R.OPTS = { "giftsCount", "nicknames", "levelCap", "noItems" }
R.DEFAULT_OPTS = { giftsCount = true, nicknames = true, levelCap = false, noItems = false }

-- the area of a room archive (nil archive -> "?")
function R.areaOf(archive)
  if type(archive) ~= "string" or archive == "" then return "?" end
  local g = archive:match("^([%a]+%d+)_") or archive:match("^([%a]+%d+)$")
  return g or archive
end

function R.ensure(rm)
  rm.areas = rm.areas or {}
  rm.graveyard = rm.graveyard or {}
  rm.released = rm.released or {}
  rm.snags = rm.snags or 0
  rm.refused = rm.refused or 0
  rm.opts = rm.opts or {}
  for k, v in pairs(R.DEFAULT_OPTS) do if rm.opts[k] == nil then rm.opts[k] = v end end
  return rm
end

-- the rules are live for this record
function R.live(rm) return type(rm) == "table" and rm.nuzlocke == true and not rm.rulesOff end

function R.opt(rm, k)
  if not R.live(rm) then return false end
  local o = rm.opts or {}
  if o[k] == nil then return R.DEFAULT_OPTS[k] == true end
  return o[k] == true
end

-- the new game's record from the setup's choice
function R.new(choice, seed)
  choice = choice or {}
  local rm = { v = 1, nuzlocke = choice.nuzlocke == true, seed = seed or choice.seed or 1, opts = {} }
  for _, k in ipairs(R.OPTS) do
    if choice[k] ~= nil then rm.opts[k] = choice[k] == true else rm.opts[k] = R.DEFAULT_OPTS[k] end
  end
  if rm.nuzlocke then R.ensure(rm) end
  return rm
end

local function isEgg(m) return type(m) == "table" and (m.isEgg or m.egg == true) end

-- the area's state: "open" | "used"
function R.areaState(rm, area)
  local rec = rm.areas and rm.areas[tostring(area)]
  return rec and rec.state or "open"
end

-- may a snag be thrown in `area`? -> true | false, reason text
function R.maySnag(rm, area)
  if not R.live(rm) then return true end
  R.ensure(rm)
  local rec = rm.areas[tostring(area)]
  if rec and rec.state == "used" then
    rm.refused = rm.refused + 1
    return false, ("NUZLOCKE: AREA %s already gave you %s.\nThe snag is refused."):format(tostring(area), tostring(rec.name or "a POKeMON"))
  end
  return true
end

-- a snag succeeded: the area is used by this POKeMON
function R.snagged(rm, area, mon)
  if not R.live(rm) then return nil end
  R.ensure(rm)
  area = tostring(area)
  rm.snags = rm.snags + 1
  local rec = rm.areas[area]
  if not rec or rec.state ~= "used" then
    rec = { state = "used", species = mon and mon.species, name = mon and mon.name, by = "snag" }
    rm.areas[area] = rec
  end
  if type(mon) == "table" then mon.nuzArea = area end
  return rec
end

-- a gift arrived in `area`: "free" | "kept" (uses the area) | "released" (area already used)
function R.gift(rm, area, mon, starter)
  if not R.live(rm) then return "free" end
  R.ensure(rm)
  if starter or not R.opt(rm, "giftsCount") then return "free" end
  area = tostring(area)
  local rec = rm.areas[area]
  if rec and rec.state == "used" then
    rm.released[#rm.released + 1] = { mon = mon, area = area, why = "area used" }
    if type(mon) == "table" then mon.nuzReleased = true end
    return "released"
  end
  rm.areas[area] = { state = "used", species = mon and mon.species, name = mon and mon.name, by = "gift" }
  if type(mon) == "table" then mon.nuzArea = area end
  return "kept"
end

-- flag party POKeMON at 0 HP dead (after a battle's write-back)
function R.markFainted(rm, party)
  local n = 0
  if not R.live(rm) then return n end
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and not isEgg(m) and m.species and not m[R.DEAD] and (tonumber(m.hp) or 1) <= 0 then
      m[R.DEAD] = true
      n = n + 1
    end
  end
  return n
end

-- move dead party POKeMON to the graveyard; { buried = {...}, partyGone = bool }
function R.sweep(rm, party, now)
  local res = { buried = {}, partyGone = false }
  if not R.live(rm) or type(party) ~= "table" then return res end
  R.ensure(rm)
  local keep = {}
  for _, m in ipairs(party) do
    if type(m) == "table" and m[R.DEAD] then
      local e = { mon = m, area = m.nuzArea, cause = m.nuzCause or "fainted", at = now }
      rm.graveyard[#rm.graveyard + 1] = e
      res.buried[#res.buried + 1] = e
    else keep[#keep + 1] = m end
  end
  if #res.buried > 0 then
    for i = #party, 1, -1 do party[i] = nil end
    for i, m in ipairs(keep) do party[i] = m end
  end
  local living = 0
  for _, m in ipairs(party) do if type(m) == "table" and m.species and not isEgg(m) then living = living + 1 end end
  res.partyGone = living == 0 and #res.buried > 0
  return res
end

-- the run is over: nothing usable left in the party (the PC's POKeMON are reachable only at a PC:
-- with a PC POKeMON alive the run is NOT over, the player may fetch it)
function R.runOver(rm, party, pcAlive)
  if not R.live(rm) then return false end
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and m.species and not isEgg(m) and not m[R.DEAD] and (tonumber(m.hp) or 1) > 0 then return false end
  end
  if pcAlive and pcAlive > 0 then return false end
  return #(rm.graveyard or {}) > 0
end

-- KEEP PLAYING: every fallen POKeMON back (healed) into the party, overflow to `deposit`; rules off
function R.revive(rm, party, heal, deposit)
  R.ensure(rm)
  local back = 0
  for _, e in ipairs(rm.graveyard) do
    local m = e.mon
    if type(m) == "table" then
      m[R.DEAD] = nil
      m.nuzCause = nil
      if heal then pcall(heal, m) end
      if #party < 6 then party[#party + 1] = m elseif deposit then deposit(m) end
      back = back + 1
    end
  end
  rm.revived = (rm.revived or 0) + back
  rm.graveyard = {}
  rm.rulesOff = true
  rm.runOver = true
  return back
end

-- LEVEL CAP: the EXP a POKeMON may gain without passing `cap` (expAt(level) = EXP at a level)
function R.capExp(rm, level, exp, amount, cap, expAt)
  if not R.opt(rm, "levelCap") or not cap or cap <= 0 then return amount end
  if level >= cap then return 0 end
  local top = expAt(cap) -- reaching the cap is allowed, passing it is not
  return math.max(0, math.min(amount, top - exp))
end

function R.summary(rm)
  R.ensure(rm)
  local used, gifts = 0, 0
  for _, rec in pairs(rm.areas) do
    if rec.state == "used" then used = used + 1; if rec.by == "gift" then gifts = gifts + 1 end end
  end
  return { used = used, gifts = gifts, dead = #rm.graveyard, released = #rm.released, snags = rm.snags, refused = rm.refused }
end

-- the record's lines (P*DA page / RUN OVER)
function R.lines(rm, label)
  R.ensure(rm)
  label = label or function(a) return "AREA " .. tostring(a) end
  local s = R.summary(rm)
  local out = { ("Areas used %d  (gifts %d)   Fallen %d   Set aside %d"):format(s.used, s.gifts, s.dead, s.released) }
  if rm.rulesOff then out[#out + 1] = "Run over - playing on with the rules off." end
  local list = {}
  for a, rec in pairs(rm.areas) do list[#list + 1] = { a = a, rec = rec } end
  table.sort(list, function(x, y) return tostring(x.a) < tostring(y.a) end)
  if #list > 0 then out[#out + 1] = "-- AREAS --" end
  for _, it in ipairs(list) do
    out[#out + 1] = ("%s: USED by %s (%s)"):format(label(it.a), tostring(it.rec.name or it.rec.species or "?"), it.rec.by or "snag")
  end
  if #rm.graveyard > 0 then out[#out + 1] = "-- THE FALLEN --" end
  for _, e in ipairs(rm.graveyard) do
    local m = e.mon or {}
    out[#out + 1] = ("%s Lv%s  %s"):format(tostring(m.name or m.species or "?"), tostring(m.level or "?"), e.area and label(e.area) or "")
  end
  if #rm.released > 0 then out[#out + 1] = "-- SET ASIDE --" end
  for _, e in ipairs(rm.released) do
    local m = e.mon or {}
    out[#out + 1] = ("%s Lv%s  %s"):format(tostring(m.name or m.species or "?"), tostring(m.level or "?"), e.area and label(e.area) or "")
  end
  return out
end

-- online: may this POKeMON leave the save / fight a link battle?
function R.isDead(mon) return type(mon) == "table" and (mon[R.DEAD] == true or mon.nuzReleased == true) end

return R
