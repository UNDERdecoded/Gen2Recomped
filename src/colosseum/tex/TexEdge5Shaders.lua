-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 5: shader sources for the crisp edge scaler, the source-limited
-- sharpen, the denoise-before-upscale + grain transfer, the one-readback
-- statistics and the UI (RGBA, premultiplied) edge scaler. Shader code and
-- constants only: no game data, no weights. Written here from first principles
-- (no xBRZ / ScaleFX / MMPX / FSR code or rule tables).
--
-- Round 4's edge scaler (TexEdgeShaders.EDGE_UP) mixed a Gaussian into the
-- membership everywhere a colour had 2+ texels: diagonals came out straight,
-- but right angles came out rounded and short straight runs drifted - on
-- panels, keys and screen text that reads as SOFT. Round 5 (EDGE_UP5):
--   * AXIS TEST: the binary membership's transitions per row / per column of
--     the 4x4 window; when every row that has a transition has it at the same
--     place (and the same for columns) the structure is axis-aligned (a
--     rectangle, an L corner, a 1-texel line or dot): the contour is the
--     Catmull-Rom membership alone (it crosses one half exactly on the texel
--     boundary, so edges stay where the source has them and corners stay
--     square). Otherwise (a staircase: the transition moves from row to row)
--     the Gaussian straightens it as in round 4.
--   * CONTRAST GATE relative to cleanliness: a window that is very cleanly two
--     colours (bimodality near 1) is trusted from a lower contrast (0.03 -
--     0.06 instead of 0.05 - 0.12): the lab's light-grey panel seams.
--   * the anti-aliasing ramp is `aa` output pixels wide (0.75 at 2x / 4x).
-- Every output colour is still a mix of the two cluster colours or of the
-- 4x4 window, so nothing is invented.

local S = {}
local S4 = require("src.colosseum.tex.TexEdgeShaders")

