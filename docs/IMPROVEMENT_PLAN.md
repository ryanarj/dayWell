# Daywell — Improvement Plan (v1.1)

**Status:** Approved (rev. 2) · **Scope:** post-v1.0 efficiency, robustness, and ease-of-use  
**Sources of truth:** [PRD.md](PRD.md) · [TDD.md](TDD.md) · [ACCEPTANCE.md](ACCEPTANCE.md) · [DESIGN.md](DESIGN.md) · [PRIVACY.md](PRIVACY.md) · [ROADMAP.md](ROADMAP.md) · [AGENTS.md](../AGENTS.md)

---

## 1. Summary

Daywell v1.0 ships all six roadmap phases with a clean layered architecture. An audit of the code, plus a look at calm, low-effort iOS apps (Things 3, Finch, Visible, Bearable, Tiimo), found three kinds of work:

| Kind | Headline |
| --- | --- |
| **Fixes (P0)** | Some shipped code breaks its own acceptance criteria or loses user data: import drops checklist progress and routine skips, Replace import is not one transaction, the Control Center control quietly records energy "3", reflection drafts are wiped when switching tabs, and app-level errors are never shown. |
| **Efficiency (P1)** | Every tap and tab switch runs a full `refresh()`: about 4 full `TaskItem` table scans, routine generation, re-indexing everything in Spotlight, and `reloadAllTimelines()`. |
| **Ease of use (P2)** | Fewer taps on low-energy days: one-tap energy check-in, row actions on Today, Undo for moves and skips, a better Reflect screen, and easier-to-find Routines and Helpers. |

Work is ordered **fixes → efficiency → ease of use**, so the riskiest data problems are fixed before any UI changes.

### 1.1 What changed since rev. 1

| # | Correction | Why |
| --- | --- | --- |
| 1 | **There is no app unit-test target.** `project.yml` defines only `application`, `app-extension`, and `bundle.ui-testing`. Rev. 1's "`DaywellAppViewModel` tests" could not run under `swift test`. | Testable logic (refresh scopes, undo, draft tracking, deep links, the month calendar) moves into `DaywellCore`, as AGENTS.md §2 requires ("Business rules live in DaywellCore services"). |
| 2 | **No backup format change is needed for coverage.** `RoutineSnapshot.skippedDays` and `ChecklistSnapshot.activeRun` are already exported. The bug is that `applyPayload` drops them on import. | This breaks DW-PRIV-005 ("restores all entities") today, so it moves to P0. |
| 3 | **Replace import is not atomic.** `deleteAllEntities()` saves before the inserts happen. | This breaks DW-PRIV-005 ("both run in a single transaction"), so it moves to P0. |
| 4 | **The Control Center control sets energy to 3 without asking.** | Same problem the PRD's "user is in charge" principle warns against, and TDD §7 says the control "opens a small energy picker". Moves from open question to P0. |
| 5 | **The PBKDF2 change contradicts TDD.md §5.5 (HKDF).** | AGENTS.md says "If code and docs disagree, stop and ask". The TDD update is now an explicit, approved step. |
| 6 | **PBKDF2 with 600k iterations takes about 0.3–1 s on device.** | It must run off the main actor (Swift 6) and show progress. |
| 7 | **No Undo toast for completing a task.** | Completing is already reversible with one tap, so a toast is just noise ("calm, not clinical"). |
| 8 | **Undoing a skip needs a new API.** `skipInstance` deletes the task *and* records a skipped day. | Adds `RoutineRepository.removeSkippedDay` and `RoutineService.undoSkip`. |
| 9 | **Recovery screen showed `error.localizedDescription` to the user** and logged it with `privacy: .public`. | Gentler copy, and the error is logged privately (PRIVACY rule: never log user content). |
| 10 | **Feature IDs added** (DW-FIX / DW-PERF / DW-EASE). | AGENTS.md §1 requires tests named after feature IDs, and ROADMAP/ACCEPTANCE must list them. |
| 11 | **Energy context on the Reflect calendar is deferred.** | It ties ReflectionService to EnergyRepository and could be read as "interpretation" (DW-ENERGY-004). |
| 12 | **Efficiency claims are now measured.** | Spy repositories count `fetchAll()` calls in tests, so the scan reduction is checked rather than assumed. |

