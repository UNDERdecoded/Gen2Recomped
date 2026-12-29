# Copyright (c) 2026 Cedric. All rights reserved.
# Source-available under the Gen2Recomped License (see LICENSE.md).
#
# COLOSSEUM: HEART OF ORRE CINEMATICS (cptrail7): ORIGINAL SYNTHESIZED SOUND EFFECTS for the cutscenes' visible actions
# (the post-credits montage's hunters / craft / capture devices / legendaries, the chases, the Brightvein mine cinematics).
# USER 2026-12-27: "Now go through making more sounds for our animations and cutscenes and fit them to the animations
# effects etc like gunshots, explosions, and more". Nothing here is recorded, sampled or taken from a disc or a sound
# library: every sample is computed from oscillators and seeded noise below (numpy only).
#   python tools/colosseum_plus/assets/make_cine_sfx_cptrail7.py [outdir]
# Writes (default src/colosseum/plus/data/sfx/) one small mono 16-bit 22050 Hz WAV per effect: cp7_<name>.wav.
# The game plays them through src/colosseum/plus/intro/CpcSfx7.lua (CpcFx5 events -> effect, at the game's SFX volume).
# render(name, rate) is also imported by the trailer kit's mixer so the trailers use the very same designs at 48 kHz.
# Original code. -- cptrail7
import os, sys, wave
import numpy as np

RATE = 22050


class _G:  # one effect's generator context (rate + a seeded noise stream: the same file every run)
    def __init__(self, name, rate):
        self.sr = rate
        self.rng = np.random.default_rng(abs(hash_name(name)) % (2 ** 31))

    def t(self, d): return np.arange(int(d * self.sr)) / self.sr
    def noise(self, n): return self.rng.standard_normal(n)

    def lp(self, x, fc):  # one-pole low-pass run twice (12 dB/oct), vectorised by blocks via lfilter-free recursion
        a = np.exp(-2 * np.pi * fc / self.sr)
        y = _onepole(x, a); return _onepole(y, a)

    def hp(self, x, fc): return x - self.lp(x, fc)
    def bp(self, x, lo, hi): return self.lp(self.hp(x, lo), hi)

    def sweep(self, f0, f1, d, curve=4.0):  # exponential glide f0 -> f1
        x = self.t(d); u = x / max(d, 1e-9)
        f = f1 + (f0 - f1) * np.exp(-u * curve)
        return np.sin(2 * np.pi * np.cumsum(f) / self.sr)

    def tone(self, fcurve):
        return np.sin(2 * np.pi * np.cumsum(fcurve) / self.sr)


def hash_name(s):
    h = 2166136261
    for ch in s.encode():
        h = ((h ^ ch) * 16777619) & 0xFFFFFFFF
    return h


def _onepole(x, a):
    # y[n] = (1-a) x[n] + a y[n-1]; exact closed form per block (no python loop over samples)
    x = np.asarray(x, np.float64)
    y = np.empty_like(x)
    a = min(max(a, 1e-6), 0.999999)
    blk = int(max(8, min(4096, 300.0 / -np.log(a))))  # a^-blk stays < e^300 (no overflow in the scaled sum)
    prev = 0.0
    kk = np.arange(blk, dtype=np.float64)
    sc_full = a ** (-kk)
    pw = a ** (kk + 1)
    for i in range(0, len(x), blk):
        xb = x[i:i + blk] * (1 - a)
        n = len(xb)
        # y_k = sum_{j<=k} a^(k-j) xb_j + a^(k+1) prev  -> a scaled cumulative sum per block
        sc = sc_full[:n]
        yb = np.cumsum(xb * sc) / sc + pw[:n] * prev
        y[i:i + n] = yb
        prev = yb[-1]
    return y


def env(x, a, d):  # attack (s) then exponential decay rate d (1/s)
    return np.clip(x / max(a, 1e-4), 0, 1) * np.exp(-np.maximum(0, x - a) * d)