-- the axis test (1 = every row's transitions at the same columns and every
-- column's at the same rows: no staircase) and the cleanliness-relative gate
S.AXIS = [[
float axisAligned(float u[16]) {
    float rm = -1.0, cm = -1.0;
    float ok = 1.0;
    for (int j = 0; j < 4; j++) {
        float m = 0.0;
        for (int i = 1; i < 4; i++) {
            if ((u[j * 4 + i] > 0.5) != (u[j * 4 + i - 1] > 0.5)) { m += exp2(float(i - 1)); }
        }
        if (m > 0.0) { if (rm < 0.0) { rm = m; } else if (m != rm) { ok = 0.0; } }
    }
    for (int i = 0; i < 4; i++) {
        float m = 0.0;
        for (int j = 1; j < 4; j++) {
            if ((u[j * 4 + i] > 0.5) != (u[(j - 1) * 4 + i] > 0.5)) { m += exp2(float(j - 1)); }
        }
        if (m > 0.0) { if (cm < 0.0) { cm = m; } else if (m != cm) { ok = 0.0; } }
    }
    return ok;
}
float hard5(Fit F, float cleanLo, float cleanHi) {
    float clean = smoothstep(0.85, 0.97, F.bimodal);
    float lo = mix(0.05, cleanLo, clean), hi = mix(0.12, cleanHi, clean);
    return smoothstep(0.5, 0.8, F.bimodal) * smoothstep(lo, hi, F.range) * (1.0 - smoothstep(0.05, 0.14, F.resid));
}
]]

S.EDGE_UP5 = S4.CR .. S4.FIT .. S.AXIS .. [[
uniform vec2 srcSize;
uniform float scale;
uniform float sharpK;
uniform float smoothSigma;
uniform float smoothMix;
uniform float flatLo;
uniform float flatHi;
uniform float flatSig;
uniform float cleanLo;
uniform float cleanHi;
uniform float aa;
uniform float axisOn;
uniform Image priorTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 b = (floor(screen) + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec2 t = b - f;
    vec3 c[16];
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            c[j * 4 + i] = Texel(tex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb;
        }
    }
    float wx[4], wy[4], dx[4], dy[4];
    crW(t.x, wx, dx);
    crW(t.y, wy, dy);
    vec3 sm = vec3(0.0);
    for (int j = 0; j < 4; j++) { for (int i = 0; i < 4; i++) { sm += c[j * 4 + i] * wx[i] * wy[j]; } }
    vec3 mn = min(min(c[5], c[6]), min(c[9], c[10]));
    vec3 mx = max(max(c[5], c[6]), max(c[9], c[10]));
    sm = clamp(sm, mn, mx);
    Fit F = fit16(c);
    float hard = hard5(F, cleanLo, cleanHi) * sharpK;
    // flat / mottled windows: the bilateral filter of round 4 (only where the window is not a clean two-colour edge)
    vec3 lo16 = c[0], hi16 = c[0];
    vec3 gsum = vec3(0.0); float gw = 0.0;
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            vec3 q = c[j * 4 + i];
            lo16 = min(lo16, q); hi16 = max(hi16, q);
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            vec3 dq = q - sm;
            float g = exp(-0.5 * dot(dd, dd)) * exp(-0.5 * dot(dq, dq) / (flatSig * flatSig));
            gsum += q * g; gw += g;
        }
    }
    vec3 rg = hi16 - lo16;
    float flatK = (1.0 - smoothstep(flatLo, flatHi, max(rg.r, max(rg.g, rg.b)))) * (1.0 - hard);
    sm = mix(sm, gsum / gw, flatK);
    if (hard <= 0.0) { return vec4(sm, 1.0); }
    float m = 0.0, gx = 0.0, gy = 0.0;
    float gm = 0.0, ggx = 0.0, ggy = 0.0, gs = 0.0, sgx = 0.0, sgy = 0.0;
    float is2 = 1.0 / (smoothSigma * smoothSigma);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            float u = F.u[j * 4 + i];
            m += u * wx[i] * wy[j];
            gx += u * dx[i] * wy[j];
            gy += u * wx[i] * dy[j];
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            float g = exp(-0.5 * dot(dd, dd) * is2);
            gm += u * g; gs += g;
            ggx += u * g * dd.x * is2; ggy += u * g * dd.y * is2;
            sgx += g * dd.x * is2; sgy += g * dd.y * is2;
        }
    }
    float gmean = gm / gs;
    float ngx = (ggx - gmean * sgx) / gs, ngy = (ggy - gmean * sgy) / gs;
    // the Gaussian only for staircases (axis-aligned shapes keep their corners) and never for dots / short strokes
    // (mechanical texels only: on a drawn face a stepped curve looks like a row of L corners)
    float axis = axisAligned(F.u) * axisOn * smoothstep(0.5, 0.8, Texel(priorTex, (b + 0.5) / srcSize).r);
    float km = smoothMix * smoothstep(1.5, 5.5, F.nmin) * (1.0 - axis);
    m = mix(m, gmean, km); gx = mix(gx, ngx, km); gy = mix(gy, ngy, km);
    float g = length(vec2(gx, gy)) / scale;
    float cov = clamp(0.5 + (m - 0.5) / max(g * aa, 1e-4), 0.0, 1.0);
    // axis-aligned: the nearest texel's membership. At an integer scale every texel boundary is an
    // output-pixel boundary, so this IS the exact area coverage: straight edges, square corners,
    // 1-texel lines and dots at full contrast and in place (Catmull-Rom's 0.5 contour rounds an
    // outer corner: the product of two half-steps is under one half there)
    float un = F.u[(1 + int(t.y >= 0.5)) * 4 + 1 + int(t.x >= 0.5)];
    cov = mix(cov, un, axis);
    vec3 hc = mix(F.c0, F.c1, cov);
    return vec4(mix(sm, hc, hard), 1.0);
}
]]

-- per source texel: r = hard (round 5 gate), g = flat, b = range, a = 1
S.REGION5 = S4.FIT .. S.AXIS .. [[
uniform vec2 srcSize;
uniform float flatLo;
uniform float flatHi;
uniform float cleanLo;
uniform float cleanHi;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 f = floor(screen);
    vec3 c[16];
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            c[j * 4 + i] = Texel(tex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb;
        }
    }
    Fit F = fit16(c);
    vec3 lo = c[0], hi = c[0];
    for (int k = 1; k < 16; k++) { lo = min(lo, c[k]); hi = max(hi, c[k]); }
    vec3 rg = hi - lo;
    float fl = 1.0 - smoothstep(flatLo, flatHi, max(rg.r, max(rg.g, rg.b)));
    return vec4(hard5(F, cleanLo, cleanHi), fl, F.range, 1.0);
}
]]

