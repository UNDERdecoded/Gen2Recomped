-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b25: XD BATTLE TURN DETAILS - the switch's recall line, the party page's camera, the stat line under its flames.
-- No game data here (line ids only; the text comes from the user's disc at run time).
--
--   RECALL25 (XD25RECALL=0 off): the player's switch opens with "<mon>, that's enough! Come back!" before the recall.
--     The port queued Colosseum's line 30335 (Battle19.doSwitch), which is EMPTY in XD's fight text (run s25a: an empty
--     box ~1 s, then the throw). XD's fight text has the GBA games' four recall lines 20319 "that's enough! Come back!",
--     20320 "come back!", 20321 "OK! Come back!", 20322 "good! Come back!" (var 0x0D = the POKeMON, as 30335).
--     SEEN (Dolphin, kit xd/bag2 pt2 D980): 20319 after a switch on the first turn (no damage dealt).
--     RECONSTRUCTED (XD's picker not traced): the GBA rule - the foe's HP when this POKeMON came out vs now: not lower ->
--     20319; lost <= 29 % of that -> 20320; <= 69 % -> 20321; more -> 20322; a double battle -> 20320.
--   PCAM25 (XD25PCAM=0 off): while the POKeMON command's party page is up (and through the recall line) the camera
--     HOLDS one shot of the foe from behind your POKeMON. SEEN (Dolphin bag2 pt2, A on POKeMON ~D549): D579 the windows
--     go and the camera cuts to a low, narrow shot from far behind EEVEE at GLIGAR (EEVEE ~21 % of the frame height,
--     GLIGAR ~30 %, both centred, horizon mid-screen), the same shot held through D606 .. D904 (10 s: not the idle
--     camera's 3-4 s cycle); D980 (the recall line) again from behind EEVEE at GLIGAR. The port ran the idle camera's
--     wide lines behind the page. RECONSTRUCTED: the shot's numbers (fitted to those sizes; the game's camera code
--     for the page is not traced: it resembles idle kind 8 = 0x801A6658, fov 20), the cut 1.0 s after A (D549 -> D579).
--   STAT25 (XD25STAT=0 off): a stat change's line ("ATTACK sharply rose!") shows WITH its flames. MEASURED (Dolphin
--     audit1 auS, wzx_redup_status): the line up at D172, the flames from D176, the line held to ~D232; the port
--     played the sequence to its end (f287 -> f335) and typed the line after. Here the "stat" event ends at once when a
--     line follows; that line holds at least until the sequence ends.

local M = {}
local function env(k) return os.getenv and os.getenv(k) end
M.RECALL25 = env("XD25RECALL") ~= "0"
M.PCAM25 = env("XD25PCAM") ~= "0"
M.STAT25 = env("XD25STAT") ~= "0"
-- KO25 (XD25KO=0 off): the pick after a KO opens BEFORE the switch event (as Colosseum's FixCore1.openKo), so no POKeMON is
-- sent out behind the page; the chosen one comes out with the switch's own send-out after SEND OUT.
M.KO25 = env("XD25KO") ~= "0"
M.RECALL_IDS = { 20319, 20320, 20321, 20322 }
M.CUT_T = 30 / 30            -- s after A on POKeMON (D549 -> D579)
-- FITTED (port units, layout s 0.875; run s25b with 80 / 6 / 8 / 20 put EEVEE at ~5 % behind MICHAEL): EEVEE ~21 % and
-- GLIGAR ~30 % of the frame (Dolphin D579); run s25c with 27 / 2 / 4 / 15 put EEVEE at ~55 %, GLIGAR ~40 % -> 50 back at
-- fov 20 (EEVEE ~22 %, GLIGAR ~24 %; MICHAEL, 22 behind EEVEE and 11 aside, falls outside the lens), EEVEE low in frame
M.DIST, M.UP, M.AIMY, M.FOV = 50, 4, 10, 20
M.stats = { recalls = 0, shots = 0, statLines = 0, statHeld = 0 }

-- (pure) the recall line's index 1..4: hpIn = the foe's HP when your POKeMON came out, hp = now, doubles
function M.recallIndex(hpIn, hp, doubles)
  if doubles then return 2 end
  if not (hpIn and hp) or hp >= hpIn or hpIn <= 0 then return 1 end
  local r = math.floor((hpIn - hp) * 100 / hpIn)
  if r <= 29 then return 2 elseif r <= 69 then return 3 end
  return 4
end

-- (pure) the held shot: own / foe = { x, y, z } (battle axes) -> eye, at, fov
function M.shot(own, foe)
  if not (own and foe) then return nil end
  local dx, dz = own.x - foe.x, own.z - foe.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 1e-3 then return nil end
  dx, dz = dx / d, dz / d
  return { own.x + dx * M.DIST, (own.y or 0) + M.UP, own.z + dz * M.DIST }, { foe.x, (foe.y or 0) + M.AIMY, foe.z }, M.FOV
end

-- xd40b26: RCAM26 (XD26RCAM=0 off): the recall line's own shot. SEEN (Dolphin bag2 pt2, sheet bag2/out/party2_sbs_keys.jpg):
-- D579 (the page's shot) EEVEE ~21 % / GLIGAR ~31 % of the frame height, both left of centre (x ~0.38 / 0.48); D980 (the
-- recall line, the HP boxes up) GLIGAR's wing span 1.28 x, EEVEE ~23 %, both RIGHT of centre (EEVEE ~0.76, GLIGAR ~0.68),
-- the line's box at the lower left. FITTED (the game's camera code for the line not traced): the page shot 0.8 x as far,
-- turned so the pair sits right of centre (~6 degrees at fov 20 on a 4:3 frame).
M.RCAM26 = env("XD26RCAM") ~= "0"
M.RDIST, M.RUP, M.RAIMY, M.RFOV, M.RYAW = 40, 4, 2, 20, 6
M.RSIGN = -1 -- the turn's sense in the port's axes (run s26a with +1 / aim 10: the pair LEFT of centre, EEVEE under the box)

-- (pure) the recall line's shot: own / foe = { x, y, z } -> eye, at, fov
function M.recallShot(own, foe)
  if not (own and foe) then return nil end
  local dx, dz = own.x - foe.x, own.z - foe.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 1e-3 then return nil end
  dx, dz = dx / d, dz / d
  local eye = { own.x + dx * M.RDIST, (own.y or 0) + M.RUP, own.z + dz * M.RDIST }
  local fx, fz = foe.x - eye[1], foe.z - eye[3]
  local a = math.rad(M.RYAW) * M.RSIGN
  local c, sn = math.cos(a), math.sin(a)
  return eye, { eye[1] + fx * c - fz * sn, (foe.y or 0) + M.RAIMY, eye[3] + fx * sn + fz * c }, M.RFOV
end

local function place(self, m)
  local a = m and self.actors and self.actors[m]
  if not a then return nil end
  return { x = a.x or 0, y = a.y or 0, z = a.z or 0 }
end

local function sides(self) return self.b and self.b.sides end

-- is the held page shot on? (the party page after the cut, or the recall line)
function M.pageShotOn(self)
  if not (M.PCAM25 and self and self.xd17) then return false end
  local e = self.cur
  if e and e.t == "msg" and e.recall25 then return true end
  local out = self._xdparty2Out -- SHIFT chosen: the page slides out under the same shot (Dolphin D904) up to the recall line
  if type(out) == "table" and not out.back and not out.done25 and self.pcam25t then
    if self.phase == "command" or (e and e.t ~= "msg") then out.done25 = true; self.pcam25t = nil; return false end
    return true
  end
  local P = package.loaded["src.xd.XdParty2"]
  if not (P and P.mode) then return false end
  local ok, mode = pcall(P.mode, self)
  if not (ok and mode == "switch") then self.pcam25t = nil; return false end
  self.pcam25t = self.pcam25t or (self.t or 0)
  return (self.t or 0) - self.pcam25t >= M.CUT_T
end

function M.view(self)
  if not M.pageShotOn(self) then if self then self.pcam25cut = nil; self.rcam26 = nil end; return nil end
  local s = sides(self)
  do -- xd40b26: RCAM26 - the recall line has its own, closer shot (cut to at the line)
    local e = self.cur
    local out = M.RCAM26 and e and e.t == "msg" and e.recall25 and e.vars and e.vars[0x0D]
    local own26 = out and place(self, out)
    if own26 then
      local ey, at, fv = M.recallShot(own26, place(self, s and s[2].active[1]))
      if ey then
        if self.rcam26 ~= e then self.rcam26 = e; self.pcam25cut = nil end -- a new shot: cut once, then held
        M.stats.rshots = (M.stats.rshots or 0) + 1
        return ey, at, fv, true
      end
    end
  end
  local own = place(self, s and s[1].active[1])
  local foe = place(self, s and s[2].active[1])
  local e, a, fov = M.shot(own, foe)
  -- during the recall line side.active already names the incoming POKeMON (Battle19.doSwitch runs before playback; it has
  -- no actor yet): the shot taken on the page is held (run s25f)
  if e then self.pcam25shot = { e, a, fov } elseif self.pcam25shot then e, a, fov = self.pcam25shot[1], self.pcam25shot[2], self.pcam25shot[3] end
  if e then M.stats.shots = M.stats.shots + 1 end
  return e, a, fov, true
end

-- (pure) is q the player's KO switch, not asked yet? (FixCore1's koPending: XD battles don't install FixCore1's hooks,
-- so Battle19's late page opened AFTER the switch event had started its send-out - kit run s25l: TEDDIURSA thrown, opened
-- and out behind the page before the pick; Dolphin bag2 pt3 D930 shows no POKeMON coming out until SEND OUT)
function M.koPending(self, q)
  if not (q and q.t == "switch" and q.side == 1 and q.out and q.mon and not q.ko25asked and not q.fc1Asked) then return false end
  if self.opts and self.opts.autoKo then return false end
  local R = require("src.colosseum.battle.BattleRules")
  local okA, alive = pcall(R.alive, q.out)
  return okA and not alive
