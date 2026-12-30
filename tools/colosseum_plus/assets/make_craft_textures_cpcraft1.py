# Copyright (c) 2026 Cedric. All rights reserved.
# Source-available under the Gen2Recomped License (see LICENSE.md).
#
# COLOSSEUM+ CINEMATICS (cpcraft1): ORIGINAL procedural, tileable surface textures for the hunter craft (CpiCraft /
# CpiCraftGfx). USER 2026-12-26: "Add more detail to all the vehicles textures, refelectiosn, real time lighting lamps from
# their vehicles, bumpmaps etc more detail". Nothing here comes from a disc: every pixel is generated from seeded noise.
#   python tools/colosseum_plus/assets/make_craft_textures_cpcraft1.py [outdir]
# Writes (default src/colosseum/plus/data/textures/), all 512 x 512 and seamless (wrap = repeat):
#   craft_paint_<family>_alb.png   family = bike / gunship / boat / sub / drone: the painted hull panels
#        RGB = detail multiplier (128 = x1.0: panel lines darker, scuffs brighter, grime / rust / salt / soot tints),
#        A   = decal replace mask (255 = the stencil colour in RGB replaces the hull colour: chevrons, ID blocks, tick marks)
#   craft_paint_<family>_nrm.png   RGB = tangent-space normal (panel grooves, rivets, dents, scratches), A = roughness
#        modifier (128 = as the material says; higher = rougher: scuffs, grime; lower = polished)
#   craft_metal_alb/nrm.png        bare / gunmetal / chrome parts: brushed grain, bolt heads, access-plate seams
#   craft_hazard_alb/nrm.png       worn diagonal hazard stripes (A = 255: the stripe colours replace the hull colour)
#   craft_rubber_alb/nrm.png       rubber / intakes / vents: knurled tread and louvre slats
# Original code. -- cpcraft1
import os, sys
import numpy as np
from PIL import Image

N = 512
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "..", "src", "colosseum", "plus", "data", "textures")
OUT = os.path.abspath(OUT)
os.makedirs(OUT, exist_ok=True)

yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)


def fnoise(rng, scale, power=2.0):
    """periodic (tileable) fractal noise in [-1, 1]: filtered white noise (FFT), feature size ~ N / scale"""
    w = rng.standard_normal((N, N)).astype(np.float32)
    f = np.fft.fft2(w)
    ky = np.fft.fftfreq(N)[:, None]
    kx = np.fft.fftfreq(N)[None, :]
    k = np.sqrt(kx * kx + ky * ky) * N
    filt = 1.0 / np.maximum(k, 1.0) ** power
    filt *= np.exp(-(k / (scale * 4.0)) ** 2)
    filt[0, 0] = 0
    r = np.real(np.fft.ifft2(f * filt)).astype(np.float32)
    r -= r.mean()
    r /= (np.abs(r).max() + 1e-6)
    return r


def blur(a, s):
    """periodic gaussian blur (FFT), sigma s px"""
    ky = np.fft.fftfreq(N)[:, None]
    kx = np.fft.fftfreq(N)[None, :]
    g = np.exp(-2 * (np.pi * s) ** 2 * (kx * kx + ky * ky))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g)).astype(np.float32)


def wrapd(a, c):
    """periodic distance along one axis"""
    d = np.abs(a - c)
    return np.minimum(d, N - d)


def panels(rng, minsz, maxdepth):
    """recursive panel layout -> list of rects (x0, y0, x1, y1); the tile border is always a seam (tiles join on seams)"""
    out = []

    def split(x0, y0, x1, y1, d):
        w, h = x1 - x0, y1 - y0
        if d >= maxdepth or (w < minsz * 2 and h < minsz * 2) or (d > 1 and rng.random() < 0.18):
            out.append((x0, y0, x1, y1)); return
        if (w > h and w >= minsz * 2) or h < minsz * 2:
            c = int(x0 + w * rng.uniform(0.3, 0.7)); split(x0, y0, c, y1, d + 1); split(c, y0, x1, y1, d + 1)
        else:
            c = int(y0 + h * rng.uniform(0.3, 0.7)); split(x0, y0, x1, c, d + 1); split(x0, c, x1, y1, d + 1)
    split(0, 0, N, N, 0)
    return out


