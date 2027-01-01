#!/usr/bin/env bash
# Packages the LÖVE2D Pokémon Red port into distributable macOS, Windows,
# and Linux builds. Runs entirely on macOS (no cross-compiling needed,
# the Windows and Linux builds reuse LÖVE's prebuilt win64 / AppImage
# binaries, fusing our game.love onto them the same way love.exe does).
#
# Usage: scripts/build.sh [mac|win|linux|android|ios|all] [--version X.Y.Z] [--identity "Developer ID Application: ..."]
#                          [--notary-profile NAME] [--no-notarize]
#                          [--release]   # ios only: release config instead of debug
#
# Output: dist/mac/Gen2Recomped-macos.zip
#         dist/win/Gen2Recomped-win64.zip
#         dist/linux/Gen2Recomped-linux.zip (fused x86_64 AppImage)
#         dist/android/debug/*.apk (full gradle output stays under
#           mobile/android/app/build/outputs/apk/embedNoRecord/)
#         dist/ios/<Config>-<sdk>/Gen2Recomped.app (full xcodebuild output stays
#           under mobile/ios/build/Build/Products/)

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HERE="$ROOT/.bazinga"
CACHE="$HERE/cache"
WORK="$HERE/work"
DIST="$ROOT/dist"
ENTITLEMENTS="$ROOT/scripts/macos-entitlements.plist"

# Drives every artifact filename.  .github/workflows/release.yml copies
# dist/mac/$APP_NAME-macos.zip, dist/win/$APP_NAME-win64.zip and
# dist/linux/$APP_NAME-linux.zip by those exact names, so the two must
# agree -- a stale "gen1recomp" here builds three archives nobody collects
# and fails the release at "Collect desktop artifacts", with the build step
# itself reporting success.
APP_NAME="Gen2Recomped"
BUNDLE_ID="com.underdecoded.gen2recomped"
LOVE_VERSION="11.5"
# patches our icon into love.exe (scripts/build.sh build_win); installed with
# `go install` on first use, so a Windows build needs Go or go-winres on PATH
GO_WINRES_VERSION="v0.3.3"
VERSION="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo dev)"
VERSION_EXPLICIT=false
IDENTITY=""
TARGET="all"
NOTARY_PROFILE="notary-profile"
NOTARIZE=true
IOS_RELEASE=false
IOS_IPA=false

# Our square app icon (tools/make_icons.py), resized to $1 px into $2.  Uses
# Pillow; without it, ships the full-size source rather than failing a build
# over an icon.
icon_png() {
  python3 - "$ROOT/icons/icon.png" "$1" "$2" <<'PY' 2>/dev/null || cp "$ROOT/icons/icon.png" "$2"
import sys
from PIL import Image
with Image.open(sys.argv[1]) as image:
    size = int(sys.argv[2])
    image.convert("RGBA").resize((size, size), Image.LANCZOS).save(sys.argv[3])
PY
}

say()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

# discord1: THE DISCORD SOCIAL SDK, shipped next to the game so players copy
# nothing (src/online/discord/SocialSdk.lua finds it there). Taken at build
# time from the git-ignored vendor/discord_social_sdk/<platform>/ (see
# docs/discord-setup.md "Shipping the SDK"), or from $DISCORD_SOCIAL_SDK_DIR
# (an unzipped SDK: bin/release, lib/release). Never from the repo's history.
# Missing: the build goes on; that build has sign-in but no friends/invites.
# upd2: in-app updates get the same library from their platform payload
# (scripts/pack_payload_variants.py) -- inside the update package, never as a
# file of its own.
#   ship_discord_sdk <windows-x64|linux-x64|macos> <file name> <destination dir>
ship_discord_sdk() {
  local plat="$1" name="$2" dest="$3" src="" c notices
  local env_dir="${DISCORD_SOCIAL_SDK_DIR:-}"
  if [ -n "$env_dir" ]; then
    for c in "$env_dir/$plat/$name" "$env_dir/bin/release/$name" "$env_dir/lib/release/$name" "$env_dir/$name"; do
      if [ -f "$c" ]; then src="$c"; break; fi
    done
  fi
  if [ -z "$src" ] && [ -f "$ROOT/vendor/discord_social_sdk/$plat/$name" ]; then
    src="$ROOT/vendor/discord_social_sdk/$plat/$name"
  fi
  if [ -z "$src" ]; then
    warn "Discord Social SDK ($plat/$name) not found: this build has Discord sign-in but no friends/invites."
    warn "put it in vendor/discord_social_sdk/$plat/ or set DISCORD_SOCIAL_SDK_DIR (docs/discord-setup.md)"
    return 0
  fi
  mkdir -p "$dest"
  cp "$src" "$dest/$name"
  for notices in "$(dirname "$src")/License-Notices.txt" "$(dirname "$src")/../License-Notices.txt" \
                 "$(dirname "$src")/../../License-Notices.txt"; do
    if [ -f "$notices" ]; then cp "$notices" "$dest/discord_social_sdk_notices.txt"; break; fi
  done
  say "Discord Social SDK: shipped $name ($plat)"
}

