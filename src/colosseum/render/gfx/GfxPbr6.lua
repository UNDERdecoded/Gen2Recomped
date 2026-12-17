-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MATERIAL KINDS AND WATER IN THE NEXT-GEN VARIANT (graphics round 6).
--
-- A text patch of the variant, applied after GfxSurface's (Gfx.variant). It
-- reads the per-draw kind GfxMatClass sends (ngMatP / ngMatQ / ngMatR):
--   * roughness / metalness / highlight strength by kind (the per-texel
--     guess of rounds 4-5 still varies the gloss a little within a kind);
--   * sheen on people (cloth: a grazing sheen in the cloth's colour; skin: a
--     soft wrap of the key light) and a faint one on POKeMON, which stay matte;
--   * reflectivity by kind (metal, glass, water reflect; ground never);
--   * WATER: animated ripple normals (a sum of directional waves in texture
--     space, faded where a wave is smaller than a few pixels), the water's
--     normal / reflectivity written over what is below it (normal target
--     alpha 1); GfxSurface's binder also lets water write depth, so the SSR
--     ray march starts on the water surface (screen space, not ray tracing);
--   * debug views MATERIAL KIND, MAP VOTE and PARALLAX DEPTH.
-- Every anchor is optional: a missing one turns its feature off and is
-- reported in GfxPbr6.status. Nothing here reads the disc.

local P6 = {}
P6.status = {}

