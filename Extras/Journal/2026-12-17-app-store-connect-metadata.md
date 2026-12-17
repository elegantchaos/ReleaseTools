# App Store Connect Metadata Planning

While preparing The Stack 1.4 build 143, we used the App Store Connect API to verify that both platform builds finished processing and to inspect the separate TestFlight and App Store localization records. Apple’s API supports editing both fields. The configured key was used for reads during that check.

[TF2: What to Test on Upload](../Work/TF2%20What%20to%20Test%20on%20Upload.md) covers supplying test notes with either upload command. The standalone distribution workflow in [TF1](../Work/TF1%20Post-Upload%20TestFlight%20Automation.md) can reuse it. [MD1: App Store Release Text](../Work/MD1%20App%20Store%20Release%20Text.md) tracks the separate `rt notes` command, and [MD2: App Store Screenshot Refresh](../Work/MD2%20App%20Store%20Screenshot%20Refresh.md) carries the screenshot follow-up.