# RecompLauncher reads recomplauncher.json from the top of a release zip, next
# to the program (and from the root of an AppImage), never from the repo, so
# every desktop archive carries the repo-root copy.  $1: a zip to add it to.
RECOMPLAUNCHER_JSON="$ROOT/recomplauncher.json"
add_recomplauncher_json() {
  [ -f "$RECOMPLAUNCHER_JSON" ] || fail "recomplauncher.json missing at the repo root"
  (cd "$ROOT" && zip -q -j "$1" "$RECOMPLAUNCHER_JSON")
}

while [ $# -gt 0 ]; do
  case "$1" in
    mac|win|linux|android|ios|all) TARGET="$1" ;;
    --version) VERSION="$2"; VERSION_EXPLICIT=true; shift ;;
    --identity) IDENTITY="$2"; shift ;;
    --notary-profile) NOTARY_PROFILE="$2"; shift ;;
    --no-notarize) NOTARIZE=false ;;
    --release) IOS_RELEASE=true ;;
    --ipa) IOS_IPA=true ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done

mkdir -p "$CACHE" "$WORK" "$DIST/mac" "$DIST/win" "$DIST/linux"

# --------------------------------------------------------------- game.love
# tools/save-editor is part of the shipped app, not a dev-only script: the
# launcher's Edit button on a save row opens it in-process (main.lua), and
# `--editor` / POKEPORT_EDITOR=1 opens it standalone.  It is required through
# love.filesystem's require path, so it has to live inside the archive.
say "packing game.love"
LOVE_FILE="$WORK/game.love"
rm -f "$LOVE_FILE"
# The manifest list is a GLOB, not three names.  Naming them by hand shipped
# exactly the Gen 1 set -- red, blue, yellow -- so a packaged build could not
# import Gold, Silver or Crystal at all and failed with
#   ROM import metadata is missing: Could not open file
#   tools/rom_manifest_crystal.json. Does not exist.
# while the same import worked from source, where the files are simply there.
# src/core/GameVersion.lua names one manifest per cartridge; adding a
# cartridge must not require editing a packing script as well.
MANIFESTS=""
for manifest in "$ROOT"/tools/rom_manifest*.json; do
  [ -f "$manifest" ] || continue
  MANIFESTS="$MANIFESTS tools/$(basename "$manifest")"
done
[ -n "$MANIFESTS" ] || fail "no tools/rom_manifest*.json found; no ROM could be imported"
say "manifests:$MANIFESTS"

# THE BUNDLED MODS (scripts/bundled_mods.txt) ship -- DRAMATIC SHAPES -- and
# ONLY those: zipping all of mods/ packed whatever a working folder held,
# every installed mod with its .git, release zips and the OpenXR drop.
BUNDLED_MODS=""
if [ -f "$ROOT/scripts/bundled_mods.txt" ]; then
  while IFS= read -r line; do
    line="${line%%#*}"; line="${line//[[:space:]]/}"
    [ -n "$line" ] && [ -d "$ROOT/mods/$line" ] && BUNDLED_MODS="$BUNDLED_MODS mods/$line"
  done < "$ROOT/scripts/bundled_mods.txt"
fi
# shellcheck disable=SC2086  # BUNDLED_MODS / MANIFESTS are word lists
(cd "$ROOT" && zip -q -9 -r "$LOVE_FILE" \
  main.lua conf.lua src data assets $BUNDLED_MODS tools/save-editor tools/map-editor \
  $MANIFESTS \
  -x '*.DS_Store' 'data/generated/*' 'assets/generated/*' '*/generated/*' \
     'mods/*/tests/*' 'mods/*/tools/*' 'mods/*/oxr/*' 'mods/*.zip' \
     'mods/*/CHANGELOG.md' 'mods/*_PLAN.md' 'mods/*/.git*')
