@preconcurrency import Foundation

// MARK: - Parser

/// Parses 3md source text into a ``Document``.
///
/// The grammar is intentionally small:
///
/// ```
/// ---
/// 3md: 0.1
/// axis: time
/// title: My Week
/// ---
/// @plane z=0 label="Monday"
/// # Monday
/// - [ ] Standup
///
/// @plane z=1 label="Tuesday"
/// # Tuesday
/// ```
///
/// Frontmatter is required and must declare a `3md` version. Planes are
/// introduced by `@plane` directives carrying `key=value` attributes; the text
/// between directives is plain Markdown. A document with no directives parses as
/// a single plane at `z = 0`.
public struct Parser: Sendable {
    /// The coordinate and label keys a plane directive cannot redefine as attributes.
    /// Hoisted so per-plane work does not rebuild the set 4,096 times a document.
    private static let reservedKeys: Set<String> = ["z", "x", "y", "label"]

    // MARK: - Initializers

    /// Creates a parser.
    public init() {}

    // MARK: - Public Methods

    /// Parses 3md source text.
    /// - Parameter source: The full contents of a `.3md` file.
    /// - Returns: The parsed ``Document``.
    /// - Throws: ``ParseError`` if the source is malformed.
    public func parse(_ source: String) throws -> Document {
        var normalized = source
        if normalized.utf8.contains(13) {
            // Only a CR can start a CRLF pair; skip the Foundation-wide rewrite otherwise.
            normalized = source.replacingOccurrences(of: "\r\n", with: "\n")
        }
        if normalized.hasPrefix("\u{FEFF}") {
            normalized.removeFirst()
        }
        let lines = ThreeMDWhitespace.lines(normalized)

        let frontmatter = try extractFrontmatter(lines)
        let (version, axis, title, metadata) = try interpretFrontmatter(frontmatter.fields)
        let bodyLines = lines[frontmatter.bodyStart...]
        let (preamble, planes) = try parseBody(bodyLines, startingAtLine: frontmatter.bodyStartLine)

        return Document(
            version: version,
            axis: axis,
            title: title,
            metadata: metadata,
            preamble: preamble,
            planes: planes
        )
    }

    // MARK: - Private Types

    /// The result of extracting and splitting the frontmatter block from the source.
    private struct Frontmatter {
        /// The parsed key-value pairs from inside the `---` fences.
        let fields: [(key: String, value: String)]
        /// 0-based index of the first body line within the original line slice.
        let bodyStart: Int
        /// 1-based line number of the first body line, after the closing `---`.
        let bodyStartLine: Int
    }

    /// A pending plane whose body lines are still being accumulated.
    private struct PendingPlane {
        let lineNumber: Int
        let attributes: [String: String]
        var bodyLines: [Substring]
    }

    // MARK: - Private Methods

    private func extractFrontmatter(_ lines: [Substring]) throws -> Frontmatter {
        var index = lines.startIndex
        while index < lines.endIndex, ThreeMDWhitespace.isBlank(lines[index]) {
            index += 1
        }
        guard index < lines.endIndex, ThreeMDWhitespace.trimmedIsDashRule(lines[index]) else {
            throw ParseError.missingFrontmatter
        }

        index += 1
        var fields: [(key: String, value: String)] = []

        while index < lines.endIndex {
            if ThreeMDWhitespace.trimmedIsDashRule(lines[index]) {
                return Frontmatter(
                    fields: fields,
                    bodyStart: index + 1,
                    bodyStartLine: index + 2
                )
            }
            let trimmed = ThreeMDWhitespace.trimmed(lines[index])
            if !trimmed.isEmpty, trimmed.utf8.first != 35 {
                guard let separator = trimmed.unicodeScalars.firstIndex(of: ":") else {
                    throw ParseError.invalidFrontmatter("expected 'key: value', found '\(trimmed)'")
                }
                let key = ThreeMDWhitespace.trimmed(String(trimmed[..<separator]))
                let raw = ThreeMDWhitespace.trimmed(
                    String(trimmed[trimmed.unicodeScalars.index(after: separator)...])
                )
                fields.append((key: key, value: unquote(raw)))
            }
            index += 1
        }

        throw ParseError.invalidFrontmatter("frontmatter block was not closed with '---'")
    }

