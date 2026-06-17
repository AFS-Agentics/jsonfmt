import ArgumentParser
import Foundation

/// Main entry point for the jsonfmt CLI tool.
/// Groups all subcommands (format, minify, validate, lint).
public struct JSONFormatter: ParsableCommand {

    public static let configuration = CommandConfiguration(
        commandName: "jsonfmt",
        abstract: "A tool for formatting, validating, and transforming JSON.",
        discussion: """
        jsonfmt processes JSON from files or piped input. It supports four
        subcommands: format, minify, validate, and lint.

        EXAMPLES:
          jsonfmt format data.json
          cat data.json | jsonfmt format
          jsonfmt format data.json -o output.json
          jsonfmt minify config.json
          jsonfmt validate schema.json
          jsonfmt lint data.json
        """,
        version: "1.0.0",
        subcommands: [Format.self, Minify.self, Validate.self, Lint.self],
        defaultSubcommand: nil
    )

    public init() {}
}
