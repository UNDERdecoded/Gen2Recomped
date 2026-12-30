#!/usr/bin/env bash
# The SHARED .love packer.  Every platform's build script calls this and only
# this, so a payload can never drift between desktop, Steam Deck, Switch and
# Xbox: scripts/build_linux_arm64.sh, scripts/build_xbox_uwp.sh,
# scripts/switch/verify_payload.sh and scripts/xbox-uwp/selftest_build_xbox_uwp.sh
# are all written against the contract below and were failing outright without
# it (the file was referenced by four scripts and did not exist).
#
# Usage:
#   scripts/pack_love.sh --output PATH [--listing PATH] [--version X.Y.Z]
#                        [--dry-run]
#
#   --output   where to write the .love (required)
#   --listing  write the archive's file listing here, one path per line, in
#              the same form `unzip -Z1` prints -- which is what
#              scripts/switch/verify_payload.sh greps
#   --version  stamp this release into src/core/Version.lua INSIDE the archive.
#              The working tree is never touched: the tree carries the version
#              it is building towards and CI restamps the packed copy.
#   --dry-run  accepted for callers that only want the archive and the listing
#              in a scratch directory; nothing outside --output / --listing is
#              written either way, so this is a no-op kept for compatibility
#              with scripts/xbox-uwp/selftest_build_xbox_uwp.sh.
#
# upd2: this is the SHARED payload (no native files). The release turns it into
# one payload per desktop platform with the Discord Social SDK library under
# native/ (scripts/pack_payload_variants.py, release.yml's payload job), so an
# in-app update brings the library too; the shared one stays the payload of
# every host without an SDK build.
#
# The exclude set below is the SAME set verify_payload.sh rejects, expressed as
# a filter rather than as a test -- pack and verify have to agree or every
# build fails its own gate.  Nothing under data/generated or assets/generated
# ships (that is the player's ROM import), no .gb/.gbc/.sav ever ships, and no
# .bak save backups.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

OUTPUT=""
LISTING=""
VERSION=""
DRY_RUN=0

fail() { printf 'pack_love: error: %s\n' "$*" >&2; exit 1; }
say()  { printf 'pack_love: %s\n' "$*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --output)
      [ $# -ge 2 ] || fail "--output requires a path"
      OUTPUT="$2"; shift 2 ;;
    --listing)
      [ $# -ge 2 ] || fail "--listing requires a path"
      LISTING="$2"; shift 2 ;;
    --version)
      [ $# -ge 2 ] || fail "--version requires X.Y.Z"
      VERSION="$2"; shift 2 ;;
    --dry-run)
      DRY_RUN=1; shift ;;
    -h|--help)
      sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

[ -n "$OUTPUT" ] || fail "--output is required"
if [ -n "$VERSION" ]; then
  printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
    || fail "invalid --version '$VERSION' (expected X.Y.Z)"
fi

command -v zip   >/dev/null 2>&1 || fail "required command not found: zip"
command -v unzip >/dev/null 2>&1 || fail "required command not found: unzip"

# Absolute, because the zip runs from inside the staging directory.
mkdir -p "$(dirname "$OUTPUT")"
OUTPUT="$(cd "$(dirname "$OUTPUT")" && pwd)/$(basename "$OUTPUT")"
if [ -n "$LISTING" ]; then
  mkdir -p "$(dirname "$LISTING")"
  LISTING="$(cd "$(dirname "$LISTING")" && pwd)/$(basename "$LISTING")"
fi

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/pack-love.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

# ---------------------------------------------------------------- contents
# Only what the game loads at runtime.  Everything else in the repo -- the
# build scripts, the tools, the tests, the docs, the port projects -- is
# development material and has no business inside a shipped payload.
#
# tools/ is development material EXCEPT two things the game itself loads:
#   * tools/save-editor -- main.lua's own header calls it "part of the
#     shipped app, not a dev-only script"; it puts
#     tools/save-editor/?.lua and tools/save-editor/panels/?.lua on
#     love.filesystem's require path, so a payload without it boots fine and
#     then errors the moment the player presses Edit on a save row.
#     scripts/build.sh has always shipped it; leaving it out of the shared
#     packer silently regressed Switch, Xbox and ARM64.
#   * tools/rom_manifest*.json -- see MANIFEST_GLOB below.
#   * tools/map-editor -- the same argument as save-editor, and it was missed.
#     App.lua loads in "map" mode (main.lua's openMapEditor) and every panel it
#     draws, every store it writes and the mod exporter all live under
#     tools/map-editor. Shipped without it the payload boots, the launcher
#     offers MAP EDITOR, and the require fails the moment it is pressed --
#     and the failures are SILENT where they are pcall'd, which is how the
#     EXPORT button came to be a control that draws and does nothing.
CONTENT=(
  main.lua
  conf.lua
  src
  data
  assets
  mods
  tools/save-editor
  tools/map-editor
)

