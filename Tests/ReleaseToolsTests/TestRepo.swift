// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
//  Created by Sam Deane on 08/10/2025.
//  Copyright © 2025 Elegant Chaos Limited. All rights reserved.
// -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

import Foundation
import Runner
import Testing

@testable import ReleaseTools

/// Creates an isolated Git repository and captures command transcripts for integration tests.
/// Owns per-repository runners; CLI invocations use the executable built with this test bundle.
final class TestRepo {
  /// The URL of the repository
  let url: URL

  /// Captured command transcript used to improve failing test diagnostics.
  var transcript: String = ""

  /// The git runner configured for this repository
  let git: GitRunner

  /// The runner for executing the rt command
  let rt: Runner

  /// Create a new test repository in a temporary directory
  init(environment: (URL) -> [String: String] = { _ in ProcessInfo.processInfo.environment }) async throws {
    // Each test repository is isolated to keep command tests deterministic.
    let tempURL = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("ReleaseToolsTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: tempURL, withIntermediateDirectories: true)
    self.url = tempURL

    // Clear inherited git environment overrides so the child repo behaves normally.
    var env = ProcessInfo.processInfo.environment
    env.removeValue(forKey: "GIT_DIR")
    env.removeValue(forKey: "GIT_WORK_TREE")
    env.removeValue(forKey: "GIT_INDEX_FILE")
    let gitRunner = GitRunner(environment: env)
    gitRunner.cwd = tempURL
    self.git = gitRunner

    // SwiftPM builds the executable dependency in the test bundle's products directory.
    let rtURL = Bundle(for: TestBundle.self).bundleURL
      .deletingLastPathComponent()
      .appending(path: "rt")
    try #require(FileManager.default.isExecutableFile(atPath: rtURL.path), "Missing current-build executable: \(rtURL.path)")

    let rtRunner = Runner(for: rtURL, environment: environment(tempURL))
    rtRunner.cwd = tempURL
    self.rt = rtRunner

    // Seed the repository with one initial commit so tag and diff commands behave normally.
    try await initGitRepo()
  }

  /// Initialize the git repository with initial commit
  private func initGitRepo() async throws {
    await checkedGit(["init"])
    await checkedGit(["config", "user.name", "Test User"])
    await checkedGit(["config", "user.email", "test@example.com"])
    await checkedGit(["config", "commit.gpgsign", "false"])
    await checkedGit(["config", "tag.gpgSign", "false"])
    try "initial".write(to: url.appendingPathComponent("file.txt"), atomically: true, encoding: .utf8)
    await checkedGit(["add", "."])
    await checkedGit(["commit", "-m", "initial"])
    await checkedGit(["rev-parse", "--verify", "HEAD"])
  }

  /// Create a new commit in the repository
  func commit(message: String = "update") async throws {
    let filename = "file-\(UUID().uuidString).txt"
    let p = url.appendingPathComponent(filename)
    try message.write(to: p, atomically: true, encoding: .utf8)
    await checkedGit(["add", "."])
    await checkedGit(["commit", "-m", message])
  }

  /// Create a git tag at HEAD
  func tag(name: String) async throws {
    await checkedGit(["tag", name])
  }

  /// Returns all tags that point at the current HEAD commit.
  func headTags() async throws -> [String] {
    let result = await checkedGit(["tag", "--points-at", "HEAD"])
    let tags = result.stdout
      .split(separator: "\n")
      .map { String($0) }
    return tags
  }

  /// Asserts that all supplied tags point at the current HEAD commit.
  func expectHeadTagsContains(_ tags: [String], sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let existingTags = try await headTags()
    #expect(tags.allSatisfy(existingTags.contains), "Expected tags \(tags) to be contained in \(existingTags)", sourceLocation: sourceLocation)
  }

  /// Run a git command with GitRunner and capture stdout/stderr/exit code
  @discardableResult
  private func runGit(_ args: [String]) async -> (stdout: String, stderr: String, state: RunState) {
    let session = git.run(args)
    let out = await session.stdout.string
    let err = await session.stderr.string
    let state = await session.waitUntilExit()
    return (out, err, state)
  }

  /// Runs a git command and asserts that it succeeded.
  @discardableResult
  func checkedGit(_ args: [String], sourceLocation: SourceLocation = #_sourceLocation) async -> (stdout: String, stderr: String, state: RunState) {
    let r = await runGit(args)
    transcript += "> git \(args.joined(separator: " "))\n"
    transcript += "\(r.stdout)\n"
    transcript += "\(r.stderr)\n"

    #expect(r.state == .succeeded, Comment(rawValue: "\(transcript)\n\n\(r.stderr)"), sourceLocation: sourceLocation)
    return r
  }

  /// Runs the `rt` command with the given arguments and returns the result.
  @discardableResult
  func runRT(_ args: [String]) async -> (stdout: String, stderr: String, state: RunState) {
    let session = rt.run(args)

    let state = await session.waitUntilExit()
    let out = await session.stdout.string
    let err = await session.stderr.string
    transcript += "> rt \(args.joined(separator: " "))\n"
    transcript += out
    if !err.isEmpty {
      transcript += "STDERR: \(err)\n"
    }

    return (out, err, state)
  }

  /// Runs the `rt` command and asserts that it succeeded.
  @discardableResult
  func checkedRT(_ args: [String], sourceLocation: SourceLocation = #_sourceLocation) async -> (stdout: String, stderr: String, state: RunState) {
    let r = await runRT(args)
    #expect(r.state == .succeeded, Comment(rawValue: "rt command failed:\n\(r.stderr)"), sourceLocation: sourceLocation)
    return r
  }
}

extension TestRepo {
  /// Locates this test target's bundle independently of the process's test host.
  private final class TestBundle: NSObject {}
}
