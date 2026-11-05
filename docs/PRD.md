# Daywell — Product Requirements Document

**Version:** 1.1 (native iOS)
**Status:** Approved
**Tagline:** *Make today a little easier.*
**Subtitle:** A gentle daily companion for life's harder seasons.

> Source: [archive/DAYWELL_SPEC_ORIGINAL.md](archive/DAYWELL_SPEC_ORIGINAL.md). This document supersedes the product sections of the original spec. Engineering lives in [TDD.md](TDD.md), privacy in [PRIVACY.md](PRIVACY.md), acceptance criteria in [ACCEPTANCE.md](ACCEPTANCE.md), visual identity in [DESIGN.md](DESIGN.md), and sequencing in [ROADMAP.md](ROADMAP.md).

---

## 1. Product vision

Daywell is a privacy-first daily planning app for iPhone. It helps people going through cancer treatment and recovery plan everyday activities around their own energy, priorities, and circumstances.

**Daywell is not a medical application.** It does not diagnose, interpret symptoms, recommend treatments, or provide medical advice.

Its purpose is to help people keep a sense of control over everyday life when their circumstances make that hard.

## 2. The problem

Traditional productivity apps assume fairly predictable energy levels and schedules. People in cancer treatment may experience:

- Unpredictable daily energy.
- Difficulty maintaining routines.
- Cognitive overload.
- Difficulty prioritizing everyday tasks.
- Frustration when plans change.
- Difficulty communicating practical needs to family.

Most task apps are not designed for these circumstances. Many make them worse with streaks, overdue badges, and productivity pressure.

## 3. Target audience

- **Primary:** Adults actively undergoing cancer treatment.
- **Secondary:** Cancer survivors navigating recovery, and people managing other demanding health circumstances.
- **Platform:** iPhone, iOS 18 and later. iPad, Apple Watch and Android are out of scope for v1.

## 4. Product objectives

1. Make daily planning feel less overwhelming.
2. Help users prioritize what matters.
3. Make it easy to adjust plans when circumstances change.
4. Encourage self-compassion rather than productivity pressure.
5. Keep all personal information on the user's iPhone, and only there.

## 5. Non-goals

Daywell will not:

- Provide medical advice.
- Track or interpret medical symptoms.
- Recommend medication or treatment.
- Integrate with hospital systems or HealthKit.
- Require user registration or an account.
- Maintain a social network.
- Upload personal information to any server, including iCloud.
- Use AI to analyze user behavior.
- Include analytics, advertising, or third-party SDKs.

## 6. Product principles

| Principle | What it means in practice |
| --- | --- |
| **Gentle, not productive** | No streaks, no red badges, no "overdue". Unfinished tasks are offered "Move to tomorrow?" |
| **The user is in charge** | Energy is a personal planning preference. It never locks or restricts tasks automatically. |
| **Private by construction** | No network code, no accounts, no cloud, no backups. Data leaves the phone only when the user explicitly exports or shares it. |
| **Calm, not clinical** | Warm cream, sage, and sunlight, never hospital blue. Welcoming typography and generous spacing. |
| **Small steps are enough** | Every flow should be possible in a few taps on a low-energy day. |

## 7. Modules

The spec's six modules, plus additions approved for v1.0.

| # | Module | Summary | Roadmap phase |
| --- | --- | --- | --- |
| 01 | **Today** | Greeting, today's energy, priorities, gentle progress, quick add, Gentle Day mode | 2 |
| 02 | **My Energy** | Five-level personal energy check-in with optional note and personal history | 2 |
| 03 | **My Tasks** | Create, edit, complete, delete, reschedule; priority and effort; Today / Upcoming / Someday | 2 |
| 04 | **Prepare** | Reusable checklists for recurring situations (treatment day, appointment, groceries, rest day, custom) | 3 |
| 05 | **Reflect** | Optional daily reflection prompts and a calendar of past entries | 3 |
| 06 | **Reminders** | Local-only, off-by-default reminders with privacy-safe wording | 4 |
| 07 | **Routines** | Repeating tasks that can be skipped without penalty | 4 |
| 08 | **My Helpers** | Practical requests others can help with, shared via the iOS share sheet | 4 |
| 09 | **System integrations** | Widgets, interactive widgets, Lock Screen/StandBy, Siri & Shortcuts, Control Center | 5 |
| 10 | **Privacy & safety** | Face ID lock, encrypted export/import, delete all data, onboarding disclaimer | 6 |

