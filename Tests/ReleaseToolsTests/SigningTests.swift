// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 28/12/2026.
//  Copyright © 2026 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import Foundation
import Testing

@testable import ReleaseTools

/// Exercises the release CLI with local stand-ins for Apple's tools.
struct SigningTests {
  /// Upload always uses the key, but provisioning needs a flag or a setting.
  @Test(arguments: [
    (false, [String](), false),
    (false, ["--use-api-key-for-signing"], true),
    (true, [], true),
    (true, ["--no-use-api-key-for-signing"], false),
  ])
  func submit(configured: Bool, flags: [String], signsWithKey: Bool) async throws {
    let repo = try await repository()
    defer { try? FileManager.default.removeItem(at: repo.url) }
    let key = repo.url.appending(path: "private_keys/AuthKey_TEST.p8")
    if signsWithKey {
      try FileManager.default.createDirectory(at: key.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data().write(to: key)
    }
    try createArchive(in: repo)
    if configured {
      let local = repo.url.appending(path: ".rt/local")
      try FileManager.default.createDirectory(at: local, withIntermediateDirectories: true)
      try #"{"settings":{"useApiKeyForSigning":true}}"#.write(to: local.appending(path: "config.json"), atomically: true, encoding: .utf8)
    }
    await repo.checkedRT(["submit"] + flags)
    let calls = try String(contentsOf: repo.url.appending(path: "calls"), encoding: .utf8).split(separator: "\n")
    try #require(calls.count == 3)
    #expect(calls[0].contains(" archive "))
    #expect(calls[1].contains("-exportArchive"))
    let expectedPath = key.resolvingSymlinksInPath().path
    for call in calls.prefix(2) {
      #expect(call.contains("-allowProvisioningUpdates"))
      if !signsWithKey {
        #expect(call.contains("-authenticationKey") == false)
        continue
      }
      #expect(try keyPath(in: call, after: "-authenticationKeyPath") == expectedPath)
      #expect(call.contains("-authenticationKeyID TEST"))
      #expect(call.contains("-authenticationKeyIssuerID ISSUER"))
    }
    #expect(calls[2].contains("--apiKey TEST"))
    #expect(calls[2].contains("--apiIssuer ISSUER"))
    if !signsWithKey {
      #expect(calls[2].contains("--p8-file-path") == false)
    } else {
      #expect(try keyPath(in: calls[2], after: "--p8-file-path") == expectedPath)
    }
  }

  /// Compares canonical paths across the system temporary directory symlink.
  private func keyPath(in call: Substring, after option: String) throws -> String {
    let arguments = call.split(separator: " ")
    let index = try #require(arguments.firstIndex(of: Substring(option)))
    let path = try #require(arguments.dropFirst(index + 1).first)
    return URL(filePath: String(path)).resolvingSymlinksInPath().path
  }

  /// Missing overrides fail before launching Xcode or replacing an existing export.
  @Test(arguments: ["archive", "export", "submit"]) func missingKey(command: String) async throws {
    let repo = try await repository()
    defer { try? FileManager.default.removeItem(at: repo.url) }
    let export = repo.url.appending(path: ".build/macOS/export")
    try FileManager.default.createDirectory(at: export, withIntermediateDirectories: true)
    let existing = export.appending(path: "existing.pkg")
    try Data().write(to: existing)
    let result = await repo.runRT([command, "--use-api-key-for-signing", "--api-key", "MISSING123"])
    #expect(result.state != .succeeded)
    #expect(result.stderr.contains("AuthKey_MISSING123.p8"))
    #expect(FileManager.default.fileExists(atPath: existing.path))
    #expect(FileManager.default.fileExists(atPath: repo.url.appending(path: "calls").path) == false)
  }

  /// Supplies validated metadata for commands that consume an existing archive.
  private func createArchive(in repo: TestRepo) throws {
    let archive = repo.url.appending(path: ".build/macOS/archive.xcarchive")
    try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
    let properties = ["ApplicationPath": "Applications/Test.app", "CFBundleIdentifier": "test.app", "CFBundleVersion": "42", "CFBundleShortVersionString": "1.2.3", "Team": "TEST"]
    try PropertyListSerialization.data(fromPropertyList: ["ApplicationProperties": properties], format: .xml, options: 0).write(to: archive.appending(path: "Info.plist"))
  }

  /// Isolates tool discovery and project credentials for each invocation.
  private func repository() async throws -> TestRepo {
    let repo = try await TestRepo { root in
      let bin = root.appending(path: "tools")
      var environment = ProcessInfo.processInfo.environment
      environment["PATH"] = bin.path + ":/usr/bin:/bin"
      environment["XDG_CONFIG_HOME"] = bin.path
      environment.removeValue(forKey: "API_PRIVATE_KEYS_DIR")
      return environment
    }
    try await repo.tag(name: "v1.2.3-42")
    let tools = repo.url.appending(path: "tools")
    try FileManager.default.createDirectory(at: tools, withIntermediateDirectories: true)
    for tool in ["xcodebuild", "xcrun", "ditto"] {
      let executable = tools.appending(path: tool)
      let script = """
        #!/bin/sh
        echo "$@" >> calls
        if [ "$2" = "--notarization-info" ]; then
          echo '<plist version="1.0"><dict><key>notarization-info</key><dict><key>Status</key><string>success</string></dict></dict></plist>'
        fi
        """
      try script.write(to: executable, atomically: true, encoding: .utf8)
      try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
    }
    try FileManager.default.createDirectory(at: repo.url.appending(path: "Test.xcworkspace"), withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: repo.url.appending(path: ".rt"), withIntermediateDirectories: true)
    try #"{"defaults":{"scheme":"Test"},"settings":{"apiKey":"TEST","apiIssuer":"ISSUER"}}"#.write(to: repo.url.appending(path: ".rt/config.json"), atomically: true, encoding: .utf8)
    return repo
  }
}

extension SigningTests {
  /// Commands requiring credentials must fail before running any external release tools.
  @Test(arguments: [["archive", "--use-api-key-for-signing"], ["submit"], ["upload"], ["notarize"], ["wait", "--request", "test"]])
  func missingCredentials(arguments: [String]) async throws {
    let repo = try await repository()
    defer { try? FileManager.default.removeItem(at: repo.url) }
    try FileManager.default.removeItem(at: repo.url.appending(path: ".rt/config.json"))
    let result = await repo.runRT(arguments)
    #expect(result.state != .succeeded)
    #expect(result.stderr.contains("both --api-key and --api-issuer"))
    #expect(FileManager.default.fileExists(atPath: repo.url.appending(path: "calls").path) == false)
  }

