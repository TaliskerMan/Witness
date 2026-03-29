#!/usr/bin/env bash
# Holf Release Builder for Linux
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

if [ -f pubspec.yaml ]; then
    CURRENT_VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}' | tr -d '\r')
    VERSION="${CURRENT_VERSION%+*}"
    BUILD_SUFFIX="${CURRENT_VERSION#*+}"
else
    echo "pubspec.yaml not found!"
    exit 1
fi
PKG_NAME="holf"
FLUTTER="flutter"
ARTIFACTS="${SCRIPT_DIR}/packaging/linux_build/artifacts"
BUILD_DIR="${SCRIPT_DIR}/build/linux/x64/release/bundle"
DEB_ROOT="${SCRIPT_DIR}/packaging/linux_build/deb_pkg"

echo "==> Holf Linux Release Builder v${VERSION}"
mkdir -p "${ARTIFACTS}"

echo "==> Building Flutter Linux release..."
cd "${SCRIPT_DIR}"
"${FLUTTER}" build linux --release

echo "==> Preparing DEB package structure..."
rm -rf "${DEB_ROOT}"
mkdir -p "${DEB_ROOT}/DEBIAN"
mkdir -p "${DEB_ROOT}/usr/bin"
mkdir -p "${DEB_ROOT}/usr/lib/holf"
mkdir -p "${DEB_ROOT}/usr/share/applications"
mkdir -p "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps"
mkdir -p "${DEB_ROOT}/usr/share/doc/holf"

echo "==> Copying build artifacts..."
# Copy the main binary
cp "${BUILD_DIR}/holf" "${DEB_ROOT}/usr/lib/holf/holf"
# Copy shared data (Flutter libs and data dir)
cp -r "${BUILD_DIR}/lib/." "${DEB_ROOT}/usr/lib/holf/lib/"
cp -r "${BUILD_DIR}/data/." "${DEB_ROOT}/usr/lib/holf/data/"

# Wrapper script
cat > "${DEB_ROOT}/usr/bin/holf" << 'WRAPPER'
#!/bin/bash
exec /usr/lib/holf/holf "$@"
WRAPPER
chmod +x "${DEB_ROOT}/usr/bin/holf"

# Desktop file
cat > "${DEB_ROOT}/usr/share/applications/holf.desktop" << 'DESKTOP'
[Desktop Entry]
Name=Holf
Comment=Nordheim Secure Vault
Exec=/usr/bin/holf
Icon=holf
Terminal=false
Type=Application
Categories=Security;
StartupWMClass=com.nordheim.holf
DESKTOP

# Copyright
if [ -f "${SCRIPT_DIR}/LICENSE" ]; then
    cp "${SCRIPT_DIR}/LICENSE" "${DEB_ROOT}/usr/share/doc/holf/copyright"
fi

# Icon
if [ -f "${SCRIPT_DIR}/data/Holf.png" ]; then
    cp "${SCRIPT_DIR}/data/Holf.png" \
       "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps/holf.png"
fi

echo "==> Generating DEBIAN/control file..."
INSTALLED_SIZE=$(du -sk "${DEB_ROOT}" | awk '{print $1}')
cat > "${DEB_ROOT}/DEBIAN/control" << CONTROL
Package: holf
Version: ${VERSION}-${BUILD_SUFFIX}
Architecture: amd64
Maintainer: Chuck Talk <chuck@nordheim.online>
Priority: optional
Installed-Size: ${INSTALLED_SIZE}
Description: Nordheim Secure Vault
 Holf (formerly Skjaldborg) is a secure, offline-first vault application 
 using zero-knowledge encryption, Argon2id, and standard TOTP for 2FA.
CONTROL

echo "==> Building .deb package..."
DEB_FILE="${ARTIFACTS}/${PKG_NAME}_${VERSION}-${BUILD_SUFFIX}_amd64.deb"
dpkg-deb --build --root-owner-group "${DEB_ROOT}" "${DEB_FILE}"

echo "==> Generating SHA512 hash..."
sha512sum "${DEB_FILE}" > "${DEB_FILE}.sha512"

echo "==> Signing .deb with GPG..."
if command -v gpg > /dev/null 2>&1; then
    gpg --local-user chuck@nordheim.online --detach-sign --armor "${DEB_FILE}"
    echo "    Signed: ${DEB_FILE}.asc"
    gpg --export -a chuck@nordheim.online > "${ARTIFACTS}/chuck_pubkey.asc"
    echo "    Pubkey: ${ARTIFACTS}/chuck_pubkey.asc"
else
    echo "    WARNING: gpg not found - package NOT signed!"
fi

echo ""
echo "==================================="
echo "  Build complete!"
echo "  Package : ${DEB_FILE}"
echo "  SHA512  : ${DEB_FILE}.sha512"
echo "  GPG sig : ${DEB_FILE}.asc"
echo "==================================="
