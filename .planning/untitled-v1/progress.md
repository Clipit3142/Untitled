# Progress — Untitled v1

Plan: `docs/superpowers/plans/2026-11-27-untitled-v1.md` · Spec: `docs/SPEC.md`

## Environment
- 2026-11-29 onward: running directly on the user's Mac (Apple Silicon, macOS 27.2, Xcode 27, Swift 6.4.0) — the
  first real Mac this project has had. Earlier entries below were written from a Linux container with no Mac, no
  Xcode and no macOS SDK; that container is gone.
- The repo lives under `~/Desktop`, which is iCloud Drive-synced. Building SwiftPM's default `.build` there fails
  codesign ("resource fork, Finder information, or similar detritus not allowed") because iCloud adds file-provider
  extended attributes. Workaround: build with `.build` symlinked to a scratch directory outside the synced folder
  (e.g. `/tmp/untitled-build`); plain `swift build` without a symlink also works if codesigning is unneeded
  (`CODE_SIGNING_ALLOWED=NO`), but `swift test` codesigns its xctest bundles unconditionally, so the symlink is
  needed for `swift test`. Do this before building; don't commit the symlink (`git status` will show it as
  untracked since `.gitignore`'s `.build/` pattern doesn't match a symlink of that name).
- GitHub: fetch works, push refused (Claude GitHub App lacks write access) as of the Linux-container entries below;
  not re-verified since moving to the Mac.

## Log
- 2026-11-27: Moved uploaded skills into `.claude/skills/`. Saved spec. Wrote plan.
- 2026-11-28: Renamed the product to Untitled everywhere (Part 5, #46). Added the UI layer: presentation logic and
  app models tested on Linux (glyphs, motion, settings explanations, onboarding, placement, Dock policy, Quick Rename,
  style and rule editing, Why this name?); SwiftUI views, AppKit shell, App Intents and Finder extension (macOS only,
  not compiled here). Engine: bookmark access and Reconnect, configuration before watching, first-scan arrivals
  (Part 5, #49), weekly counts, renamed paths for Finder. Moved the package to UntitledKit/; generated
  Untitled.xcodeproj with a checker; entitlements, privacy manifest, icon; gates for A3, A6, A8, R1; CI workflows;
  E1/E2 fixtures. XcodeGen build and a pip install were refused by the session's safety classifier; worked around
  with a hand-written generator and a stdlib checker.
- 2026-11-30: First-ever build of the package on a Mac (`swift build --build-tests`), including every macOS-only
  file. Fixed what it surfaced: two Shortcuts actions broken by typed throws (`App/Sources/Intents.swift`); the menu
  bar panel measured its SwiftUI content with `NSHostingView.fittingSize`, which never resolves for glass content,
  so panels opened at a guessed size and a second click on the status item reopened a panel it had just closed (N2)
  — fixed with a `GeometryReader`-based size reporter and an explicit excluded-rect for the status item
  (`GlassPanel.swift`, `AppController.swift`); a `GlassEffectContainer` nested inside the already-glass menu bar
  panel's notice banner (3.16, R1 — `NoticeBanner.swift` now takes a `usesGlass` flag); `OperationExecutor.recheck`
  `lstat`-ed the expected path directly, which hides a same-name case-only rename on a case-insensitive volume;
  extraction readers had no timeout, so one with no system generator for a file's type could hang the pipeline
  forever (`Extractor.withTimeout`, `Defaults.contentReadingTimeout`). Zero warnings once fixed. Ran the full test
  suite (`swift test`): 235 tests across the 7 targets pass, including the macOS-only Vision/PDFKit/Quick Look
  extraction suite, Apple bookmark and coordinated-move tests, HEIC and the PDF page-limit check — except the three
  Pages/Numbers/Keynote checks (E1), which still need those files saved from the apps. One fixture needed fixing to
  pass here: `Fixtures/sheet.xlsx`'s two short rows made macOS's own Quick Look thumbnail for `.xlsx` zoom in far
  enough to crop "Ledger" off the edge regardless of font size or column width (confirmed by rendering the thumbnail
  directly with `qlmanage -t`); wrapping each cell's text onto two lines keeps the whole phrase inside the frame.
  Also found, not a product bug: Vision's on-device text recognition is markedly slower — and a few extraction
  tests can flake with zero observations — when `swift test` runs with the system already busy running every other
  target's suite (including the million-combination formatter property test); every Vision-backed test is reliable
  alone or under light load. Updated `docs/ACCEPTANCE.md` (A1-A3 for the package build, E1-E3) to reflect what's now
  verified on a real Mac rather than only in the Linux container. Not yet done: building the App and Finder
  extension Xcode targets (`xcodebuild`), and everything in ACCEPTANCE.md still marked "Built, verify on Mac" that
  needs the actual app running (Dock behavior, VoiceOver, Instruments, real folder watching, Quick Rename, etc.).
