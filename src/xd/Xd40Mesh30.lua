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
-- xdopen22: the opening's banks (Xd39Ptcl, sys.open21) skipped their type-2 rows; Dolphin l11d2 shows a blue flame column + pink beam
-- under scene 11's burst (lugiamouth / tractorbeam_rel type-2 rows) that the port never drew. OPEN22 = draw them as the battle's.
-- A/B (kit xd/open1 out/o22_sbs_mesh.jpg, Dolphin d2 / o2 N1160 vs port runs o22b off / o22c on): tractorbeam_rel's 20 meshes give the
-- big purple dome over the ship (Dolphin's from ~cam 60) and the blue glow in the burst. XD22MESH=0 = before (skipped).
M.OPEN22 = env("XD22MESH") ~= "0"
-- xdopen22: tractorbeam_rel's dome = 12 UNKEYED models (row flags 0x10010040, blend 0 = additive) in face pairs (B1 +0x08 2 / 4) - faceOf
-- kept both faces of both copies for unkeyed models (x236's rule), 4 layers: scene 15 (camera by the dome) went white-pink where Dolphin
-- is a dim purple. FACE22 culls the opening's unkeyed pairs like the keyed ones (RECONSTRUCTED as FACE7). XD22FACE=0 = before.
M.FACE22 = env("XD22FACE") ~= "0"
-- xdopen23, FROM CODE (the spawn record 0x80133D34 + the common step 0x8012FC00, as Xd18Ptcl's child nodes NODESHAPE40 / DRAG40):
-- a type-2 mesh is a particle like the billboards - it takes the emitting node's spawn shape (Xd19Ptcl: place + velocity) and
-- then velocity += the emitter's acceleration (+0xAC..B4) x dt, x (1 - drag +0xA0), place += velocity x dt. The port pinned every
-- mesh to its node. tractorbeam_rel row 54 (drag 0.1, acceleration 0 / 0 / 150, x node scale 10) emits the pink rings (row 55,
-- vertex colour 124/30/71) at 6 a second: in Dolphin (kit xd/open1 frames/o2 N1175, N1550) they run down the beam from LUGIA to
-- the ship; pinned, they piled up round LUGIA (scene 15's pink arc, scene 17's flat pink bar). RECONSTRUCTED: the travel is in
-- the emitting node's frame (the mesh still follows the node). Opening banks only (sys.open21); MOVE23B = the battle banks too
-- (not checked vs Dolphin). XD23MOVE=0 = before.
M.MOVE23 = env("XD23MOVE") ~= "0"
M.MOVE23B = env("XD23MOVEB") == "1"
-- xdopen23: THE PLANE'S PIVOT, FROM THE DATA (B1 +0x38 = the primitive: 0x1E plane, 0x1F ring / disc, 0x21 sphere; a plane's
-- +0x3C length (32), +0x40 width (20 / 8), +0x44 = 16 = half the length). The stored grid is centred (x -16..16), so tractorbeam_rel's
-- 12 crossed strips (the beam's blue flame body, node scale 10, axis = row 1's 60-degree tilt) reached 160 units above and below
-- LUGIA; Dolphin (frames/o2 N1155 / N1175) shows the flame body from LUGIA's mouth DOWN to the ship's bridge (~330 units) and
-- nothing above it. PIVOT23 shifts a plane's grid by +0x44 along its length (origin at one end). RECONSTRUCTED: the GS library's
-- use of +0x44 is not traced (the sign picked by the Dolphin frames). Opening banks only; PIVOT23B = the battle banks too (HYPER
-- BEAM's x236 strips were judged centred vs Dolphin hb29 - not re-checked). XD23PIVOT=0 = before.
M.PIVOT23 = env("XD23PIVOT") ~= "0"
M.PIVOT23B = env("XD23PIVOTB") == "1"
-- xdopen23: A MESH CROSSING THE EYE. M.draw skipped a whole mesh when ONE vertex failed to project (behind the eye): shipsphere's
-- gold disc (row 2, 65x5, radius 20 x node scale 50 = 1000 round the S.S. Libra, c0 234/192/83, UV 6 x 1 = radial streaks, 4 s from
-- 1.8 s after the beam) was never drawn once the camera came within 1000 units of the ship - Dolphin's gold-streaked sky / sea round
-- the hull at the end of scene 11 and all of scene 12 (frames/o2 N1200..N1270). CLIP23 drops only the triangles that use such a
-- vertex (no near-plane clipping: the triangles across the eye are lost). XD23CLIP=0 = before.
M.CLIP23 = env("XD23CLIP") ~= "0"
-- xdopen23: THE KEPT WINDING IN THE OPENING. FACE7 (-1, picked by eye on EXPLOSION's inner / outer dome PAIRS, where the sign only
-- swaps which copy draws which side) hid every SINGLE "4" mesh seen from the side Dolphin shows: shipsphere's gold disc (both its
-- copies are "4") from the +z side - scene 11's end and scene 12 (A/B run o23p with XD7FACE=1: the gold-streaked sky round the
-- hull as Dolphin N1195..N1255; tris kept 6 -> 0 before). FACE23 = the opening's banks (sys.open21, with FACE22) keep sign +1;
-- the battle keeps FACE7. RECONSTRUCTED (the GS draw's cull call not traced). XD23FACE=0 = before.
M.FACE23 = env("XD23FACE") ~= "0"
-- xdopen24: ONE DEPTH PER VERTEX. Ptcl12.drawVp (the depth-tested particle pass) sends one depth per draw call, looked up at the
-- call's x / y - a mesh is drawn with g.draw(mesh) (no x / y), so every mesh took the LAST billboard's depth: shipsphere's gold disc
-- (scene 12) was hidden behind the whole hull where Dolphin draws it over the hull's left part (the disc's near half in front). The
-- GX draw compares each pixel's own Z, so here each vertex carries its own clip depth (VertexDepth attribute, linear in screen space
-- = z / w) and the depth test runs per pixel. RECONSTRUCTED (same depth compare as the billboards, no write). Opening banks only
-- (sys.open21); XD24VDEPTHB=1 battle banks too (not checked vs Dolphin). XD24VDEPTH=0 = before.
M.VDEPTH24 = env("XD24VDEPTH") ~= "0"
M.VDEPTH24B = env("XD24VDEPTHB") == "1"
-- xdopen28, FROM THE HARDWARE RULE (GX clips a primitive at the near plane; z / w is affine in screen space for every point with
-- w > 0): a vertex between the eye and the near plane (z / w < -1) was CLAMPED to -1 before the screen-space interpolation, so a
-- long quad / face reaching past the camera got bogus near depths over its whole span - scene 12's gold ray streaks (shipsphere
-- tex 4 rows, half-length ~2000) drew over the hull's near side where Dolphin N1240/1250 hides them behind it (kit FLAT28 probe:
-- nz -1.2 .. 6.4 on the streak quads). NEAR28 = the near side left unclamped: the GPU's own clip at z = -w removes the part
-- nearer than the near plane (as GX does) and every visible pixel keeps its true interpolated depth; the far side stays clamped
-- (the port's far plane is not the game's). Also Xd39Ptcl.vdEnvShader25. XD28NEAR=0 = before.
M.NEAR28 = env("XD28NEAR") ~= "0"
function M.depthLine28() -- xdopen28: the shaders' depth line
  return M.NEAR28 and "  p.z = min(VertexDepth, 1.0) * p.w;" or "  p.z = clamp(VertexDepth, -1.0, 1.0) * p.w;"
