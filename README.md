# Daywell

**Make today a little easier.**
A gentle daily companion for life's harder seasons.

Daywell is a privacy-first daily planner for iPhone. It helps people going through cancer treatment and recovery plan their day around their own energy and priorities. It is calm, kind, and not a medical app.

- 🌤️ **Today:** a gentle dashboard with your energy, priorities, and Gentle Day mode
- ☀️ **My Energy:** a five-level personal check-in, never interpreted
- ✅ **My Tasks:** priority, effort, and no-guilt rescheduling
- 🎒 **Prepare:** reusable checklists for treatment days, appointments, and more
- 📖 **Reflect:** optional daily reflection
- 🤝 **My Helpers:** turn practical needs into a message for friends and family
- 🔒 **Private by design:** everything stays on your iPhone. No account, no cloud, no backups, no analytics.

> Daywell is not a medical device and does not provide medical advice.

## Status

Planning complete; **Phase 1 (Foundation)** is next. See [docs/ROADMAP.md](docs/ROADMAP.md).

## Tech

Native **SwiftUI + SwiftData**, iPhone only, **iOS 18+**, no third-party dependencies. See [docs/TDD.md](docs/TDD.md).

## Building locally

Requirements: macOS with **Xcode 27** (iOS 27 SDK), [Homebrew](https://brew.sh).

```bash
brew install xcodegen
git clone git@github.com:ryanarj/dayWell.git && cd dayWell
xcodegen generate            # creates Daywell.xcodeproj
open Daywell.xcodeproj       # run the "Daywell" scheme on an iPhone simulator
./scripts/test.sh            # full test suite
```

> The Xcode project and `scripts/test.sh` arrive in Phase 1.

**On your own iPhone (free Apple ID):** in Xcode, choose your personal team under *Signing & Capabilities*, then run on the device. Free-account installs expire after 7 days; widgets may need a paid account to share data with the app. See [docs/PRIVACY.md](docs/PRIVACY.md) and [docs/TDD.md](docs/TDD.md#10-build-and-signing).

## Documentation

| Doc | What's inside |
| --- | --- |
| [PRD](docs/PRD.md) | Vision, audience, modules, release criteria |
| [TDD](docs/TDD.md) | Architecture, data model, testing strategy |
| [Privacy](docs/PRIVACY.md) | What "stays on your iPhone" means, technically |
| [Acceptance](docs/ACCEPTANCE.md) | Given/When/Then criteria for every feature |
| [Design](docs/DESIGN.md) | Colors, typography, glass, tone of voice |
| [Roadmap](docs/ROADMAP.md) | Phases and feature IDs |
| [AGENTS.md](AGENTS.md) | Rules for AI coding agents (TDD, privacy, architecture) |
| [Original spec](docs/archive/DAYWELL_SPEC_ORIGINAL.md) | The founding product proposal |
