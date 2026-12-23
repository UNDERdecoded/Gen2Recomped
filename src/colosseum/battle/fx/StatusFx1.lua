-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- uifx1: THE STATUS AND STAT-CHANGE PICTURES IN BATTLE (start.dol), on top of battle/fx (SeqPlayer1).
--
-- Before this round no battle code played the disc's wzx_*_status sequences (only Held50's berry one):
-- a POKeMON fell asleep, was poisoned, raised its ATTACK ... with the line alone.
--
-- From the code (UI+FX round 1; FORMATS "Status and stat-change sequences"):
--   * the kind-4 battle sequences by number (0x803727C8 rows, 0x801DDD28(handler, n, 4)): 0x26 redup,
--     0x27 reddown, 0x28 greenup, 0x29 greendown, 0x2A blueup, 0x2B bluedown, 0x2C grayup, 0x3C graydown,
--     0x2D purpleup, 0x2E nemuri (sleep), 0x2F mahi (paralysis), 0x30 koori (freeze), 0x31 yakedo (burn),
--     0x32 doku (poison), 0x33 dokudoku (bad poison), 0x34 konran (confusion), 0x35 noroi (curse),
--     0x36 akumu (nightmare), 0x37 meromero (love), 0x38 yadorigi (leech seed), 0x39 kinomi (Held50).
--   * 0x8021E288 (status 1: sleep / paralysis / freeze / burn / poison / bad poison) and 0x8021E04C
--     (status 2: confusion / curse / nightmare / love) start them on the battler; the battle script waits
--     for the picture before its line (Gen 3's statusanimation + waitanimation).
--   * the stat change (0x80221104 -> 0x80222110(dir, stat)): ATTACK / SP. ATK red, DEFENSE / SP. DEF /
--     EVASIVENESS green, SPEED blue, ACCURACY gray; up or down (the effect id 0x0F.. / 0x16..: jump table
--     0x8039A1C8).
-- The port starts the picture as an event of its own right before the battle line that names the state
-- (the lines' ids below), and the battle waits for it (MoveFx1's fx1seq wait); a "stat" event starts the
-- colour picture on the POKeMON whose stage moved.

local M = {}
M.OFF = false
M.CAMERA = true
M.XD = false -- an XD battle (XdBattle's self.xdBattle): off until the XD agents check XD's own status sequences
M.stats = { status = 0, stat = 0, missing = 0 }

-- line id -> { the sequence, the message variable that names the POKeMON }
M.LINES = {
  [30029] = { "wzx_nemuri_status", 0x12 },   -- fell asleep
  [30108] = { "wzx_nemuri_status", 0x0F },   -- is fast asleep
  [30034] = { "wzx_doku_status", 0x12 },     -- was poisoned
  [30038] = { "wzx_dokudoku_status", 0x12 }, -- is badly poisoned
  [30036] = { "wzx_doku_status", 0x0F, toxic = "wzx_dokudoku_status" }, -- is hurt by poison
  [30040] = { "wzx_yakedo_status", 0x12 },   -- was burned
  [30042] = { "wzx_yakedo_status", 0x0F },   -- is hurt by its burn
  [30044] = { "wzx_koori_status", 0x12 },    -- was frozen solid
  [30046] = { "wzx_koori_status", 0x0F },    -- is frozen solid
  [30050] = { "wzx_mahi_status", 0x12 },     -- is paralyzed! It may be unable to move
  [30052] = { "wzx_mahi_status", 0x0F },     -- is paralyzed! It can't move
  [30060] = { "wzx_konran_status", 0x0F },   -- is confused
  [30062] = { "wzx_konran_status", 0x12 },   -- became confused
  [30123] = { "wzx_konran_status", 0x0F },   -- became confused out of fatigue
  [30064] = { "wzx_meromero_status", 0x10 }, -- fell in love
  [30065] = { "wzx_meromero_status", 0x0F }, -- is in love with
  [30107] = { "wzx_yadorigi_status", 0x0F }, -- health is sapped by LEECH SEED
  [30144] = { "wzx_akumu_status", 0x10 },    -- fell into a NIGHTMARE
  [30145] = { "wzx_akumu_status", 0x0F },    -- is locked in a NIGHTMARE
  [30146] = { "wzx_noroi_status", 0x10 },    -- laid a CURSE on
  [30147] = { "wzx_noroi_status", 0x0F },    -- is afflicted by the CURSE
}

-- 0x80222110: the stat -> colour
M.COLOUR = { atk = "red", spa = "red", def = "green", spd = "green", eva = "green", spe = "blue", acc = "gray" }

function M.statSeq(stat, n)
  local c = M.COLOUR[stat]
  if not c or not n or n == 0 then return nil end
  return ("wzx_%s%s_status"):format(c, n > 0 and "up" or "down")
end

function M.lineSeq(e)
  local r = e and e.t == "msg" and M.LINES[e.id]
  if not r then return nil end
  local mon = e.vars and e.vars[r[2]]
  if type(mon) ~= "table" then return nil end
  local seq = r[1]
  if r.toxic and mon.toxic then seq = r.toxic end
  return seq, mon
end

local function start(app, name, mon)
  if M.OFF or not (app and app.f and name and mon) then return nil end
  local okS, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  local D = okS and SP.data(app.f)
  local sid = D and D.names and D.names[name]
  local a = app.actors and app.actors[mon]
  if not (sid and D.seqs and D.seqs[sid] and a and not a.hidden) then M.stats.missing = M.stats.missing + 1; return nil end
  -- the camera: 0x8021E288 / 0x8021E04C load the sequence (0x801DDD28) and START it (0x801DA9E8), and every
  -- sequence start places its shot (0x801DBCCC -> 0x801D30BC): the sequence's own camera when it has one, else
  -- the procedural shot of the battler (mode 4), with the handler's motion = the sequence head's motion byte
  -- (round 1 used Held50's plain idle shot here)
  if M.CAMERA then pcall(function()
    local CD = require("src.colosseum.battle.BattleCam36").data(app.f)
    local cseq = CD and CD.seqs and CD.seqs[sid]
    local mname
    local BA = require("src.colosseum.battle.BattleApp")
    local mnum = D.seqs[sid].motion
    for k, v in pairs(BA.MOTION or {}) do if v == mnum then mname = k end end
    require("src.colosseum.battle.Cam36Battle").start(app, a, mon.side, cseq, mname)
    M.stats.shots = (M.stats.shots or 0) + 1
  end) end
  local s = SP.new(app, sid, a, nil)
  if not s then M.stats.missing = M.stats.missing + 1; return nil end
  app.fx1seqs = app.fx1seqs or {}
  app.fx1seqs[#app.fx1seqs + 1] = s
  return s
end
M.start = start

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._statusFx1 then return end
  BA._statusFx1 = true
  local oNext = BA.next
  BA.next = function(self, ...)
    -- the picture first, as its own event, then the line (the script's waitanimation)
    local q = self.queue
    local nx = q and q[1]
    if not M.OFF and not (self.xdBattle and not M.XD) and nx and nx.t == "msg" and not nx._sfx1 then
      nx._sfx1 = true
      local seq, mon = M.lineSeq(nx)
      if seq then table.insert(q, 1, { t = "statusfx1", seq = seq, mon = mon }) end
    end
    local r = oNext(self, ...)
    local e = self.cur
    if e and not M.OFF and not (self.xdBattle and not M.XD) and not e.fx1seq then
      local ok, s = false, nil
      if e.t == "statusfx1" then
        ok, s = pcall(start, self, e.seq, e.mon)
        if ok and s then M.stats.status = M.stats.status + 1 end
      elseif e.t == "stat" and e.mon then
        ok, s = pcall(start, self, M.statSeq(e.stat, e.n), e.mon)
        if ok and s then M.stats.stat = M.stats.stat + 1 end
      end
      if ok and s then e.fx1seq = s elseif not ok then M.lastError = tostring(s) end
    end
    return r
  end
end

return M