P6.DECL = [[
// ---- graphics round 6 (GfxPbr6): material kinds, water ----
uniform float ngMatOn;
uniform vec4 ngMatP;
uniform vec4 ngMatQ;
uniform float ngMatR;
uniform float ngWaterOn;
uniform float ngTime;
uniform vec3 ngVote;
vec3 ngD1 = vec3(1.0, 0.0, 0.0);
vec3 ngD2 = vec3(0.0, 1.0, 0.0);
vec2 ngU1 = vec2(1.0, 0.0);
vec2 ngU2 = vec2(0.0, 1.0);
float ngKindIs(float k) { return abs(ngMatQ.x - k) < 0.5 ? 1.0 : 0.0; }
float ngIsWater() { return ngMatOn > 0.5 && ngWaterOn > 0.5 ? ngKindIs(2.0) : 0.0; }

// ripples: directional waves in texel space (height and slope in texels)
vec2 ngWaveSlope(vec2 p, float t, float ppt)
{
    vec2 s = vec2(0.0);
    // wavelength (texels), direction, speed (texels / s), steepness (height x k)
    vec4 W[5];
    W[0] = vec4(41.0, 0.80, 0.60, 9.0);
    W[1] = vec4(27.0, -0.45, 0.89, 7.0);
    W[2] = vec4(17.0, 0.97, -0.24, 5.5);
    W[3] = vec4(11.0, -0.70, -0.71, 4.0);
    W[4] = vec4(7.0, 0.20, 0.98, 3.0);
    for (int i = 0; i < 5; i++) {
        float lam = W[i].x;
        // a wave smaller than about 3 pixels only aliases: faded out
        float fade = smoothstep(2.5, 6.0, lam * ppt);
        vec2 d = normalize(W[i].yz);
        float k = 6.2832 / lam;
        float ph = dot(d, p) * k - t * W[i].w * k;
        s += d * (cos(ph) * 0.08 * fade);
    }
    return s;
}

vec3 ngWaterN(vec3 N, vec3 V, vec2 uv, vec2 size)
{
    vec3 Nf = cross(ngD1, ngD2);
    float nfl = length(Nf);
    if (nfl < 1e-12) { return N; }
    Nf /= nfl;
    if (dot(Nf, V) < 0.0) { Nf = -Nf; }
    vec3 r1 = cross(ngD2, Nf);
    vec3 r2 = cross(Nf, ngD1);
    float det = dot(ngD1, r1);
    if (abs(det) < 1e-24) { return N; }
    vec3 gu = (r1 * ngU1.x + r2 * ngU2.x) / det;
    vec3 gv = (r1 * ngU1.y + r2 * ngU2.y) / det;
    vec3 tu = gu - N * dot(gu, N);
    vec3 tv = gv - N * dot(gv, N);
    float lu = length(tu);
    float lv = length(tv);
    if (lu < 1e-8 || lv < 1e-8) { return N; }
    tu /= lu;
    tv /= lv;
    float ppt = 1.0 / max(max(length(ngU1 * size), length(ngU2 * size)), 1e-4);
    vec2 s = ngWaveSlope(uv * size, ngTime, ppt);
    return normalize(N - s.x * tu - s.y * tv);
}

// roughness / metal / water by kind (the per-texel guess varies it a little)
void ngMatApply(inout float gloss, inout float metal, inout float water)
{
    if (ngMatOn < 0.5) { return; }
    if (ngMatP.x >= 0.0) {
        gloss = clamp((1.0 - ngMatP.x) + (gloss - 0.4) * 0.2, 0.0, 1.0);
        metal = max(ngMatP.y, metal * step(0.5, ngMatP.y));
    }
    if (ngKindIs(7.0) > 0.5) { gloss = min(gloss, 0.32); metal = 0.0; }
    if (ngWaterOn > 0.5) { water = ngKindIs(2.0); }
}
void ngMatApply0(inout float gloss0, inout float metal0)
{
    float w = 0.0;
    ngMatApply(gloss0, metal0, w);
}

float ngMatSpecK() { return ngMatOn > 0.5 ? ngMatP.z : 1.0; }

// sheen on people (and faintly on POKeMON): cloth catches light at grazing
// angles in its own colour; skin gets a soft wrap of the key light
vec3 ngMatSheen(vec3 alb, vec3 N, vec3 V, float sh, vec3 col)
{
    if (ngMatOn < 0.5 || ngMatP.w <= 0.0 || ngCharShade > 0.5) { return vec3(0.0); }
    float ndv = max(dot(N, V), 0.0);
    float lum = dot(alb, vec3(0.299, 0.587, 0.114));
    float mx = max(alb.r, max(alb.g, alb.b));
    float sat = mx > 0.001 ? (mx - min(alb.r, min(alb.g, alb.b))) / mx : 0.0;
    float skin = smoothstep(0.04, 0.18, alb.r - alb.b) * smoothstep(0.25, 0.55, lum) * (1.0 - smoothstep(0.55, 0.85, sat));
    float cloth = 1.0 - skin;
    float fres = pow(1.0 - ndv, 4.0);
    vec3 sheen = alb * fres * 0.45 * cloth * (0.5 + 0.5 * sh);
    float wrap = clamp((dot(N, ngKeyDir) + 0.4) / 1.4, 0.0, 1.0) - max(dot(N, ngKeyDir), 0.0);
    vec3 sss = vec3(0.16, 0.05, 0.03) * max(wrap, 0.0) * skin;
    vec3 add = (sheen + sss) * ngMatP.w * ngKeyCol;
    return add * clamp(1.15 - max(col.r, max(col.g, col.b)), 0.1, 1.0);
}

// a metal reflects in its own colour: the reflection is scaled by the
// albedo's brightness (dark grooves in a metal floor stay dark)
float ngMatRefl(float refl, float up, float nearK, vec3 alb)
{
    if (ngMatOn < 0.5 || ngMatR < 0.0) { return refl; }
    if (ngKindIs(2.0) > 0.5) { return ngWaterOn > 1.5 ? ngRefl * ngMatR * nearK * max(up, 0.35) : refl; }
    if (ngKindIs(3.0) > 0.5) { return max(refl * 0.5, ngRefl * ngMatR * nearK); }
    if (ngKindIs(1.0) > 0.5 || ngKindIs(8.0) > 0.5) {
        float al = clamp(dot(alb, vec3(0.299, 0.587, 0.114)) * 1.6, 0.05, 1.0);
        return max(refl * 0.5, ngRefl * ngMatR * nearK) * al;
    }
    return min(refl, ngRefl * ngMatR * nearK);
}

vec3 ngPbrDebugCol(vec3 N, vec3 col)
{
    float m = ngSurfDbg;
    if (m < 11.5) {
        float k = ngMatOn > 0.5 ? ngMatQ.x : -1.0;
        if (k < -0.5) { return vec3(0.15); }
        if (k < 0.5) { return vec3(0.55, 0.5, 0.45); }   // stone
        if (k < 1.5) { return vec3(0.9, 0.9, 1.0); }     // metal
        if (k < 2.5) { return vec3(0.0, 0.35, 1.0); }    // water
        if (k < 3.5) { return vec3(0.4, 1.0, 1.0); }     // glass
        if (k < 4.5) { return vec3(0.6, 0.3, 0.05); }    // wood
        if (k < 5.5) { return vec3(0.95, 0.8, 0.3); }    // ground
        if (k < 6.5) { return vec3(1.0, 0.45, 0.6); }    // person
        if (k < 7.5) { return vec3(0.3, 1.0, 0.3); }     // pokemon
        return vec3(0.6, 0.75, 0.95);                    // metal panel
    }
    if (m < 12.5) { return ngSurfOn > 0.5 ? ngVote : vec3(0.1); }
    return vec3(clamp(ngSurfDz * 4000.0, 0.0, 1.0), ngSurfOn, 0.0);
}
]]

