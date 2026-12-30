# SG2: Automated Profile Management

- **Status:** Parked
- **Release:** Later
- **Depends on:** [SG1](SG1%20Signing%20Through%20the%20API%20Key.md)
- **Sources:** [CI Runner Plan](../Documentation/CI%20Runner%20Plan.md), [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

With manual signing selected, `rt export` finds every bundle ID in the archive, obtains a valid App Store profile for each through the App Store Connect API, installs them and exports with them. Missing, expired or outdated profiles are created or replaced without using the developer portal. Automatic signing remains the default.

## Notes

Parked until SG1's remaining check shows which keys can sign. Resume if cloud signing needs a more powerful key than is acceptable in CI, or if automatic signing proves unreliable there.

Profiles must never need managing by hand. If that cannot be achieved, do not add manual signing.

The [profiles endpoint](https://developer.apple.com/documentation/appstoreconnectapi/post-v1-profiles) creates a profile from a bundle ID and certificates. Check which key role it needs, because the benefit depends on it being less than Admin. A profile also becomes outdated when the app's capabilities or the distribution certificate change.

Export options need `signingStyle` set to `manual` and a `provisioningProfiles` entry for each bundle ID, including extensions. Mac App Store exports also need an installer certificate. Decide how the archive step is signed, since it currently uses automatic development signing.
