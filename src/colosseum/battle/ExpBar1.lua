-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE EXP BAR FILLS (expbar1; user: "the xp bar just teleports up rather than going up with animation and the sound from the game").
-- FROM CODE (start.dol USA, 0x80011BC4, called by the battle script's EXP step at 0x80223904 / 0x80223988): length = |new - old| x 100 /
-- the level's span, in frames, at least 15; the time starts at 0, the box's EXP is set and sound 0x4D0 plays; 0x80011B4C waits until the
-- length is over. A gain over a level's top runs as one bar up to the top, the level-up, then the next bar.
-- XD has its own chain (src/xd/Xd50Hud). No game data here.

local M = {}
M.ON = true
M.SOUND, M.MIN, M.FULL = 0x4D0, 15, 100 -- frames (60 a second)
M.stats = { bars = 0, sounds = 0 }

local function expFor(g, n) return require("src.colosseum.SummaryImport").expFor(g or 0, n) end

-- (pure) one bar's length in seconds
function M.seconds(from, to, span)
  return math.max(M.MIN, math.floor(math.abs(to - from) * M.FULL / math.max(1, span))) / 60
end

-- (pure) the bars between two EXP values, each before the level-up it ends in; ups = Battle19.applyExp's "lvl19" events in order
function M.weave(m, lv, exp0, exp1, ups)
  local out, k = {}, 1
  while ups[k] do
    local top = expFor(m.growth, lv + 1)
    out[#out + 1] = { t = "exp1bar", mon = m, lv = lv, from = exp0, to = top }
    out[#out + 1] = ups[k]
    lv, exp0, k = lv + 1, top, k + 1
  end
  if lv < 100 and exp1 > exp0 then out[#out + 1] = { t = "exp1bar", mon = m, lv = lv, from = exp0, to = exp1 } end
  for i = 1, #out do if out[i].t == "exp1bar" then out[#out + 1] = { t = "exp1end", mon = m }; break end end
  return out
end

-- does its box show an EXP bar at all? (on the field, no Shadow POKeMON)
function M.shows(self, m)
  if not M.ON or self.xd17 or m.shadowId then return false end
  for _, a in ipairs(self.b and self.b.sides and self.b.sides[1].active or {}) do
    if a == m then local x = self.actors and self.actors[m]; return x ~= nil and x ~= false and not x.hidden end
  end
  return false
end

-- a bar starts (the event comes up)
function M.start(self, e)
  local m = e.mon
  m.exp1 = { lv = e.lv, exp = e.from, max = m.exp1 and m.exp1.max }
  e.secs = M.seconds(e.from, e.to, expFor(m.growth, e.lv + 1) - expFor(m.growth, e.lv))
  self.msg = nil
  M.stats.bars = M.stats.bars + 1
  if pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND, self.f and self.f.cache) end) then M.stats.sounds = M.stats.sounds + 1 end
end

-- its frame -> is it full?
function M.step(self, e)
  local v = e.mon.exp1
  if not v or not e.secs then return true end
  local k = math.min(1, (self.t - e.t0) / e.secs)
  v.exp = e.from + (e.to - e.from) * k
  return k >= 1
end

-- the member as its box shows it while the bars run
function M.view(m)
  local v = m and m.exp1
  if not v then return m end
  return setmetatable({ level = v.lv, exp = v.exp }, { __index = m })
end

return M
