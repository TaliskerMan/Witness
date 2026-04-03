# Holf macOS Signing Plan

## Current Status

Using a **personal Apple Developer certificate** for local development and testing.
Not yet enrolled as an Organization — see Future Plan below.

---

## Phase 1 — Personal Certificate (Today)

### What this gives you
- Ability to run `flutter run -d macos` on your own Mac
- Ability to build a signed DMG for direct distribution (outside the App Store)
- App Store distribution under your **personal name** (not Nordheim Online)

### Steps to Configure in Xcode

> Always open the workspace, not the project:
> ```bash
> open /Users/charlestalk/AntiGravity/Holf/macos/Runner.xcworkspace
> ```

1. In the **left sidebar**, click the blue **Runner** project icon at the top
2. Under **TARGETS**, select **Runner**
3. Go to the **Signing & Capabilities** tab
4. Set dropdown to **Debug**, check ✅ **Automatically manage signing**, select your **Team**
5. Repeat for **Release** in the same dropdown
6. If your account is not listed, go to **Xcode → Settings → Accounts → `+` → Apple ID** and sign in

### Run after signing is configured
```bash
cd /Users/charlestalk/AntiGravity/Holf
flutter run -d macos
```

---

## Phase 2 — Organization Certificate (Future: Nordheim Online LLC)

### What this requires
- A **DUNS number** for your LLC (free via [Dun & Bradstreet](https://www.dnb.com/duns-number/get-a-duns-number.html), ~5 business days)
- A **separate $99/year Apple Developer account** enrolled as an Organization under the LLC's legal name and address
- Re-signing all Holf builds with the Organization team certificate

### What this gives you
- App Store listings show **"Nordheim Online"** as the developer
- Ability to add team members under the Organization account
- Required for any App Store distribution under the LLC brand

### Important Notes
- Your existing personal certificate **cannot be transferred** to the Organization account
- Apps published under one account cannot be moved to the other without republishing as a new app
- Start the DUNS number process early — it can take time to process

---

## Entitlements Reference

Both `DebugProfile.entitlements` and `Release.entitlements` currently include:

| Entitlement | Purpose |
|---|---|
| `com.apple.security.app-sandbox` | macOS sandbox (required for App Store) |
| `com.apple.security.cs.allow-jit` | Flutter debug JIT compilation |
| `com.apple.security.network.server` | Local network access |
| `com.apple.security.files.user-selected.read-write` | File picker (open/save vault files) |
| `keychain-access-groups` | `flutter_secure_storage` Keychain access for TOTP secret + vault path |

The `keychain-access-groups` entitlement requires a signed development certificate to build.
It will **not** work with an unsigned or ad-hoc build.
