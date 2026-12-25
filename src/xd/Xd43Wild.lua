-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 43 (XD-STORY, -- xd43s): THE WILD (POKe SPOT) BATTLE'S INTRO against Dolphin (kit xd/xd35d state spb,
-- movie mov/spb3.txt, frames/spb3; sheet xd29s out/r42_spot_sbs.png).
-- FROM CODE (start.dol, the intro 0x8020AD90): a WILD battle (0x801F1F04: the battle row's kind 0x0C / 0x0D, or battle
-- 0xD9 / 0x191) plays battle event 0x9F on every foe POKeMON there (0x8020AEFC: 0x801D0298 (battler, 0x9F, 4, 0)) and no
-- trainer entry / intro events. Event 0x9F = archive 1644 "wzx_noeffect_kime" (kind 1: the battler's first attack motion
-- as its pose, no particles, no camera of its own).
-- SEEN IN DOLPHIN (spb3, by eye): from the battle's first frame (f125) the wild POKeMON is already out, "A wild GLIGAR
-- appeared!" shows with NO foe HP box and NO party ball rows; the camera is a low shot across the stage at the POKeMON
-- (the horizon at mid-screen, the far rocks behind it) that turns slowly (f140 .. f250); "Go! EEVEE!" then the usual
-- send-out with only the player's box (f320 .. f342, the movie's end).
-- RECONSTRUCTED / FITTED BY EYE: the shot's place (distance / height / side / turn: spb3 f140 / f200 / f250; the game's
-- camera driver for this shot is not read), and the foe box + ball rows coming back at the first command (spb3 ends
-- before it; the trainer battles show them at the command).

local M = {}
M.ON = true
M.EVENT = 0x9F          -- 0x8020AEFC
M.FRAC = 0.5            -- FITTED (w43b: 1.5 / 0.75 framed GLIGAR ~0.6x Dolphin f150 and head-on; Dolphin sees it in profile): the eye at this share of the way from the POKeMON toward the player's side (run w43a: 0.85 framed GLIGAR ~2x Dolphin f150)
M.SIDE = 0.85           -- FITTED (w43c: 1.0 slightly small): sideways (x the distance) - the far rocks behind the POKeMON, not the player's trainer
M.AIMX = -0.12          -- FITTED (w43c: +0.15 put GLIGAR left of centre): the aim slid sideways (x the distance) so the POKeMON stands right of centre (Dolphin f140 .. f150)
M.UP = 4                -- FITTED (w43b: 7 put the horizon at 0.55, Dolphin ~0.62): the eye's height (x size), the horizon near mid-screen
M.AIM = 0.9             -- FITTED: aimed at this share of the POKeMON's height above its feet
M.TURN = 0.12           -- FITTED: radians the shot turns over TURN_T (f140 -> f250 the rocks slide ~1/8 screen)
M.TURN_T = 110 / 60
M.FOV = 34              -- FITTED
M.stats = { applied = 0, events = 0, shots = 0, hudHidden = 0 }
-- xd44s: MEASURED FROM DOLPHIN RAM (replaces the fitted shot above while M.MEASURED): states cut from movie spb3 at
-- dumps f150 / f200 (xd35d states/xd44c150 / 200; XD dumps are 30 fps = 2 ticks each, XD-BFX-17). The battle camera
-- record 0x80804AFC: near 0.1, far 2000, FOVY 60, aspect 1.333, eye (+0x10) and its view matrix (+0x34). The eye
-- stays at game (5.62, 7.75, 45.22) through the shot; only the view direction turns (f150 -> f200 below). The code
-- that drives it is NOT found (the intro 0x8020AD90 sets no camera for a wild battle: only event 0x9F, which has no
-- camera), so the turn is the two measured directions interpolated linearly (held outside f125 .. f325).
M.MEASURED = true
M.EYE = { 5.62, 7.75, 45.22 }                    -- game axes
M.FWD = { { 0.4955, 0.0417, -0.8676 }, { 0.4808, 0.0612, -0.8747 } } -- f150, f200 (view matrix row 2, negated)
M.FWD_T = { 25 * 2 / 60, 75 * 2 / 60 }           -- their times after the battle's first frame (f125)
M.MFOV = 60
M.HOLD_T = 200 * 2 / 60                          -- f325: the send-out ("Go! EEVEE!") takes over before it

