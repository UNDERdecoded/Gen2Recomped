-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b30: XD PARTICLE MESH ROWS (MESH30) - the GSparticle 3.2 generator TYPE 2 (class 0x80134E80), so far skipped by
-- Xd18Ptcl. HYPER BEAM's full-width beam across the target shot (Dolphin hb29 D161-201) is wzx_hakai_damage's bank x236:
-- 12 type-2 rows under 3 node groups, 4 rows each turned 0 / +45 / -45 / +90 degrees about the strip's long axis (a star
-- of crossed strips = the beam's body), each naming a KIND-3 texture row (the 'rp' blocks).
-- READ FROM THE DATA (the disc's bank at run time; nothing written to the repo):
--   * type-2 row (0x58 bytes, as the census' sibling offsets): +0x00 flags, +0x04..0x0C turn x / y / z (radians),
--     +0x10..0x18 place, +0x1C..0x24 scale, +0x4C the texture-row id (as a billboard's +0x54).
--   * the texture table row (12 bytes) kind 3 = an 'rp' block ('rp\0\0', +0x1C its size). Inside, tagged chunks
--     (tag byte + 3 zero bytes): A2 = a scene node (+0x10..0x18 scale, +0x34..0x3C turn in DEGREES: 0, -90, 0 on all
--     three of x236's = the strip laid along +Z); B1 = a mesh (+0x0E u16 vertex count, +0x10 positions (3 f32),
--     +0x14 vertex colours (RGBA8), +0x18 UVs (2 f32), offsets from the block); C1 = its texture (+0x14 the image
--     header: u16 w, u16 h, +5 GX format (1 = I8 on every one seen), the texels 0x80 after the header, GX 8x4 tiles).
--     x236: 8x128 / 128x128 I8 profiles across the strip, positions a 17 x 2 (or 17 x 3) grid 128 long (x -64..64) and
--     8 / 20 / 24 wide, the colours' alpha fading at both ends.
-- RECONSTRUCTED (the draw 0x801348B4 -> the GS model library 0x8028xxxx / 0x802Bxxxx is not traced): the grid's
-- triangles (rows of the leading run of equal y), the mesh following its node's world place / turn / scale (the
-- billboards stay where they spawned), its life = the emitting node's spawn life (+0x20 + r x +0x24, as the billboards),
-- the colour = vertex colour x the A2 node's colour (+0x9C) x the particle node's colour curve, the blend additive (texel I as alpha), the A2 chunks' animation
-- tracks (UV / colour keys) not run. XD30MESH=0: type-2 rows skipped again (before).
local M = {}
local function env(k) local ok, v = pcall(os.getenv, k); return ok and v or nil end
M.ON = env("XD30MESH") ~= "0"
M.MAX = 96 -- live mesh instances per system (safety net)
-- xdmoves7: EXPLOSION (wzx_daibakuhatsu_attack x80 / _damage x82) drew its domes as a solid white-yellow ball (user side:
-- a white-out). FROM THE DATA: the GS models come in PAIRS that differ only in the B1 byte +0x08 (2 / 4: x82 tex 3/5 domes,
-- tex 10/11 discs, x236 tex 2/3 strips) = one copy per face set (inner / outer); the port drew every face of both copies
-- (4 layers where the game draws 2). XD7MESH=0: before (equal-y grid, both faces). FACE7 = the screen winding a "2" mesh
-- keeps (RECONSTRUCTED: picked by eye vs Dolphin xm4_dol_explosion, the GS draw 0x8028A890 -> 0x802883B0 not traced).
M.GRID7 = env("XD7MESH") ~= "0"
M.FACE7 = tonumber(env("XD7FACE") or "") or -1 -- (-1: the foe shows through the dome's flame streaks, as Dolphin 226-246; 1 gave a bright rim)
M.stats7 = { culled = 0, kept = 0 }
M.stats = { parsed = 0, spawned = 0, built = 0, drawn = 0, bad = 0 }

local byte, floor, pi = string.byte, math.floor, math.pi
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

-- (pure) the GX I8 texels (8x4 tiles) of a w x h image at s offset o -> a row-major intensity list (1-based, y * w + x + 1)
function M.decodeI8(s, o, w, h)
  local out = {}
  local tw, th = floor((w + 7) / 8), floor((h + 3) / 4)
  local p = o
  for ty = 0, th - 1 do
    for tx = 0, tw - 1 do
      for yy = 0, 3 do
        for xx = 0, 7 do
          local x, y = tx * 8 + xx, ty * 4 + yy
          if x < w and y < h then out[y * w + x + 1] = byte(s, p + 1) or 0 end
          p = p + 1
        end
      end
    end
  end
  return out
end

-- xdmoves7 (pure): THE GS MODEL'S COLOUR KEYS, FROM THE DATA. The block's A0 chunk (+0x40) holds the timeline: +0x04 u32
-- frame count (EXPLOSION x82: 0x79 = 121), +0x08 u32 frames per second (0x3C = 60) - the draw 0x801348B4 hands the GS
-- library the instance's age (0x8028A8D4 -> 0x80288A7C: frame = age x fps, nothing evaluated past the last frame). Each
-- A2 node carries a COLOUR RECORD: u32 0x01000000, u16 cols / u16 rows (= the B1 grid), 2 offsets, 4 u32 key counts (R, G, B, A),
-- 4 offsets of (time 0..1, value) f32 pairs. x82 tex 3: R / G / B 4 flat keys of 1, A 16 keys 0 -> 1.12 (t 0.34) -> 0
-- (t 1) - the dome fades in and out over its 2 s; the port drew it at full alpha for the node's whole life.
-- RECONSTRUCTED: the nodes' records multiplied together, keys linear, alpha clamped to 1; the other A2 tracks (+0x180..,
-- 7- and 13-key curves; the UV record type 0) not run.
function M.anim7(s, off, size, res)
  if u32(s, off + 0x40) ~= 0xA0000000 then return end
  local frames, fps = u32(s, off + 0x44), u32(s, off + 0x48)
  if frames < 2 or frames > 100000 or fps < 1 or fps > 240 then return end
  local grid = res.cols * 65536 + res.rows
  local recs = {}
  local p = off + 0x40
  while p < off + size - 0x30 and #recs < 8 do
    if u32(s, p) == 0x01000000 and u32(s, p + 4) == grid then
      local curves, ok = {}, true
      for k = 0, 3 do
        local n, o = u32(s, p + 0x10 + k * 4), u32(s, p + 0x20 + k * 4)
        if n < 1 or n > 256 or o < 0x40 or o + n * 8 > size then ok = false; break end
        local c, last = {}, -1
        for i = 0, n - 1 do
          local t, v = f32(s, off + o + i * 8), f32(s, off + o + i * 8 + 4)
          if t < last - 1e-6 or t > 1.0001 or v ~= v or math.abs(v) > 16 then ok = false; break end
          last = t; c[#c + 1] = { t, v }
        end
        if not ok then break end
        curves[k + 1] = c
      end
      if ok then recs[#recs + 1] = curves; p = p + 0x30 else p = p + 4 end
    else p = p + 4 end
  end
  if #recs > 0 then res.anim7 = { frames = frames, fps = fps, recs = recs } end
end
local function key7(c, t)
  if t <= c[1][1] then return c[1][2] end
  for i = 2, #c do if t <= c[i][1] then local a, b = c[i - 1], c[i]; local d = b[1] - a[1]; return d > 1e-6 and a[2] + (b[2] - a[2]) * (t - a[1]) / d or b[2] end end
  return c[#c][2]
end
-- (pure) the colour multipliers r, g, b, a at an instance age (seconds); nil when the block has no keys
function M.colour7(rp, age)
  local A = rp and rp.anim7
  if not A then return nil end
  local fr = math.min(A.frames - 1, math.floor((age or 0) * A.fps))
  local t = fr / (A.frames - 1)
  local r, g, b, a = 1, 1, 1, 1
  for _, cv in ipairs(A.recs) do r, g, b, a = r * key7(cv[1], t), g * key7(cv[2], t), b * key7(cv[3], t), a * key7(cv[4], t) end
  return math.max(0, r), math.max(0, g), math.max(0, b), math.max(0, math.min(1, a))
end

-- xdmoves8 (pure): THE GS MODEL'S KEYFRAMES, FROM CODE (start.dol, the GS library's per-frame update 0x80288A7C):
--   * the A2 chunks are KEYS, in file order, +0x04 u32 = the key's frame (EXPLOSION x82 tex 3: 0 and 0x78 = 120); A1 +0x06
--     u16 = the key count. 0x802805C4: the first key whose frame >= the current frame = B, the one before = A,
--     t = (frame - A.frame) / (B.frame - A.frame) (0 when A = B); past the last key's frame nothing is drawn.
--     The frame itself (0x80288AE0): age x fps (A0 +0x08), A0 +0x14 byte 1 = loop over A0 +0x04 - 1 frames,
--     2 = clamp to the last; otherwise frame >= A0 +0x04 = not drawn.
--   * every animatable value of key A blends to key B's: (1 - t) x A + t x B, UNLESS key A carries a curve for that
--     channel: u8 count at A2 +0xBC + ch, u32 offset (from the 'rp' block) at A2 +0x104 + 4 x ch; the curve = anchors every
--     3 (t, v) f32 pairs (anchor, control, control, anchor ...): u = (t - a.t) / (next.t - a.t), the value = cubic Bezier
--     of the four v's at u (0x8027E5C0), before the first anchor its v, past the last the last v; x the channel's
--     multiplier in the A1 chunk.
--   * channels (0x8027E4F0 / 0x8027FC4C / 0x8027FDD0 / 0x8027F9F4): 0-2 scale (A2 +0x10, x A1 +0x38), 9-11 turn in
--     degrees (A2 +0x34, x A1 +0x44), 22/23 the texture's UV scale (A2 +0x5C, x A1 +0x54), 30/31 its UV shift (A2 +0x7C,
--     x A1 +0x50), 38-41 colour 0 RGBA8 (A2 +0x9C, curve x 255 clamped 0..255; animated only when A1 +0x1C != 0, else key
--     0's bytes). The texture matrix (0x80289144..0x80289318): B2 +0x0B = 0 -> scale(su, sv) x shift(-tu, -tv) (uv' =
--     s x (uv - t)), else shift x scale (uv' = s x uv - t).
--   x82 tex 3 (the foe-side dome): UV scale -3 / 2 (the flame strip 3 times round, twice up), UV shift v 0 -> 2 on a curve
--   (the flames ride up the dome), colour 243,165,64 (orange) with alpha 0 -> 255 (t 0.2) -> 0 (t 0.92).
-- NOT PORTED: channels 3-8 / 12-21 / 24-29 / 32-37 / 42+ (other node values, colour 1 +0xAC), the per-row / per-column
-- vertex colours (A2 +0x23C record, 0x8027EF04), B1 +0x08 modes 8 / 10 (fixed / env texture matrices). XD8KEYS=0: before.
M.KEYS8 = env("XD8KEYS") ~= "0"
M.REC8 = env("XD8REC") ~= "0" -- keep the xdmoves7 record keys (anim7) on keyed models too (their reader in the GS lib not found)
-- xdmoves9, FROM CODE (the GS draw 0x802883B0, per node; A1 = the node record the loader 0x8028954C points each entry at):
--   * A1 +0x13 == 1 gates the A2 +0x23C COLOUR RECORD (0x80288580: +0x14 0 = the per-column (+0x23C mode 0, +0x240 count,
--     +0x244) or per-row (mode 1, +0x242 count, +0x248) RGBA lists lerped between keys A / B by the key t (0x8027EF04), then
--     REPLACING the vertex colours row- or column-wise, alpha x the ch-15 value (0x802866B4); +0x14 1 = its 4 curves, 0x802803C8).
--     With +0x13 == 0 the record is NOT read: the vertex colours are B1's (+0x14 list) and 0x80286B54 sets their ALPHA =
--     B1 alpha x ch15 when A1 +0x14 == 1, = 255 x ch15 when 0 (B1 alpha ignored) - B1 +0x08 == 5 skips this.
--   * ch 12-15 = the RGBA bytes at A2 +0x40 (curve count +0xBC + ch, offset +0x104 + 4 ch as the others); ch 15 (0x80280258):
--     the curve x 255 clamped 0..255 / 255, else the lerp of the keys' +0x43 bytes / 255.
--   EXPLOSION: no x80 / x82 node has A1 +0x13 = 1 (only ~20 of the disc's ~330 keyed models do; tools/a1flags9.py) - the port
--   faded x82 tex 3 / 5 (the domes) by their unread record's alpha curve; x82 tex 10 / 11 (the growing discs, 7-key ch-15
--   curves) and tex 14 (13 keys) stayed at full alpha all along. XD9A1=0: before.
M.A1F9 = env("XD9A1") ~= "0"
local CH8 = { 0, 1, 2, 9, 10, 11, 22, 23, 30, 31, 38, 39, 40, 41 }
if M.A1F9 then CH8 = { 0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 22, 23, 30, 31, 38, 39, 40, 41 } end -- xdmoves9: + colour 1 (A2 +0x40)
function M.keys8(s, off, size, res)
  if u32(s, off + 0x40) ~= 0xA0000000 then return end
  local frames, fps, mode = u32(s, off + 0x44), u32(s, off + 0x48), byte(s, off + 0x54 + 1)
  if frames < 1 or frames > 100000 or fps < 1 or fps > 240 then return end
  local a1, a2 = nil, {}
  local p = off + 0x40
  while p < off + size - 0x30 do
    local tag = byte(s, p + 1)
    if byte(s, p + 2) == 0 and byte(s, p + 3) == 0 and byte(s, p + 4) == 0 then
      if tag == 0xA1 and not a1 then a1 = p
      elseif tag == 0xA2 and a1 then a2[#a2 + 1] = p; p = p + 0x27C
      elseif tag == 0xB1 then break end
    end
    p = p + 4
  end
  if not a1 or #a2 == 0 then return end
  local nk = math.min(#a2, u16(s, a1 + 6))
  if nk < 1 then return end
  local mult = {}
  for i = 0, 7 do mult[i] = f32(s, a1 + 0x38 + i * 4) end
  local K = { frames = frames, fps = fps, mode = mode, colAnim = byte(s, a1 + 0x1C + 1) ~= 0, keys = {},
    mul = { [0] = mult[0], [1] = mult[0], [2] = mult[0], [9] = mult[3], [10] = mult[3], [11] = mult[3],
      [22] = mult[7], [23] = mult[7], [30] = mult[6], [31] = mult[6], [38] = 255, [39] = 255, [40] = 255, [41] = 255,
      [12] = 255, [13] = 255, [14] = 255, [15] = 255 } } -- xdmoves9: ch 12-15 (0x80280258: curve x 255)
  K.f13, K.f14 = byte(s, a1 + 0x13 + 1), byte(s, a1 + 0x14 + 1) -- xdmoves9: the A1 colour-record gate / vertex-alpha mode (see M.A1F9)
  for k = 1, nk do
    local q = a2[k]
    local key = { frame = u32(s, q + 4), v = {}, cv = {} }
    for i = 0, 2 do key.v[i] = f32(s, q + 0x10 + i * 4); key.v[9 + i] = f32(s, q + 0x34 + i * 4) end
    key.v[22], key.v[23] = f32(s, q + 0x5C), f32(s, q + 0x60)
    key.v[30], key.v[31] = f32(s, q + 0x7C), f32(s, q + 0x80)
    for i = 0, 3 do key.v[38 + i] = byte(s, q + 0x9C + i + 1) end
    for i = 0, 3 do key.v[12 + i] = byte(s, q + 0x40 + i + 1) end -- xdmoves9: colour 1 bytes (ch 15 = the vertex alpha scale)
    for _, ch in ipairs(CH8) do
      local n, o = byte(s, q + 0xBC + ch + 1), u32(s, q + 0x104 + ch * 4)
      if n and n > 0 and o >= 0x40 and o + n * 8 <= size then
        local pts = {}
        for i = 0, n - 1 do pts[#pts + 1] = { f32(s, off + o + i * 8), f32(s, off + o + i * 8 + 4) } end
        key.cv[ch] = pts
      end
    end
    K.keys[k] = key
  end
  local q = res.b2off8 -- (set by parseRp: the B2 chunk) +0x0B = the texture-matrix order
  K.order = q and byte(s, q + 0x0B + 1) or 0
  res.keys8 = K
end
-- (pure) a curve's value at t (0x8027E5C0: anchors every 3 points, cubic Bezier of the v's, u linear in t)
function M.track8(pts, t)
  local n = #pts
  local m = math.floor((n - 1) / 3) + 1
  local k = 0
  while k < m and not (t < pts[k * 3 + 1][1]) do k = k + 1 end
  if k == 0 then return pts[1][2] end
  if k == m then return pts[(m - 1) * 3 + 1][2] end
  local a, c1, c2, b = pts[(k - 1) * 3 + 1], pts[(k - 1) * 3 + 2], pts[(k - 1) * 3 + 3], pts[k * 3 + 1]
  if not (c1 and c2 and b) then return a[2] end
  local d = b[1] - a[1]
  local u = d ~= 0 and (t - a[1]) / d or 0
  local w = 1 - u
  return a[2] * w * w * w + 3 * c1[2] * u * w * w + 3 * c2[2] * u * u * w + b[2] * u * u * u
end
-- (pure) the keyed values at an instance age (seconds): { [ch] = value } or false (past the timeline: not drawn); nil = no keys
function M.eval8(rp, age)
  local K = rp and rp.keys8
  if not K then return nil end
  local f = math.floor((age or 0) * K.fps + 1e-6)
  if K.mode == 1 and K.frames > 1 then f = f % (K.frames - 1)
  elseif K.mode == 2 then f = math.min(f, K.frames - 1) end
  if f >= K.frames then return false end
  local ks = K.keys
  local bi
  for i = 1, #ks do if f <= ks[i].frame then bi = i; break end end
  if not bi then return false end
  local ai = math.max(1, bi - 1)
  local A, B = ks[ai], ks[bi]
  local t = (ai ~= bi and B.frame ~= A.frame) and (f - A.frame) / (B.frame - A.frame) or 0
  local out = {}
  for _, ch in ipairs(CH8) do
    local cv = A.cv[ch]
    local v
    if cv then
      v = M.track8(cv, t) * (K.mul[ch] or 1)
      if ch >= 38 or (ch >= 12 and ch <= 15) then v = math.max(0, math.min(255, v)) end -- xdmoves9: + ch 12-15
    else v = (1 - t) * A.v[ch] + t * B.v[ch] end
    out[ch] = v
  end
  if not K.colAnim then for i = 38, 41 do out[i] = ks[1].v[i] end end
  return out
end
-- (pure) the texture matrix applied to one UV (s = scale, t = shift; order 0: s x (uv - t), else s x uv - t)
function M.uv8(ev, order, u, v)
  local su, sv, tu, tv = ev[22], ev[23], ev[30], ev[31]
  if order == 0 then return su * (u - tu), sv * (v - tv) end
  return su * u - tu, sv * v - tv
end

-- (pure) one 'rp' block at s offset off -> { verts = { {x,y,z, r,g,b,a, u,v} }, cols, rows, tex = { w, h, fmt, i8 }, rot, scl }
local cache = setmetatable({}, { __mode = "k" })
function M.parseRp(s, off)
  if type(s) ~= "string" or u32(s, off) ~= 0x72700000 then return nil, "magic" end
  local size = u32(s, off + 0x1C)
  if size < 0x40 or off + size > #s then return nil, "size" end
  local res = { rot = { 0, 0, 0 }, scl = { 1, 1, 1 } }
  local p = off + 0x40
  while p < off + size - 0x30 do
    local tag = byte(s, p + 1)
    if byte(s, p + 2) == 0 and byte(s, p + 3) == 0 and byte(s, p + 4) == 0 then
      if tag == 0xA2 and not res.verts then
        res.scl = { f32(s, p + 0x10), f32(s, p + 0x14), f32(s, p + 0x18) }
        -- the node's colours: +0x9C RGBA (x236: blue 6/46/230, indigo 19/32/151, orange 248/86/9 - the beam's bands), +0xAC a
        -- darker one (1/16/54 ...; its TEV use not traced, not used). Alpha byte 0 on some (x235) = taken as opaque.
        res.c0 = { byte(s, p + 0x9C + 1), byte(s, p + 0x9C + 2), byte(s, p + 0x9C + 3) }
        if res.c0[1] + res.c0[2] + res.c0[3] == 0 then res.c0 = nil end -- none: white
        res.rot = { f32(s, p + 0x34) * pi / 180, f32(s, p + 0x38) * pi / 180, f32(s, p + 0x3C) * pi / 180 }
      elseif tag == 0xB1 and not res.verts then
        local nv = u16(s, p + 0x0E)
        local po, co, uo = u32(s, p + 0x10), u32(s, p + 0x14), u32(s, p + 0x18)
        if nv > 0 and nv < 4096 and po > 0 and po + nv * 12 <= size then
          local v = {}
          for i = 0, nv - 1 do
            local q = off + po + i * 12
            local r, g, b, a = 255, 255, 255, 255
            if co > 0 and co + nv * 4 <= size then r, g, b, a = byte(s, off + co + i * 4 + 1, off + co + i * 4 + 4) end
            local uu, vv = 0, 0
            if uo > 0 and uo + nv * 8 <= size then uu, vv = f32(s, off + uo + i * 8), f32(s, off + uo + i * 8 + 4) end
            v[i + 1] = { f32(s, q), f32(s, q + 4), f32(s, q + 8), r, g, b, a, uu, vv }
          end
          local cols = 1
          while cols < nv and math.abs(v[cols + 1][2] - v[1][2]) < 1e-4 do cols = cols + 1 end
          -- xdmoves7: THE GRID FROM THE B1 HEADER (+0x0A u16 segments, +0x0C u16 rows - 1; cols x rows = +0x0E exactly on
          -- every B1 seen: x236 17x2 / 17x3, x80 / x82 domes 21x9, cones 33x8, discs 33x4, rings 25x2). The equal-y run
          -- above only worked when row 0 is a pole or a straight edge; EXPLOSION's discs / cones (rows = circles in x-y)
          -- were dropped ("mesh"). +0x08: 2 / 4 = the face set drawn (see M.faceOf), +0x09 3 = a normal array (+0x1C).
          if M.GRID7 then
            local hc, hr = u16(s, p + 0x0A) + 1, u16(s, p + 0x0C) + 1
            if hc >= 2 and hr >= 2 and hc * hr == nv then cols = hc end
            res.face7 = byte(s, p + 0x09) -- (1-based byte: +0x08)
          end
          if cols >= 2 and nv % cols == 0 then res.verts, res.cols, res.rows = v, cols, nv / cols end
        end
      elseif tag == 0xB2 and not res.b2off8 then res.b2off8 = p -- xdmoves8: the material chunk (+0x0B texture-matrix order)
      elseif tag == 0xC1 and not res.tex then
        local ho = u32(s, p + 0x14)
        if ho > 0 and ho + 0x80 < size then
          local w, h, fmt = u16(s, off + ho), u16(s, off + ho + 2), byte(s, off + ho + 6)
          if w > 0 and h > 0 and w <= 1024 and h <= 1024 and fmt == 1 and ho + 0x80 + w * h <= size then
            res.tex = { w = w, h = h, fmt = fmt, i8 = M.decodeI8(s, off + ho + 0x80, w, h) }
          end
        end
      end
    end
    p = p + 4
  end
  if not res.verts then return nil, "mesh" end
  if M.GRID7 then M.anim7(s, off, size, res) end -- xdmoves7
  if M.KEYS8 then M.keys8(s, off, size, res) end -- xdmoves8
  M.stats.parsed = M.stats.parsed + 1
  return res
end

local function rpFor(sys, id)
  local b = sys.b
  local c = cache[b]
  if not c then c = {}; cache[b] = c end
  if c[id] ~= nil then return c[id] or nil end
  local t = b.texIx and b.texIx[id]
  local rp = false
  if t ~= nil then
    local o = 0x10 + t * 12
    if u32(b.s, o + 4) == 3 then rp = M.parseRp(b.s, u32(b.s, o + 8)) or false end
  end
  c[id] = rp
  return rp or nil
end
M.rpFor = rpFor

-- Xd18Ptcl.Sys:emit's hook for a type-2 child row c of node instance n
function M.spawn(sys, n, c, P)
  if not M.ON or sys.open21 then return end -- the XD opening's banks (Xd39Ptcl, open21) are left as they were (their dome / column / rays not checked against Dolphin yet)
  sys.mesh30q = sys.mesh30q or {}
  if #sys.mesh30q >= M.MAX then return end
  local s, a = sys.s, c.at
  local rp = rpFor(sys, u32(s, a + 0x4C))
  if not rp then M.stats.bad = M.stats.bad + 1; M.stats.badBank = tostring(sys.bank40); return end -- an 'rp' shape not read yet (not a B1 grid): skipped as before
  local na = n.row.at
  local q = { node = n, rp = rp, age = 0,
    life = math.max(1e-3, f32(s, na + 0x20) + sys:rand() * f32(s, na + 0x24)),
    R = P.euler(f32(s, a + 4), f32(s, a + 8), f32(s, a + 0x0C)),
    px = f32(s, a + 0x10), py = f32(s, a + 0x14), pz = f32(s, a + 0x18),
    sx = f32(s, a + 0x1C), sy = f32(s, a + 0x20), sz = f32(s, a + 0x24) }
  if q.sx == 0 and q.sy == 0 and q.sz == 0 then q.sx, q.sy, q.sz = 1, 1, 1 end
  q.Rrp = P.euler(rp.rot[1], rp.rot[2], rp.rot[3])
  sys.mesh30q[#sys.mesh30q + 1] = q
  M.stats.spawned = M.stats.spawned + 1
end

-- Xd18Ptcl.Sys:update's hook: age the meshes, build their vertices in the system's space -> sys.mesh30
function M.step(sys, dt, P)
  local list = sys.mesh30q
  if not list then sys.mesh30 = nil; return end
  local live, out = {}, {}
  for _, q in ipairs(list) do
    q.age = q.age + dt
    if q.age < q.life then
      live[#live + 1] = q
      local n = q.node
      if n and n.wx and not n.dead then q.nwx, q.nwy, q.nwz, q.nR, q.ns = n.wx, n.wy, n.wz, n.R, { n.wsx or 1, n.wsy or 1, n.wsz or 1 }; q.col = { n.cr or 1, n.cg or 1, n.cb or 1, n.ca or 1 } end
      if q.nR then
        local rp, verts = q.rp, {}
        local ca = math.max(0, math.min(1, q.col[4]))
        local c0 = rp.c0 or { 255, 255, 255 }
        local kr, kg, kb = c0[1] / 255 * q.col[1], c0[2] / 255 * q.col[2], c0[3] / 255 * q.col[3]
        local ev = M.eval8(rp, q.age) -- xdmoves8: the GS model's keyframes (false = past its timeline: not drawn)
        if ev == false then ca = 0 end
        local Rk, sc = q.Rrp, rp.scl
        if ev then -- xdmoves8: colour 0 (RGB replaces the static c0 unless it is black = white as before; alpha only when animated), scale, turn
          if rp.c0 then kr, kg, kb = ev[38] / 255 * q.col[1], ev[39] / 255 * q.col[2], ev[40] / 255 * q.col[3] end
          if rp.keys8.colAnim then ca = ca * ev[41] / 255 end
          sc = { ev[0], ev[1], ev[2] }
          Rk = P.euler(ev[9] * pi / 180, ev[10] * pi / 180, ev[11] * pi / 180)
        end
        local K9 = M.A1F9 and rp.keys8 -- xdmoves9: the A1 gates (FROM CODE, see M.A1F9)
        if (not ev or M.REC8) and not (K9 and K9.f13 ~= 1) then local r7, g7, b7, a7 = M.colour7(rp, q.age); if r7 then kr, kg, kb, ca = kr * r7, kg * g7, kb * b7, ca * a7 end end -- xdmoves7: the GS model's colour keys -- xdmoves9: only when A1 +0x13 == 1
        local va9, vs9 = nil, 1 -- xdmoves9: vertex alpha = (A1 +0x14 == 1 and B1 alpha or 255) x ch15 (0x80286B54; B1 +0x08 == 5 untouched)
        if K9 and ev and K9.f13 ~= 1 and rp.face7 ~= 5 then vs9 = (ev[15] or 255) / 255; if K9.f14 ~= 1 then va9 = 255 end end
        if ca * vs9 > 0.004 then
          for i, v in ipairs(rp.verts) do
            local x, y, z = P.apply(Rk, v[1] * sc[1], v[2] * sc[2], v[3] * sc[3])
            x, y, z = P.apply(q.R, x * q.sx, y * q.sy, z * q.sz)
            x, y, z = x + q.px, y + q.py, z + q.pz
            x, y, z = P.apply(q.nR, x * q.ns[1], y * q.ns[2], z * q.ns[3])
            local tu, tv = v[8], v[9]
            if ev then tu, tv = M.uv8(ev, rp.keys8.order, tu, tv) end -- xdmoves8: the texture matrix (UV scale / shift)
            verts[i] = { q.nwx + x, q.nwy + y, q.nwz + z, math.min(1, v[4] / 255 * kr), math.min(1, v[5] / 255 * kg), math.min(1, v[6] / 255 * kb), math.min(1, (va9 or v[7]) / 255 * vs9) * ca, tu, tv } -- xdmoves9: va9 / vs9
          end
          out[#out + 1] = { rp = rp, verts = verts, wrap8 = ev and true or nil }
          M.stats.built = M.stats.built + 1
        end
      end
    end
  end
  sys.mesh30q = #live > 0 and live or nil
  sys.mesh30 = #out > 0 and out or nil
end

-- (pure) the grid's triangle list (1-based vertex indices)
function M.triangles(cols, rows)
  local t = {}
  for r = 0, rows - 2 do
    for c = 0, cols - 2 do
      local a, b = r * cols + c + 1, r * cols + c + 2
      local d, e = (r + 1) * cols + c + 1, (r + 1) * cols + c + 2
      t[#t + 1] = a; t[#t + 1] = b; t[#t + 1] = d
      t[#t + 1] = b; t[#t + 1] = e; t[#t + 1] = d
    end
  end
  return t
end

-- xdmoves7 (pure): the grid triangles a copy draws: B1 +0x08 = 2 keeps the triangles whose screen winding sign is
-- M.FACE7, 4 the other sign, anything else all of them. mv = screen vertices { x, y, ... } (1-based like tris30).
function M.faceOf(rp)
  if not M.GRID7 then return nil end
  local f = rp and rp.face7
  if not rp.anim7 then return nil end -- only the keyed (A0 timeline) models: HYPER BEAM's x236 strips (no colour records) keep both faces as judged vs Dolphin hb29 (a lone "4" strip, x236 tex 1, would vanish from one side - not checked)
  if f == 2 then return M.FACE7 elseif f == 4 then return -M.FACE7 end
  return nil
end
function M.faceTris(rp, mv)
  local tris = rp.tris30
  local want = M.faceOf(rp)
  if not want then return tris end
  local out = {}
  for i = 1, #tris - 2, 3 do
    local a, b, c = mv[tris[i]], mv[tris[i + 1]], mv[tris[i + 2]]
    local area = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
    if (area >= 0 and 1 or -1) == want then out[#out + 1] = tris[i]; out[#out + 1] = tris[i + 1]; out[#out + 1] = tris[i + 2]; M.stats7.kept = M.stats7.kept + 1
    else M.stats7.culled = M.stats7.culled + 1 end
  end
  return out
end

local images = setmetatable({}, { __mode = "k" })
local function imageFor(rp)
  local tex = rp.tex
  if not tex then return nil end
  local img = images[rp]
  if img ~= nil then return img or nil end
  local ok, res = pcall(function()
    local d = love.image.newImageData(tex.w, tex.h)
    for y = 0, tex.h - 1 do for x = 0, tex.w - 1 do d:setPixel(x, y, 1, 1, 1, (tex.i8[y * tex.w + x + 1] or 0) / 255) end end
    local im = love.graphics.newImage(d)
    im:setWrap("clamp", "clamp")
    return im
  end)
  images[rp] = ok and res or false
  return ok and res or nil
end

-- ParticleDraw1's hook: each mesh projected and drawn as triangles (additive)
function M.draw(g, sys, project, world)
  local list = sys and sys.mesh30
  if not (list and #list > 0) or not (love and love.graphics and love.graphics.newMesh) then return end
  g.setShader()
  g.setBlendMode("add", "alphamultiply")
  g.setColor(1, 1, 1, 1)
  for _, m in ipairs(list) do
    local rp = m.rp
    local mv, ok = {}, true
    for _, v in ipairs(m.verts) do
      local x, y, z = v[1], v[2], v[3]
      if world then x, y, z = world({ x = x, y = y, z = z }) end
      local sx, sy = project(x, y, z)
      if not sx then ok = false; break end
      mv[#mv + 1] = { sx, sy, v[8], v[9], v[4], v[5], v[6], v[7] }
    end
    if ok and #mv >= 4 then
      local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
      for _, q in ipairs(mv) do x0, y0, x1, y1 = math.min(x0, q[1]), math.min(y0, q[2]), math.max(x1, q[1]), math.max(y1, q[2]) end
      M.lastBox = ("%.0f,%.0f..%.0f,%.0f"):format(x0, y0, x1, y1) -- (diagnostic: the last mesh's screen box)
      rp.tris30 = rp.tris30 or M.triangles(rp.cols, rp.rows)
      local map = M.faceTris(rp, mv) -- xdmoves7: one face set per copy (B1 +0x08)
      local okM, mesh = pcall(love.graphics.newMesh, mv, "triangles", "stream")
      if okM and mesh and #map >= 3 then
        pcall(mesh.setVertexMap, mesh, map)
        local img = imageFor(rp)
        if img then
          if m.wrap8 and not rp.wrap8set then pcall(img.setWrap, img, "repeat", "repeat"); rp.wrap8set = true end -- xdmoves8: the texture matrix scales / shifts past 0..1 (GX repeat)
          mesh:setTexture(img)
        end
        g.draw(mesh)
        M.stats.drawn = M.stats.drawn + 1
      end
    end
  end
end

function M.install()
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  if PD.meshHook30 then return end
  PD.meshHook30 = function(...) return M.draw(...) end
end

return M
