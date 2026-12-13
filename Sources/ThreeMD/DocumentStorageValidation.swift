import Foundation

internal enum DocumentStorageValidation {
    static func parse(
        _ data: Data,
        limits: DocumentDecodeLimits,
        parseDocument: (String) throws -> Document = { try Parser().parse($0) }
    ) throws -> Document {
        try DocumentStorageCancellation.check()
        guard data.count <= limits.maximumDecodedBytes else { throw DocumentStorageError.oversizedOutput }
        var lines = 1
        var record = 0
        for (index, byte) in data.enumerated() {
            if index.isMultiple(of: 65_536) { try DocumentStorageCancellation.check() }
            if byte == 10 {
                lines += 1
                record = 0
                guard lines <= limits.maximumLines else { throw DocumentStorageError.tooManyLines }
            } else {
                record += 1
                guard record <= limits.maximumRecordBytes else { throw DocumentStorageError.oversizedRecord }
            }
        }
        guard let source = String(data: data, encoding: .utf8) else { throw DocumentStorageError.invalidUTF8 }
        try preflightPlanes(source, limits: limits)
        let document: Document
        do { document = try parseDocument(source) } catch let error as ParseError {
            try DocumentStorageCancellation.check()
            throw DocumentStorageError.invalidText(error)
        }
        try DocumentStorageCancellation.check()
        try validateRecords(document, limits: limits)
        return document
    }

    static func canonicalData(_ document: Document, limits: DocumentDecodeLimits) throws -> Data {
        try DocumentStorageCancellation.check()
        try validateRecords(document, limits: limits)
        guard !document.version.isEmpty else {
            throw DocumentStorageError.invalidDocument("The version must be nonempty.")
        }
        var seen: Set<Double> = []
        for plane in document.planes {
            try DocumentStorageCancellation.check()
            guard plane.z.isFinite, plane.x?.isFinite != false, plane.y?.isFinite != false else {
                throw DocumentStorageError.invalidDocument("Plane coordinates must be finite.")
            }
            guard seen.insert(plane.z).inserted else {
                throw DocumentStorageError.invalidDocument("Plane positions must be unique.")
            }
        }
        var writer = BoundedDocumentWriter(maximumBytes: limits.maximumDecodedBytes)
        try writer.line("---")
        try writer.append("3md: ")
        try writer.quoted(document.version)
        try writer.line()
        try writer.append("axis: ")
        try writer.quoted(document.axis.rawValue)
        try writer.line()
        if let title = document.title {
            try writer.append("title: ")
            try writer.quoted(title)
            try writer.line()
        }
        for key in document.metadata.keys.sorted() {
            try DocumentStorageCancellation.check()
            guard !["3md", "axis", "title"].contains(key.lowercased()), !key.utf8.contains(58),
                ThreeMDWhitespace.trimmed(key).utf8.first != 35
            else {
                throw DocumentStorageError.invalidDocument("Metadata keys cannot shadow reserved fields or comments.")
            }
            try writer.append(key)
            try writer.append(": ")
            try writer.quoted(document.metadata[key] ?? "")
            try writer.line()
        }
        try writer.line("---")
        if let preamble = document.preamble { try writer.line(); try writer.line(preamble) }
        for plane in document.planes {
            try DocumentStorageCancellation.check()
            try writer.line()
            try writer.append("@plane z=\(plane.z.formatted3MD())")
            if let label = plane.label { try writer.append(" label="); try writer.quoted(label) }
            if let x = plane.x { try writer.append(" x=\(x.formatted3MD())") }
            if let y = plane.y { try writer.append(" y=\(y.formatted3MD())") }
            for key in plane.attributes.keys.sorted() {
                try DocumentStorageCancellation.check()
                guard !["z", "x", "y", "label"].contains(key.lowercased()), key == key.lowercased(),
                    !key.utf8.contains(61)
                else {
                    throw DocumentStorageError.invalidDocument(
                        "Attribute keys must be lowercase and cannot shadow coordinates or labels."
                    )
                }
                try writer.append(" ")
                try writer.append(key)
                try writer.append("=")
                try writer.quoted(plane.attributes[key] ?? "")
            }
            try writer.line()
            if !plane.body.isEmpty { try writer.line(plane.body) }
        }
        let data = writer.data
        let restored: Document
        do { restored = try parse(data, limits: limits) } catch let error as DocumentStorageError {
            if case .invalidText(let parseError) = error {
                throw DocumentStorageError.invalidDocument(parseError.localizedDescription)
            }
            throw error
        }
        guard restored == document else {
            throw DocumentStorageError.invalidDocument(
                "Text serialization would change metadata, whitespace, fences or planes."
            )
        }
        try DocumentStorageCancellation.check()
        return data
    }