-- The game's singles layout (fx/Layout4 XD, 0x801A2C..): the POKeMON at game x = +-40 s, z = 0. The measured view at f150
-- points 7.6 deg left of the eye -> (+40, 0, 0) line (Dolphin: the wild POKeMON right of centre), so the wild one is game
-- +x here. w44c: the absolute eye in port axes framed GLIGAR far too small (the port's battlers are not at the game's
-- spots), so the eye / view are placed in the frame of the port's own two POKeMON: origin their midpoint, game +x = toward
-- the wild one, game units x (half their distance / 40). RECONSTRUCTED: that the game's camera follows the layout scale s.
M.HALF = 40
function M.frameOf(wild, mine)
  if not (wild and mine) then return nil end
  local dx, dz = wild.x - mine.x, wild.z - mine.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 1e-3 then return nil end
  return { ox = (wild.x + mine.x) / 2, oz = (wild.z + mine.z) / 2, oy = math.min(wild.y or 0, mine.y or 0), xx = dx / d, xz = dz / d, k = (d / 2) / M.HALF }
end

-- xd46s: THE SHOT IN THE WILD POKeMON'S OWN FRAME, UNSCALED (replaces xd44s' k = half distance / 40 while M.REL46).
-- MEASURED (Dolphin RAM, the same states xd44c150 / 200): the battle handlers (vtable 0x80410090, pos +0x0C): the wild
-- POKeMON at game (35, 0, 0), its (empty) trainer slot at (56.88, 0, -10.94), the player's trainer at (-56.88, 0, -10.94)
-- and EEVEE at (-35, 0, 0) - XD's layout 0x801A2C.. for spacing 0.875 = Layout4.XD's monPlace / trainerPlace exactly, so
-- the port's battle world IS the game's (unit scale, RotY(+90)) and the eye needs no scaling. The camera record's LOOK
-- POINT (+0xA0): f150 (31.15, 9.90, 0.53), f200 (30.49, 10.92, -0.02) = on GLIGAR's body as it flaps (the eye is fixed,
-- the look point follows the POKeMON = the "turn"). The LIVE projection (0x80442DB0, the C_MTXPerspective matrix the
-- frame is drawn with): FOVY 47.49 at f150 / f200 (28.52 at f250, the send-out's zoom) - the record's 60 at +0x08 is not
-- the drawn view (xd44s' FOV 60 framed GLIGAR ~0.76x).
-- IDENTIFIED, NOT PINNED: the numbers sit inside XD's code-built shot rule (Xd40Cam, 0x801A53D8 / 0x801A37DC kind 3 =
-- eye held, look point on a joint; mode 0 + distance bit 0x800 as wzx_<ball>_out's head 0x286A): eye distance 53.9 =
-- 1.25 x 43.1 (d in 35 .. 50), height 7.75 (6 .. 11), 57 deg off the POKeMON's facing (0.209 .. 1.257 rad), FOVY 47.49
-- inside fovPair's range for a 11 .. 32 box - but the intro's 0x9F is made by 0x801D0298 (no shot argument) and the call
-- that starts this shot is not found, so the port replays Dolphin's one draw (MEASURED) instead of rolling.
M.REL46 = true
M.MON = { 35, 0, 0 }
M.AT46 = { { 31.15, 9.90, 0.53 }, { 30.49, 10.92, -0.02 } } -- f150, f200
M.FOVY46 = 47.49
function M.relShot(age, wild, fr)
  local t0, t1 = M.FWD_T[1], M.FWD_T[2]
  local u = (math.max(0, math.min(M.HOLD_T, age or 0)) - t0) / (t1 - t0)
  u = math.max(-0.5, math.min(1.5, u)) -- the look point's drift, held a little past the two samples
  local a, b = M.AT46[1], M.AT46[2]
  local at = { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
  local zx, zz = -fr.xz, fr.xx
  local function P(g)
    local gx, gy, gz = g[1] - M.MON[1], g[2] - M.MON[2], g[3] - M.MON[3]
    return wild.x + gx * fr.xx + gz * zx, fr.oy + gy, wild.z + gx * fr.xz + gz * zz
  end
  local ex, ey, ez = P(M.EYE)
  local ax, ay, az = P(at)
  return { ex, ey, ez }, { ax, ay, az }, M.FOVY46, true
end

-- (pure) the measured shot at `age` seconds: eye, at (port axes via yaw = Xd40Bfx's RotY(+90), or the battlers' frame), fov
function M.measuredShot(age, yaw, fr, wild)
  if fr and wild and M.REL46 then return M.relShot(age, wild, fr) end -- xd46s
  if fr then
    local t0, t1 = M.FWD_T[1], M.FWD_T[2]
    local u = (math.max(0, math.min(M.HOLD_T, age or 0)) - t0) / (t1 - t0)
    local a, b = M.FWD[1], M.FWD[2]
    local fx, fy, fz = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    local zx, zz = -fr.xz, fr.xx -- game +z = x^ cross y^
    local function P(gx, gy, gz, dir)
      local s = dir and 1 or fr.k
      local px = gx * s * fr.xx + gz * s * zx
      local pz = gx * s * fr.xz + gz * s * zz
      if dir then return px, gy, pz end
      return fr.ox + px, fr.oy + gy * s, fr.oz + pz
    end
    local e = M.EYE
    local ex, ey, ez = P(e[1], e[2], e[3])
    local vx, vy, vz = P(fx, fy, fz, true)
    return { ex, ey, ez }, { ex + vx * 60, ey + vy * 60, ez + vz * 60 }, M.MFOV, true
  end
  local t0, t1 = M.FWD_T[1], M.FWD_T[2]
  local u = (math.max(0, math.min(M.HOLD_T, age or 0)) - t0) / (t1 - t0)
  local a, b = M.FWD[1], M.FWD[2]
  local fx, fy, fz = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
  local e = M.EYE
  local ax, ay, az = e[1] + fx * 60, e[2] + fy * 60, e[3] + fz * 60
  yaw = yaw or math.pi / 2
  local c, s = math.cos(yaw), math.sin(yaw)
  local function r(x, z) return x * c + z * s, -x * s + z * c end
  local ex, ez = r(e[1], e[3])
  local tx, tz = r(ax, az)
  return { ex, e[2], ez }, { tx, ay, tz }, M.MFOV, true
end

local function unit(x, z) local d = math.sqrt(x * x + z * z); if d < 1e-6 then return 0, 1, 1 end return x / d, z / d, d end

-- (pure) the intro shot: wild / mine = { x, y, z, h }; age = seconds since the intro began
function M.shot(wild, mine, age)
  local dx, dz, d = unit(mine.x - wild.x, mine.z - wild.z)
  local s = math.max(0.6, math.min(2.2, (wild.h or 17) / 20))
  local ang = M.TURN * math.min(1, math.max(0, age or 0) / M.TURN_T)
  local c, sn = math.cos(ang), math.sin(ang)
  local sx, sz = -dz, dx
  local ox = dx * M.FRAC * d + sx * M.SIDE * d
  local oz = dz * M.FRAC * d + sz * M.SIDE * d
  ox, oz = ox * c - oz * sn, ox * sn + oz * c
  local wy = wild.y or 0
  local ax, az = -sx * M.AIMX * d, -sz * M.AIMX * d
  ax, az = ax * c - az * sn, ax * sn + az * c
  return { wild.x + ox, M.UP * s, wild.z + oz }, { wild.x + ax, wy + M.AIM * (wild.h or 17), wild.z + az }, M.FOV, true
end

-- (pure) the HUD rule: a wild battle shows no foe box and no party ball rows until its first command
function M.hudHide(me)
  if not (M.ON and me and me.xdWild) then return false end
  if me.phase == "command" then me.xd43cmd = true end
  if me.xd43cmd then return false end
  M.stats.hudHidden = M.stats.hudHidden + 1
  return true
end

-- (pure) the queue with the wild POKeMON's appear moved to the front (it is out from the first frame)
function M.reorder(queue)
  for i, e in ipairs(queue or {}) do
    if e.t == "appear" and e.side == 2 then
      if i > 1 then table.remove(queue, i); table.insert(queue, 1, e) end
      return true
    end
  end
  return false
end

local function place(self, m)
  local a = m and self.actors and self.actors[m]
  if not a then return nil end
  return { x = a.x or 0, y = a.y or 0, z = a.z or 0, h = a.height }
end

function M.install()
  if M._done then return end
  M._done = true
  local X17 = require("src.xd.Xd17Battle")
  local oT = X17.target
  X17.target = function(self, ...)
    if M.ON and self and self.xdWild and self.xd43t0 and not self.xd43done then
      local wild = place(self, self.b and self.b.sides[2].active[1])
      local mine = place(self, self.b and self.b.sides[1].active[1])
      if M.MEASURED then -- xd44s: Dolphin RAM's camera, in the game's world (Xd40Bfx's world turn)
        M.stats.shots = M.stats.shots + 1
        local okY, yaw = pcall(require("src.xd.Xd40Bfx").worldYaw)
        local fr = M.frameOf(wild, mine)
        if fr and not M.loggedFrame then M.loggedFrame = true; M.stats.frame = fr end
        return M.measuredShot((self.t or 0) - self.xd43t0, okY and yaw or nil, fr, wild) -- xd46s: + wild (M.REL46)
      end
      if wild and mine then M.stats.shots = M.stats.shots + 1; return M.shot(wild, mine, (self.t or 0) - self.xd43t0) end
    end
    return oT(self, ...)
  end
end

-- xd47s: THE WILD POKeMON'S INTRO POSE. FROM DATA: event 0x9F's sequence (archive 1644 wzx_noeffect_kime) has head
-- kind = 1 (kit probe tools43/seq9f.lua on the cache's colosseum_fx1 seqs), and a sequence's head kind is the battler
-- motion it plays (SeqPlayer1: the head's first word, Colosseum's 0x801DC620 / 0x801DD100; XD's own player not
-- re-read). GLIGAR's .pkx motion row 1 = clip 1 (timing 336 / 460 / 480 half frames); row 0 (idle) = clip 0. The port
-- left the battler on idle (front-on, upright); Dolphin spb3 f150 shows the flying, side-on pose. The motion runs once,
-- then BattleApp.stepActor puts the idle back. M.KIME47 = false: idle as before.
M.KIME47 = true
-- (pure) the motion a sequence def plays (its head kind), nil when none
function M.kimeKind(def) local k = def and def.kind; return (type(k) == "number" and k > 0) and k or nil end
function M.kimeMotion(self, a)
  if not (M.KIME47 and a and a.info) then return false end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local X18 = require("src.xd.Xd18Battle")
  local id = X18.eventArchive(self.f, M.EVENT)
  local D = id and SP.data and SP.data(self.f)
  local kind = M.kimeKind(D and D.seqs and D.seqs[id])
  if not kind then return false end
  local BA = require("src.colosseum.battle.BattleApp")
  local FA = require("src.colosseum.field.FieldActor")
  local idx, mr = BA.motionClip(a.info, kind)
  local clip = idx and FA.clip(a.m, idx)
  if not clip then return false end
  a.clip, a.clipIx, a.frame, a.motion, a.once = clip, idx, 0, "kime47", true
  local mark = mr and mr.t and (mr.t[2] or mr.t[1])
  a.mark = mark and mark / 2 or (clip.frames / 2)
  a.len = clip.frames or 30
  M.stats.kime47 = (M.stats.kime47 or 0) + 1
  M.stats.kimeClip47 = idx
  return true
end

-- XdBattle.new: a wild battle's intro
function M.apply(self)
  if not (M.ON and self and self.xdWild) then return false end
  M.reorder(self.queue)
  M.install()
  M.stats.applied = M.stats.applied + 1
  local oNext = self.next
  self.next = function(s, ...)
    local r = oNext(s, ...)
    local e = s.cur
    if e and e.t == "appear" and e.side == 2 and not s.xd43t0 then
      s.xd43t0 = s.t or 0
      local X18 = require("src.xd.Xd18Battle")
      for _, m in ipairs(s.b.sides[2].active) do
        local a = s.actors and s.actors[m]
        if a and X18.playEvent(s, M.EVENT, a) then M.stats.events = M.stats.events + 1 end
        if a then pcall(M.kimeMotion, s, a) end -- xd47s: event 0x9F's motion (its head kind) on the battler
      end
    elseif e and ((e.t == "appear" and e.side == 1) or e.t == "command") then
      s.xd43done = true
      if e.t == "command" then s.xd43cmd = true end
    end
    return r
  end
  return true
end

return M