local function esc(s) return (s:gsub("%%", "%%%%")) end
local function lit(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- the variant source (after GfxSurface's patch) -> patched source, status
function P6.patch(src)
  local status = {}
  P6.status = status
  if type(src) ~= "string" then status.core = "no source"; return src, status end
  if src:find("ngMatOn", 1, true) then status.core = "already"; return src, status end
  if not src:find("uniform float ngSurfOn;", 1, true) then status.core = "no GfxSurface patch"; return src, status end
  local p = src
  local function sub(name, pat, rep)
    local q, k = p:gsub(pat, rep, 1)
    if k == 1 then p = q; status[name] = "ok"; return true end
    status[name] = "missing"
    return false
  end
  local pDecl = lit("vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)")
  if not p:find(pDecl) then status.core = "missing ngShade"; return src, status end
  sub("decl", pDecl, esc(P6.DECL) .. "%0")
  -- the screen derivatives of the parallax block, for the water's frame
  sub("deriv", lit("ngSurfDet = sign(dot(sdp1, cross(sdp2, normalize(-sP))));"),
    "%0\n        ngD1 = sdp1; ngD2 = sdp2; ngU1 = sdu1; ngU2 = sdu2;")
  -- ripples (after the surface normal, before the shadow lookup)
  sub("water", "(\n%s*float sh = ngShadowOn > 0%.5 %? ngShadow%(N%) : 1%.0;)",
    "\n    if (ngIsWater() > 0.5 && ngOn > 0.5 && nearK > 0.0) { N = normalize(mix(N, ngWaterN(N, V, ngSurfUV, ngSurfSize), nearK)); }%1")
  -- kinds: the room-lit path's gloss / metal, then the main one
  sub("mat0", lit("vec3 f0 = mix(vec3(0.04), c.rgb, metal0);"), "ngMatApply0(gloss0, metal0);\n    %0")
  sub("mat", "(\n%s*if %(ngOn > 0%.5%) {\n%s*float spow = mix%(12%.0, 80%.0, gloss%);)", "\n    ngMatApply(gloss, metal, water);%1")
  sub("spec", lit("hiSum += ngKeyCol * spec;"), "hiSum += ngKeyCol * spec * ngMatSpecK();")
  sub("sheen", "(\n%s*float up = clamp%(%(dot%(N, ngUpView%) %- 0%.75%) %* 4%.0, 0%.0, 1%.0%);)",
    "\n    col += ngMatSheen(c.rgb, N, V, sh, col);%1")
  sub("refl", "(\n%s*float refl = ngRefl %* [^\n]*)", "%1\n    refl = ngMatRefl(refl, up, nearK, c.rgb);")
  sub("waterG", lit("ngG = vec4(N.xy * 0.5 + 0.5, refl, c.a);"),
    "%0\n    if (ngIsWater() > 0.5 && ngWaterOn > 1.5) { ngG.a = 1.0; }")
  sub("debug", lit("col = ngSurfDebugCol(N, col);"), "col = ngSurfDbg > 10.5 ? ngPbrDebugCol(N, col) : ngSurfDebugCol(N, col);")
  status.core = "ok"
  return p, status
end

-- per frame (Gfx sendFrame)
function P6.sendFrame(sh, st)
  local function send(name, ...) if sh:hasUniform(name) then sh:send(name, ...) end end
  local eff = st.eff or {}
  local on = st.ng and eff.ngMaterials ~= false
  send("ngMatOn", on and 1 or 0)
  local w = eff.ngWater or "ssr"
  send("ngWaterOn", (st.ng and w == "ssr" and 2) or (st.ng and w == "ripples" and 1) or 0)
  send("ngTime", (love and love.timer and love.timer.getTime() or 0) % 3600)
end

-- per draw (GfxSurface's binder): the kind's uniforms
function P6.sendDraw(sh, P, Q, R, vote)
  pcall(sh.send, sh, "ngMatP", P)
  pcall(sh.send, sh, "ngMatQ", Q)
  pcall(sh.send, sh, "ngMatR", R)
  if vote then pcall(sh.send, sh, "ngVote", vote) end
end

return P6
