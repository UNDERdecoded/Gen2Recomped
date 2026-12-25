-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PROCEDURAL SHOTS IN THE PORT'S AXES (fx round 6). battle/BattleCam36 ported 0x801D30BC's procedural
-- branch with the game's numbers; two of its steps read WORLD axes, which battle/fx/CamAxes3 (round 3: the
-- port's battle is the game's turned by RotY(-90)) did not cover:
--   * the shot kind 1 (0x801D349C's case 1): a truck along the game's world X at world yaw 0 - the eye at
--     base + (0, h, d) then moved +-10 and +-f29 along X. In the port the same move is that eye offset turned
--     by CamAxes3.R_YAW about the base (game +x = port +z).
--   * the mode bit for sequence flag 0x400000 (0x801D3318): the battler's world Z (the game's SLOT axis) < 0 ->
--     mode 4, else 8. The game's z is the port's -x (CamAxes3), so the test reads -x.
--   * THE MODEL BOX the shot frames (handler +0x24 character +0x4C): measured ONCE when the battler's handler
--     is made (0x801DD45C -> 0x800EB268): the character set to its first kind-0 motion row (0x801DF160, the
--     idle), frame 0, the box reset (0x80191460) and grown from every drawn vertex (the display-list walk
--     0x800E9E34 with 0x800EB414 / 0x800EB464 -> 0x80191358). Round 39 (battle/Box39) re-measured it at the
--     CURRENT frame of each shot from the skinned vertices. RECONSTRUCTED (the measured game framing, not a
--     read rule): the port's skinned box is about half the size the game frames with (Dolphin: LUDICOLO's
--     procedural shots show it at ~25-30 % of the view height; with the port's box the code's fov range
--     0x801D44C4 cannot go below ~42 %). A box built from the bind-space vertices transformed by their
--     single joint's world matrix WITHOUT the inverse bind (0x800EAFE4's single-weight branch when the
--     skeleton-root matrix 0x80197A64 is null) reproduces the measured size for LUDICOLO (32.6 vs ~31 units)
--     and WES - used here, measured at the idle's frame 0 as the game does, until the real box can be read
--     from the game's memory.