# ---- the effects: each returns a mono float array (peak normalised later) -----------------------------------------------
def fx_laser(g):  # a blaster bolt: a bright downward chirp + a short hiss
    x = g.t(0.24)
    s = (g.sweep(2700, 280, 0.24, 5.5) * 0.7 + g.sweep(4000, 520, 0.24, 7.0) * 0.3) * env(x, 0.003, 13)
    return s + g.bp(g.noise(len(x)), 2500, 7000) * env(x, 0.001, 70) * 0.4


def fx_volley(g):  # three blaster bolts in a burst
    one = fx_laser(g); gap = int(0.1 * g.sr)
    s = np.zeros(gap * 2 + len(one))
    for k in range(3):
        s[k * gap:k * gap + len(one)] += one * (1 - 0.15 * k)
    return s


def fx_cannon(g):  # a heavy energy cannon: thump + buzzing beam + tail
    x = g.t(1.1)
    th = g.tone(55 * (1 + 1.6 * np.exp(-x * 28))) * env(x, 0.004, 6) * 1.2
    buzz = sum(np.sign(np.sin(2 * np.pi * f * x)) * a for f, a in ((62, 0.4), (93, 0.2), (125, 0.15)))
    buzz = g.lp(buzz * (0.8 + 0.2 * np.sin(2 * np.pi * 29 * x)), 1600) * env(x, 0.01, 3.2)
    beam = g.sweep(1700, 280, 1.1, 2.2) * 0.25 * env(x, 0.005, 4) + g.bp(g.noise(len(x)), 1500, 6000) * env(x, 0.003, 9) * 0.3
    return th + buzz + beam


def fx_charge(g):  # a rising capacitor whine
    x = g.t(0.9); u = x / 0.9
    f = 180 + 1500 * u ** 1.6
    s = g.tone(f) * (0.3 + 0.7 * u) + 0.4 * g.tone(f * 1.5) * u + g.bp(g.noise(len(x)), 3000, 8000) * u ** 2 * 0.25
    return s * np.minimum(1, (1 - u) * 25)


def fx_missile(g):  # launch pop + rocket hiss + whine
    x = g.t(1.0)
    pop = g.lp(g.noise(len(x)), 500) * env(x, 0.002, 30) * 1.5 + np.sin(2 * np.pi * 90 * x) * env(x, 0.002, 20)
    hiss = g.bp(g.noise(len(x)), 1200, 6000) * env(x, 0.05, 2.4) * 0.8
    whine = g.tone(500 + 700 * (1 - np.exp(-x * 3))) * 0.15 * env(x, 0.03, 2.6)
    return pop + hiss + whine


def fx_netgun(g):  # pneumatic thunk + the net's mesh fluttering open
    x = g.t(0.65)
    th = g.lp(g.noise(len(x)), 700) * env(x, 0.002, 35) * 1.4 + g.tone(120 * (1 + np.exp(-x * 40))) * env(x, 0.002, 22) * 0.6
    flut = g.bp(g.noise(len(x)), 800, 4000) * (0.5 + 0.5 * np.sin(2 * np.pi * 34 * x)) * env(x, 0.06, 6) * 0.45
    return th + flut


def fx_harpoon(g):  # a crossbow twang + the cable zipping out
    x = g.t(0.6)
    tw = g.tone(180 * (1 + 0.3 * np.exp(-x * 20))) * env(x, 0.002, 9) * 0.6 + g.tone(540) * env(x, 0.002, 18) * 0.25
    zip_ = g.bp(g.noise(len(x)), 2000, 7000) * env(x, 0.01, 5) * (0.6 + 0.4 * np.sin(2 * np.pi * 90 * x)) * 0.4
    return tw + zip_


def fx_torpedo(g):  # a muffled launch + bubbles
    x = g.t(0.95)
    th = g.lp(g.noise(len(x)), 300) * env(x, 0.004, 9) * 1.4
    bub = np.zeros(len(x))
    for k in range(14):
        t0 = 0.05 + k * 0.055 + g.rng.random() * 0.03; i0 = int(t0 * g.sr)
        if i0 >= len(x): break
        u = x[: len(x) - i0]
        f = 300 + 500 * g.rng.random()
        bub[i0:] += np.sin(2 * np.pi * np.cumsum(f * (1 + 2.5 * u)) / g.sr) * np.exp(-u * 40) * 0.3
    return th + bub


