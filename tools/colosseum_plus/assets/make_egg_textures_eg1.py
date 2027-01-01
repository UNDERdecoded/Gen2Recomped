# COLOSSEUM+ EGGS (EG1, 2026-12-31; user: "Make the eggs look like the element type of the pokemon inside it"): one painted shell a
# type (17) + the crack / band masks. ORIGINAL: every shape is made here from numbers (no disc data, no game art).
#   python make_egg_textures_eg1.py <outdir>   -> egg_<type>_eg1.png (512 x 256: round it x top to bottom), egg_mask_eg1.png
#   egg_mask_eg1.png (1024 x 512): R = how deep in the second type's band (0.5 = its edge), G = when a crack opens there (1 = first), B = how near it is
import sys, os, math
import numpy as np
from functools import lru_cache
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import egg_shape_eg1 as S
W, H, Q = 512, 256, 2
w, h = W * Q, H * Q
U = (np.arange(w) + 0.5)[None, :] / w * np.ones((h, 1)); T = (np.arange(h) + 0.5)[:, None] / h * math.pi * np.ones((1, w))
ts = np.linspace(0, math.pi, 2001); zz = np.array([S.zr(t)[0] for t in ts]); rr = np.array([S.zr(t)[1] for t in ts])
arc = np.concatenate([[0], np.cumsum(np.hypot(np.diff(zz), np.diff(rr)))])
Z = np.interp(T, ts, zz); R = np.interp(T, ts, rr); A = np.interp(T, ts, arc); AL = arc[-1]     # A = way down from the top (egg heights)
X3, Y3 = np.sin(U * 2 * math.pi) * R, np.cos(U * 2 * math.pi) * R
def at(a): return float(np.interp(a * AL, arc, ts))
def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def hx(s): s = s.lstrip("#"); return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
@lru_cache(maxsize=12)
def noise(seed, f, oct=3):
    g = np.random.default_rng(seed); out = np.zeros((h, w)); fy = np.fft.fftfreq(h)[:, None] * h; fx = np.fft.rfftfreq(w)[None, :] * w / 2
    for o in range(oct):
        n = np.fft.irfft2(np.fft.rfft2(g.standard_normal((h, w))) * np.exp(-(((np.hypot(fx, fy)) / (f * 2 ** o)) ** 2)), s=(h, w)); out += n / n.std() * 0.5 ** o
    return out / out.std()
def blur(a, s):
    fy = np.fft.fftfreq(h)[:, None]; fx = np.fft.rfftfreq(w)[None, :]
    p = np.concatenate([a, a[::-1]], 0); fy = np.fft.fftfreq(2 * h)[:, None]
    return np.fft.irfft2(np.fft.rfft2(p) * np.exp(-2 * (math.pi * s) ** 2 * (fx ** 2 + fy ** 2)), s=p.shape)[:h]
PX = AL / h
class Shell:
    def __init__(s, top, bot, seed, n=0.05, mid=None):
        s.g = np.random.default_rng(seed); k = ss(0.05, 0.95, A / AL + 0.05 * noise(seed, 3))[..., None]
        s.c = hx(top) * (1 - k) + hx(bot) * k if mid is None else np.where(k < 0.5, hx(top) * (1 - 2 * k) + hx(mid) * 2 * k, hx(mid) * (2 - 2 * k) + hx(bot) * (2 * k - 1))
        s.c = s.c * (1 + n * noise(seed + 1, 5)[..., None] + 0.35 * n * noise(seed + 2, 40)[..., None]); s.H = np.zeros((h, w))
    def put(s, d, col, col2=None, line=None, lw=0.009, hgt=0.010, a=1.0, soft=0.0, up=0.13):
        """a painted shape: d = its signed distance (egg heights, < 0 inside); col2 = its lower edge; line = the drawn outline"""
        m = ss(PX * 1.1 + soft, -PX * 1.1 - soft, d)
        if line is not None: l = ss(lw + PX, lw - PX, d)[..., None] * a; s.c = s.c * (1 - l) + hx(line) * l
        c = np.ones((h, w, 1)) * hx(col)
        if col2 is not None: q = np.clip(-d / up, 0, 1)[..., None]; c = hx(col2) * (1 - q) + c * q
        c = c * (1 + 0.035 * noise(7, 9)[..., None]); m3 = m[..., None] * a; s.c = s.c * (1 - m3) + c * m3
        s.H = s.H + hgt * ss(0, -0.035, d); return m
    def save(s, name, out, gloss=0.10):
        gy, gx = np.gradient(blur(s.H, 1.5)); gx = gx / np.maximum(0.10, R / 0.4)
        s.c = s.c * (1 + np.clip((gy * 0.85 + gx * 0.45) / PX, -0.55, 0.55)[..., None] * 0.55)
        k = A / AL; sh = 0.80 + 0.24 * ss(1.0, 0.45, k) + gloss * np.exp(-((k - 0.25) / 0.10) ** 2)
        c = np.clip(s.c * sh[..., None], 0, 1); im = Image.fromarray((c * 255 + 0.5).astype(np.uint8)).resize((W, H), Image.LANCZOS); im = im if name in FULL else im.quantize(256, dither=Image.Dither.FLOYDSTEINBERG); im.save(os.path.join(out, "egg_%s_eg1.png" % name), optimize=True)
