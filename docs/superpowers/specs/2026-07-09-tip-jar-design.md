# Mac App Store tip jar — design

Date: 2026-07-09
Status: approved, not yet implemented
Branch: `feat/mas-tip-jar`

## Context

Hidden Bar Revived ships today as a Developer ID–signed, notarized `.zip` on GitHub
Releases, installed via the `sdenike/homebrew-hidden-revived` Homebrew cask. We want a
second distribution channel: the Mac App Store.

The app will be **free** on the Mac App Store. Rather than charge for it, we add an
optional in-app tip jar so users can support development if they want to.

## Goals

- Ship the app free on the Mac App Store.
- Offer three optional, repeatable tip tiers via StoreKit 2 in-app purchase.
- Keep the GitHub / Developer ID build entirely free of StoreKit and purchase UI.
- Give the GitHub build an equivalent "support development" affordance that Apple's
  anti-steering rules do not permit inside a Mac App Store build.

## Non-goals

- Charging for the app itself. An earlier plan to price it at $1.99 was dropped: the
  original Hidden Bar is already on the Mac App Store, free, and selling a fork of it
  invites a Guideline 4.1 (Copycats) rejection. See Risks.
- Unlocking features in exchange for a tip. Tips grant nothing. This keeps us clear of
  Guideline 3.1.1 questions about what a purchase delivers.
- Syncing tip state across devices. Consumables do not restore; the thank-you state is a
  local courtesy only.
- Translating the new strings into all nine shipped locales. See Localization.

## Constraints

These are external rules, verified against Apple's guidelines rather than assumed:

1. **Tips must use in-app purchase.** Apple explicitly permits apps to use IAP to let
   customers tip the developer.
2. **A link to an external payment page is not permitted** inside a Mac App Store build.
   External payment links are limited to reader and e-commerce apps; a menu bar utility
   is neither. The GitHub build has no such restriction.
3. **In-app purchase requires an active Paid Applications Agreement**, including banking
   and tax information. A free app with IAP needs this exactly as a paid app does. Only
   the Account Holder can accept it, in the App Store Connect UI. There is no API.
4. **Consumable transactions must be finished.** An unfinished transaction is redelivered
   on every launch, forever.
5. **StoreKit 2 requires macOS 12+.** The project's deployment target is already macOS 13
   (`MACOSX_DEPLOYMENT_TARGET = 13.0`), so the modern async API is available and no
   StoreKit 1 fallback is needed.

## Product definitions

Three **consumable** in-app purchases. Consumables are repeatable, and — unlike
non-consumables — require no "Restore Purchases" button.

| Tier   | Product ID                              | Price (USD) | SF Symbol           |
| ------ | --------------------------------------- | ----------- | ------------------- |
| Coffee | `com.sdenike.hiddenbar.tip.coffee`      | $1.99       | `cup.and.saucer.fill` |
| Lunch  | `com.sdenike.hiddenbar.tip.lunch`       | $4.99       | `takeoutbag.and.cup.and.straw.fill` |
| Dinner | `com.sdenike.hiddenbar.tip.dinner`      | $9.99       | `fork.knife`        |

Product IDs are permanent. They cannot be renamed, deleted, or reused once created in
App Store Connect.

Prices are never hardcoded in the UI. Each button renders `product.displayPrice`, so
currency, formatting, and storefront-specific price points are correct automatically.

## Architecture

Four new files under `hidden/Features/Support/`:

- **`TipProduct.swift`** — an enum over the three tiers. Maps each case to its product ID,
  SF Symbol, and localized display title. The single source of truth for the product set.
- **`TipJarStore.swift`** — a `@MainActor` observable class owning all StoreKit
  interaction: loading products, purchasing, listening to `Transaction.updates`, and
  finishing transactions. This is the only file that imports StoreKit.
- **`TipJarViewController.swift`** — a code-only `NSViewController` that builds an
  `NSStackView` of tip buttons and renders `TipJarStore`'s state. No storyboard scene.
