# CI Runner Plan

This plan covers a self-hosted Mac runner that can build, test and release private application repositories with `rt`. The runner should work after a restart without anyone logging in, and releases should not need provisioning profiles to be managed by hand.

## Work

| Stage | Item | Needed for |
| --- | --- | --- |
| 1 | [CI1: Runner Without a Login Session](../Work/CI1%20Runner%20Without%20a%20Login%20Session.md) | Everyday builds and tests |
| 2 | [SG1: Signing Through the API Key](../Work/SG1%20Signing%20Through%20the%20API%20Key.md) | Any release from CI |
| 3 | [CI2: Release from CI](../Work/CI2%20Release%20from%20CI.md) | Uploads to App Store Connect |
| If needed | [SG2: Automated Profile Management](../Work/SG2%20Automated%20Profile%20Management.md) | Releases, if SG1's signing is unsuitable |
| If needed | [CI3: UI Tests in a Virtual Machine](../Work/CI3%20UI%20Tests%20in%20a%20Virtual%20Machine.md) | Mac UI tests |

Stages 1 and 2 are independent. SG1's opt-in mode is in `rt`, but the item is parked until a key authorised for cloud distribution is available. Everything else can wait until there is a use for it.

## Running Without a Login

GitHub's `svc.sh` installs the runner as a LaunchAgent, which only starts when its user logs in. A LaunchDaemon with a `UserName` starts at boot instead, but its jobs have no desktop session and no unlocked login keychain.

| Job | Expected from a LaunchDaemon |
| --- | --- |
| Build, analyse and `swift test` | Works |
| Archive, export and upload | Works with an explicit keychain and an API key |
| Unit tests hosted in a Mac app | Likely to fail |
| Mac UI tests | Fail |
| iOS simulator tests | Uncertain, particularly UI tests |

These are expectations and have not been tested.

## Signing

The preference is to keep `rt`'s automatic signing. Manual signing is acceptable only if `rt` creates and renews the profiles itself.

1. **Automatic signing with the API key (SG1).** With `--use-api-key-for-signing`, `xcodebuild` manages profiles and can use a cloud-managed distribution certificate. In a [live check](../Journal/2026-12-28-api-key-signing.md#export-check), Apple refused the key access to cloud-managed distribution certificates. Admin keys have that access by default, but an Admin key is a powerful credential to give a CI job.
2. **Automatic signing with the API key and a stored distribution certificate.** With an Apple Distribution identity in the job's keychain, the export may not need cloud signing, and a key with fewer permissions may be enough. This needs a trial as part of SG1.
3. **Manual signing with profiles managed by `rt` (SG2).** `rt` creates App Store profiles through the App Store Connect API and exports with them. This is the most work, so it is a fallback.

Automatic signing also creates a development certificate for the archive when the machine has none. Its private key stays on that machine, so [later runs on a fresh machine fail](https://developer.apple.com/forums/thread/764554). A persistent runner avoids this. A throwaway virtual machine would need the identity imported for each run.

App Store distribution profiles do not list devices, so releases do not require the build machine to be a registered device.

## Protecting Release Credentials

All jobs on a runner share a user account. Code run by an ordinary build could leave something behind that reads release credentials later. For that reason:

- Keep certificates and API keys in GitHub secrets, limited to a release environment where the GitHub plan supports it. Do not store them on the runner.
- Use a self-hosted runner for private repositories only.
- Start releases manually or from a release tag, never from a pull request.
- Remove the temporary keychain and key file when the job ends, including after a failure.
- Consider a throwaway virtual machine for releases if this risk becomes a concern.

## Virtual Machines

[Tart](https://tart.run) can run a macOS virtual machine without a window. The guest logs in automatically and has its own desktop, so UI tests can run there while the host stays logged out.

- Since macOS 15, the host needs an [unlocked login keychain](https://github.com/openai/tart/blob/main/docs/faq.md) to start a virtual machine. A LaunchDaemon job has to unlock one itself.
- UI tests can use "Sign to Run Locally" unless the app needs entitlements that require a profile.
- Development signing in a guest is unreliable, because its device ID [may not be accepted](https://developer.apple.com/forums/thread/774941) by the developer portal.
