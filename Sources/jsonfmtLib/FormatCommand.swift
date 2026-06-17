import ArgumentParser
import Foundation

/// Format (pretty-print) JSON with 2-space indentation and sorted keys.
public struct Format: ParsableCommand {

    public static let configuration = CommandConfiguration(
        commandName: "format",
        abstract: "Pretty-print JSON with 2-space indentation and sorted keys.",
        discussion: """
        Reads JSON from a file or stdin and outputs a beautifully formatted
        version with 2-space indentation and alphabetically sorted keys.

        EXAMPLES:
          jsonfmt format data.json
          cat data.json | jsonfmt format
          jsonfmt format data.json -o formatted.json
        """
    )

    @Argument(help: "Path to a JSON file (omit to read from stdin).")
    var file: String?

    @Option(name: [.short, .long], help: "Write output to a file instead of stdout.")
    var output: String?

    public init() {}

    public func run() throws {
        let data = try JSONProcessor.readInput(path: file)
        let object = try JSONProcessor.parseJSONWithErrors(data)
        let formatted = JSONProcessor.serializePretty(object)

        if let outputPath = output {
            try formatted.write(to: URL(fileURLWithPath: outputPath), atomically: true, encoding: .utf8)
        } else {
            print(formatted)
        }
    }
}
