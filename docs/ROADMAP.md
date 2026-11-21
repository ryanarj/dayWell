# Daywell — Roadmap

**Version:** 1.1 (native iOS) · **Status:** Approved

Every feature ID here has Given/When/Then criteria in [ACCEPTANCE.md](ACCEPTANCE.md). Each phase starts with its own detailed implementation plan and is built test-first (see [AGENTS.md](../AGENTS.md)).

## Decisions

| Decision | Choice |
| --- | --- |
| Name | **Daywell** — *Make today a little easier.* |
| Stack | Native **SwiftUI + SwiftData**, no third-party dependencies |
| Platform | **iPhone only**, **iOS 18+** (Liquid Glass on iOS 26+, material fallback below) |
| Data | **On the iPhone only**: no server, no CloudKit, excluded from backups, file protection on |
| Project | **XcodeGen** (`project.yml`) |
| Distribution | **Local builds** (simulator + free Apple ID). TestFlight and App Store wait for a paid account |

## Phase overview

```mermaid
flowchart LR
    P0["0 Docs and setup"] --> P1["1 Foundation"]
    P1 --> P2["2 Today, Energy, Tasks"]
    P2 --> CP(("Local device checkpoint"))
    CP --> P3["3 Prepare and Reflect"]
    P3 --> P4["4 Reminders, Routines, Helpers"]
    P4 --> P5["5 Widgets, Siri, Control Center"]
    P5 --> P6["6 Privacy, polish, release-ready"]
    P6 --> R(("v1.0 local build"))
    R --> P7["7 v1.1 polish"]
```

| Phase | Theme | Estimate | Status |
| --- | --- | --- | --- |
| 0 | Docs and repo setup | ½ day | ✅ Done |
| 1 | Foundation | Week 1 | ✅ Done |
| 2 | Core: Today, Energy, Tasks | Week 2 | ✅ Done |
| 3 | Prepare and Reflect | Week 3 | ✅ Done |
| 4 | Reminders, Routines, Helpers | Week 4 | ✅ Done |
| 5 | System integrations | Week 5 | ✅ Done |
| 6 | Privacy hardening, polish, release-ready | Week 6–7 | ✅ Done |
| 7 | v1.1 Polish (Fixes, Efficiency, Ease of Use) | — | 🚧 In Progress |

Estimates assume a solo developer working with AI assistance. They are not commitments.

---

## Phase 0 — Docs and repo setup

| ID | Deliverable |
| --- | --- |
| DW-SETUP-001 | `docs/PRD.md` |
| DW-SETUP-002 | `docs/TDD.md` |
| DW-SETUP-003 | `docs/PRIVACY.md` |
| DW-SETUP-004 | `docs/ACCEPTANCE.md` |
| DW-SETUP-005 | `docs/DESIGN.md` |
| DW-SETUP-006 | `docs/ROADMAP.md` |
| DW-SETUP-007 | `AGENTS.md` |
| DW-SETUP-008 | `README.md`; original spec archived to `docs/archive/` |

## Phase 1 — Foundation

| ID | Feature |
| --- | --- |
| DW-FND-001 | XcodeGen `project.yml`: app, widget extension, UI tests, `DaywellCore` package; iPhone only, iOS 18 |
| DW-FND-002 | Swift 6 language mode, strict concurrency, warnings treated as errors |
| DW-FND-003 | `DaywellStore` factory: App Group with fallback, no CloudKit, backup exclusion, file protection |
| DW-FND-004 | `DaywellSchemaV1` + `DaywellMigrationPlan`, with migration test harness |
| DW-FND-005 | `LocalDay` type, tested across time zones, DST and midnight |
| DW-FND-006 | Design system: tokens, typography, `dwGlass`, `DWCard`, `DWButton`, `PriorityBadge`, `EmptyState` |
| DW-FND-007 | Tab shell: Today · Tasks · Prepare · Reflect |
| DW-FND-008 | Design gallery screen for debug builds |
| DW-FND-009 | `scripts/test.sh` + optional GitHub Actions running `swift test` |

