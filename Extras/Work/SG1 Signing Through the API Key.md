# SG1: Signing Through the API Key

- **Status:** Started
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** a Bookish TestFlight submission on 2026-12-16, where `rt submit` failed at the export when run from an agent's shell

## Finish Condition

When an App Store Connect API key and issuer are configured, `rt archive` and `rt export` pass them to `xcodebuild` with `-authenticationKeyPath`, `-authenticationKeyID` and `-authenticationKeyIssuerID`, so `-allowProvisioningUpdates` uses the key instead of the Xcode account. `rt submit` completes from a shell that cannot read the Xcode account's keychain items. Without a configured key, both commands behave as they do now.

## Notes

The [implementation and archive probes](../Journal/2026-12-28-api-key-signing.md) cover key discovery, provisioning and upload. The [README](../../README.md#app-store-connect-signing) describes permissions and local signing requirements.

Verify the next authorised Bookish submission from a shell without Xcode account access. Check archive and export separately for access to local signing identities. The original export reported "No Accounts" and missing Mac App and Mac Installer Distribution certificates.