def loc(u0, a0, rot=0.0):
    """x to the right, y up round a place on the shell (egg heights), turned by rot"""
    t0 = at(a0); z0, r0 = S.zr(t0); f = u0 * 2 * math.pi; x0, y0 = math.sin(f) * r0, math.cos(f) * r0
    dx, dy, dz = X3 - x0, Y3 - y0, Z - z0; x = dx * -math.cos(f) + dy * math.sin(f); dn = dx * math.sin(f) + dy * math.cos(f)
    e = 1e-3; za, ra = S.zr(t0 - e); zb, rb = S.zr(t0 + e); L = math.hypot(za - zb, ra - rb); y = dz * (za - zb) / L + dn * (ra - rb) / L; nrm = -dz * (rb - ra) / L * -1 * 0 + dn
    far = np.where(dn * 1.0 < -0.30, 9.0, 0.0); x = -x; c, q = math.cos(rot), math.sin(rot); return x * c + y * q + far, -x * q + y * c
def circ(p, r): return np.hypot(*p) - r
def ell(p, a, b): k = np.hypot(p[0] / a, p[1] / b); return (k - 1) * min(a, b)
def poly(p, pts):
    x, y = p; d = np.full(x.shape, 1e9); s = np.ones(x.shape); n = len(pts)
    for i in range(n):
        ax, ay = pts[i]; bx, by = pts[i - 1]; ex, ey = bx - ax, by - ay; wx, wy = x - ax, y - ay; k = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, (wx - ex * k) ** 2 + (wy - ey * k) ** 2)
        c1, c2, c3 = y >= ay, y < by, ex * wy > ey * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return np.sqrt(d) * s
def seg(p, a, b, r0, r1=None):
    r1 = r0 if r1 is None else r1; ex, ey = b[0] - a[0], b[1] - a[1]; k = np.clip(((p[0] - a[0]) * ex + (p[1] - a[1]) * ey) / (ex * ex + ey * ey), 0, 1)
    return np.hypot(p[0] - a[0] - ex * k, p[1] - a[1] - ey * k) - (r0 + (r1 - r0) * k)
def drop(p, L, r):                                              # a round-bottomed tongue pointing up
    x, y = p; k = np.clip(y / L, 0, 1); return np.where(y < 0, np.hypot(x, y) - r, np.abs(x) - r * (1 - k) ** 0.75 * (1 - 0.0 * k)) + np.where(y > L, y - L, 0)
def leaf(p, L, b):
    x, y = p; k = np.clip(y / L, 0, 1); return np.where((y < 0) | (y > L), np.hypot(x, np.where(y < 0, y, y - L)), np.abs(x) - b * np.sin(math.pi * k ** 0.8) ** 0.85)
def spots(g, n, lo, hi, gap):
    out = []
    for _ in range(4000):
        if len(out) >= n: break
        a, u = g.uniform(lo, hi), g.uniform(0, 1); z, r = S.zr(at(a)); p = (math.sin(u * 6.28318) * r, math.cos(u * 6.28318) * r, z)
        if all(math.dist(p, q[2]) > gap for q in out): out.append((u, a, p))
    return out
def tongues(n, base, L, seed, sway=0.25, fat=0.62):
    """flame tongues round the egg: signed distance of 'under the flames'"""
    g = np.random.default_rng(seed); d = (base - A / AL) * AL * 1.0
    for k in range(n):
        u0 = (k + 0.5 + g.uniform(-0.15, 0.15)) / n; l = L * g.uniform(0.70, 1.15); wd = fat / n; q = np.clip((base * 1.0 - A / AL) / l, 0, 1.2); mid = u0 + sway / n * np.sin(q * 3.6 + g.uniform(0, 6)) * q
        x = np.abs((U - mid + 0.5) % 1 - 0.5) * 2 * math.pi * np.maximum(R, 0.05); half = wd * 2 * math.pi * 0.38 * np.clip(1 - q, 0, 1) ** 0.8 * (1 + 0.15 * np.sin(q * 5)); e = np.where(q >= 1, 1.0, x - half) * 0.8; d = np.minimum(d, e)
    return d
