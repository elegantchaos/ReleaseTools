# SG1: Signing Through the API Key

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** a Bookish TestFlight submission on 2026-12-16, where `rt submit` failed at the export when run from an agent's shell; [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

When an App Store Connect API key and issuer are configured, `rt archive` and `rt export` pass them to `xcodebuild` with `-authenticationKeyPath`, `-authenticationKeyID` and `-authenticationKeyIssuerID`, so `-allowProvisioningUpdates` uses the key instead of the Xcode account. `rt submit` completes from a shell that cannot read the Xcode account's keychain items. Without a configured key, both commands behave as they do now.

## Notes

`archive` and `export` call `xcodebuild` with `-allowProvisioningUpdates` but no key, so provisioning and cloud-managed distribution signing go through the Xcode account. Its token is in the login keychain, and reading it can need a prompt. From a shell that cannot show one, the export fails with "No Accounts" and missing Mac App and Mac Installer Distribution certificates, while the same command succeeds from a normal terminal. The key is already read from settings for `upload` and `notarize`.

`xcodebuild` needs the key file's path, while `altool` searches for `AuthKey_<ID>.p8` itself. Resolve the path from the same directories `altool` searches, including `~/.private_keys` and `~/.appstoreconnect/private_keys`, and report clearly when no file is found. The missing-key error text names only `~/.appstoreconnect/private_keys`; bring it in line.

Check which key role cloud-managed distribution signing needs (Apple's documentation suggests Admin) and say so in the error or README when signing fails for that reason.

This is also the preferred way to sign releases on a [CI runner](../Documentation/CI%20Runner%20Plan.md), which has no Xcode account. An Admin key is a powerful credential to give a CI job, so also try an export with a distribution certificate in the keychain and a key with a lesser role. Record which combinations work. If none is acceptable for CI, resume [SG2](SG2%20Automated%20Profile%20Management.md).
