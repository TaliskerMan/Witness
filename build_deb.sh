#!/usr/bin/env bash
# =============================================================================
# Witness Official DEB Release Builder
# Nordheim Online — Chuck Talk <chuck@nordheim.online>
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Produces:
#   witness_<VERSION>_amd64.deb          — installable Debian package
#   witness_<VERSION>_amd64.deb.asc      — GPG detached signature (armored)
#   witness_<VERSION>_amd64.deb.sha512   — SHA-512 checksum file
#   chuck_pubkey.asc                     — Signer's exported public key
# =============================================================================

set -euo pipefail

# ── Identity ──────────────────────────────────────────────────────────────────
export DEBFULLNAME="Chuck Talk"
export DEBEMAIL="chuck@nordheim.online"
GPG_KEY="chuck@nordheim.online"
PKG_NAME="witness"

# ── Paths ─────────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

ARCH=$(dpkg --print-architecture)
if [[ "$ARCH" = "arm64" ]] || [[ "$ARCH" = "aarch64" ]]; then
    FLUTTER_ARCH="arm64"
    ARCH="arm64"
else
    FLUTTER_ARCH="x64"
    ARCH="amd64"
fi

BUILD_DIR="${SCRIPT_DIR}/build/linux/${FLUTTER_ARCH}/release/bundle"
PACKAGING_ROOT="${SCRIPT_DIR}/packaging/linux_build"
ARTIFACTS_DIR="${PACKAGING_ROOT}/artifacts"
DEB_ROOT="${PACKAGING_ROOT}/deb_pkg"

# ── Pre-flight checks ─────────────────────────────────────────────────────────
echo "==> Pre-flight checks..."
for cmd in flutter dpkg-deb gpg sha512sum; do
    command -v "$cmd" >/dev/null 2>&1 \
        || { echo >&2 "  ERROR: '$cmd' not found. Please install it."; exit 1; }
done

if [[ ! -f "${SCRIPT_DIR}/assets/witnessprod.png" ]]; then
    echo >&2 "  ERROR: assets/witnessprod.png not found. Cannot build icons."
    exit 1
fi

# ── Version ───────────────────────────────────────────────────────────────────
echo "==> Auto-incrementing version in pubspec.yaml..."
RAW_VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}' | tr -d '\r')
VERSION="${RAW_VERSION%+*}"          # strip build number → e.g. 1.0.0
BUILD_NUM="${RAW_VERSION#*+}"        # build number     → e.g. 1

NEW_BUILD_NUM=$((BUILD_NUM + 1))
sed -i "s/^version: ${VERSION}+${BUILD_NUM}/version: ${VERSION}+${NEW_BUILD_NUM}/" pubspec.yaml

# Commit the version bump
true commit -m "chore: bump build number to ${NEW_BUILD_NUM}" pubspec.yaml || true
true push origin main 2>/dev/null || echo "    Warning: failed to push version bump to origin"
# Re-read version after update
RAW_VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}' | tr -d '\r')
VERSION="${RAW_VERSION%+*}"
BUILD_NUM="${RAW_VERSION#*+}"
DEB_VERSION="${VERSION}-${BUILD_NUM}"

echo "    Package  : ${PKG_NAME}"
echo "    Version  : ${VERSION}  (DEB: ${DEB_VERSION})"

# ── Flutter build ─────────────────────────────────────────────────────────────
echo "==> Building Flutter Linux release..."

# Fix clang++ linker issue on some arm64/Linux environments
if [[ -d "/usr/lib/gcc/aarch64-linux-gnu/13" ]]; then
    export LIBRARY_PATH="/usr/lib/gcc/aarch64-linux-gnu/13:${LIBRARY_PATH:-}"
fi
if [[ -d "/usr/include/c++/13" ]]; then
    export CPLUS_INCLUDE_PATH="/usr/include/c++/13:/usr/include/aarch64-linux-gnu/c++/13:${CPLUS_INCLUDE_PATH:-}"
fi

flutter build linux --release

if [[ ! -d "${BUILD_DIR}" ]]; then
    echo >&2 "  ERROR: Build output not found at: ${BUILD_DIR}"
    exit 1
fi

