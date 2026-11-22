# Daywell — Technical Design Document

**Version:** 1.1 (native iOS)
**Status:** Approved

> This document replaces the React Native / Expo technical design in the [original spec](archive/DAYWELL_SPEC_ORIGINAL.md). Product scope: [PRD.md](PRD.md). Privacy guarantees: [PRIVACY.md](PRIVACY.md).

---

## 1. Platform and constraints

| Constraint | Value |
| --- | --- |
| Platform | iPhone only (`TARGETED_DEVICE_FAMILY = 1`) |
| Minimum OS | **iOS 18.0** |
| Build SDK | iOS 27 SDK (Xcode 27), Swift 6 language mode |
| Backend | **None.** No server, no accounts, no CloudKit |
| Third-party dependencies | **None.** Apple frameworks only |
| Signing | Local development: simulator + free Apple ID. No paid developer account yet |

## 2. Technology stack

| Concern | Choice | Min iOS |
| --- | --- | --- |
| UI | SwiftUI | 18 |
| Navigation | `TabView` (`Tab` API) + `NavigationStack` | 18 |
| Persistence | SwiftData, `VersionedSchema` + `SchemaMigrationPlan`, `#Unique`, `#Index` | 18 |
| State | `@Observable` view models, injected via `@Environment` | 17 |
| Validation | Swift value types + throwing validators (`DaywellValidationError`) | — |
| Unit tests | Swift Testing (`@Test`, `#expect`, parameterized tests) | — |
| UI / E2E tests | XCUITest | — |
| Icons | SF Symbols (variable values, `symbolEffect`) | 18 |
| Charts | Swift Charts | 17 |
| Widgets | WidgetKit (interactive via App Intents), Control widgets | 17 / 18 |
| Siri / Shortcuts | App Intents, `AppShortcutsProvider` | 17 |
| Reminders | UserNotifications (local only) | — |
| App lock | LocalAuthentication | — |
| Export crypto | CryptoKit (AES-GCM; key derived from password) | — |
| Project generation | XcodeGen (`project.yml`) | — |

Liquid Glass APIs (`glassEffect`) are iOS 26+, so they are **always** wrapped in `if #available(iOS 26, *)` with a material fallback (see [DESIGN.md](DESIGN.md)).

## 3. Architecture

```mermaid
flowchart TD
    subgraph App["Daywell app target"]
        Views["SwiftUI views"] --> VM["Observable view models"]
    end
    subgraph Ext["DaywellWidgets extension"]
        Widget["Widgets and Control widgets"]
    end
    Intents["App Intents"]
    subgraph Core["DaywellCore Swift package"]
        Svc["Services"]
        Val["Validation"]
        Repo["Repository protocols + SwiftData implementations"]
        Store["DaywellStore factory + migrations"]
        Dates["LocalDay and date utilities"]
        DS["DesignSystem"]
    end
    VM --> Svc
    Widget --> Svc
    Intents --> Svc
    Svc --> Val
    Svc --> Repo
    Svc --> Dates
    Repo --> Store
    Store --> DB[("SwiftData store - local only, no backup")]
```

### Layer rules

1. **Views** contain no business logic. They render view-model state and forward user intent.
2. **View models** (`@Observable`, `@MainActor`) call services. They never touch `ModelContext` directly.
3. **Services** hold the business rules (validation, upserts, rescheduling, routine expansion). They depend on repository **protocols**.
4. **Repositories** are the only code that touches SwiftData (`ModelContext`, `FetchDescriptor`, `#Predicate`).
5. **DesignSystem** depends only on SwiftUI. It never depends on models or services.
6. No layer may import networking APIs (`URLSession`, `Network`, `WebKit`, etc.). Enforced by a test (see §8).

### Targets

| Target | Type | Contents |
| --- | --- | --- |
| `DaywellCore` | Swift package library (`Package.swift`) | Models, schema, migrations, repositories, services, validation, dates, design system |
| `Daywell` | iOS app | App entry, views, view models, App Intents, settings |
| `DaywellWidgets` | Widget extension | Widgets, Control Center controls |
| `DaywellUITests` | UI test bundle | XCUITest end-to-end flows |
| `DaywellCoreTests` | Swift package test target | Swift Testing unit + integration tests |

## 4. Persistence

### 4.1 Store location and protection

