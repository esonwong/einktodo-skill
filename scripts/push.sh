#!/usr/bin/env bash
# Tiny convenience wrapper for the einktodo agent display API.
# Reads credentials from ~/.einktodo/config.json (managed by save-config.sh).
#
# Usage:
#   cat payload.json | scripts/push.sh
#   echo '{"root":{"type":"text","text":"hi"}}' | scripts/push.sh
set -euo pipefail

CONFIG="$HOME/.einktodo/config.json"
if [ ! -f "$CONFIG" ]; then
  echo "no config at $CONFIG — run save-config.sh --api-key <key> first" >&2
  exit 64
fi

api_key=$(jq -r '.api_key // empty' "$CONFIG")
base_url=$(jq -r '.base_url // empty' "$CONFIG")
base_url=${base_url:-https://www.einktodo.com}

if [ -z "$api_key" ]; then
  echo "config $CONFIG is missing api_key — run save-config.sh --api-key <key>" >&2
  exit 64
fi

curl -sS \
  -X POST \
  -H "Authorization: Bearer ${api_key}" \
  -H "Content-Type: application/json" \
  -d @- \
  "${base_url}/api/agent/display"
