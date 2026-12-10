-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 117: THE ORBITING SPIN SPARKLE (ancilla 0x2B) and THE RIDDLE CARVINGS'
-- SPARKLE GARNISH (garnish 5). Both were left out by round 116 (Spark116 /
-- Carving116).
--
--   Ancilla 0x2A (Spark116) at stage 5 (`cmp r0, #5` 0x080C01DE) with its
--     +0xE1F == 0 (the spin's AncillaAdd(0, 0x2A, 0), r2 = 0 at 0x0809D124)
--     -> 0x080C0328 in the same slot: type `movs r2, #0x2b` 0x080C0338; the
--     five angles from the table at the literal of 0x080C0348, index facing
--     * 2 (the fourth also the fifth's); +0x1844 = 2 (0x080C0378), +0xE29 =
--     0x4C (0x080C0382), +0x1832 = 8 (0x080C038C), +0xE1F = 0, +0x1818 = 0,
--     +0x1837 = 3 (0x080C03A6), the radius 0x14 (0x080C03AC); then its frame.
--   The Hurricane Spin's repeat (0x0809CD54 -> 0x080C19B4): a slot 9..0
--     already holding 0x2B (`cmp r0, #0x2b` 0x080C19C2) restarts there, else
--     the first free slot from 4 down (`movs r1, #4` 0x080C19CC); none, none.
--     Link's frame runs before the ancillae: that frame the new 0x2B runs its
--     own start frame and then its ancilla frame.
--   Ancilla 0x2B's frame (0x080C03F0): the centre Link + (8, 12) (`adds r0,
--     #8` 0x080C041E / `adds r0, #0xc` 0x080C0428), its spot Link + the
--     halfword tables at the literals of 0x080C042C / 0x080C0446 [facing / 2]
--     (0x080ABA78 stores it); +0x1818 == 0 -> 0x080C04A4, else the closer
--     0x080C084C.
--   0x080C04A4: +0x1733 = 2 (0x080C04BC); +0xE29 -= 3 (0x080C04D6); <= 0xC
--     (`cmp r0, #0xc` 0x080C04DE) -> +0x1844 = 1, +0x1818 = 1, +0xE29 = 0 and
--     the closer. Else +0xE1F (the last sparkle drawn) = 3 at <= 0x41 (0x080C051A),
--     2 at 0x43, 1 at 0x46, 0 otherwise; +0x1844 wraps -> +0x1733 = 4
--     (0x080C0558), +0x1844 = 2. Sparkles i = +0xE1F .. 0: angle + 4 & 0x3F
--     (0x080C058A / 0x080C058C), 0x080C06EC (Ancilla_GetRadialProjection:
--     the four tables at the literals of 0x080C06F2 / 0x080C0720 / 0x080C0732
--     / 0x080C0752, Items27's) + 0x080C0790 (centre + projection - 4, the
--     literal of 0x080C07D4), one 8 x 8 OAM, char from the table at the literal
--     of 0x080C05BC [i], flags +0x1733 | the floor priority. The fifth: +0x1832
--     wraps -> 0, +0x1837 + 1 & 3 (0x080C0622), at 3 its angle + 9 (0x080C0630);
--     drawn while +0x1837 ~= 3: char from the literal of 0x080C067A [+0x1837],
--     flags 4 (0x080C0688) | +0x1724.
--   The closer (0x080C084C): +0x1844 wraps -> 1 (0x080C086E), +0xE29 + 1,
--     at 3 (`cmp r0, #3` 0x080C0882) the slot is freed; else 0x2A's draw
--     (0x080C0260) with group +0xE29 + 4 (`adds r0, #4` 0x080C08DC) at its spot.
--
--   Sprite 0xF3's step-1 sparkle (0x08111556..0x08111590): two random bytes
--     & 0xF (0x08111570) - 4 (0x08111576 / 0x08111586) -> 0x080C9A58: the
--     first garnish slot from 0x1D down (0x080C9A5E) gets 0x080C97A8: type 5
--     (0x080C97B6), x = the sprite's + the first, y = the sprite's - z + 0x10
--     (0x080C97FE / 0x080C9800) + the second, countdown 0x1F (0x080C9838).
--     Garnish 5 (the garnish table 0x08172B78, entry type - 1 = 0x080CE4B8 ->
--     0x080CE6E4): the countdown counts down even while the game holds
--     (0x080CD632), gone at 0; one 8 x 8 OAM: char from the table at the
--     literal of 0x080CE718 [countdown >> 3], flags (the sprite's flags & 0xF0
--     (0x080CE732)) | 4 (0x080CE736); not drawn when off the 256-wide screen.
--
-- OURS: the slots are Spark116's (shared with the charge sparkles); the
-- pause byte +0x9AD is not followed (Spark116 only runs in play); the OAM
-- priority is Spark116's floor priority for all five; the garnish's slot
-- search is not limited to 0x1E garnishes.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "spark117" }

M.IMM = {
  type2B = { 0x080C0338, 0x2200 },  -- movs r2, #0x2b
  aux0 = { 0x080C0378, 0x2200 },    -- movs r2, #2
  itl0 = { 0x080C0382, 0x2200 },    -- movs r2, #0x4c
  arr30 = { 0x080C038C, 0x2200 },   -- movs r2, #8
  fifth0 = { 0x080C03A6, 0x2100 },  -- movs r1, #3
  radius = { 0x080C03AC, 0x2100 },  -- movs r1, #0x14
  cx = { 0x080C041E, 0x3000 },      -- adds r0, #8
  cy = { 0x080C0428, 0x3000 },      -- adds r0, #0xc
  flagLo = { 0x080C04BC, 0x2000 },  -- movs r0, #2
  itlStep = { 0x080C04D6, 0x3800 }, -- subs r0, #3
  endAt = { 0x080C04DE, 0x2800 },   -- cmp r0, #0xc
  closeAux0 = { 0x080C04E8, 0x2100 },  -- movs r1, #1
  th3 = { 0x080C051A, 0x2800 },     -- cmp r0, #0x41
  th2 = { 0x080C0520, 0x2800 },     -- cmp r0, #0x43
  th1 = { 0x080C0524, 0x2800 },     -- cmp r0, #0x46
  flagHi = { 0x080C0558, 0x2100 },  -- movs r1, #4
  auxRe = { 0x080C055C, 0x2000 },   -- movs r0, #2
  angStep = { 0x080C058A, 0x3000 }, -- adds r0, #4
  angMask = { 0x080C058C, 0x2100 }, -- movs r1, #0x3f
  fifthMask = { 0x080C0622, 0x2200 },  -- movs r2, #3
  fifthOff = { 0x080C0628, 0x2900 },   -- cmp r1, #3
  fifthStep = { 0x080C0630, 0x3100 },  -- adds r1, #9
  fifthFlags = { 0x080C0688, 0x2400 }, -- movs r4, #4
  closeAux = { 0x080C086E, 0x2000 },   -- movs r0, #1
  closeEnd = { 0x080C0882, 0x2800 },   -- cmp r0, #3
  closeGrp = { 0x080C08DC, 0x3000 },   -- adds r0, #4
  hurSlots = { 0x080C19B6, 0x2100 },   -- movs r1, #9
  hurFind = { 0x080C19C2, 0x2800 },    -- cmp r0, #0x2b
  hurFree = { 0x080C19CC, 0x2100 },    -- movs r1, #4
  gType = { 0x080C97B6, 0x2300 },      -- movs r3, #5
  gCount = { 0x080C9838, 0x2300 },     -- movs r3, #0x1f
  gSlots = { 0x080C9A5E, 0x2100 },     -- movs r1, #0x1d
  gMask = { 0x08111570, 0x2400 },      -- movs r4, #0xf
  gSubX = { 0x08111576, 0x3900 },      -- subs r1, #4
  gSubY = { 0x08111586, 0x3C00 },      -- subs r4, #4
  gHi = { 0x080CE732, 0x2500 },        -- movs r5, #0xf0
  gLo = { 0x080CE736, 0x2500 },        -- movs r5, #4
  gYb = { 0x080C97FE, 0x2200 },        -- movs r2, #0x80 (lsls #0xd next)
}
M.LIT = { ang = 0x080C0348, oy = 0x080C042C, ox = 0x080C0446, ch = 0x080C05BC, ch5 = 0x080C067A,
          r0 = 0x080C06F2, r1 = 0x080C0720, r2 = 0x080C0732, r3 = 0x080C0752, m4 = 0x080C07D4, gch = 0x080CE718 }
M.CALL = { { 0x080C0216, 0x080C0328 }, { 0x080C03B0, 0x080C03F0 }, { 0x080C0456, 0x080ABA78 },
           { 0x080C0468, 0x080C04A4 }, { 0x080C049A, 0x080C084C }, { 0x080C04F8, 0x080C084C },
           { 0x080C05A2, 0x080C06EC }, { 0x080C05A6, 0x080C0790 }, { 0x080C0660, 0x080C06EC },
           { 0x080C08E4, 0x080C0260 }, { 0x0809CD54, 0x080C19B4 }, { 0x080C19DE, 0x080C0328 },
           { 0x08111590, 0x080C9A58 }, { 0x080C9A60, 0x080C9A68 }, { 0x080C9A8E, 0x080C97A8 },
           { 0x0811156C, 0x080CEFE0 }, { 0x08111580, 0x080CEFE0 }, { 0x080CE4CA, 0x080CE6E4 } }
M.GARNISH = { table = 0x08172B78, fn = 0x080CE4B8 }
M.YSHIFT = 0x080C9800   -- lsls r2, r2, #0xd

local function off(a) return a - 0x08000000 end
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

function M.extract(rom, R, check)
  if not rom then return {} end
  local A113 = require("src.zelda.alttp.Ambient113")
  local S116 = require("src.zelda.alttp.Spark116")
  local I27 = require("src.zelda.alttp.Items27")
  local imm8, lit = A113.imm8, A113.lit
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  for _, c in ipairs(M.CALL) do if blTarget(rom, c[1]) ~= c[2] then ok = false end end
  local sh = rom:u16(off(M.YSHIFT))
  ok = ok and band(sh, 0xF800) == 0 and v.type2B and v.hurFind == v.type2B and v.gType
       and rom:u32(off(M.GARNISH.table + (v.gType - 1) * 4)) == M.GARNISH.fn + 1
       and L.m4 and band(L.m4, 0xFFFF) == 0
  for _, k in ipairs({ "ang", "oy", "ox", "ch", "ch5", "r0", "r1", "r2", "r3", "gch" }) do
    ok = ok and L[k] ~= nil and band(L[k], 0xFF000000) == 0x08000000
  end
  -- the radial tables are the Cane of Byrna's (Items27)
  local O = I27.OFF or {}
  ok = ok and L.r0 == O.rad0 + 0x08000000 and L.r1 == O.rad1 + 0x08000000
       and L.r2 == O.rad2 + 0x08000000 and L.r3 == O.rad3 + 0x08000000
  if not ok then check(false, "spark117: the spin sparkle 0x2B / the sparkle garnish (calls / immediates / literals / garnish table)") return {} end
  local t = {}
  for k, x in pairs(v) do t[k] = x end
  t.gY = rshift(v.gYb * (2 ^ math.floor(band(sh, 0x07C0) / 64)), 16)
  t.m4 = s16(rshift(L.m4, 16))
  t.ang, t.oy, t.ox, t.ch, t.ch5, t.gch = {}, {}, {}, {}, {}, {}
  for i = 0, 15 do t.ang[i] = rom:u8(off(L.ang) + i) end
  for d = 0, 3 do
    t.oy[d], t.ox[d] = s16(rom:u16(off(L.oy) + d * 2)), s16(rom:u16(off(L.ox) + d * 2))
    t.ch[d], t.ch5[d], t.gch[d] = rom:u8(off(L.ch) + d), rom:u8(off(L.ch5) + d), rom:u8(off(L.gch) + d)
  end
  -- 0x2A's draw groups past its own stages (the closer's): Spark116's tables, further on
  local S = S116.LIT
  local a = { ch = lit(rom, S.ch2A), fl = lit(rom, S.fl2A), dx = lit(rom, S.dx2A), dy = lit(rom, S.dy2A) }
  t.ch2A, t.fl2A, t.dx2A, t.dy2A = {}, {}, {}, {}
  local n = (v.closeGrp + v.closeEnd) * 4
  for i = 0, n - 1 do
    t.ch2A[i], t.fl2A[i] = rom:u8(off(a.ch) + i), rom:u8(off(a.fl) + i)
    t.dx2A[i], t.dy2A[i] = s16(rom:u16(off(a.dx) + i * 2)), s16(rom:u16(off(a.dy) + i * 2))
  end
  ok = t.radius > 0 and t.itl0 > t.endAt and t.itlStep > 0 and t.angMask == 0x3F and t.fifthMask == t.fifthOff
       and t.th3 < t.th2 and t.th2 < t.th1 and t.th1 < t.itl0 and t.gCount > 0 and t.gMask > 0 and t.gY > 0
       and t.closeEnd >= 1 and t.closeGrp >= 1 and t.gSubX == t.gSubY and t.m4 < 0
  for i = 0, 3 do ok = ok and t.ch[i] ~= 0 and t.gch[i] ~= 0 end
  for i = 0, 15 do ok = ok and t.ang[i] <= t.angMask end
  check(ok, "spark117: the numbers agree (angles, thresholds, chars, the closer's groups)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ang and t.type2B and t
end
M.T = T
local function T116(game) return require("src.zelda.alttp.Spark116").T(game) end
local function T27(game) return game.data.t and game.data.t.items27 end

local function dirOf(lk) return math.floor((lk.facing or 2) / 2) % 4 end

-- 0x080C0328: a slot becomes (or restarts as) 0x2B, then its frame
function M.init(game, t, s)
  local j = dirOf(game.link) * 4
  s.kind, s.stage = t.type2B, 0
  s.ang = { [0] = t.ang[j], t.ang[j + 1], t.ang[j + 2], t.ang[j + 3], t.ang[j + 3] }
  s.aux, s.itl, s.arr3, s.e1f, s.L, s.p5 = t.aux0, t.itl0, t.arr30, 0, 0, t.fifth0
  s.timer, s.delay = 0, 0
  s.lower = game.link.lower and true or false
  game.orbits117 = (game.orbits117 or 0) + 1
  return M.frame(game, t, s)
end

local function proj(game, t, ang, cx, cy)
  local dy, dx = require("src.zelda.alttp.Items27").radial(T27(game), ang, t.radius)
  return cx + dx + t.m4, cy + dy + t.m4
end

-- the closer (0x080C084C): false once the slot is freed
local function closer(game, t, s)
  s.aux = s.aux - 1
  if s.aux < 0 then
    s.aux = t.closeAux
    s.itl = s.itl + 1
    if s.itl == t.closeEnd then s.pts = nil return false end
  end
  s.grp = s.itl + t.closeGrp
  s.pts = nil
  return true
end

-- 0x080C03F0: one frame; false once it ended
function M.frame(game, t, s)
  local lk = game.link
  local d = dirOf(lk)
  local cx, cy = lk.x + t.cx, lk.y + t.cy
  s.y, s.x = lk.y + t.oy[d], lk.x + t.ox[d]
  s.grp = nil
  if s.L ~= 0 then return closer(game, t, s) end
  s.flag = t.flagLo
  s.itl = s.itl - t.itlStep
  if s.itl <= t.endAt then
    s.aux, s.L, s.itl = t.closeAux0, 1, 0
    return closer(game, t, s)
  end
  local v = s.itl
  s.e1f = (v <= t.th3) and 3 or (v == t.th2 and 2) or (v == t.th1 and 1) or 0
  s.aux = s.aux - 1
  if s.aux < 0 then s.flag = t.flagHi; s.aux = t.auxRe end
  local pts = {}
  for i = s.e1f, 0, -1 do
    s.ang[i] = band(s.ang[i] + t.angStep, t.angMask)
    local x, y = proj(game, t, s.ang[i], cx, cy)
    pts[#pts + 1] = { x, y, t.ch[i], s.flag }
  end
  s.arr3 = s.arr3 - 1
  if s.arr3 < 0 then
    s.arr3 = 0
    s.p5 = band(s.p5 + 1, t.fifthMask)
    if s.p5 == t.fifthOff then s.ang[4] = band(s.ang[4] + t.fifthStep, t.angMask) end
  end
  if s.p5 ~= t.fifthOff then
    local x, y = proj(game, t, s.ang[4], cx, cy)
    pts[#pts + 1] = { x, y, t.ch5[s.p5], t.fifthFlags }
    game.fifths117 = (game.fifths117 or 0) + 1
  end
  s.pts = pts
  return true
end

-- 0x080C19B4: the Hurricane Spin's repeat
function M.restart(game, t)
  local l = game.spark116 or {}
  local best
  for _, s in ipairs(l) do
    if s.kind == t.type2B and s.slot <= t.hurSlots and (not best or s.slot > best.slot) then best = s end
  end
  if not best then
    local used = {}
    for _, s in ipairs(l) do used[s.slot] = true end
    for k = t.hurFree, 0, -1 do
      if not used[k] then best = { slot = k } break end
    end
    if not best then return nil end
    game.spark116 = l
    table.insert(l, best)
  end
  game.restarts117 = (game.restarts117 or 0) + 1
  if not M.init(game, t, best) then
    for i = #l, 1, -1 do if l[i] == best then table.remove(l, i) end end
  end
  return best
end

-- the OAMs of one 0x2B at camera (cx, cy): { { x, y, char, flags }, ... }
function M.oams(game, t, s, cx, cy)
  local t6 = T116(game)
  local pr = t6 and t6.prio[s.lower and 1 or 0] or 0x20
  local out = {}
  if s.grp then
    for i = s.grp * 4, s.grp * 4 + 3 do
      local c = t.ch2A[i]
      if c and c ~= (t6 and t6.none2A or 0xFF) then
        out[#out + 1] = { s.x + t.dx2A[i] - cx, s.y + t.dy2A[i] - cy, c, bor(band(t.fl2A[i], t6 and t6.mask2A or 0xCF), pr) }
      end
    end
  else
    for _, p in ipairs(s.pts or {}) do out[#out + 1] = { p[1] - cx, p[2] - cy, p[3], bor(p[4], pr) } end
  end
  return out
end

-- ------------------------------------------------------------ the carvings' sparkle garnish
function M.sparkle(game, t, s)
  local S116 = require("src.zelda.alttp.Spark116")
  local r1 = band(S116.rnd(game), t.gMask) - t.gSubX
  local r2 = band(S116.rnd(game), t.gMask) - t.gSubY
  local l = game.garnish117 or {}
  local n = 0
  for _ in ipairs(l) do n = n + 1 end
  if n > t.gSlots then return nil end
  local g = { x = s.x + r1, y = s.y - math.floor(s.z or 0) + t.gY + r2, cd = t.gCount,
              room = game.interior and game.interior.room, flags = bor(band(s.flags117 or 0, t.gHi), t.gLo) }
  l[#l + 1] = g
  game.garnish117 = l
  game.garnishes117 = (game.garnishes117 or 0) + 1
  return g
end

-- the garnishes' countdown (not held by text): gone at 0
function M.garnishFrame(game)
  local l = game.garnish117
  if not l then return end
  local room = game.interior and game.interior.room
  for i = #l, 1, -1 do
    local g = l[i]
    if game.state ~= "room" or g.room ~= room then table.remove(l, i)
    else
      g.cd = g.cd - 1
      if g.cd <= 0 then table.remove(l, i) end
    end
  end
  if #l == 0 then game.garnish117 = nil end
end

function M.garnishOam(t, g, cx, cy, x0, x1)
  local x, y = g.x - cx, g.y - t.gY - cy
  if x < math.min(0, (x0 or 0) + 16) or x > math.max(255, x1 or 0) then return nil end   -- off the 256-wide screen (a wide view: its own edges)
  return x, y, t.gch[rshift(g.cd, 3)] or t.gch[0], g.flags
end

-- ------------------------------------------------------------ drawing
local function cartCam(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

function M.draw(game)
  local t = T(game)
  if not t or M.disabled then return end
  local cam = cartCam(game)
  local spr = game.shadowSprites and game:shadowSprites()
  if not (cam and spr and spr.oam) then return end
  local bx0, by0, bx1, by1 = require("src.zelda.alttp.Wide117").bounds(game, -16, -16, 256, 240)
  for _, s in ipairs(game.spark116 or {}) do
    if s.kind == t.type2B then
      for _, o in ipairs(M.oams(game, t, s, cam.x, cam.y)) do
        if o[1] > bx0 and o[1] < bx1 and o[2] > by0 and o[2] < by1 then
          pcall(spr.oam, spr, o[1], o[2], o[3], o[4], 0)
          game.orbitDraws117 = (game.orbitDraws117 or 0) + 1
        end
      end
    end
  end
  for _, g in ipairs(game.garnish117 or {}) do
    local x, y, c, f = M.garnishOam(t, g, cam.x, cam.y, bx0, bx1)
    if x then
      pcall(spr.oam, spr, x, y, c, f, 0)
      game.garnishDraws117 = (game.garnishDraws117 or 0) + 1
    end
  end
end

function M.install(G)
  if G.spark117Installed then return end
  G.spark117Installed = true
  local S116 = require("src.zelda.alttp.Spark116")
  -- 0x2A's hand-over and 0x2B's frames (Spark116's step loop)
  local step0 = S116.step
  function S116.step(t6, s)
    local game = M.game
    local t = game and T(game)
    if t and not M.disabled and s.kind == t.type2B then
      local ok, alive = pcall(M.frame, game, t, s)
      return ok and alive
    end
    local alive = step0(t6, s)
    if not alive and t and not M.disabled and s.kind == 0x2A and s.stage == t6.end2A then
      local ok, a2 = pcall(M.init, game, t, s)
      return ok and a2
    end
    return alive
  end
  -- Spark116's draw leaves the 0x2B slots to this module
  local draw0 = S116.draw
  function S116.draw(game)
    local t = T(game)
    local l = game.spark116
    if t and l and not M.disabled then
      local keep = {}
      for _, s in ipairs(l) do if s.kind ~= t.type2B then keep[#keep + 1] = s end end
      game.spark116 = keep
      local ok = pcall(draw0, game)
      game.spark116 = l
      pcall(M.draw, game)
      return
    end
    return draw0(game)
  end
  -- the Hurricane Spin's repeat (Link's frame, before the ancillae)
  local H = require("src.zelda.alttp.Hurricane115")
  local post0 = H.post
  function H.post(game, ...)
    local n0 = game.hurricaneRepeats115 or 0
    local r = post0(game, ...)
    local t = T(game)
    if t and not M.disabled and (game.hurricaneRepeats115 or 0) > n0 and T27(game) then
      pcall(M.restart, game, t)
    end
    return r
  end
  -- the carvings' step-1 sparkle
  local C = require("src.zelda.alttp.Carving116")
  local cs0 = C.step
  function C.step(game, ct, s, k)
    local n0 = game.carvingSparkles116 or 0
    local r = cs0(game, ct, s, k)
    local t = T(game)
    if t and not M.disabled and (game.carvingSparkles116 or 0) > n0 then pcall(M.sparkle, game, t, s) end
    return r
  end
  local up0 = G.update
  function G:update(dt, ...)
    M.game = self
    local r = up0(self, dt, ...)
    M.game = nil
    if self.garnish117 then pcall(M.garnishFrame, self) end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.garnish117 and not self.spark116 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
