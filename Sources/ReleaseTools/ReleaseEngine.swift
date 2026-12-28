// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 24/02/2020.
//  Copyright © 2020 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import ArgumentParser
import Files
import Foundation
import Runner

/// Resolves layered release settings and owns the repository's Git runner and output paths.
/// Commands use it to read configuration, validate archives, and report progress.
final class ReleaseEngine {
  /// Whether subprocess output is displayed.
  var showOutput: Bool

  /// Whether subprocess command lines are displayed.
  var showCommands: Bool

  /// Whether additional diagnostic messages are displayed.
  var verbose: Bool

  /// Locations used to discover release configuration.
  let configPaths: RTConfigPaths

  /// Reads settings for the selected scheme and platform.
  var configReader: RTConfigReader

  /// The selected release platform.
  var platform: String = ""

  /// The selected Xcode scheme.
  var scheme: String = ""

  /// The App Store Connect API key identifier.
  private(set) var apiKey = ""

  /// The App Store Connect API issuer identifier.
  private(set) var apiIssuer = ""

  /// The file selected once for provisioning and upload.
  private(set) var apiKeyURL: URL?

  /// The package name inferred from the repository directory.
  var package: String = ""

  /// The selected Xcode workspace path.
  var workspace: String = ""

  /// Executes Git commands in the release repository.
  let git: GitRunner

  /// The repository directory containing release inputs and outputs.
  let rootURL: URL

  /// Resolves repository configuration and command options, validating required scheme and authentication settings.
  init(
    root rootURL: URL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath),
    options: CommonOptions,
    scheme: SchemeOption? = nil,
    authentication: Authentication? = nil,
    platform: PlatformOption? = nil,
    setDefaultPlatform: Bool = true
  ) async throws {
    let git = GitRunner()
    git.cwd = rootURL
    self.git = git

    self.rootURL = rootURL
    self.configPaths = RTConfigPaths(
      rootURL: rootURL,
      homeURL: FileManager.default.homeDirectoryForCurrentUser
    )
    showOutput = options.showOutput
    showCommands = options.showCommands
    verbose = options.verbose
    package = rootURL.lastPathComponent
    if let platform = platform {
      self.platform = platform.platform ?? (setDefaultPlatform ? "macOS" : "")
    }

    configReader = try await RTConfigReader(paths: configPaths, scheme: nil, platform: self.platform)

    // Commands that resolve schemes need a workspace before layered config can be finalized.
    if scheme != nil {
      if let workspace = options.workspace ?? defaultWorkspace {
        self.workspace = workspace
      } else {
        throw Error.missingWorkspace
      }
    }

    if scheme != nil {
      if let scheme = scheme?.scheme ?? defaultScheme {
        self.scheme = scheme
      } else {
        throw Error.noDefaultScheme(self.platform)
      }
    }

    configReader = try await RTConfigReader(
      paths: configPaths,
      scheme: self.scheme,
      platform: self.platform
    )

    guard let authentication else { return }
    let settings = configReader.settings
    let credentials: CredentialOptions
    let signWithKey: Bool
    switch authentication {
      case .required(let options):
        credentials = options
        signWithKey = false
      case .provisioning(let signing), .submission(let signing):
        signWithKey = signing.useApiKeyForSigning ?? settings.useApiKeyForSigning ?? false
        if case .provisioning = authentication, !signWithKey { return }
        credentials = signing.credentials
    }

    apiKey = credentials.key ?? settings.apiKey ?? ""
    apiIssuer = credentials.issuer ?? settings.apiIssuer ?? ""
    guard !apiKey.isEmpty, !apiIssuer.isEmpty else { throw Error.apiKeyAndIssuer }
    if signWithKey {
      apiKeyURL = try configPaths.privateKeyURL(id: apiKey)
    }
  }

  /// Uses the Xcode account unless API key signing was explicitly enabled.
  var provisioningArguments: [String] {
    var arguments = ["-allowProvisioningUpdates"]
    if let apiKeyURL {
      arguments += [
        "-authenticationKeyPath", apiKeyURL.path,
        "-authenticationKeyID", apiKey,
        "-authenticationKeyIssuerID", apiIssuer,
      ]
    }
    return arguments
  }

  /// The compressed exported application.
  var exportedZipURL: URL { exportURL.appending(path: "exported.zip") }

  /// The generated archive export options.
  var exportOptionsURL: URL { return buildURL.appendingPathComponent("options.plist") }

  /// The generated change log.
  var changesURL: URL { return buildURL.appendingPathComponent("changes.txt") }

  /// The notarization submission receipt.
  var notarizingReceiptURL: URL { return exportURL.appendingPathComponent("receipt.xml") }

  /// The structured App Store Connect upload response.
  var uploadingReceiptURL: URL { return uploadURL.appendingPathComponent("receipt.json") }

  /// The upload tool's diagnostic transcript.
  var uploadingErrorsURL: URL { return uploadURL.appendingPathComponent("errors.log") }

  /// The platform-specific release output directory.
  var buildURL: URL { return rootURL.appendingPathComponents([".build", platform]) }

  /// The Xcode archive selected for release.
  var archiveURL: URL { return buildURL.appendingPathComponent("archive.xcarchive") }

  /// The exported application and supporting release files.
  var exportURL: URL { return buildURL.appendingPathComponent("export") }

  /// The upload response and diagnostic output directory.
  var uploadURL: URL { return buildURL.appendingPathComponent("upload") }

  /// The application with notarization tickets stapled to it.
  var stapledURL: URL { return buildURL.appendingPathComponent("stapled") }

  /// The first workspace found at the repository root when one was not passed explicitly.
  var defaultWorkspace: String? {
    let url = rootURL
    if let contents = try? FileManager.default.contentsOfDirectory(
      at: url, includingPropertiesForKeys: [],
      options: [.skipsPackageDescendants, .skipsSubdirectoryDescendants, .skipsHiddenFiles])
    {
      for item in contents {
        if item.pathExtension == "xcworkspace" {
          return item.lastPathComponent
        }
      }
    }
    return nil
  }

  /// Loads and validates the archive at the configured archive path.
  func requireArchive() throws -> XcodeArchive {
    try XcodeArchive(url: archiveURL)
  }

  /// Returns the exported application path for an archive.
  func exportedAppURL(for archive: XcodeArchive) -> URL {
    exportURL.appending(path: archive.name)
  }

  /// Returns the exported package path for an archive.
  func exportedPackageURL(for archive: XcodeArchive) -> URL {
    exportURL.appending(path: archive.shortName).appendingPathExtension(platform == "macOS" ? "pkg" : "ipa")
  }

  /// Returns the git tag assigned to an uploaded archive.
  func versionTag(for archive: XcodeArchive) -> String {
    "v\(archive.version)-\(archive.build)-\(platform)"
  }

  /// Effective release settings after layered config resolution.
  func getSettings() -> BasicSettings {
    configReader.settings
  }

  /// If no scheme is supplied, we'll try to guess one based on the workspace.
  var defaultScheme: String? {
    if let value = configReader.defaultScheme {
      return value
    }

    if let ws = defaultWorkspace {
      let url = URL(fileURLWithPath: ws)
      let name = url.deletingPathExtension().lastPathComponent
      log("No scheme supplied - guessing at “\(name)”.")
      return name
    }

    return nil
  }

  /// Emits user-visible progress output.
  func log(_ message: String) {
    print(message)
  }

  /// Emits verbose output when requested by the caller.
  func verbose(_ message: String) {
    if verbose {
      print(message)
    }
  }
}

