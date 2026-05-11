# Pocket Pivot App Store Draft

## Core Listing

- App Name: `Pocket Pivot`
- Subtitle: `Bright puzzle runs with daily challenge`
- Promotional Text: `Rotate, rescue, clear, and chase one more run. Pocket Pivot turns tiny puzzle decisions into juicy combo moments and shareable score battles.`
- Category: `Games / Puzzle`

## Keywords

`puzzle,daily,combo,rotate,brain,candy,score,arcade,challenge,viral`

## Short Description

Pocket Pivot is a bright mobile puzzle game built around fast runs, clever rotations, and satisfying board rescues.

## Full Description

Pocket Pivot is a quick-hit puzzle game with real one-more-run energy.

Pick from a candy-bright queue, rotate pieces to rescue tight spaces, and clear full rows or columns before the board locks. Every run stays easy to read, but the pressure climbs fast enough to keep the score chase exciting.

Why players stick with it:

- Fast rounds that feel great on mobile
- Rotation-based saves that turn bad boards into clutch recoveries
- Daily challenge mode with the same seed for everyone
- Local score chasing and share-ready result cards
- Rewarded rerolls and revives that help extend the best runs

Pocket Pivot is designed for players who want a puzzle game that feels colorful, legible, and rewarding from the very first tap.

## Screenshot Lineup

1. Arcade Hero
   Caption: `Spin up sweet combo rescues`
   Preset: `POCKETPIVOT_SCREENSHOT_PRESET=arcade_showcase`

2. Daily Challenge
   Caption: `Same seed. Fresh bragging rights.`
   Preset: `POCKETPIVOT_SCREENSHOT_PRESET=daily_showcase`

3. Game Over / Revive
   Caption: `Board locked? Bounce right back.`
   Preset: `POCKETPIVOT_SCREENSHOT_PRESET=gameover_showcase`

4. Leaderboard / Share
   Caption: `Share scores. Chase the crown.`
   Preset: `POCKETPIVOT_SCREENSHOT_PRESET=leaderboard_showcase`

5. Core Interaction
   Caption: `Tap, pivot, clear.`
   Preset: `POCKETPIVOT_SCREENSHOT_PRESET=interaction_showcase`

## Screenshot Production Notes

- Final App Store screenshots are captured on `iPhone 17 Pro Max` at `1320 x 2868`.
- Use `scripts/capture_store_screenshots.sh` to rebuild, reinstall, and recapture the full 5-image set.
- The screenshot flow relies on the in-app preset switch via `POCKETPIVOT_SCREENSHOT_PRESET`.
- Final exports live in `AppStoreAssets/StoreScreenshots`.

## Review Notes

- Rewarded ads currently power queue reroll and board revive.
- Firebase Analytics is intentionally disabled right now per product choice.
- Daily challenge persistence and local run history are enabled.
- Review submission draft lives in `APP_STORE_REVIEW_NOTES.md`.

## URL Placeholders To Publish Before Submission

- Privacy Policy URL: publish from `PRIVACY_POLICY.md`
- Support URL: publish from `SUPPORT.md`

## Next Marketing Tasks

- Write privacy policy and support URL copy.
- Finalize the 6.9-inch screenshot ordering and any last copy tweaks inside App Store Connect.
- Record a 15 to 30 second gameplay promo clip for social posting and App Store previews.
