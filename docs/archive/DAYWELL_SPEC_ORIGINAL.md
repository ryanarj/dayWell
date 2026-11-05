I think we should treat this as a real product from day one, with a clear identity, product requirements, technical architecture, and test-driven development plan.

For the name, I'd move away from explicitly cancer-related names. The app should feel uplifting, calm, and personal. Someone should be able to keep it on their phone without feeling like they're opening a medical app.

# 1. Naming the app

I'd explore names around three ideas: making today easier, finding balance, and taking life one day at a time.

## My top 8 name candidates

1. Daywell

My favoriteTagline: Make today a little easier.

Warm, memorable, positive, and not explicitly medical. Suggests living well one day at a time.

2. Solace

Tagline: A little space to breathe.

Comforting and emotionally meaningful. May be difficult to differentiate because the word is widely used.

3. Morrow

Tagline: One day at a time.

Modern, short, and optimistic. Has a subtle connection to tomorrow without demanding it.

4. Kindred

Tagline: Make room for what matters.

Friendly and human. Suggests connection and support.

5. Everday

Tagline: Your day, at your pace.

A play on everyday and ever. Suggests continuity and flexibility.

6. Solday

Tagline: A gentler way through today.

A distinctive-sounding combination of sun and day.

7. Littleby

Tagline: Small steps are enough.

Friendly and approachable. Built around the idea of taking things little by little.

8. Daylight

Tagline: Find your pace. Make room for life.

Still a strong candidate, although the name is relatively generic and likely harder to own.

My recommendation is Daywell.

# daywell

Make today a little easier.

A gentle daily companion for life's harder seasons.

These are creative naming proposals, not cleared trademarks. Before committing, we should check App Store availability, trademarks, domains, and social handles.

# 2. Product requirements document (PRD)

Proposed product specification v1.0# Daywell

Your day, at your pace.

## Product vision

Daywell is a privacy-first daily planning application designed to help people navigating cancer treatment and recovery manage everyday activities according to their personal energy, priorities, and circumstances.

It is not a medical application.

It does not diagnose, interpret symptoms, recommend treatments, or provide medical advice.

Its purpose is to help people maintain a sense of control over everyday life when their circumstances make that difficult.

## The problem

Traditional productivity applications assume that people have relatively predictable energy levels and schedules.

People undergoing cancer treatment may experience:

- Unpredictable daily energy.
- Difficulty maintaining routines.
- Cognitive overload.
- Difficulty prioritizing everyday tasks.
- Frustration when plans change.
- Difficulty communicating practical needs to family.

Most traditional task applications are not designed around these circumstances.

## Target audience

Primary audience: Adults actively undergoing cancer treatment.

Secondary audience: Cancer survivors navigating recovery and people managing other demanding health circumstances.

## Product objectives

1. Make daily planning feel less overwhelming.
2. Help users prioritize what matters.
3. Make it easier to adjust plans when circumstances change.
4. Encourage self-compassion rather than productivity pressure.
5. Keep all personal information on the user's device.

## Non-goals

Daywell will not:

- Provide medical advice.
- Track or interpret medical symptoms.
- Recommend medication or treatment.
- Integrate with hospital systems.
- Require user registration.
- Maintain a social network.
- Upload personal information to a server.
- Use AI to analyze patient behavior.

# 3. Core application features

I'd divide the application into six modules.

Avery — Wellness App Dashboard 🌿 by Hana Youssef on Dribbble

01. Today Dashboard

The home screen and primary experience.

- Friendly daily greeting.
- Today's personal energy setting.
- Tasks for today.
- Daily progress.
- Quick-add task button.
- Gentle reminders.

MVP essential

Autism Energy Tracker for Burnout | Spoons

02. My Energy

A subjective personal planning preference.

- Five-level energy selector.
- Optional daily note.
- Ability to change throughout the day.
- No automatic task restrictions.
- No medical interpretation.

MVP essential

元气待办 - 可爱的待办清单，结合「四象限工作法」和「番茄工作法」（ iOS 下载）

03. My Tasks

- Create, edit and delete tasks.
- Assign personal effort levels.
- Essential, optional and can-wait categories.
- Mark tasks complete.
- Reschedule unfinished tasks.
- Optional due dates.

MVP essential

Morning Routine Ideas: What Actually Makes a Difference - Macaron

04. Prepare

Reusable checklists for recurring situations.

- Treatment-day preparation.
- Appointment preparation.
- Grocery preparation.
- Rest-day preparation.
- Custom checklists.

Users create and control their own checklist content.

MVP essential

Honeydo

05. My Helpers

