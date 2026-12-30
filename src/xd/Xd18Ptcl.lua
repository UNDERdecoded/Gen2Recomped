-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 18: XD'S PARTICLE BANKS (GSparticle 3.2, magic 0x01F056DA) RUN AS THE GAME BUILDS THEM.
-- No love.* here. Replaces round 17's stand-in burst (src/xd/Xd17Bank keeps the texture table).
-- FROM CODE (start.dol, USA):
--   * 0x80130C38 -> 0x8013112C relocates the bank: +0x08 u16 generator rows, +0x0A u16 texture rows (12 bytes:
--     u8 the texture's id, +4 kind, +8 offset), then 16-byte GENERATOR ROWS { u16 index, u16 -, u32 TYPE, u32 the
--     struct's offset, u32 the NEXT SIBLING row's offset }. Offsets are from the bank's start (0 = none).
--   * 0x8013289C builds the objects (jump table 0x803FC29C): type 0 a NODE (struct 0x13C; class vtable 0x803FC278;
--     +0x138 its first child row, recursively), 1 a BILLBOARD (0x58; class 0x8012E79C; needs +0x54 = a texture id),
--     2 class 0x80134E80 (+0x4C), 3 class 0x80136AD8 (+0x60), 4 class 0x8013B6A4 (+0x74), 6 a SPRITE (0x34; class
--     0x8013831C; +0x1C a texture id). Census of the disc's 1,336 bank records: 6,003 nodes, 4,332 billboards,
--     850 sprites, 524 type 2, 9 type 4. Half the wzx bank records are 'GPT1' (Colosseum's format: Ps35 runs them).
--   * CURVES (0x80138998, a scalar 0..1 multiplier of a base value): byte 0 low 2 bits the mode (0 none -> 1.0,
--     1 linear, 2 step, 3 Hermite), bit 0x04 = clamp low -1 (else 0; Hermite only, high 1); byte 1 = n keys;
--     +4 / +8 the cached value / time; from +0x0C: values[n], spans[n-1], 1 / spans[n-1], then slopes[n-1]
--     (linear) or out / in tangents[n-1] x 2 (Hermite: h00 v0 + h01 v1 + span (h10 m0 + h11 m1)).
--     COLOUR CURVES (0x80138724): byte 0 = n (>= 2); from +0x0C rgba[n], times[n], 1 / spans[n]; linear RGB;
--     a channel byte 0x80 = 1.0 (0x80132C94: x 2 / 256).
--   * A NODE INSTANCE (0x801337B0 new, 0x80132B9C each frame, dt seconds): life +0x28 (s); progress t = 1 -
--     remaining / life drives every curve; colour = curve +0x130, alpha = curve +0x134 (both x the parent's);
--     the TURN: flag 0x80 -> +0xDC..E4 x curves +0xE8..F0 (absolute), else from +0xDC..E4 turning at
--     (+0xF4..FC + rand x +0x100..108) rad / s x curves +0x10C..114 (the disc's values are 2 pi / -pi pairs), plus
--     a random start turn per axis (flags 0x08 / 0x10 / 0x20: 2 pi rand); the PLACE +0xC4..CC x curves +0xD0..D8
--     (Sludge Bomb's flight: 0, 10, 60 x its curve); scale +0x118..120 x curves +0x124..12C; +0xAC..B4 x curves
--     +0xB8..C0 is kept in the instance (+0x9C) and not used here. EMISSION into the node's children: rate = (+0x0C + rand x +0x10) x
--     curve +0x14 per second while start +0x18 <= elapsed < start + duration +0x1C; duration ~0 = one burst of
--     `rate`; a node that has emitted nothing emits at least one. A root with flag 1 loops (0x80132B9C head).
--   * A BILLBOARD INSTANCE (0x8012EC64): width +0x04 + r x +0x0C, height +0x08 + r x +0x10 (one r), x curves
--     +0x14 / +0x18 (0x8012EE9C); start turn 2 pi rand when flag 0x40 (else 0); spin +0x28 + rand x +0x2C;
--     a random mirror when flag 0x20; the texture = the row whose id is +0x54.
-- RECONSTRUCTED: the emission shape (+0x34..+0xA8, 0x80134314: children leave in a random direction at the node's
-- speed), billboards live detached in the world from their spawn, the turn order (x, y, z), the blend (additive),
-- the texture frame (progress x frames), the sprite (type 6) drawn as a square of +0x04 x curve +0x08; types 2 / 3
-- / 4 not run. Billboard colour: curves +0x38 (primary) / +0x3C (environment), alpha +0x40 (pointers the
-- relocation 0x8013112C fixes up; their use in the draw 0x8012EE9C not traced).

local M = {}
M.MAGIC = 0x01F056DA
M.DT = 1 / 60
M.MAX_NODES, M.MAX_QUADS = 400, 1500 -- xd40b12: was 500 (FLAMETHROWER x325 peaked at ~490 against it). FROM CODE the game has no global billboard pool: the builder 0x8013289C sizes each child row's buffer from its emitter's +0x04 low half, filled at load (RAM, x377 in mvS3r: 17 / 9 / 3 / 3 / 5 = rate x min(duration, child life) + 1), so the cap here is only a safety net
M.LEAFTURN12 = true -- xd40b12: leaves spawn turned with their node (see Sys:emit)
-- xd39o13, FROM CODE (the billboard draw 0x8012EE9C): the quad's corners are centre - right - up, centre + right - up, ...
-- with right = the camera's unit right x the node's scale along it (PSVECDotProduct 0x8012F47C) x the billboard's width
-- (instance +0x38) x its curve (row +0x14) (PSVECScale 0x8012F5B4); up the same with the height (+0x3C, curve +0x18).
-- So the row's width / height are HALF-extents; this module's parts carry size = max(w, h) / 2 (ParticleDraw1 draws size as the
-- half-extent: half the game's quad on each axis). M.FULL13 applies the full half-extent to systems flagged `full13` (only the opening's banks, Xd39Ptcl, so far:
-- the battle's 3.2 looks were fitted by eye on the old size - XD-BFX to decide; their AURA40.size / chamber AMB_GENSCALE). xd40b15: decided, see M.FULL15.
M.FULL13 = true
-- xd40b15: battle sequences' 3.2 billboards at the game's full half-extent too (Xd18Battle.bank flags them full13). Refits so the
-- Shadow aura and the chamber keep their look: AURA40.size15 = AURA40.size / 2; the chamber's ambient motes keep their fitted size
-- (Xd36Chamber.drawAmbient clears full13 on them = AMB_GENSCALE 1.25 at full size). XD15FULL=0: the old half size (kit A/B).
M.FULL15 = not (os.getenv and os.getenv("XD15FULL") == "0")
do local e = os.getenv and os.getenv("XD12LEAFTURN"); if e == "0" then M.LEAFTURN12 = false end end -- xd40b12: kit A/B only
M.MAX_RIBBON40 = 4000 -- xd40b10: type-6 ribbon points' own pool (they counted against MAX_QUADS: PSYCHIC's 20 trails x 105 points capped at 500, the trails froze at their outer third). RECONSTRUCTED size (the game's pool is not read)
M.stats = { started = 0, nodes = 0, quads = 0, fallback = 0 }

local byte, floor, sqrt, sin, cos, pi = string.byte, math.floor, math.sqrt, math.sin, math.cos, math.pi
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return 0 end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return 0 end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function f32(s, o)
  local v = u32(s, o)
  if v == 0 then return 0 end
  local sign = v >= 0x80000000 and -1 or 1
  local e, m = floor(v / 0x800000) % 256, v % 0x800000
  if e == 0 or e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32

-- ---- curves (pure) -----------------------------------------------------------------------------------
function M.curve(s, at, t)
  if not at or at == 0 or at + 0x0C > #s then return 1 end
  local mode = byte(s, at + 1) % 4
  if mode == 0 then return 1 end
  local n = byte(s, at + 2) or 0
  if n - 1 < 1 then return 1 end
  local v = at + 0x0C
  if t <= 0 then return f32(s, v) end
  if t >= 1 then return f32(s, v + (n - 1) * 4) end
  local m = n - 1
  local d = v + n * 4                 -- spans
  local i = 0
  while i < m - 1 and t >= f32(s, d + i * 4) do t = t - f32(s, d + i * 4); i = i + 1 end
  local span = f32(s, d + i * 4)
  local u = t * f32(s, d + (m + i) * 4)
  local k = d + 2 * m * 4             -- slopes / out tangents
  if mode == 2 then return f32(s, v + (i + 1) * 4) end
  if mode == 1 then return f32(s, v + i * 4) + f32(s, k + i * 4) * u end
  local u2 = u * u; local u3 = u2 * u
  local h01 = 3 * u2 - 2 * u3
  local h00, h10, h11 = 1 - h01, u3 - 2 * u2 + u, u3 - u2
  local r = h00 * f32(s, v + i * 4) + h01 * f32(s, v + (i + 1) * 4) + span * (h10 * f32(s, k + i * 4) + h11 * f32(s, k + (m + i) * 4))
  local lo = floor(byte(s, at + 1) / 4) % 2 == 1 and -1 or 0
  if r < lo then r = lo elseif r > 1 then r = 1 end
  return r
end

function M.colour(s, at, t)
  if not at or at == 0 or at + 0x0C > #s then return 128, 128, 128 end
  local n = byte(s, at + 1) or 0
  if n < 2 then return 128, 128, 128 end
  local c = at + 0x0C
  local function rgb(k) return byte(s, c + k * 4 + 1), byte(s, c + k * 4 + 2), byte(s, c + k * 4 + 3) end
  if t <= 0 then return rgb(0) end
  if t >= 1 then return rgb(n - 1) end
  local k, u = 0, t
  if n > 2 then
    local tm, inv = c + n * 4, c + 2 * n * 4
    while k < n - 2 and f32(s, tm + (k + 1) * 4) <= t do k = k + 1 end
    u = (t - f32(s, tm + k * 4)) * f32(s, inv + k * 4)
  end
  local r0, g0, b0 = rgb(k)
  local r1, g1, b1 = rgb(k + 1)
  return r0 + (r1 - r0) * u, g0 + (g1 - g0) * u, b0 + (b1 - b0) * u
end

-- ---- the bank (pure) -----------------------------------------------------------------------------------
function M.parse(s)
  if type(s) ~= "string" or u32(s, 0) ~= M.MAGIC then return nil, "magic" end
  local ng, nt = u16(s, 8), u16(s, 0x0A)
  if ng > 4096 or nt > 256 then return nil, "count" end
  local b = { s = s, texs = {}, rows = {}, texIx = {} }
  for t = 0, nt - 1 do
    local id = byte(s, 0x10 + t * 12 + 1)
    b.texs[t] = id
    if b.texIx[id] == nil then b.texIx[id] = t end
  end
  b.row0 = 0x10 + nt * 12
  for i = 0, ng - 1 do
    local r = b.row0 + i * 16
    b.rows[i] = { i = i, idx = u16(s, r), type = u32(s, r + 4), at = u32(s, r + 8), next = u32(s, r + 12) }
  end
  b.n = ng
  return b
end

function M.rowAt(b, off)
  if not off or off == 0 then return nil end
  local i = (off - b.row0) / 16
  return b.rows[i]
end

function M.children(b, row)
  local out, p, guard = {}, (row.type == 0) and u32(b.s, row.at + 0x138) or 0, 0
  while p ~= 0 and guard < 256 do
    local c = M.rowAt(b, p)
    if not c then break end
    out[#out + 1] = c
    p = c.next; guard = guard + 1
  end
  return out
end

function M.roots(b)
  local child = {}
  for i = 0, b.n - 1 do
    if b.rows[i].type == 0 then for _, c in ipairs(M.children(b, b.rows[i])) do child[c.i] = true end end
  end
  local out = {}
  for i = 0, b.n - 1 do if not child[i] then out[#out + 1] = b.rows[i] end end
  return out
end

-- 3 x 3 turns (row-major 9 numbers): x, then y, then z (RECONSTRUCTED order)
function M.euler(x, y, z)
  local cx, sx, cy, sy, cz, sz = cos(x), sin(x), cos(y), sin(y), cos(z), sin(z)
  return { cy * cz, sx * sy * cz - cx * sz, cx * sy * cz + sx * sz,
           cy * sz, sx * sy * sz + cx * cz, cx * sy * sz - sx * cz,
           -sy, sx * cy, cx * cy }
end
function M.apply(R, x, y, z)
  return R[1] * x + R[2] * y + R[3] * z, R[4] * x + R[5] * y + R[6] * z, R[7] * x + R[8] * y + R[9] * z
end
function M.mul3(A, B)
  local o = {}
  for r = 0, 2 do for c = 1, 3 do o[r * 3 + c] = A[r * 3 + 1] * B[c] + A[r * 3 + 2] * B[3 + c] + A[r * 3 + 3] * B[6 + c] end end
  return o
end

-- ---- the system (Ps35's interface: generator, update, done, particles) -------------------------------------
local Sys = {}
Sys.__index = Sys

function M.new(bank, groups, r, len)
  return setmetatable({ b = bank, s = bank.s, groups = groups or {}, nodes = {}, leaves = {}, particles = {}, t = 0,
    stopAt = math.max(1, len or 60), seed = ((r and r.id or 1) * 7919 + 17) % 2147483648 }, Sys)
end

function Sys:rand()
  self.seed = (self.seed * 1103515245 + 12345) % 2147483648
  return self.seed / 2147483648
end

local function texGroup(sys, id)
  local t = sys.b.texIx[id]
  if t == nil then return nil end
  local g = sys.groups[t + 1]
  local fr = g and (g.frames or g.images)
  if not (fr and #fr > 0) then return nil end
  return t, #fr
end

-- a node instance under `parent` (nil = the root)
function Sys:spawnNode(row, parent)
  if #self.nodes >= M.MAX_NODES then return nil end
  local s, a = self.s, row.at
  local flags = u32(s, a)
  local life = f32(s, a + 0x28)
  local n = { row = row, flags = flags, parent = parent, life = life, left = life, el = 0, acc = 0, emitted = 0,
    ax = f32(s, a + 0xDC), ay = f32(s, a + 0xE0), az = f32(s, a + 0xE4), r0x = 0, r0y = 0, r0z = 0, kids = M.children(self.b, row) }
  if not parent and flags % 2 == 1 then n.left = f32(s, a + 0x18) + f32(s, a + 0x1C); n.loop = true end
  -- the turn: +0xDC.. its start (x curves +0xE8.. when flag 0x80: absolute), else turning at +0xF4.. + r x +0x100..
  -- (rad / s) x curves +0x10C..; plus a random start turn per axis (flags 0x08 / 0x10 / 0x20)
  if floor(flags / 0x80) % 2 == 0 then
    n.avx = f32(s, a + 0xF4) + self:rand() * f32(s, a + 0x100)
    n.avy = f32(s, a + 0xF8) + self:rand() * f32(s, a + 0x104)
    n.avz = f32(s, a + 0xFC) + self:rand() * f32(s, a + 0x108)
  end
  if floor(flags / 0x08) % 2 == 1 then n.r0x = 2 * pi * self:rand() end
  if floor(flags / 0x10) % 2 == 1 then n.r0y = 2 * pi * self:rand() end
  if floor(flags / 0x20) % 2 == 1 then n.r0z = 2 * pi * self:rand() end
  if n.life <= 0 then n.life, n.left = 1e-3, 1e-3 end
  self.nodes[#self.nodes + 1] = n
  M.stats.nodes = M.stats.nodes + 1
  return n
end

-- `count` new leaves / nodes for each child of node instance n
-- xdopen30 (probe only, env unset = nothing changes): XD30SKIP="tractorbeam:0x140C,0x15A0" = child rows at those bank offsets (any
-- type; or "r47" = row index) of banks whose name contains the text before ':' are not emitted; XD30ROWS=1 prints each (bank, row,
-- type) once at first emit (XD30ROWS=<file> appends there instead).
do
  local sk = os.getenv and os.getenv("XD30SKIP")
  if sk and sk ~= "" then
    local nm, rest = sk:match("^([^:]*):(.*)$"); M.SKIP30 = { name = nm or "", rows = {} }
    for h in (rest or sk):gmatch("0x(%x+)") do M.SKIP30.rows[tonumber(h, 16)] = true end
    for i in ((rest or sk) .. ","):gmatch("r(%d+)[,%s]") do M.SKIP30.idx = M.SKIP30.idx or {}; M.SKIP30.idx[tonumber(i)] = true end -- "r47" = row index 47 (b.rows)
  end
  M.ROWS30 = os.getenv and os.getenv("XD30ROWS") or nil; if M.ROWS30 == "" then M.ROWS30 = nil end -- "1" = print, else a file to append to
end
local function skip30(self, c) -- xdopen30 (probe only)
  if M.ROWS30 then
    self.rows30 = self.rows30 or {}
    if not self.rows30[c.at] then
      self.rows30[c.at] = true
      if not self.ix30 then self.ix30 = {}; for i, rw in pairs(self.b and self.b.rows or {}) do self.ix30[rw] = i end end
      local s, a = self.s, c.at
      local line = ("ROWS30 %s r%s 0x%X type %d t %.2f fl 0x%X turn %.2f %.2f %.2f place %.1f %.1f %.1f"):format(tostring(self.bank40), tostring(self.ix30[c]), a, c.type or -1, self.t or 0,
        u32(s, a), f32(s, a + 4), f32(s, a + 8), f32(s, a + 0x0C), f32(s, a + 0x10), f32(s, a + 0x14), f32(s, a + 0x18))
      if c.type == 2 then local okM, X = pcall(require, "src.xd.Xd40Mesh30"); local rp = okM and X.rpFor and X.rpFor(self, u32(s, a + 0x4C)); if rp and rp.rot then line = line .. (" rp rot %.2f %.2f %.2f prim 0x%X face7 %s anim7 %s piv %s"):format(rp.rot[1], rp.rot[2], rp.rot[3], rp.prim or 0, tostring(rp.face7), tostring(rp.anim7 and true), tostring(rp.piv23)) end end
      local fh = M.ROWS30 ~= "1" and io.open(M.ROWS30, "a"); if fh then fh:write(line, "\n"); fh:close() else print(line) end
    end
  end
  local S = M.SKIP30
  if not S or not tostring(self.bank40 or ""):find(S.name, 1, true) then return false end
  if S.rows[c.at] then return true end
  if S.idx then
    if not self.ix30 then self.ix30 = {}; for i, rw in pairs(self.b and self.b.rows or {}) do self.ix30[rw] = i end end
    return S.idx[self.ix30[c] or -1] and true or false
  end
  return false
end
M.skip30 = skip30

function Sys:emit(n, count)
  local s = self.s
  for _, c in ipairs(n.kids) do
    if (M.SKIP30 or M.ROWS30) and skip30(self, c) then goto skip30 end -- xdopen30 (probe only)
    for ci = 1, count do
      if c.type == 0 then
        local kid = self:spawnNode(c, n)
        if kid and M.NODESHAPE40 ~= false then -- xd40b8: a child NODE takes the emitting node's spawn shape too (0x80133D34 -> 0x80134314 / N+0x74, as the leaves): its place in the parent's frame + a velocity. PSYCHIC's ring: row 3's cone (radius 40) turning with row 3 = row 4's ribbons orbit
          local okS, px, py, pz, vx, vy, vz = pcall(require("src.xd.Xd19Ptcl").spawn, f32, u16, s, n.row.at, n.emitted + ci - 1, function() return self:rand() end)
          if okS then kid.spx, kid.spy, kid.spz, kid.svx, kid.svy, kid.svz = px, py, pz, vx, vy, vz
            kid.drag40, kid.acx40, kid.acy40, kid.acz40 = f32(s, n.row.at + 0xA0), f32(s, n.row.at + 0xAC), f32(s, n.row.at + 0xB0), f32(s, n.row.at + 0xB4) end -- xd40b9: the emitter's drag / acceleration (0x8012FC00)
        end
      elseif c.type == 2 and M.MESH30 ~= false then -- xd40b30: a MESH row (class 0x80134E80, the 'rp' blocks: src/xd/Xd40Mesh30)
        local okM, X = pcall(require, "src.xd.Xd40Mesh30"); if okM then local okS, errS = pcall(X.spawn, self, n, c, M); if not okS then M.stats.mesh30err = tostring(errS) end end
      elseif (c.type == 1 and #self.leaves - (self.rib40n or 0) < M.MAX_QUADS) or (c.type == 6 and (M.STRIP40 == false and #self.leaves < M.MAX_QUADS or M.STRIP40 ~= false and (self.rib40n or 0) < M.MAX_RIBBON40)) then -- xd40b10: ribbon points in their own pool (PSYCHIC x528 needs ~2,100: at 500 its trails froze ~0.5 s in)
        if c.type == 6 and M.STRIP40 ~= false then self.rib40n = (self.rib40n or 0) + 1 end -- xd40b10
        local a = c.at
        local q = { row = c, node = n }
        if c.type == 1 then
          q.tex, q.frames = texGroup(self, u32(s, a + 0x54))
          local rr = self:rand()
          q.w, q.h = f32(s, a + 4) + rr * f32(s, a + 0x0C), f32(s, a + 8) + rr * f32(s, a + 0x10)
          q.wc, q.hc = u32(s, a + 0x14), u32(s, a + 0x18)
          local fl = u32(s, a)
          q.rot = floor(fl / 0x40) % 2 == 1 and 2 * pi * self:rand() or 0
          q.spin = f32(s, a + 0x28) + self:rand() * f32(s, a + 0x2C)
          q.mirror = floor(fl / 0x20) % 2 == 1 and self:rand() < 0.5
          q.c0, q.c1, q.ac = u32(s, a + 0x38), u32(s, a + 0x3C), u32(s, a + 0x40) -- colour curves (primary, environment), alpha curve
          q.blend37 = M.blendOf(u32(s, a + 0x48)) -- xd37b
          if self.uvMirror18 then q.mir18 = M.uvMirror18(fl, u16(s, a + 0x48), u16(s, a + 0x4A)) end -- xd40b18
          if self.uvMirror18 and M.BLEND18 then q.blend37, q.blend18 = M.blendOf18(fl), true end -- xd40b18: the blend from the row's flags & 7 (FROM CODE, see M.blendOf18)
          q.fl14 = fl -- xd39o14: the row's flags (0x200 faces the camera, see M.flat14)
          if M.ENV37 ~= false then -- xd37b: +0x3C is an environment curve only when it points inside the bank (x145's flames hold 0x93F94008 / 0x14044008 there: not offsets - round 18 drew them with a grey 128 environment = white-edged squares)
            if q.c1 and (q.c1 == 0 or q.c1 + 0x0C > #s) then q.c1 = nil end
            if q.c0 and (q.c0 == 0 or q.c0 + 0x0C > #s) then q.c0 = nil end
          end
          if self.open21 and M.TEV21 ~= false and not M.envOn21(fl) then q.c1 = nil end -- xd39o21: no 0x02000000 = the 1-stage TEV (CLR1 unused)
          if not self.open21 and M.ENV8 and q.c1 and not M.envOn21(fl) then q.c1 = nil; M.stats.env8 = (M.stats.env8 or 0) + 1 end -- xdmoves8: the same draw (0x8012E14C -> 0x80139274) for the battle banks: no 0x02000000 = no environment colour (EXPLOSION x80's user-side disc drew its env 5,101,255 = blue; Dolphin orange-red)
          q.tev21 = self.open21 and M.TEV21 ~= false or nil -- xd39o21: x1 colour (the code rule, see M.TEV21; open21 = Xd39Ptcl's banks only)
          if M.COL8 and not self.open21 and not (M.AURA40 and self.bank40 and self.bank40:find(M.AURA40.bank, 1, true)) then q.tev21 = true end -- xdmoves8: COL8 (A/B XD8COL=1) = the code's x1 for the battle banks too (not the aura bank)
        else
          q.tex, q.frames = texGroup(self, u32(s, a + 0x1C))
          q.w = f32(s, a + 4); q.h = q.w; q.wc = u32(s, a + 8); q.hc = q.wc
          q.rot, q.spin = 0, 0
          if M.STRIP40 ~= false then local okX, X = pcall(require, "src.xd.Xd40Strip"); if okX then X.spawn(self, q, n, s, a, f32, u32, M) end end -- xd40b8: a type-6 particle is a RIBBON point (0x8013831C: GX_TRIANGLESTRIP, two vertices each)
        end
        -- the spawn record (0x80133D34): life +0x20 + r x +0x24, speed +0x2C + r x +0x30 of the emitting node;
        -- the emission shape (+0x34..+0xA8, 0x80134314) is not read: a random direction (RECONSTRUCTED)
        local na = n.row.at
        q.life = math.max(1e-3, f32(s, na + 0x20) + self:rand() * f32(s, na + 0x24))
        local spd = f32(s, na + 0x2C) + self:rand() * f32(s, na + 0x30)
        local th, ph = 2 * pi * self:rand(), math.acos(2 * self:rand() - 1)
        q.vx, q.vy, q.vz = spd * math.sin(ph) * cos(th) * (n.wsx or 1), spd * math.cos(ph) * (n.wsy or 1), spd * math.sin(ph) * sin(th) * (n.wsz or 1)
        q.x, q.y, q.z, q.age = n.wx or 0, n.wy or 0, n.wz or 0, 0
        q.lv14x, q.lv14y, q.lv14z = q.vx, q.vy, q.vz -- xd39o14: the velocity in the emitting node's frame (M.flat14)
        if M.SHAPE19 ~= false then -- xd19: the emission shape read (Xd19Ptcl: 0x80134314 place + N+0x74 velocity), in the node's world scale
          local okS, px, py, pz, vx, vy, vz = pcall(require("src.xd.Xd19Ptcl").spawn, f32, u16, s, na, n.emitted + ci - 1, function() return self:rand() end)
          if okS then
            local sx, sy, sz = n.wsx or 1, n.wsy or 1, n.wsz or 1
            px, py, pz, vx, vy, vz = px * sx, py * sy, pz * sz, vx * sx, vy * sy, vz * sz
            q.lv14x, q.lv14y, q.lv14z = vx, vy, vz -- xd39o14: before the node's turn (M.flat14)
            if M.LEAFTURN12 ~= false and n.R then px, py, pz = M.apply(n.R, px, py, pz); vx, vy, vz = M.apply(n.R, vx, vy, vz); M.stats.leafTurn12 = (M.stats.leafTurn12 or 0) + 1 end -- xd40b12: FROM CODE (0x80133D34) the spawn record's place / velocity are in the emitting node's frame (only place-shape flag 0x100 / velocity flag 0x10 convert from world), so the node's world turn applies - FLAMETHROWER x325 row 1's turn (1.57, 0, 0) lays its +Y cone forward
            q.x, q.y, q.z = q.x + px, q.y + py, q.z + pz
            q.vx, q.vy, q.vz = vx, vy, vz
            M.stats.shaped = (M.stats.shaped or 0) + 1
          end
        end
        q.ks = n.wsx or 1
        if q.tex then self.leaves[#self.leaves + 1] = q end
      end
    end
    ::skip30:: -- xdopen30
  end
  n.emitted = n.emitted + count
end

-- xd37b: THE BILLBOARD'S BLEND (+0x48). The disc's billboards carry 0x04000400 (1,822) or 0x08000800 (1,153) there (11
-- 0x08000400, 10 0x04000000); the DARK ones (the Shadow aura's x145 rows 5 / 7: colour 15/6/30, 36/14/73 - the purple-
-- black smoke Dolphin shows round a Shadow POKeMON: kit xd/bfx1 frames/b224i f926-980) are the 0x0800 ones, the glows /
-- flames / sparks 0x0400. Read as the high half: 0x0400 = additive, 0x0800 = alpha-blended (RECONSTRUCTED from the data and
-- the frames: the GX blend call of the 3.2 draw is not traced). Round 18 drew every billboard additive: the dark smoke
-- came out as a bright purple column.
M.BLEND37 = true
-- xd40b14: the billboard colour bytes are NOT doubled (MEASURED by eye, kit bfx12 out/b14_col37ab.jpg): with the x2
-- FLAMETHROWER's prim 253/140/23 clamped to thin yellow streaks and HYPER BEAM's burst to white; without it both are
-- orange as in Dolphin (mvS1r 130 / 200, mvS2r 100..124); with none PSYCHIC's rings went dim. COL14: x2 only up to the
-- brightest channel's 255 (hueScale14: the hue kept, dark colours still doubled). The type-1 draw / TEV code is still not
-- traced. The aura bank (AURA40) keeps the plain x2 its look was matched with. COL14 = false: the old rule.
M.COL14 = true -- xd40b14
function M.hueScale14(r, g, b) local mx = math.max(r, g, b, 1); return math.max(1, math.min(2, 255 / mx)) end -- xd40b14: (pure) the x2 kept below the clamp, the hue kept
-- xd39o21, FROM CODE (the billboard draw 0x8012E14C -> TEV setup 0x80139274, GX state cache at -0x4C6C(r13); kit xd/open1
-- out/dis20_tev.txt, out/sim21_tev.txt): the TEV does NOT double. Every path sets ColorOp/AlphaOp ADD, bias 0, SCALE_1 (clamp on the
-- last stage). The call is 0x80139274(0, flags>>25 & 1, (flags & 0x100000) and (flags & 0xC00000) == 0xC00000) with flags = the
-- billboard row's word 0. Bit 0x02000000 clear: 1 stage, TEXC x RASC (CLR0), TEXA x RASA. Set: stage 0 TEXC x CLR0 -> REG0, stage 1
-- (chan COLOR1A1) REG0 + (1 - TEXC) x CLR1 = the PRIM / ENV lerp, alpha TEXA x CLR1A (= CLR0's alpha in RAM, live20). The vertex
-- colours are the curve bytes x node / 128 (RAM: burst CLR0 247/158/94 = the curve bytes, node 128). So the code rule = x1, and the
-- environment curve only when the row has 0x02000000 (every opening row with a c1 has it, every row without one lacks it: out/banks20.txt).
-- TEV21 applies it to the opening's banks (sys.open21, set by Xd39Ptcl only); the battle banks keep COL14 (by-eye tuned; PSYCHIC's rings - follow-up).
M.TEV21 = not (os.getenv and os.getenv("XD21TEV") == "0") -- xd39o21: XD21TEV=0 = before (COL14's lift)
M.ENV8 = not (os.getenv and os.getenv("XD8ENV") == "0") -- xdmoves8: the env rule above (FROM CODE) for the battle banks too; the x1 / COL14 colour scale left as it was. XD8ENV=0 = before
M.COL8 = not (os.getenv and os.getenv("XD8COL") == "0") -- xdmoves8: the battle billboards' colour bytes x1 (FROM CODE above) instead of COL14's lift -- xdmoves9: now the DEFAULT (XD8COL=0 = before): A/B vs Dolphin over 7 moves (kit xd/moves9 out/ab_1.jpg, ab_2.jpg: FLAMETHROWER, HYPER BEAM's burst, EXPLOSION orange like Dolphin mvS1r 200 / mvS2r 100..124 / 146 instead of yellow-white; PSYCHIC, FIRE BLAST, LEECH SEED, RAIN DANCE about equal); the aura bank keeps its x2
function M.envOn21(fl) return math.floor((fl or 0) / 0x2000000) % 2 == 1 end -- xd39o21: (pure) the row's flag 0x02000000 = the TEV's second (CLR1) stage
-- xd39o14, FROM CODE (the billboard draw 0x8012EE9C; kit xd/open1 out/dis13_bb.txt): only rows with flag 0x200 face the camera
-- (right / up = the camera's 0x80447130 / 0x80447124, or world Y with 0x400). WITHOUT 0x200 the quad is FLAT in the node's frame:
-- q = C_QUATRotAxisRad(Z, +0x50) x C_QUATRotAxisRad(Y, +0x4C) (0x800B38D8 / 0x800B3824), right = q X, up = q Y; when the
-- emitting node's row has flag 0x400 (draw arg r4 +0xFC -> flags; the owner of +0xFC RECONSTRUCTED as the node) both are first
-- turned by the euler quaternion (atan2(-vy, |vxz|), atan2(vx, vz), 0) (0x800E6AB8 / 0x8025C7F8 = qz qy qx) of the particle's
-- local velocity (+0x14..1C): +Z along the motion, so +0x4C = pi / 2 lays the width along it (streaks); then by the node's
-- quaternion (node +0x0C, PSMTXQuat 0x800B2ED8); flag 0x10 turns them in their plane by the particle's angle. Dolphin state
-- l11d2 (kit tools/p14.py / n14.py): tractorbeam_rel's rings (rows 8..16, no 0x200) sit in row 1's 60-degree-tilted plane -
-- Dolphin's big tilted ellipses at +86; the streak rows (lugiamouth 2..6, tractorbeam 49..53 / 62: +0x4C = 1.57, parents 0x400)
-- are radial rays (the port drew both as camera-facing billboards: round rings, horizontal streaks = the pink wedge).
-- Only for full13 systems (the opening's banks); battle unchanged. FLAT14 = false: every billboard faces the camera again.
M.FLAT14 = true
-- xdopen25, FROM CODE: THE BILLBOARD'S RENDER LAYER. The 3.2 billboard draw 0x8012E020 runs once per GS render context and
-- first tests the context's kind (+0x28, fixed when the context is made: 0x802AAAC0 r4; the main 3D context is kind 2,
-- 0x802A7410) against the row's flags: kind 0 = 0x08000000, 1 = 0x20000000, 2 = 0x10000000 OR none of 0xF8000800,
-- 3 = 0x40000000, 4 = 0x800, 5 = 0x80000000 - a row draws only in the contexts it names. shipsphere's rainbow rings (rows
-- 5 / 6 / 7, flags 0x0600AB88 / 0x0400AB88) are kind-4 rows; its centre glare (row 9, 0x1600A388) and gold rays (11 / 13 /
-- 15) are kind 2. Dolphin (N1200-1250) draws the rings OVER the hull and hides the glare behind it. RECONSTRUCTED (the kind-4
-- context's own set-up not traced): kind 4 = a layer drawn after the 3D scene without its depth - the port draws kind-4-only
-- billboards with no depth compare (ParticleDraw1.partHook25 -> Xd39Ptcl). Opening banks only (full13). XD25LAYER=0 = before.
M.LAYER25 = not (os.getenv and os.getenv("XD25LAYER") == "0")
function M.layers25(fl) -- (pure) the context kinds a billboard row draws in: a set { [kind] = true }
  fl = fl or 0
  local L = {}
  local function bit(m) return floor(fl / m) % 2 == 1 end
  if bit(0x08000000) then L[0] = true end
  if bit(0x20000000) then L[1] = true end
  if bit(0x10000000) or (not bit(0x08000000) and not bit(0x10000000) and not bit(0x20000000) and not bit(0x40000000) and not bit(0x80000000) and not bit(0x800)) then L[2] = true end
  if bit(0x40000000) then L[3] = true end
  if bit(0x800) then L[4] = true end
  if bit(0x80000000) then L[5] = true end
  return L
end
-- xd40b16: the same rule for BATTLE systems (Xd18Battle.bank sets sys.flat16; drawn by Xd39Ptcl's hook through SeqPlayer1's
-- system -> world map). FROM CODE as above (one billboard draw for every 3.2 system); the aura bank (AURA40, its look tuned
-- by eye on camera-facing quads) is left camera-facing. Env XD16FLAT=0 = before (battle billboards all camera-facing).
M.FLAT16 = not (os.getenv and os.getenv("XD16FLAT") == "0")
function M.flat14(sys, q, n, w, h)
  local fl = q.fl14
  if not fl or floor(fl / 0x200) % 2 == 1 then return nil end
  local s, a = sys.s, q.row.at
  local R0 = M.euler(0, f32(s, a + 0x4C), f32(s, a + 0x50))
  local rx, ry, rz = M.apply(R0, 1, 0, 0)
  local ux, uy, uz = M.apply(R0, 0, 1, 0)
  local nr = n and n.row and n.row.at
  if nr and floor(u32(s, nr) / 0x400) % 2 == 1 then
    local vx, vy, vz = q.lv14x or 0, q.lv14y or 0, q.lv14z or 0
    if vx * vx + vy * vy + vz * vz > 1e-12 then
      local Rv = M.euler(math.atan2(-vy, sqrt(vx * vx + vz * vz)), math.atan2(vx, vz), 0)
      rx, ry, rz = M.apply(Rv, rx, ry, rz)
      ux, uy, uz = M.apply(Rv, ux, uy, uz)
    end
  end
  local rot = q.rot or 0
  if floor(fl / 0x10) % 2 == 1 and rot ~= 0 then
    local c, sn = cos(rot), sin(rot)
    rx, ry, rz, ux, uy, uz = rx * c + ux * sn, ry * c + uy * sn, rz * c + uz * sn, ux * c - rx * sn, uy * c - ry * sn, uz * c - rz * sn
  end
  if n and n.R then
    rx, ry, rz = M.apply(n.R, rx, ry, rz)
    ux, uy, uz = M.apply(n.R, ux, uy, uz)
  end
  M.stats.flat14 = (M.stats.flat14 or 0) + 1
  return { rx * w, ry * w, rz * w, ux * h, uy * h, uz * h }
end
M.DARK_ALPHA40 = 0.4 -- xd40b-- xd40b5: THE SHADOW AURA's LOOK (bank x145, every aura sequence: 0x25 / 0x3A / 0xD9 / 0x87), by eye against Dolphin b224i
-- f926-980 (violet wisps hugging TEDDIURSA, the body readable through them; the port: pink-white additive blobs covering it):
-- the additive (0x0400) flames' colour scaled (R down most: pink -> violet; the sum no longer clips to white), the dark
-- (0x0800) smoke at its own alpha. RECONSTRUCTED gains (the 3.2 draw's TEV / blend set-up is not traced).
M.AURA40 = { bank = "/x145.", add = { 0.55, 0.5, 1.0 }, dark = 0.3, size = 0.65, size15 = 0.325 } -- xd40b15: size15 = the same billboards when full13 (FULL15) -- size: each billboard's (not the places: the wisps stay on the body)
do local e = os.getenv and os.getenv("XD40AURA"); if e then local a, b, c, d = e:match("([%d.]+),([%d.]+),([%d.]+),([%d.]+)"); if d then M.AURA40.add = { tonumber(a), tonumber(b), tonumber(c) }; M.AURA40.dark = tonumber(d) end end end -- kit A/B only
-- xd40b18: THE BILLBOARD'S TEXTURE RANGE + WRAP, FROM CODE: the instance maker 0x8012E79C reads row +0x44 / +0x46 / +0x48 /
-- +0x4A as s16 u0 / v0 / u1 / v1 (0x8012E830..0x8012E898: 1024 = 1.0; corners (u1,v1) (u0,v1) (u0,v0) (u1,v0)); the draw
-- set-up 0x8012E930 passes wrap S = MIRROR (2) when the row's flags hold 0x80 and wrap T = MIRROR when they hold 0x100,
-- else CLAMP, to 0x80138B7C -> 0x80101C48. So a row with u1 / v1 = 2048 (1,153 of the disc's billboards, the old "0x0800"
-- ones) shows its picture MIRRORED 2 x 2 - the real rule behind Xd18Battle's quarter-picture guess; a 0..1 row is never
-- mirrored. Set per system by Xd18Battle (sys.uvMirror18: battle systems, not the aura bank x145). XD18UVMIR=0 = before.
-- The 0..2 range is drawn as is (mir 7 = both axes 0..2, ParticleDraw1.mirrorQuad), so the quad's centre = the picture's
-- last row / column (a 0..2 mirrored range is symmetric: the corner order does not matter).
M.UVMIR18 = not (os.getenv and os.getenv("XD18UVMIR") == "0")
function M.uvMirror18(fl, u1, v1)
  local m = 0
  if (u1 or 0) >= 0x800 and u1 < 0x8000 and floor((fl or 0) / 0x80) % 2 == 1 then m = m + 1 end
  if (v1 or 0) >= 0x800 and v1 < 0x8000 and floor((fl or 0) / 0x100) % 2 == 1 then m = m + 2 end
  if m >= 2 then m = m + 4 end -- + 4: T over 0..2 (ParticleDraw1.mirrorQuad; Colosseum's texture matrix is T 1..3): the centre is the picture's LAST row - XD's quarter glows have their bright corner bottom-right (x235 tex4, x318 tex2: BR 255, TL 0)
  return m
end
-- xd40b18: THE BILLBOARD'S BLEND, FROM CODE: the draw 0x8012E14C reads the instance's row (+0x58) flags and calls
-- 0x80138E74(flags & 7), a jump table (0x803FC378) of GXSetBlendMode set-ups (+0x1644 type / +0x1648 src / +0x164C dst):
-- 0 BLEND SRCALPHA ONE (additive), 1 SUBTRACT, 2 BLEND SRCALPHA INVSRCALPHA (alpha), 3 BLEND ONE ZERO (opaque), 4..7 logic
-- ops. +0x48's high half (M.blendOf's 0x0400 / 0x0800) is NOT a blend: it is u1 (above). HYPER BEAM's / PSYCHIC's "dark
-- squares" (rows 0x...C8 = mode 0, u1 2.0) were drawn alpha at 0.4 - they are additive mirrored glows. Same gate as
-- uvMirror18 (battle systems, not the aura). XD18BLEND=0 = before. Opaque (3) drawn as alpha (RECONSTRUCTED).
M.BLEND18 = not (os.getenv and os.getenv("XD18BLEND") == "0")
function M.blendOf18(fl)
  local m = (fl or 0) % 8
  if m == 1 then return "sub" elseif m == 2 or m == 3 then return "alpha" end
  return "add"
end
function M.mirrorFor18(sys, q)
  if sys.uvMirror18 and q.mir18 then return q.mir18 > 0 and q.mir18 or nil end
  return sys.mirror and sys.mirror[q.tex] or nil
end
function M.blendOf(w)
  if M.BLEND37 == false or not w then return "add" end
  local hi = math.floor(w / 0x10000) % 0x10000
  if hi == 0x0800 then return M.DARK_BLEND37 or "alpha" end -- (subtract tried: green fringes on the grass, not Dolphin's)
  return "add"
end

function Sys:generator(gen)
  local b = self.b
  local row = b.rows[gen or 0]
  if not row or row.type ~= 0 then
    row = nil
    for _, x in ipairs(M.roots(b)) do if x.type == 0 then row = x; break end end
  end
  if not row then return false end
  local n = self:spawnNode(row, nil)
  if not n then return false end
  M.stats.started = M.stats.started + 1
  return true
end

local function stepNode(sys, n, dt)
  local s, a = sys.s, n.row.at
  local t = 1 - n.left / n.life
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  n.t = t
  local cr, cg, cb = M.colour(s, u32(s, a + 0x130), t)
  local al = M.curve(s, u32(s, a + 0x134), t)
  n.cr, n.cg, n.cb, n.ca = cr / 128, cg / 128, cb / 128, al
  local p = n.parent
  if p and p.cr then n.cr, n.cg, n.cb, n.ca = n.cr * p.cr, n.cg * p.cg, n.cb * p.cb, n.ca * p.ca end
  if floor(n.flags / 0x80) % 2 == 1 then
    n.ax = f32(s, a + 0xDC) * M.curve(s, u32(s, a + 0xE8), t)
    n.ay = f32(s, a + 0xE0) * M.curve(s, u32(s, a + 0xEC), t)
    n.az = f32(s, a + 0xE4) * M.curve(s, u32(s, a + 0xF0), t)
  elseif n.avx then
    n.ax = n.ax + n.avx * M.curve(s, u32(s, a + 0x10C), t) * dt
    n.ay = n.ay + n.avy * M.curve(s, u32(s, a + 0x110), t) * dt
    n.az = n.az + n.avz * M.curve(s, u32(s, a + 0x114), t) * dt
  end
  -- the place: +0xC4.. x curves +0xD0.. (0x80133B18: the spawn place + this, then the turn and scale)
  local lx = f32(s, a + 0xC4) * M.curve(s, u32(s, a + 0xD0), t)
  local ly = f32(s, a + 0xC8) * M.curve(s, u32(s, a + 0xD4), t)
  local lz = f32(s, a + 0xCC) * M.curve(s, u32(s, a + 0xD8), t)
  if n.spx then -- xd40b8: the spawn shape's place + velocity (NODESHAPE40)
    -- xd40b9, FROM CODE (the common step 0x8012FC00, per frame): velocity += the emitter's acceleration (+0xAC..B4) x dt
    -- (0x8012FD98), then x (1 - the emitter's drag +0xA0) (0x8012FDA8), then place += velocity x dt. PSYCHIC's row 3 (drag
    -- 0.03, -64 inward): the spokes travel ~36 of the 40 and stop at the body, as Dolphin's. The acceleration's turn
    -- (desc flag 0x100 = world, else the emitter's) is taken in the emitter's frame (RECONSTRUCTED).
    if M.DRAG40 ~= false then
      n.svx, n.svy, n.svz = n.svx + (n.acx40 or 0) * dt, n.svy + (n.acy40 or 0) * dt, n.svz + (n.acz40 or 0) * dt
      local dg = n.drag40 or 0
      if dg ~= 0 then n.svx, n.svy, n.svz = n.svx * (1 - dg), n.svy * (1 - dg), n.svz * (1 - dg) end
      n.spx, n.spy, n.spz = n.spx + n.svx * dt, n.spy + n.svy * dt, n.spz + n.svz * dt
      lx, ly, lz = lx + n.spx, ly + n.spy, lz + n.spz
    else
      lx, ly, lz = lx + n.spx + n.svx * n.el, ly + n.spy + n.svy * n.el, lz + n.spz + n.svz * n.el
    end
  end
  n.ksx = f32(s, a + 0x118) * M.curve(s, u32(s, a + 0x124), t)
  n.ksy = f32(s, a + 0x11C) * M.curve(s, u32(s, a + 0x128), t)
  n.ksz = f32(s, a + 0x120) * M.curve(s, u32(s, a + 0x12C), t)
  -- world (RECONSTRUCTED chain: the parent's place + its turn x its scale x this place; turns compose)
  local R = M.euler(n.r0x + n.ax, n.r0y + n.ay, n.r0z + n.az)
  if p and p.wx then
    local x, y, z = M.apply(p.R, lx * p.wsx, ly * p.wsy, lz * p.wsz)
    n.wx, n.wy, n.wz = p.wx + x, p.wy + y, p.wz + z
    n.wsx, n.wsy, n.wsz = n.ksx * p.wsx, n.ksy * p.wsy, n.ksz * p.wsz
    n.R = M.mul3(p.R, R)
  else
    n.wx, n.wy, n.wz = lx, ly, lz
    n.wsx, n.wsy, n.wsz = n.ksx, n.ksy, n.ksz
    n.R = R
  end
  -- emission into the children
  if #n.kids > 0 then
    local start, dur = f32(s, a + 0x18), f32(s, a + 0x1C)
    if n.el >= start and (dur > 1e-5 and n.el < start + dur or dur <= 1e-5 and not n.burst) then
      local rate = (f32(s, a + 0x0C) + sys:rand() * f32(s, a + 0x10)) * M.curve(s, u32(s, a + 0x14), t)
      local cnt
      if dur <= 1e-5 then cnt = floor(rate); n.burst = true
      else
        n.acc = n.acc + rate * dt
        cnt = floor(n.acc); n.acc = n.acc - cnt
      end
      if cnt == 0 and n.emitted == 0 then cnt = 1; n.acc = 0 end
      if cnt > 0 then sys:emit(n, math.min(cnt, 32)) end
    end
  end
  n.el = n.el + dt
  n.left = n.left - dt
  if n.left <= 0 then
    if n.loop and sys.t < sys.stopAt then
      n.left = n.left + f32(s, a + 0x1C); n.el = n.el - (f32(s, a + 0x28) - f32(s, a + 0x18))
      if n.left <= 0 then n.dead = true end
    else n.dead = true end
  end
end

function Sys:update()
  local dt = M.DT
  self.t = self.t + 1
  local i = 1
  while i <= #self.nodes do
    local n = self.nodes[i]
    if n.parent and n.parent.dead then n.dead = true end
    if not n.dead then stepNode(self, n, dt) end
    i = i + 1
  end
  local keep = {}
  for _, n in ipairs(self.nodes) do if not n.dead then keep[#keep + 1] = n end end
  self.nodes = keep
  local s, parts, live = self.s, {}, {}
  local strips40 = {} -- xd40b8
  for _, q in ipairs(self.leaves) do
    q.age = q.age + dt
    if q.age < q.life then
      live[#live + 1] = q
      if q.strip40 then q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt; strips40[#strips40 + 1] = q; goto ribbon40 end -- xd40b8: ribbon points go to Xd40Strip.build
      local t = q.age / q.life
      q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
      q.rot = q.rot + q.spin * dt
      local n = q.node
      local w = math.abs(q.w * M.curve(s, q.wc, t) * q.ks)
      local h = math.abs(q.h * M.curve(s, q.hc, t) * q.ks)
      local a = math.max(0, math.min(1, n.ca or 1))
      if w > 1e-4 and h > 1e-4 and a > 0.004 then
        -- the billboard's own colour curves (+0x38 primary, +0x3C environment: the TEV mixes them by the texel, as
        -- Colosseum's PRIM / ENV particles) and alpha curve (+0x40), times the node's colour (0x80 = 1.0)
        local r0, g0, b0, r1, g1, b1 = 255, 255, 255, nil, nil, nil
        if q.c0 and q.c0 ~= 0 then r0, g0, b0 = M.colour(s, q.c0, t) end
        if q.c1 and q.c1 ~= 0 then r1, g1, b1 = M.colour(s, q.c1, t) end
        if q.tev21 then M.stats.tev21 = (M.stats.tev21 or 0) + 1 -- xd39o21: the TEV's SCALE_1: the colour bytes as they are (x node / 128 below)
        elseif M.COL37 ~= false and not (M.COL14 and not (M.AURA40 and self.bank40 and self.bank40:find(M.AURA40.bank, 1, true))) then -- xd40b14: COL14 = no x2 except the aura bank (its AURA40 look was tuned with it) -- xd37b: the billboard's colour bytes are 0x80 = 1.0 like the node's (0x80132C94: x 2 / 256) - round 18 took them as 0xFF = 1.0 (the aura's flames at half brightness)
          if q.c0 and q.c0 ~= 0 then r0, g0, b0 = r0 * 2, g0 * 2, b0 * 2 end
          if r1 then r1, g1, b1 = r1 * 2, g1 * 2, b1 * 2 end
        elseif M.COL37 ~= false then -- xd40b14: x2 up to the brightest channel's 255 (the hue kept: FLAMETHROWER / HYPER BEAM orange, PSYCHIC's gold rings, not clamped white)
          if q.c0 and q.c0 ~= 0 then local k = M.hueScale14(r0, g0, b0); r0, g0, b0 = r0 * k, g0 * k, b0 * k end
          if r1 then local k = M.hueScale14(r1, g1, b1); r1, g1, b1 = r1 * k, g1 * k, b1 * k end
        end
        if q.blend37 == "sub" then r1 = nil end -- xd37b: subtracted unweighted (ParticleDraw1's GX_BM_SUBTRACT): texel x primary only, so the quad's edge subtracts nothing
        if q.ac and q.ac ~= 0 then a = a * math.max(0, math.min(1, M.curve(s, q.ac, t))) end
        if q.blend37 == "alpha" and M.DARK_ALPHA40 and not q.blend18 then a = a * M.DARK_ALPHA40 end -- xd40b: the dark (0x0800) rows fainter - Dolphin b224i shows wisps, not a black column (MEASURED by eye; the 3.2 draw's blend still not traced)
        local aura = M.AURA40 and self.bank40 and self.bank40:find(M.AURA40.bank, 1, true) -- xd40b5
        if aura then
          if q.blend37 == "alpha" then a = a * M.AURA40.dark / (M.DARK_ALPHA40 or 1)
          else r0, g0, b0 = r0 * M.AURA40.add[1], g0 * M.AURA40.add[2], b0 * M.AURA40.add[3]; if r1 then r1, g1, b1 = r1 * M.AURA40.add[1], g1 * M.AURA40.add[2], b1 * M.AURA40.add[3] end end
          M.stats.aura40 = (M.stats.aura40 or 0) + 1
        end
        local col = { math.min(255, r0 * (n.cr or 1)), math.min(255, g0 * (n.cg or 1)), math.min(255, b0 * (n.cb or 1)), 255 * a }
        local env = r1 and { math.min(255, r1 * (n.cr or 1)), math.min(255, g1 * (n.cg or 1)), math.min(255, b1 * (n.cb or 1)), M.ENV37 ~= false and 0 or 255 * a } or nil -- xd37b: the environment's alpha 0 (alpha = the texel's x the billboard's: Dolphin's soft-edged aura smoke, b224i)
        local flat14 = self.full13 and M.FLAT14 ~= false and M.FULL13 ~= false and q.fl14 and M.flat14(self, q, n, w, h) or nil -- xd39o14: a flat quad's half-extent vectors (M.flat14; drawn by Xd39Ptcl's hook)
        parts[#parts + 1] = { x = q.x, y = q.y, z = q.z, size = math.max(w, h) / 2 * (aura and (self.full13 and M.FULL13 ~= false and M.AURA40.size15 or M.AURA40.size) or 1) * (self.full13 and M.FULL13 ~= false and 2 or 1), ax = w / math.max(w, h), ay = h / math.max(w, h), -- xd39o13: full13 (the opening's banks, Xd39Ptcl) = the width is the HALF-extent (0x8012EE9C, see M.FULL13)
          tex = q.tex, pose = q.frames > 1 and floor(t * q.frames) % q.frames or 0, rot = q.rot, flipS = q.mirror,
          col = col, colT = col, colN = 0, colR = 0, kind = 0x400 + (q.blend37 == "alpha" and 0 or q.blend37 == "sub" and 0x800000 or 0x400000) + (env and 0x80 or 0), texOn = true, -- xd37b: the billboard's blend word
          env = env, envT = env, envN = 0, envR = 0, primEnv = env and true or nil, mirror = M.mirrorFor18(self, q), flat14 = flat14, flat16 = (flat14 and self.flat16 and not aura) or nil } -- xd39o14: flat14 -- xd40b16: flat16 = a battle system's flat quad (M.FLAT16; the aura bank stays camera-facing)
        if self.full13 and M.LAYER25 and q.fl14 then parts[#parts].lay25 = M.layers25(q.fl14) end -- xdopen25: the render layers the row draws in (M.layers25)
      end
      ::ribbon40::
    end
  end
  self.leaves = live
  self.rib40n = #strips40 -- xd40b10: the live ribbon points (their own pool, M.MAX_RIBBON40)
  self.particles = parts
  if #strips40 > 0 or self.strips40 then local okX, X = pcall(require, "src.xd.Xd40Strip"); self.strips40 = okX and X.build(self, strips40, M) or nil end -- xd40b8
  M.stats.quads = math.max(M.stats.quads, #parts)
  if self.mesh30q or self.mesh30 then local okX, X = pcall(require, "src.xd.Xd40Mesh30"); if okX then local okS, errS = pcall(X.step, self, dt, M); if not okS then M.stats.mesh30err = tostring(errS); self.mesh30q, self.mesh30 = nil, nil end end end -- xd40b30
end

function Sys:done() return #self.nodes == 0 and #self.leaves == 0 and not self.mesh30q and self.t > 0 end -- xd40b30: + live meshes

return M