---

## 2. Approved decisions

> [!IMPORTANT]
> **D1. Backup key derivation (approved — updates TDD.md §5.5).** New exports use format **v2** with PBKDF2-HMAC-SHA256 (600,000 iterations, `CommonCrypto`, an Apple framework, so not a third-party dependency) off the main actor. v1 (HKDF) files still import.

> [!IMPORTANT]
> **D2. Control Center energy control (approved — DW-SYS-005).** `DaywellEnergyControl` uses `OpenEnergyCheckInIntent` to open Daywell straight to the energy picker (`daywell://energy`) without silently recording a level.

> [!NOTE]
> **D3. Routines and Helpers placement (approved).** A segmented switcher at the top of Tasks (`Tasks | Routines`) and Prepare (`Checklists | Helpers`), with the tab bar unchanged.

> [!NOTE]
> **D4. Rollout (approved).** Milestones M1 → M2 → M3, with one feature ID per commit. Stop after any milestone for review.

No SwiftData schema change is needed (`DaywellSchemaV4` stays as is).

---

## 3. Milestones and feature IDs

These will be added to [ROADMAP.md](ROADMAP.md) as **Phase 7 — v1.1 polish**, with Given/When/Then criteria in [ACCEPTANCE.md](ACCEPTANCE.md).

```mermaid
flowchart LR
    M1["M1 Fixes: data integrity and acceptance gaps"] --> M2["M2 Efficiency: scoped refresh and queries"]
    M2 --> M3["M3 Ease of use: low-energy UX"]
```

### M1 — Fixes (P0)

| ID | Fix | Breaks today |
| --- | --- | --- |
| DW-FIX-001 | Import restores `Routine.skippedDays` and the active `ChecklistRun` (checked items, linked day/task) | DW-PRIV-005 |
| DW-FIX-002 | Replace import runs in one transaction; on failure nothing changes | DW-PRIV-005 |
| DW-FIX-003 | Backup format v2: PBKDF2 key derived off the main actor; v1 still imports *(D1)* | — (hardening) |
| DW-FIX-004 | Control Center control opens the energy picker and records nothing on its own *(D2)* | DW-SYS-005, PRD §6 |
| DW-FIX-005 | Reflection drafts are not lost on tab switch or `reload()` | DW-REFL-001 |
| DW-FIX-006 | App-level `errorMessage` appears as a dismissible gentle banner (Today, Tasks, Settings) | TDD §9 |
| DW-FIX-007 | Removed tasks and checklists also leave Spotlight | DW-SYS-006 |
| DW-FIX-008 | Spotlight and widget deep links open the specific task, checklist, or energy sheet | DW-SYS-006 |
| DW-FIX-009 | Removing a routine asks for confirmation | PRD §9 |
| DW-FIX-010 | Refresh when the app returns to the foreground (greeting, midnight, widget completions) | TDD §5.1 |
| DW-FIX-011 | Calm recovery copy; store errors logged with `privacy: .private` | PRIVACY / DESIGN §8 |
| DW-FIX-012 | Delete the temporary export file when the sheet is dismissed; handle reset errors instead of `try?` | PRIVACY |

### M2 — Efficiency (P1)

