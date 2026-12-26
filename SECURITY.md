# Security

PlayPath handles sensitive family data: a child's name and birth date,
caregiver identities, developmental notes, and journal entries. The design
assumes the device may be lost or the browser profile may be inspected.

## Protections in place

| Control | Implementation |
|---|---|
| Encryption at rest | AES-256-GCM (`EncryptedEnvelope`), random 96-bit nonce per write |
| Authenticated metadata | Schema version + timestamp bound as AAD |
| Key storage | 256-bit key in platform secure storage (Android Keystore / WebCrypto), never in the snapshot |
| PIN storage | PBKDF2-HMAC-SHA256, CSPRNG 16-byte salt, 120,000 iterations, versioned hash format |
| Parent password storage | PBKDF2-HMAC-SHA256 salted hash in platform secure storage; raw password is not persisted |
| Credential comparison | Password hash and PIN comparisons use constant-time digest comparison |
| Remembered sessions | Opt-in random session marker in platform secure storage; removed on logout |
| Brute-force friction | Failed PIN and parent-login attempts trigger timed lockouts persisted across restarts; the PIN gate re-arms when the app is backgrounded |
| Legacy compatibility | HMAC-SHA256 envelopes are verified, then re-encrypted on next load |
| Least privilege | Owner / Guardian / Caregiver / Viewer permission matrix |
| Input safety | Control-character stripping, length limits, typed validation failures |
| Profile photos | JPEG, PNG, GIF, and WebP only; resized at selection, capped at 1 MB, stored inside the encrypted snapshot |
| Export hygiene | Account credentials, PIN hashes, salts, and encryption keys omitted from JSON exports; family details and photos remain included |
| Error handling | Typed failures; release builds do not surface raw stack traces |
| Network | No analytics, ads, or remote sync in this build |

## Threat model

**Protected against**

- Casual device inspection without the app PIN.
- Accidental or malicious modification of the stored snapshot (GCM
  authentication fails closed).
- Schema downgrade tricks (metadata is authenticated).
- Over-privileged caregiver actions through the UI.
- Injection of control characters or oversized text fields.

**Not fully protected against**

- A compromised or rooted operating system, malware with the app's
  privileges, or an attacker who can read the platform keystore.
- XSS on the web build: a script running in the page origin can act as the app.
  Serve over HTTPS with a strict Content-Security-Policy and keep dependencies
  current.
- Shoulder surfing, screenshots, or clipboard leakage after export.
- A 4-digit PIN guessed offline if an attacker extracts both the hash and the
  salt. The PIN is a privacy gate, not a substitute for device encryption.
- Parent registration and password login are device-local; they do not provide
  server-side authentication or cross-device sync. Password recovery is not
  available because no verified recovery provider is configured.
- Data loss. There is no cloud backup by default; use the export feature.

## Handling reports

Please report suspected vulnerabilities privately to the project maintainer
rather than opening a public issue. Include reproduction steps, affected
platform, and the build version. Do not include real child or family data in a
report.

## Developer checklist

- Never commit `android/local.properties`, keystores, or signing passwords.
- Keep `flutter_secure_storage` and `cryptography` current.
- Run `flutter analyze` and `flutter test` before every release.
- Review changes to `PermissionPolicy`, `EncryptedEnvelope`, and
  `InputValidator` with extra care.
