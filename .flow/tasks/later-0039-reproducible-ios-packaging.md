---
id: "later-0039"
title: "Make the internal iPhone archive reproducible from source"
status: "in_progress"
priority: 2
project: "later"
owner: "goose-later-packaging"
created: "2026-12-15"
started: "2026-12-15T22:42:06Z"
branch: "flow/later-0039-reproducible-ios-packaging"
pr: "https://github.com/CandidDan/later/pull/73"
issue: ""
blocked_reason: ""
blocked_by: []
serves: ["G4"]
touches: ["ios/project.yml", "ios/LaterApp/Assets.xcassets/Contents.json", "ios/LaterApp/Assets.xcassets/AppIcon.appiconset/**", "ios/LaterApp/Services/Siri/PlayLaterIntent.swift", "ios/scripts/release-packaging.test.mjs", "ios/scripts/verify-release-packaging.sh", "ios/scripts/macos-ci.sh", "ios/scripts/macos-ci.test.mjs"]
labels: ["ios"]
notes:
  - "Dan approved restoring the previously processed temporary icon and Siri description and verifying an unsigned archive. This is not approval to upload to TestFlight."
  - "2026-12-15: Draft PR #73 head 97e1569. Exact clean Xcode 27.0 unsigned Release archive verified compiled AppIcon, 120px phone image and processed Play Later metadata. Local build, lint, browser, iOS script and LaterKit gates passed; local Docker unavailable for three JS suites. Next confirm hosted Flow 49666394293 and iOS 49666435203, then mark ready to trigger independent review. Do not sign, upload, merge around review or change #71."
---
## Context
Apple processed internal 0.1.0 (2) with a temporary icon and a different Play Later description, but those fixes were only in the generated release tree. A clean source archive must carry both. The approved historical icon is 1024 by 1024; SHA-256 2f2c956bec2753b3878a2f95522b532a199f292dbae35eda3a6647fc6fb2e68c. The processed description is “Play audio from your saved articles.”

## Acceptance criteria
- [ ] XcodeGen selects the checked-in AppIcon for the Later target; its referenced, opaque 1024-pixel PNG matches the approved checksum. A source test rejects a missing icon, a different asset and an unset target.
- [ ] The Play Later source and a freshly built unsigned generic iPhone Release archive contain the processed description, not the rejected one. The archive check requires AppIcon in the compiled app plist, the phone icon, and the compiled App Intents description. Keep the existing simulator test and coverage gates.
- [ ] The Release archive check never signs, exports for distribution, uploads, or uses real credentials. Leave signing, delivery and the separate #71 QA gate untouched.

## Scope
Only the target icon setting and asset catalog, Play Later descriptive metadata, and verification. No Siri behavior, branding decision, version, bundle identity, CI trust, or deployment changes.