end
local vdShader24
function M.vdepthShader24()
  if vdShader24 ~= nil then return vdShader24 or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
attribute float VertexDepth;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
]] .. M.depthLine28() .. [[ // xdopen28 (was: clamp(VertexDepth, -1.0, 1.0))
  return p;
}
]])
  vdShader24 = ok and sh or false
  if not ok then M.stats.vdErr24 = tostring(sh) end
  return vdShader24 or nil
end
-- xdopen24 (probe): XD24MNOZ=1 = every opening mesh drawn without the depth compare; XD24MNOZ="0x1234,0x5678" = those bank rows only
M.MNOZ24 = nil
do local mz = env("XD24MNOZ"); if mz == "1" then M.MNOZ24 = true elseif mz and mz ~= "" then M.MNOZ24 = {}; for h in mz:gmatch("0x(%x+)") do M.MNOZ24[tonumber(h, 16)] = true end end end
M.FORMAT24 = { { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexDepth", "float", 1 } }
-- xdopen32, FROM THE HARDWARE RULE (GX interpolates colour and texture coordinates perspective-correct across a triangle) + the GS
-- library's frame chain (start.dol, kit xd/open1 NOTES_xdopen32): a mesh was drawn as its projected 2D screen points, so its vertex
-- colour / alpha and UV ran AFFINE in screen space. tractorbeam_rel's dome strips (rows 0x140C..0x27E0) run ~330 units from LUGIA's
-- joint 0 (vertex alpha 0) down to the ship (alpha 255); in scene 15 the camera sits 61 units behind that node INSIDE the strips'
-- box, so the near (LUGIA) end covers most of the screen and the affine ramp smeared the far end's opaque alpha / scrolling flames
-- over it - the blue haze / column round LUGIA that Dolphin N1440-N1520 lacks. Seen from afar (scene 11 N1175, scene 16 N1550) the
-- depth ratio along a strip is small and affine ~ perspective, which is why the flame column stayed right there. PERSP32 = each
-- vertex also carries its clip w and the shader returns the clip-space point x w, so the GPU interpolates perspective-correct (and
-- clips at the near plane) as GX does. Frame chain FROM CODE: each node's 0x28-byte frame (+0xA8: place, quat, scale) is rebuilt
-- every frame (0x80133B18 -> 0x8012FAD8) from its parent's block (+0x20; the generator's +0x10C block for the root, written by the
-- mode-7 follow) - a row whose PARENT row has flag 0x40 gets its own block (0x80136084); none of the dome chain (r17/r26/r35 ->
-- r18.. 0x5000 -> 0x10010040) has it, so the domes ride LUGIA's joint 0 live, as the port already did (Dolphin l11d2 / l11h3:
-- generator +0x10C follows, turn identity). Opening banks (sys.open21); XD32PERSPB=1 battle banks too. DEFAULT OFF until the
-- scene 11 / 15 / 16 run vs Dolphin is judged (LOVE runs were wedged machine-wide in round 32): XD32PERSP=1 = on.
M.PERSP32 = env("XD32PERSP") == "1"
M.PERSP32B = env("XD32PERSPB") == "1"
M.FORMAT32 = { { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexDepth", "float", 1 }, { "VertexW", "float", 1 } }
local pShader32 = {}
function M.perspShader32(depth) -- xdopen32: depth = the per-vertex depth is used (VDEPTH24's pass); else z = 0 (no depth compare)
  local key = depth and 1 or 0
  if pShader32[key] ~= nil then return pShader32[key] or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
attribute float VertexDepth;
attribute float VertexW;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
]] .. (depth and M.depthLine28() or "  p.z = 0.0;") .. [[

  return p * VertexW;
}
]])
  pShader32[key] = ok and sh or false
  if not ok then M.stats.pErr32 = tostring(sh) end
  return pShader32[key] or nil
