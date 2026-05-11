# Pocket Pivot Review Notes

## Reviewer Summary

Pocket Pivot is a native SwiftUI puzzle game with two modes:

- `Arcade`: endless score chase
- `Daily`: same seeded challenge for every player each day

The core loop is fully playable offline after install. Daily progress, local best scores, and local run history are stored on-device.

## Monetization

- Rewarded ads are optional.
- Rewarded `Reroll` refreshes the active queue during a live run.
- Rewarded `Revive` clears a portion of the locked board and redeals the queue.
- Rewards are only granted after the rewarded ad fully closes.
- No external payments are used for digital goods.
- No StoreKit IAP is currently present in this version.

## Privacy / Data

- Firebase analytics is intentionally disabled in this build.
- The app stores gameplay state locally using `UserDefaults`.
- No user account, login, or user-generated content is required.

## Features That May Help Review

- The `Legal & Support` sheet is accessible from the bottom informational card on the main game screen.
- The app launches directly into gameplay and does not require a backend to function.
- Daily mode restores the current day's run if one exists locally.

## Testing Notes

- Test on `Arcade` and `Daily` tabs.
- Game over is reached when no queue piece can fit, even with rotation.
- Rewarded revive appears only after the board locks.
- Rewarded reroll appears during active runs.

## Submission Follow-Up Before Final App Store Upload

- Replace placeholder support and privacy page references in App Store Connect with your hosted URLs.
- Finalize App Store screenshots and icon art.