-- per output pixel: the network and the edge scaler mixed by the prior and the region (round 4's
-- rule with its own mechanical base); a = the edge scaler's share
S.BLEND5 = [[
uniform Image edgeTex;
uniform Image regionTex;
uniform Image priorTex;
uniform float localK;
uniform float mechBase;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 n = Texel(tex, uv).rgb;
    vec3 e = Texel(edgeTex, uv).rgb;
    vec4 r = Texel(regionTex, uv);
    float p = Texel(priorTex, uv).r;
    float loc = max(r.r, r.g);
    float w = clamp(p * (mechBase + (1.0 - mechBase) * loc) + (1.0 - p) * r.r * localK, 0.0, 1.0);
    return vec4(mix(n, e, w), w);
}
]]

-- SHARPEN (output size): an unsharp mask (3x3, 1-2-1) whose result is CLAMPED to the colours of
-- the source texels around the pixel (the 2x2 nearest source texels' per-channel range): it can
-- only push a soft transition toward the source's own two colours - never past them (no halos,
-- no new colours). Strength = amount x prior x (1 - flat) x (1 - the region's grain weight).
S.SHARPEN = [[
uniform Image srcTex;
uniform Image priorTex;
uniform Image regionTex;
uniform vec2 srcSize;
uniform vec2 outSize;
uniform float scale;
uniform float amount;
uniform float organicK;
uniform float mechOn;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    // the blur: 5x5 taps spaced max(1, scale / 2) output pixels (sigma = one tap): it sees the
    // whole soft ramp of an upscaled edge at 2x and at 4x alike
    vec2 px = max(1.0, scale * 0.5) / outSize;
    vec3 o = Texel(tex, uv).rgb;
    vec3 bl = vec3(0.0); float bw = 0.0;
    for (int j = -2; j <= 2; j++) {
        for (int i = -2; i <= 2; i++) {
            float g = exp(-0.5 * float(i * i + j * j));
            bl += Texel(tex, uv + vec2(float(i), float(j)) * px).rgb * g; bw += g;
        }
    }
    bl /= bw;
    float p = Texel(priorTex, uv).r;
    vec4 r = Texel(regionTex, uv);
    float mech = smoothstep(0.45, 0.8, p) * mechOn;
    float k = amount * (mech + (1.0 - mech) * organicK * r.r) * (1.0 - r.g * (1.0 - r.r));
    vec3 s = o + (o - bl) * k;
    // the 2x2 source texels nearest this pixel
    vec2 b = (floor(screen) + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec3 a0 = Texel(srcTex, (f + vec2(0.5, 0.5)) / srcSize).rgb;
    vec3 a1 = Texel(srcTex, (f + vec2(1.5, 0.5)) / srcSize).rgb;
    vec3 a2 = Texel(srcTex, (f + vec2(0.5, 1.5)) / srcSize).rgb;
    vec3 a3 = Texel(srcTex, (f + vec2(1.5, 1.5)) / srcSize).rgb;
    vec3 mn = min(min(a0, a1), min(a2, a3)), mx = max(max(a0, a1), max(a2, a3));
    // never pull a pixel that already lies outside that range further out
    mn = min(mn, o); mx = max(mx, o);
    return vec4(clamp(s, mn, mx), 1.0);
}
]]

-- DENOISE (source size): an edge-preserving 5x5 bilateral (spatial sigma 1.3 texels, range sigma
-- `sigR`) = the base the network sees on noisy organic texels; and the grain weight:
-- a = smoothstep(lo, hi, the 3x3 residual RMS) x (1 - the structure's coherence) x the organic gate
-- (1 - smoothstep(0.55, 0.85, prior)). Coherence = ((l1 - l2) / (l1 + l2))^2 of the 5x5 structure
-- tensor of the luminance: an edge or a line is coherent (kept for the network / edge scaler), a
-- dither or speckle is not. (Round 5's first try gated on the two-colour hardness: a black / white
-- dither IS two colours, so the Poke Ball banner was never denoised.)
-- rgb = mix(source, base, a x k)  (the network's input)
S.DENOISE = [[
uniform vec2 srcSize;
uniform float sigR;
uniform Image priorTex;
uniform float noiseLo;
uniform float noiseHi;
uniform float k;
float Lm(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 d = 1.0 / srcSize;
    vec3 c0 = Texel(tex, uv).rgb;
    // the residual RMS: each 3x3 neighbour against its own 3x3 mean
    float e = 0.0;
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            vec2 q = uv + vec2(float(i), float(j)) * d;
            vec3 m3 = vec3(0.0);
            for (int jj = -1; jj <= 1; jj++) { for (int ii = -1; ii <= 1; ii++) { m3 += Texel(tex, q + vec2(float(ii), float(jj)) * d).rgb; } }
            vec3 dv = Texel(tex, q).rgb - m3 / 9.0;
            e += dot(dv, dv) / 3.0;
        }
    }
    float rms = sqrt(e / 9.0);
    // the range sigma grows with the noise (a black / white dither is smoothed, not kept as "edges")
    float sr = max(sigR, 2.5 * rms);
    vec3 s = vec3(0.0); float w = 0.0;
    float jxx = 0.0, jyy = 0.0, jxy = 0.0;
    for (int j = -2; j <= 2; j++) {
        for (int i = -2; i <= 2; i++) {
            vec2 q = uv + vec2(float(i), float(j)) * d;
            vec3 c = Texel(tex, q).rgb;
            vec3 dq = c - c0;
            float sw = exp(-0.5 * float(i * i + j * j) / 1.69);
            float g = sw * exp(-0.5 * dot(dq, dq) / (sr * sr));
            s += c * g; w += g;
            float gx = Lm(Texel(tex, q + vec2(d.x, 0.0)).rgb) - Lm(Texel(tex, q - vec2(d.x, 0.0)).rgb);
            float gy = Lm(Texel(tex, q + vec2(0.0, d.y)).rgb) - Lm(Texel(tex, q - vec2(0.0, d.y)).rgb);
            jxx += sw * gx * gx; jyy += sw * gy * gy; jxy += sw * gx * gy;
        }
    }
    vec3 base = s / w;
    float tr = jxx + jyy;
    float det = sqrt(max((jxx - jyy) * (jxx - jyy) + 4.0 * jxy * jxy, 0.0));
    float coh = tr > 1e-6 ? (det / tr) * (det / tr) : 1.0;
    float p = Texel(priorTex, uv).r;
    float gw = smoothstep(noiseLo, noiseHi, rms) * (1.0 - smoothstep(0.2, 0.5, coh)) * (1.0 - smoothstep(0.55, 0.85, p));
    return vec4(mix(c0, base, gw * k), gw);
}
]]

-- GRAIN (output size): the residual the denoise removed (resTex = source - network input, source
-- size; a = the grain weight), put back so that every source texel's block averages EXACTLY its own
-- residual (the box-downscale returns the real source): the texel's residual as Catmull-Rom (share crShare,
-- the rest nearest; re-centred on the texel's value), plus cells of `cell` output pixels each copying the
-- residual of a source texel picked by a hash within `reach` texels (the source's own grain values
-- and colours) minus the mean of the cells of the same block, x gain x the weight; clamped to the
-- source's 3x3 range +- margin.
S.GRAIN = S4.CR .. [[
uniform Image resTex;
uniform Image srcTex;
uniform vec2 srcSize;
uniform float scale;
uniform float cell;
uniform float reach;
uniform float gain;
uniform float margin;
uniform float seed;
uniform float crShare;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030) + seed); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
vec3 cellRes(vec2 cellIdx) {
    vec2 o = floor(vec2(hash(cellIdx), hash(cellIdx + 17.13)) * (2.0 * reach + 1.0)) - reach;
    vec2 srcPos = floor((cellIdx + 0.5) * cell / scale) + o;
    return Texel(resTex, (srcPos + 0.5) / srcSize).rgb;
}
vec3 crRes(vec2 outPx) {
    vec2 b = (outPx + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec2 t = b - f;
    float wx[4], wy[4], dx[4], dy[4];
    crW(t.x, wx, dx);
    crW(t.y, wy, dy);
    vec3 r = vec3(0.0);
    for (int j = 0; j < 4; j++) { for (int i = 0; i < 4; i++) {
        r += Texel(resTex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize).rgb * wx[i] * wy[j]; } }
    return r;
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 p = floor(screen);
    vec2 blk = floor(p / scale);
    float n = floor(scale / cell + 0.5);
    vec2 c0 = blk * n; // the first cell of this block
    vec3 mean = vec3(0.0);
    for (int j = 0; j < 4; j++) {
        if (float(j) >= n) { break; }
        for (int i = 0; i < 4; i++) {
            if (float(i) >= n) { break; }
            mean += cellRes(c0 + vec2(float(i), float(j)));
        }
    }
    mean /= n * n;
    // the Catmull-Rom part re-centred so the block still averages the texel's own residual
    vec3 crMean = vec3(0.0);
    for (int j = 0; j < 4; j++) {
        if (float(j) >= scale) { break; }
        for (int i = 0; i < 4; i++) {
            if (float(i) >= scale) { break; }
            crMean += crRes(blk * scale + vec2(float(i), float(j)));
        }
    }
    crMean /= scale * scale;
    vec2 sp = (blk + 0.5) / srcSize;
    vec4 own = Texel(resTex, sp);
    vec3 low = own.rgb + crShare * (crRes(p) - crMean);
    vec3 g = low + (cellRes(floor(p / cell)) - mean) * gain * own.a;
    vec3 o = Texel(tex, uv).rgb + g;
    // the source texel's neighbourhood range (3x3) +- margin
    vec3 mn = vec3(9.0), mx = vec3(-9.0);
    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            vec3 q = Texel(srcTex, sp + vec2(float(i), float(j)) / srcSize).rgb;
            mn = min(mn, q); mx = max(mx, q);
        }
    }
    return vec4(clamp(o, mn - margin, mx + margin), 1.0);
}
]]