def voro(g, n, gap):
    P = np.array([q[2] for q in spots(g, n, 0.02, 0.98, gap)]); d1 = np.full((h, w), 9.0); d2 = d1.copy(); ix = np.zeros((h, w), int)
    for i, p in enumerate(P):
        d = np.sqrt((X3 - p[0]) ** 2 + (Y3 - p[1]) ** 2 + (Z - p[2]) ** 2); n1 = d < d1; d2 = np.where(n1, d1, np.minimum(d2, d)); ix = np.where(n1, i, ix); d1 = np.where(n1, d, d1)
    return d1, d2, ix, P
def star(p, r, n=5, k=0.5): return poly(p, [((r if i % 2 == 0 else r * k) * math.sin(i * math.pi / n), (r if i % 2 == 0 else r * k) * math.cos(i * math.pi / n)) for i in range(2 * n)])
def wave(a0, amp, n, ph=0.0): return (a0 + amp * np.sin(U * 2 * math.pi * n + ph)) - A / AL                      # < 0 below the line

TYPES = {}; FULL = ("psychic", "ghost", "ghost_half", "ghost_shut", "dark", "fighting", "poison", "ground")   # (small bright marks a 256-colour picture loses)
def ty(f): TYPES[f.__name__[2:]] = f; return f
@ty
def t_normal(o):
    s = Shell("#FBF1DC", "#E9D3AE", 11)
    for i, (u, a, _) in enumerate(spots(s.g, 26, 0.10, 0.92, 0.25)):
        r = (0.075, 0.052, 0.064)[i % 3]; p = loc(u, a, i); s.put(ell(p, r * 1.15, r) + 0.006 * noise(60 + i % 4, 14), "#C99A66", "#AC7B4C", "#8F6440", lw=0.005)
    s.save("normal", o)
@ty
def t_fire(o):
    s = Shell("#FFE9A8", "#FFC04E", 21)
    for i, (u, a, _) in enumerate(spots(s.g, 9, 0.12, 0.42, 0.24)): s.put(drop(loc(u, a, 0.2 * math.sin(i)), 0.075, 0.026), "#FF8A2A", "#E8481E", "#B9331A", lw=0.005)
    s.put(tongues(9, 0.66, 0.36, 3), "#F0552A", "#C22A1E", "#8E1D1A", lw=0.011, hgt=0.012, up=0.22)
    s.put(tongues(9, 0.76, 0.33, 5), "#FF9A2E", "#F26A22", "#D2401E", lw=0.007, up=0.18)
    s.put(tongues(9, 0.90, 0.30, 8), "#FFE27A", "#FFC23A", "#F28A24", lw=0.006, up=0.16); s.save("fire", o)
@ty
def t_water(o):
    s = Shell("#BDE9F7", "#4FA6E2", 31)
    for a0, c, c2, n, ph, am in ((0.38, "#7CCBF0", "#5AB4E6", 5, 0, 0.040), (0.55, "#3F93DA", "#3A86D0", 5, 1.9, 0.044), (0.74, "#2A69B8", "#1F5299", 5, 3.8, 0.040)):
        curl = 0.018 * np.sin(U * 2 * math.pi * 10 + ph * 2 + 1.0); d = wave(a0, am, n, ph) - curl; s.put(d - 0.030, "#F4FCFF", None, "#2C74B4", lw=0.006, hgt=0.012); s.put(d + 0.004, c, c2, None, up=0.2)
    for i, (u, a, _) in enumerate(spots(s.g, 16, 0.10, 0.90, 0.22)):
        r = (0.032, 0.020, 0.026)[i % 3]; p = loc(u, a); s.put(np.abs(circ(p, r)) - 0.005, "#F2FBFF", hgt=0.004); s.put(circ((p[0] + r * 0.3, p[1] - r * 0.3), r * 0.22), "#FFFFFF", hgt=0)
    s.save("water", o, 0.16)