def seam_map(rects, width):
    """distance to the nearest panel seam (px), for grooves; seams sit on rect borders"""
    d = np.full((N, N), 1e9, np.float32)
    for (x0, y0, x1, y1) in rects:
        m = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
        dd = np.minimum(np.minimum(xx - x0, x1 - 1 - xx), np.minimum(yy - y0, y1 - 1 - yy))
        d = np.where(m, np.minimum(d, dd), d)
    return d


def rivets(rects, rng, spacing, inset, r):
    """rivet bumps along panel edges (height 0..1) + a mask of where they are"""
    h = np.zeros((N, N), np.float32)
    for (x0, y0, x1, y1) in rects:
        if rng.random() < 0.35:
            continue
        pts = []
        for x in np.arange(x0 + inset, x1 - inset + 1, spacing):
            pts += [(x, y0 + inset), (x, y1 - 1 - inset)]
        for y in np.arange(y0 + inset + spacing, y1 - inset - spacing + 1, spacing):
            pts += [(x0 + inset, y), (x1 - 1 - inset, y)]
        for (px, py) in pts:
            xs, ys = int(px) % N, int(py) % N
            x_lo, x_hi, y_lo, y_hi = max(0, xs - r - 1), min(N, xs + r + 2), max(0, ys - r - 1), min(N, ys + r + 2)
            sx, sy = xx[y_lo:y_hi, x_lo:x_hi], yy[y_lo:y_hi, x_lo:x_hi]
            dd = np.sqrt((sx - xs) ** 2 + (sy - ys) ** 2) / r
            b = np.clip(1 - dd * dd, 0, 1) ** 0.5
            h[y_lo:y_hi, x_lo:x_hi] = np.maximum(h[y_lo:y_hi, x_lo:x_hi], b)
    return h


def scratches(rng, n, lmin, lmax):
    """thin random scratch lines (0..1), seamless (drawn with wrap)"""
    s = np.zeros((N, N), np.float32)
    for _ in range(n):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        a = rng.uniform(0, np.pi)
        L = rng.uniform(lmin, lmax)
        steps = int(L)
        for k in range(steps):
            px, py = int(x + np.cos(a) * k) % N, int(y + np.sin(a) * k) % N
            s[py, px] = max(s[py, px], 1.0 - k / max(1, steps) * 0.5)
            a += rng.normal(0, 0.01)
    return np.clip(blur(s, 0.6) * 2.2, 0, 1)


