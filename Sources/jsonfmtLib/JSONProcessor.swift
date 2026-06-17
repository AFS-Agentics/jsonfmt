import Foundation

// MARK: - Error Types

/// Errors that can occur during JSON processing.
public enum JSONError: Error, CustomStringConvertible, LocalizedError {
    case parseError(String, line: Int, column: Int)
    case fileError(String)
    case emptyInput
    case invalidUTF8
    case duplicateKey(String, line: Int, column: Int)
    case trailingComma(line: Int, column: Int)
    case unquotedKey(String, line: Int, column: Int)

    public var description: String {
        switch self {
        case .parseError(let msg, let line, let col):
            if line > 0 || col > 0 {
                return "parse error at line \(line), column \(col): \(msg)"
            }
            return "parse error: \(msg)"
        case .fileError(let msg):
            return "file error: \(msg)"
        case .emptyInput:
            return "error: empty input"
        case .invalidUTF8:
            return "error: invalid UTF-8 encoding"
        case .duplicateKey(let key, let line, let col):
            if line > 0 || col > 0 {
                return "lint error at line \(line), column \(col): duplicate key '\(key)'"
            }
            return "lint error: duplicate key '\(key)'"
        case .trailingComma(let line, let col):
            return "lint error at line \(line), column \(col): trailing comma"
        case .unquotedKey(let key, let line, let col):
            return "lint error at line \(line), column \(col): unquoted key '\(key)'"
        }
    }

    public var errorDescription: String? { description }

    /// Exit code for this error type.
    public var exitCode: Int32 {
        switch self {
        case .parseError: return 1
        case .fileError: return 3
        case .emptyInput, .invalidUTF8: return 1
        case .duplicateKey, .trailingComma, .unquotedKey: return 2
        }
    }
}

// MARK: - Lint Result

/// Result of linting JSON data.
public struct LintResult {
    public let isValid: Bool
    public let issues: [JSONError]

    public init(isValid: Bool, issues: [JSONError]) {
        self.isValid = isValid
        self.issues = issues
    }
}

// MARK: - JSON Processor

/// Core JSON processing functionality.
public struct JSONProcessor {

    // MARK: - Input/Output

    /// Read JSON data from a file path or stdin.
    /// - Parameter path: Optional file path. If nil, reads from stdin.
    /// - Returns: The raw data read.
    /// - Throws: `JSONError` if reading fails.
    public static func readInput(path: String?) throws -> Data {
        if let path = path {
            return try readFile(path: path)
        } else {
            return try readStdin()
        }
    }

    /// Read data from a file.
    public static func readFile(path: String) throws -> Data {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else {
            throw JSONError.fileError("file not found: \(path)")
        }
        guard let data = try? Data(contentsOf: url) else {
            throw JSONError.fileError("could not read file: \(path)")
        }
        guard !data.isEmpty else {
            throw JSONError.emptyInput
        }
        return data
    }

    /// Read data from standard input.
    public static func readStdin() throws -> Data {
        guard isatty(STDIN_FILENO) == 0 else {
            throw JSONError.fileError("no input file specified and stdin is a terminal")
        }
        guard let data = try FileHandle.standardInput.readToEnd() else {
            throw JSONError.emptyInput
        }
        guard !data.isEmpty else {
            throw JSONError.emptyInput
        }
        return data
    }

    // MARK: - JSON Parsing

