-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD's TYPE-6 PARTICLES ARE RIBBONS (-- xd40b8, XD BATTLE-FX round 8). PSYCHIC's rings (bank x528 rows 5 / 6 / 12 / 13)
-- drew as small squares (Xd18Ptcl's RECONSTRUCTED "sprite"). FROM CODE (start.dol, read in a Dolphin RAM image):
--   * the class (ctor 0x8013831C, vtable 0x803FC350) builds its geometry as GX_TRIANGLESTRIP (0x98 passed to the base
--     0x80135B28) with TWO vertices per particle (0x80137E94: a dead particle's pair is cleared) - one strip through
--     the generator's particles in their slot order: a ribbon, not a quad per particle.
--   * the spawn (0x8013803C): the particle's WIDTH VECTOR +0x34 = desc +0x20..0x28 x (desc +0x2C + r x desc +0x30) x 10
--     (r2 - 0x62D0); r = the particle's place in the frame's emission when desc flag 0x02000000 is set, else random.
--   * each frame (0x801383FC): A = the node's place + its turn x (the particle's place x the node's scale), W = its turn
--     x (the width vector x the node's scale); flag 0x4000: A -= W x 0.5 (r2 - 0x62CC); the pair = A, A + W. Colour =
--     colour curve desc +0x08 (bytes 0x80 = 1.0) x the node's colour, alpha = curve desc +0x10 x the node's x 255;
--     flag 0x40000: a second colour from desc +0x0C (vertex word +0x2C).
-- RECONSTRUCTED: the second colour on the pair's second vertex; texture coordinates (u along the ribbon, v across);
-- additive blend; "the node" = the emitting node instance (p +0x20 not identified); the points stay where they were
-- emitted (the port's leaves live detached), only the width takes the node's current turn / scale.
-- NOT MATCHED YET (sheet scratch_claude/xd/bfx8/out/psy_sbs_p1.png): PSYCHIC's spokes in Dolphin converge on the target's
-- body and stop, then rings form round it; the port's (Xd18Ptcl NODESHAPE40: row 3's cone at 40, velocity -64) run on
-- through the centre - the child node's motion rule (0x80132B9C / 0x8012FC00) is not traced.
-- Drawn by ParticleDraw1's stripHook40 (one tagged line), in screen space like the other particles.

local M = {}
M.ON = true
M.WIDTH_K, M.CENTER_K = 10, 0.5 -- FROM CODE r2 - 0x62D0 / - 0x62CC
M.U_AGE10 = true -- xd40b10: texture u from each point's life progress (see build)
M.ROWKEY10 = true -- xd40b10: one strip per emitting node AND desc row (see build)
M.COL11 = true -- xd40b11: the vertex colour = curve byte x the node's colour, no x 2 (see build)
-- xd39o21, FROM RAM (Dolphin state l11d2, kit xd/open1 tools21/rib21.py, out/rib21_l11d2.txt): each ribbon particle's vertex pair
-- carries u = its rank / (live - 1) with the OLDEST point at u 0 and the newest at u 1 (vA 0, vB 1; 34 points: 0, 1/33, ... 1), on
-- strips of 17 / 34 points alike - the texture always spans the whole ribbon. Which end is which, from the alpha (every strip shares
-- the ages): Dolphin u 0 -> 1 = alpha 100 ... 255 ... 10; the port's strips one frame on (g21c f1268, RIB21) oldest 86 ... newest 5.
-- U_AGE10's u = life progress (newest ~0, the other way round) spanned only 0.03..0.07 on the young opening strips. U21 applies the
-- RAM rule to the opening's banks (sys.open21, Xd39Ptcl); the battle banks keep U_AGE10 (follow-up: x528 vs Dolphin). XD21U=0 = before.
M.U21 = not (os.getenv and os.getenv("XD21U") == "0")
function M.u21(i, n) if n <= 1 then return 0 end return (i - 1) / (n - 1) end -- xd39o21: (pure) i = 1 the oldest (list sorted by spawn seq) -> u 0; i = n the newest -> u 1
-- xdopen22: the battle banks draw their ribbons through the SAME class (vtable 0x803FC350, per-frame 0x801383FC) as the opening's,
-- so the RAM rule above is the code's rule for them too; U_AGE10's life-progress u was RECONSTRUCTED (by eye on x528). U22 gives
-- the battle strips u21 as well. XD22U=0 = before (U_AGE10 for battle).
M.U22 = not (os.getenv and os.getenv("XD22U") == "0")
M.stats = { spawned = 0, strips = 0, verts = 0, drawn = 0 }
-- xdopen24: THE RIBBON POINT IN THE NODE'S FRAME. FROM CODE (0x801383FC, read in round 8 - header above): each frame A = the
-- node's place + its turn x (the particle's place x the node's scale) - the particle's place is kept in the emitting node's
-- frame and re-placed through the node's CURRENT place / turn / scale every frame. The port froze each point in the system's
-- space at its spawn (RECONSTRUCTED "the points stay where they were emitted"): the opening's purple swirl (tractorbeam_rel
-- ribbon rows 5 / 6) stayed small and went dim from ~sframe 1876 where Dolphin's swirl spreads over the sky until ~1906.
-- Here the point's node-frame place = its spawn offset (the world offset back through the node's spawn turn / scale) +
-- its node-frame velocity x age, re-placed each frame. Opening banks only (sys.open21). XD24RIBLOCAL=0 = before.
M.RIBLOCAL24 = not (os.getenv and os.getenv("XD24RIBLOCAL") == "0")
local function tapply24(R, x, y, z) -- the transpose (the inverse of a pure turn) of a row-major 3x3 in a 9 / 16-array (as P.apply)
  if not R then return x, y, z end
  if #R >= 16 then return R[1] * x + R[5] * y + R[9] * z, R[2] * x + R[6] * y + R[10] * z, R[3] * x + R[7] * y + R[11] * z end
  return R[1] * x + R[4] * y + R[7] * z, R[2] * x + R[5] * y + R[8] * z, R[3] * x + R[6] * y + R[9] * z
end
M.tapply24 = tapply24
function M.local24(q, n, P)
  local sx, sy, sz = n.wsx or 1, n.wsy or 1, n.wsz or 1
  local l = q.l24
  if not l then
    -- first build after the spawn: back out the node-frame offset at age 0 (the update already moved the point by v x age)
    local a = q.age or 0
    local dx, dy, dz = (q.x or 0) - (q.vx or 0) * a - (n.wx or 0), (q.y or 0) - (q.vy or 0) * a - (n.wy or 0), (q.z or 0) - (q.vz or 0) * a - (n.wz or 0) -- (nil-guarded: leaves without a velocity)
    local lx, ly, lz = tapply24(n.R, dx, dy, dz)
    local vx, vy, vz = tapply24(n.R, q.vx or 0, q.vy or 0, q.vz or 0)
    local function d(v, s) return (math.abs(s) > 1e-6) and v / s or 0 end
    l = { d(lx, sx), d(ly, sy), d(lz, sz), d(vx, sx), d(vy, sy), d(vz, sz) }
    q.l24 = l
  end
  local a = q.age or 0
  local px, py, pz = (l[1] + l[4] * a) * sx, (l[2] + l[5] * a) * sy, (l[3] + l[6] * a) * sz
  if n.R and P and P.apply then px, py, pz = P.apply(n.R, px, py, pz) end
  return (n.wx or 0) + px, (n.wy or 0) + py, (n.wz or 0) + pz
end

local floor = math.floor
local function bit(v, b) return floor((v or 0) / b) % 2 == 1 end

-- Xd18Ptcl.emit's type-6 branch: q = the new leaf, n = the emitting node instance, a = the desc
function M.spawn(sys, q, n, s, a, f32, u32, P)
  if not M.ON then return end
  local fl = u32(s, a)
  local rr
  if bit(fl, 0x02000000) then rr = n.t or 0 else rr = sys:rand() end
  local k = (f32(s, a + 0x2C) + rr * f32(s, a + 0x30)) * M.WIDTH_K
  local wx, wy, wz = f32(s, a + 0x20) * k, f32(s, a + 0x24) * k, f32(s, a + 0x28) * k
  n.seq40 = (n.seq40 or 0) + 1
  q.strip40 = { wx = wx, wy = wy, wz = wz, center = bit(fl, 0x4000), col = u32(s, a + 8),
    col2 = bit(fl, 0x40000) and u32(s, a + 0x0C) or nil, al = u32(s, a + 0x10), seq = n.seq40 }
  M.stats.spawned = M.stats.spawned + 1
end

-- Xd18Ptcl.update: the live ribbon leaves -> strips { tex, frames, verts = { {x,y,z,r,g,b,a,u,v}, ... } }
function M.build(sys, leaves, P)
  if not M.ON or #leaves == 0 then return nil end
  local s = sys.s
  local groups, order = {}, {}
  for _, q in ipairs(leaves) do
    local key = q.node
    if M.ROWKEY10 and q.row and q.node then q.node.rk10 = q.node.rk10 or {}; key = q.node.rk10[q.row] or {}; q.node.rk10[q.row] = key end -- xd40b10: one strip per (node, desc row) - x528's rows 5 and 6 (widths 8.5 / 5, two colours) came from the same node and were threaded into ONE strip, alternating: the sawtooth edges
    local gq = groups[key]
    if not gq then gq = {}; groups[key] = gq; order[#order + 1] = key end
    gq[#gq + 1] = q
  end
  local out = {}
  for _, key in ipairs(order) do
    local list = groups[key]
    table.sort(list, function(x, y) return x.strip40.seq < y.strip40.seq end)
    if #list >= 2 then
      local verts = {}
      for i, q in ipairs(list) do
        local st = q.strip40
        local t = math.min(1, q.age / q.life)
        local n = q.node
        local r, g, b = 128, 128, 128
        if st.col and st.col ~= 0 then r, g, b = P.colour(s, st.col, t) end
        local r2, g2, b2 = r, g, b
        if st.col2 and st.col2 ~= 0 then r2, g2, b2 = P.colour(s, st.col2, t) end
        local al = (st.al and st.al ~= 0) and P.curve(s, st.al, t) or 1
        al = math.max(0, math.min(1, al * (n.ca or 1)))
        local cr, cg, cb = (n.cr or 1) * 2, (n.cg or 1) * 2, (n.cb or 1) * 2 -- 0x80 = 1.0
        if M.COL11 then cr, cg, cb = n.cr or 1, n.cg or 1, n.cb or 1 end -- xd40b11: FROM CODE 0x801385EC..0x80138648: the curve's u8 x the node's float, stored back as u8 (psq_l / psq_st on the SAME GQR: no x 2) = the vertex colour, 0xFF = 1.0 in GX. Round 8's x 2 saturated x528's orange (206/103/28) / gold (245/200/31) to yellow-white
        -- the width in the node's CURRENT scale and turn (0x801383FC reads them each frame: one turn for the whole strip)
        local wx, wy, wz = st.wx * (n.wsx or 1), st.wy * (n.wsy or 1), st.wz * (n.wsz or 1)
        if n.R and P.apply then wx, wy, wz = P.apply(n.R, wx, wy, wz) end
        local x0, y0, z0 = q.x, q.y, q.z
        if sys.open21 and M.RIBLOCAL24 then x0, y0, z0 = M.local24(q, n, P) end -- xdopen24: the point rides the node (see M.RIBLOCAL24)
        if st.center then x0, y0, z0 = x0 - wx * M.CENTER_K, y0 - wy * M.CENTER_K, z0 - wz * M.CENTER_K end
        local u = (i - 1) / (#list - 1)
        if M.U_AGE10 and not (sys.open21 and M.U21) then u = t end -- xd39o21: the opening's banks use M.U21 (below) -- xd40b10: u = the point's life progress (the texture's bright head on the newest point: x528's 128 x 64 streak is bright at u 0, black past u ~0.5 - stretched head-to-tail over the whole trail, the oldest end got the head and most of the ribbon drew black). RECONSTRUCTED (0x801383FC's texture coordinates not traced)
        if sys.open21 and M.U21 then u = M.u21(i, #list) end -- xd39o21
        if not sys.open21 and M.U22 and M.U21 then u = M.u21(i, #list) end -- xdopen22: the battle banks too (see M.U22)
        local c1 = { math.min(255, r * cr), math.min(255, g * cg), math.min(255, b * cb), 255 * al }
        local c2 = { math.min(255, r2 * cr), math.min(255, g2 * cg), math.min(255, b2 * cb), 255 * al }
        verts[#verts + 1] = { x0, y0, z0, c1, u, 0 }
        verts[#verts + 1] = { x0 + wx, y0 + wy, z0 + wz, c2, u, 1 }
      end
      out[#out + 1] = { tex = list[1].tex, frames = list[1].frames, verts = verts }
      M.stats.verts = M.stats.verts + #verts
    end
  end
  M.stats.strips = math.max(M.stats.strips, #out)
  return out
end

-- ParticleDraw1's hook: each strip projected and drawn as one textured triangle strip
function M.draw(g, sys, project, groups, image, world)
  local strips = sys and sys.strips40
  if not (strips and #strips > 0) or not (love and love.graphics and love.graphics.newMesh) then return end
  g.setShader()
  g.setBlendMode("add", "alphamultiply")
  g.setColor(1, 1, 1, 1)
  for _, st in ipairs(strips) do
    local grp = groups and groups[(st.tex or 0) + 1]
    local frames = grp and (grp.frames or grp.images)
    local file = frames and #frames > 0 and frames[1]
    local img = file and image(file)
    local mv, ok = {}, true
    for _, v in ipairs(st.verts) do
      local x, y, z = v[1], v[2], v[3]
      if world then x, y, z = world({ x = x, y = y, z = z }) end
      local sx, sy = project(x, y, z)
      if not sx then ok = false; break end
      local c = v[4]
      mv[#mv + 1] = { sx, sy, v[5], v[6], c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 }
    end
    if ok and #mv >= 4 then
      local okM, mesh = pcall(love.graphics.newMesh, mv, "strip", "stream")
      if okM and mesh then
        if img then mesh:setTexture(img) end
        g.draw(mesh)
        M.stats.drawn = M.stats.drawn + 1
      end
    end
  end
end

function M.install()
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  if PD.stripHook40 then return end
  PD.stripHook40 = function(...) return M.draw(...) end
end

return M
