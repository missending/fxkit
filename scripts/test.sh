#!/usr/bin/env sh
set -e
LUA="${LUA:-lua}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec "$LUA" "$ROOT/tests/run.lua"