| ID | Change |
| --- | --- |
| DW-PERF-001 | Targeted task queries that use the existing `#Index<TaskItem>([\.scheduledDay])` |
| DW-PERF-002 | `TodayService`, `RoutineService`, and `rescheduleMany` stop calling `fetchAll()` |
| DW-PERF-003 | Scoped refreshes driven by a pure `RefreshPolicy` in DaywellCore |
| DW-PERF-004 | Routine instances created once per day (and after routine edits), not on every refresh |
| DW-PERF-005 | Widget reloads only when widget-visible data changes; Spotlight syncs only when tasks or checklists change |
| DW-PERF-006 | Tab switch reloads only the visible tab, and only if its data is stale |

### M3 — Ease of use (P2)

| ID | Change |
| --- | --- |
| DW-EASE-001 | One-tap energy check-in inside the Today card |
| DW-EASE-002 | Row actions on Today (menu + context menu): Move to tomorrow, Edit, Skip today, Remove |
| DW-EASE-003 | Gentle Undo toast for **Move to tomorrow** and **Skip today** |
| DW-EASE-004 | Effort hint offers "Turn on Gentle Day" when the day looks full |
| DW-EASE-005 | Quick add: submit from the keyboard; optional When/Effort pills (defaults need no extra taps) |
| DW-EASE-006 | Reflect: multi-line fields, empty state only when there are no entries, no duplicate "Saved entry" card |
| DW-EASE-007 | Reflect: month calendar with previous/next month (DW-REFL-002 still holds) |
| DW-EASE-008 | Prepare: "Your checklists" first, starter templates collapsible; drag to reorder items |
| DW-EASE-009 | Routines: edit and pause/resume (`isActive`) |
| DW-EASE-010 | Routines and Helpers easy to find *(D3)* |
| DW-EASE-011 | Widgets use the design-system `sun.max` (variable fill, `dwSunlight`) instead of `bolt.heart` |

---

## 4. Proposed changes

### M1 — Fixes

#### `[MODIFY]` `Sources/DaywellCore/Services/DaywellBackupService.swift` — DW-FIX-001/002/003
- **Restore everything (001).** Pass `skippedDays` into the `Routine` init. For each checklist with an `activeRun`, insert a `ChecklistRun` (day, linkedTaskID, checkedItemIDs, startedAt, finishedAt).
- **One transaction (002).** Split deletion into `private func deleteAllEntities(save: Bool)`. Replace mode deletes without saving, inserts, then calls `context.save()` once. On any error, `context.rollback()` and rethrow. `DataResetService` keeps the saving version.
- **v2 key derivation (003).**
  ```swift
  // Pure and nonisolated, so it can run off the main actor.
  nonisolated static func deriveKeyV2(password: String, salt: Data, rounds: UInt32 = 600_000) -> SymmetricKey
  // Header: "DWBK" | version (UInt8) | salt (16) | [v2: rounds (UInt32 big-endian)] | AES-GCM combined
  ```
  - Export always writes v2. Import switches on the version byte: `1 → HKDF`, `2 → PBKDF2(rounds from header)`, otherwise `.invalidFormat`.
  - Storing the round count in the header lets it change later without another format bump.
  - Use `SecRandomCopyBytes` and check its status (it is ignored today).
  - Add `async` wrappers (`exportEncrypted(password:) async throws`) that derive the key in `Task.detached` and touch `ModelContext` only on the main actor.

#### `[MODIFY]` `Daywell/Views/BackupSheets.swift` — DW-FIX-003/012
- Show a `ProgressView` with "Protecting your backup…" while working, and disable the buttons.
- Delete `exportedURL` in `.onDisappear`.
- Replace `DispatchQueue.main.asyncAfter` with `Task { try? await Task.sleep(for: .seconds(1)); dismiss() }`.

#### `[MODIFY]` `DaywellWidgets/DaywellWidgetsBundle.swift` + `Sources/DaywellCore/Intents/DaywellAppIntents.swift` — DW-FIX-004
- Add `OpenEnergyCheckInIntent` (`openAppWhenRun = true`), which sets the pending route to `.energy`. `DaywellEnergyControl` uses it instead of `SetEnergyIntent(level: 3)`.
- `SetEnergyIntent` stays for Siri and Shortcuts, where the user states the level.

