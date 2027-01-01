-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SURFACE MAPS IN THE NEXT-GEN MODE (graphics round 5).
--
-- Round 4 let the texture agent's baked maps (src/colosseum/tex: normal +
-- height, AO / roughness / metal) into the next-gen shader through their own
-- text patch. On the brick walls and floors of Phenac they barely showed.
-- What this round found (docs/colosseum/GRAPHICS.md, round 5):
--   * the maps were sampled with the default CLAMP wrap while the albedo
--     repeats: on tiled surfaces every repeat past the first read the map's
--     edge texels (a flat, constant normal);
--   * the cotangent frame in their patch is not divided by the sign of the
--     screen-space determinant: drawn into a canvas the determinant is
--     negative, so both tangents point the wrong way (relief lit from the
--     opposite side) - see the FRAME debug view;
--   * most town surfaces are BAKED (vertex-lit, no GX light channel): the
--     next-gen path only re-lit them by 0.5 x N.L, so a tilted normal moved
--     the colour by a few percent;
--   * the height is brightness, and the disc's mortar is lighter than the
--     bricks: the mortar came out raised.
--
-- This module (no file of the texture agent's is edited):
--   * PATCH: a text patch of the variant AFTER the texture agent's
--     (Gfx.variant -> GfxSurface.patch): parallax occlusion mapping with
--     self-shadowing and contact AO from the height, a surface-gradient
--     normal through a correct frame, relief on baked surfaces against the
--     key light / sun, the AO maps combined by min (+ multi-bounce) with SSAO
--     instead of multiplied, debug views. Every anchor is optional: a missing
--     one turns its feature off and is reported in GfxSurface.status.
--   * BINDER: a Mesh:setTexture wrapper (chained with the texture agent's)
--     that binds, for room / stage / prop draws, either the enhanced store's
--     normal + height map or the run-time groove-aware map (GfxHeight), and
--     copies the albedo's wrap mode onto the maps.
--
-- Parallax occlusion mapping and the self-shadow are ray marches in the
-- HEIGHT MAP (texture space) - not ray tracing of the scene, and they cannot
-- change silhouettes.

local Surf = {}

Surf.status = {}
Surf.stats = { binds = 0, env = 0, store = 0, runtime = 0, te = 0, wrapFix = 0, frame = 0 }
Surf.lastStats = {}
-- cpmodel6: the relief's depth is counted in texels, so a face with few texels on it (a small patch of picture stretched wide, a sheet of paper
-- on a floor, a lamp shade whose corners all read one spot) was pushed whole units back and vanished behind whatever stands or lies behind it.
-- What is WRITTEN to the depth buffer goes no deeper than this many units (the picture's own shift is as before); 60000 = the old way.
-- MEASURED (1146 library pieces, 22 disc rooms): 1, 0.25 and even 0.1 still ate signs' stripes, windows, boards and papers laid 0.01 - 0.2 over a surface
Surf.SINK_MAX = 0.005
Surf.DEPTHW4 = true -- hitch1: write that depth at all (false: a shader that leaves the depth alone lets the GPU skip hidden pixels by itself)
Surf.DEPTH_TEXELS = 2.0 -- full height = this many ORIGINAL texels deep at SURFACE DEPTH 100 %

-- ---- the shader text ---------------------------------------------------------------------------
Surf.DECL = [[
// ---- graphics round 5 (GfxSurface): surface maps, parallax occlusion, self-shadow ----
uniform float ngSurfOn;
uniform Image ngSurfMap;
uniform vec2 ngSurfSize;
uniform float ngSurfEnc;
uniform float ngSurfDt;
uniform float ngSurfNrmK;
uniform float ngPomOn;
uniform float ngPomSteps;
uniform float ngPomShSteps;
uniform float ngSurfRel;
uniform float ngSurfCavK;
uniform float ngAoMode;
uniform float ngSurfTeAo;
uniform float ngSurfFix;
uniform float ngSurfDbg;
// graphics round 6: per-draw gates (x parallax, y baked relief, z normal, w contact AO),
// the relief light (x elevation cap as a slope, y gain exponent, z / w clamp; sun: xyz, w = use),
// the projection's z / w rows (parallax depth)
uniform vec4 ngSurfGate;
uniform vec4 ngRelMode;
uniform vec4 ngRelSun;
uniform vec4 ngProjZ;
uniform vec4 ngProjW;
uniform float ngSurfZK;
uniform float ngPomQuick; // droid604 (droid606: 2 = + steps that cannot change anything are left out)
uniform float ngCut606; // droid606: a cut-out part: a texel under this alpha is thrown away in the end (-1 = no such part)
//HOLES606-DECL
float ngHit606 = -1.0; // droid606: ngSurfPrep's results for ngSurfPrep2
float ngTpw606 = 1.0;
vec3 ngNf606 = vec3(0.0, 0.0, 1.0);
vec3 ngGu606 = vec3(0.0);
vec3 ngGv606 = vec3(0.0);
// droid606: does any pixel of the 2 x 2 block say 1? (the block's pixels take their slopes from each other)
bool ngAny606(float v) { v += abs(dFdx(v)); v += abs(dFdy(v)); return v > 0.5; }
float ngSurfDz = 0.0;
vec2 ngSurfUV = vec2(0.0);
vec3 ngSurfGU = vec3(1.0, 0.0, 0.0);
vec3 ngSurfGV = vec3(0.0, 1.0, 0.0);
vec3 ngSurfNg = vec3(0.0, 0.0, 1.0);
vec3 ngSurfV = vec3(0.0, 0.0, 1.0);
float ngSurfShadow = 1.0;
float ngSurfCav = 1.0;
float ngSurfOff = 0.0;
float ngSurfFade = 0.0;
float ngSurfDet = 1.0;
float ngAoMat = 1.0;

// the slope (height per map texel along +u, +v) at uv
vec2 ngSurfSlope(vec2 uv)
{
    vec4 s = Texel(ngSurfMap, uv);
    if (ngSurfEnc > 0.5) { return (s.xy * 2.0 - 1.0) * 0.25; }
    // a baked normal map: its own tilt, expressed per depth texel
    vec3 tn = s.xyz * 2.0 - 1.0;
    return -tn.xy / max(tn.z, 0.25) / max(ngSurfDt, 1e-3);
}

// Jimenez et al. 2016: multi-bounce from the visibility and the albedo
vec3 ngMB(float v, vec3 a)
{
    vec3 A = 2.0404 * a - 0.3324;
    vec3 B = -4.7951 * a + 0.6417;
    vec3 C = 2.7552 * a + 0.6903;
    return max(vec3(v), ((v * A + B) * v + C) * v);
}

// material AO: multiplied (round 4) or kept for the min with SSAO
vec3 ngSurfAoApply(vec3 col, float ao)
{
    if (ngAoMode < 0.5) { return col * ao; }
    ngAoMat = min(ngAoMat, ao);
    return col;
}

// the light the relief and the self-shadow use (round 6): the key light, or
// the room's sun; its elevation over the surface held at the RELIEF LIGHT cap
vec3 ngRelLight(vec3 Ng, vec3 V)
{
    vec3 K = ngRelSun.w > 0.5 ? ngRelSun.xyz : ngKeyDir;
    float kn = max(dot(K, Ng), 0.0);
    vec3 kt = K - Ng * dot(K, Ng);
    if (length(kt) < 0.15) { kt = -(V - Ng * dot(V, Ng)); }
    return normalize(normalize(kt + vec3(1e-5)) + Ng * min(kn, ngRelMode.x));
}

// the frame of the surface (gradients of u, v in view space), the parallax
// occlusion march, the self-shadow along the key light and the contact AO;
// returns the displaced uv. Called with derivatives taken in uniform flow.
vec2 ngSurfPrep(vec2 uv, vec3 P, vec3 dp1, vec3 dp2, vec2 du1, vec2 du2)
{
    vec3 V = normalize(-P);
    ngSurfV = V;
    vec3 Nf = cross(dp1, dp2);
    float nfl = length(Nf);
    if (nfl < 1e-12) { return uv; }
    Nf /= nfl;
    if (dot(Nf, V) < 0.0) { Nf = -Nf; }
    vec3 r1 = cross(dp2, Nf);
    vec3 r2 = cross(Nf, dp1);
    float det = dot(dp1, r1);
    if (abs(det) < 1e-24) { return uv; }
    ngSurfDet = sign(det);
    vec3 gu = (r1 * du1.x + r2 * du2.x) / det;
    vec3 gv = (r1 * du1.y + r2 * du2.y) / det;
    float tpw = 0.5 * (length(gu) * ngSurfSize.x + length(gv) * ngSurfSize.y);
    // cpmodel6: a face whose corners all read one spot of the picture has no directions u and v: what is left is rounding noise. No relief there
    if (tpw < 0.005) { ngSurfGU = vec3(0.0); ngSurfGV = vec3(0.0); return uv; }
    ngSurfGU = gu * ngSurfSize.x / tpw;
    ngSurfGV = gv * ngSurfSize.y / tpw;
    // level of detail: screen pixels per map texel, and the distance
    float ppt = 1.0 / max(max(length(du1 * ngSurfSize), length(du2 * ngSurfSize)), 1e-4);
    ngSurfFade = smoothstep(0.12, 0.45, ppt) * (1.0 - smoothstep(1200.0, 2200.0, -P.z));
    vec2 huv = uv;
    float hitT = 0.0;
    ngTpw606 = tpw; ngNf606 = Nf; ngGu606 = gu; ngGv606 = gv; ngHit606 = 0.0; // droid606
    // droid606: far away and at grazing angles the depth has faded to nothing: no march (it moved the picture by 0)
    bool flat606 = false;
    if (ngPomQuick > 1.5 && ngPomOn > 0.5 && ngSurfGate.x > 0.5) { flat606 = !ngAny606(ngSurfFade * smoothstep(0.05, 0.3, max(dot(Nf, V), 0.0)) > 0.0 ? 1.0 : 0.0); }
//HOLES606
    if (ngPomOn > 0.5 && ngSurfGate.x > 0.5 && !flat606) {
        float NdV = max(dot(Nf, V), 0.0);
        // uv at the full depth along the view ray; faded at grazing angles
        float Dw = ngSurfDt * ngSurfFade * smoothstep(0.05, 0.3, NdV) / tpw;
        vec2 dUV = -vec2(dot(gu, V), dot(gv, V)) / max(NdV, 0.2) * Dw;
        float lenT = length(dUV * ngSurfSize);
        float cf = min(1.0, 3.0 * ngSurfDt / max(lenT, 1e-4));
        dUV *= cf;
        float n = max(ngPomSteps, 1.0);
        float stp = 1.0 / n;
        float prevD = 1.0 - Texel(ngSurfMap, uv).a;
        float found = prevD <= 0.0 ? 1.0 : 0.0;
        for (int i = 1; i <= 32; i++) {
            if (float(i) > n) { break; }
            float t = float(i) * stp;
            float d = (1.0 - Texel(ngSurfMap, uv + dUV * t).a) - t;
            if (found < 0.5 && d <= 0.0) {
                hitT = (float(i) - 1.0 + prevD / max(prevD - d, 1e-5)) * stp;
                found = 1.0;
            }
            if (found < 0.5) { prevD = d; }
            // droid604: the steps after the hit changed nothing. Left only when the whole 2 x 2 block has its hit: the
            // neighbours' texture detail is worked out from each other
            if (ngPomQuick > 0.5) {
                float left = 1.0 - found;
                left += abs(dFdx(left));
                left += abs(dFdy(left));
                if (left < 0.5) { break; }
            }
        }
        if (found < 0.5) { hitT = 1.0; }
        huv = uv + dUV * hitT;
        ngSurfOff = length(dUV * hitT * ngSurfSize);
#ifdef NG_POMZ
        // round 6: the depth of the hit point (along the view ray) into the depth buffer
        {
            float dv = min(hitT * Dw * cf, ngSurfZK); // cpmodel6: ngSurfZK = the deepest push in units (Surf.SINK_MAX), 0 = none
            vec3 P2 = P - V * (dv / max(NdV, 0.2));
            float z0 = dot(ngProjZ, vec4(P, 1.0)) / dot(ngProjW, vec4(P, 1.0));
            float z1 = dot(ngProjZ, vec4(P2, 1.0)) / dot(ngProjW, vec4(P2, 1.0));
            ngSurfDz = 0.5 * (z1 - z0); // cpmodel6 (was x ngSurfZK)
        }
#endif
        ngHit606 = hitT; // droid606
    }
    return huv;
}
// droid606: the rest, once the texel under the displaced point is known to stay (was the end of ngSurfPrep)
void ngSurfPrep2(vec2 huv)
{
    if (ngHit606 < 0.0) { return; } // (no surface frame: ngSurfPrep gave up)
    float hitT = ngHit606;
    float tpw = ngTpw606;
    vec3 Nf = ngNf606;
    vec3 V = ngSurfV;
    vec3 gu = ngGu606;
    vec3 gv = ngGv606;
    if (ngPomOn > 0.5 && ngSurfGate.x > 0.5) {
        // self-shadow: from the hit point up towards the key light
        // (droid606: nothing stands above a pixel that did not sink; a face turned away from the light has none either)
        bool need606 = true;
        if (ngPomQuick > 1.5 && ngPomOn > 1.5) {
            vec3 L6 = ngRelMode.x < 0.99 ? ngRelLight(Nf, V) : (ngRelSun.w > 0.5 ? ngRelSun.xyz : ngKeyDir);
            need606 = ngAny606((hitT > 0.0 && dot(Nf, L6) > 0.0) ? 1.0 : 0.0);
        }
        if (ngPomOn > 1.5 && need606) {
            vec3 L = ngRelMode.x < 0.99 ? ngRelLight(Nf, V) : (ngRelSun.w > 0.5 ? ngRelSun.xyz : ngKeyDir);
            float NdL = dot(Nf, L);
            vec2 lUV = vec2(dot(gu, L), dot(gv, L)) / max(NdL, 0.2) * (ngSurfDt * ngSurfFade / tpw);
            float lenL = length(lUV * ngSurfSize);
            lUV *= min(1.0, 3.0 * ngSurfDt / max(lenL, 1e-4));
            float m = max(ngPomShSteps, 1.0);
            float occ = 0.0;
            for (int j = 1; j <= 16; j++) {
                if (float(j) > m) { break; }
                float s = hitT * float(j) / m;
                float above = (hitT - s) - (1.0 - Texel(ngSurfMap, huv + lUV * s).a);
                occ = max(occ, above);
            }
            float k = clamp(occ * 5.0, 0.0, 1.0) * smoothstep(0.0, 0.12, NdL);
            ngSurfShadow = 1.0 - 0.8 * k;
        }
    }
    // contact AO: the height below its own neighbourhood (a blurred mip)
    float hb = Texel(ngSurfMap, huv, 3.0).a;
    float hh = Texel(ngSurfMap, huv).a;
    ngSurfCav = clamp(1.0 - max(hb - hh, 0.0) * 2.2 * ngSurfCavK * ngSurfGate.w, 0.4, 1.0);
}

// baked (vertex-lit) surfaces: the game's colour re-lit by the normal map
// against the key light / sun, relative to the flat surface (mean kept)
float ngSurfReliefK(vec3 Nm)
{
    if (ngSurfOn < 0.5 || ngSurfRel <= 0.0 || ngSurfGate.y <= 0.0) { return 1.0; }
    // the key light's (or the room sun's) direction over this surface, its
    // elevation held at 45 degrees or lower (RELIEF LIGHT STRONG: 30; a sun
    // near the zenith shows no relief at all); straight overhead it comes
    // from the far side of the view
    vec3 Ng = ngSurfNg;
    vec3 L = ngRelLight(Ng, normalize(ngSurfV));
    float num = 0.45 + 0.55 * max(dot(Nm, L), 0.0) * ngSurfShadow;
    float den = 0.45 + 0.55 * max(dot(Ng, L), 0.0);
    float r = pow(max(num / den, 1e-3), ngRelMode.y);
    return mix(1.0, clamp(r, ngRelMode.z, ngRelMode.w), ngSurfRel * ngSurfGate.y);
}

// debug views (SURFACE DEBUG row; uniform branches)
vec3 ngSurfDebugCol(vec3 N, vec3 col)
{
    float m = ngSurfDbg;
    float te = 0.0;
    vec4 orm = vec4(1.0, -1.0, 0.0, 1.0);
#ifdef NG_TEXPBR
    te = texMapOn;
    if (texMapOn > 0.5) { orm = texORM; }
#endif
    if (m < 1.5) { return N * 0.5 + 0.5; }
    if (m < 2.5) { return ngSurfOn > 0.5 ? vec3(Texel(ngSurfMap, ngSurfUV).a) : vec3(0.35, 0.0, 0.35); }
    if (m < 3.5) { return vec3(ngAoMat * ngSurfCav); }
    if (m < 4.5) { return orm.g >= 0.0 ? vec3(orm.g) : vec3(0.0, 0.0, 0.5); }
    if (m < 5.5) { return vec3(te, ngSurfOn, ngRoomLit * 0.6); }
    if (m < 6.5) { return vec3(clamp(ngSurfOff / 8.0, 0.0, 1.0), ngSurfFade, 0.0); }
    if (m < 7.5) { return vec3(ngSurfShadow); }
    if (m < 8.5) { return vec3(ngSurfReliefK(N) * 0.5); }
    if (m < 9.5) {
        vec2 s = ngSurfOn > 0.5 ? ngSurfSlope(ngSurfUV) * ngSurfDt : vec2(0.0);
        return vec3(0.5 + 0.5 * clamp(s, -1.0, 1.0), 0.5);
    }
    return ngSurfDet > 0.0 ? vec3(0.0, 0.8, 0.0) : vec3(0.8, 0.0, 0.0);
}
]]

-- droid606: the hole map (GfxHoles606), asked before the march: how far can the march carry this pixel (L6, texels), how many texels a
-- pixel can the picture then be read at (S6), so how far from here (D6) - and nothing there: gone with its block. The map sits in the
-- first extra layer's place (gxlTex0): a part with layers never asks, and a phone has no picture slot to spare.
Surf.HOLES_DECL = "uniform vec2 ngHole606; // droid606: 1 = the part's picture has a hole map (GfxHoles606), its width\n"
Surf.HOLES = [[
    if (ngHole606.x > 0.5) {
        float L6 = 0.0;
        if (ngPomOn > 0.5 && ngSurfGate.x > 0.5 && !flat606) {
            float N6 = max(dot(Nf, V), 0.0);
            vec2 o6 = vec2(dot(gu, V), dot(gv, V)) / max(N6, 0.2) * (ngSurfDt * ngSurfFade * smoothstep(0.05, 0.3, N6) / tpw);
            L6 = min(length(o6 * ngSurfSize), 3.0 * ngSurfDt) * ngHole606.y / min(ngSurfSize.x, ngSurfSize.y);
        }
        float S6 = max(length(du1), length(du2)) * ngHole606.y + 1.25 * L6 + 0.1;
        float D6 = 1.05 * L6 + 0.71 * S6 + 0.1;
        vec4 h6 = Texel(gxlTex0, uv);
        float some6 = 1.0;
        if (S6 <= 2.0 && D6 <= 3.0) { some6 = h6.r; }
        else if (S6 <= 4.0 && D6 <= 6.0) { some6 = h6.g; }
        else if (S6 <= 8.0 && D6 <= 10.0) { some6 = h6.b; }
        else if (S6 <= 16.0 && D6 <= 17.0) { some6 = h6.a; }
        if (!ngAny606(some6)) { discard; }
    }
]]

-- in baseEffect, before the albedo is read: the parallax displaces buv
Surf.PARALLAX = [[
    {
        vec4 sp4 = ngInvProj * vClip;
        vec3 sP = sp4.xyz / sp4.w;
        vec3 sdp1 = dFdx(sP);
        vec3 sdp2 = dFdy(sP);
        vec2 sdu1 = dFdx(buv);
        vec2 sdu2 = dFdy(buv);
        ngSurfDet = sign(dot(sdp1, cross(sdp2, normalize(-sP))));
        if (ngSurfOn > 0.5 && ngOn > 0.5 && sphereBase < 0.5) {
            buv = ngSurfPrep(buv, sP, sdp1, sdp2, sdu1, sdu2);
            // droid606: a hole in a cut-out card (the roads' grass: 19 of 20 runs) goes before the shadows and lights, with its block
            if (ngCut606 > 0.0) { if (!ngAny606(step(ngCut606, Texel(tex, buv).a))) { discard; } }
            ngSurfPrep2(buv);
        }
    }
    ngSurfUV = buv;
]]

-- in ngShade, before the shadow lookup: the surface-gradient normal
Surf.NORMAL = [[
    ngSurfNg = N;
    if (ngSurfOn > 0.5 && ngOn > 0.5 && nearK > 0.0) {
        vec2 sg = ngSurfSlope(ngSurfUV);
        vec3 stu = ngSurfGU - N * dot(ngSurfGU, N);
        vec3 stv = ngSurfGV - N * dot(ngSurfGV, N);
        vec3 sNm = normalize(N - ngSurfDt * ngSurfNrmK * ngSurfGate.z * (sg.x * stu + sg.y * stv));
        N = normalize(mix(N, sNm, nearK));
]]
Surf.NORMAL_ORM = [[
        if (texMapOn > 0.5) { texORM = Texel(texOrm, ngSurfUV); }
]]
Surf.NORMAL_END = [[
    }
]]

Surf.FINAL = [[
    col = ngSurfAoApply(col, ngSurfCav);
    if (ngAoMode > 1.5) { col *= ngMB(ngAoMat, clamp(c.rgb, 0.0, 1.0)); }
    ngAux = vec4(ngAoMat, ngAoMat, ngAoMat, c.a);
    if (ngSurfDbg > 0.5) { col = ngSurfDebugCol(N, col); refl = 0.0; }
]]

local function esc(s) return (s:gsub("%%", "%%%%")) end
local function lit(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- the variant source (after the texture agent's patch) -> patched source, status table
function Surf.patch(src)
  local status = {}
  Surf.status = status
  if type(src) ~= "string" then status.core = "no source"; return src, status end
  if src:find("ngSurfOn", 1, true) then status.core = "already"; return src, status end
  local p = src
  local n
  local function sub(name, pat, rep)
    local q, k = p:gsub(pat, rep, 1)
    if k == 1 then p = q; status[name] = "ok"; return true end
    status[name] = "missing"
    return false
  end
  -- core anchors: declarations, the parallax, the normal, the final lines
  local pDecl = lit("vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)")
  local pTexel = "(\n%s*vec4 texel = useTexture > 0%.5 %? Texel%(tex, buv%) : vec4%(1%.0%);)"
  local pSh = "(\n%s*float sh = ngShadowOn > 0%.5 %? ngShadow%(N%) : 1%.0;)"
  local pG = "(\n%s*ngG = vec4%(N%.xy %* 0%.5 %+ 0%.5, refl, c%.a%);)"
  for _, a in ipairs({ pDecl, pTexel, pSh, pG }) do
    if not p:find(a) then status.core = "missing anchor " .. a; return src, status end
  end
  if not src:find("vec4 ngAux", 1, true) then status.core = "no ngAux (GfxShaders older than round 5)"; return src, status end
  local hasTe = p:find("uniform float texMapOn", 1, true) ~= nil
  local decl = Surf.DECL -- droid606
  do local holes = p:find("uniform Image gxlTex0;", 1, true) ~= nil
    decl = decl:gsub("//HOLES606%-DECL\n", function() return holes and Surf.HOLES_DECL or "" end, 1):gsub("//HOLES606\n", function() return holes and Surf.HOLES or "" end, 1) end
  sub("decl", pDecl, esc(decl) .. "%0")
  local par = Surf.PARALLAX
  if hasTe and p:find("texUV = buv;", 1, true) then par = par .. "    texUV = buv;\n" end
  sub("parallax", pTexel, "\n" .. esc(par) .. "%1")
  -- the texture agent's normal block steps aside where a surface map is bound;
  -- their cotangent frame gets the determinant's sign (ngSurfFix, not in ROUND 4)
  if hasTe then
    sub("teBlock", lit("if (texMapOn > 0.5 && ngOn > 0.5 && nearK > 0.0) {"),
      "if (texMapOn > 0.5 && ngOn > 0.5 && nearK > 0.0 && ngSurfOn < 0.5) {")
    sub("teFrame", lit("tim = inversesqrt(tim);"), "tim = inversesqrt(tim) * mix(1.0, sign(dot(tdp1, tp2)), ngSurfFix);")
    sub("teAo", lit("col *= mix(1.0, texORM.r, texAoStrength);"), "col = ngSurfAoApply(col, mix(1.0, texORM.r, texAoStrength * ngSurfTeAo));")
  end
  if not sub("bump", lit("if (ngBump > 0.0 && texMapOn < 0.5) {"), "if (ngBump > 0.0 && texMapOn < 0.5 && ngSurfOn < 0.5) {") then
    sub("bump", lit("if (ngBump > 0.0) {"), "if (ngBump > 0.0 && ngSurfOn < 0.5) {")
  end
  local nrm = Surf.NORMAL .. ((hasTe and p:find("uniform Image texOrm", 1, true)) and Surf.NORMAL_ORM or "") .. Surf.NORMAL_END
  sub("normal", pSh, "\n" .. esc(nrm) .. "%1")
  -- the self-shadow on the key light (room-lit and baked surfaces, highlights)
  sub("roomKey", lit("ngRoomLight(P, N, mix(1.0, 0.45 + 0.55 * sh, ngShadowOn)"), "ngRoomLight(P, N, mix(1.0, 0.45 + 0.55 * sh, ngShadowOn) * ngSurfShadow")
  sub("keySpec", lit("ngLobe(N, ngKeyDir, V, spow) * ngSpec * sh"), "ngLobe(N, ngKeyDir, V, spow) * ngSpec * sh * ngSurfShadow")
  sub("relief", "(col %*= mix%(1%.0, lt, max%(ngLight, ngShadowOn%)%) %* mix%(vec3%(1%.0%), ngKeyCol, 0%.35 %* ndl %* sh %* ngLight%);)",
    "%1\n        col *= ngSurfReliefK(N);")
  sub("final", pG, "\n" .. esc(Surf.FINAL) .. "%1")
  status.core = "ok"
  return p, status
end

-- ---- settings -> uniforms -------------------------------------------------------------------------
Surf.DEBUG = { off = 0, normal = 1, height = 2, ao = 3, rough = 4, maps = 5, parallax = 6, shadow = 7, relief = 8, slope = 9, frame = 10,
  class = 11, vote = 12, depth = 13, atlas = 14, probe = 15, water = 16,
  albedo = 17, wnormal = 18, ndotl = 19, spec = 20, flags = 21, kbase = 22, kfinal = 23 } -- pbr1: GfxPbr1's views

-- round 6: RELIEF LIGHT -> ngRelMode (elevation cap as a slope, gain exponent, clamp low / high)
Surf.REL_MODE = {
  key = { 1.0, 1.0, 0.45, 1.6 },      -- round 5: elevation <= 45 degrees
  strong = { 0.58, 1.7, 0.3, 2.0 },   -- elevation <= 30 degrees, the ratio raised to 1.7
  sun = { 0.58, 1.7, 0.3, 2.0 },      -- the same, lit by the room's own sun when it has one
}

-- the per-frame state (Gfx._bind): what this frame binds and how
function Surf.frameState(st, eff, caps)
  local mode = eff.ngSurfMaps or "runtime"
  local on = st.ng and mode ~= "off" and mode ~= "r4"
  local s = { mode = mode, on = on and true or false }
  s.pom = (eff.ngParallax == "shadow" and 2) or (eff.ngParallax == "parallax" and 1) or 0
  s.depth = eff.ngSurfDepth or 1.0
  s.steps = eff.ngPomSteps or 12
  s.relief = eff.ngRelief ~= false
  s.aoMin = eff.ngAoMix ~= "stack" and on
  s.dbg = Surf.DEBUG[eff.ngSurfDebug or "off"] or 0
  -- round 6
  s.relMode = Surf.REL_MODE[eff.ngReliefLight or "sun"] or Surf.REL_MODE.key
  s.sun = (eff.ngReliefLight or "sun") == "sun"
  s.pomz = (s.on and s.pom > 0 and eff.ngPomDepth ~= false and (Surf.DEPTHW4 or Surf.SINK_MAX > 0.05)) and true or false -- hitch1: DEPTHW4
  s.mat = st.ng and eff.ngMaterials ~= false
  s.water = st.ng and (eff.ngWater or "ssr") or "off"
  s.char = st.ng and (eff.ngCharDetail or "sheen") or "off"
  return s
end

local GATE_ALL = { 1, 1, 1, 1 }
local HOLE0 = { 0, 1 } -- droid606

function Surf.sendFrame(sh, st)
  if Surf.sendCache then Surf.sendCache[sh] = nil end -- ngdefault2: raw sends below: the per-part send cache starts over
  local s = st.surf or {}
  local GX = package.loaded["src.colosseum.render.gfx.Gfx"] -- ngdefault2: hasUniform once per shader + name (Gfx._hasU)
  local hu = GX and GX._hasU and GX._hasU[sh]
  if GX and GX._hasU and not hu then hu = {}; GX._hasU[sh] = hu end
  local function send(name, ...)
    local h = hu and hu[name]
    if h == nil then h = sh:hasUniform(name) and true or false; if hu then hu[name] = h end end
    if h then sh:send(name, ...) end
  end
  send("ngPomOn", s.on and s.pom or 0)
  send("ngPomQuick", require("src.colosseum.render.gfx.GfxScene64").QUICK and (Surf.QUICK606 and 2 or 1) or 0) -- droid604; droid606: 2
  send("ngCut606", -1) -- droid606 (per part: Surf.bind)
  send("ngHole606", HOLE0) -- droid606
  send("ngPomSteps", s.steps or 12)
  send("ngPomShSteps", (s.steps or 12) >= 16 and 8 or 6)
  send("ngSurfNrmK", 1.0)
  send("ngSurfRel", (s.on and s.relief) and 1 or 0)
  send("ngSurfCavK", s.on and 1.0 or 0)
  -- 0 multiply (round 4), 1 min into the aux target (SSAO composite), 2 min + multi-bounce here
  send("ngAoMode", not s.aoMin and 0 or (st.aux and 1 or 2))
  send("ngSurfTeAo", s.on and 0.5 or 1.0)
  send("ngSurfFix", s.on and 1 or 0)
  send("ngSurfDbg", st.ng and (s.dbg or 0) or 0)
  send("ngSurfOn", 0)
  -- round 6
  send("ngSurfGate", GATE_ALL)
  -- round 7: RELIEF BOOST raises the relief light's gain (GfxLook7)
  local okL7, L7 = pcall(require, "src.colosseum.render.gfx.GfxLook7")
  send("ngRelMode", (okL7 and L7.relMode(s.relMode or Surf.REL_MODE.key, st)) or s.relMode or Surf.REL_MODE.key)
  send("ngRelSun", (s.sun and st.sunView) and { st.sunView[1], st.sunView[2], st.sunView[3], 1 } or { 0, 1, 0, 0 })
  local pr = st.proj
  send("ngProjZ", pr and { pr[9], pr[10], pr[11], pr[12] } or { 0, 0, -1, 0 })
  send("ngProjW", pr and { pr[13], pr[14], pr[15], pr[16] } or { 0, 0, -1, 0 })
  local okP, P6 = pcall(require, "src.colosseum.render.gfx.GfxPbr6")
  if okP then P6.sendFrame(sh, st) end
  if okL7 then L7.sendFrame(sh, st) end
  local okP1, P1 = pcall(require, "src.colosseum.render.gfx.GfxPbr1") -- pbr1
  if okP1 then P1.sendFrame(sh, st) end
end

-- ---- the binder (Mesh:setTexture) ------------------------------------------------------------------
local hasU = setmetatable({}, { __mode = "k" })
local lastOn = setmetatable({}, { __mode = "k" })
local function teMod() return package.loaded["src.colosseum.tex.TexEnhance"] end

local lastBd = setmetatable({}, { __mode = "k" })
Surf.BACKDROP_H = 900
function Surf.isBackdrop(model)
  if type(model) ~= "table" then return false end
  local b = model._gfxBackdrop
  if b == nil then
    local info = model.info
    local mn, mx = info and info.bmin, info and info.bmax
    b = (mn and mx and (mx[2] - mn[2]) > Surf.BACKDROP_H) and true or false
    model._gfxBackdrop = b
  end
  return b
end

-- ngdefault2: the per-part uniforms through a per-shader cache of the values last sent: a send that changes
-- nothing is skipped (MEASURED phone proxy, JIT off: next-gen added ~3,000 Shader:send a frame, most of them
-- here with the same values part after part). Only this file sends these names; Surf.sendFrame's raw sends
-- (once per shader per frame) clear the shader's entry, so a frame always starts from what the GPU holds.
local sendc = setmetatable({}, { __mode = "k" })
Surf.sendCache = sendc
local function cacheOf(sh) local c = sendc[sh]; if not c then c = {}; sendc[sh] = c end; return c end
local function s1(sh, c, name, v) -- a number or an object (image)
  if c[name] ~= v then c[name] = v; pcall(sh.send, sh, name, v) end
end
local function sv(sh, c, name, n, a, b, x, y) -- a vec2 / vec3 / vec4 of numbers
  local o = c[name]
  if o and o[1] == a and o[2] == b and (n < 3 or o[3] == x) and (n < 4 or o[4] == y) then return end
  if not o then o = {}; c[name] = o end
  o[1], o[2] = a, b
  if n >= 3 then o[3] = x end
  if n >= 4 then o[4] = y end
  pcall(sh.send, sh, name, o)
end
Surf._s1, Surf._sv, Surf._cacheOf = s1, sv, cacheOf -- (tests)
local Bind607 = require("src.colosseum.render.gfx.GfxBind607") -- droid607: a part's answers, kept
Bind607.Surf = Surf
local mods = {} -- ngdefault2: modules looked up once (require per part cost time with JIT off)
local function mod(name) local m = mods[name]; if not m then m = require(name); mods[name] = m end; return m end

-- gfxperf2: COLOSSEUM+ rooms (st.roomName "plus:...") reuse disc textures under their own light set (the canal draws
-- Phenac's atlases): since Gfx.envWithLights they get the full run-time relief, and with the room's low sun the
-- light-grout tiles read as raised tubes and the cobbles as cracked. Their surface depth (parallax, self-shadow and the
-- bump normal all scale with ngSurfDt) x PLUS_DEPTH, light-grout maps (vote.light) x PLUS_LIGHT_GROUT on top. Disc rooms
-- (Phenac itself) unchanged. Never 0: the relief stays on.
Surf.PULL_KEEPS_DEPTH = true -- droid602 (Surf.bind)
Surf.PLUS_DEPTH = 0.6
Surf.PLUS_LIGHT_GROUT = 0.6
function Surf.plusDepthK(st, vote)
  local rn = st and st.roomName
  if type(rn) ~= "string" or rn:find("plus:", 1, true) ~= 1 then return 1 end
  local k = Surf.PLUS_DEPTH
  if vote and vote.light then k = k * Surf.PLUS_LIGHT_GROUT end
  return math.max(0.05, k)
end

-- droid606: the alpha a texel of this part needs to be drawn at all (CmdlMesh's alphaCut, a hair less), -1 = not asked: a picture without
-- holes, a part whose alpha is not its texel's (mask, extra layers, ALPHAMAP NONE). The material can only lower the alpha.
Surf.QUICK606 = true
Surf.CUT606 = true
Surf.HOLES606 = true
function Surf.cutOf(p, img)
  if not (Surf.CUT606 and p and img) or p.mask or p.layers or p.noTexAlpha or (type(p.src) == "table" and (p.src.noTexAlpha or p.src.mask or p.src.layers)) then return -1 end
  if mod("src.colosseum.render.gfx.GfxDroid60").solid[img] then return -1 end
  if p.translucent then return (p.alphaCut and math.min(p.alphaCut, 0.02) or 0.02) - 0.002 end
  return 0.298
end
function Surf.bind(sh, img)
  local has = hasU[sh]
  if has == nil then
    local ok, v = pcall(sh.hasUniform, sh, "ngSurfOn")
    has = ok and v or false
    hasU[sh] = has
  end
  if not has then return end
  local okG, Gfx = pcall(mod, "src.colosseum.render.gfx.Gfx") -- ngdefault2: mod (was require)
  local st = okG and Gfx.frame
  local s = st and st.surf
  local on = 0
  local stats = Surf.stats
  stats.binds = stats.binds + 1
  local TE = teMod()
  local m = img and TE and TE.maps and TE.maps[img]
  if m then stats.te = stats.te + 1 end
  -- round 6: the part being drawn and its material kind
  local MC = mod("src.colosseum.render.gfx.GfxMatClass") -- ngdefault2
  local Pbr2 = mod("src.colosseum.render.gfx.GfxPbr2") -- ngdefault2
  local part = st and st.drawModel and MC.partFor(st, img) or nil
  local B7 = Bind607.ON and part and s and st.ng and img and Bind607 or nil -- droid607: the answers kept with the part (GfxBind607)
  local rec7, wrap7 = nil, false -- droid607
  if B7 and B7.hit(sh, st, part, img, m, cacheOf(sh), lastBd) then return end -- droid607
  -- round 8: sky / backdrop models are drawn in the game's colour (GfxShaders ngShade's first line)
  local bd = (st and st.ng and Pbr2.backdrop(st, st.drawModel, Surf.isBackdrop)) and 1 or 0 -- pbr2: an XD room / stage is not a backdrop as a whole (its sky parts are: Sky23)
  if bd == 0 and st and st.ng then local S23 = package.loaded["src.colosseum.models.Sky23"]; if S23 and S23.cur and S23.cur.sky23 then bd = 1 end end -- xd23 sky: a sky / panorama PART of a room (models/Sky23.isSky) is a backdrop too: the game's colour, no light / fog / maps / SSR
  if lastBd[sh] ~= bd then lastBd[sh] = bd; pcall(sh.send, sh, "ngBackdrop", bd) end
  local kind = "stone"
  if s and st.ng and st.drawModel then kind = MC.kindOf(st, part, img) end
  local P, Q, R = MC.uniforms(kind, st and st.eff)
  local g1, g2, g3, g4 = Q[3], Q[4], Q[2], 1 -- ngdefault2: the gate as four locals (was a new table per part)
  local sc = cacheOf(sh) -- ngdefault2
  sc._r607, sc._p607, sc._v607 = nil, nil, nil -- droid607 (what follows may change what the shader holds)
  local charDraw = kind == "person" or kind == "pokemon"
  local vote
  if s and st.ng and img then
    -- the texture agent's maps follow the albedo's wrap (they were left on clamp)
    if s.on and m and m.nrm then
      local ws, wt = img:getWrap()
      pcall(m.nrm.setWrap, m.nrm, ws, wt)
      if m.orm then pcall(m.orm.setWrap, m.orm, ws, wt) end
      wrap7 = true -- droid607
      stats.wrapFix = stats.wrapFix + 1
    end
    local wantMap = s.on and ((st.drawEnv and Q[2] > 0) or (charDraw and s.char ~= "off" and Q[2] > 0))
    -- round 8: a SKY / backdrop model (taller than 900 units: Phenac's sky dome is 1,670) gets no surface
    -- map: the run-time relief of its cloud segments lit each panel differently (bright vertical seams)
    if wantMap and (bd == 1 or Pbr2.backdrop(st, st.drawModel, Surf.isBackdrop)) then wantMap = false; g1, g2, g3, g4 = 0, 0, 0, 1; stats.backdrop = (stats.backdrop or 0) + 1 end -- xd23 sky: + bd (a sky part, models/Sky23); pbr2: GfxPbr2.backdrop (XD room / stage); ngdefault2: Pbr2 (was require)
    if not s.mat and charDraw then wantMap = false end
    if wantMap then
      stats.env = stats.env + 1
      local map, enc, mw, mh, origW
      origW = m and m.entry and m.entry.w or img:getWidth()
      if s.mode == "store" and not charDraw then
        local mm = m and TE.active ~= false and TE.mapsFor(img)
        if mm and mm.nrm then map, enc = mm.nrm, 0; mw, mh = mm.nrm:getDimensions(); stats.store = stats.store + 1 end
      else
        local H = mod("src.colosseum.render.gfx.GfxHeight") -- ngdefault2: mod (was require)
        -- round 7: battle stage floors get the STAGE map (wider, softer grooves; more fine detail)
        local hk = charDraw and "detail" or ((st.look and st.look.stage and st.kind == "battle") and "stage" or "groove")
        local rec, never7
        if part and part.rec1 ~= nil then rec = part.rec1 or nil; never7 = not rec -- roadspeed1: a road place's shared page brings its own (plus/road/PlaceAtlas1)
        else rec, never7 = H.get(img, origW, hk, st.owner) end -- droid607: never7
        if not rec and not never7 then rec7 = "wait" end -- droid607: its map is on its way
        if rec then
          map, enc, mw, mh = rec.map, 1, rec.w, rec.h
          local ws, wt = img:getWrap()
          pcall(map.setWrap, map, ws, wt)
          stats.runtime = stats.runtime + 1
          if rec.vote then vote = rec.vote end -- ngdefault2: the record itself (was a new table per part; read at the send)
          -- not a tiled surface (signs, painted props): a flatter face
          if rec.vote and rec.vote.tiled == false and not charDraw then g3 = g3 * 0.5; g1 = 0 end -- ngdefault2: g1 / g3 (were gate[1] / gate[3])
        end
      end
      if map then
        on = 1
        -- ngdefault2: through the send cache (s1 / sv)
        s1(sh, sc, "ngSurfMap", map)
        sv(sh, sc, "ngSurfSize", 2, mw, mh)
        s1(sh, sc, "ngSurfEnc", enc)
        local L7 = mod("src.colosseum.render.gfx.GfxLook7")
        s1(sh, sc, "ngSurfDt", Surf.DEPTH_TEXELS * (s.depth or 1) * L7.depthK(st, kind) * mod("src.colosseum.render.gfx.GfxPbr1").depthMul(st, kind) * mw / math.max(origW or mw, 1)
          * Surf.plusDepthK(st, vote)) -- pbr1: depth per kind; gfxperf2: x the COLOSSEUM+ room factor
      end
    elseif kind == "water" then
      -- water: no height map; the ripples need the texture's size (texel space)
      local iw, ih = img:getDimensions() -- ngdefault2
      sv(sh, sc, "ngSurfSize", 2, iw, ih)
    end
    -- water writes depth (screen-space reflections start on its surface)
    -- round 7: the opaque depth under the water, copied before the first water draw (GfxLook7)
    if kind == "water" and s.mat and st.look and st.look.copy and not st.look.copied then
      require("src.colosseum.render.gfx.GfxLook7").copyDepth(st)
    end
    if kind == "water" and s.water == "ssr" and s.mat then love.graphics.setDepthMode("lequal", true); mod("src.colosseum.render.CmdlMesh")._zSet6 = true end -- droid60: + _zSet6 (the part loop's kept depth state is out of date)
  end
  if on == 1 and st and st.drawEnv then -- gfxperf2: COLOSSEUM+ rooms: the relief light gain and the bump normal share follow the same factor
    local pk = Surf.plusDepthK(st, vote)
    if pk < 1 then g2, g3 = g2 * pk, g3 * pk end
  end
  if img and math.min(img:getDimensions()) < 32 then g1 = 0 end -- strips / trims: no parallax (ngdefault2: g1)
  if not s or not s.mat then g1, g2, g3, g4 = GATE_ALL[1], GATE_ALL[2], GATE_ALL[3], GATE_ALL[4] end -- ngdefault2
  if lastOn[sh] ~= on or on == 1 or s then
    s1(sh, sc, "ngSurfOn", on) -- ngdefault2: the send cache (s1 / sv) - same values, sends only on a change
    sv(sh, sc, "ngSurfGate", 4, g1, g2, g3, g4)
    -- see-through parts (overlays, decals) keep their surface depth: pushed in
    -- by their own relief they would fail the depth test against the floor below
    -- (and so do strips: textures under 32 texels across are trims / lines laid over a floor)
    local zk = (part and part.translucent) and 0 or 1
    if img and math.min(img:getDimensions()) < 32 then zk = 0 end
    -- droid602: and what lies ON another surface with a depth pull (plus/zfight/ZBias: a runner, a mat, a band): its relief
    -- (hundreds of times the pull) sank it into the league lobby's polished floor, which showed through in patches
    if Surf.PULL_KEEPS_DEPTH and part and (part.zBias or 0) > 0 then zk = 0 end
    s1(sh, sc, "ngSurfZK", zk * Surf.SINK_MAX) -- cpmodel6 (was zk: 1 = as deep as the picture's texels are wide)
    if on == 1 then -- droid606 (read only where a surface map is on)
      local cut6 = Surf.cutOf(part, img)
      s1(sh, sc, "ngCut606", cut6)
      local hole = cut6 > 0.29 and Surf.HOLES606 and part.sphere == 0 and mod("src.colosseum.render.gfx.GfxHoles606").of[img] or nil -- (0.298: the cut the map was made for)
      if hole then pcall(sh.send, sh, "gxlTex0", hole.img) end
      sv(sh, sc, "ngHole606", 2, hole and 1 or 0, hole and hole.w or 1)
    end
    if part and s and st.ng then -- droid604: what GfxScene64's depth-only pass must know of the part (water changes its own alpha: never there)
      if kind == "water" then part.dt604 = false
      elseif on == 1 and g1 > 0 and zk == 1 and (s.pom or 0) > 0 then local z4 = sc.ngSurfSize; part.dt604, part.dw604, part.dh604 = sc.ngSurfDt, z4[1], z4[2]
      else part.dt604 = 0 end
    end
    -- (GfxPbr6.sendDraw's four sends, cached: ngMatP / ngMatQ vec4, ngMatR float, ngVote vec3)
    sv(sh, sc, "ngMatP", 4, P[1], P[2], P[3], P[4])
    sv(sh, sc, "ngMatQ", 4, Q[1], Q[2], Q[3], Q[4])
    s1(sh, sc, "ngMatR", R)
    if vote then sv(sh, sc, "ngVote", 3, vote.light and 1 or 0, vote.tiled and 1 or 0, vote.dark and 1 or 0) else sv(sh, sc, "ngVote", 3, 0, 0, 0) end
    mod("src.colosseum.render.gfx.GfxPbr1").sendDraw(sh, st) -- pbr1: character draws (NPC brightness)
    mod("src.colosseum.render.gfx.GfxPbr3").sendDraw(sh, st, part) -- pbr3: the lights that can reach this part
    if B7 then B7.keep(st, part, img, m, sc, bd, kind, on, on == 1 and sc.ngSurfMap or nil, rec7, wrap7, g1, g2, g3, g4, zk * Surf.SINK_MAX, P, Q, R, vote) end -- droid607
  end
  lastOn[sh] = on
  if s then Surf.stats.kinds = Surf.stats.kinds or {}; Surf.stats.kinds[kind] = (Surf.stats.kinds[kind] or 0) + 1 end
end

-- ---- frame start: queued run-time maps are built here (Gfx._bind) ----------------------------------
function Surf.frameStart(st)
  local s = st.surf
  Surf.lastStats = {}
  for k, v in pairs(Surf.stats) do Surf.lastStats[k] = v; Surf.stats[k] = (type(v) == "number") and 0 or nil end
  if s and st.ng then
    local t0 = love.timer.getTime()
    local MC = require("src.colosseum.render.gfx.GfxMatClass")
    if s.mat then MC.update(2) end
    if s.on and (s.mode == "runtime" or s.char ~= "off") then
      local H = require("src.colosseum.render.gfx.GfxHeight")
      local eff = st.eff or {}
      H.opts.vote = eff.ngMapVote ~= false
      H.opts.denoise = eff.ngMapDenoise ~= false
      H.opts.cache = (eff.ngMapCache or "on") ~= "off"
      H.opts.localVote = eff.ngLocalVote ~= false -- round 7
      H.opts.paint = eff.ngPaintGuard ~= false -- round 8
      H.opts.pbr = require("src.colosseum.render.gfx.GfxPbr1").on(st) -- pbr1: bevelled height
      local okC, caps = pcall(function() return mod("src.colosseum.render.gfx.Gfx").caps() end) -- gfxperf2: phones: smaller maps + build budget (never off)
      local cap, budget = H.phoneLimits(okC and caps and caps.phone)
      H.update(budget, cap) -- gfxperf2 (was H.BUDGET_MS, H.CAP)
    end
    Surf.buildMs = (love.timer.getTime() - t0) * 1000
  end
end

-- ---- install (Gfx.install) -------------------------------------------------------------------------
function Surf.install()
  if Surf.installed then return true end
  Surf.installed = true
  local okM, mesh = pcall(love.graphics.newMesh, 3)
  if okM and mesh then
    local mt = getmetatable(mesh)
    local idx = mt and (type(mt.__index) == "table" and mt.__index or mt)
    if idx and type(idx.setTexture) == "function" then
      local oSet = idx.setTexture
      idx.setTexture = function(me, img, ...)
        local r = oSet(me, img, ...)
        local sh = love.graphics.getShader()
        if sh then
          local ok, e = pcall(Surf.bind, sh, img)
          if not ok then Surf.lastError = tostring(e) end
        end
        return r
      end
      Surf.meshHook = true
    end
    mesh:release()
  end
  -- the run-time maps go with their texture cache
  local okT, TC = pcall(require, "src.colosseum.render.TexCache")
  if okT and TC and TC.release then
    local oRel = TC.release
    TC.release = function(self, ...)
      local H = package.loaded["src.colosseum.render.gfx.GfxHeight"]
      if H then for _, img in pairs(self.images or {}) do if img then H.release(img) end end end
      return oRel(self, ...)
    end
  end
  return true
end

return Surf
