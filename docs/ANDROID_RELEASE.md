# Android CI / Google Play deployment

This repository's existing Flutter game is on `dev`. The automation does not change the game's gameplay, assets, author attribution, or license. Confirm rights to all included artwork, sound, music, fonts and branding before publishing.

## Branch workflow

- Feature branch -> pull request into `dev`: analyzes Dart, runs the game-model regression tests, builds a debug APK and retains it in Actions.
- Merge `dev` into `main` **only after** reviewing and testing the game. At setup, `main` contained only a README.
- Push/merge to `main`: checks run again. If all pass and `PLAY_BUILD_ENABLED=true`, a signed AAB is created. Submission via Fastlane occurs only when `PLAY_RELEASE_ENABLED=true` (which also enables the signed build).
- A manual workflow_dispatch on main is supported for the initial signed AAB without Play credentials.
- Do not put publishing credentials in workflow files or in GitHub issues. Pull request runs have no release job.

## Play prerequisites (one time)

1. In Play Console, confirm the existing game's exact application ID, production access, target API requirements, app signing and upload certificate. If no AAB has ever been uploaded, complete the first manual upload/setup before enabling API publishing.
2. Complete applicable store listing, privacy policy, data safety, app content, ratings, testing and identity requirements; verify any mandatory closed testing.
3. Enable the Google Play Android Developer API in Google Cloud, create a dedicated service account and invite it via Play Console Users and permissions, scoped to this app and the intended track.
4. Use your existing upload keystore if one is registered. Otherwise generate a new upload key; keep an encrypted backup separately. Never put private keys in this public repository.
5. The application ID and Android namespace are fixed at `com.dinorun.manikanta`. Make sure the Play Console app uses that same package. Google Play package names cannot be changed once associated with a published/uploaded app.
6. Verify the API 36 build and 16 KB page-size compatibility, and smoke-test menu, start, jump, pause, resume, retry, audio, scoring, high-score persistence and landscape layout on real devices. CI model tests alone do not prove device compatibility.

## GitHub configuration

Repository → Settings → Secrets and variables → Actions → Variables:

| Variable | Value |
| --- | --- |
| PLAY_RELEASE_ENABLED | false initially; true only to activate automated submissions |
| PLAY_BUILD_ENABLED | false initially; true to build a signed AAB without submitting it |
| PLAY_TRACK | internal for first validation, production when eligible |
| PLAY_VERSION_CODE_BASE | Nonnegative integer base greater than or equal to the greatest previously used Play version code; defaults to 10000 |

Repository → Settings → Environments → create `google-play` → Add environment secrets:

| Secret | Meaning |
| --- | --- |
| ANDROID_KEYSTORE_BASE64 | Base64 encoding of the upload JKS file |
| ANDROID_STORE_PASSWORD | Upload keystore password |
| ANDROID_KEY_ALIAS | Alias in the upload keystore |
| ANDROID_KEY_PASSWORD | Upload private key password |
| PLAY_SERVICE_ACCOUNT_JSON | Raw service-account credentials JSON |

## First upload key and signed AAB (Windows)

In PowerShell, create the key outside the public project. Let keytool prompt for passwords interactively; do not pass real passwords as command-line arguments.

```powershell
New-Item -ItemType Directory -Force "$HOME\android-keys" | Out-Null
Set-Location "$HOME\android-keys"
keytool -genkeypair -v -keystore dino-upload.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias dino-upload
```

Back up the JKS encrypted and record the passwords securely. To add the key to GitHub's secret field, encode it **locally** and copy it into the clipboard:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path .\dino-upload.jks))) | Set-Clipboard
```

Paste into ANDROID_KEYSTORE_BASE64, then clear the clipboard. Set the other three signing secrets using the alias `dino-upload` and your actual passwords. Do not share secrets in chat.

Set PLAY_BUILD_ENABLED=true and PLAY_RELEASE_ENABLED=false. After CI passes and the feature PR is merged into dev and then main, run the workflow on main or push/merge a change to main. Download the signed AAB artifact and upload it in Play Console's chosen testing track. Complete initial account testing and review requirements. Only after app setup is complete, add PLAY_SERVICE_ACCOUNT_JSON, choose PLAY_TRACK, and enable PLAY_RELEASE_ENABLED.

Keep the credentials private and rotate them if exposed. Scope the environment to `main`, protect `main` with required CI checks and pull requests, and allow only trusted maintainers to edit workflows. The release job never receives signing materials from PR builds. Review third-party Actions and consider pinning their commit SHAs.

## Release behavior

- Flutter SDK is pinned to 3.38.0. Java 17, AGP 8.10.1, Gradle 8.11.1 and Kotlin 2.1.21 target Android API 36. These are proposed toolchain changes; confirm via the initial CI run before merging.
- AAB build number is PLAY_VERSION_CODE_BASE + GitHub workflow run number; version name remains from pubspec.yaml. If a failed/retried workflow already uploaded that version code, use a new run (not retry) or adjust the base to exceed all existing codes.
- Release signing uses temporary files, not the debug key. Secrets are not stored in APK/AAB artifacts.
- The workflow uploads a bundle and submits the configured track; Google may require review or additional actions. A successful upload does not guarantee public availability.
- If a submission fails, inspect Actions logs and Play Console. Disable PLAY_RELEASE_ENABLED to pause deployment. For a live rollout, halt it through Play Console if eligible and deploy a corrected higher-version build.
- Commit the generated pubspec.lock after a successful dependency resolution to lock transitive dependencies. Do not merge until tests, Android build and manual gameplay smoke tests pass.

## Links

- https://docs.flutter.dev/deployment/android
- https://developers.google.com/android-publisher/getting_started
- https://docs.fastlane.tools/actions/supply/
- https://support.google.com/googleplay/android-developer/answer/11926878