@ty
def t_grass(o):
    s = Shell("#E9F6BE", "#A6D672", 41)
    for i, (u, a, _) in enumerate(spots(s.g, 13, 0.10, 0.52, 0.25)):
        p = loc(u, a, s.g.uniform(-0.9, 0.9)); q = (p[0], p[1] + 0.05); d = leaf(q, 0.12, 0.034); s.put(d, "#7CC455", "#57A03E", "#3A7A34", lw=0.005); s.put(np.maximum(np.abs(q[0]) - 0.0035, d + 0.008), "#D2EFA0", hgt=0)
    for row, (n, a0, L, c, c2, ph) in enumerate(((7, 0.97, 0.66, "#4E9E45", "#2F7538", 0.0), (7, 1.0, 0.50, "#74BE50", "#4B9A42", 0.5))):
        for k in range(n):
            u0 = (k + ph) / n; q = (a0 - A / AL) / L; x = ((U - u0 + 0.5) % 1 - 0.5) * 2 * math.pi * np.maximum(R, 0.03); half = 0.165 * np.sin(math.pi * np.clip(q, 0, 1) ** 0.62) ** 0.9 * (1 - 0.15 * row); d = np.where((q > 1) | (q < 0), 0.3, np.abs(x) - half) * 0.8
            s.put(d, c, c2, "#245C30", lw=0.008, hgt=0.014, up=0.10); s.put(np.maximum(np.abs(x) - 0.0045, d + 0.02), "#BCE58A", hgt=-0.003)
            for j in range(3): s.put(np.maximum(np.abs(q - 0.36 - j * 0.17 - np.abs(x) * 1.0) * L * AL - 0.0028, d + 0.022), "#A5D978", hgt=0)
    s.save("grass", o)
@ty
def t_electric(o):
    s = Shell("#FFF3A0", "#FFD23C", 51)
    z = lambda a0, am, n, ph: (a0 + am * (2 * np.abs(2 * ((U * n + ph) % 1) - 1) - 1)) - A / AL
    d = np.maximum(z(0.62, 0.055, 9, 0), -z(0.76, 0.055, 9, 0)); s.put(d * 0.7, "#4A3A34", "#3A2B2A", "#FFF7C4", lw=0.014, hgt=0.012)
    s.put(z(0.93, 0.03, 9, 0.5) * 0.7, "#4A3A34", "#3A2B2A", "#FFF7C4", lw=0.012)
    B = [(0.010, 0.100), (-0.055, -0.010), (-0.012, -0.004), (-0.026, -0.105), (0.055, 0.022), (0.014, 0.014), (0.050, 0.100)]
    for k in range(6): s.put(poly(loc((k + 0.5) / 6, 0.37, 0.15 * (-1) ** k), [(x * 1.15, y * 1.05) for x, y in B]), "#FF9E1E", "#F07A14", "#8E4A18", lw=0.009, hgt=0.012, up=0.05)
    for k in range(4): s.put(poly(loc((k + 0.2) / 4, 0.13, 0.4), [(x * 0.55, y * 0.55) for x, y in B]), "#FFB02A", "#F08A18", "#9A5418", lw=0.006)
    s.save("electric", o)
@ty
def t_ice(o):
    s = Shell("#F6FEFF", "#A9DDF2", 61); d1, d2, ix, P = voro(np.random.default_rng(5), 40, 0.17); k = (ix * 7 % 5) / 4
    low = ss(0.52, 0.80, A / AL + 0.05 * (k - 0.5)); f = np.clip(d2 - d1, 0, 1); tone = (0.86 + 0.20 * k)[..., None]
    c = hx("#8FD0EE") * tone + 0.10 * (f / 0.12)[..., None]; e = ss(0.012, 0.004, f)[..., None]; c = c * (1 - e) + hx("#FFFFFF") * e; L = (A / AL > 0.55 + 0.07 * (k - 0.5))[..., None]; s.c = np.where(L, c, s.c); s.H = s.H + 0.010 * ss(0, 0.03, f) * L[..., 0]
    def flake(u, a, r, rot):
        p = loc(u, a, rot); d = np.full((h, w), 9.0)
        for i in range(6):
            f = i * math.pi / 3; e = (math.sin(f) * r, math.cos(f) * r); d = np.minimum(d, seg(p, (0, 0), e, 0.0085))
            for q, l in ((0.50, 0.36), (0.76, 0.24)):
                for sg in (-1, 1): g = f + sg * 0.95; d = np.minimum(d, seg(p, (e[0] * q, e[1] * q), (e[0] * q + math.sin(g) * r * l, e[1] * q + math.cos(g) * r * l), 0.0065))
        s.put(d, "#6FBCE6", "#5AA8DA", "#E9FAFF", lw=0.006, hgt=0.008)
    for k in range(5): flake((k + 0.5) / 5, 0.36, 0.115, 0.1 * k)
    for k in range(5): flake(k / 5, 0.185, 0.060, 0.4)
    s.save("ice", o, 0.18)
