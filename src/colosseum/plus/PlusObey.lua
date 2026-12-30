-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: BADGE OBEDIENCE (user decision D-G4, COLOSSEUM_PLUS.md 16.12): as in the other
-- games, a POKeMON above the level cap of the circuit badges held may disobey in battle.
--
-- Who: as the other games, OUTSIDERS - POKeMON whose original trainer is not Wes (traded in by a link
-- trade, the GTS or a Gen 3 cartridge: the member carries `ot` / `otId` from the wire, or `traded`).
-- Wes's own, snagged and + caught POKeMON always obey (a snagged POKeMON's Hyper Mode keeps the disc's
-- own disobedience, battle/Hyper45). `obey = "all"` in hm/hms.lua makes every non-Shadow party
-- POKeMON follow the caps (a harder rule set; off by default so the base story keeps its balance).
--
-- The caps (badges held -> highest level that always obeys; original numbers fitted to the circuit's
-- level curve, 16.2): 0: 30, 1: 35, 2: 40, 3: 45, 4: 55, 5: 65, 6: 75, 7: 85, 8: any.
--
-- The roll, the Gen 3 games' rule (level L over cap C): r = rand(256); (L + C) * r / 256 < C -> obeys.
-- Else a second roll: < C -> it uses another of its moves at random (the disc's own line 30476
-- "selfishly used ... without orders!"); else with n = L - C: rand(256) < n -> it dozes off (sleep, 2-5
-- turns); else rand - n < n -> it hurts itself (power 40, the ??? type 9, as confusion); else it loafs (one of
-- four original lines). Only + runs: the wrapper does nothing unless a COLOSSEUM+ session is live.

local M = {}
M.CAPS = { [0] = 30, 35, 40, 45, 55, 65, 75, 85, 255 }
M.TEXT_BASE = 0x7FF100 -- in-memory + battle lines (ctx.fight), never a disc id
M.LINES = {
  nap = "\1\15 dozes off\1\0instead of listening!",
  hurt = "\1\15 won't listen and\1\0stumbles into itself!",
  loaf = { "\1\15 ignores the order!", "\1\15 looks the other way!", "\1\15 won't listen!", "\1\15 lazes about!" },
}
M.SELFISH = 30476 -- the disc's "selfishly used <move> without orders!" (by reference)
M.stats = { checks = 0, obeyed = 0, other = 0, nap = 0, hurt = 0, loaf = 0 }

function M.cap(badges) return M.CAPS[math.max(0, math.min(8, badges or 0))] end

-- pure: is the member an outsider? me = { ot = name, tid = id }
function M.outsider(member, me, who)
  if not member then return false end
  if who == "all" then return true end
  if member.traded then return true end
  if member.otId and me and me.tid and member.otId ~= me.tid then return true end
  if type(member.ot) == "string" and member.ot ~= "" and me and type(me.ot) == "string" and member.ot:upper() ~= me.ot:upper() and member.ot:upper() ~= "WES" then return true end
  return false
end

-- pure: the Gen 3 rule; rand(n) -> 0..n-1. "obey" | "other" | "nap" | "hurt" | "loaf"
function M.decide(level, cap, rand, canSleep)
  if level <= cap then return "obey" end
  local r = rand(256)
  if math.floor((level + cap) * r / 256) < cap then return "obey" end
  r = rand(256)
  if math.floor((level + cap) * r / 256) < cap then return "other" end
  local n = level - cap
  local c = rand(256)
  if c < n and canSleep ~= false then return "nap" end
  c = c - n
  if c < n then return "hurt" end
  return "loaf"
end

-- the + lines into a battle's text table (in memory, this battle only)
function M.lines(ctx)
  if not (ctx and ctx.fight) or ctx.fight[M.TEXT_BASE] then return end
  ctx.fight[M.TEXT_BASE] = M.LINES.nap
  ctx.fight[M.TEXT_BASE + 1] = M.LINES.hurt
  for i, s in ipairs(M.LINES.loaf) do ctx.fight[M.TEXT_BASE + 1 + i] = s end
