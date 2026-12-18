# Keynote Deployer

> Every line here must be true at HEAD and change what the next agent does. Dated lessons go to the vault: `Claude Memory/apps/keynote-deployer.md` and `Claude Memory/apps/keynote-deployer-claude-md-archive-2026-12-15.md` (this file before the trim).

## Quick Context
- **What:** Mac app that takes a Keynote export and deploys it to Vercel. Two paths: an HTML export (7 HiDPI fixes) and a video export (single-`<video>` slide viewer with a timeline editor).
- **Stack:** Swift 6.2 + SwiftUI + SwiftData, macOS 15+, XcodeGen, Sparkle. Swift-only: the Electron app was removed 2026-06-20 and the GIF path is retired (never merge `feat/gif-deploy-swift`).
- **Backlog:** vault `Backlogs/Keynote Deployer.md`. Portal wiring: vault `Backlogs/Keynote Portal Wiring.md`.

## Commands
```bash
cd swift-app && xcodegen generate
xcodebuild build -scheme KeynoteDeployer -destination "platform=macOS" -quiet
xcodebuild test  -scheme KeynoteDeployer -destination "platform=macOS"
```
Release with `/notarize`.

## Architecture (`swift-app/Sources/`)
- `actor` for stateful services (`KeynoteProcessor`), `enum` with static methods for stateless ones.
- **HTML path:** `KeynoteProcessor` applies 7 idempotent regex fixes to the exported `main.js`, `IndexHtmlGenerator` writes the wrapper, `VercelDeployer`/`VercelAPI` deploy, `DeploymentVerifier` checks the live files. Keynote exports images as 266x150 thumbnails, so the fixes help text and vectors only. Image-heavy decks use the video path.
- **Video path:** `VideoDeployer` orchestrates probe, derive, encode, generate, deploy. `StillsMatch` aligns exported stills to frames, `HoldDetector` finds Go points, `MarkStore` saves marks by deck fingerprint (a re-export gets new marks).
- **Encoder:** ffmpeg when installed (CRF 16, `-bf 0`, `-g 60`), AVFoundation otherwise. ffmpeg is not bundled. One authoritative fps runs end to end.
- `Resources/video-viewer-template.html` is BUNDLED. A viewer fix reaches decks only after the app is rebuilt and the deck redeployed.
- Settings: `~/Library/Application Support/keynote-deployer/settings.json`. History: SwiftData. The Vercel token is auto-detected from the CLI's `auth.json`. Team `team_E1wAzl9zyAPrlGzyjmcXNuxd`. The projects list is filtered by local deploy history.

## Video viewer rules
- Play from a fully downloaded blob. "First visit bad, retry good" means buffering, not the encoder. A/B tests are invalid when one side is browser-cached.
- On iOS inside a cross-origin iframe `currentTime` reads 0 during playback, and `timeupdate` and `requestVideoFrameCallback` are unreliable. Stop on the `setInterval` wall clock.
- iOS does not paint a seeked frame on a paused video and never fires `seeked` there. `paintFrame()` does a micro play and pause, and a poster covers the first load.
- Test viewer changes on a real iPhone, inside a cross-origin iframe. Desktop and a top-level link reproduce none of this.
- **Marks:** Rest is the matched anchor frame verbatim. Never expand it backward. Motion detection is blind to fades on dark backgrounds, so test on a real deck.

## App rules
- Use an AppKit `AVPlayerView`. SwiftUI `VideoPlayer` aborts on macOS 26.
- Keep tall editors in a ScrollView with a pinned footer, or the window grows past the screen.
- Launch a dev build by path (`open -n <path>`). Activating by name opens the installed copy.
- Hosted unit tests do not inherit shell env. Inject paths through the `.xctestrun`.
- Iterate UX in an HTML mockup with Edward before writing Swift.
- Build output stays outside iCloud Drive.

## Signing
- Release: manual, `Developer ID Application: Imaginelab Studios (8RHA62T6FQ)`, hardened runtime, entitlement `network.client`.
- Re-sign Sparkle's nested binaries explicitly, inside out, with `--options runtime --timestamp`: XPCServices, Updater.app, Autoupdate, `Versions/B/Sparkle`, the framework, the app. Never send codesign errors to `/dev/null`. Check that `Autoupdate` shows the team id and a timestamp.
- Sparkle's key and feed URL live in gitignored `Sparkle.xcconfig`. `//` starts a comment there, so write `https:/$()/…`.

Work through ordinary obstacles (errors, timeouts, a failing tool). Stop and report a real blocker, and never work around one silently.

## Memory
Append dated lessons to the vault note, then run `~/.cortex/venv/bin/python3 ~/.cortex/sync.py`.