# The ROM symbol manifests: src/core/GameVersion.lua names one per cartridge
# (tools/rom_manifest.json, _blue, _yellow, _gold, _silver, _crystal) and the
# importer resolves every symbol through them.  Leaving them out produces a
# payload that boots and then cannot import a ROM at all -- which is what
# scripts/build_linux_arm64.sh's contract check caught as
# "game.love is missing tools/rom_manifest_gold.json".
MANIFEST_GLOB="tools/rom_manifest*.json"

say "staging payload from $ROOT"
for entry in "${CONTENT[@]}"; do
  if [ -e "$ROOT/$entry" ]; then
    # Nested entries (tools/save-editor) keep their prefix: the require path
    # the game builds is the archive path, so a flattened copy is invisible.
    mkdir -p "$STAGE/$(dirname "$entry")"
    rm -rf "${STAGE:?}/$entry"
    cp -R "$ROOT/$entry" "$STAGE/$entry"
  else
    say "skipping absent $entry"
  fi
done

# The ROM manifests, keeping their tools/ prefix so the runtime paths resolve.
manifests=0
for manifest in $ROOT/$MANIFEST_GLOB; do
  if [ -f "$manifest" ]; then
    mkdir -p "$STAGE/tools"
    cp "$manifest" "$STAGE/tools/"
    manifests=$((manifests + 1))
  fi
done
[ "$manifests" -gt 0 ] || fail "no $MANIFEST_GLOB found; the payload could not import any ROM"
say "staged $manifests ROM manifest(s)"

# LICENSE ships with the payload; the loader does not read it, but a
# redistributable archive that carries no licence is not redistributable.
# The cloud-save sign-in credentials, when this build has them (git-ignored;
# release builds write it with scripts/write_cloud_clients.sh).
[ -f "$ROOT/cloud_clients.lua" ] && cp "$ROOT/cloud_clients.lua" "$STAGE/"

for licence in LICENSE LICENSE.MD LICENSE.md; do
  [ -f "$ROOT/$licence" ] && cp "$ROOT/$licence" "$STAGE/" && break
done

# ---------------------------------------------------------------- excludes
# Pruned from the STAGE rather than passed to zip as -x patterns: the two
# forms disagree on how they anchor a leading directory, and a silent
# mismatch here ships a player's ROM.
say "pruning generated content, ROMs and backups"
rm -rf "$STAGE/data/generated" "$STAGE/assets/generated"
# ...and a MOD's generated content, for exactly the same reason.  The two
# paths above are the engine's ROM import; a mod that extracts from a
# cartridge writes its own, under its own folder, and those two rm's do not
# reach it -- STADIUM2_OVERWORLD_MODELS/assets/generated holds 500-odd sprite
# sheets pulled out of a Stadium 2 dump.  A payload is redistributable and
# that art is not, so the rule has to follow the content rather than the
# path it happens to sit at.
#
# This is a RELEASE GATE, not just hygiene. scripts/switch/verify_payload.sh
# rejects the pattern `/(data|assets)/generated/` anywhere in the archive, and
# the payload job that runs it is not continue-on-error -- so a mod folder
# carrying its own extracted art fails the whole release, and every console
# job with it. Pruning here is what keeps that from happening.
#
# No maxdepth: the rule follows the CONTENT, and a mod is free to nest its
# assets however it likes.
#
# Named rather than silent: if a mod ever ships hand-authored art under a
# folder called `generated`, this line is why it vanished, and the build log
# is where that has to be visible.
while IFS= read -r generated; do
  say "pruning mod-generated content: ${generated#$STAGE/}"
  rm -rf "$generated"
done < <(find "$STAGE/mods" -mindepth 2 -type d \
              \( -name generated -o -name baseroms \) 2>/dev/null)
find "$STAGE" -type d -name '.git' -prune -exec rm -rf {} + 2>/dev/null || true