    private func interpretFrontmatter(
        _ fields: [(key: String, value: String)]
    ) throws -> (version: String, axis: Axis, title: String?, metadata: [String: String]) {
        var version: String?
        var axis = Axis.layer
        var title: String?
        var metadata: [String: String] = [:]

        for field in fields {
            switch field.key.lowercased() {
            case "3md":
                version = field.value
            case "axis":
                axis = Axis(rawValue: field.value)
            case "title":
                title = field.value
            default:
                metadata[field.key] = field.value
            }
        }

        guard let resolvedVersion = version, !resolvedVersion.isEmpty else {
            throw ParseError.missingVersion
        }
        return (resolvedVersion, axis, title, metadata)
    }

    private func parseBody(
        _ lines: ArraySlice<Substring>,
        startingAtLine bodyStartLine: Int
    ) throws -> (preamble: String?, planes: [Plane]) {
        var seenZ: Set<Double> = []
        var planes: [Plane] = []
        var pending: PendingPlane?
        var preambleLines: [Substring] = []
        var fence: Character?
        var fenceMarker = ""

        for (offset, raw) in lines.enumerated() {
            let lineNumber = bodyStartLine + offset

            // A directive must begin at column 0 and sit outside a fenced code
            // block, so a `@plane` line inside ``` or ~~~ (or indented as a code
            // block) is treated as body text, not a new plane.
            var isDirective = false
            if let open = fence {
                if ThreeMDWhitespace.trimmedHasPrefix(raw, fenceMarker) { fence = nil }
            } else if ThreeMDWhitespace.trimmedHasPrefix(raw, "```") {
                fence = "`"
                fenceMarker = "```"
            } else if ThreeMDWhitespace.trimmedHasPrefix(raw, "~~~") {
                fence = "~"
                fenceMarker = "~~~"
            } else if raw.utf8.first != 32, raw.utf8.first != 9, isPlaneDirective(raw) {
                isDirective = true
            }

            guard !isDirective else {
                let attributes = try parseDirective(ThreeMDWhitespace.trimmed(raw), line: lineNumber)
                if let flushed = pending {
                    let plane = try makePlane(from: flushed)
                    guard seenZ.insert(plane.z).inserted else {
                        throw ParseError.duplicatePlane(z: plane.z)
                    }
                    planes.append(plane)
                }
                pending = PendingPlane(lineNumber: lineNumber, attributes: attributes, bodyLines: [])
                continue
            }

            if pending != nil {
                pending?.bodyLines.append(raw)
            } else {
                preambleLines.append(raw)
            }
        }

        if let flushed = pending {
            let plane = try makePlane(from: flushed)
            guard seenZ.insert(plane.z).inserted else {
                throw ParseError.duplicatePlane(z: plane.z)
            }
            planes.append(plane)
        }

        let preamble = collapse(preambleLines)

        if planes.isEmpty {
            guard let content = preamble else { return (nil, []) }
            return (nil, [Plane(z: 0, body: content)])
        }
        return (preamble, planes)
    }

    private func makePlane(from pending: PendingPlane) throws -> Plane {
        let attributes = pending.attributes
        let line = pending.lineNumber

        guard let zRaw = attributes["z"] else {
            throw ParseError.missingPlanePosition(line: line)
        }
        guard let z = parseFiniteDecimal(zRaw) else {
            throw ParseError.invalidPlaneDirective(
                line: line,
                detail: "z must be a finite decimal number, found '\(zRaw)'"
            )
        }

        let x = try optionalDouble(attributes["x"], key: "x", line: line)
        let y = try optionalDouble(attributes["y"], key: "y", line: line)
        let label = attributes["label"]

        let extras = attributes.filter { !Self.reservedKeys.contains($0.key) }

        return Plane(z: z, label: label, x: x, y: y, attributes: extras, body: collapse(pending.bodyLines) ?? "")
    }

    private func optionalDouble(_ value: String?, key: String, line: Int) throws -> Double? {
        guard let value else { return nil }
        guard let number = parseFiniteDecimal(value) else {
            throw ParseError.invalidPlaneDirective(
                line: line,
                detail: "\(key) must be a finite decimal number, found '\(value)'"
            )
        }
        return number
    }