end
M.SKIP23 = nil -- xdopen23 (probe only): XD23SKIP="0x140C,0x15A0" = those type-2 rows (bank offsets) not spawned
do local sk = env("XD23SKIP"); if sk and sk ~= "" then M.SKIP23 = {}; for h in sk:gmatch("0x(%x+)") do M.SKIP23[tonumber(h, 16)] = true end end end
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
-- xdopen34, FROM CODE (the GS draw 0x80288D30..0x80289008 + the UV builder 0x802846A8): A1 +0x11 == 1 with +0x12 == 0 lerps
-- the keys' per-ROW float list (A2 +0x228 u16 count, +0x22C offset from the 'rp' block; 0x8027F078: (1 - t) x A + t x B) and
-- adds row r's value to every U of that row (the B1 UVs; then the texture matrix) - a U twist per latitude row. (+0x15 == 1
-- with +0x16 == 0 = the column / row UV lists +0x220 / +0x224 instead of B1's, not ported; +0x11 and +0x12 both 1 feeds the
-- vertex rebuild 0x802862E8, not ported.) EXPLOSION's domes x80 tex 2 / 5, x82 tex 3 / 5: rows 0.36 .. 0 -> 0.40 .. 0.
-- Scale: NO per-axis scale tracks exist on those domes (keys 1,1,1, no ch 0-2 curves; node rows 1 / 1.5 uniform).
-- XD34ROWU=1 = on (default OFF until judged against Dolphin).
M.ROWU34 = env("XD34ROWU") == "1"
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
    if M.ROWU34 and byte(s, a1 + 0x11 + 1) == 1 and byte(s, a1 + 0x12 + 1) == 0 then -- xdopen34: the per-row U shift list (see M.ROWU34)
      local nr, ro = u16(s, q + 0x228), u32(s, q + 0x22C)
      if nr > 0 and nr <= 256 and ro >= 0x40 and ro + nr * 4 <= size then
        key.rowu = {}; for i = 0, nr - 1 do key.rowu[i + 1] = f32(s, off + ro + i * 4) end
      end
    end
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
  if A.rowu then -- xdopen34: the per-row U shifts, key A -> B by the key t (0x8027F078; M.ROWU34)
    local rb = B.rowu or A.rowu
    out.rowu = {}; for i = 1, #A.rowu do out.rowu[i] = (1 - t) * A.rowu[i] + t * (rb[i] or A.rowu[i]) end
  end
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
          res.prim28 = u16(s, p + 0x38) -- xdopen28: the primitive (0x1E plane, 0x1F ring / disc, 0x21 sphere; M.FACE28)
          if u16(s, p + 0x38) == 0x001E then res.piv23 = f32(s, p + 0x44) end -- xdopen23: a PLANE (B1 +0x38 0x1E: +0x3C length, +0x40 width, +0x44 the pivot along the length; see M.PIVOT23)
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
  if not M.ON or (sys.open21 and not M.OPEN22) then return end -- xdopen22: M.OPEN22 lets the opening's type-2 rows through -- the XD opening's banks (Xd39Ptcl, open21) are left as they were (their dome / column / rays not checked against Dolphin yet)
  sys.mesh30q = sys.mesh30q or {}
  if #sys.mesh30q >= M.MAX then return end
  local s, a = sys.s, c.at
  if M.SKIP23 and M.SKIP23[a] then return end -- xdopen23 (probe only)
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
  q.fl22 = u32(s, a) -- xdopen22: the type-2 row's flags (kept for probes / a blend rule: not read by the draw yet)
  q.at23 = a -- xdopen23: the row's offset (probes: which bank row a live mesh came from)
  if M.MOVE23 and (sys.open21 or M.MOVE23B or M.gs30(sys)) then -- xdopen30: + GS30 battle banks -- xdopen23: the spawn record's place / velocity + the emitter's drag / acceleration (see M.MOVE23)
    n.k23 = (n.k23 or 0) + 1
    local okS, px, py, pz, vx, vy, vz = pcall(require("src.xd.Xd19Ptcl").spawn, f32, u16, s, na, n.k23 - 1, function() return sys:rand() end)
    local dg, ax, ay, az = f32(s, na + 0xA0), f32(s, na + 0xAC), f32(s, na + 0xB0), f32(s, na + 0xB4)
    if okS and (px ~= 0 or py ~= 0 or pz ~= 0 or vx ~= 0 or vy ~= 0 or vz ~= 0 or ax ~= 0 or ay ~= 0 or az ~= 0) then
      q.m23 = { x = px, y = py, z = pz, vx = vx, vy = vy, vz = vz, ax = ax, ay = ay, az = az, dg = dg }
      M.stats.moved23 = (M.stats.moved23 or 0) + 1
    end
  end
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
    local m23 = q.m23 -- xdopen23: velocity += acceleration x dt, x (1 - drag), place += velocity x dt (the common step 0x8012FC00, as Xd18Ptcl's child nodes)
    if m23 then
      m23.vx, m23.vy, m23.vz = m23.vx + m23.ax * dt, m23.vy + m23.ay * dt, m23.vz + m23.az * dt
      if m23.dg ~= 0 then m23.vx, m23.vy, m23.vz = m23.vx * (1 - m23.dg), m23.vy * (1 - m23.dg), m23.vz * (1 - m23.dg) end
      m23.x, m23.y, m23.z = m23.x + m23.vx * dt, m23.y + m23.vy * dt, m23.z + m23.vz * dt
    end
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
        local rt29 = M.RT29 and (sys.open21 or M.gs30(sys)) -- xdopen29: the row / model turns inverted (transposed; M.RT29) -- xdopen30: + GS30 battle banks
        if ev then -- xdmoves8: colour 0 (RGB replaces the static c0 unless it is black = white as before; alpha only when animated), scale, turn
          if rp.c0 then kr, kg, kb = ev[38] / 255 * q.col[1], ev[39] / 255 * q.col[2], ev[40] / 255 * q.col[3] end
          if rp.keys8.colAnim then ca = ca * ev[41] / 255 end
          sc = { ev[0], ev[1], ev[2] }
          Rk = P.euler(ev[9] * pi / 180, ev[10] * pi / 180, ev[11] * pi / 180)
        end
        local qR = q.R
        if rt29 then
          if not M.RT30 then Rk = { Rk[1], Rk[4], Rk[7], Rk[2], Rk[5], Rk[8], Rk[3], Rk[6], Rk[9] } end -- xdopen30: RT30 keeps the model turn (M.RT30)
          qR = { qR[1], qR[4], qR[7], qR[2], qR[5], qR[8], qR[3], qR[6], qR[9] }
        end -- xdopen29 (M.RT29)
        local K9 = M.A1F9 and rp.keys8 -- xdmoves9: the A1 gates (FROM CODE, see M.A1F9)
        if (not ev or M.REC8) and not (K9 and K9.f13 ~= 1) then local r7, g7, b7, a7 = M.colour7(rp, q.age); if r7 then kr, kg, kb, ca = kr * r7, kg * g7, kb * b7, ca * a7 end end -- xdmoves7: the GS model's colour keys -- xdmoves9: only when A1 +0x13 == 1
        local va9, vs9 = nil, 1 -- xdmoves9: vertex alpha = (A1 +0x14 == 1 and B1 alpha or 255) x ch15 (0x80286B54; B1 +0x08 == 5 untouched)
        if K9 and ev and K9.f13 ~= 1 and rp.face7 ~= 5 then vs9 = (ev[15] or 255) / 255; if K9.f14 ~= 1 then va9 = 255 end end
        if ca * vs9 > 0.004 then
          local pv23 = (M.PIVOT23 and rp.piv23 and (sys.open21 or M.PIVOT23B or M.gs30(sys))) and rp.piv23 or 0 -- xdopen30: + GS30 -- xdopen23: the plane's pivot (M.PIVOT23)
          for i, v in ipairs(rp.verts) do
            local x, y, z = P.apply(Rk, (v[1] + pv23) * sc[1], v[2] * sc[2], v[3] * sc[3]) -- xdopen23: + pv23
            x, y, z = P.apply(qR, x * q.sx, y * q.sy, z * q.sz) -- xdopen29: qR (= q.R unless the RT29 probe)
            x, y, z = x + q.px, y + q.py, z + q.pz
            if m23 then x, y, z = x + m23.x, y + m23.y, z + m23.z end -- xdopen23: the mesh's own travel in the emitting node's frame (M.MOVE23)
            x, y, z = P.apply(q.nR, x * q.ns[1], y * q.ns[2], z * q.ns[3])
            local tu, tv = v[8], v[9]
            if ev and ev.rowu then tu = tu + (ev.rowu[math.floor((i - 1) / rp.cols) + 1] or 0) end -- xdopen34: the row's U shift before the texture matrix (M.ROWU34)
            if ev then tu, tv = M.uv8(ev, rp.keys8.order, tu, tv) end -- xdmoves8: the texture matrix (UV scale / shift)
            verts[i] = { q.nwx + x, q.nwy + y, q.nwz + z, math.min(1, v[4] / 255 * kr), math.min(1, v[5] / 255 * kg), math.min(1, v[6] / 255 * kb), math.min(1, (va9 or v[7]) / 255 * vs9) * ca, tu, tv } -- xdmoves9: va9 / vs9
          end
          out[#out + 1] = { rp = rp, verts = verts, wrap8 = ev and true or nil, at23 = q.at23, k426 = M.kind26(q.fl22) == 4 or nil } -- xdopen24: + the bank row offset (MNOZ24 probe) -- xdopen26: + k426 (drawn in GS context kind 4, M.kind26)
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
-- xdopen29, FROM CODE (start.dol): THE GS LIBRARY'S CULL. Its only GXSetCullMode (0x800CA098) call is in the per-context state
-- reset 0x802AB7CC (li r3,2 at 0x802AB9BC = GX_CULL_BACK, constant; no raw genMode write in 0x8027..0x802C), and the grid draw
-- 0x802824E8 emits every B1 mesh row by row as GX_TRIANGLESTRIP (0x98 at 0x802825E4): v(r,0), v(r+1,0), v(r,1), v(r+1,1) ...
-- (index pairs at 0x80282660..0x8028275C), the first triangle (a, d, b) - B1 +0x08 (2 / 4 / 5 / 8 / 10) is read only by the
-- vertex-colour / texture-matrix code (0x80286B54, 0x802866B4, the 8 / 10 compares), never by the cull or the strip order.
-- So every GS mesh keeps the same screen winding: (a, d, b) clockwise = the port's (a, b, d) sign -1 (= FACE7, the sign picked
-- by eye on EXPLOSION's "2" copies), whatever its +0x08. FACE29: the opening's banks (force22) use that one rule - the "4"
-- rows keep -1 as FACE23 had them (scene 12's gold disc, the pink rings 0x3074 hidden inside LUGIA's beam in s15), the "2"
-- rows turn from +1 to -1. The battle banks keep FACE7's pair split (not re-checked vs Dolphin). XD29FACE=0 = before.
M.FACE29 = env("XD29FACE") ~= "0"
-- xdopen29: THE TURNS THE OTHER WAY ROUND. With one cull (FACE29) the rows still split: the violet ring (tractorbeam_rel 0x3208 /
-- 0x3260, a shallow cone turned -90 deg about x by its row) showed only with the cull flipped, while scene 12's gold disc
-- (shipsphere 0x3E8 / 0x440, no turn) and LUGIA's pink beam rings (0x3074: row +90 and model A2 +90 = 180 deg, the same either
-- way) wanted the GX one. A mesh's row turn (+0x04..0x0C) and its model turn (A2 / keys ch 9-11) applied as the TRANSPOSE of
-- Xd18Ptcl.euler (the inverse turn, as a row-vector v x R library would build it) fit all three with the GX cull: run o29d
-- (kit xd/open1 out/o29_rt.jpg, o29_rt2.jpg) = Dolphin N1165/1175's big violet ring behind the ship, scene 12's gold sky +
-- ring over a clean hull, the pink rings round the beam in N1550. RECONSTRUCTED (the GS library's matrix build not traced;
-- picked by the Dolphin frames). Opening banks only (sys.open21); the battle's x236 strips (0 / +-45 / 90 deg stars) and
-- EXPLOSION domes keep the old turn (not re-checked vs Dolphin). XD29RT=0 = before.
M.RT29 = env("XD29RT") ~= "0"
-- xdopen30: ONLY THE ROW TURN THE OTHER WAY ROUND. Scene 15's blue streaks / wedges over LUGIA (kit xd/open1, XD30SKIP probe o30b)
-- = tractorbeam_rel's 12 crossed flame strips (rows 0x140C..0x27E0: model turn A2 (0, -90 deg, 0) about y, row turns 0 / +-45 / 90
-- deg about z, plane pivot +16). RT29 transposed the model turn too: y -90 -> +90 swings each strip's length from +z to -z, so
-- the flame body that XD23PIVOT had matched running DOWN from LUGIA's mouth to the ship (Dolphin N1155 / N1175 / N1520) ran UP
-- and across the camera. RT30 transposes the ROW turn only (the violet ring 0x3208 / 0x3260: row -90 x, model 0 - RT29's case);
-- the model turn keeps Xd18Ptcl.euler. RECONSTRUCTED (by the Dolphin frames; the GS matrix build not traced). XD30RT=0 = RT29.
M.RT30 = env("XD30RT") ~= "0"
-- xdopen30: THE GS RULE FOR THE BATTLE BANKS (switch, per bank). FACE29's one cull (GX_CULL_BACK, FROM CODE above - the state
-- reset is the GS library's, battle and opening alike) and RT29's transposed turns applied to the battle banks' meshes too, with
-- the opening's MOVE23 (spawn place / travel) and PIVOT23 (plane pivot) - the rules the opening's meshes were matched with.
-- GS30B = { [name text] = true } from XD30GSB ("1" = every battle bank; "x236,x135" = banks whose name contains one of them);
-- default OFF until each bank is matched against Dolphin. Banks verified ON go in GS30ON (code default; XD30GSB="0" = none).
-- Verified ON: HYPER BEAM's beam bank x236 (wzx_hakai_damage) - with the GS rule its strip reaches across the target on both
-- sides, as Dolphin hb29 D161-201 (kit xd/bfx12 tmp/r29_hb_all.jpg); before, it stopped at the target (kit xd/open1 out/p30_hb.jpg,
-- runs p30a off / p30b all / p30c x236 only). EXPLOSION's domes (x80 / x82) NOT flipped: Dolphin's EXP146 view (outside the dome)
-- does not match the port's camera (inside it) closely enough to judge (out/p30_exp.jpg).
M.GS30ON = { ["/x236."] = true } -- xdopen30: banks flipped on after the Dolphin check
-- xdopen34: EXPLOSION x80 / x82 on - judged on Dolphin's own battle 14 (SALAMENCE vs METAGROSS; rounds 32 / 33 had filmed
-- battle 224): on = the tilted lens disc + rainbow ring at the user (Dolphin 146), the sweeping fire wall (156 / 166), the low
-- orange streak (206) and the tall see-through oval at the foe (216); off = a full opaque sphere each time. XD34GS=0 = before.
if env("XD34GS") ~= "0" then M.GS30ON["/x80."] = true; M.GS30ON["/x82."] = true end -- xdopen34
do
  local g = env("XD30GSB")
  if g == "0" then M.GS30B = false
  elseif g and g ~= "" then M.GS30B = {}; for w in g:gmatch("[^,%s]+") do M.GS30B[w] = true end end
