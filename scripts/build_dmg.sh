#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="ClassicMacOS"
RAW_VERSION="${1:-1.0.0}"
VERSION="${RAW_VERSION#v}"
TAG_VERSION="v${VERSION}"
DIST_DIR="${ROOT_DIR}/dist"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
STAGING_DIR="${DIST_DIR}/dmg-staging"
DMG_NAME="${APP_NAME}-${TAG_VERSION}.dmg"
DMG_PATH="${DIST_DIR}/${DMG_NAME}"
SHA_PATH="${DMG_PATH}.sha256"

bash "${ROOT_DIR}/scripts/build_app.sh" "${VERSION}"

rm -rf "${STAGING_DIR}" "${DMG_PATH}" "${SHA_PATH}"
mkdir -p "${STAGING_DIR}"

cp -R "${APP_BUNDLE}" "${STAGING_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGING_DIR}/Applications"

hdiutil create \
    -volname "${APP_NAME} ${TAG_VERSION}" \
    -srcfolder "${STAGING_DIR}" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    "${DMG_PATH}"

rm -rf "${STAGING_DIR}"

(cd "${DIST_DIR}" && shasum -a 256 "${DMG_NAME}" > "${DMG_NAME}.sha256")

echo "DMG ready: ${DMG_PATH}"
cat "${SHA_PATH}"