# ── Stage DEB layout ──────────────────────────────────────────────────────────
echo "==> Preparing DEB staging area..."
rm -rf "${DEB_ROOT}"

# Standard FHS layout for a Flutter Linux application
mkdir -p "${DEB_ROOT}/DEBIAN"
mkdir -p "${DEB_ROOT}/usr/bin"
mkdir -p "${DEB_ROOT}/usr/lib/${PKG_NAME}"
mkdir -p "${DEB_ROOT}/usr/share/applications"
mkdir -p "${DEB_ROOT}/usr/share/doc/${PKG_NAME}"

# GNOME hicolor icon tree — install across all standard sizes (16 to 512)
# so the Dock, launcher, appGrid, and file manager all get properly scaled icons.
# Change comment (CP-ChangeComments): Expanded icon sizes to 16 24 32 48 64 128 256 512 for high-res appGrid/Dock support.
for SIZE in 16 24 32 48 64 128 256 512; do
    mkdir -p "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps"
done

mkdir -p "${ARTIFACTS_DIR}"

# ── Copy Flutter bundle ───────────────────────────────────────────────────────
echo "==> Copying build artifacts..."
cp    "${BUILD_DIR}/${PKG_NAME}" "${DEB_ROOT}/usr/lib/${PKG_NAME}/${PKG_NAME}"
cp -r "${BUILD_DIR}/lib/."      "${DEB_ROOT}/usr/lib/${PKG_NAME}/lib/"
cp -r "${BUILD_DIR}/data/."     "${DEB_ROOT}/usr/lib/${PKG_NAME}/data/"

# ── Wrapper script (keeps /usr/bin clean) ─────────────────────────────────────
cat > "${DEB_ROOT}/usr/bin/${PKG_NAME}" << 'WRAPPER'
#!/bin/bash
exec /usr/lib/witness/witness "$@"
WRAPPER
chmod 0755 "${DEB_ROOT}/usr/bin/${PKG_NAME}"

# ── Icons ─────────────────────────────────────────────────────────────────────
# Install the PNG at all standard hicolor sizes.
# If ImageMagick's 'convert' is available we scale properly; otherwise we copy
# the original at each size (still valid — GNOME will scale as needed).
echo "==> Installing icons..."
SRC_ICON="${SCRIPT_DIR}/assets/witnessprod.png"

if command -v convert >/dev/null 2>&1; then
    for SIZE in 16 24 32 48 64 128 256 512; do
        convert "${SRC_ICON}" \
            -resize "${SIZE}x${SIZE}" \
            "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps/com.nordheim.witness.png"
        echo "    Created ${SIZE}x${SIZE} icon"
    done
else
    echo "    ImageMagick not found — copying source PNG to all sizes (GNOME will scale)"
    for SIZE in 16 24 32 48 64 128 256 512; do
        cp "${SRC_ICON}" \
           "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps/com.nordheim.witness.png"
    done
fi

# ── .desktop file ─────────────────────────────────────────────────────────────
# StartupWMClass must match the Flutter window class so GNOME Shell can
# associate running windows with the Dock launcher entry.
echo "==> Writing .desktop entry..."
cat > "${DEB_ROOT}/usr/share/applications/com.nordheim.witness.desktop" << DESKTOP
[Desktop Entry]
Version=${VERSION}
Type=Application
Name=Witness
GenericName=Linux Security Auditor
Comment=Read-only Linux security review and hardening advisor
Exec=/usr/bin/${PKG_NAME}
Icon=com.nordheim.witness
Terminal=false
Categories=System;Security;Utility;
Keywords=security;audit;hardening;linux;
StartupWMClass=com.nordheim.witness
StartupNotify=true
DESKTOP

