-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b19: XD's SEND-OUT OPEN (the ball's burst at the thrower) and its camera. No game data here.
--
-- MEASURED (Dolphin RAM, battle 224 from the opening state, mid-open of the player's EEVEE ball; the camera
-- object at r13-0x7970 = 0x80475580, the code-built shot's sequence at r13-0x4790):
--   * the running sequence is wzx_monsterball_open (head flags 0x4000) and its handler (seq +0x24) is the
--     THROWING TRAINER's (model at game (-117, 0, -22.5), turn +pi/2), not the POKeMON's (-72, 0, 0). The port
--     ran OPEN on the POKeMON (Colosseum's order, fx/SendOut9), so its camera framed the empty field and its
--     burst (record 3 rides record 2, joint slot 16 of the battler) sat 26 units in front of the POKeMON at
--     height 21, off-screen. Dolphin 520..534 (frames r19d): the ball rises from the trainer's hand, the burst
--     opens beside his head, the camera close on him.
--   * camera base (cam +0x194) = (-117.94, 6.37, -22.4) = handler position + (-0.94, 6.37, 0.10);
--     turn (cam +0x1A0) = the handler's; camera mode byte (cam +3) = 0x04 = the world-z mirror.
-- FROM CODE 0x801A6EA8 (the shot start for a sequence with a camera DAT):
--   * head flag 0x4000 (0x801A7138): pos += 0.5 x (box min + box max) (0x801A14E8 -> 0x800B359C / 0x800B35E4,
--     the 0.5 at r2-0x5A20) - the battler's bound box centre;
--   * r29 = handler +0x55 != 0 and head flag 0x80 clear (0x801A6FEC) -> mode 4 (0x801A71DC -> 0x80196A74):
--     0x80198FB8 multiplies the turned eye / target / up z by -1 (r2-0x5C40) before adding the base.
--     +0x55 is 1 on the PLAYER's handlers (RAM, both battles; Xd40Cam.handler's note). XD's world is the
--     port's by RotY(+90) (game z -> port x), so the mirror is the port's x about the base.
--   * the height offset at 0x801A71AC (head byte +0xE == 2 and handler +0x54 & 1 -> y += the model's root
--     joint translation y, only when the model flag 0x20000 is set: 0x800F995C / 0x800F9F9C) is NOT ported:
--     every battle handler's model in the RAM reads (sim battle mv0 + r19f/r19h, battle 224 r19o) has 0x20000
--     clear and +0x54 = 0, so the offset is 0.
-- NOT this path (RAM): a move's camera (player HYPER BEAM r19h, foe SLUDGE BOMB r19f) runs with mode byte 0 -
-- no mirror - so Xd17Battle.MIRROR_FAR stays false for moves.
-- Off: XD19OPEN=0 (OPEN on the POKeMON again, no box centre / mirror).

local M = {}
M.ON = not (os.getenv and os.getenv("XD19OPEN") == "0")
M.stats = { trainerOpens = 0, cams = 0, mirrored = 0 }

local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end

function M.install()
  if M._installed then return end
  M._installed = true
  local S9 = require("src.colosseum.battle.fx.SendOut9")
  local oBuild, oStage = S9.build, S9.onStage
  function S9.build(self, mons, tr, ballRowFor)
    if M.THROW21 and self and self.xd17 and ballRowFor then local o21 = ballRowFor; ballRowFor = function(app, m) return M.withThrow(app, o21(app, m)) end end -- xd40b21
    local list = oBuild(self, mons, tr, ballRowFor)
    if M.ON and self and self.xd17 and tr and not tr.hidden then
      local side = (self.trainers and self.trainers[1] == tr) and 1 or 2
      for _, so in ipairs(list or {}) do
        for _, st in ipairs(so.stages or {}) do
          if st.open9 and st.a ~= tr then st.monA19 = st.a; st.a = tr; st.other = st.other or st.monA19; st.open19 = side; M.stats.trainerOpens = M.stats.trainerOpens + 1 end
        end
      end
    end
    return list
  end
  function S9.onStage(self, so, st, s)
    if st and st.open19 and s then s.open19 = st.open19 end
    if oStage then return oStage(self, so, st, s) end
  end
  M.installJ16() -- xd40b20
  pcall(function() require("src.xd.Xd40Go").install() end) -- xd40b22: the THROW's code-built shot, the line at the throw, the boxes from OUT (Xd40Go)
  pcall(function() require("src.xd.Xd40Turn").install() end) -- xd40b25: the recall line, the party page's held shot, the stat line with its flames (Xd40Turn)
  pcall(function() require("src.xd.Xd40Text").install() end) -- xd40b26: battle lines printed whole, the switch's "Go!" line at its throw (Xd40Text)
end

-- xd40b21: THE SEND-OUT THROW. FROM CODE (start.dol in Dolphin RAM r19o, kit xd/bfx12 tmp/r21): the ball rows' getter
--   0x8015E808 (0x40-byte rows at 0x80404F38) has one accessor per word; the +0x14 one (0x8015EDDC) is called by
--   0x801FD6AC(?, mon, phase) - XD's 0x801FBC20: the POKeMON's ball (0x8020489C -> 0x801495B4) -> row +0x14 -> phase 0
--   starts that event on the trainer (0x801D0298(handler, ev, 4, 0)), later phases wait - called from the intro
--   (0x8020B364 / 0x8020B4BC / 0x8020B528 / 0x8020B698) and the switch (0x8021B3C8 ..); OPEN (+0x08) and OUT (+0x0C)
--   come after from 0x80206818 / 0x80206824. Row 4 (POKe BALL): throw = event 107 = wzx_throw_monster (head kind 1 =
--   the throw motion). The port's ball row for XD (SnagFx1.ballRowFor's fallback: no Colosseum Front1 ball doc) had
--   open / out only, so no THROW stage: the trainer's throw clip (Battle20's appear) ran under the OPEN shot - the
--   trainer side-on / from behind mid-throw where Dolphin shows him standing, facing the camera, the ball rising
--   (bfx1 frames/b224g: throw shot 536..556, OPEN shot from 560). Here the XD row (Xd18Cmd.balls, the row whose
--   OPEN event's archive is the port row's open) adds the THROW. Off: XD21THROW=0.
M.THROW21 = not (os.getenv and os.getenv("XD21THROW") == "0")
M.stats.throw21 = 0
function M.withThrow(app, row)
  if not (M.THROW21 and row and row.open and not row.throw and app and app.f) then return row end
  local okB, doc = pcall(function() return require("src.xd.Xd18Cmd").load(app.f.cache) end)
  local balls = okB and doc and doc.balls
  if type(balls) ~= "table" then return row end
  local X18 = require("src.xd.Xd18Battle")
  for i = 0, 12 do
    local r = balls[i]
    if r and r.open and r.throw and X18.eventArchive(app.f, r.open) == row.open then
      local id = X18.eventArchive(app.f, r.throw)
      if not id then return row end
      local out = {}
      for k, v in pairs(row) do out[k] = v end
      out.throw = id
      M.stats.throw21 = M.stats.throw21 + 1
      return out
    end
  end
  return row