    private static func validateRecords(_ document: Document, limits: DocumentDecodeLimits) throws {
        guard document.planes.count <= limits.maximumPlanes else { throw DocumentStorageError.tooManyPlanes }
        // Charge a conservative lower bound before sorting keys or constructing serialized records.
        var total = 0
        func charge(_ value: String) throws {
            let count = value.utf8.count
            guard count < limits.maximumDecodedBytes - total else { throw DocumentStorageError.oversizedOutput }
            total += count + 1
        }
        func scalar(_ value: String) throws {
            guard value.utf8.count <= limits.maximumRecordBytes else { throw DocumentStorageError.oversizedRecord }
            guard !value.contains("\n"), !value.contains("\r") else {
                throw DocumentStorageError.invalidDocument("Scalar fields cannot contain physical line breaks.")
            }
            try charge(value)
        }
        try scalar(document.version)
        try scalar(document.axis.rawValue)
        if let title = document.title { try scalar(title) }
        for (key, value) in document.metadata {
            try DocumentStorageCancellation.check(); try scalar(key); try scalar(value)
        }
        if let preamble = document.preamble {
            guard preamble.utf8.count <= limits.maximumRecordBytes else { throw DocumentStorageError.oversizedRecord }
            try charge(preamble)
        }
        for plane in document.planes {
            try DocumentStorageCancellation.check()
            guard plane.body.utf8.count <= limits.maximumRecordBytes else { throw DocumentStorageError.oversizedRecord }
            try charge(plane.body)
            if let label = plane.label { try scalar(label) }
            for (key, value) in plane.attributes {
                try DocumentStorageCancellation.check(); try scalar(key); try scalar(value)
            }
        }
    }

    /// Mirrors only frontmatter/fence/directive boundaries, preserving the existing parser's version and duplicate-key rules.
    ///
    /// The scan runs directly over the source's contiguous UTF-8 storage: one pass,
    /// no per-line slices or trimmed strings. ASCII markers cannot hide inside a
    /// continuation byte, and every W scalar of SPEC 11.3.6 is recognized by
    /// `ThreeMDWhitespace.leadingLength`, so the boundaries match the line-based
    /// formulation exactly.
    private static func preflightPlanes(_ source: String, limits: DocumentDecodeLimits) throws {
        var normalized = source
        if normalized.utf8.contains(13) {
            normalized = source.replacingOccurrences(of: "\r\n", with: "\n")
        }
        if normalized.hasPrefix("\u{FEFF}") { normalized.removeFirst() }
        if let result = try normalized.utf8.withContiguousStorageIfAvailable({ buffer throws -> Void in
            try scanPreflight(buffer, limits: limits)
        }) {
            try result
            return
        }
        try Array(normalized.utf8).withUnsafeBufferPointer { buffer throws -> Void in
            try scanPreflight(buffer, limits: limits)
        }
    }