def fx_pulse(g):  # a sonic pulse: a wobbling low ring
    x = g.t(0.65)
    return g.tone(140 + 60 * np.sin(2 * np.pi * 16 * x)) * env(x, 0.01, 5) + g.tone(280) * env(x, 0.005, 9) * 0.3


def fx_darkshot(g):  # a dark energy bolt: low growling sweep + grit
    x = g.t(0.65)
    s = g.sweep(600, 70, 0.65, 3.5) * env(x, 0.004, 4.5) * 0.8
    return s + g.lp(g.noise(len(x)) * np.sign(np.sin(2 * np.pi * 47 * x)), 1800) * env(x, 0.003, 7) * 0.4


def fx_impact(g):  # an energy hit: a crack + a short body
    x = g.t(0.45)
    return g.hp(g.noise(len(x)), 1500) * env(x, 0.001, 40) * 0.9 + g.tone(160 * (1 + np.exp(-x * 30))) * env(x, 0.002, 14) * 0.7


def fx_impact_heavy(g):  # a heavy hit: thump + crunch
    x = g.t(0.75)
    th = g.tone(48 * (1 + 2 * np.exp(-x * 25))) * env(x, 0.003, 7) * 1.2
    cr = g.bp(g.noise(len(x)), 400, 3500) * env(x, 0.002, 16) * 0.7
    return th + cr


def _boom(g, d, low, crack):
    x = g.t(d)
    body = g.lp(g.noise(len(x)), low) * env(x, 0.012, 3.2 / d) * 1.6
    sub = g.tone(38 * (1 + 1.5 * np.exp(-x * 9))) * env(x, 0.01, 2.8 / d) * 0.9
    cr = g.bp(g.noise(len(x)), 900, 5000) * env(x, 0.008, 18) * crack
    rumble = g.lp(g.noise(len(x)), 120) * env(x, 0.08, 1.8 / d) * 1.2
    return body + sub + cr + rumble


def fx_explode_small(g): return _boom(g, 1.2, 900, 0.5)
def fx_explode_big(g): return _boom(g, 2.0, 650, 0.6)


def fx_debris(g):  # rock / metal bits pattering down
    x = g.t(1.3); s = np.zeros(len(x))
    for _ in range(26):
        t0 = (g.rng.random() ** 1.6) * 1.15; i0 = int(t0 * g.sr)
        n = min(len(x) - i0, int(0.06 * g.sr)); u = np.arange(n) / g.sr
        f = 900 + 2600 * g.rng.random()
        s[i0:i0 + n] += (np.sin(2 * np.pi * f * u) * 0.5 + g.noise(n) * 0.5) * np.exp(-u * (60 + 40 * g.rng.random())) * (1 - t0 / 1.4) * 0.5
    return g.hp(s, 300)


def fx_rumble(g):  # a deep ground rumble
    x = g.t(2.0)
    return g.lp(g.noise(len(x)), 90) * 3.0 * np.sin(np.pi * np.clip(x / 2.0, 0, 1)) ** 0.7 + g.lp(g.noise(len(x)), 300) * 0.3 * env(x, 0.2, 1.5)


def fx_spark(g):  # an electric crackle
    x = g.t(0.4); s = np.zeros(len(x))
    for _ in range(18):
        i0 = int(g.rng.random() * 0.33 * g.sr); n = int(0.012 * g.sr)
        s[i0:i0 + n] += g.noise(n) * np.exp(-np.arange(n) / g.sr * 300)
    return g.hp(s, 2000) * 0.9 + g.tone(np.full(len(x), 120.0)) * env(x, 0.002, 12) * 0.12


def fx_snap(g):  # a tether snapping: a whip crack + a recoiling twang
    x = g.t(0.45)
    return g.hp(g.noise(len(x)), 2500) * env(x, 0.0008, 90) * 1.1 + g.tone(220 * (1 + 0.5 * np.exp(-x * 25))) * env(x, 0.003, 10) * 0.45


def fx_thunder(g):  # a near strike: crack + rolling body
    x = g.t(2.2)
    cr = g.hp(g.noise(len(x)), 1800) * env(x, 0.001, 30) * 0.9
    roll = g.lp(g.noise(len(x)), 220) * (env(x, 0.05, 1.8) + 0.5 * env(np.maximum(0, x - 0.45), 0.05, 2.5) * (x > 0.45)) * 2.0
    return cr + roll