end

-- xd40b20: JOINT SLOT 0x10 = THE BOX-CENTRE JOINT. FROM CODE (start.dol in Dolphin RAM r19o, kit xd/bfx12 tmp/r20):
--   0x801D48B4(handler, slot): slot 0x10 -> 0x800F9414(model) (else the motion row's joint word +0x4C + 4 slot);
--   0x800F9414: model flag 0x10000 clear -> allocates a jobj (0x8024EF30), adds it under the model's root (the root's
--   child when flag 0x20000), sets 0x10000 and calls 0x800F9544 once; returns the joint count - 1 = the new joint.
--   0x800F9544: the new joint's translation = 0x800EFBE8(0.5 at r2 - 0x6918, box min, box max) on 0x801A14E8 (r9 = 1:
--   the model's box) - the BOX CENTRE, set once and kept (flag 0x10000 stays on).
-- MEASURED (RAM r19o, battle 224 mid-open): MICHAEL's appended joint 0x8099A240 t (-0.12, 6.24, -0.89), world
--   (-117.89, 6.24, -22.38); the open's ball path (record 2, role 1, slot 0x10; end key T 0, 8.8, 25.7) -> the ball
--   at ~y 15 (RAM vecs near (-91.7, 14.5..15, -22)). The port put slot 0x10 at the root + 12 (SeqPlayer1.HEIGHT):
--   anchor y 21 - the ball and burst ~6 units high, above the OPEN shot's view.
-- RECONSTRUCTED: the box (XD's per-frame "bound_box", xd_box66 a V34 candidate) falls back to the model record's
--   static bmin / bmax (Xd60Catch's rule), then the joint box; taken at the first use and kept per actor, as the game.
-- Xd60Catch's box steps (JOINT16_61) and rider particles keep their own paths. Off: XD20J16=0 (and XD20BOX=0: the
-- camera base's box back to animBox / jointBox only).
M.J16 = not (os.getenv and os.getenv("XD20J16") == "0")
M.BOX20 = not (os.getenv and os.getenv("XD20BOX") == "0")
M.stats.j16 = 0
-- the box (model space, min / max) for slot 0x10 and the 0x4000 camera base
function M.boxOf(self, a)
  local XC = require("src.xd.Xd40Cam")
  local okA, b = pcall(XC.animBox, self, a)
  if okA and b and b.min and b.max then return b end
  if M.BOX20 then
    local rec = a and a.m and a.m.rec
    if rec and rec.bmin and rec.bmax then return { min = rec.bmin, max = rec.bmax } end
  end
  local okJ, jb = pcall(XC.jointBox, a)
  if okJ and jb and jb.min and jb.max then return jb end
  return nil
end
local function turned(a, cx, cy, cz)
  local sc = a.scale or 1
  local yaw = math.rad(a.facing or 0)
  local c, s = math.cos(yaw), math.sin(yaw)
  return (cx * c + cz * s) * sc, cy * sc, (-cx * s + cz * c) * sc
end
-- (for SeqPlayer1.anchorOf) slot 0x10's place in the port's world, or nil
function M.joint16(app, s, r)
  if not (M.J16 and app and app.xd17 and s and s.a and r and r.joint == 0x10 and (r.role or 0) ~= 0) then return nil end
  if r.type == 3 and (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0 then return nil end -- a rider: its anchor scene's point (Xd40Bfx PATH_RIDE)
  local okC, C = pcall(require, "src.xd.Xd60Catch")
  if okC and type(C) == "table" and C.ON and C.JOINT16_61 and C.isBoxStep and C.isBoxStep(s.def) then return nil end -- xdcatch2's box steps
  local a = s.a
  local k = a._j16b20
  if not k then
    local b = M.boxOf(app, a)
    if not b then return nil end
    k = { (b.min[1] + b.max[1]) * 0.5, (b.min[2] + b.max[2]) * 0.5, (b.min[3] + b.max[3]) * 0.5 }
    a._j16b20 = k -- set once (0x800F9414's flag 0x10000)
  end
  local dx, dy, dz = turned(a, k[1], k[2], k[3])
  M.stats.j16 = M.stats.j16 + 1
  return (a.x or 0) + dx, (a.y or 0) + dy, (a.z or 0) + dz
end
function M.installJ16()
  if M._j16 then return end
  M._j16 = true
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oAnchor = SP.anchorOf
  SP.anchorOf = function(app, s, r, ...)
    local ok, x, y, z = pcall(M.joint16, app, s, r)
    if ok and x then return x, y, z end
    return oAnchor(app, s, r, ...)
  end
  local okB, B = pcall(require, "src.xd.Xd40Bfx")
  if okB and type(B) == "table" and B.pathPoint then -- Xd40Bfx's riders pass the anchorOf it captured at its install (inside this wrapper)
    local oPath = B.pathPoint
    B.pathPoint = function(app, s, pth, anchorFn, ...)
      if M.J16 and pth and pth.r and pth.r.joint == 0x10 then anchorFn = SP.anchorOf end
      return oPath(app, s, pth, anchorFn, ...)
    end
  end
end

-- the battler's box centre in the port's world axes (offset from its position), or 0
function M.boxCentre(self, a)
  local XC = require("src.xd.Xd40Cam")
  local okB, b = pcall(function() return (M.BOX20 and M.boxOf(self, a)) or XC.animBox(self, a) or XC.jointBox(a) end) -- xd40b20: + the record's static box before the joint box
  if not (okB and b and b.min and b.max) then return 0, 0, 0 end
  local cx, cy, cz = (b.min[1] + b.max[1]) * 0.5, (b.min[2] + b.max[2]) * 0.5, (b.min[3] + b.max[3]) * 0.5
  local sc = a.scale or 1
  local yaw = math.rad(a.facing or 0)
  local c, s = math.cos(yaw), math.sin(yaw)
  return (cx * c + cz * s) * sc, cy * sc, (-cx * s + cz * c) * sc
end

-- for Xd17Battle.target: the base offset (port world) and the x mirror (-1 / 1) of a battler-placed shot
function M.camAdjust(self, s)
  if not (M.ON and s and s.open19) then return 0, 0, 0, 1 end
  local flags = (s.def and s.def.flags) or 0
  local ox, oy, oz = 0, 0, 0
  if has(flags, 0x4000) then ox, oy, oz = M.boxCentre(self, s.a) end
  local mir = 1
  if s.open19 == 1 and not has(flags, 0x80) then mir = -1; M.stats.mirrored = M.stats.mirrored + 1 end
  M.stats.cams = M.stats.cams + 1
  return ox, oy, oz, mir
end

return M
