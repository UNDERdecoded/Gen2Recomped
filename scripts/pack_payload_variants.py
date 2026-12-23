#!/usr/bin/env python3
# Copyright (c) 2026 Cedric. All rights reserved.
# Source-available under the Gen2Recomped License (see LICENSE.md).
"""Make the PLATFORM PAYLOADS of a release (upd2): the shared update payload
(scripts/pack_love.sh's game.love) plus, under native/, the files a full build
ships beside the executable for one desktop platform -- the Discord Social SDK
runtime library and its licence notices, exactly what scripts/build.sh
ship_discord_sdk puts in the full builds.

    python3 scripts/pack_payload_variants.py --love game.love --version X.Y.Z --out DIR [--sdk DIR] [--platform P]...

Writes DIR/Gen2Recomped-<X.Y.Z>-payload-<platform>.love for every platform
whose library is found (src/update/Payload.lua Payload.variantName), each the
shared payload's entries unchanged plus:

    native/native-manifest.json               format, app, platform, sdk, files[path, sha256, size]
    native/discord_social_sdk/<library>
    native/discord_social_sdk/discord_social_sdk_notices.txt

The in-app updater downloads its platform's payload instead of the shared one
(src/update/Check.lua parseRelease), verifies it against sha256sums.txt like
any payload, and extracts native/ into the save folder, checking every file
against the manifest (src/update/Native.lua). The shared game.love stays the
payload of every host without an SDK build.

LICENCE: Discord's Social SDK terms allow distributing the SDK only "as
integrated into your Application". The library therefore only ever travels
INSIDE this app's own update package -- never as a release asset, download or
file of its own. Do not publish it any other way.

Where the library comes from (the same places ship_discord_sdk looks):
  --sdk / $DISCORD_SOCIAL_SDK_DIR  (<plat>/<lib>, bin/release/<lib>, lib/release/<lib>, <lib>)
  vendor/discord_social_sdk/<plat>/<lib>   (git-ignored; never in the public repo)
No library for a platform: no variant for it (that platform updates with the
shared payload: sign-in only, as before). None at all: writes nothing, exit 0.
"""
import argparse
import hashlib
import json
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLATFORMS = {
    "windows-x64": "discord_partner_sdk.dll",
    "linux-x64": "libdiscord_partner_sdk.so",
    "macos": "libdiscord_partner_sdk.dylib",
}
BUNDLE = "native"                      # src/update/Native.lua N.BUNDLE
FOLDER = "discord_social_sdk"          # N.SDK_FOLDER
NOTICES = "discord_social_sdk_notices.txt"
PREFIX = "Gen2Recomped-"               # src/update/Payload.lua Payload.PREFIX


def variant_name(version, plat):
    return "%s%s-payload-%s.love" % (PREFIX, version, plat)


def find_lib(sdk_dir, plat, name):
    cands = []
    if sdk_dir:
        cands += [os.path.join(sdk_dir, plat, name), os.path.join(sdk_dir, "bin", "release", name),
                  os.path.join(sdk_dir, "lib", "release", name), os.path.join(sdk_dir, name)]
    cands.append(os.path.join(ROOT, "vendor", "discord_social_sdk", plat, name))
    for c in cands:
        if os.path.isfile(c):
            return c
    return None


def find_notices(lib):
    d = os.path.dirname(lib)
    for c in (os.path.join(d, "License-Notices.txt"), os.path.join(d, "..", "License-Notices.txt"),
              os.path.join(d, "..", "..", "License-Notices.txt")):
        if os.path.isfile(c):
            return c
    return None


def sdk_version(lib):
    for c in (os.path.join(os.path.dirname(lib), "..", "VERSION"), os.path.join(os.path.dirname(lib), "VERSION")):
        if os.path.isfile(c):
            with open(c, "r", encoding="utf-8", errors="replace") as f:
                return f.read().strip()[:40] or None
    return None


def engine_of(love):
    with zipfile.ZipFile(love) as z:
        try:
            text = z.read("src/core/Version.lua").decode("utf-8", "replace")
        except KeyError:
            return None
    m = re.search(r'engine\s*=\s*"([^"]*)"', text)
    return m.group(1) if m else None


def pack(love, version, out, sdk_dir, only=None):
    eng = engine_of(love)
    if eng != version:
        sys.exit("pack_payload_variants: %s says engine %r, not %s (stamp it first: pack_love.sh --version)"
                 % (love, eng, version))
    os.makedirs(out, exist_ok=True)
    made = []
    for plat, name in PLATFORMS.items():
        if only and plat not in only:
            continue
        lib = find_lib(sdk_dir, plat, name)
        if not lib:
            print("pack_payload_variants: no %s for %s: that platform keeps the shared payload" % (name, plat))
            continue
        entries = [(FOLDER + "/" + name, lib)]
        notices = find_notices(lib)
        if notices:
            entries.append((FOLDER + "/" + NOTICES, notices))
        files = []
        for rel, src in entries:
            with open(src, "rb") as f:
                data = f.read()
            files.append({"path": rel, "sha256": hashlib.sha256(data).hexdigest(), "size": len(data)})
        manifest = {"format": 1, "app": version, "platform": plat, "sdk": sdk_version(lib), "files": files}
        dest = os.path.join(out, variant_name(version, plat))
        with zipfile.ZipFile(love) as zin, zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as zout:
            for info in zin.infolist():
                if info.filename == BUNDLE or info.filename.startswith(BUNDLE + "/"):
                    continue  # the payload never carries its own native/ already
                zout.writestr(info, zin.read(info))
            zout.writestr(BUNDLE + "/native-manifest.json", json.dumps(manifest, indent=2))
            for rel, src in entries:
                zout.write(src, BUNDLE + "/" + rel)
        print("pack_payload_variants: %s (%d bytes)" % (os.path.basename(dest), os.path.getsize(dest)))
        made.append(dest)
    return made


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--love", required=True)
    ap.add_argument("--version", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--sdk", default=os.environ.get("DISCORD_SOCIAL_SDK_DIR", ""))
    ap.add_argument("--platform", action="append")
    a = ap.parse_args()
    if not re.match(r"^\d+\.\d+\.\d+$", a.version):
        sys.exit("pack_payload_variants: --version must be X.Y.Z")
    made = pack(a.love, a.version, a.out, a.sdk or None, a.platform)
    if not made:
        print("pack_payload_variants: no Discord Social SDK found: only the shared payload (sign-in only updates)")


if __name__ == "__main__":
    main()
