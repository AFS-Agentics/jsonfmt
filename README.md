<p align="center">
  <img src="cover.png" alt="jsonfmt — JSON Format, Validate & Transform CLI Tool" width="100%">
</p>

# jsonfmt

**jsonfmt** is a Swift CLI tool for formatting, validating, and transforming JSON. It supports pretty-printing, minification, validation with line/column error reporting, and linting for common issues like trailing commas, duplicate keys, and unquoted keys.

[![Swift Version](https://img.shields.io/badge/swift-6.3-F05138?logo=swift)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![CLI](https://img.shields.io/badge/tool-cli-lightgrey)](https://github.com/AFS-Agentics/jsonfmt)

---

## Features

- **Format** — Pretty-print JSON with 2-space indentation and alphabetically sorted keys
- **Minify** — Compress JSON to a single compact line
- **Validate** — Validate JSON with detailed line/column error reporting
- **Lint** — Check for trailing commas, duplicate keys, unquoted keys, and other issues
- **Piped input** — Works with Unix pipes: `cat file.json | jsonfmt format`
- **File output** — Write results directly to a file with `-o` flag
- **No external dependencies** — Single Swift binary, built with ArgumentParser
- **Cross-platform** — Works on macOS and Linux (Swift.org)

## Installation

### Using Swift Package Manager

```bash
git clone https://github.com/AFS-Agentics/jsonfmt.git
cd jsonfmt
swift build -c release
cp .build/release/jsonfmt /usr/local/bin/
```

### Using Homebrew (macOS)

```bash
# Coming soon — tap not yet available
```

## Usage

### Format (pretty-print)

```bash
# Format a file
jsonfmt format data.json

# Format from stdin
cat data.json | jsonfmt format

# Write to file
jsonfmt format data.json -o formatted.json
```

### Minify (compress)

```bash
jsonfmt minify data.json
cat data.json | jsonfmt minify
jsonfmt minify data.json -o minified.json
```

### Validate

```bash
jsonfmt validate data.json
echo '{"valid": true}' | jsonfmt validate
```

### Lint

```bash
jsonfmt lint data.json
echo '{"a":1,}' | jsonfmt lint        # trailing comma
echo '{unquoted: "val"}' | jsonfmt lint # unquoted key
```

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Parse error / empty input / invalid UTF-8 |
| 2 | Lint warning (trailing comma, duplicate key, unquoted key) |
| 3 | File error (not found, unreadable) |

## Examples

### Formatting a complex JSON file

```bash
$ echo '{"z":{"nested":true},"a":[3,1,2],"b":"hello"}' | jsonfmt format
{
  "a": [
    3,
    1,
    2
  ],
  "b": "hello",
  "z": {
    "nested": true
  }
}
```

### Detecting issues with lint

```bash
$ echo '{a:1, a:2,}' | jsonfmt lint
⚠  lint error at line 1, column 10: trailing comma
⚠  lint error at line 1, column 2: unquoted key 'a'
⚠  lint error at line 1, column 7: unquoted key 'a'
⚠  parse error: The data couldn't be read because it isn't in the correct format.
```

## API (Library)

jsonfmt also exports a library target `jsonfmtLib` that can be imported in your Swift code:

```swift
import jsonfmtLib

let data = try JSONProcessor.readInput(path: "data.json")
let object = try JSONProcessor.parseJSONWithErrors(data)
let formatted = JSONProcessor.serializePretty(object)
print(formatted)
```

### JSONProcessor API

| Method | Description |
|--------|-------------|
| `readInput(path:)` | Read JSON from file or stdin |
| `parseJSON(_:)` | Parse JSON data into Foundation object |
| `parseJSONWithErrors(_:)` | Parse with line/column error reporting |
| `serializePretty(_:)` | Pretty-print with 2-space indent, sorted keys |
| `serializeMinified(_:)` | Minify to compact single line |
| `validate(_:)` | Validate and return Result type |
| `lint(_:)` | Lint and return issues |
| `escapeJSONString(_:)` | Escape string for JSON output |

## Development

```bash
# Build
swift build

# Run tests
swift test

# Build for release
swift build -c release

# Run with the debug binary
swift run jsonfmt format data.json
```

## License

MIT License — see [LICENSE](LICENSE) for details.

---

<p align="center">
  <sub>Built by <a href="https://github.com/AFS-Agentics">AFS Agentics</a> — AI-First Software Engineering</sub>
</p>