end

local function noteIn(self)
  local s = sides(self)
  if not s then return end
  self.in25 = self.in25 or {}
  for _, m in ipairs(s[2].active or {}) do self.in25[m] = m.hp end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local B19 = require("src.colosseum.battle.Battle19")
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    if M.KO25 and self.xd17 and self.ko and self.ko.ko25 then return end -- the KO page waits for the player
    local q = self.queue and self.queue[1]
    if M.KO25 and self.xd17 and M.koPending(self, q) then
      self.ko = { e = q }
      local okB, bench = pcall(B19.bench, self)
      self.ko = nil
      if okB and type(bench) == "table" and #bench > 1 then
        q.ko25asked = true
        self.phase = "ko19"
        self.ko = { e = q, sel = 1, purpose = "ko", stage = "party", ko25 = true }
        for i, m in ipairs(sides(self)[1].party or {}) do if m == q.mon then self.ko.sel = i end end
        self.cur = nil
        M.stats.koEarly = (M.stats.koEarly or 0) + 1
        return
      end
    end
    local chosen = M.KO25 and self.xd17 and q and q.ko25asked
    local autoKo = self.opts and self.opts.autoKo
    if chosen then
      if self.opts then self.opts.autoKo = true end -- Battle19's late page: the choice is made already
      local a = q.mon and self.actors and self.actors[q.mon]
      if a then a.hidden = true end -- Battle19.koKey showed the chosen actor at once: the switch's own send-out brings it
    end
    if M.RECALL25 and self.xd17 and q and q.t == "msg" and q.id == B19.TEXT.ENOUGH and not q.recall25 then
      local s = sides(self)
      local foe = s and s[2].active[1]
      local i = M.recallIndex(foe and self.in25 and self.in25[foe], foe and foe.hp, s and #(s[1].active or {}) > 1)
      q.id, q.recall25 = M.RECALL_IDS[i], i
      M.stats.recalls = M.stats.recalls + 1
    end
    local r = oNext(self, ...)
    if chosen and self.opts then self.opts.autoKo = autoKo end
    local e = self.cur
    if e and self.xd17 and (e.t == "appear" or e.t == "switch") then noteIn(self) end -- the foe's HP as a POKeMON comes out (either side)
    return r
  end
  function BA:eventDone(e, dt, ...)
    if M.STAT25 and self.xd17 and e and e.t == "stat" and e.fx1seq and not e.done then
      local q = self.queue and self.queue[1]
      if q and q.t == "msg" then
        q.seq25 = e.fx1seq
        e.done = true
        M.stats.statLines = M.stats.statLines + 1
        return true
      end
    end
    local r = oDone(self, e, dt, ...)
    if r and M.STAT25 and e and e.t == "msg" and e.seq25 and not e.done then
      local s = e.seq25
      if s.t0 and ((self.t or 0) - s.t0) * SP.TICK < (s.waitLen or s.len or 0) and ((self.t or 0) - s.t0) < SP.MAX_TIME then
        M.stats.statHeld = M.stats.statHeld + 1
        return false
      end
    end
    return r
  end
  local X17 = require("src.xd.Xd17Battle")
  -- wrapped at Xd17Battle.view (the applier), not .target: target wrappers installed later (run s25e: the recall line
  -- tweened to a wide eye 64,44,128 fov 40 while this shot was on) would win otherwise
  local oView = X17.view
  X17.view = function(self, ...)
    local ok, e, a, fov, cut = pcall(M.view, self)
    if not ok then M.lastError = tostring(e) end
    if not (ok and e) then return oView(self, ...) end
    local oT = X17.target
    X17.target = function() return e, a, fov, self.pcam25cut ~= true end -- the cut once, then held
    local okV, r1, r2, r3, r4 = pcall(oView, self, ...)
    X17.target = oT
    self.pcam25cut = true
    if not okV then error(r1, 0) end
    return r1, r2, r3, r4
  end
end

return M