@ty
def t_fighting(o):
    s = Shell("#E79A68", "#B4553A", 71)
    for a0, tl, wd in ((0.46, 0.085, 0.052), (0.55, -0.080, 0.052), (0.64, 0.070, 0.050), (0.20, 0.0, 0.030), (0.86, 0.0, 0.034)):
        c = a0 + tl * np.sin(U * 2 * math.pi * 1 + 0.3); d = np.abs(A / AL - c) * AL - wd * AL * 0.72; s.put(d, "#F7ECD6", "#DCC6A2", "#7E3A2C", lw=0.007, hgt=0.014, up=0.035)
        s.put(np.maximum(np.abs(np.abs(A / AL - c) * AL - wd * AL * 0.36) - 0.0022, d), "#C9AE86", hgt=-0.002)
    for k in range(3):
        p = loc((k + 0.5) / 3, 0.315, 0.0); s.put(star(p, 0.082, 4, 0.36), "#D6402E", "#A92A24", "#6E1F1C", lw=0.008, hgt=0.012, up=0.04)
    for k in range(4): s.put(star(loc((k + 0.1) / 4, 0.76, 0.3), 0.050, 4, 0.36), "#F2B04E", "#D88A34", "#7E3A2C", lw=0.006)
    s.save("fighting", o)
@ty
def t_poison(o):
    s = Shell("#C58BDD", "#8A4FB0", 81); d = (A / AL - 0.24) * AL
    for k in range(9):
        u0 = (k + 0.5) / 9; l = (0.30, 0.14, 0.23, 0.10, 0.34, 0.18, 0.12, 0.27, 0.16)[k]; x = np.abs((U - u0 + 0.5) % 1 - 0.5) * 2 * math.pi * R; r = 0.050; y = A - 0.24 * AL - l
        d = np.minimum(d, np.where(y < 0, x - r * (0.75 + 0.25 * ss(-0.12, 0, y)), np.hypot(x, y) - r)); d = np.minimum(d, 0.8 * (x - 0.10 * np.clip(1 - (A - 0.22 * AL) / 0.10, 0, 1) ** 2 - 0.0) + np.where(A < 0.22 * AL + 0.10, 0, 9))
    s.put(d, "#E070C8", "#B8409E", "#5E2670", lw=0.009, hgt=0.018, up=0.05)
    for k in range(9): s.put(ell(loc((k + 0.5) / 9 - 0.012, 0.20 + (0.30, 0.14, 0.23, 0.10, 0.34, 0.18, 0.12, 0.27, 0.16)[k] / AL, 0), 0.009, 0.020), "#FBD0F0", hgt=0)
    for i, (u, a, _) in enumerate(spots(s.g, 16, 0.56, 0.93, 0.17)):
        r = (0.050, 0.030, 0.040, 0.022)[i % 4]; p = loc(u, a); s.put(circ(p, r), "#6C2F96", "#54207C", "#D9A8EE", lw=0.006); s.put(circ((p[0] + r * .35, p[1] - r * .35), r * .24), "#EBC8F8", hgt=0)
    s.save("poison", o, 0.15)
@ty
def t_ground(o):
    s = Shell("#EBCB8C", "#B07C46", 91); n = noise(9, 4)
    for a0, c, c2 in ((0.34, "#D9AC66", "#C4914F"), (0.50, "#BE8648", "#A8713A"), (0.66, "#9A6236", "#83502C"), (0.82, "#744628", "#5E3722")): s.put(wave(a0, 0.018, 3, a0 * 9) * AL - 0.012 * n, c, c2, "#7A4C2A", lw=0.005, hgt=0.013, up=0.12)
    d1, d2, ix, P = voro(np.random.default_rng(12), 34, 0.20); f = d2 - d1 + 0.012 * noise(14, 24); m = ss(0.016, 0.006, f) * ss(0.36, 0.44, A / AL) * ss(0.92, 0.80, A / AL); s.c = s.c * (1 - 0.55 * m[..., None]); s.H = s.H - 0.010 * m
    for i, (u, a, _) in enumerate(spots(s.g, 30, 0.08, 0.94, 0.13)): r = 0.012 + 0.008 * (i % 3); s.put(ell(loc(u, a, i), r * 1.4, r), "#F0DDB0" if i % 2 else "#8E6038", None, "#6E4426", lw=0.004)
    s.save("ground", o, 0.05)