    /// Parse JSON data into a Foundation object.
    public static func parseJSON(_ data: Data) throws -> Any {
        return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    /// Parse JSON data with line/column error reporting.
    public static func parseJSONWithErrors(_ data: Data) throws -> Any {
        do {
            return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        } catch {
            let nsError = error as NSError
            let line = nsError.userInfo["NSJSONSerializationErrorLine"] as? Int ?? 0
            let column = nsError.userInfo["NSJSONSerializationErrorColumn"] as? Int ?? 0
            throw JSONError.parseError(error.localizedDescription, line: line, column: column)
        }
    }

    // MARK: - Serialization

    /// Serialize a Foundation object to a pretty-printed JSON string with 2-space indentation and sorted keys.
    public static func serializePretty(_ value: Any) -> String {
        return serializeJSON(value, indent: 0, currentIndent: "")
    }

    /// Serialize a Foundation object to a compact (minified) JSON string.
    public static func serializeMinified(_ value: Any) -> String {
        return serializeJSON(value, indent: nil, currentIndent: "")
    }

    /// Validate JSON data and return either the parsed object or a detailed error.
    public static func validate(_ data: Data) -> Result<Any, JSONError> {
        guard !data.isEmpty else {
            return .failure(.emptyInput)
        }

        guard let _ = String(data: data, encoding: .utf8) else {
            return .failure(.invalidUTF8)
        }

        do {
            let object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            return .success(object)
        } catch {
            let nsError = error as NSError
            let line = nsError.userInfo["NSJSONSerializationErrorLine"] as? Int ?? 0
            let column = nsError.userInfo["NSJSONSerializationErrorColumn"] as? Int ?? 0
            return .failure(.parseError(error.localizedDescription, line: line, column: column))
        }
    }

    // MARK: - Linting

    /// Lint JSON data and return any issues found.
    public static func lint(_ data: Data) -> LintResult {
        guard let string = String(data: data, encoding: .utf8) else {
            return LintResult(isValid: false, issues: [.invalidUTF8])
        }

        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return LintResult(isValid: false, issues: [.emptyInput])
        }

        var issues: [JSONError] = []

        // Check trailing commas
        issues.append(contentsOf: findTrailingCommas(string))

        // Check for unquoted keys (heuristic: look for identifiers before ':')
        issues.append(contentsOf: findUnquotedKeys(string))

        // Check for duplicate keys
        issues.append(contentsOf: findDuplicateKeys(string))

        // Check parse validity
        if let parseIssue = checkParseValidity(string) {
            issues.append(parseIssue)
        }

        return LintResult(isValid: issues.isEmpty, issues: issues)
    }

    // MARK: - Private Helpers

