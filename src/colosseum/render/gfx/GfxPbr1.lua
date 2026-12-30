-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SURFACE DEPTH THAT SHOWS (graphics PBR round 1).
--
-- User report (2026-12-22): "the PBR textures aren't actually showing the depth, the textures look
-- like they're baked with them and flat though with the graphic enhancements on".
--
-- What was measured (kit scratch_claude/colosseum/pbr1, docs/colosseum/GRAPHICS.md "PBR round 1"):
--   * the maps ARE bound and sampled per draw (MAPS BOUND view; 98 of 114 draws in M1_out), the
--     cotangent frame's sign is right (FRAME view, round 5's fix) - the plumbing works;
--   * but the run-time height (GfxHeight) is GROOVE LINES ONLY: 1 - groove + 10 % of the luminance
--     detail. Brick and paving faces are perfectly flat between 1-2 texel mortar lines (NORMALS and
--     RELIEF views: flat cyan / grey everywhere except thin lines), so the lit result is an emboss
--     filter drawn on a flat picture - the "baked" look;
--   * the baked (vertex-lit) surfaces - almost every town surface - are re-lit only through a colour
--     ratio against ONE light (key / sun) with a 45 % ambient floor; the room's point lights never
--     touch their normals, and their highlights come from the key light only;
--   * NEXT-GEN STYLE = REMASTER halves SURFACE DEPTH (1 original texel deep) and keeps the relief
--     boost at 1.0: parallax over a 1-texel groove moves nothing that can be seen;
--   * the material AO (cavity) multiplied the whole lit colour (in the composite), not the ambient.
--
-- This module (new file; anchored hook lines in Gfx / GfxSurface / GfxHeight / GfxSettings, tagged
-- `-- pbr1`):
--   * HEIGHT (GfxHeight, built when SURFACE RELIEF MODEL = DEPTH + PER-PIXEL LIGHT): the groove
--     measure after line support is blurred wide (about 2 original texels) into a BEVEL: brick,
--     stone and paving faces slope down towards their mortar (pillowed faces, rounded edges), plus a
--     third of the luminance's own band-passed detail (pits, grain, chips) instead of a tenth;
--   * LIGHT on baked surfaces: the game's colour re-lit by the per-pixel normal against the relief
--     light (sun / key, elevation held low enough to show relief) AND the room's point / spot lights,
--     each weighted by its attenuated brightness, relative to the flat surface (the game's mean
--     colour is kept); the material AO (cavity) only in the ambient share; highlights from the point
--     lights too (Blinn-Phong x Fresnel, the kind's gloss), with roughness varied per texel by the
--     height (crevices rougher, raised faces a little smoother);
--   * DEPTH per material kind: masonry / rock stronger, ground a little less, wood, painted panels
--     and metal subtle (GfxMatClass kinds);
--   * debug views ALBEDO, WORLD NORMAL, N.L (relief light), SPECULAR ONLY.
-- Parallax occlusion mapping is GfxSurface's (round 5): the PARALLAX / PARALLAX STEPS rows; with the
-- bevelled height it finally has something to march through.
--
-- OFF (SURFACE RELIEF MODEL = ROUND 9): every new term is multiplied / mixed by ngPbrOn = 0, so the
-- pixels are those of round 9 exactly; below next-gen nothing of this runs at all. OpenGL ES: the
-- point-light loops are compiled out (#ifdef GL_ES) - the sun relief, bevel and AO remain.
-- Nothing here reads the disc.

local P1 = {}
P1.status = {}
P1.VERSION = 1
P1.MAPV = 4 -- the height model's version (in the surface-map cache key: GfxHeight.sig "b<MAPV>") -- pbr2: 3 -> 4 (lines vs fragments, pit filter)

-- ---- tuning -------------------------------------------------------------------------------------------
-- height: bevel amplitude (share of the full depth), its reach in ORIGINAL texels, the detail share
P1.BEVEL = 0.4
P1.BEVEL_REACH = 2.0
P1.DETAIL = 0.33
P1.STAGE_DETAIL = 0.4
-- pbr2: dotted / short mortar read as pits: every short dash was bevelled into a round dimple. Now only LINES
-- (groove continuous for LINE_LONG x the support reach on both sides, in one of 4 directions) feed the bevel and keep
-- their full depth; a FRAGMENT (a dash, a speck) keeps FRAG of its groove and no bevel - a shallow mark on a slab.
-- PIT: the share of the luminance detail kept where it goes DOWN (dark specks, chips); raised grain keeps it all.
P1.LINE_LONG = 2.2
P1.FRAG = 0.3
P1.PIT = 0.5
-- pbr3: the debug views' per-pixel values (KSeen, SpecSeen, LSeen) only while a debug view is shown
P1.SEEN_GUARD = true
-- light: x ambient share, y relief-light weight, z point-light weight, w ratio clamp (high)
P1.K = { 0.3, 1.0, 0.8, 1.9 }
-- x roughness variation by height, y point-light highlight strength on baked surfaces
P1.ROUGH = { 0.8, 0.6 }
-- depth per kind (times GfxSurface's DEPTH_TEXELS x SURFACE DEPTH x RELIEF STRENGTH)
P1.DEPTH = { stone = 1.6, ground = 1.2, wood = 0.85, panel = 0.5, metal = 0.35 }

-- ---- settings ---------------------------------------------------------------------------------------
-- the new model is on with next-gen + surface maps unless the row says ROUND 9
function P1.on(st)
  if not (st and st.ng and st.surf and st.surf.on) then return false end
  local eff = st.eff or {}
  return eff.ngPbr ~= "r9"
end

-- the depth multiplier of a kind (GfxSurface's binder)
function P1.depthMul(st, kind)
  if not P1.on(st) then return 1 end
  return P1.DEPTH[kind] or 1
end

-- ---- the shader text ---------------------------------------------------------------------------------
-- before ngRoomLight: the switch and the ambient AO (the room-lit path reads it)
P1.DECL0 = [[
// ---- pbr round 1 (GfxPbr1): the switch, the ambient-only material AO ----
uniform float ngPbrOn;
uniform float ngPbrChar;
float ngPbrAmb = 1.0;
]]

-- before ngShade (after the round 5 - 7 declarations)
P1.DECL = [[
// ---- pbr round 1 (GfxPbr1): relief from the sun and the point lights, highlights, debug views ----
uniform vec4 ngPbrK;
uniform vec2 ngPbrRough;
vec3 ngPbrSpecSeen = vec3(0.0);
float ngPbrLitSeen = 0.0;
vec3 ngPbrKSeen = vec3(1.0);
vec4 ngPbrLSeen = vec4(1.0);

// a point / spot light's direction and attenuated weight at P (as ngRoomLight); not on OpenGL ES
// (GLSL ES 1 indexes uniform arrays with loop indices only)
#ifndef GL_ES
float ngPbrLoc(int i, vec3 P, out vec3 L)
{
    L = ngLocPos[i].xyz - P;
    float d = length(L);
    L /= max(d, 1e-4);
    float ca = 1.0;
    vec3 A = ngLocA[i];
    if (ngLocPos[i].w > 1.5) { ca = dot(-L, ngLocDir[i]); }
    float ang = max(A.x + A.y * ca + A.z * ca * ca, 0.0);
    vec3 K = ngLocK[i];
    return min(ang / max(K.x + K.y * d + K.z * d * d, 1e-4), 4.0);
}
// pbr3: ngPbrMask = the lights that can reach this part (GfxPbr3: per-part culling, one bit per light)
uniform float ngPbrMask;
bool ngPbrUse(int i) { return mod(floor(ngPbrMask / exp2(float(i))), 2.0) > 0.5; }
#endif

// baked (vertex-lit) surfaces: the game's colour re-lit by the per-pixel normal against the relief
// light and the room's point lights, relative to the flat surface; the cavity AO in the ambient only
float ngPbrRelief(vec3 Nm, vec3 P, vec3 V)
{
    if (ngSurfOn < 0.5 || ngSurfRel <= 0.0 || ngSurfGate.y <= 0.0) { return 1.0; }
    vec3 Ng = ngSurfNg;
    vec3 Ls = ngRelLight(Ng, normalize(V));
    float a = ngPbrK.x;
    float num = a * ngPbrAmb + ngPbrK.y * max(dot(Nm, Ls), 0.0) * ngSurfShadow;
    float den = a + ngPbrK.y * max(dot(Ng, Ls), 0.0);
#ifndef GL_ES
    for (int i = 0; i < NG_NLOCAL; i++) {
        if (float(i) >= ngLocCount) { break; }
        if (!ngPbrUse(i)) { continue; } // pbr3: this light cannot reach the part
        vec3 L;
        float w = ngPbrK.z * ngPbrLoc(i, P, L) * dot(ngLocCol[i], vec3(0.299, 0.587, 0.114));
        num += w * max(dot(Nm, L), 0.0);
        den += w * max(dot(Ng, L), 0.0);
    }
#endif
    float r = num / max(den, 1e-3);
    return mix(1.0, clamp(r, 0.2, ngPbrK.w), ngSurfRel * ngSurfGate.y);
}

// the gloss varied by the height: crevices rougher, raised faces a little smoother
float ngPbrGloss(float g)
{
    if (ngPbrOn < 0.5 || ngSurfOn < 0.5) { return g; }
    float h = Texel(ngSurfMap, ngSurfUV).a;
    return clamp(g * mix(1.0, 0.55 + 0.6 * h, ngPbrRough.x), 0.0, 1.0);
}

// highlights of the room's point lights on a baked surface (the room-lit path has its own)
vec3 ngPbrLocSpec(vec3 N, vec3 P, vec3 V, float spow, vec3 f0, float gloss)
{
    vec3 s = vec3(0.0);
#ifndef GL_ES
    for (int i = 0; i < NG_NLOCAL; i++) {
        if (float(i) >= ngLocCount) { break; }
        if (!ngPbrUse(i)) { continue; } // pbr3: this light cannot reach the part
        vec3 L;
        float w = ngPbrLoc(i, P, L);
        if (w <= 0.0) { continue; } // pbr3: no light, no highlight (the product is 0): lobe / Fresnel skipped
        s += ngLocCol[i] * w * ngLobe(N, L, V, spow) * ngFresnel(f0, gloss, N, L, V);
    }
#endif
    return s * ngPbrRough.y;
}

vec3 ngPbrWorldN(vec3 N)
{
    vec3 w = (ngViewToWorld * vec4(N, 0.0)).xyz;
    float l = length(w);
    return l > 1e-6 ? w / l : N;
}

// debug views 17 - 21: albedo, world normal, N.L (relief light), highlights only, draw flags
// (R = character draw, G = the material's light channel, B = room-lit)
vec4 ngPbrDebug(vec4 o, vec4 c, vec3 N, vec3 V)
{
    if (ngSurfDbg < 16.5) { return o; }
    if (ngSurfDbg < 17.5) { return vec4(c.rgb, o.a); }
    if (ngSurfDbg < 18.5) { return vec4(ngPbrWorldN(N) * 0.5 + 0.5, o.a); }
    if (ngSurfDbg < 19.5) { return vec4(vec3(max(dot(N, ngRelLight(ngSurfNg, normalize(V))), 0.0)), o.a); }
    if (ngSurfDbg < 20.5) { return vec4(ngPbrSpecSeen, o.a); }
    if (ngSurfDbg < 21.5) { return vec4(ngPbrChar, ngPbrLitSeen, ngRoomLit, o.a); }
    if (ngSurfDbg < 22.5) { return vec4(ngPbrKSeen * 0.5, o.a); }
    return vec4(ngPbrLSeen.rgb * 0.5, o.a);
}
]]

local function esc(s) return (s:gsub("%%", "%%%%")) end
local function lit(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

P1.A = {
  shade = "vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)",
  roomFn = "vec3 ngRoomLight(vec3 P, vec3 N, float sh, vec3 V, float spow)",
  roomAmb = "vec3 li = ngAmb;",
  surfNg = "ngSurfNg = N;",
  lt = "else { lt = min(0.66 + 0.5 * ndl * sh, 1.1); }",
  ltLit = "else if (isLit > 0.5) { lt = mix(1.0, 0.62 + 0.38 * sh, ngShadowOn); }",
  relief = "col *= ngSurfReliefK(N);",
  rim = "if (ngCharShade > 0.5 && ngRoomLit < 0.5) {", -- rimfix1
  gloss = "ngMatApply(gloss, metal, water);",
  spec = "hiSum += ngKeyCol * spec * ngMatSpecK();",
  specSum = "col += ngSpecModel > 0.5 ? ngSoftCap(hiSum, ngHiCap) : hiSum;",
  ao = "col = ngSurfAoApply(col, ngSurfCav);",
  teAo = "col = ngSurfAoApply(col, mix(1.0, texORM.r, texAoStrength * ngSurfTeAo));",
  final = "return ngLookFinal(c, col, N, V, P, gloss, metal, nearK);",
}

-- the variant source (after GfxLook7's patch) -> patched source, status
function P1.patch(src)
  local status = {}
  P1.status = status
  if type(src) ~= "string" then status.core = "no source"; return src, status end
  if src:find("uniform float ngPbrOn;", 1, true) then status.core = "already"; return src, status end
  if not src:find("uniform float ngLookOn;", 1, true) then status.core = "no GfxLook7 patch"; return src, status end
  local A = P1.A
  for _, k in ipairs({ "shade", "roomFn", "roomAmb", "surfNg", "relief" }) do
    if not src:find(A[k], 1, true) then status.core = "missing anchor " .. k; return src, status end
  end
  local p = src
  local function sub(name, pat, rep)
    local q, k = p:gsub(lit(pat), rep, 1)
    if k == 1 then p = q; status[name] = "ok"; return true end
    status[name] = "missing"
    return false
  end
  sub("decl0", A.roomFn, esc(P1.DECL0) .. "%0")
  -- rimfix1 (user 2026-12-30: "the strength boulders you can see through like the ground shows through"): the rim light and cloth sheen
  -- of CHARACTER SHADING are a person's / POKeMON's; a prop with a light set of its own got them too, and a round rock looked like glass
  sub("rim", A.rim, "if (ngCharShade > 0.5 && ngRoomLit < 0.5 && ngPbrChar > 0.5) {")
  sub("roomAmb", A.roomAmb, "vec3 li = ngAmb * ngPbrAmb;")
  sub("decl", A.shade, esc(P1.DECL) .. "%0")
  -- the ambient AO is known once the surface normal block runs (before any light is summed)
  sub("surfNg", A.surfNg, "%0\n    ngPbrAmb = mix(1.0, ngSurfCav, ngPbrOn);\n    ngPbrLitSeen = isLit;")
  -- the baked path's base light from the flat normal (the relief ratio carries the normal map)
  -- (NPC fix: people / POKeMON whose materials have no light channel were re-lit as baked town walls,
  -- 0.66 + 0.5 N.L: their side away from the key light lost a third; the lit ones lost 38 % in their own
  -- shadow-map shadow on top of the game's light. Characters (ngPbrChar) get a mean-keeping, subtle term)
  sub("lt", A.lt, "else { lt = mix(min(0.66 + 0.5 * mix(ndl, max(dot(ngSurfNg, ngKeyDir), 0.0), ngPbrOn) * sh, 1.1), min(0.9 + 0.2 * ndl * sh, 1.1), ngPbrChar); }")
  sub("ltLit", A.ltLit, "else if (isLit > 0.5) { lt = mix(1.0, mix(0.62 + 0.38 * sh, 0.85 + 0.15 * sh, ngPbrChar), ngShadowOn); }")
  local dbgIf = P1.SEEN_GUARD and "if (ngSurfDbg > 16.5) " or "" -- pbr3: the debug views' values only while one is shown
  sub("relief", A.relief, dbgIf .. "ngPbrKSeen = col / max(c.rgb * l, vec3(1e-3));\n        col *= ngPbrOn > 0.5 ? ngPbrRelief(N, P, V) : ngSurfReliefK(N);")
  sub("gloss", A.gloss, "%0\n    gloss = ngPbrGloss(gloss);")
  sub("spec", A.spec, "%0\n        if (ngPbrOn > 0.5 && !roomLit) { hiSum += ngPbrLocSpec(N, P, V, spow, mix(vec3(0.04), c.rgb, metal), gloss) * ngMatSpecK(); }")
  sub("specSum", A.specSum, "%0\n    " .. dbgIf .. "{ ngPbrSpecSeen = ngSpecModel > 0.5 ? ngSoftCap(hiSum, ngHiCap) : hiSum;\n    ngPbrLSeen = vec4(col / max(c.rgb * l, vec3(1e-3)), 1.0); }")
  sub("ao", A.ao, "col = ngSurfAoApply(col, mix(ngSurfCav, 1.0, ngPbrOn));")
  if p:find(A.teAo, 1, true) then
    -- the texture agent's ORM AO (ENHANCED STORE): into the ambient too
    sub("teAo", A.teAo, "col = ngSurfAoApply(col, mix(1.0, texORM.r, texAoStrength * ngSurfTeAo * (1.0 - ngPbrOn)));\n        ngPbrAmb *= mix(1.0, mix(1.0, texORM.r, texAoStrength), ngPbrOn);")
  end
  sub("final", A.final, "return ngPbrDebug(ngLookFinal(c, col, N, V, P, gloss, metal, nearK), c, N, V);")
  status.core = "ok"
  return p, status
end

-- ---- per frame (GfxSurface.sendFrame, after GfxLook7's) ------------------------------------------------
function P1.sendFrame(sh, st)
  local function send(name, ...) if sh:hasUniform(name) then sh:send(name, ...) end end
  local on = P1.on(st)
  send("ngPbrOn", on and 1 or 0)
  send("ngPbrK", P1.K)
  send("ngPbrRough", P1.ROUGH)
  require("src.colosseum.render.gfx.GfxPbr3").sendFrame(sh) -- pbr3: every light until a part's mask says otherwise
  -- the world normal view needs the inverse view even with the probe off
  if on and st.view and sh:hasUniform("ngViewToWorld") then
    local GM = require("src.colosseum.render.gfx.GfxMath")
    local iv = GM.inverse(st.view)
    if iv then sh:send("ngViewToWorld", "row", GM.rows(iv)) end
  end
end

-- per draw (GfxSurface's binder): a person / POKeMON draw (not the room, a stage or a prop)
P1.CHAR_FIX = true
local lastChar = setmetatable({}, { __mode = "k" })
function P1.sendDraw(sh, st)
  local v = (P1.CHAR_FIX and st and st.ng and not st.drawEnv) and 1 or 0
  if lastChar[sh] ~= v then
    lastChar[sh] = v
    if sh:hasUniform("ngPbrChar") then pcall(sh.send, sh, "ngPbrChar", v) end
  end
end

-- ---- the height model (GfxHeight.build, after the line-support pass) ------------------------------------
P1.SRC = {}
-- the line support pass, kept apart: r = 1 - groove, g = the line-supported groove (the bevel follows
-- it; the raw measure was tried: its specks became rows of beads), b = detail (0.5 = none), a = mask.
-- The detail: the GROOVE pass's fine band (1.5 texels) plus a wider band of the luminance (its own
-- texel against a ring of 8 at `ring` map texels) - grain, pits and chips of the stone
P1.SRC.PLINE = [[
uniform vec2 px;
uniform float reach;
uniform Image lumTex;
uniform float ring;
uniform float longK;
uniform float frag;
uniform float pit;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float L = Texel(lumTex, uv).r;
    float m = 0.0;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.785398;
        m += Texel(lumTex, uv + vec2(cos(a), sin(a)) * px * ring).r;
    }
    float wide = clamp(0.5 + (L - m / 8.0) * 2.0, 0.0, 1.0);
    float det = 0.5 * (c.g + wide);
    // pbr2: the pit filter (dark specks go down less than grain goes up)
    if (det < 0.5) { det = 0.5 - (0.5 - det) * pit; }
    float g = c.r;
    float sup = 0.0;
    vec2 d0 = vec2(px.x, 0.0) * reach;
    vec2 d1 = vec2(0.0, px.y) * reach;
    vec2 d2 = vec2(px.x, px.y) * reach * 0.7071;
    vec2 d3 = vec2(px.x, -px.y) * reach * 0.7071;
    sup = max(sup, min(Texel(tex, uv + d0).r, Texel(tex, uv - d0).r));
    sup = max(sup, min(Texel(tex, uv + d1).r, Texel(tex, uv - d1).r));
    sup = max(sup, min(Texel(tex, uv + d2).r, Texel(tex, uv - d2).r));
    sup = max(sup, min(Texel(tex, uv + d3).r, Texel(tex, uv - d3).r));
    float gl = min(g, sup * 1.25);
    // pbr2: lines vs fragments - the same support again at longK x reach (both sides, same direction)
    float sl = 0.0;
    sl = max(sl, min(min(Texel(tex, uv + d0).r, Texel(tex, uv - d0).r), min(Texel(tex, uv + d0 * longK).r, Texel(tex, uv - d0 * longK).r)));
    sl = max(sl, min(min(Texel(tex, uv + d1).r, Texel(tex, uv - d1).r), min(Texel(tex, uv + d1 * longK).r, Texel(tex, uv - d1 * longK).r)));
    sl = max(sl, min(min(Texel(tex, uv + d2).r, Texel(tex, uv - d2).r), min(Texel(tex, uv + d2 * longK).r, Texel(tex, uv - d2 * longK).r)));
    sl = max(sl, min(min(Texel(tex, uv + d3).r, Texel(tex, uv - d3).r), min(Texel(tex, uv + d3 * longK).r, Texel(tex, uv - d3 * longK).r)));
    float gline = min(g, sl * 1.25);
    gl = max(gline, gl * frag);
    return vec4(1.0 - gl, gline, det, c.b);
}
]]
-- a wide blur of the groove (g); r, b, a carried (step: map texels between taps)
P1.SRC.GBLUR = [[
uniform vec2 dir;
uniform float radius;
uniform float stepK;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float s = 0.0;
    float w = 0.0;
    for (int i = -4; i <= 4; i++) {
        float fi = float(i) * stepK;
        float k = exp(-fi * fi / max(2.0 * radius * radius, 0.5));
        s += Texel(tex, uv + dir * fi).g * k;
        w += k;
    }
    return vec4(c.r, s / max(w, 1e-5), c.b, c.a);
}
]]
-- the height: the groove, the bevel towards it, the detail
P1.SRC.PCOMB = [[
uniform float bevel;
uniform float detail;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float gl = 1.0 - c.r;
    // the wide blur of a thin line peaks near width / (2.5 radius): a full rim within about one radius
    float bev = smoothstep(0.01, 0.16, c.g);
    bev = 1.0 - (1.0 - bev) * (1.0 - bev);
    float h = 1.0 - 0.9 * gl - bevel * bev + (c.b - 0.5) * detail;
    h = clamp(h, 0.0, 1.0);
    h = mix(1.0, h, c.a);
    return vec4(h, h, h, 1.0);
}
]]

local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local ok, made = pcall(love.graphics.newShader, P1.SRC[name])
    if not ok then P1.lastError = "shader " .. name .. ": " .. tostring(made); made = false end
    shaders[name] = made
    s = made
  end
  return s or nil
end

-- the bevel radius / tap step in map texels for k map texels per original texel (pure)
function P1.bevelRadius(k)
  local r = math.max(1, P1.BEVEL_REACH * (k or 1))
  return r, math.max(1, r / 4)
end

-- called by GfxHeight.build in place of its LINE pass: src = the GROOVE output (r groove, g detail,
-- b mask), dst = the canvas the height goes to, spare = a same-size scratch canvas; run(dst, sh, src, u)
-- is GfxHeight's draw helper. Returns true when done (false: the caller runs its own LINE pass).
function P1.height(run, src, dst, spare, px, reach, k, kind, lum)
  local sl, sb, sc = shader("PLINE"), shader("GBLUR"), shader("PCOMB")
  if not (sl and sb and sc and lum) then return false end
  run(dst, sl, src, { px = px, reach = reach, lumTex = lum, ring = math.max(1.5, 1.5 * (k or 1)), longK = P1.LINE_LONG, frag = P1.FRAG, pit = P1.PIT }) -- pbr2: lines vs fragments + pit filter
  local r, stepK = P1.bevelRadius(k)
  run(spare, sb, dst, { dir = { px[1], 0 }, radius = r, stepK = stepK })
  run(dst, sb, spare, { dir = { 0, px[2] }, radius = r, stepK = stepK })
  run(spare, sc, dst, { bevel = P1.BEVEL, detail = (kind == "stage") and P1.STAGE_DETAIL or P1.DETAIL })
  run(dst, nil, spare)
  P1.stats.heights = (P1.stats.heights or 0) + 1
  return true
end
P1.stats = {}

return P1
