# Releasing Hidden Bar Revived

This runbook covers cutting a signed + notarized release and updating the
Homebrew tap. One-time setup is at the bottom.

## SDK and Xcode requirements

As of **2026-04-28**, Apple requires App Store Connect submissions to be
built with **Xcode 26+ using the macOS 26 SDK**. This requirement does not
apply to Developer ID notarized distribution (our current channel via
Homebrew), but we enforce it in both `scripts/release.sh` and the
`Release` GitHub Actions workflow so every artifact is ready to submit
to the App Store on day one if we choose to.

`SDKROOT = macosx` in `Hidden Bar.xcodeproj` auto-selects the latest
installed macOS SDK, so on a Mac with Xcode 26+ installed there's nothing
manual to do beyond keeping Xcode current. The CI workflow runs on
`macos-latest` for the same reason.

**Xcode 27 status (checked 2026-09-15).** Xcode 27.0 builds the project
cleanly against the macOS 27 SDK, and both version gates
(`MIN_XCODE_MAJOR` / `MIN_SDK_MAJOR = 26` in `release.yml` and
`scripts/release.sh`) accept it, so `./scripts/release.sh` run on a Mac
with Xcode 27 builds against the 27 SDK. Its signing and notarization steps
have not been exercised with Xcode 27 yet. CI is not there: `macos-latest`
is the macOS 26 image with Xcode 26.6 as its default, and GitHub's separate
`xcode-27` runner label carries only Xcode 27.0 beta 6. Tag releases
therefore keep linking against the macOS 26 SDK, which runs fine on
macOS 27. Once a runner ships the Xcode 27.0 GM, point `runs-on` at it,
raise both gates to `27` if every release should require the new SDK, and
smoke-test the build on macOS 27 before tagging.

## Every release

1. **Bump the version** in `Hidden Bar.xcodeproj/project.pbxproj`
   (`MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`) and add a section to
   `CHANGELOG.md`. Commit to `main`.
2. **Tag and push:**
   ```bash
   git tag v2.0.x
   git push origin v2.0.x
   ```
   The `Release` GitHub Actions workflow picks up the tag, builds, signs,
   notarizes, staples, and publishes `HiddenBarRevived-2.0.x.zip` to the
   GitHub release.
3. **Grab the sha256** from the workflow run's summary (section "Cask
   values"), or compute it locally from the downloaded asset:
   ```bash
   shasum -a 256 HiddenBarRevived-2.0.x.zip
   ```
4. **The Homebrew cask updates itself.** The release workflow rewrites `version`
   and `sha256` in `Casks/hidden-revived.rb` in
   [`sdenike/homebrew-tap`](https://github.com/sdenike/homebrew-tap) and commits
   there, so there is nothing to edit by hand. Users pick it up on their next
   `brew upgrade --cask hidden-revived`.

   This needs a `HOMEBREW_TAP_TOKEN` secret on this repository — a PAT with
   `contents: write` on `sdenike/homebrew-tap`. A workflow's built-in
   `GITHUB_TOKEN` is scoped to its own repository and cannot push to the tap. If
   the secret is missing the step warns and succeeds, so the release itself is
   never blocked by it.

## Local-only signing (without GitHub Actions)

Run the same pipeline that CI runs, from your own machine:

```bash
./scripts/release.sh
```

Outputs `dist/HiddenBarRevived-<version>.zip` and a sibling `.sha256`. Pass
`SKIP_NOTARIZE=1` to skip Apple notarization (for smoke-testing the signing
chain locally); pass `DRY_RUN=1` to skip notarization AND stapling.

## One-time setup

### Developer ID certificate

1. Generate a CSR in Keychain Access → Certificate Assistant → Request a
   Certificate From a Certificate Authority.
2. Upload the CSR at
   https://developer.apple.com/account/resources/certificates and download
   the resulting `Developer ID Application` cert.
3. Double-click to install in login keychain.
4. Verify:
   ```bash
   security find-identity -v -p codesigning
   ```
   You should see:
   ```
   "Developer ID Application: Shelby Denike (485WH9DHS4)"
   ```
5. **Back up the certificate + private key** as a `.p12` — select both
   rows in Keychain Access → right-click → Export 2 items. Stash the file
   in a password manager.

### notarytool keychain profile (for local `release.sh`)

```bash
xcrun notarytool store-credentials "HiddenBarNotary" \
    --apple-id   "you@example.com" \
    --team-id    "485WH9DHS4" \
    --password   "xxxx-xxxx-xxxx-xxxx"
```

The password is an app-specific password generated at
https://appleid.apple.com → Sign-In and Security → App-Specific Passwords.

### GitHub Actions secrets (for the `Release` workflow)

Add these to
`github.com/sdenike/hidden-revived/settings/secrets/actions`:

| Secret | Value |
|---|---|
| `MACOS_CERTIFICATE` | `base64 -i DeveloperID.p12 \| pbcopy` then paste |
| `MACOS_CERTIFICATE_PASSWORD` | The password protecting the `.p12` |
| `KEYCHAIN_PASSWORD` | Any throwaway string (a fresh keychain is created each run) |
| `APPLE_ID` | Apple ID email tied to the developer account |
| `APPLE_TEAM_ID` | `485WH9DHS4` |
| `APPLE_APP_PASSWORD` | App-specific password (same one used locally) |

Once the secrets exist, any `v*` tag pushed to `main` runs the full signed
release flow automatically.
