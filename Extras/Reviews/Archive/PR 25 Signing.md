# PR #25 Review of Opt-in API Key Signing

## Outcome

- **F1 fixed.** The regression test reproduced the rejected symlink. Discovery checks the resolved target and returns the original path. Directory links remain excluded.
- **F2 fixed.** SG1 separates the implemented mode from the parked live verification.
- **F3 fixed.** Submission and upload reject missing identifiers before running release tools. Standalone account provisioning remains independent.
- **F4 and F5 fixed.** Configuration tests own key discovery. CLI tests check that an existing export survives a missing key.
- **F6 fixed.** The path resolver documents both responsibilities.
- **F7 fixed in the current files.** The consumer is private. Identifying details have been removed from the records and redacted below. Earlier branch history may retain them.
- **F8 fixed.** Strict lint passed. The local altool help also confirms the documented search order and explicit key file argument.
- **F9 and F10 fixed.** The engine accepts one authentication policy. Signing options include shared credentials, while service commands take the credential group directly. Stub tests confirm both notarization requests carry the configured identifiers. Replacing the legacy notarization service remains outside this change.

Targeted validation passed all 72 tests. The original review follows with private details removed.

Diff review of PR #25 (`feature/cloud-signing`), `a9e1126..e108d70`, reviewed at `e108d70` on 2026-12-28.

## Summary

**Ready after fixes.** The PR meets its intent. `archive`, `export` and `submit` keep Xcode account provisioning by default. Upload still uses the API key. API key provisioning is used only when the flag or the `useApiKeyForSigning` setting enables it, and `--no-use-api-key-for-signing` overrides the setting for one run. Nothing blocks the merge, but three fixes are worth making first:

- Key discovery probably rejects key files that are symlinks, even though altool accepts them (unverified).
- The SG1 work item describes the PR as an unmerged, parked draft, so it becomes wrong as soon as the PR merges.
- A submission with no credentials archives and exports before it fails at upload.

The live permission check for SG1 is parked by intent and is not a merge condition.

## Actions

| ID | Severity | Problem | Action |
| --- | --- | --- | --- |
| F1 | Should fix (unverified) | Symlinked `AuthKey_<ID>.p8` files are probably rejected | Follow symlinks in the regular-file check |
| F2 | Should fix | SG1 notes describe PR #25 as an unmerged draft | Update SG1 for the merged state before merging |
| F3 | Suggestion | Missing upload credentials fail only after archive and export | Require credentials whenever upload needs them |
| F4 | Suggestion | Key search-order unit test sits in the CLI signing suite | Move it to `ConfigTests` |
| F5 | Suggestion | A test comment claims coverage the test doesn't have | Add the assertion or trim the comment |
| F6 | Suggestion | `RTConfigPaths` type comment doesn't mention key discovery | Update the type documentation |
| F7 | Suggestion (unverified) | Public records include private-project paths and a commit hash | Remove them if the consumer is private |
| F8 | Gap | No lint result supplied for the reviewed head | Run `agt format --check` |
| F9 | Later | Credential inputs are spread across three option groups and a Bool | Combine them into one credentials option group |
| F10 | Later | `uploading` names the caller, not the requirement, and the notarization commands don't set it | Rename it and use it in `notarize` and `wait` |

## Findings

### F1: Symlinked key files are probably rejected

**Should fix, unverified.** A user who keeps `AuthKey_<ID>.p8` as a symlink, for example into a secrets store, gets "No readable AuthKey_… found" when API key signing is enabled, although altool finds the same file. The README promises "the first readable file". Running a small Swift probe on a symlink would confirm it. The sandbox blocked that probe during this review.

- **Where:** `Sources/ReleaseTools/Configuration/RTConfigPaths.swift:73-76`, `RTConfigPaths.privateKeyURL(id:)`.
- **Cause:** `isReadableFile(atPath:)` follows symlinks, but `URLResourceValues.isRegularFile` describes the item at the URL itself. Apple documents `isRegularFileKey` as "a regular file, as opposed to a directory or a symbolic link", so a symlink reads as `false` and the loop moves on.
- **Fix:** Check the symlink's target, for example with `url.resolvingSymlinksInPath()` before reading `isRegularFile`, or with `FileManager.fileExists(atPath:isDirectory:)` and `!isDirectory`. Either keeps directories named `AuthKey_<ID>.p8` excluded.
- **Done when:** A new `privateKeyURL` test passes: it links `AuthKey_TEST.p8` to a regular file and expects the link to be returned. A link to a directory should still be rejected.