## Phase 2 — Core: Today, Energy, Tasks

| ID | Feature |
| --- | --- |
| DW-ENERGY-001 | Set today's energy (1–5); values outside 1–5 are rejected |
| DW-ENERGY-002 | One entry per day; the latest value wins |
| DW-ENERGY-003 | Optional energy note |
| DW-ENERGY-004 | Personal history: calendar + Swift Charts (no interpretation) |
| DW-TASK-001 | Create a task: title, notes, priority, effort, date |
| DW-TASK-002 | Reschedule an unfinished task without duplicating it |
| DW-TASK-003 | Edit a task |
| DW-TASK-004 | Complete / uncomplete a task |
| DW-TASK-005 | Delete a task with confirmation |
| DW-TASK-006 | Tasks screen: Today / Upcoming / Someday, grouped by priority |
| DW-TASK-007 | Swipe actions: complete, move to tomorrow, delete |
| DW-TASK-008 | Effort budget hint (informational only) |
| DW-TODAY-001 | Greeting based on time of day |
| DW-TODAY-002 | Energy card |
| DW-TODAY-003 | Today's priorities |
| DW-TODAY-004 | Gentle progress ring |
| DW-TODAY-005 | Floating glass quick-add button |
| DW-TODAY-006 | Bring yesterday's unfinished tasks forward |
| DW-TODAY-007 | Gentle Day mode |

**Checkpoint:** install on a personal iPhone (free Apple ID) and use it for a few days.

## Phase 3 — Prepare and Reflect

| ID | Feature |
| --- | --- |
| DW-PREP-001 | Checklists and items: create, edit, reorder, delete |
| DW-PREP-002 | Editable starter templates |
| DW-PREP-003 | Use a checklist and reset it (`ChecklistRun`) |
| DW-PREP-004 | Link a checklist to a date or task |
| DW-REFL-001 | Daily reflection prompts |
| DW-REFL-002 | Calendar of past reflections |
| DW-REFL-003 | Gentle evening reflection prompt |

## Phase 4 — Reminders, Routines, Helpers

| ID | Feature |
| --- | --- |
| DW-REM-001 | Local notifications, off by default |
| DW-REM-002 | Energy check-in reminder |
| DW-REM-003 | Per-task reminder |
| DW-REM-004 | No personal content in notifications by default |
| DW-ROUT-001 | Repeating tasks (routines) |
| DW-ROUT-002 | Skip a routine for today without penalty |
| DW-HELP-001 | Helper requests by category |
| DW-HELP-002 | Mark helper requests as done |
| DW-HELP-003 | Share a friendly request message via the share sheet |

## Phase 5 — System integrations

| ID | Feature |
| --- | --- |
| DW-SYS-001 | Home Screen widgets |
| DW-SYS-002 | Interactive widget: complete a task |
| DW-SYS-003 | Lock Screen and StandBy widgets |
| DW-SYS-004 | App Intents: add a task, set energy, today's summary |
| DW-SYS-005 | Control Center energy control |
| DW-SYS-006 | On-device Spotlight indexing (can be turned off) |
| DW-SYS-007 | Widget redaction while the phone is locked |

## Phase 6 — Privacy hardening, polish, release-ready

| ID | Feature |
| --- | --- |
| DW-PRIV-001 | Offline operation verified by UI tests |
| DW-PRIV-002 | No-network audit |
| DW-PRIV-003 | Backup exclusion and file protection tests |
| DW-PRIV-004 | Face ID / passcode app lock + app switcher privacy cover |
| DW-PRIV-005 | Encrypted export and import |
| DW-PRIV-006 | Delete all my data |
| DW-PRIV-007 | Privacy manifest; "Data Not Collected" |
| DW-UX-001 | Onboarding with medical disclaimer and backup notice |
| DW-UX-002 | Accessibility: VoiceOver, Dynamic Type AX5, Reduce Motion/Transparency, contrast |
| DW-UX-003 | String Catalogs (ready for localization) |
| DW-UX-004 | App icon (light, dark and tinted) and launch screen |
| DW-QA-001 | XCUITest end-to-end suite |
| DW-QA-002 | Edge-case tests: time zone, DST, midnight, backgrounding, migration failure, low storage |
| DW-REL-001 | Release-ready checklist; App Store submission once a paid account exists |