    private static func scanPreflight(_ buffer: UnsafeBufferPointer<UInt8>, limits: DocumentDecodeLimits) throws {
        guard let base = buffer.baseAddress else { return }
        let count = buffer.count

        func skipWhitespace(_ from: Int, _ end: Int) -> Int {
            var index = from
            while index < end {
                let length = ThreeMDWhitespace.leadingLength(base, at: index, end: end)
                if length == 0 { break }
                index += length
            }
            return index
        }

        func isDashRule(_ from: Int, _ end: Int) -> Bool {
            let start = skipWhitespace(from, end)
            guard end - start >= 3, base[start] == 45, base[start + 1] == 45, base[start + 2] == 45 else {
                return false
            }
            return skipWhitespace(start + 3, end) == end
        }

        func hasTrimmedPrefix(_ from: Int, _ end: Int, _ marker: UInt8) -> Bool {
            let start = skipWhitespace(from, end)
            return end - start >= 3 && base[start] == marker && base[start + 1] == marker && base[start + 2] == marker
        }

        func isPlaneDirective(_ from: Int, _ end: Int) -> Bool {
            guard end - from >= 6 else { return false }
            let marker: [UInt8] = [64, 112, 108, 97, 110, 101]  // "@plane"
            for offset in 0..<6 where base[from + offset] != marker[offset] { return false }
            return end - from == 6 || base[from + 6] == 32 || base[from + 6] == 9
        }

        var started = false
        var body = false
        var fence: UInt8? = nil
        var planes = 0
        var recordBytes = 0
        var lineStart = 0
        while true {
            try DocumentStorageCancellation.check()
            var lineEnd = lineStart
            while lineEnd < count, base[lineEnd] != 10 { lineEnd += 1 }

            if !started {
                if isDashRule(lineStart, lineEnd) { started = true }
            } else if !body {
                if isDashRule(lineStart, lineEnd) { body = true }
            } else {
                var directive = false
                if let open = fence {
                    if hasTrimmedPrefix(lineStart, lineEnd, open) { fence = nil }
                } else if hasTrimmedPrefix(lineStart, lineEnd, 96) {
                    fence = 96
                } else if hasTrimmedPrefix(lineStart, lineEnd, 126) {
                    fence = 126
                } else if isPlaneDirective(lineStart, lineEnd) {
                    directive = true
                }
                if directive {
                    planes += 1
                    recordBytes = 0
                    guard planes <= limits.maximumPlanes else { throw DocumentStorageError.tooManyPlanes }
                } else {
                    let length = lineEnd - lineStart
                    guard length <= limits.maximumRecordBytes - recordBytes else {
                        throw DocumentStorageError.oversizedRecord
                    }
                    recordBytes += length
                    if recordBytes < limits.maximumRecordBytes { recordBytes += 1 }
                }
            }

            if lineEnd == count { break }
            lineStart = lineEnd + 1
        }
    }
}

/// Appends only after checking the remaining byte budget; no interpolated record can exceed that budget first.
private struct BoundedDocumentWriter {
    let maximumBytes: Int
    private(set) var data = Data()

    mutating func append(_ value: String) throws {
        try DocumentStorageCancellation.check()
        guard value.utf8.count <= maximumBytes - data.count else { throw DocumentStorageError.oversizedOutput }
        data.append(contentsOf: value.utf8)
    }

    mutating func line(_ value: String = "") throws {
        try append(value)
        guard data.count < maximumBytes else { throw DocumentStorageError.oversizedOutput }
        data.append(10)
    }

    mutating func quoted(_ value: String) throws {
        var count = 2
        for (index, byte) in value.utf8.enumerated() {
            if index.isMultiple(of: 65_536) { try DocumentStorageCancellation.check() }
            count += byte == 34 || byte == 92 ? 2 : 1
            guard count <= maximumBytes - data.count else { throw DocumentStorageError.oversizedOutput }
        }
        guard count <= maximumBytes - data.count else { throw DocumentStorageError.oversizedOutput }
        data.reserveCapacity(data.count + count)
        data.append(34)
        for (index, byte) in value.utf8.enumerated() {
            if index.isMultiple(of: 65_536) { try DocumentStorageCancellation.check() }
            if byte == 34 || byte == 92 { data.append(92) }
            data.append(byte)
        }
        data.append(34)
    }
}
