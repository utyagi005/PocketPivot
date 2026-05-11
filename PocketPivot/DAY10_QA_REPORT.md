# Pocket Pivot QA Report

Latest update: `2026-04-19`

## Current Verification

- `xcodebuild test` passes on simulator for the current project state.
- The app builds, installs, and launches successfully in the iOS Simulator.
- A fresh visual playtest pass was done on the live app on `2026-04-19`.

## What Passed

- Unit test suite passes on `iPhone 17 Pro Max` simulator.
- App builds and launches successfully in simulator.
- First-run onboarding now keeps the queue visible above the fold.
- Tutorial advances after arming and placing a piece.
- Score and status text update correctly after a successful placement.
- Arcade mode, daily restore, rewarded reroll surface, hall-of-fame surface, and screenshot presets still render after the latest branding pass.

## Current Feel

- The game now feels polished enough to show people without apologizing for it.
- The visual identity is strong: bright, playful, and much more market-aware than the earlier builds.
- The first action is clearer than before, but the opening screen still carries a lot of information at once.
- The app feels strongest when the player is looking at the board, queue states, and score movement.
- The app feels weakest when multiple coaching surfaces and monetization surfaces compete for attention too early.

## Issues Fixed Today

1. Stale tests were still targeting an older prototype engine API.
   Result: replaced them with regression tests for the current shipping board, queue rotation, move detection, and deterministic generator behavior.

2. First-launch onboarding pushed the playable queue below the fold on the Pro Max simulator.
   Result: compacted the tutorial card and reordered the first-step layout so the queue appears before the hint card.

## Remaining Risks To Watch In Friend Playtests

- Whether players understand that green queue cards are immediately playable without being told.
- Whether the rotate buttons feel necessary or still slightly hidden after the first successful drop.
- Whether rewarded reroll feels helpful enough to justify tapping it.
- Whether the score chase and local hall-of-fame create real replay energy after 2 to 3 runs.

## Recommendation

Do not pay for App Store distribution yet.

The better next milestone is:

1. Run 5 to 10 live playtests with friends.
2. Record where people hesitate in the first 30 to 60 seconds.
3. Simplify the first-run UI stack and reduce early cognitive load.
4. Consider gating reroll/revive presentation until after the player understands the base loop.
5. Test on your own phone and check how the feel translates to a real handheld device.
6. Only then decide whether the game is strong enough for TestFlight and App Store spend.
