# TF2: What to Test on Upload

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** nothing
- **Sources:** [App Store Connect Metadata Planning](../Journal/2026-12-17-app-store-connect-metadata.md), [Apple’s Beta Build Localizations API](https://developer.apple.com/documentation/appstoreconnectapi/beta-build-localizations)

## Finish Condition

Both `rt submit` and `rt upload` accept optional, caller-supplied plain text for TestFlight’s What to Test field and a locale. Use the accepted upload’s app, platform, version and build number to resolve the exact processed build, then create or update its localization and verify the saved text. Cover iOS and macOS builds that share a build number.

Report binary upload, processing and note update separately. If processing or the metadata write fails after Apple accepts the binary, report the accepted build and give the caller a way to retry the notes step without uploading the binary again.

## Notes

A UTF-8 file is a candidate input so a user or agent can draft multiline notes and pass the text through as written. Keep the notes-only operation independent of beta group assignment and review submission so [TF1](TF1%20Post-Upload%20TestFlight%20Automation.md) can reuse it.