if unzip -Z1 "$LOVE_FILE" \
    | grep -Eq '^(data|assets)/generated/[^/]+|^(data|assets)/generated/.+/'; then
  fail "game.love unexpectedly contains generated ROM data"
fi
# The editor is only reachable if its entry point and both module directories
# made it in, and every version's import manifest has to ship or that game's
# ROM import fails in the built app (dev reads them off the source tree, so
# the miss only ever shows up in a build -- the Yellow manifest shipped this
# way once).
# tools/map-editor too: the editor's MAP pages require it pcall'd, so a build
# without it opened a MAP EDITOR with an empty body for every game --
# scripts/pack_love.sh shipped it, this list did not.
# Listed once and grepped from memory: `unzip -Z1 | grep -q` under pipefail
# fails whenever grep's early exit SIGPIPEs unzip, reporting a file that is
# there as missing (scripts/build_android.sh lists it once the same way).
LOVE_ENTRIES="$(unzip -Z1 "$LOVE_FILE")"
for required in tools/save-editor/App.lua tools/save-editor/Kit.lua \
                tools/save-editor/panels/Party.lua \
                tools/map-editor/MapEdits.lua tools/map-editor/ModExport.lua \
                tools/map-editor/panels/Preview.lua \
                $(for m in $BUNDLED_MODS; do echo "$m/manifest.json $m/main.lua"; done); do
  grep -qx "$required" <<< "$LOVE_ENTRIES" \
    || fail "game.love is missing $required"
done
# Every manifest that exists in the tree must be in the archive -- the check
# follows the glob rather than a second hand-written list, so the two can
# never disagree the way they just did.
for manifest in $MANIFESTS; do
  grep -qx "$manifest" <<< "$LOVE_ENTRIES" \
    || fail "game.love is missing $manifest"
done
say "game.love: $(du -h "$LOVE_FILE" | cut -f1)"

# ------------------------------------------------------- stamp release version
# The working tree ships Version.lua with engine "0.0.0-dev"; the real release
# number only ever lives inside the packed archive. When --version is a strict
# X.Y.Z, patch a copy of Version.lua (engine set to that number) under a staging
# dir and replace the entry inside game.love in place -- never the source tree.
# Short-hash / "dev" builds are left with the "-dev" default so they cannot be
# mistaken for a release. The stamp is then read back out of the archive and the
# build fails if it did not take.
if printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  say "stamping engine version $VERSION into game.love"
  stamp_dir="$WORK/stamp"
  rm -rf "$stamp_dir"
  mkdir -p "$stamp_dir/src/core"
  sed -E "s/(engine[[:space:]]*=[[:space:]]*\")[^\"]*(\")/\1$VERSION\2/" \
    "$ROOT/src/core/Version.lua" > "$stamp_dir/src/core/Version.lua"
  (cd "$stamp_dir" && zip -q "$LOVE_FILE" src/core/Version.lua)
  version_re="$(printf '%s' "$VERSION" | sed 's/\./\\./g')"
  unzip -p "$LOVE_FILE" src/core/Version.lua \
    | grep -Eq "engine[[:space:]]*=[[:space:]]*\"$version_re\"" \
    || fail "version stamp failed: game.love does not report engine $VERSION"
  say "stamped engine version: $VERSION"
else
  say "version '$VERSION' is not X.Y.Z,  shipping default engine (no stamp)"
fi