```swift
public enum DaywellStore {
    public static let appGroupID = "group.app.daywell"

    public static func make(inMemory: Bool = false) throws -> ModelContainer {
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(isStoredInMemoryOnly: true)
        } else {
            let url = try storeURL()
            config = ModelConfiguration(url: url, cloudKitDatabase: .none)
        }
        let container = try ModelContainer(for: DaywellSchemaV1.self,
                                           migrationPlan: DaywellMigrationPlan.self,
                                           configurations: config)
        if !inMemory { try applyProtection() }
        return container
    }
}
```

- **Location:** the App Group container (`group.app.daywell`) when available, so widgets and App Intents can share the store. Otherwise the app's `Application Support/Daywell/` folder. Free Apple ID signing may not allow App Groups on a physical device.
- **No sync:** `cloudKitDatabase: .none`, always.
- **No backup:** `URLResourceValues.isExcludedFromBackup = true` on the store directory (covers the `-wal` and `-shm` files too).
- **File protection:** `FileProtectionType.completeUntilFirstUserAuthentication` on the store directory.

### 4.2 Data model (all versions)

All IDs are `UUID`. All dates are stored as `LocalDay` strings (`YYYY-MM-DD`) when they represent a calendar day, and as `Date` when they represent an instant.

| Entity | Fields | Constraints | Introduced |
| --- | --- | --- | --- |
| `TaskItem` | id, title, notes?, priority (`essential`/`optional`/`canWait`), effort (1–5), scheduledDay? (`LocalDay`), isCompleted, completedAt?, reminderAt?, routineID?, createdAt, updatedAt | title non-empty after trimming; effort 1–5; index on scheduledDay | V1 |
| `EnergyEntry` | id, day (`LocalDay`), level (1–5), note?, updatedAt | **unique** day; level 1–5 | V1 |
| `Checklist` | id, title, summary?, templateKind?, createdAt, updatedAt | title non-empty | V2 |
| `ChecklistItem` | id, checklist, title, sortOrder | cascade delete with checklist | V2 |
| `ChecklistRun` | id, checklist, day? (`LocalDay`), linkedTaskID?, checkedItemIDs, startedAt, finishedAt? | cascade delete with checklist | V2 |
| `Reflection` | id, day (`LocalDay`), wentWell?, wasDifficult?, tomorrowNote?, createdAt, updatedAt | **unique** day; at least one field non-empty | V3 |
| `Routine` | id, title, priority, effort, recurrence (weekday set), isActive, createdAt | at least one weekday | V4 |
| `HelperRequest` | id, title, category, details?, isDone, createdAt, updatedAt | title non-empty | V4 |
| `AppSettings` | singleton: gentleDayFor?, remindersEnabled, energyReminderTime?, notificationPrivacy, appLockEnabled, spotlightEnabled, widgetRedaction, onboardingCompleted | one row | V1 (extended later) |

### 4.3 Migrations

- Every schema change adds a new `VersionedSchema` (`DaywellSchemaV1`, `V2`, …) and a `MigrationStage` in `DaywellMigrationPlan`.
- Lightweight migration stages are preferred; custom stages need a dedicated test.
- **Migration tests** create a store on disk with schema N, seed it, open it with schema N+1, and check that the data is preserved.
- If a migration fails at launch, the app shows a calm recovery screen. It never silently deletes data.

## 5. Domain rules

### 5.1 `LocalDay`

A calendar date in the user's current time zone, stored as `YYYY-MM-DD`.

- `LocalDay.today(calendar:now:)`, `.adding(days:)`, `.startDate(in:)`, `Comparable`, `Codable`.
- **Rule:** "Today" is always computed from the injected `Clock` / `Calendar` and never cached across midnight. Views listen for `.NSCalendarDayChanged` and `.NSSystemTimeZoneDidChange`.
- Tests cover DST spring-forward/fall-back, travel across time zones, and 23:59 → 00:00 rollover.

### 5.2 Energy

- `setEnergy(level:note:on:)` validates 1–5, then **upserts** by day.
- History is a list of `(LocalDay, level)` pairs. It is never interpreted or labelled clinically.

### 5.3 Tasks

- `create` validates the title (trimmed, non-empty, ≤ 200 chars) and effort (1–5).
- `reschedule(id:to:)` changes `scheduledDay` only. It keeps `id` and `isCompleted`, and never inserts a new row.
- `bringForward(from:to:)` moves the incomplete tasks from one day to another in a single transaction.
- Effort budget hint = sum of effort for today's incomplete tasks compared with `energy × 3`. It only produces copy and never blocks anything.

### 5.4 Routines

