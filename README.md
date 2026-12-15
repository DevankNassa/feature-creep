# Feature Creep

A lab app for trying iOS features. It ships to internal TestFlight only and is
never submitted to the App Store. When an experiment works out, it moves into
its own app.

- Bundle ID: `com.devanknassa.featurecreep`
- App Store Connect name: "Feature Creep by Devank" (the name on the home screen is "Feature Creep")
- SwiftUI, iOS 18+. The Xcode project is generated from [`project.yml`](project.yml) with [XcodeGen](https://github.com/yonaskolb/XcodeGen) and is not committed.

## Layout

```
FeatureCreep/
  App/            app entry, the experiment list, the Experiment type
  Experiments/    one folder per experiment
  Resources/      Info.plist (generated), assets
project.yml       XcodeGen spec
```

## Adding an experiment

1. Make a folder in `FeatureCreep/Experiments/<Name>/`.
2. In it, add `extension Experiment { @MainActor static let <name> = Experiment(id:title:summary:systemImage:) { <View>() } }` and the view. See `ThumbFan/` for an example.
3. Add `.<name>` at the top of `Experiment.all` in `App/Experiment.swift`.
4. If it needs a permission, add the usage string (`NS...UsageDescription`) under `info.properties` in `project.yml`.
5. If it needs a capability (HealthKit, App Groups and so on), add an entitlements file to the target in `project.yml`. The app ID already has every capability that needs no approval from Apple, but the profile must be regenerated after the app ID changes.

## Building

There's no Mac, so GitHub Actions does the building:

- **Build** (`.github/workflows/build.yml`) runs on every push and compiles for the Simulator without signing. Use it as the compiler.
- **iOS release (TestFlight)** (`.github/workflows/ios-release.yml`) runs only when started by hand and uploads a signed build to TestFlight. Setup and secrets: [RELEASE.md](RELEASE.md).

On a Mac: `brew install xcodegen && xcodegen generate && open FeatureCreep.xcodeproj`.