  /// Standalone commands ignore upload credentials unless signing is enabled.
  @Test func accountProvisioning() async throws {
    let repo = try await repository()
    defer { try? FileManager.default.removeItem(at: repo.url) }
    await repo.checkedRT(["archive"])
    await repo.checkedRT(["export"])
    let calls = try String(contentsOf: repo.url.appending(path: "calls"), encoding: .utf8)
    #expect(calls.split(separator: "\n").count == 2)
    #expect(calls.contains("-authenticationKey") == false)
    #expect(calls.contains("-allowProvisioningUpdates"))
  }

  /// Notarization and polling must both forward the configured credentials.
  @Test(arguments: [["notarize"], ["wait", "--request", "test"]])
  func notarizationCredentials(arguments: [String]) async throws {
    let repo = try await repository()
    defer { try? FileManager.default.removeItem(at: repo.url) }
    try createArchive(in: repo)
    try FileManager.default.createDirectory(at: repo.url.appending(path: ".build/macOS/export"), withIntermediateDirectories: true)
    await repo.checkedRT(arguments)
    let calls = try String(contentsOf: repo.url.appending(path: "calls"), encoding: .utf8)
    let call = try #require(calls.split(separator: "\n").first { $0.hasPrefix("altool ") })
    #expect(call.contains("--apiKey TEST"))
    #expect(call.contains("--apiIssuer ISSUER"))
  }
}
