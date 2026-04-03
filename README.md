<div align="center">
  <img src="data/Holf.png" width="128" height="128" alt="Holf Logo">
  <h1>Holf</h1>
  <p><strong>Nordheim Secure Vault</strong></p>
</div>

Holf (formerly Skjaldborg) is an offline-first, highly secure application for storing sensitive passwords, notes, and cryptographic keys. Designed with open-source respect, Zero-Knowledge architecture, and a clean Nordic UX.

## 🔒 Cryptographic Architecture

Holf utilizes best-in-class cryptographic primitives to ensure that your vault remains entirely secure against unauthorized physical access:
* **Argon2id**: Memory-hard key derivation to stop GPU brute-forcing the Master Password.
* **AES-256-GCM**: An authenticated encryption protocol used to safeguard the vault's payload and protect against tampering.
* **TOTP (RFC 6238)**: Standards-compliant 2FA integration out-of-the-box (compatible with Bitwarden Authenticator).
* **Zero-Knowledge Design**: Holf operates strictly offline. All data is encrypted using keys derived locally from your Master Password before ever being committed to the `.vault` file on disk.

## 📦 Features

- **Custom `.vault` Format**: Holf stores data in a completely native, secure binary format (`nordheim.vault`) ensuring absolute transparency and cross-platform portability. 
  > **Note:** Do not remove or alter the `.vault` extension when naming your storage file. The cryptographic parser and Vault file selector explicitly require this extension to establish a secure lock constraint.
- **Provider-Based State Routing**: Dynamically scales between Vault Setup, Unlocking, and Dashboard interfaces.
- **Linux & macOS Native**: Utilizing Flutter Desktop architecture for fast native execution alongside robust build/signing scripts utilizing ShadowAgent’s verified release protocols.
- **Material 3 Dark Theme**: A clean, distraction-free environment styled with Nordic slate colors (`#2C3E50`) and high contrast.

## 🚀 Usage

### Initial Setup
1. Launch Holf on your machine.
2. The application will detect if a `nordheim.vault` file exists in your application documents directory (e.g. `~/.holf/nordheim.vault`).
3. If not, follow the Setup Wizard to establish a new **Master Password**.
4. Scan the presented **QR Code** with a standard authenticator app (e.g. Bitwarden, Google Authenticator) to establish your 6-digit TOTP rotation.

### Unlocking Your Vault
On subsequent launches, the Vault UI will lock you out:
1. Provide the initial Master Password.
2. Provide your active 6-digit TOTP token.
If validation fails, the vault payload remains cryptographically inaccessible. 

### Secure Build Protocols
Release packages adhere strictly to ShadowAgent release rules ensuring verification and immutability:
* `.deb` packages automatically register GTK desktop icons and executable wrappers.
* Packages are hashed natively via `sha512sum`.
* Deliverables are GPG-detached-signed locally prior to distribution, maintaining supply chain integrity.

## 🪪 License

This project is licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)**.
A full copy of the license is included in the `LICENSE` file.

Holf is open-source and deeply values privacy, data-control, and the freedom of self-hosting tools. 
