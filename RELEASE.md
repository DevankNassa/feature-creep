# Release checklist

## TestFlight from GitHub Actions

`.github/workflows/ios-release.yml` generates the Xcode project with XcodeGen,
builds a signed `.ipa` on a GitHub-hosted Mac and uploads it to App Store
Connect. The repo is public, so the macOS runner minutes are free.

### Done (2026-12-14)
- [x] App ID `com.devanknassa.featurecreep` with every capability that needs
      no approval from Apple.
- [x] App Store Connect app "Feature Creep by Devank" (SKU `featurecreep`).

### One-time setup
The distribution certificate and the App Store Connect API key from Instant
Playlist (`~/ios-signing`) are reused. Only the profile is new.

Developer portal (https://developer.apple.com/account):
- [ ] Profiles → **+** → Distribution *App Store Connect* → app ID
      `com.devanknassa.featurecreep` → the existing Apple Distribution
      certificate → name it `Feature Creep App Store` → download it into
      `~/ios-signing`.

GitHub secrets (run in `~/ios-signing`):
```sh
R=DevankNassa/feature-creep
base64 -w0 dist.p12 | gh secret set IOS_DIST_CERT_P12_BASE64 -R $R
gh secret set IOS_DIST_CERT_PASSWORD -R $R < dist.p12.password
base64 -w0 Feature_Creep_App_Store.mobileprovision | gh secret set IOS_PROFILE_BASE64 -R $R
gh secret set APPSTORE_KEY_ID -R $R            # paste the Key ID
gh secret set APPSTORE_ISSUER_ID -R $R         # paste the Issuer ID
gh secret set APPSTORE_PRIVATE_KEY -R $R < AuthKey_*.p8
```
(Use the profile file name you actually downloaded.)

GitHub settings:
- [ ] Settings → Actions → General → *Approval for running fork pull request
      workflows from contributors* → **Require approval for all outside
      collaborators**.

### Each build
- [ ] `gh workflow run ios-release.yml -R DevankNassa/feature-creep` (the
      workflow file must be on `main`).
- [ ] After processing (about 15–30 min) the build is in App Store Connect →
      TestFlight. Add yourself as an internal tester once; then install from
      the TestFlight app on the iPhone.
- [ ] Bump `MARKETING_VERSION` in `project.yml` for a new version.

`ITSAppUsesNonExemptEncryption` is `false` in the Info.plist, so TestFlight
doesn't ask the export-compliance question.

### When the app ID's capabilities change
Changing capabilities invalidates the profile: Profiles → `Feature Creep App
Store` → Edit → Save → Download, then update `IOS_PROFILE_BASE64`.

### Extensions (widgets, Live Activities, share sheet and so on)
Each extension needs its own app ID (`com.devanknassa.featurecreep.<name>`),
its own profile and per-target signing in `project.yml`. The release workflow
signs from the command line, which only works while there's one target.
