# Stream

Running work log, newest first. Every change gets an entry: timestamp · what · why · where to
pick up if the session is interrupted. `HANDOFF.md` (when it exists) is the polished snapshot;
this file is the play-by-play.

---

## 2026-12-27 — Repository housekeeping pass; the macOS 26+ notice work is parked on a wip branch

What: one-time pass to get every local change onto GitHub. On `main`: this log, wider secret patterns in
`.gitignore`, a "Not in git" section in the README, and a local gitleaks pre-commit hook (`.git/hooks/pre-commit`,
not tracked: set it up again in a fresh clone). On `wip/laptop-2026-12-27`: the uncommitted work found in the
tree, which is option (b) from the 2026-09-21 entry below, started after that entry was written and never logged:
`SystemCompatibility.isCollapseSupported` (false on macOS 26 and later), a one-time alert, a reduced status item
menu, disabled collapse controls in Preferences, and the stale 2026-09-15 `[Unreleased]` / Xcode 27 doc notes.

Why on a wip branch: it compiles (`xcodebuild` Debug, unsigned, Xcode 27) but has not been run, the choice
between options (a), (b) and (c) is still not recorded as made, and the 2026-09-15 doc notes it carries say 2.1.1
"runs fine on macOS 27", which the 2026-09-21 finding contradicts.

Also pushed as backup: `feat/mas-tip-jar` (paused design spec) and `pr150` … `pr354` (local copies of upstream
pull requests, already adapted into `main` where wanted). The 21 upstream `v1.x` tags that exist only in this
clone were deliberately not pushed: `release.yml` runs on every `v*` tag.

Closed out the same day: every branch is on GitHub, Forgejo answered `MIRRORED` for `main` and the wip branch,
and the project holds no shared hub code, so there is no `HUB.md`. A second read of the hub's adoption guide
found nothing more to do here. Still open, all the owner's: the (a)/(b)/(c) call; porting `release.yml` off
GitHub Actions into a local script; deleting the ten local branches and `origin/phase-5a/central-tap` that are
already in `main` (`git branch -d` is safe on them); the SMAppService migration (2026-09-15 entry, not started).
A new session starts on `wip/laptop-2026-12-27`; switch to `main` for anything unrelated to the notice work.

If interrupted here: nothing is half-done. Next step is the owner's call on (a)/(b)/(c). If (b): run the wip
branch on macOS 26+ and on 25 or earlier, rewrite the `[Unreleased]` notes to match the 2026-09-21 finding, then
merge to `main`.

---

## 2026-09-21 — macOS 27: the collapse mechanism no longer works (root cause found, no fix yet)

Shelby reported that 2.1.1 does not work on macOS 27.0 (build 26A428): menu bar icons do not hide, and the
always hidden section does not work either. Both symptoms have a single root cause, confirmed by measurement
rather than inference. No code has been changed.

