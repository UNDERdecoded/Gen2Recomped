# COLOSSEUM+ asset library (EG1, 2026-12-31; user: "Make the eggs look like the element type of the pokemon inside it ... make the
# player walk around holding the egg"): ORIGINAL (no disc data, no game art). Outline and crack lines = egg_shape_eg1.py; the shells'
# pictures = make_egg_textures_eg1.py (plus/egg/EggLook puts one on at run time; the small picture in here is a stand-in).
#   lib_egg_eg1         one egg, 1 unit high, origin = its middle, front -Y
#   lib_egg_shards_eg1  the same egg in 11 pieces cut along the painted cracks: materials oNN (the shell) and iNN (its inside)
#   blender.exe -b --factory-startup --python make_library_models_eg1.py -- <outdir> [name,...]
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, _h3)
import egg_shape_eg1 as S
_s3 = open(os.path.join(_h3, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s3.split("def shell(", 1)[0])
_RUN = _RUN.replace("make_library_models_fos1.py", "make_library_models_eg1.py").replace("library_fos1_manifest", "library_eg1_manifest")
MODELS.clear()


def pic(name, n=8):
    img = bpy.data.images.new(name, n * 2, n, alpha=False); img.pixels = [v for i in range(n * n * 2) for v in (0.96, 0.92, 0.82, 1.0)]; img.pack(); return img


def P(u, t, k=1.0):
    z, r = S.zr(t); a = (u - 0.5) * tau; return Vector((math.sin(a) * r * k, -math.cos(a) * r * k, z * k))


def patch(B, F, nu, nv, mi, col, flip=False):
    """a piece of the shell: F(i / nu, j / nv) -> (u, t, k); its picture place = (u, t)"""
    G = [[F(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)]; V = {}
    for i in range(nu):
        for j in range(nv):
            q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; q = q[::-1] if flip else q; vs, us = [], []
            for a, b in q:
                u, t, k = G[a][b]; p = P(u, t, k); key = (round(p.x, 5), round(p.y, 5), round(p.z, 5))
                if key not in V: V[key] = B.bm.verts.new(p)
                if V[key] in vs: continue
                vs.append(V[key]); us.append((u, 1 - t / math.pi))
            if len(vs) < 3: continue
            f = B.bm.faces.new(vs); f.smooth = True; f.material_index = mi; B.facecol[f] = col
            for l, uv in zip(f.loops, us): l[B.uv].uv = uv


@model
def lib_egg_eg1():
    B = Builder(); mi = B.mat(material("egg_shell", pic("egg_shell")))
    patch(B, lambda a, b: (a, math.pi * b, 1.0), 32, 20, mi, WHITE); B.finish("lib_egg_eg1", ao=0.0, top=0.0, bounce=0.38, sun=(0, 0, -1))


@model
def lib_egg_shards_eg1():
    B = Builder(); im = pic("egg_shell"); n = 0
    for low in (False, True):
        N = S.LOWS if low else S.TOPS; end = math.pi if low else 0.0
        for k in range(N):
            def F(a, b, r=1.0):
                um = S.side(k, S.ring(k / N), low) + a / N                 # the crack ring here, then up (down) between two side cracks
                t0 = S.ring(um); t = t0 + (end - t0) * b; return (S.side(k, t, low) * (1 - a) + (S.side(k + 1, t, low)) * a, t, r)
            o = B.mat(material("o%02d" % n, im)); i = B.mat(material("i%02d" % n, im)); n += 1
            patch(B, lambda a, b: F(a, b, 1.0), 10, 8, o, WHITE); patch(B, lambda a, b: F(a, b, 0.955), 10, 8, i, WHITE, flip=True)
    B.finish("lib_egg_shards_eg1", ao=0.0, top=0.0, bounce=0.38, sun=(0, 0, -1))


exec(_RUN)
