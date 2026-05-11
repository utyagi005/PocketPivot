## Day 7.5 Setup

The app is now prepared for real Google Mobile Ads and Firebase Analytics without changing the game loop.

### What I still need from you

1. Your `GoogleService-Info.plist`
   Download it from Firebase for the iOS bundle you want to ship.

2. Your real AdMob identifiers
   I need:
   - `GADApplicationIdentifier`
   - rewarded reroll ad unit ID
   - rewarded revive ad unit ID

### What is already done

- The generated Xcode project now includes Swift package references for:
  - `firebase-ios-sdk`
  - `swift-package-manager-google-mobile-ads`
- The app bootstraps Firebase and AdMob automatically when those SDKs and credentials are present.
- If they are not present, the app falls back safely:
  - analytics stays local and console-backed
  - rewarded ads keep using the simulator mock

### Next handoff

Once you give me the plist and IDs, I can:

1. Place the Firebase plist into the app target.
2. Replace the sample AdMob IDs with your real ones.
3. Rebuild and verify:
   - Firebase initialization
   - Analytics event forwarding
   - real rewarded-ad loading and presentation