end
function M.gs30(sys) -- (pure on sys.open21 / sys.bank40) true = this battle bank's meshes take the GS cull + transposed turns
  if not sys or sys.open21 or M.GS30B == false then return false end
  local nm = tostring(sys.bank40 or "")
  for _, set in ipairs({ M.GS30B or {}, M.GS30ON }) do
    if set["1"] then return true end
    for w in pairs(set) do if nm:find(w, 1, true) then return true end end
  end
  return false
end
function M.faceOf(rp, force22)
  if not M.GRID7 then return nil end
  if force22 == "gs30" then return M.FACE7 end -- xdopen30: a GS30 battle bank (M.gs30): the one GX cull
  if force22 and M.FACE29 then return M.FACE7 end -- xdopen29: one cull for every opening mesh (GX_CULL_BACK on the strip's first triangle)
  local f = rp and rp.face7
  if not rp.anim7 and not force22 then return nil end -- xdopen22: force22 = the opening's unkeyed domes cull too (M.FACE22) -- only the keyed (A0 timeline) models: HYPER BEAM's x236 strips (no colour records) keep both faces as judged vs Dolphin hb29 (a lone "4" strip, x236 tex 1, would vanish from one side - not checked)
  local s7 = (force22 and M.FACE23) and 1 or M.FACE7 -- xdopen23: the opening's banks keep the other winding (M.FACE23)
  if f == 2 then return s7 elseif f == 4 then return -s7 end
  return nil
end
function M.faceTris(rp, mv, force22)
  local tris = rp.tris30
  local want = M.faceOf(rp, force22)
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

-- xdopen23 (pure): a triangle list without the triangles that use a vertex marked in bad (a new table)
function M.clipTris23(tris, bad)
  local out = {}
  for i = 1, #tris - 2, 3 do
    local a, b, c = tris[i], tris[i + 1], tris[i + 2]
    if not (bad[a] or bad[b] or bad[c]) then out[#out + 1] = a; out[#out + 1] = b; out[#out + 1] = c end
  end
  return out
end

-- xdopen35, FROM THE HARDWARE RULE (GX expands an I8 texel to R = G = B = A = I; the port's own GX decoder GxTexture does the same,
-- (v, v, v, v)) + the 3.2 / GS draw's TEV modulate (texel colour x raster colour, texel alpha x raster alpha) and the additive
-- SRCALPHA / ONE blend: a GS mesh adds colour x I x alpha x I. The mesh path built its I8 pictures as (1, 1, 1, I), so it added
-- colour x alpha x I - 1/I times too bright wherever the profile is dim (I ~ 0.2-0.4 on tractorbeam_rel's strips / EXPLOSION's
-- domes): scene 15's blue haze round the camera (the 12 crossed strips' near ends straddle the eye in the port AND in Dolphin -
-- RAM s35d: same anchor (LUGIA's char place), identity generator turn, the same 60-degree node axis and camera ~70 u off) and the
-- whiter EXPLOSION fire. I8RGB35 = the texel's colour is I too. XD35I8=0 = before.
M.I8RGB35 = env("XD35I8") ~= "0"
function M.texel35(i) -- (pure) an I8 texel (0..255) -> r, g, b, a in 0..1 (M.I8RGB35)
  local c = (i or 0) / 255
  if M.I8RGB35 then return c, c, c, c end
  return 1, 1, 1, c
end
local images = setmetatable({}, { __mode = "k" })
local function imageFor(rp)
  local tex = rp.tex
  if not tex then return nil end
  local img = images[rp]
  if img ~= nil then return img or nil end
  local ok, res = pcall(function()
    local d = love.image.newImageData(tex.w, tex.h)
    for y = 0, tex.h - 1 do for x = 0, tex.w - 1 do d:setPixel(x, y, M.texel35(tex.i8[y * tex.w + x + 1])) end end -- xdopen35: M.texel35 (was 1, 1, 1, I)
    local im = love.graphics.newImage(d)
    im:setWrap("clamp", "clamp")
    return im
  end)
  images[rp] = ok and res or false
  return ok and res or nil
end

-- ParticleDraw1's hook: each mesh projected and drawn as triangles (additive)
-- xdopen26, FROM CODE (the type-2 row draw 0x801348B4): a mesh row draws ONLY in GS render context kind 2 when its row flags
-- (+0x00) lack 0x2, and ONLY in kind 4 when they have it (kinds 0 / 1 / 3 / 5: never). The contexts draw in table order and Z is
-- cleared before kind 4 (0x802B7F5C / 0x802A8D28, see Xd39Ptcl.CTX26) => a 0x2 mesh has no scene depth and draws after the kind-2
-- meshes. CTX26M (opening banks, sys.open21, inside the depth pass only): those meshes drawn with the depth compare off, last.
-- XD26CTXM=0 = before. (tractorbeam_rel's dome rows 0x10010040 lack 0x2: kind 2, unchanged.)
M.CTX26M = env("XD26CTXM") ~= "0"
function M.kind26(fl) return (math.floor((fl or 0) / 2) % 2 == 1) and 4 or 2 end -- (pure) the GS context a type-2 row draws in
function M.draw(g, sys, project, world)
  local list = sys and sys.mesh30
  if not (list and #list > 0) or not (love and love.graphics and love.graphics.newMesh) then return end
  if M.CTX26M and sys.open21 then -- xdopen26: kind-2 meshes first, then kind 4 (stable: each group keeps its order)
    local a26, b26 = {}, {}
    for _, m in ipairs(list) do if m.k426 then b26[#b26 + 1] = m else a26[#a26 + 1] = m end end
    if #b26 > 0 and #a26 > 0 then for _, m in ipairs(b26) do a26[#a26 + 1] = m end; list = a26 end
  end
  g.setShader()
  g.setBlendMode("add", "alphamultiply")
  g.setColor(1, 1, 1, 1)
  local PD24 = package.loaded["src.colosseum.battle.fx.ParticleDraw1"]
  local vd24 = M.VDEPTH24 and PD24 and PD24.vdepth24 and sys and (sys.open21 or M.VDEPTH24B) and M.vdepthShader24() or nil -- xdopen24
  if PD24 and PD24.vdepth24 then local X39 = package.loaded["src.xd.Xd39Ptcl"]; if X39 and X39.reset29 then X39.reset29(g) end end -- xdopen29: the compare a kind-4 billboard left off goes back on (Xd39Ptcl.SW29)
  for _, m in ipairs(list) do
    local rp = m.rp
    local mv, ok = {}, true
    local bad23 = nil -- xdopen23: vertices behind the eye (CLIP23)
    local all24 = vd24 ~= nil -- xdopen24: every vertex came back with its depth
    for _, v in ipairs(m.verts) do
      local x, y, z = v[1], v[2], v[3]
      if world then x, y, z = world({ x = x, y = y, z = z }) end
      local sx, sy, _w24, nz24 = project(x, y, z)
      if not sx then
        if not M.CLIP23 then ok = false; break end
        bad23 = bad23 or {}; bad23[#mv + 1] = true; sx, sy = 0, 0 -- xdopen23: kept as a placeholder, its triangles dropped below
        nz24 = 1 -- xdopen24 (placeholder; its triangles are dropped)
      end
      if all24 and not nz24 then all24 = false end
      mv[#mv + 1] = { sx, sy, v[8], v[9], v[4], v[5], v[6], v[7], nz24 or 0, _w24 or 1 } -- xdopen24: + depth (used only with FORMAT24) -- xdopen32: + clip w (FORMAT32)
    end
    if ok and #mv >= 4 then
      local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
      for _, q in ipairs(mv) do x0, y0, x1, y1 = math.min(x0, q[1]), math.min(y0, q[2]), math.max(x1, q[1]), math.max(y1, q[2]) end
      M.lastBox = ("%.0f,%.0f..%.0f,%.0f"):format(x0, y0, x1, y1) -- (diagnostic: the last mesh's screen box)
      rp.tris30 = rp.tris30 or M.triangles(rp.cols, rp.rows)
      local map = M.faceTris(rp, mv, (sys and sys.open21 and M.FACE22) or (M.gs30(sys) and "gs30") or nil) -- xdopen30: "gs30" = a GS30 battle bank -- xdmoves7: one face set per copy (B1 +0x08) -- xdopen22: FACE22 for the opening's banks
      if bad23 then local nb = 0; for _ in pairs(bad23) do nb = nb + 1 end; local n0 = #map; map = M.clipTris23(map, bad23); M.stats.clip23 = (M.stats.clip23 or 0) + 1; M.last23 = ("v%d bad%d tris%d->%d"):format(#mv, nb, n0 / 3, #map / 3) end -- xdopen23 (+ M.last23: a probe's view of the last clipped mesh)
      local okM, mesh
      local ps32 = M.PERSP32 and sys and (sys.open21 or M.PERSP32B) and M.perspShader32(all24) or nil -- xdopen32: perspective-correct (M.PERSP32)
      if ps32 then okM, mesh = pcall(love.graphics.newMesh, M.FORMAT32, mv, "triangles", "stream"); if okM and mesh then M.stats.persp32 = (M.stats.persp32 or 0) + 1 else ps32 = nil end end -- xdopen32
      if all24 and not ps32 then okM, mesh = pcall(love.graphics.newMesh, M.FORMAT24, mv, "triangles", "stream") end -- xdopen24
      if not (okM and mesh) then all24 = false; okM, mesh = pcall(love.graphics.newMesh, mv, "triangles", "stream") end
      if okM and mesh and #map >= 3 then
        pcall(mesh.setVertexMap, mesh, map)
        local img = imageFor(rp)
        if img then
          if m.wrap8 and not rp.wrap8set then pcall(img.setWrap, img, "repeat", "repeat"); rp.wrap8set = true end -- xdmoves8: the texture matrix scales / shifts past 0..1 (GX repeat)
          mesh:setTexture(img)
        end
        if ps32 then g.setShader(ps32) -- xdopen32: the perspective shader (its own depth line when all24)
        elseif all24 then g.setShader(vd24); M.stats.vdepth24 = (M.stats.vdepth24 or 0) + 1 end -- xdopen24: each vertex at its own depth
        local noz24 = M.MNOZ24 and vd24 and (M.MNOZ24 == true or M.MNOZ24[m.at23 or -1]) -- xdopen24 (probe): this mesh without the depth compare
        if not noz24 and M.CTX26M and vd24 and m.k426 and sys and sys.open21 then noz24 = true; M.stats.ctx26m = (M.stats.ctx26m or 0) + 1 end -- xdopen26: a kind-4 mesh row (Z cleared before kind 4: M.kind26)
        if noz24 then g.setDepthMode("always", false) end
        g.draw(mesh)
        if noz24 then g.setDepthMode("lequal", false) end
        if all24 or ps32 then g.setShader() end -- xdopen24 (back to the pass's own shader) -- xdopen32: + ps32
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
