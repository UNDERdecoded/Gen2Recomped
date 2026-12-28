-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-OPENING r7 (-- xd39o7): THE OPENING's PARTICLE BANKS ON THEIR CHARACTERS (cache 30's xd_open30/*.p32).
-- No game data here (the banks are read from the cache at run time).
-- FROM THE SCRIPT (opening_event.tcod, kit tools/sdis7.lua): the banks are started by 35.107 (bank ref, joint) on a
--   character - play_scene11: SHADOW LUGIA (giri 137) gets lugiamouth (0x20231400) and tractorbeam_rel (0x207C1400)
--   right after its clip 76 (35.17 0x4C), then 1.8 s later (39.21) the S.S. Libra (giri 134) gets shipsphere
--   (0x20241400); play_scene17: the ship gets shipleave (0x204E1400). Nothing else in the opening names a bank
--   (no clip carries an HSD particle track: kit tools/ptrk7.lua over every opening_event DAT).
-- FROM CODE (start.dol): 35.107 = 0x801C586C -> 0x801C9058 (character, ref, joint): the character's model handler
--   (0x80105AEC), a node on its joint (0x800FC918: the joint's index, +1 when the handler's flag 0x20000 is set; the
--   JObj by 0x800FF7E8), the loaded bank (0x80105AEC on the ref) started (0x8012D26C (bank, 0, 0)) and attached to
--   the node (0x8012CFB0 (system, node, 7, 0, 1, 0): follow mode 7, local offset reset to place 0 / turn 0 /
--   scale 1).
-- RECONSTRUCTED: mode 7 read as "the node's whole transform" (place, turn, scale): the system runs in the joint's
--   frame and is drawn through the rider's world x the posed joint (its emitted particles ride along: the game's
--   detach rule not read); the generator = the bank's one root (each opening bank has exactly one, row 0); the
--   handler flag 0x20000 not read (joint 0 used). Each bank's type-2 rows (class 0x80134E80: MESH particles on the
--   kind-3 'rp' texture rows - shipsphere's dome, the tractor beam's cylinders) are not run: Xd18Ptcl draws the
--   billboards (types 1 / 6) only.
-- xd39o13, FROM CODE + RAM: the per-frame follow 0x8012B60C (handle +8 = mode, +0xC handler, +4 joint) takes the node
--   (0x800FC918) apart with 0x801002C8: place = the JObj's world translation, turn = the chain's local turns summed,
--   scale = the chain's local scales multiplied (x the handle's local scale +0x28), then sets them per mode (jump table).
--   Dolphin states l11d1 / l11d2 / l11h1 (kit xd/open1 tools/gen13.py): two handles (lugiamouth, tractorbeam_rel) on
--   SHADOW LUGIA, joint 0, handler flags 0x14402227 (0x20000 CLEAR), mode 7; the generator (+0x38, kind 1: +0x10C place,
--   +0x118 turn, +0x128 scale) holds place 0 / 450.3 / -1392.3, turn 0, scale 1 / 1 / 1 - the port's joint-0 frame
--   exactly. So the banks' small size was not the follow: it is the billboard half-extent (Xd18Ptcl.FULL13).

-- RECONSTRUCTED (by eye, kit xd/open1 out/r47_sbs_ptcl_a.png): the opening banks' 0x0800 billboards (Xd18Ptcl's
--   "alpha" reading, right for the battle aura's dark smoke) carry opaque pictures (the rainbow rings, the glows): drawn
--   alpha-blended they were black squares; Dolphin shows them glowing over the scene. ADD draws them additive.
--   NOENV: their environment colour (+0x3C) dropped - on the opaque RGB565 pictures (code 0x44) the PRIM / ENV mix
--   filled the whole quad with it (lit squares round the glows; Dolphin shows none).
local M = { ON = true, ADD = true, NOENV = true }
-- xd39o13: NOENV only where it was seen (lit squares): pictures WITHOUT alpha (GX RGB565 = 4; CMPR 14). Every opening
-- billboard row with an environment colour (lugiamouth rows 4 / 6 / 8, tractorbeam_rel 8 / 9 / 11 / 15 / 16 / 45 / 47 ...:
-- purple 38/22/103, pink 167/31/92, blue 45/50/159 - kit tools/banks13.lua) uses an I8 picture (alpha = intensity), so
-- the ENV mix (Xd18Ptcl's env alpha 0) only tints the picture's mid-tones: Dolphin's purple / pink rings round the
-- +86 burst (the port drew them white with the environment dropped). NOENV13 = false restores round 7's rule.
M.NOENV13 = true
M.OPAQUE13 = { [4] = true, [14] = true }
-- xd39o17, FROM CODE (XD-BFX-18's rule, Xd18Ptcl.uvMirror18: row +0x44..+0x4A = u0 / v0 / u1 / v1 s16, 1024 = 1.0; flag
-- 0x80 = wrap S MIRROR, 0x100 = wrap T MIRROR, else CLAMP): the opening systems use each row's own range + wrap bits
-- instead of the isQuarter picture guess (pictures left unturned). The guess missed the ring rows (shipsphere tex 0/1/2,
-- tractorbeam_rel tex 0/1/2: u1 = v1 = 2048, flags 0x188 / 0x1C8, pictures not "quarter" by the corner test) = the
-- ring quads' straight edge. Kit tool xd/open1/tools16/uv17.lua lists every row. XD17UV=0 = before (isQuarter).
M.UV17 = not (os.getenv and os.getenv("XD17UV") == "0")
-- xd39o20, FROM RAM + CODE (kit xd/open1 tools20/live20.py on Dolphin state l11d2, the +86 burst): the live billboard
-- emitters (class vtable 0x803FC230; +0x14 live / capacity, +0x48 vertex buffers of 0x34 / 0x38 bytes: 4 corners, CLR0
-- at +0x30, CLR1 at +0x34; draw 0x8012E14C, colour 0x8012F980) hold ONE particle per burst row (tractorbeam_rel 8 / 9 /
-- 11 / 12 / 13 / 15 / 16), CLR0 = the colour curve's bytes unscaled (247/158/94), alpha = 255 x the alpha curve. The draw
-- sets the blend from the row's flags & 7 (0x80138E74): rows 8 / 9 (flags 0x460109CA, mode 2) are ALPHA-blended, yet
-- round 7's ADD rule forced them additive - two 16-18 unit quads at alpha 255 added over the burst = the white centre.
-- With the code blend (uvMirror18 + Xd18Ptcl.BLEND18) the ADD override is skipped. XD20BLEND=0 = before.
M.BLEND20 = not (os.getenv and os.getenv("XD20BLEND") == "0")
-- xd39o20: since round 16 (Xd39Xlu16) the opening floor's actors draw twice, pass "opa" then pass "xlu"; the A.draw hook
-- below queued the rider's banks on BOTH calls, so every particle was drawn twice (additive layers doubled). Queued only
-- on the non-"opa" call now. XD20ONCE=0 = before.
M.ONCE20 = not (os.getenv and os.getenv("XD20ONCE") == "0")
-- xd39o20, FROM RAM (l11d2): the burst emitters were allocated in row order (row 8 0x8148F4E0, 9 ..F760, 11 ..FB80, 12 ..FE00,
-- 13 0x81490040, 15 / 16 0x81490420 / ..07A0) and each draws its own list in turn. The burst's quads share one centre, so
-- ParticleDraw1's depth sort had only ties and table.sort put the alpha-blended rows 8 / 9 over the additive rings at random.
-- STABLE20 (sys.stable20, ParticleDraw1 opt-in): ties keep the system's order (spawn order: rows 8 / 9 first - RECONSTRUCTED
-- that spawn order stands in for the emitter order). XD20STABLE=0 = before.
M.STABLE20 = not (os.getenv and os.getenv("XD20STABLE") == "0")
-- xdopen24 (probe): XD24NOZ="shipsphere,tractorbeam_rel" = those banks drawn with no depth compare (Ptcl12.drawVp noz24) - Dolphin draws
-- scene 12's gold streaks + rainbow ring over the hull's near side, which a per-vertex / per-quad depth test hides.
M.NOZ24 = nil
do local nz = os.getenv and os.getenv("XD24NOZ"); if nz and nz ~= "" then M.NOZ24 = {}; for w in nz:gmatch("[%w_]+") do M.NOZ24[w] = true end end end
M.stats = { started = 0, drawn = 0, steps = 0, missing = 0 }
M.MAX_STEPS = 8
M.KEY = "xd39o7/"

local function doc(f)
  if f._xd39pdoc == nil then
    local ok, d = pcall(require("src.xd.Xd30Import").load, f.cache)
    f._xd39pdoc = ok and d or false
  end
  return f._xd39pdoc or nil
end

-- (pure) the bank record a script ref names: ref = file id << 16 | type << 8 | n (0x20231400 = lugiamouth)
function M.bankFor(d, ref)
  if not (d and d.opening and d.opening.banks and type(ref) == "number") then return nil end
  local id = math.floor(ref / 65536) % 65536
  for name, r in pairs(d.opening.banks) do if r.id == id then return name, r end end
  return nil
end

-- xd39o9 (pure): a QUARTER picture - its brightest texel in one corner, the opposite corner dark (the 3.2 banks' radial
-- glows: shipleave's 32 x 32 I8, lugiamouth's, ...). Drawn unmirrored it is the "square-edged glow" of scenes 11 / 15 / 17;
-- the battle path (Xd18Battle, xd18) mirrors such pictures on both axes (mirror 3) - the same rule here (RECONSTRUCTED as
-- there: the texture row's wrap bits are not read).
function M.isQuarter(rgba, w, h)
  if type(rgba) ~= "string" or not w or not h or w < 2 or h < 2 or #rgba < w * h * 4 then return false end
  local function at(x, y) return rgba:byte((y * w + x) * 4 + 1) or 0 end
  local c1, c2, c3, c4 = at(0, 0), at(w - 1, 0), at(0, h - 1), at(w - 1, h - 1)
  local hi, lo = math.max(c1, c2, c3, c4), math.min(c1, c2, c3, c4)
  return hi > 160 and lo < 24 and (c1 == hi and c4 == lo or c4 == hi and c1 == lo or c2 == hi and c3 == lo or c3 == hi and c2 == lo) or false
end

-- xd39o9 (pure): a quarter picture turned so its bright corner is TOP-RIGHT - where ParticleDraw1's mirror quad (the plain
-- copy left in S, bottom in T) puts the glow's centre. shipleave's is bright bottom-right: unturned, scene 17's glow drew
-- as two halves above and below the ship with the dark middle between them (run s9b, out/r49_sbs_glow.png).
function M.toTopRight(rgba, w, h)
  local function at(x, y) return rgba:byte((y * w + x) * 4 + 1) or 0 end
  local c1, c2, c3, c4 = at(0, 0), at(w - 1, 0), at(0, h - 1), at(w - 1, h - 1)
  local hi = math.max(c1, c2, c3, c4)
  local fx = (hi == c1 or hi == c3) and hi ~= c2 and hi ~= c4 -- bright on the left
  local fy = (hi == c3 or hi == c4) and hi ~= c1 and hi ~= c2 -- bright at the bottom
  if not fx and not fy then return rgba end
  local rows = {}
  for y = 0, h - 1 do
    local sy = fy and (h - 1 - y) or y
    local row = rgba:sub(sy * w * 4 + 1, (sy + 1) * w * 4)
    if fx then local px = {}; for x = w - 1, 0, -1 do px[#px + 1] = row:sub(x * 4 + 1, x * 4 + 4) end; row = table.concat(px) end
    rows[#rows + 1] = row
  end
  return table.concat(rows)
end

local function groupsFor(f, name, bytes)
  f._xd39pgroups = f._xd39pgroups or {}
  local out = f._xd39pgroups[name]
  if out then return out end
  out = {}
  local gs = require("src.xd.Xd37Tex").groups(bytes) or {}
  f._ptcl12img = f._ptcl12img or {}
  for gi, g in ipairs(gs) do
    local fr = {}
    for ii, off in ipairs(g.images or {}) do
      local key = M.KEY .. (M.UV17 and "u17/" or "") .. name .. "#" .. gi .. "#" .. ii -- xd39o17: unturned pictures under their own key
      fr[ii] = key
      if f._ptcl12img[key] == nil and love and love.image then
        local img = false
        local ok, rgba = pcall(require("src.colosseum.GxTexture").decode, bytes, off, g.w, g.h, g.fmt)
        if ok and type(rgba) == "string" and #rgba >= g.w * g.h * 4 then
          rgba = rgba:sub(1, g.w * g.h * 4)
          local q = not M.UV17 and M.isQuarter(rgba, g.w, g.h) -- xd39o9 -- xd39o17: no turn under the code rule
          if q then rgba = M.toTopRight(rgba, g.w, g.h); if ii == 1 then f._xd39quarter = f._xd39quarter or {}; f._xd39quarter[name .. "#" .. gi] = true end end -- xd39o9
          local okI, data = pcall(love.image.newImageData, g.w, g.h, "rgba8", rgba)
          if okI then img = love.graphics.newImage(data); img:setFilter("linear", "linear") end
        end
        f._ptcl12img[key] = img
      end
    end
    out[gi] = { frames = fr, w = g.w, h = g.h, fmt = g.fmt, quarter = f._xd39quarter and f._xd39quarter[name .. "#" .. gi] or nil } -- xd39o9: a quarter picture; xd39o13: fmt (NOENV13)
  end
  f._xd39pgroups[name] = out
  return out
end

-- 35.107: start the ref's bank on the receiver's joint
function M.start(s, recv, ref, joint)
  local f = s.f
  local d = f and doc(f)
  local name, r = M.bankFor(d, ref)
  if not (name and r and r.fmt == "p32") then M.stats.missing = M.stats.missing + 1; return false end
  local ok, bytes = pcall(f.cache.read, f.cache, r.file)
  if not (ok and type(bytes) == "string") then M.stats.missing = M.stats.missing + 1; return false end
  local X = require("src.xd.Xd18Ptcl")
  local b = X.parse(bytes)
  if not b then return false end
  local groups = groupsFor(f, name, bytes)
  local sys = X.new(b, groups, { id = r.id }, 1e9)
  sys.bank40 = "xd39o7:" .. name
  sys.full13 = true -- xd39o13: the billboard width is the half-extent (Xd18Ptcl.FULL13, FROM CODE 0x8012EE9C)
  sys.open21 = true -- xd39o21: the opening's banks take the TEV code rule (Xd18Ptcl.TEV21: colour x1, CLR1 only with row flag 0x02000000)
  do local okM, M30 = pcall(require, "src.xd.Xd40Mesh30"); if okM and M30.OPEN22 then pcall(M30.install) end end -- xdopen22: the type-2 mesh rows' draw hook (installed by Xd17Battle only before)
  sys.mirror = {} -- xd39o9: quarter pictures drawn mirrored on both axes (as Xd18Battle's)
  for gi, g in ipairs(groups or {}) do if g.quarter then sys.mirror[gi - 1] = 3 end end -- xd39o9
  if M.STABLE20 then sys.stable20 = true end -- xd39o20: equal-depth parts keep the bank's row order (ParticleDraw1 opt-in)
  if M.STABLE20 and M.CTX26 then sys.ctx26 = M.ctx26 end -- xdopen26: the GS context order first (ParticleDraw1 opt-in, see M.CTX26)
  if M.UV17 and X.UVMIR18 ~= false then sys.uvMirror18 = true end -- xd39o17: each row's own uv range + wrap bits (Xd18Ptcl.uvMirror18 / mirrorFor18)
  if not sys:generator(0) then return false end
  s.xd39p = s.xd39p or {}
  s.xd39p[#s.xd39p + 1] = { v = recv and { t = recv.t, v = recv.v }, joint = joint or 0, sys = sys, groups = groups, name = name, acc = 0 }
  M.stats.started = M.stats.started + 1
  M.stats[name] = (M.stats[name] or 0) + 1
  return true
end

-- per frame: each system steps at 60 a second; its rider gets the draw list
function M.step(s, dt)
  local list = s.xd39p
  if not list then return end
  local X = require("src.xd.Xd18Ptcl")
  local keep = {}
  for _, e in ipairs(list) do
    local a = e.v and s:actorOf(e.v)
    if e.actor and e.actor ~= a then e.actor._xd39p = nil end
    e.actor = a
    if a then a._xd39p = a._xd39p or {}; a._xd39p[e] = true end
    e.acc = math.min(M.MAX_STEPS, e.acc + (dt or 0) * 60)
    local dark = X.DARK_ALPHA40
    X.DARK_ALPHA40 = nil -- the battle aura's fade of the 0x0800 rows is XD-BFX's battle look, not the bank's
    while e.acc >= 1 do e.acc = e.acc - 1; e.sys:update(); M.stats.steps = M.stats.steps + 1 end
    X.DARK_ALPHA40 = dark
    local code20 = M.BLEND20 and e.sys.uvMirror18 and X.BLEND18 -- xd39o20: the blend already comes from the row's flags & 7 (FROM CODE)
    if M.ADD then for _, p in ipairs(e.sys.particles) do
      if not code20 and math.floor((p.kind or 0) / 0x400000) % 4 == 0 then p.kind = (p.kind or 0) + 0x400000 end
      if M.NOENV and p.primEnv and (M.NOENV13 == false or M.OPAQUE13[(e.groups[(p.tex or -1) + 1] or {}).fmt or -1]) then p.primEnv, p.env, p.envT = nil, nil, nil; if math.floor(p.kind / 0x80) % 2 == 1 then p.kind = p.kind - 0x80 end end -- xd39o13: only on pictures without alpha
    end end
    if e.sys:done() then if a and a._xd39p then a._xd39p[e] = nil end else keep[#keep + 1] = e end
  end
  s.xd39p = #keep > 0 and keep or nil
end

-- the joint's frame in the world (row-major 4x4): the rider's world x its posed joint
function M.frameOf(a, joint)
  local MM = require("src.colosseum.render.ModelMesh")
  local w = a:world()
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  local j = sk and sk.world and sk.world[(joint or 0) + 1]
  if j then
    w = MM.mul4(w, { j[1], j[2], j[3], j[4], j[5], j[6], j[7], j[8], j[9], j[10], j[11], j[12], 0, 0, 0, 1 })
  end
  return w
end

-- xd39o14: ParticleDraw1's per-particle hook (its colour, blend, ENV shader and per-quad depth already set): a part with
-- flat14 (Xd18Ptcl.flat14: the half-extent right / up vectors in the system's frame) is drawn as that quad - its 4 corners
-- projected (centre - right - up .. ), the picture's mirror as ParticleDraw1.mirrorQuad's texture range. Anything else
-- goes to the hook that was there (battle/fx/Trail11). Chained again whenever another module replaces the hook.
local flatMesh
-- xd39o18, FROM THE HARDWARE RULE (GX interpolates texture coordinates perspective-correct): a flat quad was drawn as its 4
-- projected corners in a 2-triangle 2D fan, so its uv ran AFFINE in screen space - a tilted ring picture bent at the
-- quad's diagonal (the "slightly polygonal" ring outline at f1261). Now an N x N grid of projected points (each cell affine,
-- the error ~1/N^2): close to GX's per-pixel perspective. Battle flat16 quads too. XD18PERSP=0 = before.
M.PERSP18 = not (os.getenv and os.getenv("XD18PERSP") == "0")
M.PERSP18_N = 8
-- xdopen25, FROM CODE (the 3.2 draw path traced: the billboard draw 0x8012E14C sets NO z mode; the particle pass's z state is
-- 0x80138C4C's (compare on, LESS, no update: GX cache +0x165C / +0x1660 / +0x1658, set once per frame 0x8013A164 and after each
-- non-0x40 mesh row 0x80134BC0); only class 0x803FC328 (generator type 3, none in the opening banks) turns the compare off) +
-- THE HARDWARE RULE (GX compares each pixel's own Z): a FLAT quad (no flag 0x200: shipsphere's rainbow ring rows, the gold ray
-- streaks) is depth-tested per pixel, but the port drew the whole quad at its CENTRE's depth (Ptcl12.drawVp's per-call pz) - the
-- ring's centre sits inside the hull, so the whole ring hid behind the hull's near side where Dolphin (N1210-1250) draws its near
-- half over the hull. VD25 = the flat quad's grid points each carry their own clip depth (VertexDepth, as Xd40Mesh30.VDEPTH24) -
-- the "per-row z-off" OPENING-24 probed was this per-vertex depth. Opening banks (and battle flat16 quads only with
-- XD25VDB=1, not checked vs Dolphin). XD25VD=0 = before (one depth per quad).
M.VD25 = not (os.getenv and os.getenv("XD25VD") == "0")
M.VD25B = os.getenv and os.getenv("XD25VDB") == "1"
M.FORMAT25 = { { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexDepth", "float", 1 } }
local vdEnv25
function M.vdEnvShader25() -- xdopen25: Ptcl12's PRIM / ENV pixel mix with the per-vertex depth
  if vdEnv25 ~= nil then return vdEnv25 or nil end
  local ok, sh = pcall(love.graphics.newShader, [[
#ifdef VERTEX
attribute float VertexDepth;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
]] .. require("src.xd.Xd40Mesh30").depthLine28() .. [[ // xdopen28: near side unclamped (Xd40Mesh30.NEAR28; was clamp(VertexDepth, -1.0, 1.0))
  return p;
}
#endif
#ifdef PIXEL
uniform vec4 envColour;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 t = Texel(tex, uv);
  return vec4(mix(envColour.rgb, colour.rgb, t.rgb), mix(envColour.a, colour.a, t.a));
}
#endif
]])
  vdEnv25 = ok and sh or false
  if not ok then M.stats.vdErr25 = tostring(sh) end
  return vdEnv25 or nil
end
function M.flatDraw(g, e, p, img, mir, fs, ft, project, world16, penv)
  local f = p.flat14
  if world16 then local pr = project; project = function(px, py, pz) return pr(world16({ x = px, y = py, z = pz })) end end -- xd40b16: battle - the corners through SeqPlayer1's system -> world map (anchor, turn, size class)
  local x, y, z = p.x, p.y, p.z
  local cs = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  local q = mir and mir > 0 and PD.mirrorQuad and PD.mirrorQuad(img, mir)
  local u0, uw = 0, (q and mir % 2 == 1) and 2 or 1
  local v0, vh = (q and mir >= 2 and mir < 4) and 1 or 0, (q and mir >= 2) and 2 or 1 -- xd40b18: mir 6 / 7 = T 0..2 (Xd18Ptcl.uvMirror18)
  if fs and fs < 0 then u0, uw = u0 + uw, -uw end
  local vd25 = M.VD25 and PD.vdepth24 and (not world16 or M.VD25B) or nil -- xdopen25: the depth-tested pass is on (Ptcl12.drawVp)
  if M.PERSP18 then -- xd39o18: an N x N grid of projected points (see M.PERSP18)
    local N, pts = M.PERSP18_N, {}
    for i = 0, N do
      local a = -1 + 2 * i / N
      for j = 0, N do
        local b = -1 + 2 * j / N
        local sx, sy, _w25, nz25 = project(x + a * f[1] + b * f[4], y + a * f[2] + b * f[5], z + a * f[3] + b * f[6]) -- xdopen25: + the point's own depth
        if not sx then pts = nil; break end
        if not nz25 then vd25 = nil end -- xdopen25
        pts[i * (N + 1) + j + 1] = { sx - e.sx, sy - e.sy, u0 + (a + 1) / 2 * uw, v0 + (1 - b) / 2 * vh, 1, 1, 1, 1, nz25 or 0 } -- xdopen25: + depth (FORMAT25 only)
      end
      if not pts then break end
    end
    if pts then
      local tri = {}
      for i = 0, N - 1 do for j = 0, N - 1 do
        local p00, p10, p11, p01 = pts[i * (N + 1) + j + 1], pts[(i + 1) * (N + 1) + j + 1], pts[(i + 1) * (N + 1) + j + 2], pts[i * (N + 1) + j + 2]
        tri[#tri + 1] = p00; tri[#tri + 1] = p10; tri[#tri + 1] = p11
        tri[#tri + 1] = p00; tri[#tri + 1] = p11; tri[#tri + 1] = p01
      end end
      if vd25 then -- xdopen25: each grid point at its own depth (M.VD25)
        local sh
        if penv then
          sh = M.vdEnvShader25()
          if sh then
            local c = require("src.colosseum.Ps35").lerpCol(p.env, p.envT, p.envN, p.envR)
            if c then pcall(sh.send, sh, "envColour", { c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 }) else sh = nil end
          end
        else
          sh = require("src.xd.Xd40Mesh30").vdepthShader24()
        end
        if sh then
          if not M._gridMesh25 or M._gridN25 ~= N then
            local ok, m = pcall(love.graphics.newMesh, M.FORMAT25, tri, "triangles", "stream")
            if ok then M._gridMesh25, M._gridN25 = m, N end
          else
            M._gridMesh25:setVertices(tri)
          end
          if M._gridMesh25 and M._gridN25 == N then
            local prev = g.getShader()
            M._gridMesh25:setTexture(img)
            g.setShader(sh)
            g.draw(M._gridMesh25, e.sx, e.sy)
            g.setShader(prev)
            if q then img:setWrap("clamp", "clamp") end
            M.stats.flat = (M.stats.flat or 0) + 1
            M.stats.vd25 = (M.stats.vd25 or 0) + 1
            return true
          end
        end
      end
      if not M._gridMesh or M._gridN ~= N then
        local ok, m = pcall(love.graphics.newMesh, tri, "triangles", "stream")
        if ok then M._gridMesh, M._gridN = m, N end
      else
        M._gridMesh:setVertices(tri)
      end
      if M._gridMesh and M._gridN == N then
        M._gridMesh:setTexture(img)
        g.draw(M._gridMesh, e.sx, e.sy)
        if q then img:setWrap("clamp", "clamp") end
        M.stats.flat = (M.stats.flat or 0) + 1
        M.stats.persp18 = (M.stats.persp18 or 0) + 1
        return true
      end
    end
  end
  local vs = {}
  for i, c in ipairs(cs) do
    local sx, sy = project(x + c[1] * f[1] + c[2] * f[4], y + c[1] * f[2] + c[2] * f[5], z + c[1] * f[3] + c[2] * f[6])
    if not sx then if q then img:setWrap("clamp", "clamp") end; return true end
    vs[i] = { sx - e.sx, sy - e.sy, u0 + (c[1] + 1) / 2 * uw, v0 + (1 - c[2]) / 2 * vh, 1, 1, 1, 1 }
  end
  if not flatMesh then
    local ok, m = pcall(love.graphics.newMesh, vs, "fan", "stream")
    if not ok then return false end
    flatMesh = m
  else
    flatMesh:setVertices(vs)
  end
  flatMesh:setTexture(img)
  g.draw(flatMesh, e.sx, e.sy) -- at the centre (Ptcl12.drawVp's per-quad depth looks the centre up)
  if q then img:setWrap("clamp", "clamp") end
  M.stats.flat = (M.stats.flat or 0) + 1
  return true
end
-- xdopen26, FROM CODE: the GS render contexts are built from 0x1C-byte tables (0x802B7F5C; tables r13-0x7E20/-0x7E1C/-0x7E18/
-- -0x7E14 = kinds {2} / {0,2,4,6,7} / {0..7} / {0,auto,2,4,6,7}); each new context is linked after the previous (0x802AA1C4 mode 2),
-- so the contexts draw in kind order, and every kind-4 record clears Z first (+0xE -> ctx flag 0x100 -> 0x802A8D28's clear).
-- CTX26: a billboard part sorts by the lowest context kind its row draws in before depth - the kind-4 rings / tractor beam
-- draw after every kind-2 row (glare 9, alpha-blended rows 8 / 9 no longer over the additive rings). XD26CTX=0 = before.
M.CTX26 = not (os.getenv and os.getenv("XD26CTX") == "0")
function M.ctx26(p) -- (pure) a part's render-context order key: the lowest kind in p.lay25 (Xd18Ptcl.layers25), 2 (main 3D) if none
  local L = p and p.lay25
  if not L then return 2 end
  for k = 0, 5 do if L[k] then return k end end
  return 2
end
-- xdopen25: a billboard drawn only in the kind-4 render context (Xd18Ptcl.layers25) has no scene depth: drawn with the depth
-- compare off inside the depth-tested pass; the next other billboard turns it back on (the pass's push / pop restores it after).
-- xdopen29: THE COMPARE LEAKED. CTX26 sorts the kind-4 billboards LAST, so the system's type-2 meshes (ParticleDraw1's meshHook30,
-- right after the billboards) inherited "always": scene 12's gold disc (shipsphere rows 0x3E8 / 0x440, kind 2) drew over the
-- hull even at depth 0.9999 (OPENING-28's Z28) while the hull WAS in the depth buffer (kit probe DEPTH29, pshots o29a). And
-- _sw25 outlived the pop, so the next system's first kind-4 billboard kept the compare on. FROM CODE (0x80138C4C: compare on,
-- set once per frame and again after each non-0x40 mesh row 0x80134BC0): Xd40Mesh30.draw turns the compare back on (reset29)
-- and a stale _sw25 is dropped here. XD29SW=0 = before.
M.SW29 = not (os.getenv and os.getenv("XD29SW") == "0")
function M.reset29(g) -- xdopen29: the depth compare back on before the mesh rows (a kind-4 billboard left it off)
  if M.SW29 and M._sw25 then g.setDepthMode("lequal", false); M._sw25 = nil; M.stats.reset29 = (M.stats.reset29 or 0) + 1 end
end
function M.partHook25(g, p)
  local PD = package.loaded["src.colosseum.battle.fx.ParticleDraw1"]
  if not (PD and PD.vdepth24) then return end
  local L = p.lay25
  local off = L and L[4] and not L[2]
  if M.SW29 and M._sw25 then local okD, dm = pcall(g.getDepthMode); if okD and dm ~= "always" then M._sw25 = nil end end -- xdopen29: a flag left by the last system (its pop restored the compare) is dropped
  if off and not M._sw25 then
    g.setDepthMode("always", false); M._sw25 = true
    M.stats.lay25 = (M.stats.lay25 or 0) + 1
  elseif not off and M._sw25 then
    g.setDepthMode("lequal", false); M._sw25 = nil
  end
end
local function flatHook()
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  if PD.partHook25 ~= M.partHook25 then PD.partHook25 = M.partHook25 end -- xdopen25
  if M._flatHook and PD.trailHook == M._flatHook then return end
  local prev = PD.trailHook
  M._flatHook = function(g, e, p, img, mir, fs, ft, project, world, penv)
    if p.flat14 and not world then
      local ok, r = pcall(M.flatDraw, g, e, p, img, mir, fs, ft, project, nil, penv) -- xdopen25: + penv (the PRIM / ENV shader is on)
      if ok then return r end
      M.err = tostring(r)
    elseif p.flat14 and world and p.flat16 then -- xd40b16: a battle system's flat quad (Xd18Ptcl.FLAT16)
      local ok, r = pcall(M.flatDraw, g, e, p, img, mir, fs, ft, project, world, penv) -- xdopen25: + penv
      if ok then return r end
      M.err = tostring(r)
    end
    if prev then return prev(g, e, p, img, mir, fs, ft, project, world, penv) end
    return false
  end
  PD.trailHook = M._flatHook
end
M.flatHook = flatHook

local function drawn(a, vp)
  local P = require("src.colosseum.battle.fx.Ptcl12")
  local MM = require("src.colosseum.render.ModelMesh")
  flatHook() -- xd39o14
  for e in pairs(a._xd39p) do
    if #e.sys.particles > 0 and #P.queue < 32 then
      local W = M.frameOf(a, e.joint)
      P.queue[#P.queue + 1] = { st = { sys = e.sys, groups = e.groups }, vp = MM.mul4(vp, W), game = false, f = a._xd39pf, noz24 = M.NOZ24 and M.NOZ24[e.name] or nil } -- xdopen24: + noz24 (probe)
      M.stats.drawn = M.stats.drawn + #e.sys.particles
    end
  end
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local c35 = nat[35] or {}
  nat[35] = c35
  local o107 = c35[107]
  c35[107] = function(vm, th, n)
    if M.ON then
      local ref, joint = VM.num(n.top(1)), VM.num(n.top(2))
      local ok, r = pcall(M.start, s, n.recv, ref and math.floor(ref), joint and math.floor(joint))
      if ok and r then return 0 end
    end
    return o107 and o107(vm, th, n) or 0
  end
end

function M.install(XS)
  if XS._xd39p then return end
  XS._xd39p = true
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").install() end) -- its queue is drawn at Gfx.finish
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    local ok, err = pcall(M.step, s, math.min(dt or 0, 0.1))
    if not ok then M.err = tostring(err) end
    if s.xd39p and s.f then for _, e in ipairs(s.xd39p) do if e.actor then e.actor._xd39pf = s.f end end end
    return r
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    for _, e in ipairs(s.xd39p or {}) do if e.actor then e.actor._xd39p = nil end end
    s.xd39p = nil
    return oLoad(s, rec, ...)
  end
  local A = require("src.colosseum.field.FieldActor")
  local oDraw = A.draw
  function A.draw(self, vp, view, opts)
    local r = oDraw(self, vp, view, opts)
    if self._xd39p and self._xd39pf and vp and not (M.ONCE20 and opts and opts.pass == "opa") then -- xd39o20: Xd39Xlu16 draws an actor twice (pass "opa", then "xlu"): the banks were queued on both = every additive layer doubled; now once (with the XLU pass)
      local ok, err = pcall(drawn, self, vp)
      if not ok then M.err = tostring(err) end
    end
    return r
  end
end

return M