- **`SponsorsViewController.swift`** — the non-MAS counterpart. A single hyperlink row
  pointing at GitHub Sponsors, reusing the existing `HyperlinkTextField`.

Rationale for a separate `TipJarStore` rather than putting purchase logic in the view
controller: the consumable lifecycle (verify, grant, finish) is where the real bugs live,
and isolating it makes it reachable from tests without instantiating a window.

Modified files:

- `hidden/Base.lproj/Main.storyboard` — add `<segment label="Support" tag="2"/>` to the
  existing toolbar `NSSegmentedControl` (currently two segments: General, About).
- `hidden/Features/Preferences/PreferencesWindowController.swift` — add a `.support` case
  to `MenuSegment` and instantiate the correct pane per build.
- `hidden/Common/Constant.swift` — add the GitHub Sponsors URL.
- `hidden/Hidden.entitlements` — add `com.apple.security.network.client`.

## Build seam

The storyboard stays single-variant: the Support segment exists in **both** builds, and
`MenuSegment.support` exists in both. Only the pane's contents diverge.

Two new Xcode build configurations, `Debug-MAS` and `Release-MAS`, each setting:

```
SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited) MAS
```

The project already uses this mechanism (`SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG` on
the Debug configuration), so this follows an established pattern rather than introducing a
new one.

```swift
#if MAS
    window?.contentViewController = tipJarVC
#else
    window?.contentViewController = sponsorsVC
#endif
```

Consequence: the Developer ID binary does not link StoreKit and cannot present a purchase
sheet, because the code is not compiled into it. This is stronger than a runtime check,
and the two channels already require separate signing and export paths, so the extra
configuration costs little.

The MAS build additionally requires App Store provisioning profiles for
`com.sdenike.hiddenbar` and `com.sdenike.hiddenbar.launcher`, signed with
`Apple Distribution` and packaged with `3rd Party Mac Developer Installer`. Both
certificates are already present in the local keychain.

## Data flow

1. The Support pane appears. `TipJarStore.loadProducts()` calls `Product.products(for:)`
   with the three IDs and publishes them sorted by price.
2. The view controller renders one button per product, titled from `TipProduct` and priced
   from `product.displayPrice`.
3. A tap calls `product.purchase()` and switches on the result:
   - `.success(.verified(let transaction))` — set `hasTipped`, show the thank-you line,
     then `await transaction.finish()`.
   - `.success(.unverified(let transaction, _))` — do **not** set `hasTipped`. Still
     `await transaction.finish()` so it stops being redelivered. Show a generic failure.
   - `.pending` — show "Waiting for approval." This is the Ask to Buy path; the eventual
     result arrives through `Transaction.updates`.
   - `.userCancelled` — change nothing. A deliberate dismissal is not an error.
4. A `Transaction.updates` listener task starts at launch, under `#if MAS`, to catch
   transactions arriving out of band (an Ask to Buy approval granted while the app was
   closed). It sets `hasTipped` for verified transactions and finishes every transaction
   it sees.

`hasTipped` is a `Bool` persisted through the existing `Preferences` / `@UserDefault`
pattern in `hidden/Common/Preferences.swift`. When true, the pane shows a thank-you line
above the tiers on every visit. **All tiers remain enabled** — a repeat supporter must be
able to tip again, which is the entire point of using consumables.

## Error handling

| Condition                       | User-visible result                        | Transaction finished? |
| ------------------------------- | ------------------------------------------ | --------------------- |
| `.userCancelled`                | Nothing                                    | n/a                   |
| `.pending`                      | "Waiting for approval"                     | Later, via `updates`  |
| `.success(.verified)`           | Thank-you line, `hasTipped = true`         | Yes                   |
| `.success(.unverified)`         | Generic failure, `hasTipped` unchanged     | Yes                   |
| `products(for:)` throws         | "Couldn't load tip options" + Retry button | n/a                   |

