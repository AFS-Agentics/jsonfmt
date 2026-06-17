import XCTest
@testable import jsonfmtLib

final class JSONProcessorTests: XCTestCase {

    // MARK: - Formatting / Pretty Printing

    func testPrettyPrintSimpleObject() throws {
        let json = "{\"b\":2,\"a\":1}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)

        // Keys should be sorted (a before b), 2-space indent
        let expected = """
        {
          "a": 1,
          "b": 2
        }
        """
        XCTAssertEqual(formatted, expected)
    }

    func testPrettyPrintNestedObject() throws {
        let json = "{\"outer\":{\"z\":9,\"a\":1}}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)

        let expected = """
        {
          "outer": {
            "a": 1,
            "z": 9
          }
        }
        """
        XCTAssertEqual(formatted, expected)
    }

    func testPrettyPrintArray() throws {
        let json = "[3,1,2]"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)

        // Arrays preserve order
        let expected = """
        [
          3,
          1,
          2
        ]
        """
        XCTAssertEqual(formatted, expected)
    }

    func testPrettyPrintEmptyObject() throws {
        let object = [String: Any]()
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertEqual(formatted, "{}")
    }

    func testPrettyPrintEmptyArray() throws {
        let object: [Any] = []
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertEqual(formatted, "[]")
    }

    func testPrettyPrintComplexTypes() throws {
        let json = """
        {"string":"hello","number":42,"float":3.14,"bool_true":true,"bool_false":false,"null_val":null}
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)

        XCTAssertTrue(formatted.contains("\"string\": \"hello\""))
        XCTAssertTrue(formatted.contains("\"number\": 42"))
        XCTAssertTrue(formatted.contains("\"bool_true\": true"))
        XCTAssertTrue(formatted.contains("\"bool_false\": false"))
        XCTAssertTrue(formatted.contains("\"null_val\": null"))
        // Keys should be sorted
        let boolFalseIdx = formatted.distance(from: formatted.startIndex, to: formatted.range(of: "\"bool_false\"")!.lowerBound)
        let boolTrueIdx = formatted.distance(from: formatted.startIndex, to: formatted.range(of: "\"bool_true\"")!.lowerBound)
        XCTAssertLessThan(boolFalseIdx, boolTrueIdx, "Keys should be sorted alphabetically")
    }

    // MARK: - Minify

    func testMinifySimpleObject() throws {
        let json = """
        {
          "a": 1,
          "b": 2
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let minified = JSONProcessor.serializeMinified(object)

        XCTAssertEqual(minified, "{\"a\":1,\"b\":2}")
    }

    func testMinifyNested() throws {
        let json = """
        {
          "outer": {
            "inner": "value"
          }
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let minified = JSONProcessor.serializeMinified(object)

        XCTAssertEqual(minified, "{\"outer\":{\"inner\":\"value\"}}")
    }

    func testMinifyArray() throws {
        let json = "[1, 2, 3]"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let minified = JSONProcessor.serializeMinified(object)

        XCTAssertEqual(minified, "[1,2,3]")
    }

    // MARK: - Roundtrip

    func testRoundtrip() throws {
        let original = """
        {"name":"Alice","scores":[95,87,92],"active":true,"metadata":{"grade":"A","year":2024}}
        """
        let data = try XCTUnwrap(original.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let minified = JSONProcessor.serializeMinified(object)

        // Parse the minified version and re-serialize
        let minData = try XCTUnwrap(minified.data(using: .utf8))
        let reParsed = try JSONProcessor.parseJSON(minData)
        let reMinified = JSONProcessor.serializeMinified(reParsed)

        XCTAssertEqual(minified, reMinified)
    }

    // MARK: - Validation

    func testValidJSON() throws {
        let json = "{\"valid\":true}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success(let object):
            XCTAssertNotNil(object)
        case .failure(let error):
            XCTFail("Expected valid JSON, got error: \(error)")
        }
    }

    func testValidJSONArray() throws {
        let json = "[1,2,3]"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success(let object):
            XCTAssertNotNil(object)
        case .failure(let error):
            XCTFail("Expected valid JSON, got error: \(error)")
        }
    }

    func testValidJSONString() throws {
        let json = "\"hello\""
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success(let object):
            XCTAssertNotNil(object)
        case .failure(let error):
            XCTFail("Expected valid JSON, got error: \(error)")
        }
    }

    func testValidJSONNumber() throws {
        let json = "42"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success(let object):
            XCTAssertNotNil(object)
        case .failure(let error):
            XCTFail("Expected valid JSON, got error: \(error)")
        }
    }

    func testInvalidJSON() throws {
        let json = "{invalid}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success:
            XCTFail("Expected invalid JSON to fail")
        case .failure(let error):
            if case .parseError = error {
                // Expected
            } else {
                XCTFail("Expected parseError, got \(error)")
            }
        }
    }

    func testInvalidJSONUnclosedBrace() throws {
        let json = "{\"key\": \"value\""
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.validate(data)
        switch result {
        case .success:
            XCTFail("Expected invalid JSON to fail")
        case .failure(let error):
            if case .parseError = error {
                // Expected
            } else {
                XCTFail("Expected parseError, got \(error)")
            }
        }
    }

    func testEmptyInputValidation() throws {
        let data = Data()
        let result = JSONProcessor.validate(data)
        switch result {
        case .success:
            XCTFail("Expected empty input to fail")
        case .failure(let error):
            if case .emptyInput = error {
                // Expected
            } else {
                XCTFail("Expected emptyInput, got \(error)")
            }
        }
    }

    func testInvalidUTF8Validation() throws {
        // Invalid UTF-8 bytes
        let data = Data([0xFF, 0xFE, 0x00, 0x00])
        let result = JSONProcessor.validate(data)
        switch result {
        case .success:
            XCTFail("Expected invalid UTF-8 to fail")
        case .failure(let error):
            // Could be invalidUTF8 or parseError depending on how system handles it
            // Both are acceptable failure modes
            XCTAssertTrue(true, "Got expected error: \(error)")
        }
    }

    // MARK: - Lint

    func testLintCleanJSON() throws {
        let json = "{\"a\":1,\"b\":2}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.issues.count, 0)
    }

    func testLintTrailingComma() throws {
        let json = "{\"a\":1,\"b\":2,}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.issues.contains { issue in
            if case .trailingComma = issue { return true }
            return false
        })
    }

    func testLintTrailingCommaInArray() throws {
        let json = "[1,2,3,]"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.issues.contains { issue in
            if case .trailingComma = issue { return true }
            return false
        })
    }

    func testLintDuplicateKey() throws {
        let json = "{\"a\":1,\"a\":2}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.issues.contains { issue in
            if case .duplicateKey("a", _, _) = issue { return true }
            return false
        }, "Expected duplicate key 'a', got: \(result.issues)")
    }

    func testLintUnquotedKey() throws {
        let json = "{unquoted: \"value\"}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.issues.contains { issue in
            if case .unquotedKey("unquoted", _, _) = issue { return true }
            return false
        }, "Expected unquoted key, got: \(result.issues)")
    }

    func testLintEmptyInput() throws {
        let data = Data()
        let result = JSONProcessor.lint(data)
        XCTAssertFalse(result.isValid)
        XCTAssertTrue(result.issues.contains { issue in
            if case .emptyInput = issue { return true }
            return false
        })
    }

    func testLintMultipleIssues() throws {
        let json = "{a:1, a:2,}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let result = JSONProcessor.lint(data)
        // Should have unquoted key, trailing comma, and possibly duplicate key
        XCTAssertGreaterThanOrEqual(result.issues.count, 2)
    }

    // MARK: - String Escaping

    func testStringEscaping() throws {
        let json = "{\"msg\":\"hello\\nworld\\ttab\"}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertTrue(formatted.contains("\\n"))
        XCTAssertTrue(formatted.contains("\\t"))
    }

    func testStringWithQuotes() throws {
        let json = "{\"msg\":\"he said \\\"hello\\\"\"}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertTrue(formatted.contains("\\\""))
    }

    // MARK: - Unicode

    func testUnicodeKeys() throws {
        let json = "{\"café\": 1, \"中文\": 2}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertTrue(formatted.contains("café"))
        XCTAssertTrue(formatted.contains("中文"))
    }

    func testUnicodeValues() throws {
        let json = "{\"emoji\": \"🎉\"}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try JSONProcessor.parseJSON(data)
        let formatted = JSONProcessor.serializePretty(object)
        XCTAssertTrue(formatted.contains("🎉"))
    }

    // MARK: - Parse Errors (JSONSerialization Error Info)

    func testParseErrorLineColumn() throws {
        // Invalid JSON with known parse error location
        let json = "{\n  \"a\": 1,\n  \"b\": \n}"
        let data = try XCTUnwrap(json.data(using: .utf8))
        do {
            _ = try JSONProcessor.parseJSONWithErrors(data)
            XCTFail("Expected parse error")
        } catch let error as JSONError {
            if case .parseError(let msg, let line, let column) = error {
                XCTAssertGreaterThanOrEqual(line, 0)
                XCTAssertGreaterThanOrEqual(column, 0)
                XCTAssertFalse(msg.isEmpty)
            } else {
                XCTFail("Expected parseError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    // MARK: - ReadInput (Stdin fallback)

    func testReadFileWithNonexistentPath() throws {
        XCTAssertThrowsError(try JSONProcessor.readFile(path: "/nonexistent/path.json")) { error in
            guard let jsonError = error as? JSONError else {
                XCTFail("Expected JSONError, got \(error)")
                return
            }
            if case .fileError = jsonError {
                // Expected
            } else {
                XCTFail("Expected fileError, got \(jsonError)")
            }
        }
    }

    // MARK: - Error Messages

    func testJSONErrorDescriptions() {
        let parseErr = JSONError.parseError("unexpected token", line: 3, column: 10)
        XCTAssertEqual(parseErr.description, "parse error at line 3, column 10: unexpected token")

        let fileErr = JSONError.fileError("file not found: test.json")
        XCTAssertEqual(fileErr.description, "file error: file not found: test.json")

        let emptyErr = JSONError.emptyInput
        XCTAssertEqual(emptyErr.description, "error: empty input")

        let utf8Err = JSONError.invalidUTF8
        XCTAssertEqual(utf8Err.description, "error: invalid UTF-8 encoding")

        let dupErr = JSONError.duplicateKey("name", line: 2, column: 15)
        XCTAssertEqual(dupErr.description, "lint error at line 2, column 15: duplicate key 'name'")

        let trailErr = JSONError.trailingComma(line: 1, column: 10)
        XCTAssertEqual(trailErr.description, "lint error at line 1, column 10: trailing comma")

        let unqErr = JSONError.unquotedKey("badKey", line: 1, column: 2)
        XCTAssertEqual(unqErr.description, "lint error at line 1, column 2: unquoted key 'badKey'")
    }

    func testJSONErrorExitCodes() {
        XCTAssertEqual(JSONError.parseError("", line: 0, column: 0).exitCode, 1)
        XCTAssertEqual(JSONError.fileError("").exitCode, 3)
        XCTAssertEqual(JSONError.emptyInput.exitCode, 1)
        XCTAssertEqual(JSONError.invalidUTF8.exitCode, 1)
        XCTAssertEqual(JSONError.duplicateKey("", line: 0, column: 0).exitCode, 2)
        XCTAssertEqual(JSONError.trailingComma(line: 0, column: 0).exitCode, 2)
        XCTAssertEqual(JSONError.unquotedKey("", line: 0, column: 0).exitCode, 2)
    }
}
