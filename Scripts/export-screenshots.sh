#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
swift "$ROOT_DIR/Tools/ExportScreenshots.swift" "$ROOT_DIR/docs/screenshots"
