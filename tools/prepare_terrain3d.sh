#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="v1.1.0-stable"
WORK_DIR="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/terrain3d-${VERSION}"
ARCHIVE="$WORK_DIR/Terrain3D_${VERSION}.zip"
RELEASE_URL="https://github.com/TokisanGames/Terrain3D/releases/download/${VERSION}/Terrain3D_${VERSION}.zip"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
curl --fail --location --retry 3 "$RELEASE_URL" --output "$ARCHIVE"
unzip -q "$ARCHIVE" -d "$WORK_DIR/release"

PLUGIN_CFG="$(find "$WORK_DIR/release" -type f -path '*/addons/terrain_3d/plugin.cfg' -print -quit)"
if [[ -z "$PLUGIN_CFG" ]]; then
  echo "Could not find addons/terrain_3d/plugin.cfg in the pinned Terrain3D release archive." >&2
  exit 1
fi

ADDON_SOURCE="${PLUGIN_CFG%/plugin.cfg}"
mkdir -p "$ROOT/addons"
rm -rf "$ROOT/addons/terrain_3d"
cp -a "$ADDON_SOURCE" "$ROOT/addons/terrain_3d"

# Upstream recommends source builds for Steam Deck. Build both editor/debug
# and release Linux x86_64 libraries from the exact same pinned tag.
if [[ "${BUILD_LINUX_FROM_SOURCE:-1}" == "1" ]]; then
  git clone --depth 1 --branch "$VERSION" --recurse-submodules \
    https://github.com/TokisanGames/Terrain3D.git "$WORK_DIR/source"
  (
    cd "$WORK_DIR/source"
    scons platform=linux target=template_debug
    scons platform=linux target=template_release
  )
  mkdir -p "$ROOT/addons/terrain_3d/bin"
  cp "$WORK_DIR/source"/project/addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so \
    "$ROOT/addons/terrain_3d/bin/"
  cp "$WORK_DIR/source"/project/addons/terrain_3d/bin/libterrain.linux.release.x86_64.so \
    "$ROOT/addons/terrain_3d/bin/"
fi

test -s "$ROOT/addons/terrain_3d/plugin.cfg"
test -s "$ROOT/addons/terrain_3d/terrain.gdextension"
test -s "$ROOT/addons/terrain_3d/bin/libterrain.linux.debug.x86_64.so"
test -s "$ROOT/addons/terrain_3d/bin/libterrain.linux.release.x86_64.so"
test -s "$ROOT/addons/terrain_3d/bin/libterrain.windows.release.x86_64.dll"
test -s "$ROOT/addons/terrain_3d/bin/libterrain.macos.release.framework/libterrain.macos.release"

echo "Prepared Terrain3D $VERSION in addons/terrain_3d"
