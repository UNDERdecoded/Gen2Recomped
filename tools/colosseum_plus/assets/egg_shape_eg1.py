# EG1: the egg's outline and its crack lines, shared by make_egg_textures_eg1.py (paint) and make_library_models_eg1.py (mesh, shell
# pieces). Units: the egg's own height = 1. t = 0 at the top .. pi at the bottom; u = 0..1 round it (0.5 = its front).
import math
TOPS, LOWS = 6, 5
def zr(t): return 0.5 * math.cos(t), 0.400 * math.sin(t) * (1 - 0.155 * math.cos(t) - 0.03 * math.cos(2 * t))
def tri(x): x = x % 1; return 4 * abs(x - 0.5) - 1
def ring(u):   # the crack round it: t of the line at u
    return math.pi * (0.455 + 0.050 * tri(u * 11 + 0.2) + 0.022 * tri(u * 4 + 0.6))
def side(k, t, low):  # u of the k-th crack running up (low = down) from the ring
    n = LOWS if low else TOPS
    return (k + (0.35 if low else 0.10)) / n + 0.030 * tri(t * 1.7 + (k % (LOWS if low else TOPS)) * 0.37) + 0.008 * tri(t * 5.3 + (k % (LOWS if low else TOPS)) * 0.71)