def height_to_normal(h, strength):
    """periodic central differences -> tangent-space normal (x right = +u, y = +v)"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-dx, -dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n


def save(name, rgb, a):
    rgb = np.clip(rgb, 0, 1)
    a = np.clip(a, 0, 1)
    img = np.concatenate([rgb, a[..., None]], -1)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)


def save_nrm(name, n, rough):
    save(name, n * 0.5 + 0.5, rough)


def stencil_glyph(rng, w, h):
    """an original 5x7 block 'ID' glyph (random segments, not a real character)"""
    g = np.zeros((7, 5), np.float32)
    for _ in range(9):
        if rng.random() < 0.5:
            r = rng.integers(0, 7); g[r, :] = 1 if rng.random() < 0.4 else g[r, :]; g[r, rng.integers(0, 5)] = 1
        else:
            c = rng.integers(0, 5); g[rng.integers(0, 3):rng.integers(4, 7), c] = 1
    return np.kron(g, np.ones((h // 7, w // 5), np.float32))


# per family: panel size, rivet spacing, grime kind, decal colour, seed
FAM = {
    "bike":    dict(seed=11, minsz=48, depth=5, riv=14, grime=(0.62, 0.52, 0.38), grimeK=0.35, rust=0.0, salt=0.0, soot=0.25, dec=(0.92, 0.9, 0.82), chev=True),
    "gunship": dict(seed=23, minsz=64, depth=6, riv=18, grime=(0.2, 0.18, 0.17), grimeK=0.30, rust=0.05, salt=0.0, soot=0.5, dec=(0.95, 0.93, 0.86), chev=True),
    "boat":    dict(seed=37, minsz=56, depth=5, riv=16, grime=(0.36, 0.3, 0.24), grimeK=0.25, rust=0.35, salt=0.55, soot=0.1, dec=(0.96, 0.95, 0.9), chev=False),
    "sub":     dict(seed=41, minsz=72, depth=5, riv=20, grime=(0.22, 0.3, 0.24), grimeK=0.4, rust=0.55, salt=0.2, soot=0.0, dec=(0.9, 0.92, 0.88), chev=False),
    "drone":   dict(seed=53, minsz=40, depth=6, riv=12, grime=(0.3, 0.3, 0.32), grimeK=0.15, rust=0.0, salt=0.0, soot=0.15, dec=(0.95, 0.95, 0.95), chev=True),
}


def make_paint(fam, P):
    rng = np.random.default_rng(P["seed"])
    rects = panels(rng, P["minsz"], P["depth"])
    sd = seam_map(rects, 2)
    groove = np.clip(1 - sd / 1.6, 0, 1)                  # 0..1 at the seam
    bevel = np.clip(1 - sd / 5.0, 0, 1) * (1 - groove)     # the panel's rolled edge
    riv = rivets(rects, rng, P["riv"], 6, 3)
    dent = fnoise(rng, 6, 2.2) * 0.5 + fnoise(rng, 24, 1.6) * 0.15
    # per-panel tone (each plate painted / replaced at a different time)
    tone = np.zeros((N, N), np.float32); tilt = np.zeros((N, N), np.float32)
    for (x0, y0, x1, y1) in rects:
        m = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
        tone[m] = rng.normal(0, 0.035); tilt[m] = rng.normal(0, 0.25)
    scr = scratches(rng, 80, 6, 34)
    edgeWear = np.clip(bevel * (fnoise(rng, 40, 1.2) * 0.5 + 0.5) * 1.6 - 0.55, 0, 1)
    gmask = np.clip(fnoise(rng, 5, 2.0) * 1.3 + (np.sin(yy / N * 2 * np.pi * 3 + fnoise(rng, 8, 2.0) * 3) * 0.25), -1, 1) * 0.5 + 0.5
    # vertical streaks (gravity-run grime): noise stretched along v
    sn = rng.standard_normal((1, N)).astype(np.float32)
    sn = np.repeat(sn, N, 0) * 0.6 + fnoise(rng, 10, 2.0) * 0.6
    streak = np.clip(sn, 0, 1) * np.clip(gmask * 1.4 - 0.3, 0, 1)
    grime = np.clip(gmask ** 2.5 * P["grimeK"] * 1.8 + streak * P["grimeK"], 0, 0.9) + groove * 0.25 + riv * 0.1
    rustM = np.clip((fnoise(rng, 14, 1.8) * 0.5 + 0.5) ** 3 * 3 - 0.5, 0, 1) * P["rust"] * (0.4 + 0.6 * bevel + 0.5 * groove)
    saltM = np.clip((fnoise(rng, 18, 1.6) * 0.5 + 0.5) ** 4 * 4 - 0.6, 0, 1) * P["salt"]
    sootM = np.clip(blur(np.clip(fnoise(rng, 4, 2.4), 0, 1), 3) * 2.2, 0, 1) * P["soot"]
    # ---- albedo detail multiplier (1.0 = neutral) ----
    mult = 1.0 + tone - groove * 0.55 + bevel * 0.05 + riv * 0.15 + dent * 0.03
    rgb = np.repeat(mult[..., None], 3, -1)
    gcol = np.array(P["grime"], np.float32)
    rgb = rgb * (1 - grime[..., None] * 0.6) + gcol * grime[..., None] * 0.6 * 1.2
    rgb = rgb * (1 - rustM[..., None]) + np.array([0.95, 0.5, 0.25], np.float32) * rustM[..., None] * 1.5
    rgb = rgb * (1 - saltM[..., None] * 0.7) + np.array([1.6, 1.6, 1.55], np.float32) * saltM[..., None] * 0.7
    rgb = rgb * (1 - sootM[..., None] * 0.65)
    bare = np.clip(scr * 0.8 + edgeWear, 0, 1)            # chipped paint: the bright metal under it
    rgb = rgb * (1 - bare[..., None]) + np.array([1.9, 1.9, 1.95], np.float32) * bare[..., None]
    # ---- decals: chevrons, ID glyph blocks, tick marks (replace mask) ----
    dec = np.zeros((N, N), np.float32)
    big = sorted(rects, key=lambda r: -(r[2] - r[0]) * (r[3] - r[1]))
    for i, (x0, y0, x1, y1) in enumerate(big[:3]):
        w, h = x1 - x0, y1 - y0
        if i == 0 and P["chev"] and w > 60 and h > 30:   # a row of chevrons
            cy, ch = y0 + h * 0.7, min(18, h * 0.2)
            for k in range(3):
                cx = x0 + 16 + k * 22
                m = (np.abs(yy - cy) < ch) & (np.abs((xx - cx) - np.abs(yy - cy) * 0.8) < 4)
                dec = np.maximum(dec, m.astype(np.float32))
        elif w > 50 and h > 30:                          # an ID block: 3 original glyphs
            gw, gh = 15, 21
            bx, by = int(x0 + 10), int(y0 + 10)
            for k in range(3):
                g = stencil_glyph(rng, gw, gh)
                xs, ys = bx + k * (gw + 5), by
                if xs + g.shape[1] < N and ys + g.shape[0] < N:
                    dec[ys:ys + g.shape[0], xs:xs + g.shape[1]] = np.maximum(dec[ys:ys + g.shape[0], xs:xs + g.shape[1]], g)
            # tick marks under it
            for k in range(5):
                xs = bx + k * 8
                dec[by + gh + 6:by + gh + 12, xs:xs + 3] = 1
    dec = blur(dec, 0.5)
    wearD = np.clip(fnoise(rng, 50, 1.0) * 0.5 + 0.5 + scr * 0.8 - 0.25, 0, 1)
    decA = np.clip(dec * 1.3, 0, 1) * (1 - np.clip(wearD * 1.6 - 1.0, 0, 1)) * (1 - groove)
    decRGB = np.array(P["dec"], np.float32) * (1 - grime[..., None] * 0.5)
    # stored x0.5 (128 = 1.0); where a decal shows, RGB is the stencil colour itself (the shader mixes by A)
    alb =np.where(decA[..., None] > 0.01, decRGB * decA[..., None] + rgb * 0.5 * (1 - decA[..., None]), rgb * 0.5)
    save("craft_paint_%s_alb" % fam, alb, decA)
    # ---- height -> normal ----
    h = -groove * 1.0 + bevel * 0.35 * (1 - bevel) * 2 + riv * 0.9 + dent * 0.25 + tilt * 0.0 - scr * 0.25 + decA * 0.05
    n = height_to_normal(blur(h, 0.7), 5.0)
    rough = 0.5 + grime * 0.35 + bare * 0.25 + rustM * 0.4 + sootM * 0.2 - (1 - grime) * 0.08
    save_nrm("craft_paint_%s_nrm" % fam, n, rough)


def make_metal():
    rng = np.random.default_rng(71)
    grain = blur(rng.standard_normal((N, N)).astype(np.float32), 0.0)
    brushed = np.zeros((N, N), np.float32)
    # brushed along u: average the noise along x (periodic)
    k = 48
    acc = np.zeros((N, N), np.float32)
    for s in range(-k, k + 1, 4):
        acc += np.roll(grain, s, 1)
    brushed = acc / acc.std()
    rects = panels(rng, 96, 3)
    sd = seam_map(rects, 2)
    seam = np.clip(1 - sd / 1.4, 0, 1)
    bolts = rivets(rects, rng, 40, 9, 5)
    hexb = bolts * (0.6 + 0.4 * np.cos(np.arctan2(yy % 40 - 20, xx % 40 - 20) * 6))
    blotch = fnoise(rng, 8, 2.0)
    heat = np.clip(fnoise(rng, 3, 2.4), 0, 1)  # faint heat tint bands
    mult = 1.0 + brushed * 0.05 + blotch * 0.06 - seam * 0.5 + bolts * 0.12
    rgb = np.repeat(mult[..., None], 3, -1)
    rgb = rgb * (1 - heat[..., None] * 0.25) + np.array([0.95, 0.8, 1.1], np.float32) * heat[..., None] * 0.25
    save("craft_metal_alb", rgb * 0.5, np.zeros((N, N), np.float32))
    h = brushed * 0.04 - seam + hexb * 0.8 + blotch * 0.08
    n = height_to_normal(blur(h, 0.6), 4.0)
    rough = 0.5 + blotch * 0.15 - brushed * 0.03 + seam * 0.2
    save_nrm("craft_metal_nrm", n, rough)


def make_hazard():
    rng = np.random.default_rng(83)
    per = N / 8.0  # 8 stripe pairs across the tile, diagonal, seamless (period divides N on both axes)
    ph = ((xx + yy) % (2 * per)) / (2 * per)
    stripe = (ph < 0.5).astype(np.float32)
    stripe = blur(stripe, 0.8)
    chip = np.clip((fnoise(rng, 30, 1.2) * 0.5 + 0.5) + scratches(rng, 90, 5, 30) * 0.6 - 0.62, 0, 1) * 2.0
    chip = np.clip(chip, 0, 1)
    dirt = np.clip(fnoise(rng, 6, 2.0) * 0.5 + 0.5, 0, 1) ** 2
    yel = np.array([0.93, 0.72, 0.12], np.float32)
    blk = np.array([0.07, 0.07, 0.075], np.float32)
    col = yel * stripe[..., None] + blk * (1 - stripe[..., None])
    col = col * (1 - dirt[..., None] * 0.35)
    col = col * (1 - chip[..., None]) + np.array([0.55, 0.55, 0.58], np.float32) * chip[..., None]
    save("craft_hazard_alb", col, np.ones((N, N), np.float32))
    h = -chip * 0.3 + fnoise(rng, 20, 1.8) * 0.1
    n = height_to_normal(blur(h, 0.6), 4.0)
    save_nrm("craft_hazard_nrm", n, 0.55 + dirt * 0.25 + chip * 0.1)


def make_rubber():
    rng = np.random.default_rng(97)
    # knurled diamond tread on the left half, louvre slats on the right half (box mapping picks either by position)
    a = (np.sin((xx + yy) / N * 2 * np.pi * 24) * np.sin((xx - yy) / N * 2 * np.pi * 24))
    knurl = np.clip(a * 2, -1, 1)
    sl = np.sin(yy / N * 2 * np.pi * 32)
    slats = np.clip(sl * 3, -1, 1)
    w = 0.5 + 0.5 * np.sin(xx / N * 2 * np.pi)  # smooth blend between the two, seamless
    h = knurl * w + slats * (1 - w)
    wear = fnoise(rng, 10, 2.0)
    mult = 1.0 + h * 0.12 + wear * 0.08
    save("craft_rubber_alb", np.repeat(mult[..., None], 3, -1) * 0.5, np.zeros((N, N), np.float32))
    n = height_to_normal(blur(h * 0.6, 0.8), 3.0)
    save_nrm("craft_rubber_nrm", n, 0.6 + wear * 0.15 - h * 0.05)


if __name__ == "__main__":
    for fam, P in FAM.items():
        make_paint(fam, P)
        print("paint", fam)
    make_metal(); print("metal")
    make_hazard(); print("hazard")
    make_rubber(); print("rubber")
    tot = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.startswith("craft_"))
    print("wrote", OUT, "bytes", tot)
