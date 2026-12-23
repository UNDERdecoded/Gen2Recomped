-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLERS' PLACES AS THE GAME SETS THEM (fx round 4) - OPT-IN (M.ON = false): the battle's layout is the
-- battle owner's (BattleApp.MON_X / MON_Z / TRAINER_Z, reconstructed 22 / 36 / 78); this module is the
-- proposal, ready for the owner to switch on. From start.dol 0x801C3430 (loop 0x801C371C over the four
-- battle rows at 0x80466DE8: +0x00 trainer, +0x04 / +0x08 POKeMON, +0x0C count, +0x0E side flag, +0x0F a
-- signed slot sign):
--   * the spacing s by the BIGGEST size class of every battler (0x801DAC24): class <= -1 -> 0.875, 0 -> 1,
--     1 -> 1.4, 2 -> 1.8, 3 -> 2.75 (the battle spreads out for big POKeMON); the STAGE's model sets are
--     scaled by the same class: 1 -> 1.1, 2 -> 1.2, 3 -> 1.4, else 1 (0x800E407C on every set);
--   * game axes: a side-flag row (the foe) at x = -40 s, its trainer at -65 s, turned +90 degrees; the
--     other at +40 s / +65 s, turned -90; base z = -30 s x the sign byte; ONE POKeMON: it at z = base, its
--     trainer at base - 8 s; TWO: the trainer at base, the POKeMON at base -+ 30 s (+0x04 / +0x08; the order
--     flips with the side flag).
-- The port's battle is the game's turned by RotY(-90) (fx round 3, battle/fx/CamAxes3): game x -> port z,
-- game z -> port -x. So port: POKeMON at z = +-40 s and x = 0 (singles) or -+30 s (doubles: the same signs
-- BattleApp uses), trainers at z = +-65 s and x = 8 s (singles) / 0 (doubles). BattleApp puts a single
-- POKeMON 22 units off the centre line, every POKeMON 36 from the middle and trainers at 78, whatever the
-- size class.

