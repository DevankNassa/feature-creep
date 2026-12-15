# Feature Creep: instructions and context for AI assistants

## What this is
A lab app for trying iOS features (Apple Intelligence / Foundation Models, HealthKit, widgets, Siri and so on). It ships to **internal TestFlight only** and is never submitted for App Review. When an experiment works out, it moves into its own app with its own repo and bundle ID; don't ship the lab app.

The only test device is an iPhone 17 (iOS 26, supports Foundation Models). It installs builds from TestFlight and is never paired with a computer, so there's no Xcode debugger and no live device logs. Debug with on-screen output, TestFlight crash reports and TestFlight screenshot feedback.

## Rules
- **No Mac.** Development happens on Linux. Never hand-edit or commit an `.xcodeproj`: change `project.yml` (XcodeGen). There's no local Swift compiler; GitHub Actions is the compiler.
- One experiment per folder in `FeatureCreep/Experiments/<Name>/`, registered at the top of `Experiment.all` in `FeatureCreep/App/Experiment.swift`. Keep experiments independent of each other. See `ThumbFan/` for the pattern (`ThumbFanExperiment.swift` registers it) and `README.md` for the steps.
- **Public repo:** never commit certificates, profiles, `.p8` keys, passwords, IDs from App Store Connect beyond what's already here, or `.env` files. Secrets live only in GitHub Secrets. `.gitignore` blocks the usual signing files.
- Before adding a capability, check it needs no approval from Apple (list below). Every permission prompt needs a usage string (`NS...UsageDescription`) under `info.properties` in `project.yml`, or the app crashes when it asks.
- Work on `ai/<yyyy-mm-dd>-<short-name>` branches. Ask before pushing, merging into `main`, or running the release workflow.

## Identifiers
| What | Value |
|---|---|
| Bundle ID | `com.devanknassa.featurecreep` |
| Team ID | `UK57D99LUD` |
| App Store Connect name | "Feature Creep by Devank" ("Feature Creep" was taken). Home screen name: "Feature Creep" (`CFBundleDisplayName`) |
| SKU | `featurecreep` |
| Provisioning profile | "Feature Creep App Store" (App Store Connect type, expires 2027-10-28) |
| Distribution certificate | Shared with the owner's other apps; expires 2027-10-27 |
| GitHub | https://github.com/DevankNassa/feature-creep (public) |

## Stack
- SwiftUI, iOS 18.0 minimum, Swift 5 language mode (Swift 6 strict concurrency is off on purpose to keep experiments quick). Use `#available(iOS 26, *)` for newer APIs such as Foundation Models.
- Builds use Xcode 27 (the image default, 27.1 as of 2026-12; iOS 27 SDK) on the `xcode-27` GitHub runner. Apple requires the iOS 27 SDK for uploads from April 2027 (ITMS-90725), so don't go back to `macos-26` (Xcode 26.6 = iOS 26.5 SDK). The app still targets iOS 18+, so it runs on the iOS 26 test phone.
- `ITSAppUsesNonExemptEncryption = false`, so TestFlight skips the export-compliance question.
- Version: `MARKETING_VERSION` in `project.yml`. Build number: the release workflow's run number.
- The app icon is a placeholder (orange square, white "FC") at `FeatureCreep/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png`: 1024×1024 PNG, no alpha channel (App Store Connect rejects icons with alpha).

## Building and releasing
- **Build** (`.github/workflows/build.yml`): Simulator build without signing, needs no secrets. Triggers: push, pull request, manual. **Known issue:** pushes haven't been starting it, so start it by hand: `gh workflow run build.yml -R DevankNassa/feature-creep --ref <branch>`, then `gh run watch <id> --exit-status`. Read errors with `gh run view <id> --log-failed`. The T3 Code project has a "Build check (GitHub)" button for this.
- **iOS release (TestFlight)** (`.github/workflows/ios-release.yml`): manual only, from `main`. Generates the project, imports the certificate and profile into a temporary keychain, archives with manual signing, exports an `.ipa`, uploads with `xcrun altool` and an App Store Connect API key (App Manager role). Takes about 3–5 minutes, then 15–30 minutes of processing at Apple before the build shows in TestFlight.
- Secrets (all set): `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`, `IOS_PROFILE_BASE64`, `APPSTORE_KEY_ID`, `APPSTORE_ISSUER_ID`, `APPSTORE_PRIVATE_KEY`. Setup steps: `RELEASE.md`.
- Signing is passed on the `xcodebuild` command line, which applies to every target. That only works while the app is one target (see Extensions).

## Capabilities on the app ID
Switched on (no approval from Apple needed): Access Wi-Fi Information, Accessory Setup Extension, App Attest, App Groups, Apple Pay Payment Processing, Associated Domains, AutoFill Credential Provider, ClassKit, Communication Notifications, Custom Network Protocol, Declared Age Range, Extended Virtual Addressing, Fonts, Game Center, Group Activities, HealthKit, HomeKit, Hotspot, iCloud (with CloudKit), In-App Purchase, Increased Memory Limit, Increased Debugging Memory Limit, Journaling Suggestions, Maps, Matter Allow Setup Payload, Messages Collaboration, Multipath, Network Extensions, NFC Tag Reading, Personal VPN, Push Notifications, Push to Talk, Sensitive Content Analysis, Shared with You, Sign In with Apple, Siri, Time Sensitive Notifications, Wallet, WeatherKit, Wireless Accessory Configuration. App Services: MusicKit, ShazamKit, WeatherKit.

Off on purpose: development-only and Mac-only capabilities (DriverKit, Endpoint Security, System Extension and similar), carrier and EU-only ones (default dialer or messaging app, 5G network slicing and similar), Data Protection (files use the iOS default class).

Need a request to Apple (can take weeks; only when an experiment needs one): Family Controls for distribution, CarPlay, Critical Alerts and similar.

Using a capability in code:
1. Add an entitlements file to the target in `project.yml` (`entitlements: path: ... properties: ...`) with only the keys that experiment needs.
2. If the capability was just switched on in the developer portal, the profile is out of date: regenerate "Feature Creep App Store" (Profiles → Edit → Save → Download) and update the `IOS_PROFILE_BASE64` secret. Otherwise signing fails with a missing entitlement.
3. Some need setup in the portal first: App Groups need a group ID, iCloud needs a container, Apple Pay needs a merchant ID.

## Extensions (widgets, Live Activities, share sheet, keyboard)
Each extension is its own target with its own bundle ID (`com.devanknassa.featurecreep.<name>`), its own app ID in the portal, its own App Store profile and its own secret. Signing then has to move from the `xcodebuild` command line into per-target settings in `project.yml`, and the export options need one profile per bundle ID. Plan this before adding the first extension.

## History
- 2026-12-14: App ID and App Store Connect app created; repo scaffolded (experiment list + Haptics); first Build passed on Xcode 26.6; first TestFlight upload succeeded (build 2; run 1 failed at upload with a 401 because the Issuer ID secret was wrong, since fixed).
- 2026-12-16: Thumb Fan became swipe-anywhere (either hand, direction and spacing settings); see the spec.
- 2026-12-15: Haptics experiment removed (its haptic options now live in Thumb Fan's Settings sheet). Added the "Open Thumb Fan" App Intent and App Shortcut (`App/AppShortcuts.swift`, `App/AppRouter.swift`): it shows under Settings → Action Button → Shortcut → Feature Creep, and opens the app straight to the fan. No extension or new capability needed.
