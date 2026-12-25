-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 50 (XD-MENUS, -- xd50m): THE BATTLE HUD WHILE A POKeMON GAINS EXP / LEVELS / LEARNS, AND THE SHADOW "+".
-- Filmed in Dolphin (kit xd/menus49 frames l49c / l49d: battle 395, EEVEE Lv 22 one EXP short of 23, ALAKAZAM fainted):
--   * from "EEVEE gained 1753 EXP. Points!" on, ONLY the gaining member's HP box shows: no foe boxes (the next foe SWELLOW
--     stands on the field without its box), no party ball rows (l49c f120 .. f258, l49d, l49e .. l49g); the port drew every
--     box and both ball rows.
--   * THE LEVEL COUNTS UP: the box first shows the OLD level (Lv 22) with the EXP bar filling to the level's top; then the
--     level ticks (Lv 23, the new maximum HP 60) with the bar full and flashing white (f172 white, f184 blue again), the
--     full bar held ~30 frames, then empty (f204); "EEVEE grew to Lv. 23!" follows ~36 frames later (f240), then the stat
--     box, the move lines and the ask. A second level waits until that chain is over (Gen 3's order; Dolphin's run ended
--     on Lv 23). Battle19.applyExp sets the final level at once, so the port's box jumped straight to Lv 24.
--   Ported: bar events ("xd50bar") between the level events; the HUD reads a shown level / EXP / maximum (M.view).
--   RECONSTRUCTED: the fill speed (FILL: a whole bar a second - the filmed bar was one EXP short, so already full).
--   * THE SHADOW "+" (start.dol 0x800166E0 -> 0x800174E0): a Shadow POKeMON's box (byte +0x29 != 0, 0x8014AEB8: a Shadow id
--     that is not purified) draws message 0x4443 ("+") right-aligned in the level element and its level just left of it:
--     "Lv 43+" (Dolphin xd31d d395g1, SWELLOW). The level is the Shadow row's (0x8014B00C -> the deck row's +0x02) - the
--     battle member's level in the port. Not in the game's flag-0x0E mode (0x800484EC: byte +0x360 of that record; not read
--     here, the story's battles show the "+").

local M = {}
M.ON = true
M.FILL = 1.0                    -- RECONSTRUCTED: bars a second
M.TICK_FULL, M.TICK_GAP = 32 / 60, 36 / 60 -- Dolphin l49c: full + flash f172 .. f203, empty f204 .. f239, the line at f240
M.FLASH = 12 / 60               -- the white fades out over f172 .. f184
M.PLUS_ID = 0x4443
M.PLUS_K = 0.7 -- RECONSTRUCTED: the level's right edge = the element's - 0.7 x the "+"'s width (Dolphin d395g1 "Lv 43+": 2 px between "3" and "+", a space after "Lv"; the port's font 1 is wider than the game's battle font)
M.stats = { chains = 0, bars = 0, ticks = 0, plus = 0 }

local function expFor(g, n) return require("src.colosseum.SummaryImport").expFor(g or 0, n) end

-- (pure) the bar steps one gain makes: { to = exp, tick = level or nil } ... (the last without a tick)
function M.steps(growth, lv0, exp0, exp1)
  local out, lv = {}, lv0
  while lv < 100 and exp1 >= expFor(growth, lv + 1) do
    out[#out + 1] = { to = expFor(growth, lv + 1), tick = lv + 1 }
    lv = lv + 1
  end
  out[#out + 1] = { to = math.max(exp1, out[#out] and out[#out].to or exp0) } -- the last bar (no tick) ends the shown values
  return out
end

-- (pure) the chain's events: the steps' bars woven between the leading lvl19 events of the queue
function M.weave(queue, mon, steps)
  local lv, rest = {}, {}
  local i = 1
  while queue[i] and queue[i].t == "lvl19" and queue[i].mon == mon do lv[#lv + 1] = queue[i]; i = i + 1 end
  for j = i, #queue do rest[#rest + 1] = queue[j] end
  local out, k = {}, 1
  for _, st in ipairs(steps) do
    out[#out + 1] = { t = "xd50bar", mon = mon, to = st.to, tick = st.tick }
    if st.tick and lv[k] then out[#out + 1] = lv[k]; k = k + 1 end
  end
  for j = k, #lv do out[#out + 1] = lv[j] end
  for _, e in ipairs(rest) do out[#out + 1] = e end
  return out
end

-- the box's member as shown (level / EXP / maximum while the chain runs)
function M.view(me, m)
  local v = M.ON and m and m.xd50
  if not v then return m end
  return setmetatable({ level = v.lv, exp = v.exp, max = v.max or m.max, xd50flash = v.flash }, { __index = m })
end

-- the chain hides the other boxes and the ball rows (Dolphin l49c .. g)
function M.only(me, side, m)
  if not (M.ON and me and me.xd50chain) then return true end
  return side == 1 and (me.xd50chain == true or me.xd50chain == m)
end

-- the events that end the chain (every box back): the next turn's / side's own events (r50 run l50a: the learn's own events
-- - forget20 and the like - had ended it at "is trying to learn")
local ENDS = { command = true, switch = true, appear = true, ["end"] = true, finish = true, hp = true, motion = true, faint = true, status = true }

function M.apply(self)
  if not (M.ON and self) or self._xd50 then return false end
  self._xd50 = true
  local oNext, oDone = self.next, self.eventDone
  self.next = function(s, ...)
    local q1 = s.queue and s.queue[1]
    local pre = q1 and q1.t == "exp19" and q1.mon and { mon = q1.mon, lv = q1.mon.level, exp = q1.mon.exp or expFor(q1.mon.growth, q1.mon.level) }
    local r = oNext(s, ...)
    local e = s.cur
    if e and ENDS[e.t] then s.xd50chain = nil end
    if pre and e and e.mon == pre.mon then
      local m = pre.mon
      local steps = M.steps(m.growth, pre.lv, pre.exp, m.exp or pre.exp)
      s.queue = M.weave(s.queue, m, steps)
      m.xd50 = { lv = pre.lv, exp = pre.exp, target = steps[1] and steps[1].to or pre.exp } -- (the max: levelUp has not run yet)
      s.xd50mon = m
      s.xd50chain = (s.b and s.b.sides and #s.b.sides[1].active > 1) and m or true
      M.stats.chains = M.stats.chains + 1
    elseif e and e.t == "xd50bar" then
      s.msg = nil
      local v = e.mon and e.mon.xd50
      if v then v.target = e.to end
      M.stats.bars = M.stats.bars + 1
    end
    return r
  end
  self.eventDone = function(s, e, dt, ...)
    if e and e.t == "xd50bar" then
      local m, v = e.mon, e.mon and e.mon.xd50
      if not v then return true end
      if not e.ticked then
        local lo, hi = expFor(m.growth, v.lv), expFor(m.growth, v.lv + 1)
        v.exp = math.min(e.to, v.exp + math.max(1, (hi - lo) * M.FILL * dt))
        if v.exp < e.to then return false end
        if not e.tick then m.xd50 = nil; return true end -- the last bar: the real values from here
        e.ticked, e.tt = true, s.t
        v.lv = e.tick
        local okR, st = pcall(function() local src = m.src or {}; return require("src.colosseum.battle.BattleRules").stats(src.base or { 50, 50, 50, 50, 50, 50 }, e.tick, src.nature) end)
        if okR and st and st.hp then v.max = st.hp end
        M.stats.ticks = M.stats.ticks + 1
      end
      local age = s.t - (e.tt or s.t)
      if age < M.TICK_FULL then
        v.exp = expFor(m.growth, v.lv + 1) -- the full bar under the flash
        v.flash = math.max(0, 1 - age / M.FLASH)
        return false
      end
      v.exp, v.flash = expFor(m.growth, v.lv), nil
      return age >= M.TICK_FULL + M.TICK_GAP
    end
    local cm = s.xd50mon
    local cv = cm and cm.xd50
    if cv and cv.target and cv.exp < cv.target then -- the bar already fills under the "gained" line (Dolphin l49c f120)
      local lo, hi = expFor(cm.growth, cv.lv), expFor(cm.growth, cv.lv + 1)
      cv.exp = math.min(cv.target, cv.exp + math.max(1, (hi - lo) * M.FILL * (dt or 0)))
    end
    return oDone(s, e, dt, ...)
  end
  return true
end

-- the white flash over the full EXP bar (screen space; e = the fill element)
function M.flash(m, e, ox, oy, s)
  local a = m and m.xd50flash
  if not (a and a > 0 and e) then return end
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.rectangle("fill", ox + e.x * s, oy + e.y * s, e.w * s, e.h * s)
  love.graphics.setColor(1, 1, 1, 1)
end

-- THE FOE SHADOW POKeMON's GENDER: its story deck row (DDPK +0x04) carries +0x1E / +0x1F = 0 (the cache keeps no tail for it,
-- Xd24StoryImport.deckTail), so the port never set one and the HP box drew the species' default (male). Dolphin xd31d d395g1:
-- SWELLOW (Shadow 64) female. RECONSTRUCTED: the game's PID for it is not traced - a fixed roll per Shadow id on the
-- species' ratio (Gen 3: female when the PID's low byte < the ratio; 255 none, 254 female, 0 male) so it stays the same.
function M.shadowGender(d, sp, id)
  local s = d and d.xd and d.xd.species and d.xd.species[sp]
  local r = s and s.r
  if r == nil then return nil end
  if r == 255 then return false elseif r == 254 then return "f" elseif r == 0 then return "m" end
  local low = ((id or 0) * 177) % 256 -- (the low byte of id x 2654435761)
  return low < r and "f" or "m"
end

-- (pure) a Shadow POKeMON's box shows the "+" (0x8014AEB8: a Shadow id, not purified)
function M.plus(m) return M.ON and m ~= nil and m.shadowId ~= nil and not m.purified end
function M.plusText(f)
  local ok, s = pcall(function() return require("src.xd.Xd20Menu").sys and require("src.xd.Xd20Menu").sys(f, M.PLUS_ID) end)
  s = ok and type(s) == "string" and s or "+"
  s = s:gsub("\1.", "")
  return s ~= "" and s or "+"
end

return M
