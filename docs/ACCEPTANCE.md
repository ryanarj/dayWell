# Daywell — Acceptance Criteria

Every feature ID from [ROADMAP.md](ROADMAP.md) appears below. A feature counts as **done** only when all of its criteria are covered by passing automated tests (or, where marked *manual*, verified and noted in the phase walkthrough).

Notation: **Given** (context) · **When** (action) · **Then** (outcome).

---

## Phase 0 — Docs and repo setup

### DW-SETUP-001 — PRD
- `docs/PRD.md` covers vision, problem, audience, objectives, non-goals, principles, all modules, and release criteria.

### DW-SETUP-002 — TDD
- `docs/TDD.md` describes the native stack, architecture, layer rules, data model, migrations, and testing strategy.

### DW-SETUP-003 — Privacy
- `docs/PRIVACY.md` lists the privacy requirements with how each is verified, the disclosed trade-offs, and a data inventory.

### DW-SETUP-004 — Acceptance criteria
- This document contains an entry for every roadmap feature ID.

### DW-SETUP-005 — Design
- `docs/DESIGN.md` defines tokens, typography, glass fallback, motion, tone, and components.

### DW-SETUP-006 — Roadmap
- `docs/ROADMAP.md` lists the phases and feature IDs.

### DW-SETUP-007 — Agent guide
- `AGENTS.md` defines the TDD loop, layer rules, privacy rules, availability rules, and commit conventions.

### DW-SETUP-008 — README and archive
- `README.md` explains what Daywell is and how to build it locally.
- The original spec is preserved unchanged at `docs/archive/DAYWELL_SPEC_ORIGINAL.md`.

---

## Phase 1 — Foundation

### DW-FND-001 — Project generation
- **Given** a fresh clone with XcodeGen installed, **when** `xcodegen generate` runs, **then** `Daywell.xcodeproj` is created with the targets `Daywell`, `DaywellWidgets` and `DaywellUITests`, plus the local package `DaywellCore`.
- Deployment target is iOS 18.0; device family is iPhone only.
- `Daywell.xcodeproj` is git-ignored.

### DW-FND-002 — Strict build settings
- All targets use Swift 6 language mode with complete concurrency checking.
- `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES`; a clean build produces zero warnings.

### DW-FND-003 — Store factory
- **Given** the App Group container is available, **when** the store is created, **then** the store file is inside the App Group container.
- **Given** the App Group container is unavailable, **when** the store is created, **then** it is created in `Application Support/Daywell/` and the app works normally.
- The `ModelConfiguration` has no CloudKit database.
- The store directory has `isExcludedFromBackup == true`.
- The store directory has file protection `completeUntilFirstUserAuthentication`.
- `DaywellStore.make(inMemory: true)` produces an isolated container for tests.

### DW-FND-004 — Schema and migrations
- `DaywellSchemaV1` contains `TaskItem`, `EnergyEntry`, `AppSettings`.
- `DaywellMigrationPlan.schemas` lists every schema version in order.
- A reusable test harness can create an on-disk store at version N, seed it, reopen it at version N+1, and check the data.
- **Given** a migration fails at launch, **then** the app shows a recovery screen and does not delete the store.

### DW-FND-005 — LocalDay
- `LocalDay` is stored as `YYYY-MM-DD` and round-trips through `Codable`.
- **Given** the device clock is 23:59:59 in a given time zone, **then** `today` is that date; at 00:00:00, it is the next date.
- **Given** DST spring-forward and fall-back dates (e.g. America/New_York), **then** `adding(days: 1)` always gives the next calendar date.
- **Given** the time zone changes from America/New_York to Asia/Tokyo, **then** `today` is recomputed in the new zone.
- `LocalDay` values compare chronologically.

### DW-FND-006 — Design system
- All color tokens in DESIGN.md exist with light and dark variants.
- Typography styles scale with Dynamic Type.
- `dwGlass` uses `glassEffect` on iOS 26+ and the material fallback on iOS 18–25 (checked by building for both runtimes).
- With Reduce Transparency on, `dwGlass` renders a solid surface.
- `DWCard`, `DWButton`, `PriorityBadge`, `EmptyState` exist, each with a SwiftUI preview.
- Primary text/background token pairs meet a 4.5:1 contrast ratio (unit test computes the ratios).

