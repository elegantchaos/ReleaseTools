# CI2: Release from CI

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** [SG1](SG1%20Signing%20Through%20the%20API%20Key.md)
- **Sources:** [CI Runner Plan](../Documentation/CI%20Runner%20Plan.md), [CI runner and signing planning](../Journal/2026-12-24-ci-runner-planning.md)

## Finish Condition

A manually started GitHub Actions job on a self-hosted runner, with nobody logged in, runs `rt submit` for a private application and its build appears in TestFlight. Credentials come only from GitHub secrets, and nothing sensitive remains on the runner after a successful or failed job. The README describes the workflow and the secrets it needs.

## Notes

The job creates and unlocks a temporary keychain, imports any signing identities, allows `codesign` to use them without a prompt, and deletes the keychain in a step that always runs. It must restore the previous keychain search list.

Run `rt submit` with `--use-api-key-for-signing`, because the runner has no Xcode account. Write the key file to a temporary directory and name it in `API_PRIVATE_KEYS_DIR`, which `rt` searches after the standard locations. The key ID and issuer come from options or `.rt` configuration files. Decide whether `rt` should also read them from the environment.

`archive` requires a version tag at `HEAD`, so the checkout must fetch tags. Decide whether the job creates the tag or runs from an existing one.

Decide whether to provide the workflow as a template here or generate it with ActionBuilder, which already generates the test workflows.