**Root cause.** On macOS 27 an oversized `NSStatusItem.length` no longer pushes neighbouring status items off
the screen. A status item cannot push its neighbours left of the status item region boundary (the point where
the frontmost app's menus end), and when the requested length would push a neighbour past that boundary the
system abandons the push entirely instead of clamping it. `StatusBarController` collapses by setting
`btnSeparate.length` to `max(500, min(screenWidth * 2, 10_000))`, which exceeds the boundary on every screen,
so the collapse is refused every time and nothing moves.

**Evidence** (probe apps under the session scratchpad; `probe.swift` … `probe4.swift`, built with `xcrun swiftc`,
each creating real `NSStatusItem`s and printing `button.window.frame`):
- `getOrigin` is *not* the problem: every status bar button still has a live `NSStatusBarWindow` with a sane
  frame, so `isBtnSeparateValidPosition` and `isBtnAlwaysHiddenValidPosition` still evaluate correctly.
- `length` is *not* clamped: setting 2940 reads back 2940.
- On a 1470pt screen with a baseline separator at x=1025, sweeping `length` in 20pt steps: at 180 the left-hand
  neighbour is pushed by exactly -179 (old behaviour intact); at 200 the neighbour snaps back to +9 and is not
  pushed at all. The wall sits at x≈820-830 in both probe layouts.
- The maximum available push is therefore ~205pt, and it lands neighbours at x≈846, still fully on screen.
  There is no length that hides anything. The mechanism is structurally gone, not mis-tuned.

**No API replacement.** The macOS 27 SDK adds only `expandedInterfaceDelegate` and `expandedInterfaceSession`
to `NSStatusItem` (menu presentation plumbing, unrelated). `isVisible` still governs only an app's own items,
and Hidden Bar's job is hiding *other* apps' items. No new `MenuBar` symbols exist in AppKit for macOS 26 or 27.

**Not specific to us.** macOS 26 Tahoe broke the same mechanism for every menu bar manager — Ice has an open
"Unable to display menu bar items" report on Tahoe, Bartender hit the same wall, and Bar Keepers Friend was
written from scratch for 26+ because the old approach stopped working.

**Open thread, unverified.** The shipped 2.1.1 bundle carries `com.apple.security.app-sandbox = true`. That
matters for the options below, because an accessibility- or CGS-based approach needs entitlements a sandboxed
app does not have. Worth confirming whether the sandbox is intentional for the Developer ID build before
choosing a direction.

**What macOS 26/27 does and does not provide natively.** Checked against the Control Center Settings pane
binary on this machine (`/System/Library/ExtensionKit/Extensions/ControlCenterSettings.appex`), which contains
the strings `Allow in the Menu Bar`, `Menu Bar Controls`, `Show in Menu Bar`, ` in Menu Bar Always` and
`System and app controls can be configured to appear in both Control Center and the menu bar.` Apple now ships
per-item menu bar visibility, third-party items included, plus Always / When Active for its own controls. That
is *permanent* visibility, not collapse and reveal. There is no native equivalent of Hidden Bar's chevron, and
third-party coverage confirms it: OS X Daily still points at "third party utilities that can hide menu bar
items, usually that place them behind an expandable icon."

"BentoBox" in the `com.apple.controlcenter` defaults is a red herring for this work: it is the customizable
Control Center control grid, not a menu bar overflow area. The binary string `Could not reset bento boxes` and
this machine's `BentoBoxCustomizationState` (`ResizedControl`/`AddedControl`) confirm it, and
`MovedControlToMenuBar` is a control being dragged between Control Center and the menu bar.

Net: Apple absorbed the permanent-declutter half of Hidden Bar's job and left the temporary-tuck-away half
alone. The app's purpose survives; its mechanism does not, and no supported API replaces it. Any rebuild lands
on private or Accessibility-based footing, which also means revisiting the sandbox entitlement noted above.

**If interrupted here.** Nothing is committed and no source file has been touched. The decision is Shelby's and
has not been made: (a) rebuild the hiding mechanism on a different foundation, which is a rewrite of the app's
core and likely needs Accessibility permission, (b) ship an honest compatibility notice for macOS 26+ and keep
the app working on 25 and earlier, or (c) retire the app in favour of a 26+-native alternative. Do not start
implementing until that call is made. The SMAppService migration below is unaffected and still queued.

---

## 2026-09-15 — Next up: SMAppService migration (approved, not started)

Shelby approved migrating launch at login from `SMLoginItemSetEnabled` to `SMAppService.mainApp` and asked for
everything to be written down first so the Mac can be restarted before the work begins. No code has been touched.
Today's doc edits (this file, the `[Unreleased]` notes in `CHANGELOG.md`, and the Xcode 27 paragraph in
`docs/RELEASING.md`) are uncommitted on `main`.

**Goal.** Ship 2.2.0 with launch at login handled by `SMAppService.mainApp` and the `LauncherApplication` helper
target deleted. `SMLoginItemSetEnabled` has been deprecated since macOS 13; it still works on 27, but it is the last
deprecated API the app depends on. Branch: `chore/smappservice-login-item`, off `main`.

**API, checked against the macOS 27 SDK** (`ServiceManagement.framework/Headers/SMAppService.h`):
`SMAppService.mainApp` (class property); `register() throws` and `unregister() throws` (imported from
`registerAndReturnError:` / `unregisterAndReturnError:`; an async `unregister(completionHandler:)` also exists);
`status` returning `SMAppService.Status` — `.notRegistered`, `.enabled`, `.requiresApproval`, `.notFound`;
`SMAppService.openSystemSettingsLoginItems()`. All are macOS 13.0, so the 13.0 floor needs no `#available`
fallback. `SMAppServiceErrorDomain` is macOS 15+ only, so don't depend on it. The header says apps using
SMAppService "must be code signed": test with a signed build (the project's Apple Development signing, or a
`release.sh` build), never a `CODE_SIGNING_ALLOWED=NO` one.

**Touchpoints today.**
- `hidden/Common/Util.swift:16-26` — `setUpAutoStart(isAutoStart:)` calls
  `SMLoginItemSetEnabled(Constant.launcherAppId, …)` and posts the `killLauncher` distributed notification.