### DW-FND-007 — Tab shell
- **When** the app launches, **then** four tabs are visible: Today, Tasks, Prepare, Reflect, with the SF Symbols from DESIGN.md.
- Each tab has an accessibility label and shows a placeholder empty state.

### DW-FND-008 — Design gallery
- In Debug builds, a gallery screen shows every design component in light/dark and at a large Dynamic Type size.
- The gallery is not compiled into Release builds.

### DW-FND-009 — Test script and CI
- `./scripts/test.sh` runs `swift test`, then `xcodegen generate`, then `xcodebuild test` on the iPhone simulator. It exits non-zero if anything fails.
- Optional GitHub Actions workflow runs `swift test` on push and PR.

---

## Phase 2 — Core: Today, Energy, Tasks

### DW-ENERGY-001 — Set today's energy
- **When** the user sets energy to 3, **then** an entry for today with level 3 is saved.
- **When** the level is 0 or 6, **then** a validation error is thrown and nothing is saved.
- Levels 1 and 5 are accepted (boundary test).

### DW-ENERGY-002 — One entry per day
- **Given** today's energy is 2, **when** the user changes it to 4, **then** exactly one entry exists for today and its level is 4.
- The entry persists after the container is re-created (app restart).

### DW-ENERGY-003 — Energy note
- The user can add, edit, or clear an optional note (≤ 500 characters) on today's entry.
- An empty or whitespace-only note is stored as `nil`.

### DW-ENERGY-004 — Energy history
- **Given** entries on several past days, **when** the user opens history, **then** each day shows its recorded level, and days without an entry show as empty.
- **When** the user asks for a previous day, **then** the correct historical value is returned.
- No text interprets, scores, or labels trends clinically.

### DW-TASK-001 — Create a task
- **Given** the user is on the Tasks screen, **when** they tap Add Task, **then** a task creation sheet appears.
- The user can enter a title, and optionally notes, a priority (default Optional), an effort level 1–5 (default 2), and a scheduled date (default today; can be cleared for Someday).
- **When** they save, **then** the task is persisted locally and appears in the matching list.
- **When** the title is empty or whitespace only, **then** Save is disabled and a gentle hint is shown; the service throws a validation error.

### DW-TASK-002 — Reschedule an unfinished task
- **Given** an incomplete task, **when** the user picks a different date, **then** the task moves to that date.
- The task count does not change (no duplicate), its ID is unchanged, and its completion state is unchanged.

### DW-TASK-003 — Edit a task
- **When** the user changes any field and saves, **then** the changes persist after an app restart and `updatedAt` advances.

### DW-TASK-004 — Complete / uncomplete
- **When** the user taps the checkbox, **then** `isCompleted` becomes true and `completedAt` is set; tapping again reverses both.
- Completion plays the success haptic and animation (or a crossfade with Reduce Motion).

### DW-TASK-005 — Delete a task
- **When** the user chooses Remove, **then** a confirmation appears ("Remove this task? You can't undo this.").
- **When** they confirm, **then** the task is removed from the store; **when** they cancel, nothing changes.

### DW-TASK-006 — Tasks screen
- Sections: Today (scheduled today, plus earlier unfinished ones shown as "Still on your list"), Upcoming (future dates), Someday (no date).
- Within each section, tasks are grouped Essential → Optional → Can wait.
- Completed tasks collapse into a "Done" group.

### DW-TASK-007 — Swipe actions
- Leading swipe: complete. Trailing swipes: move to tomorrow, remove (with confirmation).
- Every swipe action is also available as a VoiceOver custom action.

### DW-TASK-008 — Effort budget hint
- **Given** today's energy and incomplete tasks, **then** a soft hint shows how the planned effort compares with the room available (e.g. "This looks like a full day — it's okay to move something.").
- The hint never blocks, hides, or reorders tasks, and the user can turn it off in Settings.

### DW-TODAY-001 — Greeting
- Greeting by local time: 05:00–11:59 "Good morning.", 12:00–16:59 "Good afternoon.", 17:00–04:59 "Good evening." (unit-tested at the boundaries).
- Subtext: "Let's make today manageable."

