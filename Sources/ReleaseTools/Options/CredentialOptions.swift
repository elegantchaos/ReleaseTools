// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 28/12/2026.
//  Copyright © 2026 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import ArgumentParser

/// App Store Connect credentials supplied on the command line override individual settings.
struct CredentialOptions: ParsableArguments {
  /// Key ID identifying the private key file.
  @Option(name: .customLong("api-key"), help: "The App Store Connect API key ID.")
  var key: String?

  /// Issuer ID for the team that owns the key.
  @Option(name: .customLong("api-issuer"), help: "The App Store Connect issuer ID.")
  var issuer: String?
}
