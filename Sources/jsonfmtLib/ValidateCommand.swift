import ArgumentParser
import Foundation

/// Validate JSON and report detailed error information.
public struct Validate: ParsableCommand {

    public static let configuration = CommandConfiguration(
        commandName: "validate",
        abstract: "Validate JSON and report line/column of errors.",
        discussion: """
        Reads JSON from a file or stdin and validates it. Reports detailed
        error information including line and column numbers when validation fails.

        EXAMPLES:
          jsonfmt validate data.json
          cat data.json | jsonfmt validate
          echo '{"valid": true}' | jsonfmt validate
        """
    )

    @Argument(help: "Path to a JSON file (omit to read from stdin).")
    var file: String?

    public init() {}

    public func run() throws {
        let data = try JSONProcessor.readInput(path: file)
        let result = JSONProcessor.validate(data)

        switch result {
        case .success:
            print("✓ JSON is valid")
        case .failure(let error):
            print("✗ \(error.description)")
            throw ExitCode(error.exitCode)
        }
    }
}
