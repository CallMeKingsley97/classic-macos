#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/classic-macos-icon.XXXXXX")"
trap 'rm -rf "${STAGING_DIR}"' EXIT

mkdir -p "${ROOT_DIR}/Resources" "${STAGING_DIR}/AppIcon.iconset"
swift "${ROOT_DIR}/scripts/generate_icon.swift" \
    "${STAGING_DIR}/AppIcon.iconset" "${ROOT_DIR}/Resources/AppIcon.png"
iconutil --convert icns "${STAGING_DIR}/AppIcon.iconset" \
    --output "${ROOT_DIR}/Resources/AppIcon.icns"

echo "Icon ready: ${ROOT_DIR}/Resources/AppIcon.icns"