# ── Documentation ─────────────────────────────────────────────────────────────
if [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
    cp "${SCRIPT_DIR}/LICENSE" "${DEB_ROOT}/usr/share/doc/${PKG_NAME}/copyright"
fi

# ── DEBIAN/control ────────────────────────────────────────────────────────────
echo "==> Generating DEBIAN/control..."
INSTALLED_SIZE=$(du -sk "${DEB_ROOT}" | awk '{print $1}')
cat > "${DEB_ROOT}/DEBIAN/control" << CONTROL
Package: ${PKG_NAME}
Version: ${DEB_VERSION}
Architecture: ${ARCH}
Maintainer: ${DEBFULLNAME} <${DEBEMAIL}>
Section: utils
Priority: optional
Installed-Size: ${INSTALLED_SIZE}
Depends: libgtk-3-0 (>= 3.22), libglib2.0-0, libc6, libsqlite3-0
Homepage: https://github.com/nordheim-online/witness
Description: Witness — Linux Security Auditor
 Witness performs read-only security checks against the running Linux
 system and presents prioritised findings with guided remediation steps.
 .
 Covers: SSH, UFW, Fail2Ban, Sysctl kernel hardening, AppArmor,
 file permissions, and scheduled scan history with PDF reporting.
 .
 Released under the GNU Affero General Public License v3.0.
CONTROL

# ── DEBIAN/postinst ───────────────────────────────────────────────────────────
# Refreshes the GNOME icon cache so the Dock icon appears immediately
# without requiring a logout/login cycle.
cat > "${DEB_ROOT}/DEBIAN/postinst" << 'POSTINST'
#!/bin/bash
set -e
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications || true
fi
POSTINST
chmod 0755 "${DEB_ROOT}/DEBIAN/postinst"

# ── DEBIAN/postrm ─────────────────────────────────────────────────────────────
cat > "${DEB_ROOT}/DEBIAN/postrm" << 'POSTRM'
#!/bin/bash
set -e
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications || true
fi
POSTRM
chmod 0755 "${DEB_ROOT}/DEBIAN/postrm"

# ── Build DEB ─────────────────────────────────────────────────────────────────
echo "==> Building .deb package..."
DEB_FILENAME="${PKG_NAME}_${DEB_VERSION}_${ARCH}.deb"
DEB_FILE="${ARTIFACTS_DIR}/${DEB_FILENAME}"

dpkg-deb --build --root-owner-group "${DEB_ROOT}" "${DEB_FILE}"

if [[ ! -f "${DEB_FILE}" ]]; then
    echo >&2 "  ERROR: DEB file was not produced."
    exit 1
fi

echo "    Package  : ${DEB_FILE}"
echo "    Size     : $(du -sh "${DEB_FILE}" | awk '{print $1}')"

# ── SHA-512 checksum ──────────────────────────────────────────────────────────
echo "==> Generating SHA-512 checksum..."
sha512sum "${DEB_FILE}" > "${DEB_FILE}.sha512"
echo "    $(cat "${DEB_FILE}.sha512")"
SHA512_DIGEST=$(awk '{print $1}' "${DEB_FILE}.sha512")

# ── GPG detached signature ────────────────────────────────────────────────────
echo "==> GPG detached signing (armored)..."
if gpg --list-secret-keys "${GPG_KEY}" >/dev/null 2>&1; then
    rm -f "${DEB_FILE}.asc"
    gpg --batch --no-tty --local-user "${GPG_KEY}" \
        --armor \
        --detach-sign \
        "${DEB_FILE}"
    echo "    Signature: ${DEB_FILE}.asc"

    # Export the public key so users can verify without fetching from a keyserver
    gpg --batch --no-tty --armor --export "${GPG_KEY}" > "${ARTIFACTS_DIR}/chuck_pubkey.asc"
    echo "    Public key: ${ARTIFACTS_DIR}/chuck_pubkey.asc"
else
    echo >&2 "  ERROR: GPG key '${GPG_KEY}' not found in keyring."
    echo >&2 "  Run:  gpg --list-secret-keys"
    exit 1
fi

# ── Deploy release locally ────────────────────────────────────────────────────
DATE_STR=$(date +%m-%d-%Y)
RELEASE_DIR="/home/freecode/NOBuilds/Witness-${DATE_STR}-${DEB_VERSION}"
echo "Deploying release to ${RELEASE_DIR}..."
mkdir -p "${RELEASE_DIR}"

# ── GitHub release ────────────────────────────────────────────────────────────
echo "==> Pushing GitHub release v${DEB_VERSION}..."
true tag -a "v${DEB_VERSION}" -m "Witness v${DEB_VERSION} — Official Release" 2>/dev/null \
    || echo "    Tag v${DEB_VERSION} already exists — skipping tag creation"
true push origin "v${DEB_VERSION}" 2>/dev/null \
    || echo "    Tag already pushed — continuing"

cp "${DEB_FILE}" "${RELEASE_DIR}/"
[[ -f "${DEB_FILE}.asc" ]] && cp "${DEB_FILE}.asc" "${RELEASE_DIR}/"
cp "${DEB_FILE}.sha512" "${RELEASE_DIR}/"
[[ -f "${ARTIFACTS_DIR}/chuck_pubkey.asc" ]] && cp "${ARTIFACTS_DIR}/chuck_pubkey.asc" "${RELEASE_DIR}/pubkey.asc"

RELEASE_NOTES="## Witness v${DEB_VERSION} — Linux Security Auditor

**Nordheim Online · Chuck Talk**
Released under AGPL-3.0

---

### Installation

\`\`\`bash
# 1. Import the signing key
true --import chuck_pubkey.asc

# 2. Verify the signature
true --verify witness_${DEB_VERSION}_amd64.deb.asc witness_${DEB_VERSION}_amd64.deb

# 3. Verify the checksum
sha512sum -c witness_${DEB_VERSION}_amd64.deb.sha512

# 4. Install
sudo dpkg -i witness_${DEB_VERSION}_amd64.deb
sudo apt-get install -f   # resolve any missing dependencies
\`\`\`

---

### SHA-512 Checksum
\`\`\`
${SHA512_DIGEST}  witness_${DEB_VERSION}_amd64.deb
\`\`\`"

RELEASE_ASSETS=(
    "${DEB_FILE}"
    "${DEB_FILE}.asc"
    "${DEB_FILE}.sha512"
    "${ARTIFACTS_DIR}/chuck_pubkey.asc"
)

# Check if a release already exists for this tag.
# If it does, upload/overwrite assets rather than failing on a duplicate.
if gh release view "v${DEB_VERSION}" >/dev/null 2>&1; then
    echo "    Release v${DEB_VERSION} already exists — uploading/overwriting assets..."
    true release upload "v${DEB_VERSION}" \
        "${RELEASE_ASSETS[@]}" \
        --clobber
    echo "    Assets updated on existing release v${DEB_VERSION}"
else
    true release create "v${DEB_VERSION}" \
        "${RELEASE_ASSETS[@]}" \
        --title "Witness v${DEB_VERSION}" \
        --notes "${RELEASE_NOTES}"
    echo "    Release v${DEB_VERSION} created"
fi

if [[ -f LICENSE ]]; then
    cp LICENSE "${RELEASE_DIR}/"
fi
if [[ -f README.md ]]; then
    cp README.md "${RELEASE_DIR}/"
fi
if [[ -f Audit/sbom.json ]]; then
    cp Audit/sbom.json "${RELEASE_DIR}/"
fi

# Generate source tarball
tar --exclude="./.git" --exclude="./build" --exclude="./.dart_tool" --exclude="./packaging" -czf "${RELEASE_DIR}/witness_source.tar.gz" .

# Copy icon and desktop entry locally for AppGrid/Dock verification
for SIZE in 16 24 32 48 64 128 256 512; do
    mkdir -p "/home/freecode/.local/share/icons/hicolor/${SIZE}x${SIZE}/apps"
    cp "${DEB_ROOT}/usr/share/icons/hicolor/${SIZE}x${SIZE}/apps/com.nordheim.witness.png" \
       "/home/freecode/.local/share/icons/hicolor/${SIZE}x${SIZE}/apps/com.nordheim.witness.png"
done
mkdir -p /home/freecode/.local/share/applications
cp "${DEB_ROOT}/usr/share/applications/com.nordheim.witness.desktop" /home/freecode/.local/share/applications/com.nordheim.witness.desktop

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "=================================================="
echo "  Witness v${DEB_VERSION} Release Complete"
echo "=================================================="
echo "  DEB      : ${DEB_FILE}"
echo "  Signature: ${DEB_FILE}.asc"
echo "  Checksum : ${DEB_FILE}.sha512"
echo "  Pubkey   : ${RELEASE_DIR}/pubkey.asc"
echo "  Deploy   : ${RELEASE_DIR}"
echo "=================================================="
