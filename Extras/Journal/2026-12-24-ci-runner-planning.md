# CI Runner and Signing Planning

Sam wants a self-hosted Mac runner that does not depend on a logged-in desktop, and that could later build a private application and upload it to App Store Connect with `rt`. The [CI Runner Plan](../Documentation/CI%20Runner%20Plan.md) holds the design. No code or runner configuration changed.

## Direction

Automatic signing is preferred. Manual signing is acceptable only if profile management is fully automated, because looking after profiles by hand was painful in the past. [SG1](../Work/SG1%20Signing%20Through%20the%20API%20Key.md) therefore comes first, and [SG2](../Work/SG2%20Automated%20Profile%20Management.md) is parked as a fallback.

## Findings

- The build, analyse and `swift test` jobs examined on the current runner disable code signing, and none runs UI tests. They should not need a desktop session. This has not been tested from a LaunchDaemon.
- `rt archive` and `rt export` use automatic signing with `-allowProvisioningUpdates` but do not pass the API key to `xcodebuild`. A runner with no Xcode account cannot sign with them until SG1 is done.
- Several developers report that cloud-managed distribution signing through an API key needs the Admin role. Apple's documentation was not found to confirm this.

## Open Questions

- Does a distribution certificate in the job's keychain avoid cloud signing, and so allow a less powerful key?
- Which key role is needed to create profiles through the API?
- Do iOS simulator tests work from a LaunchDaemon?

New items: [CI1](../Work/CI1%20Runner%20Without%20a%20Login%20Session.md), [CI2](../Work/CI2%20Release%20from%20CI.md), [CI3](../Work/CI3%20UI%20Tests%20in%20a%20Virtual%20Machine.md) and SG2.

## Follow-Up, 2026-12-28

[API key signing](2026-12-28-api-key-signing.md) is now an opt-in mode in `rt`. Apple refused the tested key access to cloud-managed distribution certificates, so SG1 is parked until an authorised key is available. The plan, CI2 and SG2 now reflect this. The question about using a stored distribution certificate with a lesser key is still open.