@ty
def t_flying(o):
    s = Shell("#FDFEFF", "#A8C8F0", 101, mid="#CFE2FA")
    for j, (n, a0, c, c2) in enumerate(((9, 0.96, "#6E97DC", "#4E78C4"), (9, 0.82, "#8FB3EA", "#6C95DA"), (9, 0.68, "#BAD3F6", "#97B9EC"), (9, 0.54, "#F4F9FF", "#D2E2F8"))[::1]):
        for k in range(n):
            u0 = (k + 0.5 * (j % 2)) / n; p = loc(u0, a0 - 0.10); r = 0.072 if j < 3 else 0.066; d = np.maximum(ell((p[0], p[1] + 0.00), r, 0.155), -(p[1] + 0.30)); s.put(d, c, c2, "#4A6CAE", lw=0.006, hgt=0.014, up=0.05); s.put(np.maximum(np.abs(p[0]) - 0.003, np.abs(p[1] + 0.03) - 0.085), "#FFFFFF" if j != 3 else "#A9C4EA", hgt=0)
    def curl(u, a, r, fl):
        p = loc(u, a); x, y = p[0] * fl, p[1]; an = np.arctan2(y, x); q = np.hypot(x, y); t = (an / (2 * math.pi)) % 1; d = np.minimum.reduce([np.abs(q - r * (t + i) / 2.0) for i in range(3)]) - 0.0080; s.put(np.maximum(d, q - r * 1.0), "#7FA6E4", "#6A92D6", hgt=0.006)
    for k in range(5): curl((k + 0.5) / 5, 0.29, 0.085, (-1) ** k)
    s.save("flying", o, 0.14)
@ty
def t_psychic(o):
    s = Shell("#FFD6E6", "#EE7FAE", 111)
    for k in range(4):
        p = loc(k / 4, 0.50); q = np.hypot(*p)
        for r, c in ((0.165, "#D9488A"), (0.130, "#FFE3EE"), (0.095, "#B2367E"), (0.060, "#FFD26A"), (0.028, "#7A2468")): s.put(q - r, c, None, "#8A2A66" if r > 0.16 else None, lw=0.007, hgt=0.007)
    for k in range(4):
        for a, r in ((0.27, 0.052), (0.73, 0.056)): s.put(star(loc((k + 0.5) / 4, a, 0.2), r, 4, 0.34), "#FFD26A", "#F2A63C", "#A83A74", lw=0.006, up=0.03)
        s.put(circ(loc((k + 0.5) / 4, 0.50), 0.022), "#B2367E"); s.put(star(loc(k / 4, 0.17, 0.4), 0.034, 4, 0.34), "#FFF1C8", None, "#C8508E", lw=0.005); s.put(star(loc(k / 4, 0.86, 0.4), 0.040, 4, 0.34), "#FFF1C8", None, "#C8508E", lw=0.005)
    s.save("psychic", o, 0.14)
@ty
def t_bug(o):
    s = Shell("#E2EE8A", "#9CC23E", 121)
    for a0 in (0.24, 0.42, 0.60, 0.78): s.put(wave(a0, 0.022, 4, 0) * AL * 1.0, "#%s" % {0.24: "C6DC62", 0.42: "A9CB48", 0.60: "8DB63A", 0.78: "6E9A34"}[a0], "#%s" % {0.24: "B2CC50", 0.42: "95BA3C", 0.60: "7AA334", 0.78: "5C842E"}[a0], "#4E6E28", lw=0.006, hgt=0.022, up=0.16)
    for k in range(4):
        u0 = (k + 0.5) / 4
        for a, r in ((0.335, 0.055), (0.515, 0.068), (0.695, 0.058)): 
            p = loc(u0 + (0.0 if a != 0.515 else 0.125), a); s.put(ell(p, r * 1.1, r), "#E8622E", "#C2441E", "#3E4A20", lw=0.011, hgt=0.012, up=0.05); s.put(ell((p[0] + r * .3, p[1] - r * .35), r * .28, r * .18), "#FFC58A", hgt=0)
            s.put(ell(loc(u0 + (0.125 if a != 0.515 else 0.0), a), 0.030, 0.026), "#3E4A20", "#2E3818", hgt=0.008)
    for k in range(4): s.put(circ(loc((k + 0.5) / 4, 0.15), 0.026), "#3E4A20")
    s.save("bug", o, 0.15)
