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

echo "==> macOS Signing"
# Authenticate automatically since script runs natively in user's terminal
SIGNING_IDENTITY=$(security find-identity -v -p codesigning | grep "Developer ID Application" | head -n 1 | awk -F'"' '{print $2}')

if [ -n "$SIGNING_IDENTITY" ]; then
    echo "    Found Developer Identity: $SIGNING_IDENTITY"
    
    echo "    Re-structuring dynamically generated Flutter frameworks to comply with Apple's symlink codesign standards..."
    for framework in "${STAGING_DIR}/Holf.app/Contents/Frameworks/"*.framework; do
        if [ -d "$framework" ]; then
            binary_name=$(basename "$framework" .framework)
            if [ -f "$framework/$binary_name" ] && [ ! -L "$framework/$binary_name" ]; then
                echo "      -> Fixing $binary_name framework tree"
                mkdir -p "$framework/Versions/A"
                mv "$framework/$binary_name" "$framework/Versions/A/"
                
                if [ -d "$framework/Resources" ] && [ ! -L "$framework/Resources" ]; then
                    if [ -d "$framework/Versions/A/Resources" ]; then
                        cp -R "$framework/Resources/"* "$framework/Versions/A/Resources/" 2>/dev/null || true
                        rm -rf "$framework/Resources"
                    else
                        mv "$framework/Resources" "$framework/Versions/A/" 2>/dev/null || true
                    fi
                fi
                
                rm -rf "$framework/Versions/Current" "$framework/Resources" "$framework/$binary_name"
                ln -sf "A" "$framework/Versions/Current"
                ln -sf "Versions/Current/Resources" "$framework/Resources"
                ln -sf "Versions/Current/$binary_name" "$framework/$binary_name"
            fi
        fi
    done
    
    echo "    Cleaning xattr and DS_Store properties to prevent ambiguous bundle format errors..."
    xattr -cr "${STAGING_DIR}/Holf.app"
    find "${STAGING_DIR}/Holf.app" -name ".DS_Store" -delete
    
    echo "    Applying deep code signature to Holf.app..."
    codesign --deep --force --options runtime --timestamp -s "$SIGNING_IDENTITY" "${STAGING_DIR}/Holf.app"
    
    echo "    Re-packaging newly signed DMG..."
    rm -f "${DMG_FILE}"
    hdiutil create -volname "Holf" -srcfolder "${STAGING_DIR}" -ov -format UDZO "${DMG_FILE}" > /dev/null
    
    echo "    Updating SHA512 hash..."
    sha512sum "${DMG_FILE}" > "${DMG_FILE}.sha512"
    echo "    Signing and Packaging Complete!"
else
    echo "    WARNING: Could not find a valid 'Developer ID Application' certificate in your keychain."
    echo "    The app will remain ad-hoc signed."
fi

echo ""
echo "==================================="
echo "  Build complete!"
echo "==================================="
