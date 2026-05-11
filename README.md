# Pocket Pivot

Pocket Pivot is a native iOS puzzle game about turning bad boards into satisfying saves. It blends the approachable, one-handed feel of modern block puzzle games with a twist mechanic: players can rotate a 2x2 pocket of the board, rescue awkward placements, and chain together dramatic clears.

This project started as a fast product sprint: could a solo developer take a simple puzzle-game bet, shape it into a real mobile experience, and get it close enough for playtesting, monetization hooks, App Store assets, and recruiter-friendly code review? Designing it was genuinely exciting because the best parts emerged through iteration: the pivot move made the board feel alive, the daily seed gave the game a reason to come back tomorrow, and the UI slowly shifted from prototype to candy-bright mobile product.

<p align="center">
  <img src="PocketPivot/AppStoreAssets/arcade-showcase.jpg" alt="Pocket Pivot arcade gameplay" width="30%">
  <img src="PocketPivot/AppStoreAssets/daily-showcase.jpg" alt="Pocket Pivot daily challenge" width="30%">
  <img src="PocketPivot/AppStoreAssets/gameover-showcase.jpg" alt="Pocket Pivot game over and run summary" width="30%">
</p>

## What The Game Does

Players place colorful puzzle pieces onto a compact grid, chase score streaks, and clear lines before the board gets too crowded. The signature move is the pivot: a player can rotate a 2x2 section to recover from tight spots, set up combos, or turn a nearly-lost run into a highlight moment.

The game includes:

- Endless arcade mode with score, combo, clutch, and perfect-clear bonuses
- Daily challenge mode powered by deterministic seeded generation
- Local best scores, recent runs, daily bests, and streak tracking
- Smart move hints and onboarding nudges for first-time players
- Haptics, sound cues, animated board feedback, and celebratory move toasts
- Shareable result cards for post-run bragging rights
- Rewarded reroll and revive hooks with mock behavior for development
- Firebase Analytics and Google Mobile Ads integration points, kept optional for local builds

## Why It Is Interesting

Pocket Pivot was designed around one product question: how do you make a small puzzle game feel replayable without adding heavy content production? The answer became a mix of systems design and product design.

The game loop is intentionally compact. A player can understand the board in seconds, but the pivot mechanic adds just enough tactical depth to create "wait, I can save this" moments. Daily seeded runs make scores comparable between players, and the local leaderboard gives every session a little story: best run, recent run, clutch save, streak preserved.

The most fun design challenge was balancing clarity and excitement. Puzzle games need instant readability, but mobile games also need juice. Pocket Pivot pushes both: readable tile colors, simple controls, and compact scoring panels, paired with animated clears, haptic feedback, combo language, and a visual style that feels playful without getting in the way of the board.

## Technical Highlights

- `SwiftUI` app architecture with a native iOS gameplay surface
- `Observation`-driven feature state for responsive UI updates
- Deterministic game engine for reproducible daily challenges and unit testing
- Seeded random generation with queue scoring to keep runs fair but tense
- Persistence through `UserDefaults` stores for streaks, daily snapshots, run history, and analytics summaries
- Optional platform service layer for Firebase Analytics and Google Mobile Ads
- App Store preparation artifacts: privacy manifest, metadata, review notes, QA notes, support copy, and screenshot assets

## Project Structure

```text
PocketPivot/
  App/                 App shell and theme
  Features/Game/       SwiftUI gameplay, board, controls, daily, sharing, and result UI
  Models/              Game engine, session state, seeded generation, scoring models
  Support/             Analytics, ads, haptics, sound, persistence, sharing, platform services
  PocketPivotTests/    Unit tests for core game behavior
  AppStoreAssets/      Recruiter/App Store showcase images
```

## Run Locally

Requirements:

- macOS with Xcode
- iOS 17+ simulator or device

Open the canonical Xcode project:

```bash
open PocketPivot/PocketPivot.xcodeproj
```

Build from the command line:

```bash
xcodebuild \
  -project PocketPivot/PocketPivot.xcodeproj \
  -scheme PocketPivot \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build
```

Run the unit tests:

```bash
xcodebuild \
  -project PocketPivot/PocketPivot.xcodeproj \
  -scheme PocketPivot \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  test
```

## Services

The public repo intentionally does not include a real `GoogleService-Info.plist`. The app can build and run without it; Firebase and AdMob are enabled only when local credentials are present. See `PocketPivot/REAL_SERVICES_SETUP.md` for the handoff notes.

## Current Status

Pocket Pivot is in a playtest-ready prototype phase. The core loop is playable, the daily challenge and persistence systems are in place, and the project includes enough product polish to discuss design decisions, engineering tradeoffs, and launch-readiness work with a recruiter or hiring team.

## Why I Built It

I wanted a project that showed more than a single screen or a toy algorithm. Pocket Pivot demonstrates end-to-end product thinking: gameplay mechanics, retention loops, UI polish, deterministic systems, testing, privacy/support documentation, and a practical path to installing on a real iPhone. It was especially rewarding to design because each improvement immediately changed how the game felt in hand, and that feedback loop is exactly what makes game development so addictive.
