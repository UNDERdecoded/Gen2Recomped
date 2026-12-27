-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD BATTLE AUDIT 1 (-- xdaudit1, 2026-12-23): two fixes from the audit's side-by-side sweep against Dolphin
-- (kit scratch_claude/xd/audit1, sheets out/sweepA_*.jpg, docs/xd/PLAN.md "XD BATTLE AUDIT 1").
--
-- 1. THE STATUS AND STAT-CHANGE PICTURES IN XD. Colosseum's StatusFx1 (uifx1) plays the disc's wzx_*_status sequences
--    before the line that names the state (poisoned / paralyzed / ... and the stat colours redup / greendown / ...), but it
--    was left OFF in XD battles (StatusFx1.XD = false, "until the XD agents check XD's own status sequences"). MEASURED in
--    Dolphin: frames/auS (the sim battle, SALAMENCE's slots poked SWORDS DANCE / DOUBLESLAP / SLASH / THUNDER WAVE)
--    f183..f200 = red flames rising round SALAMENCE under "SALAMENCE's ATTACK sharply rose!" (= wzx_redup_status), f1521
--    the yellow sparks on METAGROSS under "is paralyzed!" (wzx_mahi_status); bfx5 frames/mvShr f590 purple bubbles under
--    "SALAMENCE was poisoned!" (wzx_doku_status). XD's sequence table carries the same names (colosseum_fx1 in the XD
--    cache: wzx_redup_status .. wzx_yadorigi_status), and the port's battle lines keep Colosseum's ids (30034 ..). The port
--    showed the line alone. Now on for XD (M.STATUS; StatusFx1.XD set at the battle's start).
--
-- 2. NO EXP IN THE OPENING SIM BATTLE (row kind XB.SIM_KIND). Dolphin bfx5 frames/mvS1r: "METAGROSS fainted!" (f1480) ->
--    the down-in -> SALAMENCE's close shot -> "Player defeated SIM TRAINER LOSTEN!" (f1770) - no "gained EXP. Points" line.
--    The port said "SALAMENCE gained 2250 EXP. Points!" (run a1). RECONSTRUCTED rule (the frames; XD's EXP routine's own
--    battle-kind gate is not traced): the sim kind gives none. Battle19.expAllowed90 is wrapped for the sim kind only.

local M = {}
M.STATUS = true   -- XD battles play the status / stat-change pictures (StatusFx1)
M.SIM_NO_EXP = true
M.stats = { battles = 0, simNoExp = 0 }

function M.install()
  if M._done then return end
  M._done = true
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and B19 and B19.expAllowed90 then
    local o = B19.expAllowed90
    B19.expAllowed90 = function(self, ...)
      if M.SIM_NO_EXP and self and self.xdNoExp54 then M.stats.simNoExp = M.stats.simNoExp + 1; return false end
      return o(self, ...)
    end
  end
end

-- 3. THE PICTURE's SHOT. StatusFx1 places its shot through Colosseum's Cam36Battle, which XD's camera (Xd17Battle.target)
--    does not read: run a2 showed "METAGROSS is paralyzed!" with the camera still on SALAMENCE (the paralysis sparks off
--    screen). Dolphin auS f1440..1470 frames METAGROSS close from its side while the sparks play; f160..200 SALAMENCE for
--    its ATTACK rise. Now a status / stat picture points XD's camera at its POKeMON (Xd17's battler close shot, the
--    "damage" framing). RECONSTRUCTED: the framing is Xd17's, the game's procedural mode-4 shot is not ported for XD.
M.FOCUS = true
function M.focusFor(e)
  if not (e and e.mon and e.fx1seq) then return nil end
  if e.t == "statusfx1" or e.t == "stat" then return e.mon end
  return nil
end

-- xd40b23 (XD BATTLE-FX r23): THE PICTURE'S SHOT IS XD'S CODE-BUILT SHOT. FROM CODE (start.dol in Dolphin RAM): every
-- battle caller of the sequence start 0x801D06E8 passes the shot byte 1 (only 0x802330B8 / 0x802330C4 / 0x802331C0,
-- outside the battle script, pass 0), so a status / stat sequence gets 0x801A6EA8's shot like a move's: the
-- wzx_*_status heads carry no camera and flags 0x848 (kinds 3 / 2, distance bit 0x800 -> mode 0x100, a medium shot).
-- MEASURED: Dolphin auS (sim battle, SWORDS DANCE): D36..D168 one held side shot (the SELF move's), a CUT at D172 to a
-- closer held side shot of SALAMENCE for wzx_redup_status under "ATTACK sharply rose!" - not item 3's battler close-up
-- (port run s23a: the huge close-up after every SELF move: SWORDS DANCE / GROWTH / AGILITY / DOUBLE TEAM / MEDITATE).
-- Item 3's close-up stays the fallback when no shot starts. XD23STATUSSHOT=0: before.
M.SHOT23 = not (os.getenv and os.getenv("XD23STATUSSHOT") == "0") -- xd40b23
function M.statusShot(app, e) -- xd40b23
  if not (M.SHOT23 and app and e and e.fx1seq) then return nil end
  local s = e.fx1seq
  local mname = "idle"
  pcall(function()
    local D = require("src.colosseum.battle.fx.SeqPlayer1").data(app.f)
    local mnum = D and D.seqs and D.seqs[s.id] and D.seqs[s.id].motion
    for k, v in pairs(require("src.colosseum.battle.BattleApp").MOTION or {}) do if v == mnum then mname = k end end
  end)
  local ok, act = pcall(function() return require("src.xd.Xd40Cam").start(app, s, mname) end)
  if ok and act then M.stats.statusShot23 = (M.stats.statusShot23 or 0) + 1; return act end
  if not ok then M.lastError23 = tostring(act) end
  return nil
end

-- XdBattle's start: the battle row
function M.attach(self, row)
  M.install()
  M.stats.battles = M.stats.battles + 1
  local XB = require("src.xd.XdBattle")
  self.xdNoExp54 = (row and row.kind == XB.SIM_KIND) and true or nil
  if M.STATUS then pcall(function() require("src.colosseum.battle.fx.StatusFx1").XD = true end) end
  if self and type(self.next) == "function" and not self.xd54next then
    local o = self.next
    self.xd54next = true
    self.next = function(s, ...)
      local r = o(s, ...)
      local mon = M.FOCUS and M.focusFor(s.cur)
      local shot23 = mon and s.xd17 and M.statusShot(s, s.cur) -- xd40b23: the picture's own code-built shot first
      if mon and s.xd17 and not shot23 then s.xd17.focus = { kind = "damage", mon = mon, t = s.t }; M.stats.focus = (M.stats.focus or 0) + 1 end
      return r
    end
  end
  return true
end

return M
