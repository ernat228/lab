#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <level>" >&2
  exit 1
fi

level="$1"

if [[ ! "$level" =~ ^[0-9]+$ ]] || (( level < 0 || level > 34 )); then
  echo "Error: level must be an integer between 0 and 34." >&2
  exit 1
fi

exec ssh "bandit${level}@bandit.labs.overthewire.org" -p 2220
