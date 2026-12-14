# Feature Creep: instructions for AI assistants

- Lab app for iOS experiments. Internal TestFlight only; never submit it for App Review.
- No Mac. Never hand-edit or commit an `.xcodeproj`: change `project.yml` (XcodeGen). The Build workflow on GitHub Actions is the compiler; push and read its log.
- One experiment per folder in `FeatureCreep/Experiments/`, registered in `Experiment.all`. Keep experiments independent of each other.
- Public repo: never commit certificates, profiles, `.p8` keys, passwords or `.env` files. Secrets live only in GitHub Secrets.
- Before adding a capability, check it needs no approval from Apple. Permission prompts need a usage string in `project.yml`.
- Work on `ai/<yyyy-mm-dd>-<short-name>` branches; ask before pushing, merging or running the release workflow.
