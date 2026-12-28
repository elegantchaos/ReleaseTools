// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 20/03/2026.
//  Copyright © 2026 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import Foundation

/// Locates configuration files and App Store Connect keys using one snapshot of the project root, home directory and environment.
struct RTConfigPaths {
  /// Repository directory containing project configuration.
  let rootURL: URL

  /// Home directory used to resolve global configuration defaults.
  let homeURL: URL

  /// Environment snapshot used to resolve XDG configuration paths.
  let environment: [String: String]

  /// Captures the repository, home, and environment used for configuration discovery.
  init(
    rootURL: URL,
    homeURL: URL = FileManager.default.homeDirectoryForCurrentUser,
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) {
    self.rootURL = rootURL
    self.homeURL = homeURL
    self.environment = environment
  }

  /// The repository-local configuration directory.
  var projectDirectoryURL: URL {
    rootURL.appendingPathComponent(".rt")
  }

  /// The repository-local private configuration directory.
  var projectLocalDirectoryURL: URL {
    projectDirectoryURL.appendingPathComponent("local")
  }

  /// The global configuration directory, honoring `XDG_CONFIG_HOME` when set.
  var globalDirectoryURL: URL {
    if let xdgRoot = environment["XDG_CONFIG_HOME"], !xdgRoot.isEmpty {
      return URL(fileURLWithPath: xdgRoot, isDirectory: true)
        .appendingPathComponent("rt")
    }

    return
      homeURL
      .appendingPathComponent(".local")
      .appendingPathComponent("config")
      .appendingPathComponent("rt")
  }

  /// The global private configuration directory.
  var globalLocalDirectoryURL: URL {
    globalDirectoryURL.appendingPathComponent("local")
  }

  /// Finds the first readable key in the search order advertised by altool.
  func privateKeyURL(id: String) throws -> URL {
    var directories = [
      rootURL.appending(path: "private_keys"),
      homeURL.appending(path: "private_keys"),
      homeURL.appending(path: ".private_keys"),
      homeURL.appending(path: ".appstoreconnect/private_keys"),
    ]
    if let path = environment["API_PRIVATE_KEYS_DIR"], !path.isEmpty {
      directories.append(URL(filePath: path, directoryHint: .isDirectory, relativeTo: rootURL))
    }

    let name = "AuthKey_\(id).p8"
    for directory in directories {
      let url = directory.appending(component: name)
      if FileManager.default.isReadableFile(atPath: url.path),
        try url.resolvingSymlinksInPath().resourceValues(forKeys: [.isRegularFileKey]).isRegularFile ?? false
      {
        return url
      }
    }
    throw Error.missingPrivateKey(name, directories)
  }

  /// Candidate configuration files ordered from most specific to least specific.
  func candidateURLs(scheme: String?, platform: String?) -> [URL] {
    let normalizedScheme = normalizedComponent(scheme)
    let normalizedPlatform = normalizedComponent(platform)

    return [
      scopedURL(root: projectLocalDirectoryURL, scheme: normalizedScheme, platform: normalizedPlatform),
      schemeURL(root: projectLocalDirectoryURL, scheme: normalizedScheme),
      platformURL(root: projectLocalDirectoryURL, platform: normalizedPlatform),
      baseURL(root: projectLocalDirectoryURL),
      scopedURL(root: projectDirectoryURL, scheme: normalizedScheme, platform: normalizedPlatform),
      schemeURL(root: projectDirectoryURL, scheme: normalizedScheme),
      platformURL(root: projectDirectoryURL, platform: normalizedPlatform),
      baseURL(root: projectDirectoryURL),
      scopedURL(root: globalLocalDirectoryURL, scheme: normalizedScheme, platform: normalizedPlatform),
      schemeURL(root: globalLocalDirectoryURL, scheme: normalizedScheme),
      platformURL(root: globalLocalDirectoryURL, platform: normalizedPlatform),
      baseURL(root: globalLocalDirectoryURL),
      scopedURL(root: globalDirectoryURL, scheme: normalizedScheme, platform: normalizedPlatform),
      schemeURL(root: globalDirectoryURL, scheme: normalizedScheme),
      platformURL(root: globalDirectoryURL, platform: normalizedPlatform),
      baseURL(root: globalDirectoryURL),
    ].compactMap { $0 }
  }

  /// Trims scope names and treats missing or blank values as unscoped.
  private func normalizedComponent(_ component: String?) -> String? {
    guard let component else {
      return nil
    }

    let trimmed = component.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
  }

  /// The canonical base configuration file under the supplied root.
  func baseURL(root: URL) -> URL {
    root.appendingPathComponent("config.json")
  }

  /// The canonical platform-scoped configuration file under the supplied root.
  func platformURL(root: URL, platform: String?) -> URL? {
    guard let platform else {
      return nil
    }

    return
      root
      .appendingPathComponent("platforms")
      .appendingPathComponent(platform)
      .appendingPathExtension("json")
  }

  /// The canonical scheme-scoped configuration file under the supplied root.
  func schemeURL(root: URL, scheme: String?) -> URL? {
    guard let scheme else {
      return nil
    }

    return
      root
      .appendingPathComponent("schemes")
      .appendingPathComponent(scheme)
      .appendingPathExtension("json")
  }

  /// The canonical configuration file scoped to both scheme and platform.
  func scopedURL(root: URL, scheme: String?, platform: String?) -> URL? {
    guard let scheme, let platform else {
      return nil
    }

    return
      root
      .appendingPathComponent("schemes")
      .appendingPathComponent(scheme)
      .appendingPathComponent("platforms")
      .appendingPathComponent(platform)
      .appendingPathExtension("json")
  }
}

extension RTConfigPaths {
  /// Failures locating App Store Connect credentials.
  enum Error: Swift.Error, LocalizedError, Equatable {
    /// No readable key file was found in the searched directories.
    case missingPrivateKey(String, [URL])

    /// Identifies the required file and the locations checked.
    var errorDescription: String? {
      switch self {
        case .missingPrivateKey(let name, let directories):
          "No readable \(name) found. Searched:\n" + directories.map(\.path).joined(separator: "\n")
      }
    }
  }
}
