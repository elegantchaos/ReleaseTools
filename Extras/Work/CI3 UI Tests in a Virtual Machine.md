# CI3: UI Tests in a Virtual Machine

- **Status:** Parked
- **Release:** Later
- **Depends on:** [CI1](CI1%20Runner%20Without%20a%20Login%20Session.md)
- **Sources:** [CI Runner Plan](../Documentation/CI%20Runner%20Plan.md), [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

A job on a runner with nobody logged in clones a macOS virtual machine, runs a Mac UI test in it, collects the result bundle and deletes the clone, including after a failure. The setup is documented.

## Notes

Parked because no current job runs UI tests. Resume when an application needs them in CI. GitHub's hosted macOS runners are the simpler choice for occasional use.

Start by proving that a LaunchDaemon job can start a Tart virtual machine at all, since the host's keychain requirement is the most likely obstacle. Then check memory use: allow about 8 GB for a guest running Xcode, and run only one on a 16 GB machine.

Give this work its own runner label so that other jobs do not wait for it. Do not store secrets in the image, because Tart's published images use well-known credentials.