local M = {}
M.ON = false
M.ON = true -- story54: switched on by the battle layout's owner (STORY r54, bn54c: each trainer just behind-left of his POKeMON in the send-out shots, as Dolphin; 0x801C3430)
M.SPACING = { [-2] = 0.875, [-1] = 0.875, [0] = 1, [1] = 1.4, [2] = 1.8, [3] = 2.75 }
M.STAGE = { [1] = 1.1, [2] = 1.2, [3] = 1.4 }
M.stats = { applied = 0 }
-- xd35: XD's own layout (0x801A2C.. reads its class with r13 - 0x47A0): spacing r2 - 0x5BA0 .. - 0x5B90 = 0.875 (<= -1) / 1.4 / 1.8 /
-- 2.4 (class 3; Colosseum 2.75) / 1 (else); POKeMON +-40 s, trainers +-65 s, base -30 s x the sign, ONE POKeMON: its trainer at
-- base - 12.5 s (r2 - 0x5B7C; Colosseum 8 s), two at +-30 s; no stage scale table (XD's start.dol holds no 1.1 / 1.2 / 1.4 row).
-- Matters from XD cache 27 on (real size classes; 26 had class 0 for every model).
M.XD = { SPACING = { [-2] = 0.875, [-1] = 0.875, [0] = 1, [1] = 1.4, [2] = 1.8, [3] = 2.4 }, STAGE = {}, TRAINER_DZ = 12.5 }
M.XD.TRAINER_DZ = -12.5 -- xd40b5: XD's world is the port's by RotY(+90) (Xd39Krane / Xd40Bfx: port x = game z), not Colosseum's -90: the singles trainer's 12.5 s side step lands at port -x (MEASURED by eye, Dolphin sn9 f229..289: the snatch shot's fixed camera has NAPS just right of the target; with +x he was at the frame's edge)

-- the spacing and stage scale for the biggest size class present
function M.scales(classes, prof)
  local SP, STG = (prof or M).SPACING, (prof or M).STAGE -- xd35: XD's profile
  local big = nil
  for _, c in ipairs(classes or {}) do if c and (big == nil or c > big) then big = c end end
  big = big or 0
  local s = SP[big] or (big < -2 and 0.875) or 1
  return s, STG[big] or 1, big
end

-- the places in the port's axes: side 1 = the player's (port +z), side 2 = the foe's; n POKeMON on the side,
-- i = the slot (1 / 2), sign = the row's slot-sign byte (0 for one trainer a side)
function M.monPlace(side, n, i, s, sign)
  local base = -30 * s * (sign or 0)               -- game z
  local gz = base
  if n >= 2 then
    if side == 2 then gz = base + (i == 1 and -30 or 30) * s     -- side flag set: +0x04 at base - 30 s
    else gz = base + (i == 1 and 30 or -30) * s end              -- else +0x08 at base - 30 s
  end
  local gx = (side == 2 and -40 or 40) * s
  return -gz, gx                                   -- port x = -game z, port z = game x
end
function M.trainerPlace(side, n, s, sign, dz)
  local base = -30 * s * (sign or 0)
  local gz = n == 1 and (base - (dz or 8) * s) or base -- xd35: dz (XD 12.5)
  local gx = (side == 2 and -65 or 65) * s
  return -gz, gx
end

local function sizeOf(a) return a and a.info and a.info.size or 0 end

function M.apply(app)
  if not (M.ON and app and app.b and app.b.sides) then return end
  local classes = {}
  for k = 1, 2 do for _, m in ipairs(app.b.sides[k].active or {}) do classes[#classes + 1] = sizeOf(app.actors and app.actors[m]) end end
  local prof = app.xd17 and M.XD or nil -- xd35: an XD battle takes XD's layout
  local s, st = M.scales(classes, prof)
  app.fx4layout = { s = s, stage = st }
  for k = 1, 2 do
    local act = app.b.sides[k].active or {}
    local n = #act
    for i, m in ipairs(act) do
      local a = app.actors and app.actors[m]
      if a then a.x, a.z = M.monPlace(k, n, i, s, 0) end
    end
    local t = app.trainers and app.trainers[k]
    if t then t.x, t.z = M.trainerPlace(k, math.max(1, n), s, 0, prof and prof.TRAINER_DZ) end
  end
  M.coopPlaces(app, s) -- story55
  M.stats.applied = M.stats.applied + 1
end

-- story55: two trainers on the player's side (online co-op, ColoCoopBattle: trainers[1] = this machine's player,
-- trainers[3] = the other): 0x801C3430's per-row places - each trainer's row holds ONE POKeMON, the rows' sign bytes
-- -1 / +1 put each POKeMON at -+ 30 s across and its trainer 65 s out, 8 s aside of it (the host's row = slot 1, as the POKeMON)
function M.coopPlaces(app, s)
  local t3 = app.trainers and app.trainers[3]
  if not (t3 and app.coop and app.trainers[1]) then return false end
  local n = #(app.b.sides[1].active or {})
  if n < 2 then return false end
  local meSlot = app.coop.me == 1 and 1 or 2
  local function place(t, slot)
    local x, z = M.trainerPlace(1, 1, s, slot == 1 and -1 or 1)
    t.x, t.z = x, z
  end
  place(app.trainers[1], meSlot)
  place(t3, 3 - meSlot)
  M.stats.coop = (M.stats.coop or 0) + 1
  return true
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxLayout4 then return end
  BA._fxLayout4 = true
  local oUpdate = BA.update
  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    if M.ON then pcall(M.apply, self) end
    return r
  end
  local oDraw3d = BA.draw3d
  function BA:draw3d(L, ...)
    local lay = M.ON and self.fx4layout
    local st = self.stage
    if lay and st and lay.stage ~= 1 and not st._fx4scaled then
      -- the stage's model sets scaled with the size class (0x800E407C)
      st._fx4scaled = true
      local od = st.draw
      st.draw = function(me, vp, opts, ...)
        local k = (M.ON and self.fx4layout and self.fx4layout.stage) or 1
        if k ~= 1 then
          local MM = require("src.colosseum.render.ModelMesh")
          local S = { k, 0, 0, 0, 0, k, 0, 0, 0, 0, k, 0, 0, 0, 0, 1 }
          vp = MM.mul4(vp, S)
          if opts and opts.view then local o = {}; for kk, v in pairs(opts) do o[kk] = v end; o.view = MM.mul4(opts.view, S); opts = o end
        end
        return od(me, vp, opts, ...)
      end
    end
    return oDraw3d(self, L, ...)
  end
end

return M