@ty
def t_rock(o):
    s = Shell("#CDBB98", "#97825F", 131); d1, d2, ix, P = voro(np.random.default_rng(21), 46, 0.165); f = d2 - d1; g = np.random.default_rng(3); tone = g.uniform(0.80, 1.16, 60)[ix % 60]; warm = g.uniform(0, 1, 60)[ix % 60][..., None]
    N = g.normal(size=(60, 3))[ix % 60]; tilt = (X3 * N[..., 0] + Y3 * N[..., 1] + Z * N[..., 2]) - (P[ix] * N).sum(-1)
    s.c = (hx("#C2AE88") * (1 - warm) + hx("#A39A8C") * warm) * (tone + 1.0 * tilt + 0.06 * noise(4, 18))[..., None]; e = ss(0.020, 0.008, f)[..., None]; s.c = s.c * (1 - e) + hx("#5A4A38") * e; s.H = 0.024 * ss(0.0, 0.055, f); b = (ss(0.020, 0.026, f) * ss(0.044, 0.034, f))[..., None]; s.c = s.c * (1 + 0.20 * b)
    s.save("rock", o, 0.04)
@ty
def t_ghost(o):
    for n, lid in (("ghost", 1.0), ("ghost_half", 0.5), ("ghost_shut", 0.0)): ghost(o, n, lid)   # (its eyes close now and then)
def ghost(o, name, lid):
    s = Shell("#8E78C8", "#3C2E6C", 141, mid="#6450A0")
    s.put(tongues(7, 0.80, 0.42, 14, sway=0.75, fat=0.70), "#A997E4", "#6E58B4", "#2E2258", lw=0.008, hgt=0.010, up=0.20, a=0.92); s.put(tongues(7, 0.94, 0.38, 17, sway=0.8, fat=0.60), "#E3DAFF", "#A48CE0", "#6E58B4", lw=0.006, up=0.20, a=0.9)
    for k in range(3):
        u0 = (k + 0.5) / 3
        for sg in (-1, 1): 
            p = loc(u0 + sg * 0.043, 0.30, -sg * 0.42); d = np.maximum(ell(p, 0.052, 0.040), p[1] - 0.012) if lid else np.maximum(np.abs(ell(p, 0.050, 0.030)) - 0.0035, p[1])
            if 0 < lid < 1: d = np.maximum(d, p[1] + 0.012)
            if not lid: s.put(d, "#241A48", hgt=0); continue
            s.put(d, "#FFE07A", "#FF9E5E", "#241A48", lw=0.012, hgt=0.006, up=0.03); s.put(ell((p[0], p[1] + 0.008), 0.010, 0.020), "#3A1E48", hgt=0)
        s.put(circ(loc(u0 + 1 / 6, 0.25), 0.030), "#C8B8F6", "#A48CE0", "#2E2258", lw=0.006); s.put(circ(loc(u0 + 1 / 6 + 0.03, 0.17), 0.016), "#C8B8F6"); s.put(circ(loc(u0 + 1 / 6 - 0.035, 0.43), 0.020), "#C8B8F6")
    s.save(name, o)
@ty
def t_dragon(o):
    s = Shell("#6E8CEB", "#3A3F9C", 151); rows = 9
    for j in range(rows, -1, -1):
        a0 = 0.06 + j * 0.095; n = 11
        for k in range(n):
            u0 = (k + 0.5 * (j % 2)) / n; z0, r0 = S.zr(at(min(0.97, a0 + 0.02))); hw = 2 * math.pi * r0 / n * 0.60; p = loc(u0, a0); d = np.maximum(ell((p[0], p[1] + 0.005), hw, 0.105), 0.0 * p[0] - 9); m = j / rows
            gold = j in (4,); c, c2 = (("#FFD268", "#E8A038") if gold else (("#8FB0F8", "#5C76DE") if m < 0.40 else ("#6C7CE2", "#4650B8") if m < 0.7 else ("#5458BC", "#383A90"))); s.put(d, c, c2, "#262A6A", lw=0.007, hgt=0.016, up=0.045)
    s.save("dragon", o, 0.16)
@ty
def t_dark(o):
    s = Shell("#5E5868", "#26222E", 161, mid="#403A4A"); z = lambda a0, am, n, ph: ((a0 + am * (2 * ((U * n + ph) % 1) - 1)) - A / AL) * 0.6
    s.put(z(0.72, 0.075, 8, 0.0), "#231F2C", "#15121C", "#8A7E98", lw=0.007, hgt=0.014); s.put(-z(0.155, 0.045, 8, 0.4), "#231F2C", "#15121C", "#8A7E98", lw=0.007, hgt=0.014)
    for k in range(3):
        p = loc((k + 0.5) / 3, 0.455, 0.5); d = np.maximum(circ(p, 0.128), -circ((p[0] - 0.052, p[1] - 0.026), 0.104)); s.put(d, "#E8433C", "#B4242C", "#17121C", lw=0.012, hgt=0.014, up=0.03)
        for du, da, r in ((0.165, 0.38, 0.030), (0.150, 0.52, 0.020), (0.0, 0.83, 0.034)): s.put(star(loc((k + 0.5) / 3 + du, da, 0.3), r, 4, 0.34), "#F2D27A", None, "#17121C", lw=0.006)
    s.save("dark", o)
