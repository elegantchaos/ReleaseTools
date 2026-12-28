# SG1: Signing Through the API Key

- **Status:** Parked
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** a TestFlight submission on 2026-12-16, where `rt submit` failed at the export when run from an agent's shell

## Finish Condition

When API key signing is explicitly enabled by flag or setting, `rt archive` and `rt export` pass the key file path, key ID and issuer ID to `xcodebuild` with `-authenticationKeyPath`, `-authenticationKeyID` and `-authenticationKeyIssuerID`, so `-allowProvisioningUpdates` uses the key instead of the Xcode account. `rt submit` completes from a shell that cannot read the Xcode account's keychain items. By default both commands use the Xcode account, even when upload credentials are configured.

## Notes

The [implementation and archive probes](../Journal/2026-12-28-api-key-signing.md) cover key discovery, provisioning and upload. The [README](../../README.md#app-store-connect-signing) describes permissions and local signing requirements.

[Live checks](../Journal/2026-12-28-api-key-signing.md#export-check) confirmed that the same macOS and iOS archives exported with the Xcode account after Apple denied API key signing with error 7495. [PR #25](https://github.com/elegantchaos/ReleaseTools/pull/25) implements the opt-in mode. The remaining live check is parked pending access to a key authorised for cloud distribution.

With a build of `rt` containing that change, retry `rt export --platform macOS --use-api-key-for-signing` and `rt export --platform iOS --use-api-key-for-signing` against the saved archives. Neither command uploads. Check archive signing with a locked keychain separately before the next authorised submission.