- Record things others can help with.
- Categorize practical requests.
- Mark requests as completed.
- Generate a shareable request.
- Use the native phone share sheet.

MVP optional / phase 2

Still — A quiet place to be with yourself.

06. Reflection

- Optional daily reflection.
- What went well?
- What was difficult?
- What would make tomorrow easier?
- Browse previous entries.

MVP optional / phase 2

## 4. Application navigation

I'd keep the navigation simple with four main tabs.

## daywell

# Good morning.

Let's make today manageable.

YOUR ENERGY TODAY

# 3 / 5

A little room for a few things.

Today's priorities

Pick up groceries

Essential

Call a friend

Optional

Organize the kitchen

Can wait

Today

Tasks

Prepare

Reflect

Conceptual screen — illustrative design, not a finished application.

# 5. Technical design document (TDD)

This is the engineering specification I would hand to an AI coding agent.

## Recommended technology stack

| Component | Technology |
| --- | --- |
| Mobile framework | React Native |
| Development environment | Expo |
| Language | TypeScript |
| Navigation | Expo Router |
| Local database | expo-sqlite |
| State management | Zustand |
| UI styling | React Native StyleSheet |
| Schema validation | Zod |
| Unit testing | Jest |
| Component testing | React Native Testing Library |
| E2E testing | Maestro |
| Icons | Lucide React Native |
| CI | GitHub Actions |

I'd choose Expo because it reduces native configuration overhead for a solo developer.

## Architecture

Presentation Layer

Screens · Components · Navigation

Application Layer

Task Service · Energy Service · Checklist Service

Data Access Layer

Repositories · Validation · Database transactions

SQLite

Persistent local storage

There will be no application backend, authentication provider, cloud database, or AI service.

## Project structure

text

```text
daywell/
├── app/
│   ├── (tabs)/
│   │   ├── index.tsx
│   │   ├── tasks.tsx
│   │   ├── prepare.tsx
│   │   └── reflect.tsx
│   ├── task/
│   │   └── [id].tsx
│   ├── onboarding.tsx
│   └── settings.tsx
│
├── src/
│   ├── components/
│   │   ├── TaskCard.tsx
│   │   ├── EnergySelector.tsx
│   │   ├── PriorityBadge.tsx
│   │   └── EmptyState.tsx
│   │
│   ├── features/
│   │   ├── tasks/
│   │   ├── energy/
│   │   ├── checklists/
│   │   └── reflections/
│   │
│   ├── database/
│   │   ├── migrations/
│   │   ├── schema.ts
│   │   └── connection.ts
│   │
│   ├── repositories/
│   ├── services/
│   ├── stores/
│   ├── hooks/
│   ├── types/
│   └── utils/
│
├── tests/
│   ├── unit/
│   ├── integration/
│   └── e2e/
│
├── docs/
│   ├── PRD.md
│   ├── TDD.md
│   └── PRIVACY.md
│
└── package.json
```

# 6. Database design

I'd start with five tables.

### Tasks

| Field | Type | Description |
| --- | --- | --- |
| id | TEXT | UUID |
| title | TEXT | Task title |
| notes | TEXT | Optional details |
| priority | TEXT | essential / optional / can\_wait |
| effort | INTEGER | User-assigned 1–5 |
| scheduled\_date | TEXT | Local date |
| completed | INTEGER | Boolean |
| created\_at | TEXT | Creation timestamp |
| updated\_at | TEXT | Update timestamp |

### Daily energy

| Field | Type | Description |
| --- | --- | --- |
| id | TEXT | UUID |
| date | TEXT | Local date |
| level | INTEGER | 1–5 |
| note | TEXT | Optional personal note |

Unique constraint: one entry per day.

### Checklists

- id
- title
- description
- created\_at

### Checklist items

- id
- checklist\_id
- title
- sort\_order

### Reflections

- id
- date
- what\_went\_well
- what\_was\_difficult
- tomorrow\_note
- created\_at

All data remains local.

One additional requirement: SQLite should use parameterized queries, migrations should be versioned, and database access should be isolated behind repositories.

For sensitive data, I'd also assess encrypted database support before public launch. We should explicitly exclude the database from cloud backups if our promise is that information stays on the device. Device-level encryption alone is not the same as guaranteeing no cloud backup.

# 7. Test-driven development strategy

This is where I'd be strict.

We write tests before implementation. AI coding agents tend to generate lots of code quickly, but that doesn't mean the code is correct.

Our workflow:

1. Write failing test
   Define the expected behavior.
2. Implement minimum code
   Only implement what's required to pass.