- `hidden/Common/Preferences.swift:27` — the `isAutoStart` setter stores the bool and calls `Util.setUpAutoStart`.
- `hidden/AppDelegate.swift:29, 42-44` — `setupAutoStartApp()` re-applies the stored preference on every launch;
  its `false` default is registered at `:48`.
- `hidden/Features/Preferences/PreferencesViewController.swift:79` (checkbox action) and `:168` (checkbox state,
  read from the stored bool).
- `hidden/Common/Constant.swift:13` — `launcherAppId = "com.sdenike.hiddenbar.launcher"`.
- `LauncherApplication/` — `AppDelegate.swift` (the deprecated `launchApplication` call), `ViewController.swift`,
  `Info.plist`, `LauncherApplication.entitlements`, `Assets.xcassets`, `Base.lproj` and 11 localized `Main.strings`.
- `Hidden Bar.xcodeproj/project.pbxproj` — native target `92C5054D21FEC03B0084719A` and its configuration list
  `92C5057121FEC03D0084719A`, product `92C5054E21FEC03B0084719A`, group `92C5054F21FEC03C0084719A`, the
  Copy Files → `Contents/Library/LoginItems` build file `9220587E2212A7C0008A8B03`, the stray Sources build file
  `92D2122221FEE06600C92FF4`, and the target's entry in the project's `targets` list. No `PBXTargetDependency`
  names it, so also check `Hidden Bar.xcscheme` for a LauncherApplication build entry.
- `Hidden Bar.xcodeproj/xcshareddata/xcschemes/LauncherApplication.xcscheme` — delete.
- Keep linking `ServiceManagement.framework`; `SMAppService` lives there.

**Design.**
1. Make `SMAppService.mainApp.status` the source of truth instead of the stored `isAutoStart` bool, because users can
   switch the login item off in System Settings → General → Login Items. Refresh the checkbox whenever Preferences
   opens. Decide during implementation whether `.requiresApproval` shows as on (with a hint) or off.
2. Checkbox on → `try SMAppService.mainApp.register()`; off → `try SMAppService.mainApp.unregister()`. If either
   throws, put the checkbox back and log the error. On `.requiresApproval`, offer
   `SMAppService.openSystemSettingsLoginItems()`.
3. Stop re-applying the setting on every launch in `AppDelegate`. Only the user's toggle and the one-time upgrade
   step below should call `register` / `unregister`. Keep the `isAutoStart` key only for that upgrade check.
4. One-time upgrade path for users coming from 2.1.1 or earlier: if the stored `isAutoStart` is `true` and a new
   `didMigrateLoginItem` flag is unset, call the legacy `SMLoginItemSetEnabled("com.sdenike.hiddenbar.launcher",
   false)` once to drop the old helper's registration, then `register()` the main app, then set the flag. Keep that
   deprecated call in one small function and expect its single warning to remain. Open question: does disabling by
   identifier still clear the job once the helper is no longer in the bundle? Test it on this Mac, where 2.1.1's
   helper is registered (`launchctl print gui/501/com.sdenike.hiddenbar.launcher`).
5. The app is sandboxed (`com.apple.security.app-sandbox` in `hidden/Hidden.entitlements`). Confirm in Apple's
   documentation that `SMAppService.mainApp` works from a sandboxed app before relying on it.
6. Delete the `killLauncher` notification plumbing together with the helper.

**Test plan** (manual — the project has no test target; use a signed build):
- Fresh state: tick Launch at login, confirm System Settings lists Hidden Bar Revived, restart, and the app launches.
  Untick, restart, and it does not.
- Upgrade: install over 2.1.1 with launch at login on. After the first launch the old
  `com.sdenike.hiddenbar.launcher` launchd job is gone, the main app is registered, and it launches at next login.
- Turn it off in System Settings, reopen Preferences: the checkbox shows off.
- Xcode 27 Debug and Release builds: only the one intentional `SMLoginItemSetEnabled` warning is left (no
  `launchApplication` warning, no "no rule to process file" warning), and Release is still `x86_64 arm64`.
- `codesign --verify --deep --strict` passes on the Release product.