- Routine instances are created lazily: when a `LocalDay` is viewed, each active routine that applies to that day and has no instance yet gets one `TaskItem` created (idempotent).
- Skipping deletes or hides that day's instance only.

### 5.5 Export / import

- Export: encode all entities to versioned JSON → derive a key from the user's password (PBKDF2-HMAC-SHA256, 600,000 rounds via Apple `CommonCrypto`, over a random 16-byte salt, derived off the main actor) → AES-GCM seal → write a format v2 `.daywell` file → present the share sheet / Files exporter (and clean up the temporary file afterward).
- Import: open the file → derive the key (v2 PBKDF2-HMAC-SHA256 with header rounds, or v1 HKDF-SHA256 for legacy exports) → decrypt off the main actor → validate payload upfront → replace or merge (the user chooses) atomically in a single transaction.
- The file format version is stored in the header; old formats (`v1`) remain readable.

## 6. Presentation

- Four tabs: **Today · Tasks · Prepare · Reflect**. Settings is reached from a toolbar button on Today.
- Views read from view models; lists use `@Query` only inside small, focused leaf views where that is clearly simpler. (Exception to rule 2, must be documented in the view.)
- View-model refreshes are scoped by `RefreshPolicy` (`DaywellMutation` → `RefreshScope`), routine materialization is gated once per local day (or on routine mutations), and tab switches reload only stale tabs via `TabRefreshTracker`.
- Every interactive element has an accessibility label, and long-press/swipe actions also have `accessibilityActions`.
- All user-facing strings go in `Localizable.xcstrings`.

## 7. Extensions

- **Widgets** read through `DaywellCore` services using a read-only container on the shared store. Interactive buttons run App Intents (`CompleteTaskIntent`).
- **Control widget** (`DaywellEnergyControl`) runs `OpenEnergyCheckInIntent` to open Daywell directly to the energy check-in sheet without mutating energy on its own.
- **App Intents:** `AddTaskIntent`, `SetEnergyIntent`, `TodaySummaryIntent`, exposed through `AppShortcutsProvider`, plus `OpenEnergyCheckInIntent`.
- After writes that affect widget-visible state (`RefreshPolicy.reloadsWidgets(for:)`), the app calls `WidgetCenter.shared.reloadAllTimelines()`. Spotlight re-indexing is similarly gated via `RefreshPolicy.syncsSpotlight(for:)`.

## 8. Testing strategy

TDD is mandatory. See [AGENTS.md](../AGENTS.md) for the loop.

| Layer | Tool | What we test |
| --- | --- | --- |
| Validation | Swift Testing | Boundaries (energy 0/1/5/6, empty or whitespace titles, effort range) |
| Services | Swift Testing + in-memory `ModelContainer` | Business rules, upserts, rescheduling, routine expansion, export round-trip |
| Repositories | Swift Testing + on-disk temp store | Persistence across container re-creation ("app restart") |
| Migrations | Swift Testing + on-disk temp store | Every V(N) → V(N+1) |
| Dates | Swift Testing, parameterized | Time zones, DST, midnight |
| Privacy | Swift Testing | Backup-exclusion flag set; file protection set; **no networking symbols** (source scan: `URLSession`, `NWConnection`, `WKWebView`, `URLRequest`) |
| UI flows | XCUITest | Every acceptance criterion with a UI component |
| Accessibility | XCUITest `performAccessibilityAudit()` | Every main screen |

### Commands

```bash
# Core package (fast, no simulator)
swift test

# App + UI tests
xcodegen generate
xcodebuild test -project Daywell.xcodeproj -scheme Daywell \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'

# Everything
./scripts/test.sh
```

Edge cases that need explicit tests: time-zone change, DST transitions, midnight rollover while the app is open, app backgrounding mid-edit, migration failure, low storage on save.

## 9. Error handling and logging

- Services throw typed errors (`DaywellValidationError`, `DaywellStoreError`). The UI maps them to gentle, non-technical copy.
- Logging uses `os.Logger` with `privacy: .private` for any user content. **Never** log titles, notes, reflections, or energy notes in plain text.
- No crash-reporting SDKs. Use Xcode Organizer / on-device diagnostics only.

## 10. Build and signing

- `project.yml` (XcodeGen) is the source of truth. `Daywell.xcodeproj` is generated and git-ignored.
- Bundle ID: `app.daywell.Daywell` (placeholder until there's a paid account).
- Free Apple ID: device installs expire after 7 days. App Groups may be unavailable on device, so the store falls back to the app container and the widgets show a "Open Daywell" placeholder.