    private func parseDirective(_ trimmed: String, line: Int) throws -> [String: String] {
        let remainder = ThreeMDWhitespace.trimmed(String(trimmed.dropFirst("@plane".count)))
        return try tokenize(remainder, line: line).reduce(into: [:]) { result, token in
            guard let separator = token.unicodeScalars.firstIndex(of: "=") else {
                throw ParseError.invalidPlaneDirective(line: line, detail: "expected key=value, found '\(token)'")
            }
            let key = ThreeMDWhitespace.trimmed(String(token[..<separator])).lowercased()
            let value = unquote(
                ThreeMDWhitespace.trimmed(String(token[token.unicodeScalars.index(after: separator)...]))
            )
            guard !key.isEmpty else {
                throw ParseError.invalidPlaneDirective(line: line, detail: "empty attribute key in '\(token)'")
            }
            result[key] = value
        }
    }

    // MARK: - Lexing Helpers

    private func firstToken(of line: String) -> String {
        line.unicodeScalars.split(whereSeparator: { $0 == " " || $0 == "\t" }).first.map(String.init) ?? ""
    }

    /// Splits a directive remainder into tokens, keeping quoted spans intact.
    /// A backslash inside a quoted span escapes the next character, so `\"`
    /// does not close a double-quoted value. Throws on an unterminated quote.
    private func tokenize(_ input: String, line: Int) throws -> [String] {
        var tokens: [String] = []
        var current = ""
        var activeQuote: Unicode.Scalar?
        var escaped = false

        for character in input.unicodeScalars {
            if let quote = activeQuote {
                current.unicodeScalars.append(character)
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == quote {
                    activeQuote = nil
                }
            } else if character == "\"" || character == "'" {
                activeQuote = character
                current.unicodeScalars.append(character)
            } else if character == " " || character == "\t" {
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
            } else {
                current.unicodeScalars.append(character)
            }
        }
        guard activeQuote == nil else {
            throw ParseError.invalidPlaneDirective(line: line, detail: "unterminated quote in '\(input)'")
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }

    private func unquote(_ value: String) -> String {
        guard value.utf8.count >= 2, let first = value.utf8.first, let last = value.utf8.last else { return value }
        guard (first == 34 && last == 34) || (first == 39 && last == 39) else { return value }
        return unescape(String(decoding: value.utf8.dropFirst().dropLast(), as: UTF8.self))
    }

    /// Reverses the serializer's backslash escaping, so `\\` becomes `\` and
    /// `\"` becomes `"`. Any other escaped character yields the character
    /// itself. This makes a quoted value round-trip through the serializer.
    private func unescape(_ value: String) -> String {
        var result = ""
        var escaping = false
        for character in value.unicodeScalars {
            if escaping {
                result.unicodeScalars.append(character)
                escaping = false
            } else if character == "\\" {
                escaping = true
            } else {
                result.unicodeScalars.append(character)
            }
        }
        if escaping { result.append("\\") }
        return result
    }

    /// Parses a finite decimal number for `z`/`x`/`y`: optional sign, digits with
    /// an optional fraction, and an optional exponent. Hex, `inf`, `nan`, and
    /// values that overflow to infinity are rejected, so the Swift and
    /// TypeScript parsers agree on the numeric grammar.
    private func parseFiniteDecimal(_ raw: String) -> Double? {
        FiniteDecimal.parse(raw)
    }

    /// Returns whether the line is the `@plane` directive: its first space-or-tab
    /// delimited token is exactly `@plane`, checked without allocating the token.
    private func isPlaneDirective(_ line: Substring) -> Bool {
        let bytes = line.utf8
        guard bytes.starts(with: "@plane".utf8) else { return false }
        let rest = bytes.dropFirst(6)
        return rest.first == nil || rest.first == 32 || rest.first == 9
    }

    /// Joins body lines, dropping leading and trailing blank lines.
    /// Returns `nil` when nothing but whitespace remains.
    private func collapse(_ lines: [Substring]) -> String? {
        var slice = lines[...]
        while let first = slice.first, ThreeMDWhitespace.isBlank(first) {
            slice = slice.dropFirst()
        }
        while let last = slice.last, ThreeMDWhitespace.isBlank(last) {
            slice = slice.dropLast()
        }
        guard !slice.isEmpty else { return nil }
        if slice.count == 1, let only = slice.first { return String(only) }
        // Size the result once so the appends never grow through realloc: joined()
        // on a Sequence pays a malloc-per-growth cycle per plane body.
        var total = slice.count - 1
        for line in slice { total += line.utf8.count }
        var result = String()
        result.reserveCapacity(total)
        var iterator = slice.makeIterator()
        if let firstLine = iterator.next() { result += firstLine }
        while let line = iterator.next() {
            result += "\n"
            result += line
        }
        return result
    }
}
