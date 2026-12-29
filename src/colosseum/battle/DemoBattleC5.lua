-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- pt_c5 (PLAYTEST-C5, 2026-12-28): BATTLES WITH NO PLAYER SIDE (watched battles).
--
-- A battle row's side 0 control word (+0x1C, BattleImport ctl[1]) is 1 on every
-- battle Wes fights and 0 on three rows; two of them name a side-0 trainer:
-- 525 = EAGUN (trainer 780) vs CIPHER PEON SKRUB (779) at the RELIC STONE
-- (M3_shrine_1F fn 4: native 152(525, 1, 0), then native 103 == 3 (lost) sets 1063),
-- and 7 (trainers 5 v 6). The port always put Wes's party on side 1: at the Relic
-- Stone Wes's Lv100 team fought Skrub, "WES defeated CIPHER PEON SKRUB!" + prize
-- money, and 1063 (the scene's resume flag) was never set.
--
-- With M.ON: such a battle puts the side-0 trainer's own POKeMON (the tables' rows)
-- on side 1, both sides pick their moves by the AI (no command windows), no prize,
-- no EXP, no win flag / whiteout, no WES lines at the end; the script gets the real
-- result (won = 2 / lost = 3 for native 103; 152 resumes 0 / 1). Wes's party is
-- untouched. M.ON = false = the old behaviour.

local M = {}
M.ON = true
M.stats = { battles = 0, turns = 0, last = nil, err = nil }

-- pure: is this b18 battle row a watched battle? (side 0 not the player's, a side-0 trainer)
function M.isDemo(row)
  return type(row) == "table" and type(row.ctl) == "table" and row.ctl[1] == 0
    and type(row.sides) == "table" and (row.sides[1] or 0) > 0 and (row.sides[2] or 0) > 0
end

-- pure: the side-0 trainer's POKeMON as field-party-like members (tables doc, trainer id)
function M.members(tables, tid)
  local tr = tables and tables.trainers and tables.trainers[tid]
  if not tr then return nil end
  local slots = 6
  local okC, CT = pcall(require, "src.colosseum.ColosseumTables")
  if okC and CT and CT.MON_SLOTS then slots = CT.MON_SLOTS end
  local out = {}
  for j = 0, slots - 1 do
    local v = tables.mons and tables.mons[tr.first + j]
    if v and (v.sp or 0) > 0 then
      local mv = {}
      for _, id in ipairs(v.moves or {}) do if (id or 0) > 0 then mv[#mv + 1] = id end end
      out[#out + 1] = { species = v.sp, level = v.lv or 5, moves = mv, nature = v.nature, gender = v.gender, demoC5 = true }
    end
  end
  return #out > 0 and out or nil, tr.n
end

local function clean(s) return s and tostring(s):gsub("[%c]", "") or nil end

function M.install(BA)
  if BA._demoC5 then return end
  BA._demoC5 = true
  local R = require("src.colosseum.battle.BattleRules")
  local origNew = BA.new
  BA.new = function(f, battleId, opts, ...)
    if not M.ON then return origNew(f, battleId, opts, ...) end
    local d = BA.data(f)
    local row = d and d.b18 and d.b18.battles and d.b18.battles[battleId]
    if not M.isDemo(row) then return origNew(f, battleId, opts, ...) end
    local mine, n = M.members(d.tables, row.sides[1])
    if not mine then return origNew(f, battleId, opts, ...) end
    local o2 = {}
    for k, v in pairs(opts or {}) do o2[k] = v end
    o2.party, o2.autoKo, o2.demoC5 = mine, true, true
    local self, err = origNew(f, battleId, o2, ...)
    if not self then return self, err end
    self.demoC5 = true
    rawset(self, "_paid25", true) -- Prize25: no prize for a battle Wes did not fight
    local nm = n and d.common and clean(d.common[n])
    if self.b and self.b.sides and self.b.sides[1] then
      self.b.sides[1].name = nm or self.b.sides[1].name
      self.b.sides[1].trainer = row.sides[1]
    end
    M.stats.battles = M.stats.battles + 1
    M.stats.last = { id = battleId, side1 = row.sides[1], n = #mine, name = nm }
    return self, err
  end
  -- both sides by the AI: the command phase picks side 1's moves and runs the turn at once
  local origCmd = BA.startCommand
  BA.startCommand = function(self, ...)
    if not self.demoC5 then return origCmd(self, ...) end
    self.phase = "command"
    self.choices = {}
    for _, m in ipairs(self.b.sides[1].active) do
      if R.alive(m) then
        local ok, c = pcall(R.choose, self.b, m)
        if not ok or type(c) ~= "table" then
          M.stats.err = tostring(c)
          local foe = self.b.sides[2].active
          c = { move = 1, target = foe[1] }
        end
        self.choices[#self.choices + 1] = { mon = m, move = c.move, target = c.target }
      end
    end
    M.stats.turns = M.stats.turns + 1
    return self:runTurn()
  end
  -- the end: no WES lines (won / out of POKeMON / whited out); the result stays for the script
  local origNext = BA.next
  BA.next = function(self, ...)
    local e = self.demoC5 and self.queue and self.queue[1]
    if e and e.t == "end" then
      table.remove(self.queue, 1)
      self.cur = e
      e.t0 = self.t
      self.result = e.result
      self:push({ t = "finish" })
      return
    end
    return origNext(self, ...)
  end
  -- no EXP for the watched side
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and type(B19) == "table" and type(B19.expAllowed90) == "function" and not B19._demoC5 then
    B19._demoC5 = true
    local origExp = B19.expAllowed90
    B19.expAllowed90 = function(self, ...)
      if self and self.demoC5 then return false end
      return origExp(self, ...)
    end
  end
end

return M
