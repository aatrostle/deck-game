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

# The pinned upstream editor addon assumes a GUI editor setting and an active
# Terrain3D node during export. Headless CI has neither; guard those accesses
# so importing/exporting an unselected terrain remains clean.
python3 - "$ROOT/addons/terrain_3d/src/double_slider.gd" "$ROOT/addons/terrain_3d/src/export_plugin.gd" <<'PY'
from pathlib import Path
import sys

slider = Path(sys.argv[1])
text = slider.read_text()
old = 'var ds: int = es.get_setting("interface/editor/display_scale")'
new = 'var ds_value: Variant = es.get_setting("interface/editor/display_scale")\n\tvar ds: int = 2 if ds_value == null else int(ds_value)'
if old not in text:
    raise SystemExit(f"Expected Terrain3D display-scale line not found in {slider}")
slider.write_text(text.replace(old, new, 1))

export_plugin = Path(sys.argv[2])
text = export_plugin.read_text()
old = '_hash = plugin.terrain.get_version()'
new = '_hash = plugin.terrain.get_version() if is_instance_valid(plugin) and is_instance_valid(plugin.terrain) else "Terrain3D"'
if old not in text:
    raise SystemExit(f"Expected Terrain3D export hash line not found in {export_plugin}")
export_plugin.write_text(text.replace(old, new, 1))
PY

# Upstream recommends source builds for Steam Deck. Build both editor/debug
# and release Linux x86_64 libraries from the exact same pinned tag.
# SCons' signature-based cache safely reuses individual build outputs when
# their inputs and build actions are unchanged across clean CI runners.
if [[ "${BUILD_LINUX_FROM_SOURCE:-1}" == "1" ]]; then
  git clone --depth 1 --branch "$VERSION" --recurse-submodules \
    https://github.com/TokisanGames/Terrain3D.git "$WORK_DIR/source"
  SCONS_CACHE_DIR="${SCONS_CACHE_DIR:-$HOME/.cache/scons}"
  mkdir -p "$SCONS_CACHE_DIR"
  (
    cd "$WORK_DIR/source"
    scons --cache-dir "$SCONS_CACHE_DIR" platform=linux target=template_debug
    scons --cache-dir "$SCONS_CACHE_DIR" platform=linux target=template_release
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