#### `[NEW]` `Sources/DaywellCore/Services/ReflectionDraft.swift` — DW-FIX-005
```swift
public struct ReflectionDraft: Equatable, Sendable {
    public var wentWell, wasDifficult, tomorrowNote: String
    public func isDirty(comparedTo saved: ReflectionSnapshot?) -> Bool
}
```
`ReflectViewModel.reload()` replaces the draft only if `selectedDay` changed or the draft has no unsaved edits.

#### `[MODIFY]` `Daywell/Views/TodayView.swift`, `TasksView.swift`, `SettingsSheetView.swift` — DW-FIX-006
- Show `GentleBanner(title: message, onDismiss: { viewModel.errorMessage = nil })` when `errorMessage != nil`.
- In Settings, replace `try? viewModel.resetAllData()` with a do/catch that sets the message.

#### `[MODIFY]` `Sources/DaywellCore/Services/SpotlightIndexingService.swift` — DW-FIX-007
- Add `remove(taskID:)` and `remove(checklistID:)`, called from `TaskService.deleteTask`, `RoutineService.skipInstance`, and the checklist delete path. The service is injected as optional so existing tests keep compiling.
- `syncAll` first removes items in Daywell's domains (`deleteSearchableItems(withDomainIdentifiers:)`), then re-indexes, so nothing goes stale even if one delete is missed.
- Log errors through `os.Logger` with `privacy: .private`.

#### `[MODIFY]` `SpotlightDeepLink` → `[NEW]` `Sources/DaywellCore/Services/DaywellRoute.swift` — DW-FIX-008
```swift
public enum DaywellRoute: Equatable, Sendable { case task(UUID), checklist(UUID), energy }
```
- `DaywellAppViewModel.pendingRoute`: `TodayView` / `TasksView` / `PrepareView` handle it (open `TaskEditorSheet`, push `ChecklistDetailView`, or show `EnergySheetView`), then clear it.
- `SpotlightDeepLink` stays as a typealias, so existing identifiers keep working.

#### `[MODIFY]` `Daywell/Views/RoutinesSheetView.swift` — DW-FIX-009
- Alert: "Remove this routine? You can't undo this." with Remove / Keep.

#### `[MODIFY]` `Daywell/DaywellApp.swift`, `DaywellAppViewModel.swift` — DW-FIX-010/011
- On `.active`, call `appViewModel.refreshOnForeground()` (scoped to the day, Today, and widget-written changes).
- Recovery message: "We couldn't open your saved data just now. It's still on this iPhone and hasn't been removed." The technical error is logged with `privacy: .private`.

### M2 — Efficiency

#### `[MODIFY]` `Sources/DaywellCore/Repositories/TaskRepository.swift` — DW-PERF-001
```swift
func fetch(scheduledOn day: LocalDay) throws -> [TaskItemSnapshot]          // #Predicate { $0.scheduledDay == raw }
func fetchIncomplete(scheduledBefore day: LocalDay) throws -> [TaskItemSnapshot]
func fetch(ids: Set<UUID>) throws -> [TaskItemSnapshot]
```
- Default protocol-extension versions filter `fetchAll()`, so existing test doubles still compile.
- `YYYY-MM-DD` strings sort the same way the dates do. If `<` on `String?` doesn't work in `#Predicate` on iOS 18, the fallback is: query `!isCompleted && scheduledDay != nil`, then filter in memory. Still much smaller than `fetchAll()`.

#### `[MODIFY]` `TodayService.swift`, `RoutineService.swift`, `TaskRepository.rescheduleMany` — DW-PERF-002
- Use the targeted queries. `TaskService.effortBudgetHint` and `TodayService` compute the hint in one place (removes duplicated logic).