@ty
def t_steel(o):
    s = Shell("#E6ECF2", "#8E9AAA", 171); st = noise(5, 3); s.c = s.c * (1 + 0.05 * np.sin(A * 260 + st))[..., None]
    for a0, wd, c, c2 in ((0.50, 0.075, "#5E7084", "#4A5A6E"), (0.17, 0.016, "#6E8094", "#5A6A7E"), (0.83, 0.022, "#5E7084", "#4A5A6E")):
        d = np.abs(A / AL - a0) * AL - wd * AL; s.put(d, c, c2, "#33404E", lw=0.007, hgt=0.020, up=0.03); s.put(np.abs(d + 0.012) - 0.003, "#AEBECC", hgt=0)
    for k in range(6):
        p = loc((k + 0.5) / 6, 0.50); d = poly(p, [(0.066 * math.cos(i * math.pi / 3), 0.066 * math.sin(i * math.pi / 3)) for i in range(6)]); s.put(d, "#F3F7FA", "#B8C6D2", "#33404E", lw=0.009, hgt=0.020, up=0.03); s.put(circ(p, 0.027), "#4E6074", "#3C4C5E", hgt=-0.012)
        x = np.abs((U - k / 6 + 0.5) % 1 - 0.5) * 2 * math.pi * R; q = A / AL; s.put(np.where((q > 0.186) & (q < 0.425) | (q > 0.575) & (q < 0.808), x - 0.0045, 1), "#5A6878", hgt=-0.008)
        for a in (0.225, 0.385, 0.615, 0.770):
            for sg in (-1, 1): z0, r0 = S.zr(at(a)); s.put(circ(loc(k / 6 + sg * 0.034 / (2 * math.pi * r0), a), 0.0135), "#F6FAFC", "#A9B7C4", "#4A5866", lw=0.004, hgt=0.012, up=0.012)
    s.save("steel", o, 0.26)
def mask(o):
    q = A / AL; mid = 0.515 + 0.050 * np.sin(U * 2 * math.pi + 0.8) + 0.010 * np.sin(U * 2 * math.pi * 6); d = np.abs(q - mid) * AL - 0.118 * AL
    band = np.clip(0.5 - d / 0.08, 0, 1); ck = np.zeros((h, w)); od = np.zeros((h, w)); rg = np.array([S.ring(x) for x in U[0]]); WID = 0.040
    def add(d, v): nonlocal ck, od; p = np.clip(1 - d / WID, 0, 1); od = np.where(p >= ck, v, od); ck = np.maximum(ck, p)
    n = 4000; xs = (np.arange(n) + 0.5) / n                                                        # true distances to the lines, as points on the shell
    def line(us, tt, vv):
        z = np.interp(tt, ts, zz); r = np.interp(tt, ts, rr); px, py = np.sin(us * 2 * math.pi) * r, np.cos(us * 2 * math.pi) * r; best = np.full((h, w), 9.0); val = np.zeros((h, w))
        for i in range(len(us)):
            y0, y1 = max(0, int((tt[i] / math.pi - 0.05) * h)), min(h, int((tt[i] / math.pi + 0.05) * h) + 1); sl = slice(y0, y1); dd = np.sqrt((X3[sl] - px[i]) ** 2 + (Y3[sl] - py[i]) ** 2 + (Z[sl] - z[i]) ** 2); m = dd < best[sl]; best[sl] = np.where(m, dd, best[sl]); val[sl] = np.where(m, vv[i], val[sl])
        add(best, val)
    line(xs, np.array([S.ring(x) for x in xs]), np.clip(1.0 - 1.15 * np.abs(xs - 0.5), 0.45, 1.0))
    for low in (0, 1):
        for k in range(S.LOWS if low else S.TOPS):
            t0 = S.ring(S.side(k, math.pi * 0.455, low)); tt = np.linspace(t0, math.pi * (0.985 if low else 0.015), 1200); line(np.array([S.side(k, t, low) for t in tt]) % 1, tt, np.clip(0.86 - 1.3 * np.abs(tt - t0) / math.pi, 0.12, 1))
    Image.fromarray((np.clip(np.stack([band, od, ck], -1), 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(o, "egg_mask_eg1.png"), optimize=True)
if __name__ == "__main__":
    o = sys.argv[1]; os.makedirs(o, exist_ok=True); only = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    for k, f in TYPES.items():
        if not only or k in only: f(o)
    if not only or "mask" in only: mask(o)