### DW-TODAY-002 — Energy card
- **Given** no energy is set today, **then** the card invites a check-in ("How much room do you have today?").
- **Given** energy is set, **then** the card shows the sun, "N / 5", the label, and the supportive line; tapping it opens the selector.

### DW-TODAY-003 — Today's priorities
- Shows today's incomplete tasks grouped by priority, with an empty state ("Nothing planned. That's allowed.").

### DW-TODAY-004 — Progress ring
- Shows "X of Y done" for today's tasks. It never shows streaks, percentages of failure, or comparisons with other days.

### DW-TODAY-005 — Quick add
- A floating glass button opens a minimal add sheet (title + priority) with the keyboard focused; the task is scheduled for today.

### DW-TODAY-006 — Bring forward
- **Given** incomplete tasks from earlier days, **then** a dismissible banner offers "Bring N unfinished tasks to today?".
- **When** accepted, **then** all of them move to today in one transaction, with no duplicates; **when** dismissed, the banner stays hidden for the rest of the day.

### DW-TODAY-007 — Gentle Day mode
- **When** the user turns on Gentle Day, **then** Optional and Can-wait tasks are hidden from Today for the current day only.
- It resets automatically at the next local midnight. Hidden tasks are never modified.

---

## Phase 3 — Prepare and Reflect

### DW-PREP-001 — Checklists
- The user can create a checklist (title required), rename it, and delete it (with confirmation; its items and runs are cascade-deleted).
- The user can add, edit, reorder (drag), and delete items; `sortOrder` persists.

### DW-PREP-002 — Starter templates
- On first launch of Prepare, the user can add any of: Treatment day, Appointment, Groceries, Rest day.
- Templates become ordinary checklists the user fully owns and can edit or delete.

### DW-PREP-003 — Use and reset
- **When** the user starts using a checklist, **then** a `ChecklistRun` is created and items can be checked off.
- **When** the user taps Reset, **then** all items are unchecked; the checklist's items are unchanged.

### DW-PREP-004 — Link to date or task
- The user can attach a checklist to a date or task; the linked checklist appears on Today on that date.

### DW-REFL-001 — Daily reflection
- The user can answer any of the three prompts. At least one must be non-empty to save.
- One reflection per day; editing updates that day's entry.

### DW-REFL-002 — Past reflections
- A calendar marks days with reflections; tapping a day shows that entry.

### DW-REFL-003 — Evening prompt
- After 17:00, if there's no reflection today, Today shows a dismissible "A moment to reflect?" banner. It can be turned off in Settings.

---

## Phase 4 — Reminders, Routines, Helpers

### DW-REM-001 — Local notifications, off by default
- On a fresh install, no notifications are scheduled and permission is not requested.
- Permission is requested only when the user turns on a reminder.

### DW-REM-002 — Energy check-in reminder
- **When** enabled at a chosen time, **then** a daily local notification is scheduled; disabling removes it.

### DW-REM-003 — Per-task reminder
- The user can set a reminder time on a task; completing or removing the task cancels it.

### DW-REM-004 — Private notification content
- By default the notification body is generic ("A gentle reminder from Daywell."). Task titles appear only if the user turns on "Show details in notifications".

### DW-ROUT-001 — Routines
- The user can create a routine with a title, priority, effort, and weekdays (at least one).
- **When** a day matching the routine is viewed, **then** exactly one task instance exists for that day (creating instances is idempotent).

### DW-ROUT-002 — Skip without penalty
- **When** the user skips today's instance, **then** it disappears for today only. Future days are unaffected, and nothing mentions streaks.

### DW-HELP-001 — Helper requests
- The user can create, edit, and remove requests with a title and category (meals, rides, errands, company, household, other).

### DW-HELP-002 — Done
- The user can mark a request done/undone; done requests collapse into a "Done" group.

### DW-HELP-003 — Share
- **When** the user selects requests and taps Share, **then** a friendly message is generated (e.g. "Hi! A few things that would really help me this week: …") and the system share sheet opens.
- Nothing is sent without the user completing the share sheet.

---

## Phase 5 — System integrations

### DW-SYS-001 — Home Screen widgets
- Small: today's energy. Medium: energy + up to 3 priorities. Both use design tokens and support light/dark/tinted modes.
- **Given** the shared store is unavailable (free signing), **then** the widget shows "Open Daywell to see your day."