extension ReleaseEngine {
  /// Determines when the command needs credentials and whether Xcode may use them.
  enum Authentication {
    /// Archive or export needs credentials only for API key provisioning.
    case provisioning(SigningOptions)

    /// Submission always needs upload credentials and can reuse them for signing.
    case submission(SigningOptions)

    /// A service request requires credentials without invoking Xcode.
    case required(CredentialOptions)
  }

  /// Common release workflow failures surfaced by the engine.
  enum Error: Swift.Error, LocalizedError, Sendable, Equatable {
    /// A command needed a workspace and no workspace could be inferred.
    case missingWorkspace

    /// The command requires both an API key ID and an issuer.
    case apiKeyAndIssuer

    /// A command needed a scheme and no default was configured.
    case noDefaultScheme(String)

    /// A release tag could not be created.
    case taggingFailed

    /// HEAD does not have a version tag.
    case noVersionTagAtHEAD

    /// A version tag already exists at HEAD.
    case versionTagAlreadyExists(BuildInfo)

    /// A supplied build number cannot be parsed as a positive integer.
    case invalidExplicitBuild(String)

    /// Reading the HEAD commit failed.
    case gettingCommitFailed

    /// Parsing the HEAD commit failed.
    case parsingCommitFailed

    /// Writing generated build configuration failed.
    case writingConfigFailed(String)

    /// Listing release tags failed.
    case gettingBuildFailed

    /// Updating git's index for generated configuration failed.
    case updatingIndexFailed

    /// A user-facing description of the release workflow failure.
    var errorDescription: String? {
      switch self {
        case .gettingBuildFailed: return "Failed to get the build number from git."
        case .updatingIndexFailed: return "Failed to tell git to ignore the config file."
        case .missingWorkspace:
          return "The workspace was not specified, and could not be inferred."
        case .taggingFailed:
          return "Tagging failed."
        case .apiKeyAndIssuer:
          return """
            You need to supply both --api-key and --api-issuer together.
            Either supply both values on the command line, or set default values in
            the .rt/config.json file:

            {
              "settings": {
                "apiKey": "key-here",
                "apiIssuer": "issuer-here"
              }
            }

            Store AuthKey_<ID>.p8 in one of the private key directories listed in the README.
            See https://appstoreconnect.apple.com/access/api to generate a key.
            """
        case .noDefaultScheme(let platform):
          return """
            No scheme specified for \(platform).
            Either supply a value with --scheme <scheme>, or set a default value using \(CommandLine.name) set scheme <scheme> --platform \(platform)."
            """
        case .noVersionTagAtHEAD:
          return """
            No version tag found at HEAD.
            Please create a version tag before archiving using:
              \(CommandLine.name) tag --explicit-version <version> [--increment-tag]
            """
        case .versionTagAlreadyExists(let info):
          return "A version tag already exists at HEAD: v\(info.version)-\(info.build)."
        case .invalidExplicitBuild(let value):
          return "Invalid explicit build number: \(value). Must be a positive integer."
        case .gettingCommitFailed:
          return "Failed to get the commit from git."
        case .parsingCommitFailed:
          return "Failed to parse the commit information from git."
        case .writingConfigFailed(let message):
          return "Failed to write the config file.\n\n\(message)"
      }
    }
  }
}