**Release.** Bump to 2.2.0 and the next build number (currently 2.1.1 / 22), turn the `[Unreleased]` notes in
`CHANGELOG.md` into a real `[2.2.0]` section, update `README.md` line 30 (it still calls the migration "planned
next"), and tag `v2.2.0`. CI builds it with Xcode 26.6 unless a runner has the Xcode 27 GM by then — see the Xcode 27
paragraph in `docs/RELEASING.md`.

**If interrupted here.** (1) After the restart, check whether 2.1.1 came back by itself: `pgrep -lf "Hidden Bar
Revived"`, then compare `ps -o lstart= -p <pid>` with `sysctl -n kern.boottime`. That is the macOS 27
launch-at-login baseline the readiness check could not prove. (2) Commit today's doc edits to `main` (docs only —
ask Shelby first). (3) Create `chore/smappservice-login-item` and start with design step 4's open question and the
sandbox check in step 5, since either answer can change the design.

## 2026-09-15 — macOS 27 / Xcode 27 readiness check (no code changes)

Shelby's Mac is on macOS 27.0 (26A428) with Xcode 27.0 (27A266a, Swift 6.4, macOS 27.0 SDK). The
question was whether the app is ready for OS 27. Nothing needed changing. What was checked:

- **Builds with Xcode 27.** `xcodebuild -scheme "Hidden Bar" -configuration Debug CODE_SIGNING_ALLOWED=NO build`
  and the same with `-configuration Release` both end in `** BUILD SUCCEEDED **`. The Release build is still
  universal (`lipo -archs` → `x86_64 arm64` for the app and the embedded launcher): Xcode 27 still resolves
  `ARCHS_STANDARD` to `arm64 x86_64`, so Intel users on older macOS keep a native slice. The 13.0 deployment
  target and `SWIFT_VERSION = 5.0` build without any deployment-target or language-mode warning.
- **No new warnings.** The Xcode 27 warning set is identical to the v2.1.1 CI build (Xcode 26.6, SDK 26.5,
  run 31805857750): `SMLoginItemSetEnabled` deprecated (`hidden/Common/Util.swift:20`), `launchApplication`
  deprecated (`LauncherApplication/AppDelegate.swift:37`), AppIntents metadata skipped, and "no rule to
  process file ... LauncherApplication.app". The last one comes from a stray build file:
  `LauncherApplication.app` sits in the Hidden Bar target's Sources phase (`92D2122221FEE06600C92FF4`) as well
  as its Copy Files → `Contents/Library/LoginItems` phase. Harmless — the launcher is still embedded.
- **macOS 27 SDK headers.** `SMLoginItemSetEnabled` is still declared (`__OSX_DEPRECATED(10.6, 13.0, ...)`,
  not unavailable). `launchApplication:` is still present (deprecated 11.0). `activateIgnoringOtherApps:` is
  still only `API_TO_BE_DEPRECATED`. None of the `NSStatusItem` / `NSStatusBar` API the status bar code uses is
  deprecated; 27 only adds the opt-in `expandedInterfaceDelegate` / `expandedInterfaceSession`.
- **Shipped 2.1.1 on macOS 27.** The installed copy (built by CI with Xcode 26.6 / macOS 26.5 SDK, universal)
  is running on 27.0 with no error or fault log entries over 3 hours, passes Gatekeeper (`spctl`: accepted,
  Notarized Developer ID), and its launch-at-login helper is registered with launchd
  (`gui/501/com.sdenike.hiddenbar.launcher`, managed by ServiceManagement), so the deprecated login-item path
  still registers on 27.
- **CI.** `macos-latest` is the macOS 26 arm64 image with Xcode 26.6 as default (image 20260907), so the next
  tag push still builds against the macOS 26 SDK. That is fine: 26-SDK builds run on 27. GitHub's `xcode-27`
  runner label is a preview image carrying only Xcode 27.0 beta 6 — do not point releases at it until it has
  the 27.0 GM.

- **Release notes.** Apple's macOS 27 and Xcode 27 release notes (DocC JSON, searched including
  code-formatted symbol names and symbol links) never mention `NSStatusItem`, `NSStatusBar`,
  `SMLoginItemSetEnabled`, `SMAppService`, `launchApplication`, or `activateIgnoringOtherApps`. The one menu-bar
  change, menus hiding most menu-item symbol images by default, is about `NSMenuItem` images; the status items
  use button images and the context menu has none. Xcode 27 drops x86_64 from `ARCHS_STANDARD` only for
  deployment targets of 27.0 or later and still back-deploys universal apps to macOS 12, so the 13.0 target
  stays universal. The Rosetta changes in 27 do not touch this app because it ships a native arm64 slice. No
  AppKit-specific release notes for 27 exist at the usual `appkit-release-notes-for-macos-27` path.