# --------------------------------------------------------------- macOS
build_mac() {
  say "building macOS app"
  local love_app="${LOVE_APP:-/Applications/love.app}"
  [ -d "$love_app" ] || fail "LÖVE.app not found at $love_app (install it or set LOVE_APP=/path/to/love.app)"

  local out_app="$WORK/$APP_NAME.app"
  rm -rf "$out_app"
  cp -R "$love_app" "$out_app"

  # drop any bundled placeholder .love and fuse ours in
  find "$out_app/Contents/Resources" -maxdepth 1 -name '*.love' -delete
  cp "$LOVE_FILE" "$out_app/Contents/Resources/game.love"
  if [ -f "$ROOT/translation/rom-translate" ]; then
    mkdir -p "$out_app/Contents/Resources/translation"
    cp "$ROOT/translation/rom-translate" "$out_app/Contents/Resources/translation/"
  fi

  local plist="$out_app/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleName RetroRecomped" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleName string RetroRecomped" "$plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName RetroRecomped" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string RetroRecomped" "$plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string $BUNDLE_ID" "$plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string $VERSION" "$plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleVersion string $VERSION" "$plist"

  # LÖVE.app names its icon twice: CFBundleIconName (from Assets.car), which
  # wins on any current macOS, and CFBundleIconFile.  Drop the first and point
  # the second at ours, or the Dock keeps showing the LÖVE heart.
  if [ -f "$ROOT/icons/icon.icns" ]; then
    cp "$ROOT/icons/icon.icns" "$out_app/Contents/Resources/GameIcon.icns"
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$plist" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile GameIcon" "$plist" 2>/dev/null \
      || /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string GameIcon" "$plist"
  else
    warn "icons/icon.icns missing (run tools/make_icons.py); keeping LÖVE's icon"
  fi

  # discord1: in the bundle's Frameworks, so codesign --deep signs it with the app
  ship_discord_sdk macos libdiscord_partner_sdk.dylib "$out_app/Contents/Frameworks"
  local id="$IDENTITY"
  if [ -z "$id" ]; then
    id="$(security find-identity -v -p codesigning 2>/dev/null | grep 'Developer ID Application' | head -1 | sed -E 's/^[^"]*"(.*)"$/\1/' || true)"
  fi
  if [ -n "$id" ]; then
    say "codesigning with: $id"
    codesign --deep --force --options runtime --timestamp \
      --entitlements "$ENTITLEMENTS" --sign "$id" "$out_app"
    codesign --verify --deep --strict --verbose=2 "$out_app"
  else
    warn "no 'Developer ID Application' identity found,  shipping unsigned."
    warn "install your cert in Keychain Access, then re-run (or pass --identity \"Developer ID Application: Name (TEAMID)\")."
    warn "unsigned builds will be Gatekeeper-blocked on other Macs; notarize with 'xcrun notarytool submit' once signed."
    NOTARIZE=false
  fi

  if [ "$NOTARIZE" = true ]; then
    if ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then
      warn "keychain profile '$NOTARY_PROFILE' not found/working,  skipping notarization."
      warn "set it up with: xcrun notarytool store-credentials \"$NOTARY_PROFILE\" --apple-id ... --team-id ... --password ..."
    else
      local notarize_zip="$WORK/$APP_NAME-notarize.zip"
      rm -f "$notarize_zip"
      (cd "$WORK" && ditto -c -k --keepParent "$APP_NAME.app" "$notarize_zip")
      say "submitting to Apple notary service (this can take a few minutes)"
      xcrun notarytool submit "$notarize_zip" --keychain-profile "$NOTARY_PROFILE" --wait
      say "stapling notarization ticket"
      xcrun stapler staple "$out_app"
      rm -f "$notarize_zip"
    fi
  fi

  local zip_out="$DIST/mac/$APP_NAME-macos.zip"
  rm -f "$zip_out"
  (cd "$WORK" && ditto -c -k --sequesterRsrc --keepParent "$APP_NAME.app" "$zip_out")
  add_recomplauncher_json "$zip_out"
  say "macOS build: $zip_out"
}

