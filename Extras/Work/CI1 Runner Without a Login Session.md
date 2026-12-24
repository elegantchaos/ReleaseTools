# CI1: Runner Without a Login Session

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** [CI Runner Plan](../Documentation/CI%20Runner%20Plan.md), [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

A documented setup runs the GitHub Actions runner as a LaunchDaemon under a non-administrator account. After a restart with nobody logged in, the runner comes online and the existing build, analyse and `swift test` jobs pass. The setup includes a plist template and the steps to install it, check it and return to the LaunchAgent.

## Notes

Base the plist on the runner's own template and start it through `runsvc.sh`, as [GitHub requires](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/configure-the-application?platform=mac) for a customised service. Remove the LaunchAgent before starting the daemon, so two copies never use the same registration.

Keep the login session available until the jobs have passed from the daemon. Check for other software on the machine that starts at login, such as Docker Desktop, because it will stop starting by itself.

The runner updates itself. Check that an update restarts correctly under the daemon.

If the disk is encrypted with FileVault, a restart waits for a password before anything runs. macOS 26 and later can unlock it over SSH with a password, as described in `man apple_ssh_and_filevault`. Test that before relying on it.
