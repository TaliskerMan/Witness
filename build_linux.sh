#!/usr/bin/env bash
# Witness Release Builder for Linux
# Enforces packaging standards and GPG signing

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKFLOW_TOOLS_DIR="$(cd "${SCRIPT_DIR}/../workflow-tools" 2>/dev/null && pwd || echo "")"
if [[ -n "$WORKFLOW_TOOLS_DIR" ]] && [[ -f "${WORKFLOW_TOOLS_DIR}/increment_build.py" ]]; then
    python3 "${WORKFLOW_TOOLS_DIR}/increment_build.py" "${SCRIPT_DIR:-.}"
else
    echo "Warning: workflow-tools/increment_build.py not found, skipping increment"
fi

cd "${SCRIPT_DIR}"

if [[ -f witness_app/pubspec.yaml ]]; then
    CURRENT_VERSION=$(grep '^version:' witness_app/pubspec.yaml | awk '{print $2}' | tr -d '\r')
    VERSION="${CURRENT_VERSION%+*}"
    BUILD_SUFFIX="${CURRENT_VERSION#*+}"
else
    echo "witness_app/pubspec.yaml not found!"
    exit 1
fi
PKG_NAME="witness"
FLUTTER="flutter"
ARTIFACTS="${SCRIPT_DIR}/packaging/linux_build/artifacts"
BUILD_DIR="${SCRIPT_DIR}/witness_app/build/linux/x64/release/bundle"
DEB_ROOT="${SCRIPT_DIR}/packaging/linux_build/deb_pkg"

echo "==> Witness Linux Release Builder v${VERSION}"
mkdir -p "${ARTIFACTS}"

echo "==> Building Flutter Linux release..."
cd "${SCRIPT_DIR}/witness_app"
"${FLUTTER}" build linux --release

echo "==> Preparing DEB package structure..."
rm -rf "${DEB_ROOT}"
mkdir -p "${DEB_ROOT}/DEBIAN"
mkdir -p "${DEB_ROOT}/usr/bin"
mkdir -p "${DEB_ROOT}/usr/lib/witness"
mkdir -p "${DEB_ROOT}/usr/share/applications"
for SIZE in 16 24 32 48 64 128 256 512; do
    mkdir -p "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps"
done
mkdir -p "${DEB_ROOT}/usr/share/doc/witness"

echo "==> Copying build artifacts..."
# Copy the main binary
cp "${BUILD_DIR}/witness_app" "${DEB_ROOT}/usr/lib/witness/witness"
# Copy shared data (Flutter libs and data dir)
cp -r "${BUILD_DIR}/lib/." "${DEB_ROOT}/usr/lib/witness/lib/"
cp -r "${BUILD_DIR}/data/." "${DEB_ROOT}/usr/lib/witness/data/"

# Copy Python backend script
cp "${SCRIPT_DIR}/Witness.py" "${DEB_ROOT}/usr/lib/witness/Witness.py"
chmod +x "${DEB_ROOT}/usr/lib/witness/Witness.py"

# Wrapper script (so /usr/bin/witness works)
cat > "${DEB_ROOT}/usr/bin/witness" << 'WRAPPER'
#!/bin/bash
exec /usr/lib/witness/witness "$@"
WRAPPER
chmod +x "${DEB_ROOT}/usr/bin/witness"

# Desktop file
cat > "${DEB_ROOT}/usr/share/applications/witness.desktop" << 'DESKTOP'
[Desktop Entry]
Name=Witness
Comment=Workstation Security Dashboard
Exec=/usr/bin/witness
Icon=witness
Terminal=false
Type=Application
Categories=Security;System;
StartupWMClass=witness_app
DESKTOP

# Icon (CP-ChangeComments: Updated to convert witnessprod.png to all hicolor sizes)
SRC_ICON="${SCRIPT_DIR}/assets/witnessprod.png"
if [[ ! -f "${SRC_ICON}" ]]; then
    SRC_ICON="${SCRIPT_DIR}/assets/witness.png"
fi

if [[ -f "${SRC_ICON}" ]]; then
    if command -v convert >/dev/null 2>&1; then
        for SIZE in 16 24 32 48 64 128 256 512; do
            convert "${SRC_ICON}" -resize "${SIZE}x${SIZE}" "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps/witness.png"
        done
    else
        for SIZE in 16 24 32 48 64 128 256 512; do
            cp "${SRC_ICON}" "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps/witness.png"
        done
    fi
fi

# Copyright
if [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
    cp "${SCRIPT_DIR}/LICENSE" "${DEB_ROOT}/usr/share/doc/witness/copyright"
fi

echo "==> Generating DEBIAN/control file..."
INSTALLED_SIZE=$(du -sk "${DEB_ROOT}" | awk '{print $1}')
cat > "${DEB_ROOT}/DEBIAN/control" << CONTROL
Package: witness
Version: ${VERSION}-${BUILD_SUFFIX}
Architecture: amd64
Maintainer: Chuck Talk <chuck@nordheim.online>
Priority: optional
Installed-Size: ${INSTALLED_SIZE}
Description: Workstation Security Dashboard
 Witness is an advanced, smart workstation checkup tool designed to provide
 a healthy balance of robust security checks and realism for workstation protection.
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
