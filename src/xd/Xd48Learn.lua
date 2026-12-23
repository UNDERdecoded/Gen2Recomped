-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 48 (XD-MENUS, -- xd48m): A LEVEL-UP MOVE IN AN XD BATTLE (XD-STORY r32's relay). A member that
-- grew a level in battle with four moves went through Colosseum's forget menu (Battle20: plain YES / NO and a move
-- list in the port's skin, Colosseum's lines 30007 / 30008). In an XD battle the waiting move is now kept and, once the
-- battle has ended, XD's own chain runs on the field (Xd35Learn.chain: 50026 + window 0x35's YES / NO, the
-- move-replace screen, 50029 / 50030) - the one the evolution uses. RECONSTRUCTED: WHEN - the game asks during the
-- battle, over the battle screen; the port asks right after it (before the field takes input again).

local M = {}
M.ON = true
M.pending = {}
M.stats = { kept = 0, chains = 0 }

local function isXd(self) return self ~= nil and self.xdBattle ~= nil end

-- (pure) a level-up event list with XD's waiting moves taken out: (list, { move ids })
function M.strip(out, m)
  local B19 = require("src.colosseum.battle.Battle19")
  local T = B19.TEXT
  local res, moves = {}, {}
  for _, e in ipairs(out or {}) do
    local mv = e.t == "forget20" and e.move or (e.t == "msg" and e.id == T.NOT_LEARN and e.vars and e.vars[0x0E] and e.vars[0x0E].move)
    if mv then moves[#moves + 1] = mv
    elseif e.t == "msg" and (e.id == T.TRYING or e.id == T.FOUR) and e.vars and e.vars[0x0D] == m then -- the chain's 50026 says it
    else res[#res + 1] = e end
  end
  return res, moves
end

function M.install()
  if M._done then return end
  local B19 = require("src.colosseum.battle.Battle19")
  if not B19.levelUp then return end
  M._done = true
  local oLv = B19.levelUp
  B19.levelUp = function(self, m, lv)
    local out = oLv(self, m, lv)
    if not (M.ON and isXd(self)) or m.heartPts then return out end
    local res, moves = M.strip(out, m)
    local mem = m.src and m.src.member
    if #moves == 0 or not mem then return out end
    for _, mv in ipairs(moves) do M.pending[#M.pending + 1] = { mem = mem, move = mv }; M.stats.kept = M.stats.kept + 1 end
    return res
  end
  local XB = require("src.xd.XdBattle")
  local oStart = XB.start
  XB.start = function(scripts, id, done)
    M.pending = {}
    return oStart(scripts, id, function(result)
      local list = M.pending
      M.pending = {}
      local f = scripts and scripts.f
      if #list == 0 or not f then return done(result) end
      pcall(function() require("src.colosseum.field.Evo30").hookField(f) end)
      local k = 0
      local function nextOne()
        k = k + 1
        local q = list[k]
        if not q then if scripts.state then scripts.state.dirty = true end; return done(result) end
        local have = false
        for _, id in ipairs(q.mem.moves or {}) do if id == q.move then have = true end end
        if have then return nextOne() end
        M.stats.chains = M.stats.chains + 1
        local ok = pcall(require("src.xd.Xd35Learn").chain, f, q.mem, { q.move }, nextOne)
        if not ok then return nextOne() end
      end
      nextOne()
    end)
  end
end

return M
