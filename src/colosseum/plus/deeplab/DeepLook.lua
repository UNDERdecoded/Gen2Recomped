-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ REGISTEEL round 1: RUSTGATE's DEEP LAB, drawn (LQ12, COLOSSEUM_PLUS.md 28). The rooms' rock, floors and pieces
-- are the disc's by reference (Pyrite's red rock, the Cipher lab's panels, the Under kit); this module adds, as ORIGINAL
-- geometry (plus/lava/LavaLook's shaders and stream - LavaLook.kit(), nothing duplicated):
--   * the MAGNET PLATES: riveted steel slabs whose rims glow red (N) or blue (S), an arrow chevron on each; a plate that
--     would REPEL Wes (his own charge) pulses; the STOPE's GAP cells are a black drop with lit edges; the CHARGE POSTS
--     are pylons whose crown shows Wes's charge;
--   * the LASER CURTAINS: emitter posts either side, four beams across when lit (red, a flicker in the warning
--     quarter-second), dark slits when off, gold once the PULSE EMITTER is overdriven; the emitter's coil and its pulse ring;
--   * the STEEL SHUTTERS: slabs that roll up into the rock when their reader opens them (the vault door too);
--   * the BALANCE VAULT: the pivot, the beam tilting by the turning moment, four pans, the ingots (sized by mass) on the
--     pans and on the rack;
--   * the screen: Wes's CHARGE in the magnet gallery, the curtains' WINDOW (and the lead's Light) in the laser hall, the
--     DIAL / LOAD / carried ingot in the vault.
-- Hooked from LavaLook.install's LegendLook.draw3d / drawScreen wrappers (one "-- registeel1" line each).

local Rules = require("src.colosseum.plus.deeplab.DeepRules")
local okMP3, MP3 = pcall(require, "src.colosseum.plus.modelsplus.MpDeep3"); if not okMP3 then MP3 = nil end -- modelsplus3: the rebuilt slabs / posts / emitters / shutters / vault (plus/modelsplus/MpDeep3)

local M = {}
M.stats = { draws = 0, plates = 0, beams = 0, shutters = 0, ingots = 0, hud = 0, drawMs = 0 }
local sin, cos, abs, min, max, floor, pi = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.pi

local function DF() return package.loaded["src.colosseum.plus.deeplab.DeepField"] end
M.POL = { n = { 1.0, 0.26, 0.2 }, s = { 0.28, 0.55, 1.0 } }

-- an arrow chevron on a plate's top (emissive: alpha 0.5 marks emissive in SH_SOLID)
local function chevron(v, quad, x, z, y, dir, size, c)
  local d = Rules.DIRS[dir]
  local fx, fz = d[2], d[1]           -- world dx = dCol, dz = dRow
  local rx, rz = -fz, fx
  local s = size
  local tip = { x + fx * s * 0.55, y, z + fz * s * 0.55 }
  local l = { x - fx * s * 0.1 + rx * s * 0.45, y, z - fz * s * 0.1 + rz * s * 0.45 }
  local r = { x - fx * s * 0.1 - rx * s * 0.45, y, z - fz * s * 0.1 - rz * s * 0.45 }
  local ln = { x - fx * s * 0.42 + rx * s * 0.45, y, z - fz * s * 0.42 + rz * s * 0.45 }
  local rn = { x - fx * s * 0.42 - rx * s * 0.45, y, z - fz * s * 0.42 - rz * s * 0.45 }
  local mid = { x - fx * s * 0.0, y, z - fz * s * 0.0 }
  local function V(p) return { p[1], p[2], p[3], 0, 0, c[1], c[2], c[3], 0.5 } end
  -- two quads: the chevron's arms
  quad(v, V(ln), V(l), V(tip), V(mid))
  quad(v, V(mid), V(tip), V(r), V(rn))
end

function M.draw3d(st, f, vp, view)
  if M.OFF then return end
  local D = DF()
  local s = D and D.state
  local d = D and D.def(f)
  if not (d and s and s.f == f) then return end
  local okK, LL = pcall(require, "src.colosseum.plus.lava.LavaLook")
  if not (okK and LL.kit) then return end
  local K = LL.kit()
  local t0 = love.timer.getTime()
  local g = love.graphics
  local t = s.t
  local LFl = package.loaded["src.colosseum.plus.light.LightField"]
  local store = LFl and LFl.session and LFl.session.store
  local function test(c) if c == nil then return true end; return store and Rules.test(c, store) or false end
  local ss = K.shader("solid", K.SH_SOLID)
  if not ss then return end
  local amb = K.ambOf(st)
  local v = {}
  local quad, box = K.quad, K.boxVerts
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  -- ---- the magnet plates ----
  local grid, mg = D.grid(d)
  if grid then
    local ch = D.charge(store)
    local C = mg.cell
    local y = mg.y or 0
    local nP = 0
    for r = 1, grid.h do
      for c = 1, grid.w do
        local cell = Rules.cell(grid, r, c)
        local cx, cz = Rules.cellCenter(mg, r, c)
        local x0, z0, x1, z1 = cx - C / 2, cz - C / 2, cx + C / 2, cz + C / 2
        if cell and cell.kind == "gap" then
          -- the stope: a black drop, its rim catching a little light
          quad(v, { x0, y + 0.35, z0, 0, 0, 0.012, 0.012, 0.016, 0.5 }, { x1, y + 0.35, z0, 0, 0, 0.012, 0.012, 0.016, 0.5 },
            { x1, y + 0.35, z1, 0, 0, 0.012, 0.012, 0.016, 0.5 }, { x0, y + 0.35, z1, 0, 0, 0.012, 0.012, 0.016, 0.5 })
        elseif cell and cell.kind == "plate" then
          nP = nP + 1
          local pc = M.POL[cell.pol]
          local hot = cell.pol == ch
          local pulse = hot and (0.65 + 0.35 * sin(t * 5 + r + c)) or 0.35
          -- the slab (lit steel) and its glowing rim (emissive)
          if not (MP3 and MP3.covers("plate")) then box(v, { x0 + 1.5, y, z0 + 1.5, x1 - 1.5, y + 2.2, z1 - 1.5 }, { 0.42, 0.43, 0.46, 1 }) end -- modelsplus3
          local rw = 2.2
          local rc = { pc[1] * pulse, pc[2] * pulse, pc[3] * pulse, 0.5 }
          box(v, { x0 + 1, y + 2.0, z0 + 1, x1 - 1, y + 2.5, z0 + 1 + rw }, rc)
          box(v, { x0 + 1, y + 2.0, z1 - 1 - rw, x1 - 1, y + 2.5, z1 - 1 }, rc)
          box(v, { x0 + 1, y + 2.0, z0 + 1, x0 + 1 + rw, y + 2.5, z1 - 1 }, rc)
          box(v, { x1 - 1 - rw, y + 2.0, z0 + 1, x1 - 1, y + 2.5, z1 - 1 }, rc)
          chevron(v, quad, cx, cz, y + 2.6, cell.dir, C * 0.62, { pc[1] * (0.4 + pulse), pc[2] * (0.4 + pulse), pc[3] * (0.4 + pulse) })
        elseif cell and cell.kind == "post" then
          local pc = M.POL[ch]
          -- the pylon stands in the cell's north-west corner (Wes stands on the post's floor ring, not in the pylon)
          local px, pz = cx - C / 2 + 6, cz - C / 2 + 6
          if not (MP3 and MP3.covers("post")) then -- modelsplus3
          box(v, { px - 4, y, pz - 4, px + 4, y + 18, pz + 4 }, { 0.36, 0.36, 0.4, 1 })
          box(v, { px - 5.5, y + 18, pz - 5.5, px + 5.5, y + 20, pz + 5.5 }, { 0.3, 0.3, 0.33, 1 })
          end -- modelsplus3
          local k = 0.7 + 0.3 * sin(t * 3)
          box(v, { px - 3, y + 20, pz - 3, px + 3, y + 26, pz + 3 }, { pc[1] * k, pc[2] * k, pc[3] * k, 0.5 })
          -- a ring on the floor: the post's reach
          box(v, { x0 + 3, y + 0.4, z0 + 3, x1 - 3, y + 0.7, z0 + 5 }, { pc[1] * 0.6, pc[2] * 0.6, pc[3] * 0.6, 0.5 })
          box(v, { x0 + 3, y + 0.4, z1 - 5, x1 - 3, y + 0.7, z1 - 3 }, { pc[1] * 0.6, pc[2] * 0.6, pc[3] * 0.6, 0.5 })
        elseif cell and cell.kind == "goal" then
          box(v, { x0 + 3, y + 0.3, z0 + 3, x1 - 3, y + 0.8, z1 - 3 }, { 0.95, 0.8, 0.3, 0.5 })
        end
      end
    end
    M.stats.plates = nP
  end
  -- ---- the laser curtains ----
  local cu = d.curtains
  if cu then
    local nB = 0
    for _, k in ipairs(cu.list or {}) do
      local r = D.rectOf(k)
      local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
      local alongX = (x1 - x0) >= (z1 - z0)
      local stt = s.cstate and s.cstate[k.id] or "lit"
      -- the emitter posts at both ends
      local pa = alongX and { x0, (z0 + z1) / 2 } or { (x0 + x1) / 2, z0 }
      local pb = alongX and { x1, (z0 + z1) / 2 } or { (x0 + x1) / 2, z1 }
      for _, pp in ipairs({ pa, pb }) do
        if not (MP3 and MP3.covers("emitter")) then box(v, { pp[1] - 4, 0, pp[2] - 4, pp[1] + 4, 36, pp[2] + 4 }, { 0.3, 0.3, 0.34, 1 }) end -- modelsplus3
        local lc = stt == "off" and { 0.9, 0.7, 0.25 } or (stt == "lit" and { 1, 0.15, 0.1 } or { 0.25, 0.08, 0.06 })
        box(v, { pp[1] - 4.6, 30, pp[2] - 4.6, pp[1] + 4.6, 33, pp[2] + 4.6 }, { lc[1], lc[2], lc[3], 0.5 })
      end
      local show, c, th = true, { 1, 0.12, 0.08 }, 0.9
      if stt == "dark" then c = { 0.18, 0.04, 0.03 }; th = 0.35
      elseif stt == "warn" then local k2 = (sin(t * 60) > 0) and 1 or 0.2; c = { k2, 0.18 * k2, 0.1 * k2 }
      elseif stt == "off" then c = { 0.55, 0.42, 0.12 }; th = 0.3 end
      -- the beams: across the curtain at four heights, several rows deep (the curtain's depth)
      local depth = alongX and (z1 - z0) or (x1 - x0)
      local rows = max(2, floor(depth / 9))
      for i = 0, rows - 1 do
        local q = (i + 0.5) / rows
        for _, hh in ipairs({ 7, 15, 23, 31 }) do
          if alongX then
            local zz = z0 + depth * q
            box(v, { x0 + 4, hh - th, zz - th, x1 - 4, hh + th, zz + th }, { c[1], c[2], c[3], 0.5 })
          else
            local xx = x0 + depth * q
            box(v, { xx - th, hh - th, z0 + 4, xx + th, hh + th, z1 - 4 }, { c[1], c[2], c[3], 0.5 })
          end
          nB = nB + 1
        end
      end
    end
    M.stats.beams = nB
  end
  -- ---- the shutters ----
  local nS = 0
  for _, sh in ipairs(d.shutters or {}) do
    local r = D.rectOf(sh)
    local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
    local lift = s.lift and s.lift[sh.id] or 0
    local h = sh.h or 44
    local yb = lift * (h - 3)
    if lift < 0.999 then
      if not (MP3 and MP3.shutter(v, x0, z0, x1, z1, yb, h)) then -- modelsplus3
      box(v, { x0, yb, z0, x1, h, z1 }, { 0.46, 0.45, 0.47, 1 })
      -- the slats (darker bands across the face)
      for k = 1, 5 do
        local yy = yb + (h - yb) * k / 6
        box(v, { x0 - 0.3, yy - 0.6, z1 - 0.2, x1 + 0.3, yy + 0.6, z1 + 0.4 }, { 0.26, 0.26, 0.28, 1 })
      end
      end -- modelsplus3
      -- the reader's lamp over it: red shut, green open
      local lc = (store and Rules.test(sh.open, store)) and { 0.3, 1, 0.4 } or { 1, 0.2, 0.15 }
      box(v, { (x0 + x1) / 2 - 3, h + 1, z1 - 1, (x0 + x1) / 2 + 3, h + 5, z1 + 1 }, { lc[1], lc[2], lc[3], 0.5 })
      nS = nS + 1
    else
      if MP3 then MP3.shutter(v, x0, z0, x1, z1, h, h) end -- modelsplus3: the open shutter's rails + roll box
      local lc = { 0.3, 1, 0.4 }
      box(v, { (x0 + x1) / 2 - 3, h + 1, z1 - 1, (x0 + x1) / 2 + 3, h + 5, z1 + 1 }, { lc[1], lc[2], lc[3], 0.5 })
    end
  end
  M.stats.shutters = nS
  -- ---- the balance vault ----
  local vt = d.vault
  if vt and store then
    local pans = D.pans(store)
    local tilt = s.tilt or 0
    local px, pz = vt.x, vt.z
    -- the pivot (a riveted A-frame) and the beam (along x)
    if not (MP3 and MP3.covers("pivot")) then box(v, { px - 5, 0, pz - 5, px + 5, 30, pz + 5 }, { 0.38, 0.38, 0.42, 1 }) end -- modelsplus3
    local len = 2.3 * (vt.arm or 28)
    local ca, sa = cos(tilt), sin(tilt)
    local function along(dx) return px + dx * ca, 32 - dx * sa end
    local ax, ay = along(-len)
    local bx, by = along(len)
    for _, sd in ipairs({ -2, 2 }) do
      local tv = {}
      K.tubeVerts(tv, { { ax, ay, pz + sd }, { bx, by, pz + sd } }, 1.8, { 0.5, 0.5, 0.54, 1 }, 6)
      for _, q in ipairs(tv) do v[#v + 1] = q end
    end
    local nI = 0
    for i, arm in ipairs(Rules.ARMS) do
      local hx, hy = along(arm * (vt.arm or 28))
      local pan = vt.pans and vt.pans[i]
      local qx, qz = pan and pan[1] or hx, pan and pan[2] or pz
      -- a chain down to the pan, the pan (a dish)
      if not (MP3 and MP3.pan(v, hx, hy, pz)) then -- modelsplus3
      box(v, { hx - 0.5, hy - 14, pz - 0.5, hx + 0.5, hy, pz + 0.5 }, { 0.3, 0.3, 0.32, 1 })
      box(v, { hx - 9, hy - 16, pz - 9, hx + 9, hy - 14, pz + 9 }, { 0.55, 0.5, 0.42, 1 })
      end -- modelsplus3
      local m = pans[i]
      if m > 0 then
        local w = 3 + m * 0.9
        if not (MP3 and MP3.ingot(v, hx, hy - 14, pz, w, 3.5, 2 + m * 0.8)) then box(v, { hx - w, hy - 14, pz - 3.5, hx + w, hy - 14 + 2 + m * 0.8, pz + 3.5 }, { 0.62, 0.6, 0.66, 1 }) end -- modelsplus3
        nI = nI + 1
      end
      -- the pan's number plate on the floor (its arm: 2 / 1 / 1 / 2)
      local lc = { 0.9, 0.75, 0.35, 0.5 }
      box(v, { qx - 4, 0.3, qz + 10, qx + 4, 0.7, qz + 12 + abs(arm) * 2 }, lc)
    end
    -- the rack: the ingots still on it
    if vt.rack then
      local rx, rz = vt.rack[1], vt.rack[2]
      if not (MP3 and MP3.covers("rack")) then box(v, { rx - 26, 0, rz - 6, rx + 26, 12, rz + 6 }, { 0.36, 0.33, 0.3, 1 }) end -- modelsplus3
      local on = {}
      for _, m in ipairs(D.rack(store)) do on[m] = true end
      for k, m in ipairs(Rules.INGOTS) do
        if on[m] then
          local xx = rx - 22 + (k - 1) * 8.8
          if not (MP3 and MP3.ingot(v, xx, 12, rz, 3, 2 + m * 0.4, 1.5 + m * 0.9)) then box(v, { xx - 3, 12, rz - 2 - m * 0.4, xx + 3, 12 + 1.5 + m * 0.9, rz + 2 + m * 0.4 }, { 0.62, 0.6, 0.66, 1 }) end -- modelsplus3
          nI = nI + 1
        end
      end
    end
    M.stats.ingots = nI
    -- the dial: lamps (balanced / load right)
    local ok, tq, load = Rules.balanced(pans, vt.dial or 12)
    local dx, dz = vt.dialAt and vt.dialAt[1] or px, vt.dialAt and vt.dialAt[2] or (pz - 40)
    if not (MP3 and MP3.covers("dial")) then box(v, { dx - 10, 0, dz - 3, dx + 10, 30, dz + 3 }, { 0.3, 0.3, 0.34, 1 }) end -- modelsplus3
    box(v, { dx - 8, 22, dz + 3, dx - 2, 28, dz + 4 }, (tq == 0 and load > 0) and { 0.3, 1, 0.4, 0.5 } or { 1, 0.2, 0.15, 0.5 })
    box(v, { dx + 2, 22, dz + 3, dx + 8, 28, dz + 4 }, (load == (vt.dial or 12)) and { 0.3, 1, 0.4, 0.5 } or { 1, 0.2, 0.15, 0.5 })
  end
  local CUT = require("src.colosseum.plus.polish.CutAway1") -- townfit6: the hole round Wes goes through a shutter too
  CUT.send(ss)
  if #v > 0 then
    g.setShader(ss); K.sendVP(ss, vp); ss:send("amb", amb)
    g.setDepthMode("lequal", true); g.setBlendMode("alpha")
    K.drawVerts(v, K.noiseImage())
  end
  if MP3 then pcall(MP3.drawStatic, d, D, K, ss, vp, amb) end CUT.send(ss, true) -- modelsplus3: the static slabs / posts / emitters / vault pieces (one mesh per room)
  -- ---- the pulse emitter's ring (additive) ----
  if cu and cu.emitter then
    local as = K.shader("add", K.SH_ADD)
    if as then
      local w = {}
      local e = cu.emitter
      local off = store and cu.off ~= nil and Rules.test(cu.off, store)
      local k = ((s.t or 0) % (cu.period or 3.2)) / (cu.period or 3.2)
      local rad = 10 + k * 70
      local a = (1 - k) * 0.5
      local c = off and { 1, 0.8, 0.35 } or { 1, 0.25, 0.2 }
      local y = e[2] or 30
      quad(w, { e[1] - rad, y, e[3] - rad, 0, 0, c[1], c[2], c[3], a }, { e[1] + rad, y, e[3] - rad, 1, 0, c[1], c[2], c[3], a },
        { e[1] + rad, y, e[3] + rad, 1, 1, c[1], c[2], c[3], a }, { e[1] - rad, y, e[3] + rad, 0, 1, c[1], c[2], c[3], a })
      g.setShader(as); K.sendVP(as, vp)
      g.setDepthMode("lequal", false); g.setBlendMode("add")
      K.drawVerts(w, K.puff())
    end
  end
  g.setShader()
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- ---- the screen ----------------------------------------------------------------------------------------------------------
function M.hudRect(w, h)
  local s = max(1, min(w, h) / 480)
  return floor(16 * s), floor(16 * s), floor(170 * s), floor(40 * s), s
end
function M.drawScreen(st, f, vw, vh)
  if M.OFF then return end
  local D = DF()
  local s = D and D.state
  local d = D and D.def(f)
  if not (d and s and s.f == f) or f.battle then return end
  local LFl = package.loaded["src.colosseum.plus.light.LightField"]
  local store = LFl and LFl.session and LFl.session.store
  local g = love.graphics
  g.push("all")
  g.origin(); g.setShader(); g.setBlendMode("alpha")
  if (s.flash or 0) > 0 then g.setColor(0.4, 0.6, 1, 0.4 * s.flash); g.rectangle("fill", 0, 0, vw, vh) end
  local x, y, bw, bh, sc = M.hudRect(vw, vh)
  local lines = {}
  if d.magnet then
    local ch = D.charge(store)
    lines[#lines + 1] = { "CHARGE  " .. (ch == "n" and "N  (red)" or "S  (blue)"), M.POL[ch] }
    lines[#lines + 1] = { "Same pole: REPELS   Other pole: HOLDS", { 0.85, 0.82, 0.78 } }
  end
  if d.curtains then
    local off = store and d.curtains.off ~= nil and Rules.test(d.curtains.off, store)
    if off then lines[#lines + 1] = { "CURTAINS DOWN  (emitter overdriven)", { 1, 0.85, 0.4 } }
    else
      local m = s.mult or 1
      local tag = ("WINDOW x%.1f"):format(m)
      if (s.leadTier or 0) >= 2 then tag = tag .. "  RADIANT lead" elseif (s.leadTier or 0) >= 1 then tag = tag .. "  LIGHT lead" end
      lines[#lines + 1] = { tag, m > 1 and { 1, 0.95, 0.55 } or { 0.9, 0.8, 0.75 } }
    end
  end
  if d.vault and store then
    local P = D.pans(store)
    local ok, tq, load = Rules.balanced(P, d.vault.dial or 12)
    lines[#lines + 1] = { ("DIAL %d   LOAD %d   %s"):format(d.vault.dial or 12, load, load == 0 and "EMPTY" or (tq == 0 and "LEVEL" or (tq < 0 and "TILTS WEST" or "TILTS EAST"))), ok and { 0.4, 1, 0.5 } or { 0.95, 0.85, 0.7 } }
    local c = D.carry(store)
    lines[#lines + 1] = { c > 0 and ("CARRYING INGOT " .. c) or "HANDS EMPTY", { 0.85, 0.82, 0.78 } }
  end
  if #lines > 0 then
    local hh = (#lines * 15 + 8) * sc
    g.setColor(0.04, 0.04, 0.06, 0.78)
    g.rectangle("fill", x - 4 * sc, y - 4 * sc, bw + 90 * sc, hh, 4 * sc, 4 * sc)
    g.setColor(0.7, 0.78, 0.9, 0.9); g.setLineWidth(max(1, sc))
    g.rectangle("line", x - 4 * sc, y - 4 * sc, bw + 90 * sc, hh, 4 * sc, 4 * sc)
    for i, l in ipairs(lines) do
      local c = l[2]
      g.setColor(c[1], c[2], c[3], 1)
      g.print(l[1], x, y + (i - 1) * 15 * sc, 0, sc * 0.9, sc * 0.9)
    end
    M.stats.hud = M.stats.hud + 1
  end
  g.pop()
end

return M