local M = {}
M.OFF = false
M.stats = { kind1 = 0, slotTests = 0 }
M.SLOTZ13 = os.getenv("SLOTZ13") ~= "0" -- cbfx13: h.slotZ by CamAxes3.yaw() (see M.slotZ)
-- cbfx13: FROM RAM (cbfx12: ESPEON at game z +26.25 stands at port x +25): port x = sin(yaw) x game z, so the game's z
-- = port x x sin(CamAxes3.yaw()) (+x under Colosseum's +90; -x under the old -90). SLOTZ13=0 = the old -pos[1].
function M.slotZ(pos)
  if M.SLOTZ13 then return pos[1] * (math.sin(require("src.colosseum.battle.fx.CamAxes3").yaw()) >= 0 and 1 or -1) end
  return -pos[1]
end

local function has(v, b) return math.floor((v or 0) / b) % 2 == 1 end

local function turnAbout(p, base, yaw)
  local c, s = math.cos(yaw), math.sin(yaw)
  local x, z = p[1] - base[1], p[3] - base[3]
  return { base[1] + c * x + s * z, p[2], base[3] - s * x + c * z }
end

M.GAME_BOX = true

-- the box as measured at the idle's frame 0 (see above); cached per actor and model
function M.gameBox(a)
  local mesh = a and a.m and a.m.mesh
  local skin = mesh and mesh.skin
  if not (skin and skin.basePtr and skin.skinPtr and skin.skeleton) then return nil end
  if a._fx6box and a._fx6boxM == a.m then return a._fx6box end
  local BA = require("src.colosseum.battle.BattleApp")
  local FA = require("src.colosseum.field.FieldActor")
  local idx = BA.motionClip and BA.motionClip(a.info, 0)
  local clip = idx and FA.clip(a.m, idx) or a.clip
  local sk = skin.skeleton
  local ffi = require("ffi")
  sk:pose(clip, 0)
  local pal, world, palette = sk.pal, sk.world, sk.palette
  local bf, sp = ffi.cast("float*", skin.basePtr), skin.skinPtr
  local mn1, mn2, mn3, mx1, mx2, mx3 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  for v = 0, skin.n - 1, 2 do
    local fo, so = v * 7, v * 8
    local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
    local px, py, pz = 0, 0, 0
    if sp[so + 4] >= 255 then
      local w = world[palette[sp[so] + 1]]
      if w then
        px = w[1] * x + w[2] * y + w[3] * z + w[4]
        py = w[5] * x + w[6] * y + w[7] * z + w[8]
        pz = w[9] * x + w[10] * y + w[11] * z + w[12]
      end
    else
      for k = 0, 3 do
        local wt = sp[so + 4 + k]
        if wt > 0 then
          local b, f = sp[so + k] * 12, wt / 255
          px = px + f * (pal[b + 1] * x + pal[b + 2] * y + pal[b + 3] * z + pal[b + 4])
          py = py + f * (pal[b + 5] * x + pal[b + 6] * y + pal[b + 7] * z + pal[b + 8])
          pz = pz + f * (pal[b + 9] * x + pal[b + 10] * y + pal[b + 11] * z + pal[b + 12])
        end
      end
    end
    if px < mn1 then mn1 = px end; if px > mx1 then mx1 = px end
    if py < mn2 then mn2 = py end; if py > mx2 then mx2 = py end
    if pz < mn3 then mn3 = pz end; if pz > mx3 then mx3 = pz end
  end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  if mn1 > mx1 then return nil end
  a._fx6box, a._fx6boxM = { min = { mn1, mn2, mn3 }, max = { mx1, mx2, mx3 } }, a.m
  M.stats.boxes = (M.stats.boxes or 0) + 1
  return a._fx6box
end

function M.install()
  do -- the shot's box (Box39.posedBox is what Cam36Battle.handler asks, whatever the install order)
    local B = require("src.colosseum.battle.Box39")
    if not B._fx6 then
      B._fx6 = true
      local oPosed = B.posedBox
      B.posedBox = function(a, ...)
        if M.GAME_BOX and not M.OFF then
          local ok, box = pcall(M.gameBox, a)
          if ok and box then return box end
        end
        return oPosed(a, ...)
      end
    end
    require("src.colosseum.battle.Box39").install()
  end
  local Cam = require("src.colosseum.battle.BattleCam36")
  if Cam._fx6shot then return end
  Cam._fx6shot = true
  local oMove = Cam.move
  function Cam.move(cam, K, S, kind, frames, far, ...)
    local r = oMove(cam, K, S, kind, frames, far, ...)
    if kind == 1 and not M.OFF and not require("src.colosseum.battle.fx.CamAxes3").OFF then
      local R = require("src.colosseum.battle.fx.CamAxes3").yaw() -- cbfx12: Colosseum's turn (CBFX12_AXIS); was .R_YAW
      local b = cam.base
      cam.eye = turnAbout(cam.eye, b, R)
      local tw = cam.tw and cam.tw.eye
      if tw then tw.from = turnAbout(tw.from, b, R); tw.to = turnAbout(tw.to, b, R) end
      M.stats.kind1 = M.stats.kind1 + 1
    end
    return r
  end
  -- the 0x400000 test reads h.slotZ (BattleCam36): the game's z = the port's -x
  -- cbfx13: h.slotZ = M.slotZ (top of the file)
  local oShot = Cam.shot
  function Cam.shot(D, cam, h, seq, ...)
    if not M.OFF and h and h.pos then h.slotZ = M.slotZ(h.pos); M.stats.slotTests = M.stats.slotTests + 1 end -- cbfx13: was -h.pos[1]
    return oShot(D, cam, h, seq, ...)
  end
end

return M