### DW-SYS-002 — Interactive widget
- Tapping a task's checkbox in the medium widget completes it through `CompleteTaskIntent`, and the app reflects the change.

### DW-SYS-003 — Lock Screen and StandBy
- Circular (energy) and rectangular (next priority) accessory widgets; StandBy renders legibly.

### DW-SYS-004 — App Intents
- "Add a task to Daywell" creates a task (title parameter, optional date).
- "Set my Daywell energy to 3" upserts today's energy and rejects values outside 1–5.
- "What's on today in Daywell?" returns a short spoken/text summary.
- All three appear in the Shortcuts app via `AppShortcutsProvider`.

### DW-SYS-005 — Control Center control
- A control lets the user set today's energy from Control Center (iOS 18+).

### DW-SYS-006 — Spotlight
- Tasks and checklists are indexed on-device; selecting a result deep-links into the app.
- Turning Spotlight off in Settings deletes all indexed items.

### DW-SYS-007 — Lock Screen redaction
- With "Hide details when locked" on, widget content is redacted while the phone is locked (`.privacySensitive()`).

---

## Phase 6 — Privacy hardening, polish, release-ready

### DW-PRIV-001 — Offline
- With the network disabled, the user can create and edit tasks, set energy, use checklists, record reflections, and view history. *(UI tests + manual check in airplane mode.)*

### DW-PRIV-002 — No network
- A test scans all source files for networking APIs (`URLSession`, `URLRequest`, `NWConnection`, `NWPathMonitor`, `WKWebView`, `SFSafariViewController`) and fails if any are found.
- *Manual:* App Privacy Report shows no network activity from Daywell after a week of use.

### DW-PRIV-003 — Backup exclusion and file protection
- Tests confirm that `isExcludedFromBackup == true` and file protection `completeUntilFirstUserAuthentication` on the store directory, after a fresh install and after a migration.

### DW-PRIV-004 — App lock
- **When** app lock is enabled, **then** opening the app or returning to it after 1 minute in the background requires Face ID / passcode.
- In the app switcher, a privacy cover replaces the app's content.

### DW-PRIV-005 — Encrypted export/import
- Export creates a `.daywell` file encrypted with a key derived from the user's password; the file has no readable plaintext.
- Import with the correct password restores all entities (round-trip test compares every entity).
- Import with a wrong password fails gracefully and changes nothing.
- Import offers Replace or Merge; both run in a single transaction.

### DW-PRIV-006 — Delete all my data
- After a double confirmation, the store is deleted and recreated empty, the Spotlight index is cleared, all notifications are cancelled, widgets are reloaded, and onboarding is shown again.

### DW-PRIV-007 — Privacy manifest
- `PrivacyInfo.xcprivacy` is present, with `NSPrivacyTracking = false`, no collected data types, and a declared reason for every required-reason API used.

### DW-UX-001 — Onboarding
- Three screens: welcome; "not a medical app"; "your data stays on this iPhone (and isn't backed up — you can export anytime)".
- Shown once; it can be viewed again from Settings → About.

### DW-UX-002 — Accessibility
- `performAccessibilityAudit()` passes on every main screen.
- Every screen is usable at Dynamic Type AX5 without truncating key information.
- Reduce Motion, Reduce Transparency, and Increase Contrast are respected.
- *Manual:* full VoiceOver walkthrough of the core flows.

### DW-UX-003 — String Catalogs
- All user-facing strings are in `Localizable.xcstrings`; the build has no hard-coded user-facing literals outside the catalog (pseudo-language check).

### DW-UX-004 — App icon and launch screen
- App icon with light, dark, and tinted variants; a launch screen that uses `dwCanvas`.

### DW-QA-001 — End-to-end suite
- XCUITest covers: create/edit/complete/reschedule/remove task, set energy, Gentle Day, use checklist, write reflection, share helper request, export/import.

### DW-QA-002 — Edge cases
- Tests cover time-zone change, DST transitions, midnight rollover while the app is open, backgrounding during an edit (draft preserved), migration failure (recovery screen), and low storage on save (gentle error, no data loss).

### DW-REL-001 — Release-ready
- Every PRD release criterion is checked off in the Phase 6 walkthrough.
- App Store metadata and privacy policy text are drafted; submission waits for a paid developer account.
