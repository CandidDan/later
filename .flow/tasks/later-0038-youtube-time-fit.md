---
id: "later-0038"
title: "Open a saved YouTube video or chapter that fits the selected time"
status: "in_review"
priority: 1
project: "later"
owner: "goose-later-v1"
created: "2026-12-01"
started: "2026-12-08T01:47:23Z"
branch: "flow/later-0038-youtube-time-fit"
pr: "https://github.com/CandidDan/later/pull/71"
issue: ""
blocked_reason: ""
blocked_by: []
serves: ["G4"]
touches: ["ios/LaterApp/Features/Saved/SavedServiceFactory.swift","ios/LaterApp/Features/Saved/SavedView.swift","ios/LaterAppUITests/SavedUITests.swift","ios/LaterKit/Sources/LaterKit/Library/Library.swift","ios/LaterKit/Sources/LaterKit/Library/SavedYouTube.swift","ios/LaterKit/Tests/LaterKitTests/Library/SavedYouTubeTests.swift","src/lib/app/**","src/lib/revisit/**","src/lib/resolution/**","src/app/api/app/**",".env.example","src/lib/operations/launch-readiness.mjs","README.md"]
labels: ["ios", "youtube"]
notes:
  - "2026-12-08: Draft PR #71, head c8095ec, implements optional server-only YouTube time metadata plus the Saved time picker and source-backed chapter links. Next build, TypeScript, lint and locally runnable 804 tests passed; browser download, Docker tests and Swift unavailable locally. Draft hosted iOS run 47966741548 is running; Flow gates and reviews skipped while draft. Review simulator/test artifacts and fix failures, then run normal readiness gates. Production has no verified YouTube Data API key, so do not claim live duration or TestFlight; validate real 14:28 video and separate timestamp fixture on named device build after approved setup."
  - "2026-12-08: Hosted iOS 47966741548 at c8095ec built and passed unit/share suites but failed the new Saved UI test. The failure hierarchy shows 15m selected and the original row in the timed result slot: both lazy-stack lists reused the capture identity. Fix ddbc9d8 gives timed suggestions distinct identities and tests that the timed button and original coexist. Local focused library and time tests: 30 passed. Next verify the new exact-head iOS run and its named 15m simulator capture before normal review handoff; draft remains open, no deployment or TestFlight."
  - "2026-12-08: ddbc9d8 iOS build/unit/share/all 15 UI tests passed, and inspected 15m capture shows the timed result plus original. Marked #71 ready, then Flow security/code review and parent gate passed; Linux iOS format and QA failed. Pushed 84a3639 to fix formatting, distinguish unknown timing from no fit, and prove chapter display, older cached response and duplicate-free reopening. Recheck exact-head hosted iOS, Linux and Flow verdicts. QA also requires release-candidate exercise of real qEA2QjU7l2k; fixture evidence does not meet it. No production YouTube key, named signed build or real-device result yet; investigate approved metadata access, release path, and slow-metadata load before claiming usable. Do not merge around required human review."
  - "2026-12-08: f8121b6 exact-head hosted iOS 47990720513 and Flow gates 47990720865 passed, including the Linux formatting, LaterKit test and coverage gate. QA job 147222117239 accepts the cache, duplicate-free revisit, chapter presentation and fallback fixtures; its sole open criterion is exercising real qEA2QjU7l2k in a release candidate and recording what opens. Exact Vercel preview is READY, not serving production or established as an approved authenticated test backend, and neither its branch nor the project environment lists YOUTUBE_DATA_API_KEY. Next: check for an already signed internal build and approved test backend; if available, arrange a YouTube Data API-only key server-side without printing it and capture exact SHA, named build, device, 15m whole playback, nonzero source chapter and unavailable-metadata fallback separately. Last confirmed internal build is older; do not count a simulator archive or rerun QA as release proof. No merge around QA or human approval."
  - "2026-12-09: Orchestrator replaced the broad iOS reservation with all six exact iOS files in open PR #71 head f8121b6. The server reservation and all acceptance, ownership and review state are unchanged. This leaves the AppIcon, XcodeGen and Siri release metadata paths free for a separate packaging task. Any new path needs normal scope review before edits."
asks: []
---

## Outcome

A person returning with fifteen minutes can recognise a saved YouTube video and start a fitting whole video or a meaningful chapter in one tap. Use the second design round as the visual baseline and keep the time picker within thumb reach. The release test uses the existing save qEA2QjU7l2k.

## Acceptance criteria

- Existing and newly shared YouTube links open their original video even when enrichment fails. Show available title, creator and thumbnail, with a useful fallback. Reopening Saved must not duplicate captures.
- Switching time budgets updates results immediately. Only verified whole-video or chapter durations that fit qualify. Unknown durations remain accessible in Saved.
- For a chapter, show its topic, duration and reason for selection grounded in source timestamps. Opening it starts the original at its verified timestamp. Without reliable chapter data, offer the original.
- Cover older cached responses, unavailable metadata, and both whole-video and chapter selection with tests. Exercise the chosen real video in the release candidate and record what opens.

## Scope

Keep existing article playback, account scoping and exposure rules. The task adds no subscriptions, generated transcripts or downloaded YouTube audio.