Not verified: a hands-on run of an Xcode-27-built copy on macOS 27 (collapse/expand, always hidden section,
Preferences window), because it means quitting the installed 2.1.1. Also not verified that launch at login
actually fires on a macOS 27 boot — the registration is there, but the unified log did not retain the launch.

**If interrupted here.** Nothing is broken. Open follow-ups, in order: (1) hands-on smoke test of an Xcode 27 build on macOS 27; (2) the planned `SMLoginItemSetEnabled` →
`SMAppService.mainApp` migration, which deletes the launcher target and with it the `launchApplication`
warning and the stray Sources entry; (3) move CI to Xcode 27 once `macos-latest` or `xcode-27` ships the GM.

## 2026-08-14 — 2.1.1 released, issue #2 closed

CI run 31805857750 succeeded. `HiddenBarRevived-2.1.1.zip` is published and not a draft, the
download URL returns 200, and `sdenike/homebrew-tap`'s `Casks/hidden-revived.rb` was auto-bumped
to `version "2.1.1"` / `sha256 "12bcc1d0cff4881ef38b0530fd2b334d75e9ec05217ea10fff8be0e1ddb74d74"`.
This was the first fully hands-off tag-push release; 2.1.0 had failed CI at the Xcode/SDK gate and
was cut locally.

Issue #2 was auto-closed by the `Closes #2` commit trailer and has two comments: the technical
root-cause writeup, then a short confirmation that the build is live.

**If interrupted here.** Nothing outstanding for 2.1.1. The one loose end is that the fix is
compile-verified but never exercised by hand — install 2.1.1, tick "Enable always hidden section"
with the app running, and confirm a second separator appears without a relaunch.

## 2026-08-14 — 2.1.1: fix "always hidden" section doing nothing (issue #2)

**What.** `StatusBarController.btnAlwaysHiddenLength` was a *stored* property whose initializer
read `Preferences.alwaysHiddenSectionEnabled`. Stored-property initializers run once, when the
controller is constructed at launch. The preference defaults to `false`, so the width was frozen
at `0` for the whole process lifetime. Ticking "Enable always hidden section" in Preferences did
post `.alwayHideToggle`, and `toggleStatusBarIfNeeded()` did create the `NSStatusItem` — but with
`withLength: 0`, which renders nothing. The separator only showed up after a relaunch.

Changed `btnAlwaysHiddenLength` to a computed property so it tracks the preference live, and made
`toggleStatusBarIfNeeded()` re-apply the width after creating the item — picking the collapsed
width when `Preferences.areSeparatorsHidden` is already true, so the section can hide icons
immediately instead of needing two separator toggles.

`btnAlwaysHiddenEnableExpandCollapseLength` stays stored (it is screen-width derived) but its
initializer no longer reads the preference; `updateCollapsedLengths()` owns it and runs from both
`init()` and `toggleStatusBarIfNeeded()`.

**Also in this version.** The Xcode project now carries `DEVELOPMENT_TEAM = 485WH9DHS4` and an
`Apple Development` signing identity so local Xcode builds sign against Shelby's developer
account. Verified this does *not* leak into release signing:

```
xcodebuild ... CODE_SIGN_IDENTITY="Developer ID Application: Shelby Denike (485WH9DHS4)" \
  CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=485WH9DHS4 -showBuildSettings
  → CODE_SIGN_IDENTITY = Developer ID Application: Shelby Denike (485WH9DHS4)
```

Command-line build settings override the project-level `CODE_SIGN_IDENTITY[sdk=macosx*]`
conditional, which is exactly what `scripts/release.sh` relies on.

**Verified.** `xcodebuild -scheme "Hidden Bar" -configuration Debug CODE_SIGNING_ALLOWED=NO build`
→ `** BUILD SUCCEEDED **`. Not yet exercised by hand in a running menu bar — worth a manual smoke
test (toggle the checkbox with the app running and confirm a second separator appears without a
relaunch) before or just after the release lands.

**If interrupted here.** Version is bumped to `2.1.1` / build `22` in `project.pbxproj` and
`CHANGELOG.md` has its `2.1.1` section. Remaining: commit, tag `v2.1.1`, `git push origin main
--tags`. The `Release` workflow takes the tag from there — it re-derives the version from
`MARKETING_VERSION`, builds, signs with Developer ID, notarizes, staples, publishes
`HiddenBarRevived-2.1.1.zip`, and pushes the new `version`/`sha256` to
`sdenike/homebrew-tap`'s `Casks/hidden-revived.rb`. Then reply on issue #2 and close it.
