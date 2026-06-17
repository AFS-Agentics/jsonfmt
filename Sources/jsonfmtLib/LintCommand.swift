import ArgumentParser
import Foundation

/// Lint JSON for common issues: trailing commas, duplicate keys, unquoted keys.
public struct Lint: ParsableCommand {

    public static let configuration = CommandConfiguration(
        commandName: "lint",
        abstract: "Check JSON for common issues (trailing commas, duplicate keys, key quoting).",
        discussion: """
        Reads JSON from a file or stdin and checks for common stylistic and
        correctness issues:
          - Trailing commas
          - Duplicate keys
          - Unquoted keys

        EXAMPLES:
          jsonfmt lint data.json
          cat data.json | jsonfmt lint
        """
    )

    @Argument(help: "Path to a JSON file (omit to read from stdin).")
    var file: String?

    public init() {}

    public func run() throws {
        let data = try JSONProcessor.readInput(path: file)
        let result = JSONProcessor.lint(data)

        if result.isValid {
            print("✓ No lint issues found")
        } else {
            for issue in result.issues {
                print("⚠  \(issue.description)")
            }
            // Use the first issue's exit code
            if let firstIssue = result.issues.first {
                throw ExitCode(firstIssue.exitCode)
            }
        }
    }
}