### F2: SG1 notes go stale on merge

**Should fix.** If PR #25 merges with SG1 still parked, which is the stated intent, the work item tells the next reader that the code is on an unmerged draft and that they should run "the branch executable".

- **Where:** `Extras/Work/SG1 Signing Through the API Key.md:18`. Line 10 has a related wording problem: "pass them to `xcodebuild`" no longer has an antecedent, because the edit removed "API key and issuer".
- **Fix:** In this PR, change the notes to say that opt-in API key signing shipped in #25 and that only the live export check with an authorised key remains. Point the resume steps at a released or `main` build of `rt`. Keep Status as Parked and keep the Release Plan row, as `Extras/Work/README.md` requires. On line 10, replace "them" with "the API key, key ID and issuer".
- **Done when:** SG1 makes no claim that depends on #25 being unmerged, and line 10 reads correctly on its own.

### F3: Missing upload credentials fail late

**Suggestion.** `rt submit` with no key and no issuer passes the engine's check because both are empty. It then archives and exports, and only fails when altool rejects an empty `--apiKey`. This behaviour predates the PR, but the PR now has an explicit `uploading` path where the requirement could be enforced.

- **Where:** `Sources/ReleaseTools/ReleaseEngine.swift:110-122`, the credential block in `ReleaseEngine.init`.
- **Fix:** Throw `Error.apiKeyAndIssuer` when `uploading || signWithKey` and the key is empty, so both paths share one guard. Standalone `upload` benefits as well.
- **Done when:** A CLI test runs `submit` with no credentials and expects failure with no `calls` file, following `SigningTests.missingCredentials`.
- **Related:** F10.

### F4: Key search-order test is in the wrong suite

**Suggestion.** `keySearchOrder` is a direct unit test of `RTConfigPaths`, but it lives in the CLI-level `SigningTests`. `ConfigTests` already tests `RTConfigPaths`, and `swift:testing` asks for each behaviour to be tested close to where it's implemented.

- **Where:** `Tests/ReleaseToolsTests/SigningTests.swift:129-141`, `SigningTests.keySearchOrder()`.
- **Fix:** Move it to `ConfigTests`, along with the F1 regression test.

### F5: Missing-key test claims an untested behaviour

**Suggestion.** The comment says the test proves that commands fail "before … replacing an existing export", but the test never creates an export.

- **Where:** `Tests/ReleaseToolsTests/SigningTests.swift:70-78`, `SigningTests.missingKey(command:)`.
- **Fix:** Either create `.build/macOS/export` before the run and expect it to survive, or cut the comment down to what is asserted.

### F6: `RTConfigPaths` documentation is incomplete

**Suggestion.** The type now also finds App Store Connect key files, but its comment still says it only resolves configuration file locations. `baseline:standards` requires type comments to state their concrete responsibilities.

- **Where:** `Sources/ReleaseTools/Configuration/RTConfigPaths.swift:8`.
- **Fix:** Extend the comment to cover key discovery, and say that it uses the same root, home and environment snapshot.

### F7: Private-project details in public records

**Suggestion, unverified.** The repository already names the consumer, but the journal and SG1 also give its commit hash and a local worktree path. If the consumer is private, `shared-code.md` rules those details out of public records. Its visibility was not checked.

- **Where:** `Extras/Journal/2026-12-28-api-key-signing.md:11` (private revision redacted) and `Extras/Work/SG1 Signing Through the API Key.md:18` (private path redacted).
- **Fix:** If the consumer is private, replace them with neutral wording such as "a tagged build of an app project" and "an isolated checkout". F2 rewrites the SG1 line anyway.

## Codebase Effect

### Made Obsolete

**No action needed.** The PR replaces the old single-directory missing-key text. One item in the 2026-10-21 full review, which recommended removing an unused `apiKeyURL`, no longer applies to this new field, which is used.

### Simplification Now Possible

