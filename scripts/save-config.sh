#!/usr/bin/env bash
# Persist einktodo agent credentials to ~/.einktodo/config.json.
# Each flag is optional — passing only some flags merges into existing config.
#
# Usage:
#   save-config.sh --api-key <key> [--base-url <url>] [--device-id <id>] [--legacy-api-key <key>]
#   save-config.sh --base-url https://dev.einktodo.com
#   save-config.sh --device-id cmof...
#   save-config.sh --legacy-api-key cm00...     # for /api/developer/todo
#   save-config.sh --reset                       # wipe the file
set -euo pipefail

CONFIG_DIR="$HOME/.einktodo"
CONFIG_FILE="$CONFIG_DIR/config.json"

mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"

api_key=""
base_url=""
device_id=""
legacy_api_key=""
reset=0

while [ $# -gt 0 ]; do
  case "$1" in
    --api-key) api_key="$2"; shift 2 ;;
    --base-url) base_url="$2"; shift 2 ;;
    --device-id) device_id="$2"; shift 2 ;;
    --legacy-api-key) legacy_api_key="$2"; shift 2 ;;
    --reset) reset=1; shift ;;
    *) echo "unknown flag: $1" >&2; exit 64 ;;
  esac
done

if [ "$reset" -eq 1 ]; then
  rm -f "$CONFIG_FILE"
  echo "config wiped"
  exit 0
fi

# Load existing config, defaulting to empty object.
existing="{}"
if [ -f "$CONFIG_FILE" ]; then
  existing=$(cat "$CONFIG_FILE")
fi

# Build a partial-update object from the supplied flags, then merge with existing.
update=$(jq -n \
  --arg k "$api_key" \
  --arg u "$base_url" \
  --arg d "$device_id" \
  --arg l "$legacy_api_key" \
  '{} + (if $k != "" then {api_key: $k} else {} end)
      + (if $u != "" then {base_url: $u} else {} end)
      + (if $d != "" then {device_id: $d} else {} end)
      + (if $l != "" then {legacy_api_key: $l} else {} end)')

merged=$(jq -n --argjson a "$existing" --argjson b "$update" '$a + $b')

umask 077
printf '%s\n' "$merged" > "$CONFIG_FILE"
chmod 600 "$CONFIG_FILE"

# Echo the resulting state so callers don't have to re-read the file to verify.
# Sensitive fields are masked: only last 4 chars of any *_key are shown.
echo "saved to $CONFIG_FILE"
echo "merged config (keys masked):"
printf '%s\n' "$merged" | jq '
  to_entries
  | map(
      if (.key | endswith("_key")) and (.value | type == "string") then
        .value = "***" + (.value[-4:])
      else . end
    )
  | from_entries'