def fx_lattice(g):  # the stasis cage forming: rising shimmer + glassy ping
    x = g.t(1.0); u = x / 1.0
    sh = sum(g.tone(np.full(len(x), f) * (1 + 0.4 * u)) * a for f, a in ((660, 0.25), (990, 0.2), (1485, 0.15), (2230, 0.1)))
    trem = 0.6 + 0.4 * np.sin(2 * np.pi * (8 + 18 * u) * x)
    return sh * trem * np.clip(u / 0.7, 0, 1) * np.minimum(1, (1 - u) * 12) + g.hp(g.noise(len(x)), 5000) * u ** 3 * 0.15


def fx_net_drop(g):  # a net dropping: a whoosh + mesh rattle on landing
    x = g.t(0.8)
    wh = g.bp(g.noise(len(x)), 400, 2500) * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) * 0.6
    land = g.bp(g.noise(len(x)), 1000, 5000) * env(np.maximum(0, x - 0.45), 0.004, 14) * (x > 0.45) * 0.7
    return wh + land


def fx_tether_lock(g):  # energy tethers locking on: zips converging + a hum
    x = g.t(0.85)
    s = np.zeros(len(x))
    for k in range(3):
        i0 = int(k * 0.07 * g.sr); n = int(0.3 * g.sr)
        s[i0:i0 + n] += g.sweep(2600 + 300 * k, 600, 0.3, 4) * np.exp(-np.arange(n) / g.sr * 10) * 0.35
    hum = g.tone(np.full(len(x), 110.0)) * 0.3 * env(np.maximum(0, x - 0.2), 0.05, 3) + g.tone(np.full(len(x), 220.0)) * 0.12 * env(np.maximum(0, x - 0.2), 0.05, 3)
    return s + hum


def fx_pod_close(g):  # a capture pod closing: hydraulic hiss + heavy clunk + lock
    x = g.t(1.0)
    hiss = g.bp(g.noise(len(x)), 1500, 7000) * np.clip(x / 0.5, 0, 1) * (x < 0.6) * 0.35
    cl = g.lp(g.noise(len(x)), 900) * env(np.maximum(0, x - 0.6), 0.002, 22) * (x > 0.6) * 1.3 + g.tone(np.full(len(x), 70.0)) * env(np.maximum(0, x - 0.6), 0.003, 9) * (x > 0.6) * 0.8
    lock = g.hp(g.noise(len(x)), 3000) * env(np.maximum(0, x - 0.78), 0.001, 80) * (x > 0.78) * 0.5
    return hiss + cl + lock


def fx_freeze(g):  # ice crystals growing: crackles + a cold sweep
    x = g.t(1.1); s = np.zeros(len(x))
    for _ in range(40):
        t0 = g.rng.random() * 0.95; i0 = int(t0 * g.sr); n = int(0.02 * g.sr)
        f = 2500 + 4000 * g.rng.random()
        s[i0:i0 + n] += np.sin(2 * np.pi * f * np.arange(n) / g.sr) * np.exp(-np.arange(n) / g.sr * 220) * 0.35
    sweep = g.sweep(400, 2400, 1.1, 1.5) * 0.12 * np.sin(np.pi * x / 1.1)
    return s + sweep + g.hp(g.noise(len(x)), 6000) * 0.08 * np.sin(np.pi * x / 1.1)


def fx_shatter(g):  # glass / lattice bursting into shards
    x = g.t(0.95)
    burst = g.hp(g.noise(len(x)), 2500) * env(x, 0.001, 9) * 0.8
    tink = np.zeros(len(x))
    for _ in range(22):
        t0 = 0.02 + g.rng.random() ** 1.3 * 0.85; i0 = int(t0 * g.sr); n = min(len(x) - i0, int(0.08 * g.sr))
        f = 2800 + 4500 * g.rng.random()
        tink[i0:i0 + n] += np.sin(2 * np.pi * f * np.arange(n) / g.sr) * np.exp(-np.arange(n) / g.sr * 50) * 0.3
    return burst + tink + g.lp(g.noise(len(x)), 400) * env(x, 0.002, 20) * 0.6