-- the residual the denoise removed: source - network input (rgb), a = the grain weight
S.RESID5 = [[
uniform Image netInTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 n = Texel(netInTex, uv);
    return vec4(Texel(tex, uv).rgb - n.rgb, n.a);
}
]]

-- one statistics pixel: the mean of `tex` = its smallest mip level (mipmaps generated, linear)
S.STAT = [[
uniform float lod;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    return textureLod(tex, vec2(0.5), lod);
}
]]

-- THE UI EDGE SCALER (remaster: window art and font atlases, RGBA): the two-colour model in
-- PREMULTIPLIED RGBA (a glyph's white-on-clear edge is one contour in colour and alpha alike),
-- the axis test, Catmull-Rom membership on axis-aligned shapes, the Gaussian on staircases.
-- Elsewhere Catmull-Rom clamped to the inner 2x2. Output premultiplied (the caller un-premultiplies).
S.UI_UP = S4.CR .. S.AXIS:gsub("float hard5.-\n}\n", "") .. [[
uniform vec2 srcSize;
uniform float scale;
uniform float smoothSigma;
uniform float smoothMix;
uniform float aa;
vec4 P(vec4 q) { return vec4(q.rgb * q.a, q.a); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 b = (floor(screen) + 0.5) / scale - 0.5;
    vec2 f = floor(b);
    vec2 t = b - f;
    vec4 c[16];
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            c[j * 4 + i] = P(Texel(tex, (f + vec2(float(i) - 0.5, float(j) - 0.5)) / srcSize));
        }
    }
    float wx[4], wy[4], dx[4], dy[4];
    crW(t.x, wx, dx);
    crW(t.y, wy, dy);
    vec4 sm = vec4(0.0);
    for (int j = 0; j < 4; j++) { for (int i = 0; i < 4; i++) { sm += c[j * 4 + i] * wx[i] * wy[j]; } }
    vec4 mn = min(min(c[5], c[6]), min(c[9], c[10]));
    vec4 mx = max(max(c[5], c[6]), max(c[9], c[10]));
    sm = clamp(sm, mn, mx);
    // two-colour fit in RGBA (the inner 2x2's farthest pair)
    int ia = 5, ib = 6; float best = -1.0;
    int inner[4] = int[4](5, 6, 9, 10);
    for (int a = 0; a < 4; a++) { for (int q = a + 1; q < 4; q++) {
        vec4 d = c[inner[a] ] - c[inner[q] ]; float dd = dot(d, d);
        if (dd > best) { best = dd; ia = inner[a]; ib = inner[q]; } } }
    vec4 ca = c[ia], cb = c[ib];
    if (ca.a + dot(ca.rgb, vec3(0.3)) > cb.a + dot(cb.rgb, vec3(0.3))) { vec4 tt = ca; ca = cb; cb = tt; }
    vec4 ax = cb - ca; float L = length(ax);
    vec4 nrm = L > 1e-5 ? ax / L : vec4(0.5);
    float u[16];
    vec4 s0 = vec4(0.0), s1 = vec4(0.0); float n0 = 0.0, n1 = 0.0, bm = 0.0, bw = 0.0, res = 0.0;
    for (int k = 0; k < 16; k++) {
        vec4 d = c[k] - ca; float tp = dot(d, nrm);
        u[k] = clamp(tp / max(L, 1e-5), 0.0, 1.0);
        float off = length(d - clamp(tp, 0.0, L) * nrm);
        bool isIn = (k == 5 || k == 6 || k == 9 || k == 10);
        if (isIn) { res = max(res, off); }
        if (off < 0.06 + 0.25 * L) {
            float om = isIn ? 2.0 : 1.0;
            bm += om * 4.0 * u[k] * (1.0 - u[k]); bw += om;
            if (u[k] < 0.5) { s0 += c[k]; n0 += 1.0; } else { s1 += c[k]; n1 += 1.0; }
        }
    }
    vec4 c0 = n0 > 0.0 ? s0 / n0 : ca, c1 = n1 > 0.0 ? s1 / n1 : cb;
    float bimodal = bw > 0.0 ? 1.0 - bm / bw : 0.0;
    float hard = smoothstep(0.5, 0.8, bimodal) * smoothstep(0.03, 0.08, L) * (1.0 - smoothstep(0.05, 0.14, res));
    if (hard <= 0.0) { return sm; }
    float m = 0.0, gx = 0.0, gy = 0.0, gm = 0.0, ggx = 0.0, ggy = 0.0, gs = 0.0, sgx = 0.0, sgy = 0.0;
    float is2 = 1.0 / (smoothSigma * smoothSigma);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            float uu = u[j * 4 + i];
            m += uu * wx[i] * wy[j]; gx += uu * dx[i] * wy[j]; gy += uu * wx[i] * dy[j];
            vec2 dd = vec2(float(i) - 1.0 - t.x, float(j) - 1.0 - t.y);
            float g = exp(-0.5 * dot(dd, dd) * is2);
            gm += uu * g; gs += g; ggx += uu * g * dd.x * is2; ggy += uu * g * dd.y * is2;
            sgx += g * dd.x * is2; sgy += g * dd.y * is2;
        }
    }
    float gmean = gm / gs;
    float ngx = (ggx - gmean * sgx) / gs, ngy = (ggy - gmean * sgy) / gs;
    float km = smoothMix * smoothstep(1.5, 5.5, min(n0, n1)) * (1.0 - axisAligned(u));
    m = mix(m, gmean, km); gx = mix(gx, ngx, km); gy = mix(gy, ngy, km);
    float g = length(vec2(gx, gy)) / scale;
    float cov = clamp(0.5 + (m - 0.5) / max(g * aa, 1e-4), 0.0, 1.0);
    return mix(sm, mix(c0, c1, cov), hard);
}
]]

-- premultiplied -> straight alpha
S.UNPREMUL = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    return c.a > 1.0 / 512.0 ? vec4(clamp(c.rgb / c.a, 0.0, 1.0), c.a) : vec4(0.0);
}
]]

return S
