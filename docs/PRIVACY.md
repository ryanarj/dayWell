# Daywell — Privacy Requirements

**Version:** 1.1 (native iOS)

> Daywell's promise: **your information stays on your iPhone.** This document defines what that promise means technically, and the tests that hold us to it.

---

## 1. The promise, in plain language

- Daywell has **no account**, **no server**, and **no cloud sync**.
- Everything you enter (tasks, energy, checklists, reflections, helper requests) is stored **only on this iPhone**.
- Daywell's data is **not included in iCloud or computer backups**.
- Daywell contains **no analytics, advertising, or tracking**, and no third-party code.
- Information leaves your phone **only when you choose** to share a helper message or export an encrypted backup file.

## 2. Technical requirements

| ID | Requirement | How it's done | Verified by |
| --- | --- | --- | --- |
| PRIV-R1 | No remote storage | SwiftData with `cloudKitDatabase: .none`; no CloudKit entitlement | Entitlements review, unit test on `ModelConfiguration` |
| PRIV-R2 | No network code | No `URLSession`, `Network`, `WebKit`, or third-party SDKs | Source-scan test (DW-PRIV-002), App Privacy Report review |
| PRIV-R3 | Excluded from backups | `isExcludedFromBackup = true` on the store directory | Unit test reads back the resource value (DW-PRIV-003) |
| PRIV-R4 | Encrypted at rest | `FileProtectionType.completeUntilFirstUserAuthentication` | Unit test reads the file attribute (DW-PRIV-003) |
| PRIV-R5 | No personal data in logs | `os.Logger` with `.private` interpolation for user content | Code review rule in AGENTS.md, log audit |
| PRIV-R6 | No personal content in notifications by default | Generic notification text unless the user opts in | Unit test on notification content builder (DW-REM-004) |
| PRIV-R7 | Sharing is always user-initiated | `ShareLink` / share sheet only after a user tap | UI test (DW-HELP-003) |
| PRIV-R8 | Export is encrypted and user-initiated | AES-GCM with a PBKDF2-HMAC-SHA256 password-derived key (v1 HKDF backups remain readable) | Round-trip + wrong-password tests (DW-PRIV-005, DW-FIX-003) |
| PRIV-R9 | Full deletion | "Delete all my data" removes the store and the Spotlight index, cancels notifications, and reloads widgets | Integration test (DW-PRIV-006) |
| PRIV-R10 | Optional app lock | Face ID / passcode via LocalAuthentication; privacy cover in the app switcher | UI test (DW-PRIV-004) |
| PRIV-R11 | Lock Screen redaction | Widgets mark content with `.privacySensitive()`; optional redaction setting | Widget preview tests (DW-SYS-007) |
| PRIV-R12 | Spotlight is optional and on-device | `CSSearchableIndex` (local); setting to disable and purge | Unit test (DW-SYS-006) |

## 3. Trade-offs we disclose

> [!IMPORTANT]
> **No backups means no automatic recovery.** If the phone is lost, replaced, or erased, Daywell's data cannot be recovered unless the user made an encrypted export. Onboarding and Settings must say this clearly and point to **Export**.

- **Device-level encryption is not the same as "no backup".** We do both: file protection and backup exclusion.
- **Free-account builds:** when the App Group isn't available, the store lives in the app's private container. The privacy guarantees are the same.

## 4. Data inventory

| Data | Stored where | Leaves device? |
| --- | --- | --- |
| Tasks, routines | Local SwiftData store | Only in a user-initiated encrypted export |
| Energy entries + notes | Local SwiftData store | Only in a user-initiated encrypted export |
| Checklists, runs | Local SwiftData store | Only in a user-initiated encrypted export |
| Reflections | Local SwiftData store | Only in a user-initiated encrypted export |
| Helper requests | Local SwiftData store | Only the specific message the user chooses to share, plus export |
| Settings | Local SwiftData store | Only in a user-initiated encrypted export |
| Spotlight index | On-device CoreSpotlight index | No |
| Scheduled notifications | On-device notification center | No |

## 5. App Store privacy answers (when published)

- **Data collection:** *Data Not Collected.*
- **Tracking:** No.
- **Privacy manifest (`PrivacyInfo.xcprivacy`):** `NSPrivacyTracking = false`, no collected data types. Declare any required-reason APIs used (e.g. `UserDefaults` → `CA92.1`, file timestamp → `C617.1`).

## 6. Medical disclaimer

Daywell is not a medical device and does not provide medical advice, diagnosis, or treatment. It does not interpret energy levels or any other input. This statement appears in onboarding and in Settings → About.