# ...AND A MOD'S OWN DEVELOPMENT MATERIAL, which is the same argument one
# level down.  A prepackaged mod is checked out as its author works on it, so
# its folder holds a great deal that is not the mod: its tests and tools, its
# changelog and design notes, and -- in DRAMATIC SHAPES' case -- an unpacked
# NuGet drop of the OpenXR loader, thirteen megabytes of Windows .dll and .lib
# that LOVE could not load out of a zip even if it wanted to.
#
# Named by SHAPE rather than by mod, so the next prepackaged mod gets the same
# treatment without this list growing.  .gitignore keeps the same set out of
# the repo; this keeps it out of a build made from a working folder, where the
# files are present on disk whatever git thinks of them.
say "pruning mod development material"
while IFS= read -r devdir; do
  say "  ${devdir#$STAGE/}"
  rm -rf "$devdir"
done < <(find "$STAGE/mods" -mindepth 2 -maxdepth 2 -type d \
              \( -name tests -o -name tools -o -name oxr \) 2>/dev/null)
find "$STAGE/mods" -mindepth 2 -maxdepth 2 -type f \
     \( -iname 'CHANGELOG.md' -o -iname '*_PLAN.md' \) -delete 2>/dev/null || true
find "$STAGE" -type f \( \
     -iname '*.gb' -o -iname '*.gbc' -o -iname '*.sav' -o -iname '*.bak' \
  -o -iname '*.love' -o -iname '*.exe' -o -iname '*.zip' \
  -o -name 'rom-cache.complete' -o -name '.DS_Store' \
  \) -delete

