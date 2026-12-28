# API Key Signing

[SG1](../Work/SG1%20Signing%20Through%20the%20API%20Key.md) addresses the Bookish export failure when Xcode cannot read the account token. [Apple's demonstration](https://developer.apple.com/videos/play/wwdc2021/10204/) documents API key authentication for cloud distribution. Xcode 27.3 lists the three authentication arguments alongside provisioning updates. Its altool lists five search locations and accepts an explicit file path. ReleaseTools resolves the file once for the submission.

The key authenticates requests. A separate signing identity signs the code. A minimal Xcode 27.3 project with an ad hoc signing override archived on macOS with an empty team. On iOS the same approach failed because Xcode required a development certificate. We retained project signing settings. Forcing an unsigned archive risks losing entitlements.

The CLI tests substitute local tools and an archive fixture. The remaining check is a real submission from a shell without access to the Xcode account token, including whether the project needs a local signing identity. No release was uploaded.
