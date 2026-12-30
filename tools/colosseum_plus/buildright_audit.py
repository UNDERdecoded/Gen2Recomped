"""COLOSSEUM+ BUILD-RIGHT audit - one command (polishwrap1, 2026-12-22; doc COLOSSEUM_PLUS.md section 38).

Runs the real app (tools/colosseum_plus/buildright, the repo's main.lua) on YOUR save dir (it must already hold the
Colosseum cache - copy a shared_cache<N>/colosseum there - and a COLOSSEUM+ slot), audits the rooms and grades them
against the build-right bar:

  scan     every person / trainer / find / prop / obstacle / door on the live collision: FLOOR, WALL (static walls only),
           PROP, WATER, REACH (a play gate - puzzle gate, STRENGTH boulder, mound, HM rock - open = GATED, not a hit)
  density  the density standard (doc 22) per room class: walk, near, landmarks (+ shape: compactness for caves, doc 23)
  sweep    the sweep audit (doc 19.22): a REACH, b FLAT, c SOUTH, d LANE, e VOID
  walkway  DISC rooms with an overlay: the free width across every disc route with / without our pieces, every quest state
           at once (walkway.tsv findings, walkway_rooms.tsv the per-town table)  -- townfit3
  sightline DISC rooms with an overlay: same-camera frames with / without our pieces - what they cover  -- townfit3
  floor    assembled rooms: does the ground read as repeating squares (repeat, tile lines, identical stains; no warp)  -- cpfloor1
  (on its own, no app needed: python tools/colosseum_plus/buildright/collsize.py - a piece's solid box against its model)  -- cpcoll1

PASS = no scan HIT, no sweep HIGH, no sweep "a REACH" MED, no "c SOUTH" MED, density inside the standard, no walkway HIGH
or narrowed LANE, no sightline HIGH.

Usage (PowerShell or bash; absolute paths):
  python tools/colosseum_plus/buildright_audit.py --appdata D:/my_kit/appdata --out D:/my_kit/out/br1 \
      --rooms plus:lq14_moon plus:whirl_grotto [--audits scan density sweep] [--zoom] [--slot 1]
  python tools/colosseum_plus/buildright_audit.py --grade-only --out D:/my_kit/out/br1     (re-grade the tables)

--appdata is the APPDATA root: the app's save dir is <appdata>/LOVE/<identity> (identity colosseum_r9 by default, the
kits' one). The slot folder is backed up before the run and restored after it (the app autosaves). One LOVE process at
BelowNormal priority; its PID / start time / command line go to <out>/pid.txt; on timeout only that PID is stopped.
"""
import argparse, csv, os, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
APP = os.path.join(HERE, "buildright")

# doc 22 pass lines (the disc's looser quartile): per class: (walk max, near max, landmarks min) per camera
STANDARD = {
    "outdoor town": {"def": (0.91, 18, 0), "zoom": (0.83, 18, 1)},
    "outdoor wild": {"def": (0.54, 36, 1), "zoom": (0.29, 36, 2)},
    "cave":         {"def": (0.95, 33, 0), "zoom": (0.84, 33, 1)},
    "interior":     {"def": (0.62, 10, 1), "zoom": (0.51, 10, 2)},  # legends22: def walk 0.75 -> 0.62 (see rules.lua)
    "scifi":        {"def": (0.95, 10, 1), "zoom": (0.95, 10, 1)},  # cpaerie2c: the clean round ship / lab rooms (see rules.lua)
}
CAVE_COMPACT_MIN = 10.0  # doc 23


def read_tsv(p):
    if not os.path.exists(p):
        return None
    with open(p, encoding="utf-8", errors="replace") as fh:
        return list(csv.DictReader(fh, delimiter="\t"))