# ------------------------------------------------------------- contract
# The same required-entry gate scripts/build.sh applies to its game.love, so
# the shared packer cannot ship a payload the desktop packer would reject.
# tools/map-editor is on this list for the reason it was ADDED to CONTENT:
# it was missing, nothing caught it, and the way that surfaced was a button in
# the shipped editor that drew and silently did nothing (its require is
# pcall'd). A contract entry is what turns that into a failed build instead of
# a bug report.
#
# THE PREPACKAGED MOD IS ON THIS LIST for the reason map-editor is: it was
# missing and nothing caught it.  `mods` has been in CONTENT all along, but a
# CI build starts from a clean checkout and `/mods/*` was in .gitignore -- so
# every release quietly staged nothing and shipped a launcher with an empty
# mods panel.  The failure mode of an absent CONTENT entry is one line in a
# build log ("skipping absent mods") and no other sign at all, which is how
# that lasted.  A contract entry turns it into a failed build.
# EMERALD_3DS_VOXEL's lib/bake (and its recipe) is how a release, which has
# no Python and no generated/, builds the voxels from the player's ROM in
# game: without it the E3DS 3D row draws nothing.
# e3dsint1: the bake follows Emerald 3DS 3410f93 now, so a few of the files
# that path needs (added content, the v2 relief/specs, reliefbin, windows,
# the CC BY-NC-SA licence) are on the contract too: a checkout that lacks
# them fails the build instead of shipping a bake that dies in game.
# e3dsaud1: so are the renderer files lib/Render.lua requires unconditionally
# (Fly, FlySky, Night, NightFx, Shadow): without one the 3D row fails to load.
# e3ds18: and Weather3D, FlashLight (the 3D weather, a dark cave's light).
# e3ds19: and WaterFx, Cave (reflections + glitter, the cave's light + veil).
for required in main.lua conf.lua src/core/Version.lua \
                tools/save-editor/App.lua tools/save-editor/Kit.lua \
                tools/save-editor/panels/Party.lua \
                tools/map-editor/MapEdits.lua \
                tools/map-editor/ModExport.lua \
                tools/map-editor/panels/Preview.lua \
                src/online/hub/Hub.lua \
                src/online/hub/HubThread.lua \
                src/online/LauncherHub.lua \
                mods/DRAMATIC_SHAPE/manifest.json \
                mods/DRAMATIC_SHAPE/main.lua \
                mods/EMERALD_3DS_VOXEL/manifest.json \
                mods/EMERALD_3DS_VOXEL/main.lua \
                mods/EMERALD_3DS_VOXEL/bake/bake.py \
                mods/EMERALD_3DS_VOXEL/lib/BakeJob.lua \
                mods/EMERALD_3DS_VOXEL/lib/BakeThread.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/Bake.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/recipes/BPEE.vtree \
                mods/EMERALD_3DS_VOXEL/lib/bake/recipes/added.vtree \
                mods/EMERALD_3DS_VOXEL/lib/bake/added.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/gen_voxel_relief_v2.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/voxel_building_specs_v2c.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/reliefbin.lua \
                mods/EMERALD_3DS_VOXEL/lib/bake/voxel_windows.lua \
                mods/EMERALD_3DS_VOXEL/lib/TreeArt.lua \
                mods/EMERALD_3DS_VOXEL/lib/Fly.lua \
                mods/EMERALD_3DS_VOXEL/lib/FlySky.lua \
                mods/EMERALD_3DS_VOXEL/lib/Night.lua \
                mods/EMERALD_3DS_VOXEL/lib/NightFx.lua \
                mods/EMERALD_3DS_VOXEL/lib/Shadow.lua \
                mods/EMERALD_3DS_VOXEL/lib/Weather3D.lua \
                mods/EMERALD_3DS_VOXEL/lib/FlashLight.lua \
                mods/EMERALD_3DS_VOXEL/lib/WaterFx.lua \
                mods/EMERALD_3DS_VOXEL/lib/Cave.lua \
                mods/EMERALD_3DS_VOXEL/lib/Swoop.lua \
                mods/EMERALD_3DS_VOXEL/lib/Diorama.lua \
                mods/EMERALD_3DS_VOXEL/lib/BattleFx.lua \
                mods/EMERALD_3DS_VOXEL/lib/LightFx.lua \
                mods/EMERALD_3DS_VOXEL/lib/Swaps.lua \
                mods/EMERALD_3DS_VOXEL/lib/CardPush.lua \
                mods/EMERALD_3DS_VOXEL/lib/CutDiag.lua \
                mods/EMERALD_3DS_VOXEL/lib/Belt.lua \
                mods/EMERALD_3DS_VOXEL/lib/NameTag3D.lua \
                mods/EMERALD_3DS_VOXEL/lib/Clouds.lua \
                mods/EMERALD_3DS_VOXEL/lib/BattleTaunt.lua \
                mods/EMERALD_3DS_VOXEL/lib/BackAnim.lua \
                mods/EMERALD_3DS_VOXEL/lib/SpriteFilter.lua \
                mods/EMERALD_3DS_VOXEL/LICENSE-PORT.md \
                mods/NUZLOCKE/manifest.json \
                mods/NUZLOCKE/main.lua \
                mods/NUZLOCKE/lib/Rules.lua \
                mods/NUZLOCKE/lib/SoulLink.lua \
                src/runmodes/RunModes.lua \
                src/ui/RunSetup.lua; do
  [ -e "$STAGE/$required" ] || fail "payload is missing $required"
done

# ------------------------------------------------------------ version stamp
# The archive's copy only.  A build stamps the release it is producing; a
# plain `pack_love.sh --output x.love` keeps whatever the tree says.
if [ -n "$VERSION" ]; then
  [ -f "$STAGE/src/core/Version.lua" ] || fail "no src/core/Version.lua to stamp"
  say "stamping engine $VERSION"
  # Only the `engine` field, and only its value: every other number in
  # Version.lua is a contract version that a release must not move.
  perl -0pi -e "s/(engine\\s*=\\s*\")[^\"]*(\")/\${1}$VERSION\${2}/" \
    "$STAGE/src/core/Version.lua"
  grep -Eq "engine[[:space:]]*=[[:space:]]*\"${VERSION//./\\.}\"" \
    "$STAGE/src/core/Version.lua" || fail "version stamp did not apply"
fi

# ------------------------------------------------------------------- archive
rm -f "$OUTPUT"
say "writing $OUTPUT"
( cd "$STAGE" && zip -r -q -X "$OUTPUT" . -x '.*' )

[ -f "$OUTPUT" ] || fail "zip produced no archive"

if [ -n "$LISTING" ]; then
  unzip -Z1 "$OUTPUT" > "$LISTING"
  say "listing: $LISTING ($(wc -l < "$LISTING" | tr -d ' ') entries)"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  say "dry run: archive left at $OUTPUT and not installed anywhere"
fi

size="$(wc -c < "$OUTPUT" | tr -d ' ')"
say "OK $(basename "$OUTPUT") ($size bytes)"
