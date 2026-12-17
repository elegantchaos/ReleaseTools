# MD2: App Store Screenshot Refresh

- **Status:** Proposed
- **Release:** Unassigned
- **Depends on:** [MD1: App Store Release Text](MD1%20App%20Store%20Release%20Text.md) for version and locale selection
- **Sources:** [App Store Connect Metadata Planning](../Journal/2026-12-17-app-store-connect-metadata.md), [Apple’s App Asset Library migration guidance](https://developer.apple.com/documentation/appstoreconnectapi/migrating-to-the-app-asset-library)

## Finish Condition

A user can refresh the App Store screenshots for a selected editable release, platform and locale from an ordered set of local files. The workflow shows the intended placements and replacements before applying them, verifies that Apple processed the new assets, and reads back the final placement order. A failed refresh preserves the existing placements until replacements are ready.

## Notes

Use Apple’s App Asset Library and placements. Start with screenshots and leave preview videos and other assets for later scoping. Decide whether screenshots get their own command or share a command with release text once both workflows are clearer.
