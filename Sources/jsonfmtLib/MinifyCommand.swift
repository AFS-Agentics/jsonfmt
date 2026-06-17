import ArgumentParser
import Foundation

/// Minify (compress) JSON to a single line.
public struct Minify: ParsableCommand {

    public static let configuration = CommandConfiguration(
        commandName: "minify",
        abstract: "Compress JSON to a single compact line.",
        discussion: """
        Reads JSON from a file or stdin and outputs a minified version
        with all unnecessary whitespace removed.

        EXAMPLES:
          jsonfmt minify data.json
          cat data.json | jsonfmt minify
          jsonfmt minify data.json -o minified.json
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
        let minified = JSONProcessor.serializeMinified(object)

        if let outputPath = output {
            try minified.write(to: URL(fileURLWithPath: outputPath), atomically: true, encoding: .utf8)
        } else {
            print(minified)
        }
    }
}
