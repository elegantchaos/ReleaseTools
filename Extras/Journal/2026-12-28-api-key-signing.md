# API Key Signing

[SG1](../Work/SG1%20Signing%20Through%20the%20API%20Key.md) addresses the Bookish export failure when Xcode cannot read the account token. [Apple's demonstration](https://developer.apple.com/videos/play/wwdc2021/10204/) documents API key authentication for cloud distribution. Xcode 27.3 lists the three authentication arguments alongside provisioning updates. Its altool lists five search locations and accepts an explicit file path. ReleaseTools resolves the file once for the submission.

The key authenticates requests. A separate signing identity signs the code. A minimal Xcode 27.3 project with an ad hoc signing override archived on macOS with an empty team. On iOS the same approach failed because Xcode required a development certificate. We retained project signing settings. Forcing an unsigned archive risks losing entitlements.

The CLI tests substitute local tools and an archive fixture. The remaining check is a real submission from a shell without access to the Xcode account token, including whether the project needs a local signing identity. No release was uploaded.

## Bookish Export Check

Ran the validated ReleaseTools executable from `a1a50cb` in the agent shell against Bookish `v1.0.0-294` (`776fef3d`) in an isolated worktree. Both macOS and iOS archives contained build 294 of Leaves.app, signed with Apple Development. Both passed `codesign --verify --deep --strict`. The keychain state was left alone, so this does not establish that archiving works with a locked keychain.

Both App Store Connect exports returned exit 70. Apple's distribution logs reported `FORBIDDEN_ERROR` (7495) for access to cloud-managed distribution certificates. Xcode also found no usable local Mac App Distribution, Mac Installer Distribution or iOS Distribution identity. No upload was attempted. Retry export from the existing archives with an authorised key before trying another submission.

## Paused Pending Key Review

Sam chose to keep using the released signing flow with the keychain unlocked. The draft branch automatically uses configured upload credentials for provisioning, so it stays separate until the signing permissions have been checked.

## Signing Becomes Opt-In

The draft now keeps Xcode account provisioning by default even with upload credentials configured. Enable API key signing with `--use-api-key-for-signing` or `settings.useApiKeyForSigning`. The negative flag overrides a saved preference. CLI tests cover both opt-ins, the override and default upload behaviour. The live cloud signing permission check remains parked.

## Default Export Check

The validated `rt` at `1218ded` exported both saved Bookish archives from the agent shell with no signing override. The command trace showed `-allowProvisioningUpdates` without any `-authenticationKey` arguments. Both exports succeeded using Cloud Managed Apple Distribution certificates. This confirms that Xcode account authentication worked in this session. Keychain state was unchanged.

Both archives remained at build 294. Xcode enabled `manageAppVersionAndBuildNumber` and reported build 295 for both exports. The iOS package also contained 295 in its app plist. Both export destinations were local and nothing was uploaded.