## Phase 7 — v1.1 Polish

### M1 — Fixes (P0)

| ID | Feature | Status |
| --- | --- | --- |
| DW-FIX-001 | Import restores `Routine.skippedDays` and active `ChecklistRun` | ⏳ Planned |
| DW-FIX-002 | Replace import runs in one atomic transaction | ⏳ Planned |
| DW-FIX-003 | Backup format v2 (PBKDF2-HMAC-SHA256 off main actor; v1 readable) | ⏳ Planned |
| DW-FIX-004 | Control Center opens energy picker without silently recording level 3 | ⏳ Planned |
| DW-FIX-005 | Reflection drafts survive `reload()` and tab switches | ⏳ Planned |
| DW-FIX-006 | App-level `errorMessage` surfaces as a dismissible gentle banner | ⏳ Planned |
| DW-FIX-007 | Deleted tasks and checklists are removed from Spotlight | ⏳ Planned |
| DW-FIX-008 | Spotlight and widget deep links open the target task, checklist, or energy sheet | ⏳ Planned |
| DW-FIX-009 | Removing a routine asks for confirmation | ⏳ Planned |
| DW-FIX-010 | Foreground refresh updates greeting, day rollover, and widget completions | ⏳ Planned |
| DW-FIX-011 | Calm store recovery copy and private logging | ⏳ Planned |
| DW-FIX-012 | Clean up temporary backup export files and handle reset errors explicitly | ⏳ Planned |

### M2 — Efficiency (P1)

| ID | Feature | Status |
| --- | --- | --- |
| DW-PERF-001 | Targeted task queries using `#Index` on `scheduledDay` | ⏳ Planned |
| DW-PERF-002 | `TodayService`, `RoutineService`, and `rescheduleMany` avoid `fetchAll()` | ⏳ Planned |
| DW-PERF-003 | Scoped refreshes driven by pure `RefreshPolicy` in `DaywellCore` | ⏳ Planned |
| DW-PERF-004 | Routine instances materialized once per day and on routine changes | ⏳ Planned |
| DW-PERF-005 | Gate widget timeline reloads and Spotlight syncs to relevant mutations | ⏳ Planned |
| DW-PERF-006 | Tab switches reload only the visible tab when stale | ⏳ Planned |

### M3 — Ease of Use (P2)

| ID | Feature | Status |
| --- | --- | --- |
| DW-EASE-001 | One-tap inline energy check-in on Today | ⏳ Planned |
| DW-EASE-002 | Direct row actions on Today (menu + context menu) | ⏳ Planned |
| DW-EASE-003 | Gentle Undo toast for Move to tomorrow and Skip today | ⏳ Planned |
| DW-EASE-004 | Actionable Gentle Day suggestion in effort budget hint | ⏳ Planned |
| DW-EASE-005 | Quick Add keyboard submit and optional When/Effort pills | ⏳ Planned |
| DW-EASE-006 | Reflect multi-line inputs, conditional empty state, and cleaner layout | ⏳ Planned |
| DW-EASE-007 | Reflect month-browsable calendar | ⏳ Planned |
| DW-EASE-008 | Prepare checklist-first order, collapsible templates, drag reorder | ⏳ Planned |
| DW-EASE-009 | Routine edit and pause/resume | ⏳ Planned |
| DW-EASE-010 | Segmented switchers for Routines in Tasks and Helpers in Prepare | ⏳ Planned |
| DW-EASE-011 | Widgets use design-system `sun.max` instead of `bolt.heart` | ⏳ Planned |

## Backlog (after v1.0)

- Apple Watch energy check-in
- iPad layout
- Focus filters
- Localization (Spanish first)
- Themes
- TestFlight beta (needs a paid account)