def grade(out, rooms_hint=None, audits=None):
    res = {}
    def add(room, ok, why):
        r = res.setdefault(room, {"fail": [], "info": []})
        (r["info"] if ok else r["fail"]).append(why)
    scan = read_tsv(os.path.join(out, "scan.tsv"))
    for row in scan or []:
        sev = row.get("sev") or "HIT"
        why = "scan %s %s %s: %s" % (row["check"], row["kind"], row["id"], row["detail"])
        add(row["room"], sev != "HIT", why)
    dens = read_tsv(os.path.join(out, "density.tsv"))
    for row in dens or []:
        cls = row.get("class") or "interior"
        std = STANDARD.get(cls, STANDARD["interior"]).get(row["phase"])
        room = row["room"]
        res.setdefault(room, {"fail": [], "info": []})
        if not std:
            continue
        walk, near, lmk = float(row["walk"]), float(row["near"]), int(row["lmk"])
        wmax, nmax, lmin = std
        tag = "density %s %s" % (cls, row["phase"])
        if walk > wmax: add(room, False, "%s walk %.2f > %.2f" % (tag, walk, wmax))
        if near > nmax: add(room, False, "%s near %.0f > %d" % (tag, near, nmax))
        if lmk < lmin: add(room, False, "%s landmarks %d < %d" % (tag, lmk, lmin))
        if cls == "cave" and row["phase"] == "def" and row.get("compact"):
            c = float(row["compact"])
            if c < CAVE_COMPACT_MIN: add(room, False, "shape cave compactness %.1f < %.0f (doc 23)" % (c, CAVE_COMPACT_MIN))
        add(room, True, "%s walk %.2f near %.0f lmk %d (%s)" % (tag, walk, near, lmk, row.get("lmkRule") or "frame"))
    sweep = read_tsv(os.path.join(out, "sweep.tsv"))
    for row in sweep or []:
        sev, cls = row["sev"], row["class"]
        bad = sev == "HIGH" or (sev == "MED" and (cls.startswith("a ") or cls.startswith("c ")))
        add(row["room"], not bad, "sweep %s %s %s: %s" % (cls, sev, row["where"], row["detail"]))
    walkway = read_tsv(os.path.join(out, "walkway.tsv"))  # townfit3: our pieces on a disc town's paths
    for row in walkway or []:
        add(row["room"], row["grade"] != "HIGH" and row["check"] != "LANE", "walkway %s %s at %s,%s width %s -> %s: %s" % (
            row["check"], row["grade"], row["x"], row["z"], row["disc_w"], row["now_w"], row["pieces"]))
    sight = read_tsv(os.path.join(out, "sightline.tsv"))  # townfit3: our pieces over a disc town's views
    for row in sight or []:
        add(row["room"], row["grade"] != "HIGH", "sightline %s %s %s at %s,%s: %s" % (
            row["check"], row["grade"], row["spot"], row["x"], row["z"], row["detail"]))
    doors = read_tsv(os.path.join(out, "doors.tsv"))  # cpdoor1: a thing in a doorway, a leaf out of its opening, a door drawn through a wall
    for row in doors or []:
        add(row["room"], row["sev"] != "HIT", "doors %s %s: %s" % (row["check"], row["door"], row["detail"]))
    floors = read_tsv(os.path.join(out, "floor.tsv"))  # cpfloor1: a ground that reads as repeating squares (score 5 good .. 1 bad, 0 = no dressed floor)
    for row in floors or []:
        add(row["room"], int(row["score"]) not in (1, 2), "floor score %s (%s, %s, tile %s u): repeat %s seam %s stain %s" % (
            row["score"], row["mode"], row["picture"], row["tile"], row["repeat"], row["seam"], row["stain"]))
    facade = read_tsv(os.path.join(out, "facade.tsv"))  # townfit4: a building's whole front free of walls, banks and props, with a way to it, in view
    for row in facade or []:
        add(row["room"], row["grade"] != "HIGH", "facade %s %s: strip %s%% free, doorway %s%%, cut left %s right %s u, seen %s%%, way %s: %s" % (
            row["building"], row["grade"], row["strip"], row["doorway"], row["left"], row["right"], row["seen"], row["reach"], row["in_the_way"]))
    npcrows = read_tsv(os.path.join(out, "npcrows.tsv"))  # townfit4: a disc person's spot (any story state) inside or against one of our pieces
    for row in npcrows or []:
        add(row["room"], row["grade"] != "HIGH", "npcrows row %s %s %s at %s,%s: %s (gap %s)" % (
            row["row"], row["kind"], row["check"], row["x"], row["z"], row["piece"], row["gap"]))
    reach = read_tsv(os.path.join(out, "reach.tsv"))  # cprail1: everything of ours in a disc room reachable on foot without touching a way out
    for row in reach or []:
        add(row["room"], row["grade"] != "HIGH", "reach %s %s %s at %s,%s: %s" % (
            row["id"], row["kind"], row["grade"], row["x"], row["z"], row["why"]))
    for r in rooms_hint or []:
        res.setdefault(r, {"fail": [], "info": []})
    tables = {"reach": reach, "facade": facade, "npcrows": npcrows, "floor": floors, "scan": scan, "density": dens, "sweep": sweep, "walkway": walkway, "sightline": sight, "doors": doors}  # townfit3, cpdoor1
    for name in [n for n in (audits or [n for n, t in tables.items() if t is not None] or ["scan"]) if n in tables]:  # (view = frames only)
        if tables.get(name) is None:
            for r in res.values():
                r["fail"].append("no %s table written (see app.log / stdout.txt)" % name)
    lines = ["BUILD-RIGHT audit: %s" % out, ""]
    nfail = 0
    for room in sorted(res):
        r = res[room]
        st = "PASS" if not r["fail"] else "FAIL"
        nfail += st == "FAIL"
        lines.append("%-28s %s  (%d fail, %d info)" % (room, st, len(r["fail"]), len(r["info"])))
        for w in r["fail"][:40]:
            lines.append("    FAIL " + w)
    lines.append("")
    lines.append("tables: scan %s, density %s, sweep %s" % tuple("yes" if t is not None else "not run" for t in (scan, dens, sweep)))
    lines.append("rooms %d, failing %d" % (len(res), nfail))
    txt = "\n".join(lines)
    with open(os.path.join(out, "grade.txt"), "w", encoding="utf-8") as fh:
        fh.write(txt + "\n")
    print(txt)
    return nfail


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--appdata", help="APPDATA root holding LOVE/<identity> (cache + COLOSSEUM+ slot)")
    ap.add_argument("--identity", default="colosseum_r9")
    ap.add_argument("--slot", type=int, default=1)
    ap.add_argument("--out", required=True)
    ap.add_argument("--rooms", nargs="*", default=[])
    ap.add_argument("--audits", nargs="*", default=["scan", "density", "sweep"])
    ap.add_argument("--zoom", action="store_true", help="also the 600x1300 zoomed camera (density / sweep)")
    ap.add_argument("--speed", type=int, default=6)
    ap.add_argument("--love", default=r"C:\Program Files\LOVE\lovec.exe")
    ap.add_argument("--timeout", type=int, default=3600)
    ap.add_argument("--grade-only", action="store_true")
    ap.add_argument("--cache-pin", type=int, default=0, help="pin cacheVersion to the save dir's cache (a bump not yet published)")
    a = ap.parse_args()
    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    if a.grade_only:
        sys.exit(1 if grade(out, a.rooms, a.audits) else 0)
    if not a.appdata:
        ap.error("--appdata is required (unless --grade-only)")
    save = os.path.join(a.appdata, "LOVE", a.identity)
    if not os.path.isdir(os.path.join(save, "colosseum")):
        sys.exit("no Colosseum cache in %s (copy a shared_cache<N>/colosseum there first)" % save)
    slot = os.path.join(save, "colosseum_plus", "slot%d" % a.slot)
    bak = os.path.join(out, "slot_backup")
    if os.path.isdir(slot):
        if os.path.isdir(bak):
            sys.exit("%s exists (a previous run did not restore it?) - restore or move it first" % bak)
        shutil.copytree(slot, bak)
    for t in ("scan.tsv", "density.tsv", "sweep.tsv", "walkway.tsv", "walkway_rooms.tsv", "sightline.tsv", "doors.tsv", "floor.tsv", "facade.tsv", "npcrows.tsv", "reach.tsv", "reach_rooms.tsv", "DONE.txt"):  # townfit3, cpdoor1
        if os.path.exists(os.path.join(out, t)):
            os.remove(os.path.join(out, t))
    env = dict(os.environ)
    tmp = os.path.join(out, "tmp")
    os.makedirs(tmp, exist_ok=True)
    env.update({"APPDATA": a.appdata, "TEMP": tmp, "TMP": tmp, "BR_REPO": REPO.replace("\\", "/"), "BR_OUT": out.replace("\\", "/"),
                "BR_ROOMS": " ".join(a.rooms), "BR_AUDITS": " ".join(a.audits), "BR_SLOT": str(a.slot), "BR_SPEED": str(a.speed),
                "BR_IDENTITY": a.identity, "BR_CACHEPIN": str(a.cache_pin), "BR_ZOOM": "1" if a.zoom else "0"})
    flags = 0x00004000 if os.name == "nt" else 0  # BELOW_NORMAL_PRIORITY_CLASS
    t0 = time.time()
    with open(os.path.join(out, "stdout.txt"), "w") as so:
        p = subprocess.Popen([a.love, APP], env=env, stdout=so, stderr=subprocess.STDOUT, creationflags=flags)
        with open(os.path.join(out, "pid.txt"), "a") as fh:
            fh.write("%d start=%s cmd=%s %s\n" % (p.pid, time.strftime("%Y-%m-%dT%H:%M:%S"), a.love, APP))
        try:
            p.wait(timeout=a.timeout)
        except subprocess.TimeoutExpired:
            print("timeout: stopping own pid %d" % p.pid)
            p.kill()
    if os.path.isdir(bak):
        if os.path.isdir(slot):
            shutil.rmtree(slot)
        shutil.copytree(bak, slot)
        shutil.rmtree(bak)
    print("app run %.0f s, done marker %s" % (time.time() - t0, os.path.exists(os.path.join(out, "DONE.txt"))))
    sys.exit(1 if grade(out, a.rooms, a.audits) else 0)


if __name__ == "__main__":
    main()