### 7.1 Today
The home screen and main experience.
- Time-of-day greeting ("Good morning.") with supportive subtext ("Let's make today manageable.").
- Today's energy card. Tap to set or change it.
- Today's priorities, grouped Essential → Optional → Can wait.
- A gentle progress ring with no streaks and no comparisons.
- A floating quick-add button.
- A prompt to bring yesterday's unfinished tasks forward. The user can dismiss it.
- **Gentle Day mode:** one tap hides Optional and Can-wait tasks for today.

### 7.2 My Energy
A personal planning preference, not a measurement.
- Five-level selector (1–5) with kind copy for each level.
- Optional short note.
- Can be changed any time during the day; the latest value is kept.
- A personal history view (calendar + simple chart) of the user's own entries, with **no interpretation**.
- Never restricts tasks automatically. An optional "effort budget" hint is informational only.

### 7.3 My Tasks
- Create, edit, and delete tasks (delete asks for confirmation).
- Fields: title (required), notes, priority (essential / optional / can wait), effort (1–5), scheduled date (optional; tasks without a date go to "Someday").
- Mark complete or incomplete.
- Reschedule unfinished tasks without duplicating them.
- Swipe actions: complete, move to tomorrow, delete.

### 7.4 Prepare
Reusable checklists for recurring situations. The user owns all the content.
- Editable starter templates: treatment day, appointment, groceries, rest day.
- Create custom checklists; add, reorder, and delete items.
- "Use" a checklist (check items off), then reset it for next time.
- Optionally link a checklist to a date or task.

### 7.5 Reflect
- Optional daily prompts: *What went well? What was difficult? What would make tomorrow easier?*
- Browse previous entries in a calendar.
- An optional gentle evening prompt on the Today screen.

### 7.6 Reminders
- Local notifications only, **off by default**.
- Energy check-in reminder at a time the user chooses.
- Optional per-task reminders.
- Notification text contains no personal content unless the user opts in.

### 7.7 Routines
- Repeating tasks: daily, weekdays, or custom days of the week.
- Skipping a day carries no penalty and there are no streaks.

### 7.8 My Helpers
- Record practical requests (meals, rides, errands, company, household, other).
- Mark requests as done.
- Turn selected requests into a friendly message and share it through the native share sheet. Sharing is always user-initiated.

### 7.9 System integrations
- Home Screen widgets (energy + today's priorities); interactive completion of tasks from the widget.
- Lock Screen and StandBy widgets, with optional redaction while the phone is locked.
- App Intents for Siri and Shortcuts: add a task, set energy, ask what's on today.
- Control Center control for a quick energy check-in.
- On-device Spotlight indexing, which can be turned off.

### 7.10 Privacy & safety
- Optional Face ID / passcode app lock; screen content is hidden in the app switcher.
- Optional password-encrypted export and import of all data, so the user can make their own backup.
- "Delete all my data" in Settings.
- Onboarding that clearly states Daywell is not a medical app.

## 8. Success measures (qualitative for v1)

Daywell collects no analytics, so success is measured through direct feedback.
- A patient or caregiver can set energy and plan a day in under one minute.
- Testers describe the app as calm or supportive, not clinical or demanding.
- No tester reports feeling guilty about unfinished tasks.

## 9. Release criteria (v1.0)

- All core screens work; data persists through restarts.
- All features work offline; the app contains no network code.
- Database migrations are tested.
- Destructive actions ask for confirmation.
- VoiceOver labels are present; Dynamic Type works up to the largest accessibility size.
- No personal information is sent anywhere unless the user explicitly shares or exports it.
- Privacy disclosures accurately describe backup, export, and sharing behavior.
- A patient or caregiver has tested the app.

## 10. Naming

**Daywell** was chosen. Before any public release, check App Store name availability, trademarks, domains, and social handles. Shortlisted alternatives: Morrow, Solday, Daylight.