#### `[NEW]` `Sources/DaywellCore/Services/RefreshPolicy.swift` — DW-PERF-003/005
```swift
public struct RefreshScope: OptionSet, Sendable { today, tasks, energyHistory, routines, helpers, settings, checklists, reflections }
public enum DaywellMutation: Sendable { case task, energy, routine, helper, setting(SettingKey), checklist, reflection, dayChanged, imported, reset }
public enum RefreshPolicy {
    public static func scope(for m: DaywellMutation) -> RefreshScope
    public static func reloadsWidgets(for m: DaywellMutation) -> Bool   // energy, task, gentle day, widget redaction, day, import, reset
    public static func syncsSpotlight(for m: DaywellMutation) -> Bool   // task, checklist, spotlight toggle, import, reset
}
```
`DaywellAppViewModel` replaces `refresh()` with `apply(_ mutation:)`, which loads only `RefreshPolicy.scope(for:)` and triggers side effects only when the policy says so.

#### `[MODIFY]` `DaywellAppViewModel.swift`, `DaywellRootTabView.swift` — DW-PERF-004/006
- Keep `lastEnsuredRoutineDay`. Call `ensureInstances` when the day changes or after a routine mutation.
- Remove the triple reload in `onChange(of: selectedTab)`. Each tab's view model keeps a `staleSince` marker that mutations set.

### M3 — Ease of use

#### `[NEW]` `Sources/DaywellCore/DesignSystem/DWToast.swift` + `[NEW]` `Sources/DaywellCore/Services/UndoAction.swift` — DW-EASE-003
- `DWToast` (DesignSystem, no model imports): `dwGlass(in: Capsule())`, message + optional "Undo", dismisses after 4 s (longer with VoiceOver on), posts an `AccessibilityNotification.Announcement`, crossfades with Reduce Motion.
- `UndoAction` (services): `.reschedule(taskID, from: LocalDay?)` and `.unskip(routineID, day)`. Adds `RoutineRepository.removeSkippedDay` and `RoutineService.undoSkip(routineID:on:)`, which removes the skip and re-creates the instance.

#### `[MODIFY]` `Daywell/Views/TodayView.swift` — DW-EASE-001/002/004
- **001:** If `.checkInPrompt`, embed `EnergySelector`; a tap saves with `.selection` haptics. A quiet "Add a note or see history" link opens the sheet. VoiceOver adjustments wait 0.6 s after the last change before saving, so each step isn't a separate write.
- **002:** `TaskRow` gets an `ellipsis` `Menu` and a `.contextMenu` with the same actions as the swipe actions in Tasks (DW-TASK-007 parity).
- **004:** When `isOverBudget && !isGentleDayActive`, the hint banner gets a "Turn on Gentle Day" action.

#### `[MODIFY]` `Daywell/Views/QuickAddTaskSheet.swift` — DW-EASE-005
- `.submitLabel(.done)` with `.onSubmit`. Optional When (Today/Tomorrow/Someday) and Effort pills, defaulting to Today and 2. Uses `TaskService.createTask` when the user picks a non-default value.

#### `[NEW]` `Sources/DaywellCore/Services/ReflectionCalendar.swift` + Reflect UI — DW-EASE-006/007
- `ReflectionCalendar.month(containing:calendar:)` returns padded weeks that respect `calendar.firstWeekday`, tested across DST and time zones.
- UI: month header with previous/next buttons (no future months), weekday labels, today ring, lavender dot for days with a reflection. Fields use `axis: .vertical` with `.lineLimit(3...6)`.

#### `[MODIFY]` `PrepareView.swift`, `RoutinesSheetView.swift`, `TasksView.swift` — DW-EASE-008/009/010
- Prepare: once checklists exist, templates move into a collapsed `DisclosureGroup` below them. `ChecklistDetailView` items become a `List` with `.onMove`, and the Move up/down actions stay for VoiceOver.
- Routines: tapping a row opens it in the edit form. A pause toggle calls `RoutineService.updateRoutine(isActive:)`.
- Switcher placement per D3.

