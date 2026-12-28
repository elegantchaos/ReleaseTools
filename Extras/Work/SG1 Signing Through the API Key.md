# SG1: Signing Through the API Key

- **Status:** Parked
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** a Bookish TestFlight submission on 2026-12-16, where `rt submit` failed at the export when run from an agent's shell

## Finish Condition

When API key signing is explicitly enabled by flag or setting, `rt archive` and `rt export` pass them to `xcodebuild` with `-authenticationKeyPath`, `-authenticationKeyID` and `-authenticationKeyIssuerID`, so `-allowProvisioningUpdates` uses the key instead of the Xcode account. `rt submit` completes from a shell that cannot read the Xcode account's keychain items. By default both commands use the Xcode account, even when upload credentials are configured.

## Notes

The [implementation and archive probes](../Journal/2026-12-28-api-key-signing.md) cover key discovery, provisioning and upload. The [README](../../README.md#app-store-connect-signing) describes permissions and local signing requirements.

[Bookish build 294](../Journal/2026-12-28-api-key-signing.md#bookish-export-check) archived on both platforms. Apple denied cloud signing at export with error 7495. Retry both exports with a key authorised for cloud distribution before the next authorised submission. Locked-keychain archive behaviour remains unverified.

[Draft PR #25](https://github.com/elegantchaos/ReleaseTools/pull/25) remains parked pending a review of the key's permissions. To resume, run the branch executable's `export --platform macOS --use-api-key-for-signing` and `export --platform iOS --use-api-key-for-signing` from Bookish's `.worktrees/signing-probe-294` checkout with the authorised credentials. Neither command uploads.
