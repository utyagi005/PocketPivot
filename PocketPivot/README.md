# Pocket Pivot

`Pocket Pivot` is an iOS-first hybrid-casual puzzle prototype scoped to be robust enough for a 10-day sprint.

The product bet is simple:

- Puzzle games are still the most realistic solo-dev path to store visibility and monetization.
- A tight one-handed loop plus a daily challenge is far more feasible than shipping a content-heavy midcore game in 10 days.
- The differentiator is the `pivot` move: players can rotate a 2x2 square to rescue bad boards and trigger satisfying chain reactions.

## Current scope

- Native SwiftUI app shell
- Playable endless mode
- Daily seeded run
- Deterministic game engine with unit tests
- A roadmap tab so the product strategy stays visible while we build

## 10-day target

1. Day 1-2: stabilize the game loop, scoring, restart flow, and board feel
2. Day 3-4: tune difficulty, add haptics, polish animations, improve feedback
3. Day 5-6: persist daily streaks, add leaderboards, add shareable result cards
4. Day 7-8: add rewarded reroll/revive hooks and analytics events
5. Day 9: App Store assets, onboarding, balancing pass
6. Day 10: final QA, playtest packaging, and feedback checkpoint

## Current release posture

Pocket Pivot is now in a `refine before paying to publish` phase.

- The build is stable enough for friend playtests and structured QA.
- The next high-value milestone is external feedback, then one more polish pass on onboarding, balance, and replay pull.

## Current feel

As of `2026-04-19`, the game feels much closer to a real mobile product than an early prototype.

- The candy-bright look is attractive immediately and the board is readable at a glance.
- The opening screen does a better job of pulling attention toward the board and first action.
- The queue states, combo feedback, and score chase all feel clearer than they did a week ago.
- The biggest remaining product issue is not stability, it is `clarity under excitement`: the screen can still feel slightly overloaded for a first-time player.

## Next big steps

1. Run 5 to 10 live friend playtests and record where people hesitate in the first minute.
2. Simplify the first-run information stack so the player sees one obvious action, one obvious reward, and less copy at once.
3. Delay or soften rewarded monetization surfaces until the player has finished at least one run.
4. Tighten the replay pull by sharpening daily motivation, local rank payoff, and share-worthy post-run celebration.
5. Install the game on your own phone and test real-device feel before deciding on any paid distribution path.

## Build

After opening the project in Xcode, build the `PocketPivot` scheme for an iPhone simulator.