    /// Recursively serialize a Foundation value to a JSON string.
    private static func serializeJSON(_ value: Any, indent: Int?, currentIndent: String) -> String {
        let indentStep = indent != nil ? "  " : ""
        let newIndent = indent.map { String(repeating: " ", count: $0) } ?? ""

        switch value {
        case let dict as [String: Any]:
            guard !dict.isEmpty else { return "{}" }
            let keys = dict.keys.sorted()
            let separator = indent != nil ? ",\n" : ","
            let pairs = keys.map { key -> String in
                let escapedKey = escapeJSONString(key)
                let val = serializeJSON(dict[key]!, indent: indent.map { $0 + 2 }, currentIndent: currentIndent + indentStep)
                let colon = indent != nil ? ": " : ":"
                return "\(currentIndent)\(indentStep)\(escapedKey)\(colon)\(val)"
            }
            if indent != nil {
                return "{\n\(pairs.joined(separator: separator))\n\(newIndent)}"
            } else {
                return "{\(pairs.joined(separator: separator))}"
            }

        case let arr as [Any]:
            guard !arr.isEmpty else { return "[]" }
            let separator = indent != nil ? ",\n" : ","
            let items = arr.map { element -> String in
                let val = serializeJSON(element, indent: indent.map { $0 + 2 }, currentIndent: currentIndent + indentStep)
                if indent != nil {
                    return "\(currentIndent)\(indentStep)\(val)"
                }
                return val
            }
            if indent != nil {
                return "[\n\(items.joined(separator: separator))\n\(newIndent)]"
            } else {
                return "[\(items.joined(separator: separator))]"
            }

        case let str as String:
            return escapeJSONString(str)

        case let num as NSNumber:
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return num.boolValue ? "true" : "false"
            }
            // Use Decimal to avoid floating-point precision artifacts
            if let decimalValue = num as? Decimal {
                // Use NSDecimalRound to check if it's an integer
                var rounded = Decimal()
                var value = decimalValue
                NSDecimalRound(&rounded, &value, 0, .plain)
                if decimalValue == rounded {
                    return "\(decimalValue)"
                }
            }
            // For very large integers, check if it's an integer
            if let intValue = num as? Int {
                return "\(intValue)"
            }
            return "\(num)"

        case is NSNull:
            return "null"

        default:
            return "\(value)"
        }
    }

    /// Escape a string for inclusion in JSON output.
    public static func escapeJSONString(_ str: String) -> String {
        var result = "\""
        for char in str {
            switch char {
            case "\"": result += "\\\""
            case "\\": result += "\\\\"
            case "\n": result += "\\n"
            case "\r": result += "\\r"
            case "\t": result += "\\t"
            case "\u{8}": result += "\\b"
            case "\u{C}": result += "\\f"
            default:
                let scalar = char.unicodeScalars.first!.value
                if scalar < 0x20 {
                    result += String(format: "\\u%04x", scalar)
                } else {
                    result.append(char)
                }
            }
        }
        result += "\""
        return result
    }

    // MARK: - Lint Helpers

    /// Find trailing commas in JSON text that are outside of strings.
    private static func findTrailingCommas(_ string: String) -> [JSONError] {
        var issues: [JSONError] = []
        var inString = false
        var escaped = false
        var line = 1
        var col = 1
        var commaLine = 0
        var commaCol = 0

        let chars = Array(string)
        var i = 0
        while i < chars.count {
            let ch = chars[i]

            if ch == "\n" {
                line += 1
                col = 1
                escaped = false
                i += 1
                continue
            }

            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    inString = false
                }
                col += 1
                i += 1
                continue
            }

            if ch == "\"" {
                inString = true
                col += 1
                i += 1
                continue
            }

            // Track comma position
            if ch == "," {
                commaLine = line
                commaCol = col
            }

            // If we see } or ] after a comma (with only whitespace between), it's a trailing comma
            if (ch == "}" || ch == "]") && commaLine > 0 {
                let isTrailing = {
                    // Check if there's only whitespace between the comma and this bracket
                    var j = i - 1
                    while j >= 0 {
                        let c = chars[j]
                        if c == "," { return true }
                        if c == " " || c == "\t" || c == "\n" || c == "\r" {
                            j -= 1
                            continue
                        }
                        // Non-whitespace means we're not in a trailing comma scenario
                        return false
                    }
                    return false
                }()
                if isTrailing {
                    issues.append(.trailingComma(line: commaLine, column: commaCol))
                }
                commaLine = 0
                commaCol = 0
            }

            col += 1
            i += 1
        }

        return issues
    }

    /// Find unquoted keys in JSON text.
    private static func findUnquotedKeys(_ string: String) -> [JSONError] {
        var issues: [JSONError] = []
        var inString = false
        var escaped = false
        var line = 1
        var col = 1
        var braceDepth = 0
        var expectKey = false
        var potentialKeyStart: (line: Int, col: Int)? = nil
        var potentialKey = ""

        let chars = Array(string)

        for ch in chars {
            if ch == "\n" {
                line += 1
                col = 1
                escaped = false
                continue
            }

            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    inString = false
                }
                col += 1
                continue
            }

            if ch == "\"" {
                inString = true
                expectKey = false
                potentialKeyStart = nil
                potentialKey = ""
                col += 1
                continue
            }

            if ch == "{" {
                braceDepth += 1
                expectKey = true
                potentialKeyStart = nil
                potentialKey = ""
                col += 1
                continue
            }

            if ch == "}" {
                braceDepth -= 1
                expectKey = false
                potentialKeyStart = nil
                potentialKey = ""
                col += 1
                continue
            }

            if ch == ":" {
                // If we have a potential unquoted key before this colon
                if let start = potentialKeyStart, !potentialKey.isEmpty {
                    issues.append(.unquotedKey(potentialKey, line: start.line, column: start.col))
                }
                expectKey = false
                potentialKeyStart = nil
                potentialKey = ""
                col += 1
                continue
            }

            if ch == "," {
                expectKey = true
                potentialKeyStart = nil
                potentialKey = ""
                col += 1
                continue
            }

            // In object context, track identifier-like sequences before ':'
            if expectKey && braceDepth > 0 {
                if ch.isLetter || ch == "_" || ch == "$" || (!potentialKey.isEmpty && (ch.isLetter || ch.isNumber || ch == "_" || ch == "$")) {
                    if potentialKeyStart == nil {
                        potentialKeyStart = (line, col)
                    }
                    potentialKey.append(ch)
                } else if ch == " " || ch == "\t" {
                    // Whitespace is fine, continue tracking
                } else {
                    // Other character resets
                    potentialKeyStart = nil
                    potentialKey = ""
                }
            }

            col += 1
        }

        return issues
    }

    /// Find duplicate keys in JSON text.
    private static func findDuplicateKeys(_ string: String) -> [JSONError] {
        var issues: [JSONError] = []
        var inString = false
        var escaped = false
        var line = 1
        var col = 1
        var braceDepth = 0
        var bracketDepth = 0

        // Track keys at each depth level
        var keyStack: [[(key: String, line: Int, col: Int)]] = [[]]

        let chars = Array(string)
        var i = 0
        while i < chars.count {
            let ch = chars[i]

            if ch == "\n" {
                line += 1
                col = 1
                escaped = false
                i += 1
                continue
            }

            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                }
                col += 1
                i += 1
                continue
            }

            if ch == "\"" {
                inString = true
                var key = ""
                i += 1
                col += 1
                // Read the string content
                while i < chars.count {
                    let c = chars[i]
                    if c == "\n" {
                        line += 1
                        col = 1
                    }
                    col += 1
                    if escaped {
                        key.append(c)
                        escaped = false
                    } else if c == "\\" {
                        escaped = true
                        key.append(c)
                    } else if c == "\"" {
                        inString = false
                        // Check if this is followed by ':'
                        var j = i + 1
                        while j < chars.count && (chars[j] == " " || chars[j] == "\t" || chars[j] == "\n" || chars[j] == "\r") {
                            j += 1
                        }
                        if j < chars.count && chars[j] == ":" && braceDepth > 0 {
                            // This is a dictionary key
                            if let currentLevel = keyStack.last {
                                if currentLevel.contains(where: { $0.key == key }) {
                                    // Calculate the line of this key
                                    let keyLine = line
                                    let keyCol = col - key.count - 2  // approximate column
                                    issues.append(.duplicateKey(key, line: keyLine, column: max(keyCol, 1)))
                                }
                            }
                            keyStack[keyStack.count - 1].append((key, line, col))
                        }
                        i += 1
                        break
                    } else if c == "\"" {
                        inString = false
                        i += 1
                        break
                    } else {
                        key.append(c)
                    }
                    i += 1
                }
                continue
            }

            if ch == "{" {
                braceDepth += 1
                keyStack.append([])
            } else if ch == "}" {
                braceDepth = max(0, braceDepth - 1)
                if !keyStack.isEmpty { keyStack.removeLast() }
                if keyStack.isEmpty { keyStack.append([]) }
            } else if ch == "[" {
                bracketDepth += 1
            } else if ch == "]" {
                bracketDepth = max(0, bracketDepth - 1)
            }

            col += 1
            i += 1
        }

        return issues
    }

    /// Check if JSON string is valid, returning a parse error if not.
    private static func checkParseValidity(_ string: String) -> JSONError? {
        guard let data = string.data(using: .utf8) else {
            return .invalidUTF8
        }
        do {
            _ = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            return nil
        } catch {
            let nsError = error as NSError
            let line = nsError.userInfo["NSJSONSerializationErrorLine"] as? Int ?? 0
            let column = nsError.userInfo["NSJSONSerializationErrorColumn"] as? Int ?? 0
            return .parseError(error.localizedDescription, line: line, column: column)
        }
    }
}