# --------------------------------------------------------------- Windows
# Rewrites the resources of the love.exe at $1: our icon (icons/icon.ico),
# LÖVE's manifest settings, and version info naming the game.  --delete
# because go-winres cannot parse the RT_VERSION LÖVE 11.5 ships, and patching
# around it fails; love.exe carries nothing else (icon, manifest, version).
# Must run BEFORE game.love is appended -- rewriting the PE drops any overlay.
patch_win_icon() {
  local exe="$1" ico="$ROOT/icons/icon.ico" tool
  if [ ! -f "$ico" ]; then
    [ "${REQUIRE_ICON:-0}" = 1 ] && fail "icons/icon.ico missing (run tools/make_icons.py)"
    warn "icons/icon.ico missing (run tools/make_icons.py); keeping LÖVE's icon"
    return 0
  fi
  tool="$(command -v go-winres || true)"
  if [ -z "$tool" ] && [ -x "$CACHE/bin/go-winres" ]; then tool="$CACHE/bin/go-winres"; fi
  if [ -z "$tool" ] && command -v go >/dev/null; then
    say "installing go-winres $GO_WINRES_VERSION"
    GOBIN="$CACHE/bin" go install "github.com/tc-hib/go-winres@$GO_WINRES_VERSION" \
      && tool="$CACHE/bin/go-winres"
  fi
  if [ -z "$tool" ]; then
    [ "${REQUIRE_ICON:-0}" = 1 ] && fail "neither go-winres nor Go found; cannot put the icon on the .exe"
    warn "neither go-winres nor Go found; the .exe keeps LÖVE's icon (install Go to fix)"
    return 0
  fi

  # Windows wants a numeric a.b.c.d; take the leading digits of the version,
  # so v1.4.2 -> 1.4.2.0 and a commit hash -> 0.0.0.0.
  local nums
  nums="$(printf '%s\n' "$VERSION" | sed -E 's/^v//; s/[^0-9.].*$//' | awk -F. '{printf "%d.%d.%d.%d", $1, $2, $3, $4}')"
  local dir="$WORK/winres"
  rm -rf "$dir"; mkdir -p "$dir"
  cp "$ico" "$dir/icon.ico"
  cat > "$dir/winres.json" <<JSON
{
  "RT_GROUP_ICON": { "#1": { "0409": "icon.ico" } },
  "RT_MANIFEST": { "#1": { "0409": { "minimum-os": "win7", "dpi-awareness": "unaware" } } },
  "RT_VERSION": { "#1": { "0000": {
    "fixed": { "file_version": "$nums", "product_version": "$nums" },
    "info": { "0409": {
      "CompanyName": "UNDERdecodedHD", "FileDescription": "RetroRecomped",
      "FileVersion": "$VERSION", "InternalName": "$APP_NAME", "LegalCopyright": "UNDERdecodedHD",
      "OriginalFilename": "$APP_NAME.exe", "ProductName": "RetroRecomped", "ProductVersion": "$VERSION"
    } }
  } } }
}
JSON
  "$tool" patch --no-backup --delete --in "$dir/winres.json" "$exe" \
    || fail "go-winres could not patch the icon into $exe"
}

