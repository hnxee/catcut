# SDD ledger — plan: docs/superpowers/plans/2026-12-12-catcut-plan-1-fundacion.md
Spec: docs/superpowers/specs/2026-12-12-catcut-design.md
Scope of this run: Tasks 1–7 (user asked for 1–7 only; 8–15 need the Mac).
Pre-flight:
- T2 consumes T1 MediaTime/TimeRange (incl. `/ Double`) — consistent.
- T3 consumes T2 Clip/Project/MediaAsset; makeClip for image needs Clip.defaultImageDuration (T2) — consistent.
- T4 consumes T3 normalizeMainTrack/touch, Canvas.fps — consistent.
- T5 consumes Project (Hashable) — consistent.
- T6 consumes Project.jsonEncoder()/jsonDecoder() (T2) — consistent. ProjectSummary.duration uses Project.duration (T2).
- T7 snapTargets consumes Project.mainTrack timelineRange (T2) — consistent.
Ruling: tests run on Linux via Docker image swift:6.2-noble (not on macOS) — only Foundation is used in Core — cost if wrong: Darwin-only Foundation differences surface at Task 8 step 2, which re-runs the suite on the Mac.
Task 1: complete (commits fa8f87e..097a11c, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 6 tests in 0 suites passed after 0.001 seconds. (log: task-1-tests.log))
Task 2: Ruling: plan said dateEncodingStrategy .iso8601 — used .deferredToDate (exact Double) because ISO 8601 drops sub-second precision and saved projects would not equal loaded ones (test roundTripKeepsSubsecondDates RED→GREEN) — cost if wrong: project.json dates are less human-readable.
Task 2: complete (commits 097a11c..e13d175, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 12 tests in 0 suites passed after 0.003 seconds. (log: task-2-tests.log))
Task 3: Ruling: plan left magnet-off move/insert placement open — with magnet off, a moved/inserted clip takes the start time of the clip at the target index (or the track end), and later clips are pushed right to remove overlaps — cost if wrong: drag behaviour without magnet differs from CapCut; revisit when docs/capcut-behavior.md is verified (Task 8).
Task 3: complete (commits e13d175..450cc36, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 22 tests in 0 suites passed after 0.004 seconds. (log: task-3-tests.log))
Task 4: Ruling: trimming the leading edge of a still image changes only its length (source start stays 0) — stills have no source position — cost if wrong: none expected.
Task 4: complete (commits 450cc36..3dddee4, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 41 tests in 0 suites passed after 0.005 seconds. (log: task-4-tests.log))
Task 5: complete (commits 3dddee4..e98a0d7, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 47 tests in 0 suites passed after 0.005 seconds. (log: task-5-tests.log))
Task 6: Ruling: save() only copies project.json to .bak when the current file is readable — otherwise a corrupt file would overwrite a good backup — cost if wrong: none expected.
Task 6: Ruling: a failed autosave keeps the unsaved state for the next attempt (added test failedSaveIsRetriedOnNextFlush RED→GREEN) — spec anti-goal "never lose work" — cost if wrong: none expected.
Task 6: Ruling: list() hides projects with a newer schema (load throws) — cost if wrong: a project made by a newer CatCut is invisible on an older build instead of shown as "needs update"; revisit in Task 9.
Task 6: complete (commits e98a0d7..e477464, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 64 tests in 0 suites passed after 0.312 seconds. (log: task-6-tests.log))
Task 7: Ruling: added TimelineGeometry.scrollOffset (not in the plan's interface) — zoom(by:anchoredAt:) cannot keep the anchor fixed without a scroll position — cost if wrong: none; Task 13 uses it for horizontal scrolling.
Task 7: complete (commits e477464..0f64695, tests: .superpowers/sdd/2026-12-12-catcut-plan-1-fundacion/swift-test.sh → exit 0 — ✔ Test run with 72 tests in 0 suites passed after 0.311 seconds. (log: task-7-tests.log))
Paused after Task 7 (scope of this run). Final whole-branch review deferred to the end of Task 15 so it covers the full plan.
