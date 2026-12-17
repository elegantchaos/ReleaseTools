# MD1: App Store Release Text

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** [TF2: What to Test on Upload](TF2%20What%20to%20Test%20on%20Upload.md) for App Store Connect access
- **Sources:** [App Store Connect Metadata Planning](../Journal/2026-12-17-app-store-connect-metadata.md), [Apple’s App Store Version Localizations API](https://developer.apple.com/documentation/appstoreconnectapi/app-store-version-localizations)

## Finish Condition

`rt notes` writes localized App Store release text to the intended editable app version. It targets the app, platform, marketing version and locale explicitly, so iOS and macOS can use different text for the same release. Support What’s New in the first delivery and establish how to address other editable listing text, such as the App Store description and promotional text.

Accept plain-text input, change only the named fields, and read back the saved values. Report the app, platform, version, locale and fields updated. The command works independently of binary upload and App Review submission.

## Notes

Keep file input and field selection usable in scripts. Confirm which additional text fields belong in the first delivery against Apple’s editability rules.
