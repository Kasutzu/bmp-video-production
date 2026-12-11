#!/usr/bin/env bash
# promote-recipe.sh — Promote a project recipe to a reusable global preset.
#
# Usage:
#   promote-recipe.sh <recipe-file.json> <preset-name>
#
# Example:
#   promote-recipe.sh CLIENTS/Livitum/RECIPE/subtitles/20260415_foo.json livitum-v11-subs
#
# Copies the recipe to _SYSTEM/presets/recipes/<op-type>/<preset-name>.json

set -euo pipefail

RECIPE="${1:?Usage: promote-recipe.sh <recipe-file.json> <preset-name>}"
NAME="${2:?preset name required}"

[[ -f "$RECIPE" ]] || { echo "recipe not found: $RECIPE" >&2; exit 1; }

OP_TYPE="$(python3 -c "import json; print(json.load(open('$RECIPE'))['_meta']['op_type'])")"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEST_DIR="$ROOT/_SYSTEM/presets/recipes/$OP_TYPE"
mkdir -p "$DEST_DIR"
DEST="$DEST_DIR/$NAME.json"

cp "$RECIPE" "$DEST"
echo "[promote] $RECIPE → $DEST"
