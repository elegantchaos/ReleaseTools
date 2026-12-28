// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 28/12/2026.
//  Copyright © 2026 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import ArgumentParser

/// Selects how archive and export authenticate Xcode provisioning.
struct SigningOptions: ParsableArguments {
  /// Key and issuer shared by provisioning and submission.
  @OptionGroup var credentials: CredentialOptions

  /// Overrides the configured signing preference for this invocation.
  @Flag(name: .customLong("use-api-key-for-signing"), inversion: .prefixedNo, help: "Use the App Store Connect API key for Xcode provisioning and signing.")
  var useApiKeyForSigning: Bool?
}