#### `[MODIFY]` `DaywellWidgets/DaywellWidgetsBundle.swift` — DW-EASE-011
- `Image(systemName: "sun.max", variableValue: Double(energy) / 5)` tinted `dwSunlight` in all families. Accessory families keep the system tint.

### Docs (with each milestone)

| File | Update |
| --- | --- |
| `docs/ROADMAP.md` | Add Phase 7 table with the IDs above; mark done per milestone |
| `docs/ACCEPTANCE.md` | Given/When/Then for every DW-FIX / DW-PERF / DW-EASE ID |
| `docs/TDD.md` | §5.5 key derivation v2 *(D1)*; §6 refresh policy; §7 control opens the picker |
| `docs/PRIVACY.md` | PRIV-R8 wording ("PBKDF2-derived key") |

---

## 5. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Scoped refresh misses a dependency (stale UI) | `RefreshPolicy` is a pure table with one test per mutation; `refreshAll()` stays as the safe fallback for day change, import, and reset |
| String `<` not supported in `#Predicate` | Fallback query described in DW-PERF-001 |
| PBKDF2 is slow on older devices | Off main actor, progress UI, round count stored in the header |
| One-tap energy records a level by accident | It's an upsert, can be changed any time, and the card shows the result right away; no penalty |
| UI test churn from Today layout changes | Update accessibility identifiers in the same commit; run `./scripts/test.sh` per milestone |

## 6. Non-goals

No schema migration, no new dependencies, no networking, no streaks or scores, no energy interpretation, no iPad layout (still in the backlog).

---

## 7. Verification plan

Every ID follows the AGENTS.md TDD loop: a failing test named after the ID (e.g. `@Test("DW-FIX-002 replace import is atomic")`), the minimum code to pass, refactor, commit.

### Automated tests
```bash
swift test            # DaywellCore unit and integration tests (fast)
xcodegen generate
./scripts/test.sh     # core + app + XCUITest on the simulator (each milestone)
```

| Area | Key tests |
| --- | --- |
| Backup | Round-trip compares **every** entity, including skippedDays and runs (001). Corrupt payload in Replace mode leaves the store unchanged (002). v2 round-trip, v1 fixture still imports, unknown version rejected, wrong password changes nothing (003) |
| Reflection | Dirty draft survives `reload()`; changing the day loads the saved entry (FIX-005). Month grid across DST, time zones, `firstWeekday` (EASE-007) |
| Spotlight | Delete or skip calls `delete(identifiers:)`; turning Spotlight off purges everything (FIX-007) |
| Routing | `DaywellRoute` parses `task`, `checklist`, `energy`, and legacy URLs (FIX-008) |
| Efficiency | Spy `TaskRepository`: `snapshot(on:)` and `ensureInstances` make **0** `fetchAll()` calls (PERF-002). `RefreshPolicy` table tests (PERF-003/005). `ensureInstances` runs once per day (PERF-004) |
| Undo | Undoing a reschedule restores the original day; `undoSkip` removes the skip and re-creates exactly one instance (EASE-003) |
| Privacy | `PrivacyAuditTests` still pass (`CommonCrypto` is allowed; no networking tokens) |
| UI (XCUITest) | One-tap energy on Today, Undo toast, routine remove confirmation, Control Center route to the picker, error banner; `performAccessibilityAudit()` on changed screens |

### Manual checks
- Simulator in light/dark mode, Dynamic Type AX5, Reduce Motion, Reduce Transparency, and VoiceOver.
- Type a reflection → switch tabs → come back: the text is still there.
- Complete a task from the widget → open the app: Today is updated.
- Export (v2) → Replace import → Merge import; the temp file is gone after dismissing; a v1 file still imports.
- Change the time to 23:59 → wait for midnight with the app open: greeting, Today, and routines roll over.