**Recommended actions:** F9, as a later opportunity. Combine `ApiKeyOption`, `ApiIssuerOption` and `SigningOptions` into one credentials option group, and let `ReleaseEngine.init` take that one value instead of three optional groups plus `uploading`. Done when each of `archive`, `export`, `submit` and `upload` declares one credentials group, and the engine resolves credentials from that group alone.

Authentication is now spread across three option groups, a settings field and a mode Bool (`ReleaseEngine.swift:58-66`). The 2026-10-21 full review already counted authentication as a repeated concept, and this PR adds to that spread.

### Duplication

**No duplication found that needs action.** One of our other projects, a private one, reads a key from a single hard-coded directory. Its contract is narrower, so it doesn't justify a shared package.

### Design Clarity

**Recommended actions:** F10, as a later opportunity. Rename `uploading:` to describe the requirement, for example `requiresCredentials:`, and pass it from `NotarizeCommand` and `WaitForNotarizationCommand`.

Both notarization commands still send empty `--apiKey` and `--apiIssuer` values (`NotarizeCommand.swift:32-56`, `WaitForNotarizationCommand.swift:38-41`, `:109-110`). The 2026-10-21 full review already recorded this as its F8. This PR doesn't cause it, but the new flag shrinks that fix to wiring. Schedule it with the notarytool migration from the same review, because the current altool notarization interface is retired anyway. Done when notarization calls built from configured credentials carry non-empty key and issuer arguments, shown by a stub-tool test.

## Not Checked

- **F1 behaviour:** the symlink probe could not run because the sandbox and permission mode denied it. Its verification is listed under F1.
- **F8, lint:** no `agt format --check` result was supplied for `1218ded` or `e108d70`. Done when `agt format --check` passes at the merge head.
- **altool search order and `--p8-file-path`:** these weren't checked against a local `xcrun altool --help`. The code follows the order the journal records, and default submissions don't depend on it. In the code, `API_PRIVATE_KEYS_DIR` is searched last. If altool searches it earlier, standalone uploads could pick a different file from the one Xcode uses. Submissions are unaffected, because they pass the path explicitly.
- **Live cloud signing with an authorised key, and archiving with a locked keychain:** both parked under SG1 by intent. Not merge conditions.
- **Full validation:** not run. The merge workflow owns it.
- **Consumer visibility:** not checked (see F7).

## Review Record

- **Base and scope:** `a9e1126..e108d70`, 16 files: commands, configuration, options, `ReleaseEngine`, tests, README, the journal, SG1 and the Release Plan. Surrounding consumers read in full: `NotarizeCommand`, `WaitForNotarizationCommand`, `SubmitCommand`, `UploadCommand`, `ApiKeyOption`, `RTConfigPaths`, `RTConfigReader`, `ReleaseEngine`, `UploadCommandTests`, and the `RTConfigPaths` and settings tests in `ConfigTests`.
- **Guidance read:** `AGENTS.md`, `COMMON.md`, and all three decision records. No deviations from the decisions were found. The new error type follows "Error Type Ownership", and `SigningOptions` sits in `Options/` as "Source Tree Organisation" requires.
- **Skills read in full:** `baseline:standards` (all references), `baseline:review` (including `cross-project.md`), `baseline:records`, `baseline:git` (all references), `swift:language`, `swift:testing`, `swift:concurrency`, `swift:validation`, `swift:swiftui`, `swift:swiftdata` and `swift:swiftui-trace`, each with all references. The SwiftUI and SwiftData checklists don't apply, because the PR has no UI or persistence code.
- **Validation inspected:** you reported that targeted and change-scoped validation passed at `1218ded`. `git diff --stat 1218ded e108d70` confirms that the last commit touches only `Extras/Journal`, so that result still covers the code. No live upload was performed.
- **Checks run during review:**
  - git log and diff for the range.
  - A repository search for credential consumers (`apiKey`, `apiIssuer`, `getSettings`, `uploading:`, `signing:`).
  - A search across local projects for `AuthKey_`, `authenticationKeyPath` and `API_PRIVATE_KEYS_DIR`.
  - A documentation search for stale key-location and notarization references.
  - The symlink probe was attempted and blocked.