def fx_capture_lock(g):  # the device locks: a hard click + a bright rising sting
    x = g.t(0.95)
    click = g.hp(g.noise(len(x)), 2000) * env(x, 0.0005, 160) * 1.0 + g.tone(np.full(len(x), 900.0)) * env(x, 0.001, 60) * 0.4
    st = sum(g.tone(np.full(len(x), f)) * a for f, a in ((1046.5, 0.22), (1568.0, 0.18), (2093.0, 0.12))) * env(np.maximum(0, x - 0.05), 0.02, 4) * (x > 0.05)
    return click + st


def fx_winch(g):  # the tractor column lifting: a rising hum with a slow wobble
    x = g.t(1.5); u = x / 1.5
    f = 70 + 90 * u
    s = g.tone(f) * 0.5 + g.tone(f * 2.01) * 0.25 + g.tone(f * 3.0) * 0.1
    return s * (0.7 + 0.3 * np.sin(2 * np.pi * 5 * x)) * np.clip(u / 0.2, 0, 1) * np.minimum(1, (1 - u) * 6) + g.bp(g.noise(len(x)), 800, 3000) * 0.1 * u


def fx_beam_hum(g):  # a drone's scanning beam
    x = g.t(1.0); u = x
    s = g.tone(np.full(len(x), 180.0) + 20 * np.sin(2 * np.pi * 3 * x)) * 0.4 + g.tone(np.full(len(x), 362.0)) * 0.2
    return s * np.clip(u / 0.1, 0, 1) * np.minimum(1, (1 - u) * 8) + g.bp(g.noise(len(x)), 2000, 5000) * 0.06


def fx_thud(g):  # a heavy body falling to the ground
    x = g.t(0.65)
    return g.tone(42 * (1 + 1.2 * np.exp(-x * 20))) * env(x, 0.004, 8) * 1.2 + g.lp(g.noise(len(x)), 600) * env(x, 0.003, 18) * 0.8 + g.bp(g.noise(len(x)), 300, 1500) * env(np.maximum(0, x - 0.08), 0.05, 6) * 0.25


def fx_whoosh(g):  # a fast body move / lunge
    x = g.t(0.55); u = x / 0.55
    s = np.zeros(len(x)); nz = g.noise(len(x))
    lo = g.bp(nz, 250, 1200); hi = g.bp(nz, 1200, 4500)
    mix = lo * (1 - u) + hi * u * 0.6
    return mix * np.sin(np.pi * u) ** 1.5


def fx_roar(g):  # a creature's roar: a growling formant voice (pulse train through three resonances) + breath
    x = g.t(1.3); u = x / 1.3
    f0 = 85 + 45 * np.sin(np.pi * u) + 8 * np.sin(2 * np.pi * 7 * x)
    ph = np.cumsum(f0) / g.sr
    src = (ph % 1.0) * 2 - 1 + 0.25 * g.noise(len(x))
    voice = g.bp(src, 300, 900) * 1.0 + g.bp(src, 900, 1700) * 0.6 + g.bp(src, 2200, 3200) * 0.25
    breath = g.bp(g.noise(len(x)), 600, 3000) * 0.35
    shape = np.clip(u / 0.15, 0, 1) * np.minimum(1, (1 - u) * 4)
    return (voice + breath) * shape * (0.8 + 0.2 * np.sin(2 * np.pi * 23 * x))


def fx_psy_burst(g):  # a psychic burst: a bending tone cluster + a soft blast
    x = g.t(0.95)
    cl = sum(g.tone(f * (1 + 0.08 * np.sin(2 * np.pi * 6 * x))) * a for f, a in ((330, 0.3), (415, 0.25), (495, 0.2), (660, 0.12)))
    return cl * env(x, 0.01, 3.5) + g.lp(g.noise(len(x)), 500) * env(x, 0.005, 10) * 0.7 + g.sweep(200, 1200, 0.95, 2) * 0.1 * env(x, 0.05, 3)


