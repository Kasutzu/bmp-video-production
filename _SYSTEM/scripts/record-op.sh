#!/usr/bin/env bash
# record-op.sh — Append an operation to the project's RECIPE/ directory and
# PROJECT_LOG.md. Every script that modifies a project video MUST call this
# at the end so the exact parameters are reproducible.
#
# Usage:
#   record-op.sh <client-dir> <op-type> <op-name> <json-payload>
#
#   client-dir    : path to CLIENTS/<ClientName>/
#   op-type       : subtitles | color | transition | animation | audio |
#                   crop | overlay | export | render | other
#   op-name       : short slug, e.g. "livitum-v11-subs"
#   json-payload  : JSON string with ALL parameters used (escape quotes)
#
# Side effects:
#   - Creates CLIENTS/<Client>/RECIPE/<op-type>/<timestamp>_<op-name>.json
#   - Appends one line to CLIENTS/<Client>/PROJECT_LOG.md

set -euo pipefail

CLIENT_DIR="${1:?Usage: record-op.sh <client-dir> <op-type> <op-name> <json-payload>}"
OP_TYPE="${2:?op-type required}"
OP_NAME="${3:?op-name required}"
PAYLOAD="${4:?json-payload required}"

[[ -d "$CLIENT_DIR" ]] || { echo "[record-op] client dir not found: $CLIENT_DIR" >&2; exit 1; }

TS="$(date +%Y%m%d_%H%M%S)"
RECIPE_DIR="$CLIENT_DIR/RECIPE/$OP_TYPE"
LOG_FILE="$CLIENT_DIR/PROJECT_LOG.md"
RECIPE_FILE="$RECIPE_DIR/${TS}_${OP_NAME}.json"

mkdir -p "$RECIPE_DIR"

# Write payload to a temp file so embedded newlines/quotes survive
TMP_PAYLOAD="$(mktemp)"
printf '%s' "$PAYLOAD" > "$TMP_PAYLOAD"

RECIPE_FILE="$RECIPE_FILE" TS="$TS" OP_TYPE="$OP_TYPE" OP_NAME="$OP_NAME" \
TMP_PAYLOAD="$TMP_PAYLOAD" python3 <<'PYEOF'
import json, os, sys
try:
    with open(os.environ['TMP_PAYLOAD']) as f:
        obj = json.load(f)
except Exception as e:
    print(f'[record-op] invalid JSON payload: {e}', file=sys.stderr)
    sys.exit(1)
obj['_meta'] = {
    'timestamp': os.environ['TS'],
    'op_type': os.environ['OP_TYPE'],
    'op_name': os.environ['OP_NAME'],
}
with open(os.environ['RECIPE_FILE'], 'w') as f:
    json.dump(obj, f, indent=2, ensure_ascii=False)
PYEOF
RC=$?
rm -f "$TMP_PAYLOAD"
[[ $RC -eq 0 ]] || exit 1

# Initialize log if missing
if [[ ! -f "$LOG_FILE" ]]; then
  cat > "$LOG_FILE" <<EOF
# Project Log — $(basename "$CLIENT_DIR")

Chronological record of every operation applied to this project.
Each entry points to a recipe file in RECIPE/<type>/ with the exact parameters.

EOF
fi

# Append to log
echo "- $(date '+%Y-%m-%d %H:%M:%S') · **$OP_TYPE** · \`$OP_NAME\` → [\`RECIPE/$OP_TYPE/${TS}_${OP_NAME}.json\`](RECIPE/$OP_TYPE/${TS}_${OP_NAME}.json)" >> "$LOG_FILE"

echo "[record-op] saved: $RECIPE_FILE"