build_win() {
  say "building Windows (win64) app"
  local zip_name="love-$LOVE_VERSION-win64.zip"
  local love_zip="$CACHE/$zip_name"
  # A cache hit only checks existence, not validity -- a prior run truncated
  # by a network drop mid-download (curl still leaves the partial file if
  # the exit code slips through) would otherwise be reused forever.
  if [ -f "$love_zip" ] && ! unzip -tqq "$love_zip" >/dev/null 2>&1; then
    warn "cached $zip_name is not a valid zip,  removing and re-downloading"
    rm -f "$love_zip"
  fi
  if [ ! -f "$love_zip" ]; then
    say "downloading LÖVE $LOVE_VERSION win64 binaries"
    curl -fL --progress-bar \
      "https://github.com/love2d/love/releases/download/$LOVE_VERSION/$zip_name" \
      -o "$love_zip" || fail "download failed,  check LOVE_VERSION or your network"
    unzip -tqq "$love_zip" >/dev/null 2>&1 \
      || fail "downloaded $zip_name is not a valid zip (truncated download?)"
  fi

  local extract_dir="$WORK/love-win64"
  rm -rf "$extract_dir"
  mkdir -p "$extract_dir"
  unzip -q "$love_zip" -d "$extract_dir"
  local love_dir
  love_dir="$(find "$extract_dir" -maxdepth 1 -mindepth 1 -type d | head -1)"

  local out_dir="$WORK/$APP_NAME-win64"
  rm -rf "$out_dir"
  mkdir -p "$out_dir"
  cp "$love_dir"/*.dll "$out_dir"/
  cp "$love_dir"/license.txt "$out_dir"/ 2>/dev/null || true
  ship_discord_sdk windows-x64 discord_partner_sdk.dll "$out_dir" # discord1: beside Gen2Recomped.exe

  local exe="$WORK/love-icon.exe"
  cp "$love_dir/love.exe" "$exe"
  patch_win_icon "$exe"
  cat "$exe" "$LOVE_FILE" > "$out_dir/$APP_NAME.exe"
  if [ -f "$ROOT/translation/rom-translate.exe" ]; then
    mkdir -p "$out_dir/translation"
    cp "$ROOT/translation/rom-translate.exe" "$out_dir/translation/"
  fi
  # beside Gen2Recomped.exe; the zip's one top folder is unwrapped on install
  [ -f "$RECOMPLAUNCHER_JSON" ] || fail "recomplauncher.json missing at the repo root"
  cp "$RECOMPLAUNCHER_JSON" "$out_dir/"

  local zip_out="$DIST/win/$APP_NAME-win64.zip"
  rm -f "$zip_out"
  (cd "$WORK" && zip -q -9 -r "$zip_out" "$APP_NAME-win64")
  say "Windows build: $zip_out"
}

# --------------------------------------------------------------- Linux
build_linux() {
  say "building Linux (x86_64 AppImage) app"
  local appimage_name="love-$LOVE_VERSION-x86_64.AppImage"
  local love_appimage="$CACHE/$appimage_name"
  # Same cache-validity gap as the win64 zip above: an AppImage is just an
  # ELF, so check the magic bytes before trusting a cached copy is complete.
  if [ -f "$love_appimage" ] && [ "$(head -c 4 "$love_appimage" | od -An -tx1 | tr -d ' \n')" != "7f454c46" ]; then
    warn "cached $appimage_name is not a valid ELF binary,  removing and re-downloading"
    rm -f "$love_appimage"
  fi
  if [ ! -f "$love_appimage" ]; then
    say "downloading LÖVE $LOVE_VERSION Linux AppImage"
    curl -fL --progress-bar \
      "https://github.com/love2d/love/releases/download/$LOVE_VERSION/$appimage_name" \
      -o "$love_appimage" || fail "download failed,  check LOVE_VERSION or your network"
    [ "$(head -c 4 "$love_appimage" | od -An -tx1 | tr -d ' \n')" = "7f454c46" ] \
      || fail "downloaded $appimage_name is not a valid ELF binary (truncated download?)"
  fi
  chmod +x "$love_appimage"

  # The Windows-style `cat love.exe game.love` fusion does NOT work here:
  # an AppImage is a small runtime ELF with a squashfs appended, and at
  # launch the runtime mounts the squashfs and executes bin/love from
  # *inside* it -- bytes appended to the outer file are never read, so
  # users would just get vanilla LÖVE's no-game screen. Instead, unpack
  # the squashfs, drop game.love in, point AppRun's FUSE_PATH hook at it
  # (the hook ships commented-out in LÖVE's official AppImage), and glue
  # runtime + repacked squashfs back together.
  command -v unsquashfs >/dev/null && command -v mksquashfs >/dev/null \
    || fail "squashfs tools not found; install with:
    macOS         brew install squashfs
    Debian/Ubuntu sudo apt install squashfs-tools
    Fedora        sudo dnf install squashfs-tools
    Arch          sudo pacman -S squashfs-tools"

  # The squashfs starts right where the ELF ends:
  # e_shoff + e_shnum * e_shentsize (all little-endian in the ELF64 header).
  local e_shoff e_shentsize e_shnum sfs_offset
  e_shoff=$(od -An -j40 -N8 -tu8 "$love_appimage" | tr -d ' ')
  e_shentsize=$(od -An -j58 -N2 -tu2 "$love_appimage" | tr -d ' ')
  e_shnum=$(od -An -j60 -N2 -tu2 "$love_appimage" | tr -d ' ')
  sfs_offset=$((e_shoff + e_shentsize * e_shnum))
  [ "$(dd if="$love_appimage" bs=1 skip="$sfs_offset" count=4 2>/dev/null)" = "hsqs" ] \
    || fail "no squashfs superblock at computed offset $sfs_offset (unexpected AppImage layout)"

  local appdir="$WORK/linux-appdir"
  rm -rf "$appdir"
  unsquashfs -q -no-xattrs -o "$sfs_offset" -d "$appdir" "$love_appimage" >/dev/null

  cp "$LOVE_FILE" "$appdir/game.love"
  # Our icon and name in place of LÖVE's: .DirIcon is what file managers and
  # appimaged show, and the .desktop's Icon=love resolves to love.png at the
  # AppDir root once the love.svg beside it is gone.
  rm -f "$appdir/love.svg" "$appdir/.DirIcon" "$appdir/share/pixmaps/love.svg"
  icon_png 512 "$appdir/love.png"
  cp "$appdir/love.png" "$appdir/.DirIcon"
  local desktop="$WORK/love.desktop"
  sed -e "s|^Name=.*|Name=RetroRecomped|" -e '/^NoDisplay=/d' "$appdir/love.desktop" > "$desktop"
  cat "$desktop" > "$appdir/love.desktop"
  rm -f "$desktop"
  if [ -f "$ROOT/translation/rom-translate" ]; then
    mkdir -p "$appdir/translation"
    cp "$ROOT/translation/rom-translate" "$appdir/translation/"
  fi
  # /recomplauncher.json inside the AppImage (RecompLauncher reads it there)
  [ -f "$RECOMPLAUNCHER_JSON" ] || fail "recomplauncher.json missing at the repo root"
  cp "$RECOMPLAUNCHER_JSON" "$appdir/recomplauncher.json"
  ship_discord_sdk linux-x64 libdiscord_partner_sdk.so "$appdir/discord_social_sdk" # discord1
  # `sed -i` takes a MANDATORY backup suffix on BSD and forbids one on GNU, so
  # no single spelling works on both -- and `sed -i ''` on Linux silently ate
  # the next argument as the script, which is why this step could only ever run
  # on macOS.  Write the patched copy out and move it back instead; `cat >`
  # rather than `mv` so AppRun keeps its executable bit.
  local patched="$WORK/AppRun.patched"
  sed 's|^#FUSE_PATH="$APPDIR/my_game.love"$|FUSE_PATH="$APPDIR/game.love"|' \
    "$appdir/AppRun" > "$patched"
  cat "$patched" > "$appdir/AppRun"
  rm -f "$patched"
  grep -q '^FUSE_PATH="\$APPDIR/game.love"$' "$appdir/AppRun" \
    || fail "failed to enable FUSE_PATH in AppRun (upstream AppRun changed?)"

  # Match the upstream image's compression (gzip, 128K blocks) so the
  # bundled runtime can read it.
  local sfs_out="$WORK/game.squashfs"
  rm -f "$sfs_out"
  mksquashfs "$appdir" "$sfs_out" \
    -comp gzip -b 131072 -noappend -all-root -no-xattrs -quiet >/dev/null

  local out_bin="$WORK/$APP_NAME-x86_64.AppImage"
  rm -f "$out_bin"
  head -c "$sfs_offset" "$love_appimage" > "$out_bin"
  cat "$sfs_out" >> "$out_bin"
  chmod +x "$out_bin"

  # Ship the raw .AppImage as well as the zip.  An AppImage is already a
  # single self-contained double-clickable file, so burying the only copy
  # inside a zip just adds a step for anyone who wanted the AppImage itself;
  # the zip stays because the release pipeline names it.
  local app_out="$DIST/linux/$(basename "$out_bin")"
  rm -f "$app_out"
  cp "$out_bin" "$app_out"
  chmod +x "$app_out"

  local zip_out="$DIST/linux/$APP_NAME-linux.zip"
  rm -f "$zip_out"
  (cd "$WORK" && zip -q -9 -j "$zip_out" "$(basename "$out_bin")")
  add_recomplauncher_json "$zip_out"
  say "Linux build: $app_out"
  say "Linux build: $zip_out"
}

# --------------------------------------------------------------- Android
build_android() {
  say "building Android (delegating to scripts/build_android.sh)"
  local args=()
  if [ "$VERSION_EXPLICIT" = true ]; then
    args+=(--version "$VERSION")
  fi
  if [ "$IOS_IPA" = true ]; then
    args+=(--ipa)
  fi
  "$ROOT/scripts/build_android.sh" ${args[@]+"${args[@]}"}
}

# --------------------------------------------------------------- iOS
build_ios() {
  say "building iOS (delegating to scripts/build_ios.sh)"
  local args=()
  if [ "$IOS_RELEASE" = true ]; then
    args+=(--release)
  fi
  if [ "$VERSION_EXPLICIT" = true ]; then
    args+=(--version "$VERSION")
  fi
  "$ROOT/scripts/build_ios.sh" ${args[@]+"${args[@]}"}
}

case "$TARGET" in
  mac) build_mac ;;
  win) build_win ;;
  linux) build_linux ;;
  android) build_android ;;
  ios) build_ios ;;
  all) build_mac; build_win; build_linux ;;
esac

case "$TARGET" in
  android) say "done. See $DIST/android/" ;;
  ios) say "done. See $DIST/ios/" ;;
  *) say "done. Artifacts in $DIST" ;;
esac
