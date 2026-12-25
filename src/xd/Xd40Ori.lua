-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD PARTICLE GENERATORS ON A JOINT, TURNED WITH IT (-- xd40b7, XD BATTLE-FX round 7). FLAMETHROWER's bank x325
-- emits along the generator's local +Y (row 1: axis 0,1,0, speed 16 + 2 r): drawn turned with the battler's yaw
-- only, the port's flame stood straight UP from SALAMENCE's mouth; Dolphin (bfx5 frames mvS1r 107) shows it
-- leaving the mouth forward toward the target. Here a battle sequence's particle record that sits on a battler's
-- joint (role 1 / 2, joint >= 0) is drawn in that joint's world frame (the posed skeleton's rotation, columns
-- normalised, then the battler's yaw). RECONSTRUCTED: the 3.2 record start (0x801DAD20 ..) is not traced for this;
-- M.ON = false restores the yaw-only draw. XD battles only (app.xd17).

local M = {}
M.ON = true
do local e = os.getenv and os.getenv("XD40ORI"); if e == "0" then M.ON = false end end -- kit A/B only
M.SKIP_BANKS = { "/x145%." } -- the Shadow aura's flames rise in the world (Dolphin b224i): never turned with a joint
M.stats = { turned = 0, skipped = 0 }
-- xd40b12, FROM CODE (the type-3 record start 0x801DB490): the record's constraint byte (rec +0x11 = the file's role)
-- picks what the generator takes from the joint (0x8012CFB0, then the jump table 0x80412D48 sets the rest from the
-- battler: 0x8012CC18 place, 0x8012CB38 turn, 0x8012C998 scale): 1 place, 2 turn, 3 scale, 4 place + turn, 5 turn +
-- scale, 6 place + scale, 7 all (Place2's rule). The per-frame follow (0x801DAD20) copies only the joint's place + the
-- size factor. So the joint's TURN applies only to roles 2 / 4 / 5 / 7; the others keep the battler's turn (yaw).
M.ROLE12 = true
do local e = os.getenv and os.getenv("XD12ROLE"); if e == "0" then M.ROLE12 = false end end -- kit A/B only
M.ROT_ROLES = { [2] = true, [4] = true, [5] = true, [7] = true }

local function norm(x, y, z) local l = math.sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 0, 0 end; return x / l, y / l, z / l end

-- the 3x3 world rotation of joint j of actor a ({ {r11,r12,r13}, ... } rows), or nil
function M.jointRot(a, j)
  local sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not (sk and j and j >= 0 and j < (sk.n or 0)) then return nil end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  local w = sk.world and sk.world[j + 1]
  if not w then return nil end
  -- columns of the joint matrix (row-major 3 x 4: w[1..3], w[5..7], w[9..11]), normalised (the skeleton's scale out)
  local c1x, c1y, c1z = norm(w[1], w[5], w[9])
  local c2x, c2y, c2z = norm(w[2], w[6], w[10])
  local c3x, c3y, c3z = norm(w[3], w[7], w[11])
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  local function yaw(x, y, z) return c * x + s * z, y, -s * x + c * z end
  local a1x, a1y, a1z = yaw(c1x, c1y, c1z)
  local a2x, a2y, a2z = yaw(c2x, c2y, c2z)
  local a3x, a3y, a3z = yaw(c3x, c3y, c3z)
  return { { a1x, a2x, a3x }, { a1y, a2y, a3y }, { a1z, a2z, a3z } }
end

-- the rotation for a record's system, or nil (keep the yaw-only draw)
function M.matrix(app, s, r)
  if not (M.ON and app and app.xd17 and s and r) then return nil end
  if (r.role or 0) == 0 or r.joint == 0x10 or not (s.row and s.row.j) then return nil end
  if M.ROLE12 ~= false and not M.ROT_ROLES[r.role] then M.stats.posOnly = (M.stats.posOnly or 0) + 1; return nil end -- xd40b12: FROM CODE the role's mask decides (0x801DB490); FLAMETHROWER x325 is role 1 = the joint's place only, turned with the battler
  local j = s.row.j[r.joint or 0] -- the record's joint SLOT -> the motion row's joint word (SeqPlayer1.anchorOf's rule)
  if not (j and j >= 0) then return nil end
  for _, pat in ipairs(M.SKIP_BANKS) do if tostring(r.bank or ""):find(pat) then M.stats.skipped = M.stats.skipped + 1; return nil end end
  local R = M.jointRot(s.a, j)
  if R then M.stats.turned = M.stats.turned + 1 end
  return R
end

return M
