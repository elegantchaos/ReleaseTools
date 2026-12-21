# RV1 — Submit Builds for App Review

- **Status** Proposed
- **Release** Unassigned
- **Depends on** An App Store Connect API key with submission access and an existing processed build for each requested platform.
- **Sources** [App Store Connect App Review Submission Planning](../Journal/2026-12-18-app-review-submission.md), [Apple’s App Review submission workflow](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app)

## Finish Condition

`rt review` uses App Store Connect to submit an already uploaded build for App Review. It resolves the app, platform, marketing version, and build number explicitly and verifies that the build has finished processing before associating it with the selected version. It supports Manual Release and reads back the saved release setting before submitting each requested platform.

Verify the resulting submission state for each platform and report the app, version, build, release setting, and review state. A retry after partial success reports an existing matching submission and can finish the remaining platform without creating a duplicate. Report missing metadata or a conflicting active submission with the affected platform and the action needed.

## Notes

Keep this separate from `rt submit`, which archives, exports, and uploads a build. Publishing an approved version remains a separate operation. The first use case is App Review for iOS and macOS with Manual Release on both.
