---
id: "later-0038"
title: "Open a saved YouTube video or chapter that fits the selected time"
status: "in_progress"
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
touches: ["ios/**", "src/lib/app/**", "src/lib/revisit/**", "src/lib/resolution/**", "src/app/api/app/**", ".env.example", "src/lib/operations/launch-readiness.mjs", "README.md"]
labels: ["ios", "youtube"]
notes:
  - "2026-12-08: Draft PR #71, head c8095ec, implements optional server-only YouTube time metadata plus the Saved time picker and source-backed chapter links. Next build, TypeScript, lint and locally runnable 804 tests passed; browser download, Docker tests and Swift unavailable locally. Draft hosted iOS run 47966741548 is running; Flow gates and reviews skipped while draft. Review simulator/test artifacts and fix failures, then run normal readiness gates. Production has no verified YouTube Data API key, so do not claim live duration or TestFlight; validate real 14:28 video and separate timestamp fixture on named device build after approved setup."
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
