# SG1: Signing Through the API Key

- **Status:** Parked
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** a TestFlight submission on 2026-12-16, where `rt submit` failed at the export when run from an agent's shell; [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

When API key signing is explicitly enabled by flag or setting, `rt archive` and `rt export` pass the key file path, key ID and issuer ID to `xcodebuild` with `-authenticationKeyPath`, `-authenticationKeyID` and `-authenticationKeyIssuerID`, so `-allowProvisioningUpdates` uses the key instead of the Xcode account. `rt submit` completes from a shell that cannot read the Xcode account's keychain items. By default both commands use the Xcode account, even when upload credentials are configured.

## Notes

The [implementation and archive probes](../Journal/2026-12-28-api-key-signing.md) cover key discovery, provisioning and upload. The [README](../../README.md#app-store-connect-signing) describes permissions and local signing requirements.

[Live checks](../Journal/2026-12-28-api-key-signing.md#export-check) confirmed that the same macOS and iOS archives exported with the Xcode account after Apple denied API key signing with error 7495. [PR #25](https://github.com/elegantchaos/ReleaseTools/pull/25) implements the opt-in mode. The remaining live check is parked pending access to a key authorised for cloud distribution.

With a build of `rt` containing that change, retry `rt export --platform macOS --use-api-key-for-signing` and `rt export --platform iOS --use-api-key-for-signing` against the saved archives. Neither command uploads. Check archive signing with a locked keychain separately before the next authorised submission.

A [CI runner](../Documentation/CI%20Runner%20Plan.md) has no Xcode account, so releases from CI depend on this mode. An Admin key is a powerful credential to give a CI job. Also try an export with a distribution certificate in the keychain and a key with a lesser role, and record which combinations work. If none is acceptable for CI, resume [SG2](SG2%20Automated%20Profile%20Management.md).