3. Run test suite
   Verify expected behavior and existing features.
4. Refactor
   Improve code without changing behavior.
5. Commit
   Keep changes small and independently reviewable.

## Example test cases

### Energy module

| Test | Expected result |
| --- | --- |
| Set energy to 3 | Value saved as 3 |
| Set energy to 0 | Validation failure |
| Set energy to 6 | Validation failure |
| Change energy twice | Latest value persisted |
| Retrieve previous day | Correct historical value |

### Task module

| Test | Expected result |
| --- | --- |
| Create task | Task saved locally |
| Empty task title | Validation error |
| Update task | Changes persisted |
| Complete task | Completed flag updated |
| Delete task | Task removed |
| Reschedule task | Scheduled date updated |
| App restart | Task remains available |

### Privacy module

| Test | Expected result |
| --- | --- |
| Launch app offline | Core functionality works |
| Create personal entry | No network request |
| Delete personal entry | Entry removed from database |
| Export disabled | No automatic cloud export |
| App logs | No personal content leaked |
| Analytics | No personal data collected |

We should also test time-zone changes, daylight-saving transitions, app backgrounding, database migration failures, and low-storage conditions.

# 8. Detailed feature acceptance criteria

Here is an example of how I'd write a requirement for the task module.

DW-TASK-001: Create a task

Given the user is on the task screen:

- When they tap Add Task, a task creation interface appears.
- The user can enter a title.
- The user can optionally enter notes.
- The user can assign a priority.
- The user can assign an effort level.
- The user can select a scheduled date.
- When they save, the task is persisted locally.
- The task appears in the appropriate task list.

DW-TASK-002: Reschedule unfinished task

Given a task is incomplete:

- The user can choose a different date.
- The task is moved to the selected date.
- The task is not duplicated.
- Its completion state remains unchanged.

DW-PRIVACY-001: Offline functionality

Given the device has no internet connection:

- Users can create tasks.
- Users can edit tasks.
- Users can access historical data.
- Users can create and edit checklists.
- Users can record reflections.

No remote service is required for these operations.

# 9. Development roadmap

I'd divide development into four milestones.

| Milestone | Deliverable | Target |
| --- | --- | --- |
| M1 | App foundation, navigation, database | Week 1 |
| M2 | Today, energy, tasks | Week 2 |
| M3 | Checklists, reflection, reminders | Week 3 |
| M4 | Testing, accessibility, privacy, beta | Week 4 |

The schedule is an estimate for a focused solo developer using AI assistance, not a guarantee.

## MVP release criteria

We don't release until:

- All core screens work.
- Local data persists through restarts.
- Core features work offline.
- Database migrations are tested.
- Destructive actions have appropriate confirmation.
- Accessibility labels are present.
- Dynamic text sizing works.
- No personal information is sent to third-party services.
- Privacy disclosures accurately reflect backup and sharing behavior.
- A patient or caregiver has tested the prototype.

# 10. AI engineering workflow

I'd use an AI coding agent as a development partner, not let it build the entire app in one giant prompt.

Recommended order:

1. Generate the Expo project and configure TypeScript.
2. Implement the database schema and migrations.
3. Write repository tests.
4. Implement the task service.
5. Implement the energy service.
6. Build the UI components.
7. Connect screens to the services.
8. Add checklists and reflection.
9. Add reminders.
10. Run integration and end-to-end tests.

I'd keep the PRD, TDD, privacy requirements, and acceptance criteria in the repository so the coding agent always has a source of truth.

# 11. What I would build first

I would resist building all six modules immediately.

The first release should contain just:

Daywell MVP

Build first

# Make today manageable.

The smallest useful version of Daywell.

Today dashboard

Energy check-in

Task management

Priority and effort levels

Reschedule unfinished tasks

Local-only storage

Defer helpers, reflections, advanced reminders and optional customization until the core experience has been validated.

## 12. A few decisions before implementation

I'd like to settle three things because they affect our architecture and branding.

App name

Daywell Daywell

Morrow

Solday

Daylight

Launch platform

iOS first

iOS and Android (Expo) iOS and Android

Privacy architecture

Basic local SQLite

Encrypted local database, no cloud backups Encrypted local database, no cloud backups

 Finalize engineering decisions

My vote: Daywell, Expo for iOS and Android, and encrypted local storage with no cloud backups.

One last branding thought: I would keep the visual identity away from traditional hospital blues and medical crosses. Think warm cream backgrounds, muted sage green, soft sunlight, generous spacing, and typography that feels welcoming rather than clinical.

Daywell should feel like a little bit of breathing room in someone's day.