def fx_flap(g):  # one wing downstroke
    x = g.t(0.32)
    return g.bp(g.noise(len(x)), 150, 1100) * np.sin(np.pi * np.clip(x / 0.18, 0, 1)) ** 2 * (x < 0.18) * 0.9 + g.lp(g.noise(len(x)), 200) * env(x, 0.02, 15) * 0.4


def fx_land(g):  # a touchdown on rock / ground
    x = g.t(0.45)
    return g.tone(60 * (1 + np.exp(-x * 30))) * env(x, 0.003, 12) * 0.8 + g.bp(g.noise(len(x)), 400, 3000) * env(x, 0.002, 25) * 0.6


def fx_press_slam(g):  # a hydraulic press slamming + a steam release
    x = g.t(1.1)
    sl = g.lp(g.noise(len(x)), 1200) * env(x, 0.001, 20) * 1.4 + g.tone(55 * (1 + np.exp(-x * 30))) * env(x, 0.002, 8) * 0.9
    ring = g.tone(np.full(len(x), 410.0)) * env(x, 0.002, 6) * 0.15 + g.tone(np.full(len(x), 977.0)) * env(x, 0.002, 9) * 0.08
    st = g.bp(g.noise(len(x)), 2500, 8000) * env(np.maximum(0, x - 0.15), 0.05, 3.5) * (x > 0.15) * 0.35
    return sl + ring + st


def fx_steam(g):  # a steam vent hiss
    x = g.t(0.9)
    return g.bp(g.noise(len(x)), 2000, 8000) * np.clip(x / 0.05, 0, 1) * np.minimum(1, (0.9 - x) * 5) * 0.6


def fx_rockfall(g):  # a rock crashing down + grit
    x = g.t(0.85)
    return g.lp(g.noise(len(x)), 700) * env(x, 0.002, 12) * 1.3 + g.tone(50 * (1 + np.exp(-x * 25))) * env(x, 0.003, 9) * 0.7 + fx_debris(g)[: len(x)] * 0.5


def fx_cart(g):  # an ore cart lurching off: a metal clank + wheel screech
    x = g.t(1.0)
    cl = g.lp(g.noise(len(x)), 1500) * env(x, 0.002, 25) * 1.0
    scr = g.bp(g.tone(1800 + 300 * np.sin(2 * np.pi * 9 * x)) + 0.3 * g.noise(len(x)), 1400, 3200) * env(np.maximum(0, x - 0.1), 0.05, 3) * (x > 0.1) * 0.25
    roll = g.lp(g.noise(len(x)), 180) * np.clip(x / 0.3, 0, 1) * np.minimum(1, (1 - x) * 4) * 0.8
    return cl + scr + roll


EFFECTS = {k[3:]: v for k, v in sorted(globals().items()) if k.startswith("fx_") and callable(v)}
PEAK = {"rumble": 0.55, "winch": 0.6, "beam_hum": 0.45, "steam": 0.5, "debris": 0.6, "flap": 0.6, "whoosh": 0.65}


def render(name, rate=RATE):
    """one effect as a mono float64 array at `rate`, peak-normalised (0.9, or PEAK[name]), 3 ms fade-in / 10 ms fade-out"""
    g = _G(name, rate)
    s = np.asarray(EFFECTS[name](g), np.float64)
    s = s - np.mean(s)
    pk = np.max(np.abs(s)) or 1.0
    s = s / pk * PEAK.get(name, 0.9)
    a, b = int(0.003 * rate), int(0.01 * rate)
    s[:a] *= np.linspace(0, 1, a); s[-b:] *= np.linspace(1, 0, b)
    return s


def write_wav(path, s, rate=RATE):
    pcm = (np.clip(s, -1, 1) * 32767).astype("<i2")
    w = wave.open(path, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(pcm.tobytes()); w.close()


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "..", "src", "colosseum", "plus", "data", "sfx")
    out = os.path.abspath(out)
    os.makedirs(out, exist_ok=True)
    tot = 0
    for name in EFFECTS:
        p = os.path.join(out, "cp7_%s.wav" % name)
        write_wav(p, render(name))
        tot += os.path.getsize(p)
    print("cptrail7: wrote %d effects to %s (%.1f KB)" % (len(EFFECTS), out, tot / 1024))


if __name__ == "__main__":
    main()
