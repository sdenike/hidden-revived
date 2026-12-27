<p align="center">
	<img width="200" height="200" src="img/icon_512%402x.png">
</p>
<p align="center">
	<a href="https://github.com/sdenike/hidden-revived/releases/latest">
 		<img src="https://img.shields.io/badge/download-latest-brightgreen.svg" alt="download">
	</a>
	<img src="https://img.shields.io/badge/platform-macOS-lightgrey.svg" alt="platform">
	<img src="https://img.shields.io/badge/requirements-macOS%2013+-ff69b4.svg" alt="systemrequirements">
	<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="license"></a>
</p>

# Hidden Bar Revived

**Hidden Bar Revived** is a maintained continuation of the original [Hidden Bar](https://github.com/dwarvesf/hidden) by [Dwarves Foundation](https://github.com/dwarvesf), an ultra-light macOS utility that hides menu bar items to give your Mac a cleaner look.

The upstream project has been inactive for an extended period. This fork picks up where it left off — merging the most-requested community fixes, resolving the memory leak affecting macOS Sequoia and Tahoe, repairing the Preferences window on modern macOS, and keeping the app compatible with current macOS releases.

<p align="center">
	<img width="420" src="img/preferences-general.png" alt="General preferences with tutorial and settings">
	<img width="420" src="img/preferences-about.png" alt="About screen">
</p>

## What's new in 2.0

- **Memory leak fix.** Addresses the runaway leak that was growing Hidden Bar to multiple GB on macOS Sequoia and Tahoe. Adapted from community PRs #335 and #346 with additional refinements.
- **Ultrawide and multi-monitor support.** Collapse width is now computed from the widest connected display (up to macOS's 10,000 pt maximum) and collapsed state is preserved across display connect/disconnect events.
- **Preferences window rebuilt for macOS 26 Tahoe.** Compact titlebar with a centered General/About pill, no more transparent-titlebar bleed-through, no more stray "Custom View" labels.
- **Additional localizations.** Italian, Ukrainian, and Turkish added to the existing ten languages.
- **Minimum macOS raised to 13 (Ventura).** Aligns with Apple's currently-supported macOS releases as of 2026 and lets the codebase drop a stack of `#available` checks, the legacy upstream PNG icon assets, and several compatibility branches that targeted macOS 10.13 → 12. A migration to `SMAppService` for launch-at-login is planned next, which will also retire the LauncherApplication helper target.
- **Rebranded with full attribution.** App name is now "Hidden Bar Revived" and the About screen credits both Dwarves Foundation and this fork's maintainer.
- **"Enable always hidden section" applies immediately** (2.1.1). It previously needed an app restart before the second separator would appear.

See [CHANGELOG.md](CHANGELOG.md) for full release notes.

## Install

### Manual download

- [Download the latest release](https://github.com/sdenike/hidden-revived/releases/latest)
- Drag **Hidden Bar Revived.app** to your `/Applications` folder
- Launch it and drag the icon in your menu bar (hold `⌘`) to the right so it sits between some other icons

### Homebrew

```sh
brew tap sdenike/tap
brew install --cask hidden-revived
```

The cask lives in [`sdenike/homebrew-tap`](https://github.com/sdenike/homebrew-tap) and pulls the signed + notarized `.zip` directly from this repo's GitHub Releases.

That tap serves every one of my applications, so you only need to run `brew tap` once — anything added later installs with just `brew install --cask <name>`.

> **Moved from `sdenike/homebrew-hidden-revived`.** If you tapped that repository before August 2026, run `brew untap sdenike/hidden-revived` and then the two commands above.

### Mac App Store

Coming soon. The fork is being prepared for Mac App Store submission under a new listing; the original upstream app currently on the Store is stale and under Dwarves Foundation's account.

## Usage

- `⌘` + drag to move icons around in the menu bar, including into and out of Hidden Bar's hidden section
- Click the arrow icon to collapse / expand the hidden section
- Optional global hotkey for toggling, configurable in Preferences → General
- Option-click the arrow icon to show / hide the separators themselves
- Preferences → General → **Enable always hidden section** adds a second separator. Icons you `⌘` + drag to the far side of it stay hidden even when the bar is expanded — they are only revealed by option-clicking the arrow icon

<p align="center">
	<img src="img/tutorial.gif" alt="Tutorial showing how to hide icons">
</p>

## Requirements

- macOS 13 (Ventura) or later
- Apple Silicon and Intel both supported (universal binary)

## Building from source

```
git clone https://github.com/sdenike/hidden-revived.git
cd hidden-revived
./scripts/install.sh
```

`scripts/install.sh` builds the Release configuration, gracefully quits any running instance, replaces `/Applications/Hidden Bar Revived.app`, and launches the fresh build. Pass `--no-launch` to skip launching, or `--debug` to build the Debug configuration instead.

Alternatively, open `Hidden Bar.xcodeproj` in Xcode, set your Development Team under Signing & Capabilities, and run.

## Not in git

A fresh clone builds and runs, but cannot sign, notarize or release until these are in place. Setup steps for each are in [`docs/RELEASING.md`](docs/RELEASING.md).

| What | Needed by | Where to get it again |
| --- | --- | --- |
| Developer ID Application certificate and private key | `scripts/release.sh`, the `Release` workflow | Login keychain on the release Mac; re-issue from the Apple Developer account |
| `HiddenBarNotary` notarytool keychain profile | `scripts/release.sh` | `xcrun notarytool store-credentials` with an app-specific password |
| Actions secrets (certificate, keychain password, Apple ID, team ID, app password, `HOMEBREW_TAP_TOKEN`) | the `Release` workflow | Repository settings → Secrets and variables → Actions; values come from the two rows above and a GitHub token for the tap |
| `build/`, `build-release/`, `dist/` | nothing | Build output; `xcodebuild` or `scripts/release.sh` makes them again |
| `.git/hooks/pre-commit` (gitleaks staged scan) | every commit | `brew install gitleaks`, then recreate the two-line hook: `#!/bin/sh` and `exec gitleaks git --pre-commit --staged --no-banner --redact --log-level error .` |

## Contributing

Bug reports and focused PRs are welcome. The goal of this fork is to keep Hidden Bar working — not to add major new features. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a PR.

## Credits

- **Original authors:** [Dwarves Foundation](https://github.com/dwarvesf) — Thanh Nguyen, Phuc Le Dien, and the wider contributor community
- **Community fixes incorporated into 2.0:** @laveez (ultrawide / multi-monitor), @huynguyenh and @rm335 (memory leaks), @gmcinalli (Italian), @voltangle (Ukrainian), @Metekilic (Turkish)
- **Upstream contributor list:** [dwarvesf/hidden/graphs/contributors](https://github.com/dwarvesf/hidden/graphs/contributors)
- **Maintainer of this fork:** [Shelby DeNike](https://github.com/sdenike)

## License

MIT — see [LICENSE](LICENSE). © 2019 Dwarves Foundation · © 2026 Shelby DeNike.