end

-- the live + session's numbers: badges, who, me
function M.context()
  local okB, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  local s = okB and Boot.active
  if not (s and s.store) then return nil end
  local Core = require("src.colosseum.plus.hm.HmCore")
  local who
  pcall(function() who = s.watcher.content.hmsObey end) -- hm/hms.lua `obey = "traded" | "all"`
  local me = { ot = require("src.colosseum.PlayerName").get() } -- myname1
  -- Wes's own id: the port's own POKeMON carry it (54041 in a played save; the P*DA card's id is a separate
  -- random number), so the most common otId of the party stands for Wes's
  do
    pcall(function()
      local f = s.field and s.field:field()
      local party = f and f.scripts and f.scripts.shop and f.scripts.shop.st.party or {}
      local count, best = {}, nil
      for _, m in ipairs(party) do if m.otId then count[m.otId] = (count[m.otId] or 0) + 1; if not best or count[m.otId] > count[best] then best = m.otId end end end
      me.tid = best
    end)
  end
  return { badges = Core.badgeCount(s.store), who = who, me = me }
end

function M.install()
  if M.installed then return true end
  local okR, R = pcall(require, "src.colosseum.battle.BattleRules")
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okR and okA and R.act and BA.new) then return false end
  M.installed = true
  local oNew = BA.new
  BA.new = function(...)
    local self = oNew(...)
    local ctx = M.context()
    if ctx and type(self) == "table" and self.ctx then pcall(M.lines, self.ctx); if self.b then self.b.plusObey = ctx end end
    return self
  end
  local oAct = R.act
  R.act = function(b, a, ev, say)
    local o = b and b.plusObey
    local m = a and a.mon
    if not (o and m and m.side == 1 and not m.heartPts and R.alive(m) and a.move and a.move > 0) then return oAct(b, a, ev, say) end
    local mem = m.src and m.src.member
    if not M.outsider(mem, o.me, o.who) then return oAct(b, a, ev, say) end
    if m.status == "slp" or m.status == "frz" then return oAct(b, a, ev, say) end -- sleeping / frozen: the usual turn
    M.stats.checks = M.stats.checks + 1
    local k = M.decide(m.level or 1, M.cap(o.badges), b.rand, not m.status)
    M.stats[k == "obey" and "obeyed" or k] = (M.stats[k == "obey" and "obeyed" or k] or 0) + 1
    if k == "obey" then return oAct(b, a, ev, say) end
    if k == "other" then
      local can = {}
      for i, s in ipairs(m.moves or {}) do if i ~= a.move and s.pp and s.pp > 0 and not s.hidden then can[#can + 1] = i end end
      if #can == 0 then k = "loaf" else
        local i = can[b.rand(#can) + 1]
        say(M.SELFISH, { [0x0F] = m, [0x28] = { move = m.moves[i].id } })
        return oAct(b, { mon = m, move = i, target = a.target, mv = b.data.moves[m.moves[i].id] }, ev, say)
      end
    end
    if k == "nap" then
      m.status, m.sleep = "slp", 2 + b.rand(4)
      ev[#ev + 1] = { t = "status", mon = m }
      say(M.TEXT_BASE, { [0x0F] = m })
      return
    end
    if k == "hurt" then
      say(M.TEXT_BASE + 1, { [0x0F] = m })
      local okD, d = pcall(R.damage, b, m, m, { power = 40, type = 9, acc = 0 }, { roll = 100 })
      if okD and type(d) == "number" then
        ev[#ev + 1] = { t = "motion", mon = m, motion = "damage" }
        R.hurt(b, m, d, ev)
      end
      return
    end
    say(M.TEXT_BASE + 2 + b.rand(#M.LINES.loaf), { [0x0F] = m })
  end
  return true
end

return M
