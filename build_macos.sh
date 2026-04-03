#!/usr/bin/env bash
# Holf Release Builder for macOS
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

FULL_VERSION=$(grep '^version: ' "${SCRIPT_DIR}/pubspec.yaml" | awk '{print $2}' | tr -d '\r')
PKG_NAME="holf"
FLUTTER="flutter"
ARTIFACTS="${SCRIPT_DIR}/packaging/macos_build/artifacts"
BUILD_DIR="${SCRIPT_DIR}/build/macos/Build/Products/Release"
STAGING_DIR="${SCRIPT_DIR}/packaging/macos_build/staging"

echo "==> Holf macOS Release Builder v${FULL_VERSION}"
mkdir -p "${ARTIFACTS}"
mkdir -p "${STAGING_DIR}"

echo "==> Building Flutter macOS release..."
cd "${SCRIPT_DIR}"
"${FLUTTER}" build macos --release

echo "==> Preparing App Bundle..."
rm -rf "${STAGING_DIR}/Holf.app"
# Xcode generates lowercase "holf.app" natively
cp -r "${BUILD_DIR}/holf.app" "${STAGING_DIR}/Holf.app" || cp -r "${BUILD_DIR}/Holf.app" "${STAGING_DIR}/Holf.app"

echo "==> Creating DMG..."
DMG_FILE="${ARTIFACTS}/${PKG_NAME}_${FULL_VERSION}_macos.dmg"
rm -f "${DMG_FILE}"

if command -v hdiutil > /dev/null 2>&1; then
    # Create the standard macOS Applications folder shortcut 
    # to allow the user to drag the app to install it
    ln -sf /Applications "${STAGING_DIR}/Applications"

    hdiutil create -volname "Holf" -srcfolder "${STAGING_DIR}" -ov -format UDZO "${DMG_FILE}"
else
    echo "    WARNING: hdiutil not found - skipping DMG creation (are you on Linux?)"
    # Fallback to ZIP on Linux for cross-platform convenience
    ZIP_FILE="${ARTIFACTS}/${PKG_NAME}_${FULL_VERSION}_macos.zip"
    cd "${STAGING_DIR}"
    zip -r "${ZIP_FILE}" "Holf.app"
    echo "    Created ZIP archive instead: ${ZIP_FILE}"
fi

echo "==> Generating SHA512 hash..."
if [ -f "${DMG_FILE}" ]; then
    sha512sum "${DMG_FILE}" > "${DMG_FILE}.sha512"
else
    sha512sum "${ZIP_FILE}" > "${ZIP_FILE}.sha512"
fi

echo "==> macOS Signing Deferred"
echo "    Rule 17: GPG signing is disabled for macOS. The app should be signed by an Apple Developer Certificate."

echo ""
echo "==================================="
echo "  Build complete!"
echo "==================================="