An offline menu bar app is entirely normal, so a failed product load must be a calm,
retryable state rather than an alert.

## Entitlements

`hidden/Hidden.entitlements` currently declares only `com.apple.security.app-sandbox` and
`com.apple.security.files.user-selected.read-only`. StoreKit cannot reach Apple's servers
from inside the sandbox without network access, and the symptom is an opaque timeout
rather than a clear error. Add:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

This is harmless in the Developer ID build and may be added unconditionally.

## Localization

Prices localize themselves via `displayPrice`. The surrounding strings do not:
the three tier titles, the explanatory line, the thank-you line, the "Waiting for
approval" and "Couldn't load tip options" states.

The app ships nine locales (`en`, `ar`, `de`, `fr`, `hr`, `it`, `ja`, `uk`, `vi`) and uses
a `.localized` convention. We add English `Localizable.strings` entries only and let the
other eight fall back to English. A machine-translated string about money is worse than an
untranslated one; real translations can follow as a separate contribution.

## Testing

The project has **no test target today**. We add a minimal XCTest target,
`HiddenBarTests`, covering `TipJarStore` against Apple's `StoreKitTest` framework
(`SKTestSession`), which simulates the StoreKit environment without hitting the network.

Cases worth covering, chosen because they are the ones that silently break:

- A verified purchase sets `hasTipped` **and** finishes the transaction.
- An unverified purchase finishes the transaction but leaves `hasTipped` false.
- `.userCancelled` leaves both state and transaction queue untouched.
- A failing `products(for:)` surfaces the retryable error state.
- A transaction delivered through `Transaction.updates` is finished exactly once.

A `TipJar.storekit` StoreKit configuration file is added as well. This is not a separate
deliverable: `SKTestSession(configurationFileNamed:)` requires one, so the test target
depends on it. It doubles as the configuration for manual iteration in Xcode.

The test target must not be embedded in the shipped archive.

## Risks

**Guideline 4.1 (Copycats) / 4.3 (Spam).** The original Hidden Bar is on the Mac App Store
already (Dwarves Foundation, app id 1452453066), free. Submitting a fork under a similar
name is a plausible rejection. The MIT license makes this legal, not automatically
approvable. Mitigations, to decide before submission:

- Choose an App Store name clearly distinct from "Hidden Bar."
- Supply App Review notes stating the MIT license, that this is a maintained fork, and the
  upstream project's maintenance status.

This risk is unaffected by anything in this design and must be resolved separately.

**`SMLoginItemSetEnabled` is deprecated.** `hidden/Common/Util.swift:20` still uses it. It
functions for Mac App Store builds today, but the migration to `SMAppService` is tracked
independently and is not part of this work.

## Work that only the account holder can do

These block submission and cannot be automated. There is no App Store Connect API for any
of them:

1. Accept the **Paid Applications Agreement** and enter banking + tax information.
   Required even though the app is free, because it has in-app purchase.
2. **Create the app record** in App Store Connect. The public API exposes `GET` and
   `PATCH` on apps, but no create.
3. Submit for review.

Once the app record exists, the three in-app purchase products *can* be created through
the API (`POST /v2/inAppPurchases`).

## Sequence

1. Add `com.apple.security.network.client` to entitlements.
2. Add `Debug-MAS` / `Release-MAS` configurations with the `MAS` compilation condition.
3. Add `TipProduct`, `TipJarStore`, `TipJarViewController`, `SponsorsViewController`.
4. Add the Support segment to the storyboard and the `.support` case to
   `PreferencesWindowController`.
5. Add English `Localizable.strings` entries.
6. Add the `HiddenBarTests` target, `TipJar.storekit`, and the test cases above.
7. Register bundle IDs and App Store provisioning profiles (writes to the Apple account —
   do only after the App Store name is settled, since bundle IDs are permanent).
8. Extend the release pipeline with a Mac App Store export path.
