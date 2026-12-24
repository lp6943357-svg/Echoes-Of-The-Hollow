#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="4.5.1"
GODOT_DIR="$PWD/.godot-web-toolchain"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
mkdir -p "$GODOT_DIR" "$TEMPLATE_DIR" build/web

if [ ! -x "$GODOT_DIR/godot" ]; then
  curl -fL --retry 3 "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" -o "$GODOT_DIR/godot.zip"
  unzip -oq "$GODOT_DIR/godot.zip" -d "$GODOT_DIR"
  mv "$GODOT_DIR/Godot_v${GODOT_VERSION}-stable_linux.x86_64" "$GODOT_DIR/godot"
  chmod +x "$GODOT_DIR/godot"
fi

if [ ! -f "$TEMPLATE_DIR/web_nothreads_release.zip" ]; then
  curl -fL --retry 3 "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz" -o "$GODOT_DIR/templates.tpz"
  unzip -oq "$GODOT_DIR/templates.tpz" "templates/web_nothreads_release.zip" "templates/web_nothreads_debug.zip" -d "$GODOT_DIR/templates"
  cp "$GODOT_DIR/templates/templates/web_nothreads_release.zip" "$TEMPLATE_DIR/web_nothreads_release.zip"
  cp "$GODOT_DIR/templates/templates/web_nothreads_debug.zip" "$TEMPLATE_DIR/web_nothreads_debug.zip"
fi

# Import assets and scripts before running the same gameplay regression suite as CI.
"$GODOT_DIR/godot" --headless --editor --path . --quit
"$GODOT_DIR/godot" --headless --path . --script res://tests/smoke_test.gd
"$GODOT_DIR/godot" --headless --path . --export-release "Web" build/web/index.html
test -s build/web/index.html
