import Foundation

// MARK: - DocumentPlaneSummary

/// Lightweight per-plane metadata extracted without decoding plane bodies.
public struct DocumentPlaneSummary: Equatable, Hashable, Sendable, Encodable {
    // MARK: - Properties

    /// The plane's z-axis position.
    public let z: Double
    /// The plane's optional label.
    public let label: String?
    /// The plane's optional x-axis position.
    public let x: Double?
    /// The plane's optional y-axis position.
    public let y: Double?
    /// Number of custom attributes on the plane directive.
    public let attributeCount: Int
    /// UTF-8 byte length of the plane body.
    public let bodyByteCount: Int

    // MARK: - Initializers

    /// Creates a plane summary.
    /// - Parameters:
    ///   - z: The plane's z-axis position.
    ///   - label: The plane's optional label.
    ///   - x: The plane's optional x-axis position.
    ///   - y: The plane's optional y-axis position.
    ///   - attributeCount: Number of custom attributes on the plane directive.
    ///   - bodyByteCount: UTF-8 byte length of the plane body.
    public init(
        z: Double,
        label: String? = nil,
        x: Double? = nil,
        y: Double? = nil,
        attributeCount: Int = 0,
        bodyByteCount: Int = 0
    ) {
        self.z = z
        self.label = label
        self.x = x
        self.y = y
        self.attributeCount = attributeCount
        self.bodyByteCount = bodyByteCount
    }
}

// MARK: - DocumentStorageCodec + Plane Index

extension DocumentStorageCodec {
    /// Decodes a single plane at position `z` from readable text or a version 1 binary container.
    ///
    /// For kind-2 structured binary payloads, non-matching plane bodies and attributes are skipped without UTF-8
    /// validation or string allocation. Returns `nil` when no plane matches `z`.
    /// - Parameters:
    ///   - data: Readable 3md text or a version 1 binary container.
    ///   - z: The target plane position. `-0.0` is normalized to `+0.0`.
    ///   - limits: The caller's storage policy.
    /// - Returns: The matching plane, or `nil` when no plane has position `z`.
    /// - Throws: `DocumentStorageError` for malformed or oversized input, or `CancellationError`.
    public static func decodePlane(
        _ data: Data,
        z: Double,
        limits: DocumentDecodeLimits = .standard
    ) throws -> Plane? {
        try DocumentStorageCancellation.check()
        guard data.count <= limits.maximumEncodedBytes else { throw DocumentStorageError.oversizedInput }
        let targetZ = z == 0 ? 0.0 : z
        guard isBinary(data) else {
            let document = try DocumentStorageValidation.parse(data, limits: limits)
            guard targetZ.isFinite else { return nil }
            return document.planes.first { $0.z == targetZ }
        }
        let header = try data.withUnsafeBytes { try checkedHeader($0, limits: limits) }
        let payload = data[(data.startIndex + headerByteCount)...]
        switch (header.kind, header.compression) {
        case (.canonicalText, .none):
            let document = try DocumentStorageValidation.parse(payload, limits: limits)
            guard targetZ.isFinite else { return nil }
            return document.planes.first { $0.z == targetZ }
        case (.canonicalText, .lzfse):
            let source = try DocumentStorageCompression.decode(
                payload,
                compression: .lzfse,
                expectedBytes: header.decodedByteCount
            )
            let document = try DocumentStorageValidation.parse(source, limits: limits)
            guard targetZ.isFinite else { return nil }
            return document.planes.first { $0.z == targetZ }
        case (_, .none):
            return try payload.withUnsafeBytes {
                try DocumentStoragePlaneIndex.decodePlane($0, z: targetZ, limits: limits)
            }
        case (_, .lzfse):
            let structured = try DocumentStorageCompression.decode(
                payload,
                compression: .lzfse,
                expectedBytes: header.decodedByteCount
            )
            return try structured.withUnsafeBytes {
                try DocumentStoragePlaneIndex.decodePlane($0, z: targetZ, limits: limits)
            }
        }
    }

    /// Indexes all planes in readable text or a version 1 binary container without decoding kind-2 plane bodies.
    /// - Parameters:
    ///   - data: Readable 3md text or a version 1 binary container.
    ///   - limits: The caller's storage policy.
    /// - Returns: Summaries for every plane in document order.
    /// - Throws: `DocumentStorageError` for malformed or oversized input, or `CancellationError`.
    public static func planeIndex(
        _ data: Data,
        limits: DocumentDecodeLimits = .standard
    ) throws -> [DocumentPlaneSummary] {
        try DocumentStorageCancellation.check()
        guard data.count <= limits.maximumEncodedBytes else { throw DocumentStorageError.oversizedInput }
        guard isBinary(data) else {
            let document = try DocumentStorageValidation.parse(data, limits: limits)
            return summaries(of: document)
        }
        let header = try data.withUnsafeBytes { try checkedHeader($0, limits: limits) }
        let payload = data[(data.startIndex + headerByteCount)...]
        switch (header.kind, header.compression) {
        case (.canonicalText, .none):
            let document = try DocumentStorageValidation.parse(payload, limits: limits)
            return summaries(of: document)
        case (.canonicalText, .lzfse):
            let source = try DocumentStorageCompression.decode(
                payload,
                compression: .lzfse,
                expectedBytes: header.decodedByteCount
            )
            let document = try DocumentStorageValidation.parse(source, limits: limits)
            return summaries(of: document)
        case (_, .none):
            return try payload.withUnsafeBytes {
                try DocumentStoragePlaneIndex.planeIndex($0, limits: limits)
            }
        case (_, .lzfse):
            let structured = try DocumentStorageCompression.decode(
                payload,
                compression: .lzfse,
                expectedBytes: header.decodedByteCount
            )
            return try structured.withUnsafeBytes {
                try DocumentStoragePlaneIndex.planeIndex($0, limits: limits)
            }
        }
    }

    private static func summaries(of document: Document) -> [DocumentPlaneSummary] {
        document.planes.map { plane in
            DocumentPlaneSummary(
                z: plane.z,
                label: plane.label,
                x: plane.x,
                y: plane.y,
                attributeCount: plane.attributes.count,
                bodyByteCount: plane.body.utf8.count
            )
        }
    }
}

// MARK: - DocumentStoragePlaneIndex

/// Fast targeted plane reader and indexer for kind-2 structured payloads (SPEC 11.3).
///
/// Advances past non-matching plane records using length-prefixed spans without UTF-8 validation,
/// segment scanning, or string allocation.
internal enum DocumentStoragePlaneIndex {
    /// Decodes the first plane whose position equals `z`, skipping non-matching plane bodies and attributes.
    internal static func decodePlane(
        _ payload: UnsafeRawBufferPointer,
        z targetZ: Double,
        limits: DocumentDecodeLimits
    ) throws -> Plane? {
        try DocumentStorageCancellation.check()
        var scanner = try PlaneScanner(payload, limits: limits)
        let planeCount = try scanner.skipDocumentHeader()
        guard targetZ.isFinite else { return nil }
        for _ in 0..<planeCount {
            try DocumentStorageCancellation.check("plane")
            if let plane = try scanner.readPlaneIfMatching(targetZ) {
                try DocumentStorageCancellation.check()
                return plane
            }
        }
        guard scanner.atEnd else { throw DocumentStorageError.lengthMismatch }
        try DocumentStorageCancellation.check()
        return nil
    }

    /// Scans all plane records to produce lightweight summaries without decoding plane bodies or attributes.
    internal static func planeIndex(
        _ payload: UnsafeRawBufferPointer,
        limits: DocumentDecodeLimits
    ) throws -> [DocumentPlaneSummary] {
        try DocumentStorageCancellation.check()
        var scanner = try PlaneScanner(payload, limits: limits)
        let planeCount = try scanner.skipDocumentHeader()
        var result: [DocumentPlaneSummary] = []
        result.reserveCapacity(planeCount)
        for _ in 0..<planeCount {
            try DocumentStorageCancellation.check("plane")
            result.append(try scanner.readPlaneSummary())
        }
        guard scanner.atEnd else { throw DocumentStorageError.lengthMismatch }
        try DocumentStorageCancellation.check()
        return result
    }
}

// MARK: - PlaneScanner

/// Forward cursor over an uncompressed kind-2 structured payload for targeted plane lookup and indexing.
private struct PlaneScanner {
    private let bytes: UnsafePointer<UInt8>
    private let end: Int
    private let recordLimit: Int
    private let planeLimit: Int
    private var position = 0

    var atEnd: Bool { position == end }

    init(_ payload: UnsafeRawBufferPointer, limits: DocumentDecodeLimits) throws {
        let buffer = payload.bindMemory(to: UInt8.self)
        guard let base = buffer.baseAddress, !buffer.isEmpty else {
            throw DocumentStorageError.lengthMismatch
        }
        guard buffer.count < Int(Int32.max) else {
            throw DocumentStorageError.oversizedOutput
        }
        bytes = base
        end = buffer.count
        recordLimit = limits.maximumRecordBytes
        planeLimit = limits.maximumPlanes
    }

    /// Skips S1..S7 and returns `planeCount` from S8.
    mutating func skipDocumentHeader() throws -> Int {
        // S1: document flags
        let documentFlags = try byte()
        guard documentFlags & 0xFC == 0 else { throw DocumentStorageError.invalidContainer }
        let hasTitle = documentFlags & 1 != 0
        let hasPreamble = documentFlags & 2 != 0
        // S2: version
        _ = try skipString(limit: recordLimit)
        // S3: axis
        _ = try skipString(limit: recordLimit)
        // S4: optional title
        if hasTitle { _ = try skipString(limit: recordLimit) }
        // S5, S6: metadata map
        let metadataCount = try count(2)
        for _ in 0..<metadataCount {
            _ = try skipString(limit: recordLimit)
            _ = try skipString(limit: recordLimit)
        }
        // S7: optional preamble
        if hasPreamble { _ = try skipString(limit: max(0, recordLimit - 1)) }
        // S8: plane count
        let planeCount = try count(4)
        guard planeCount <= planeLimit else { throw DocumentStorageError.tooManyPlanes }
        return planeCount
    }

    /// Reads the next plane record; returns the materialized `Plane` if `z == targetZ`, else skips it and returns `nil`.
    mutating func readPlaneIfMatching(_ targetZ: Double) throws -> Plane? {
        let planeFlags = try byte()
        let zForm = Int(planeFlags & 3)
        let xForm = Int((planeFlags >> 2) & 3)
        let yForm = Int((planeFlags >> 4) & 3)
        let hasLabel = planeFlags & 0x40 != 0
        guard planeFlags & 0x80 == 0, zForm != 0 else { throw DocumentStorageError.invalidContainer }

        let z = try readCoordinate(zForm)
        if z != targetZ {
            if xForm != 0 { try skipCoordinate(xForm) }
            if yForm != 0 { try skipCoordinate(yForm) }
            if hasLabel { _ = try skipString(limit: recordLimit) }
            let attributeCount = try count(3)
            for _ in 0..<attributeCount {
                _ = try skipString(limit: recordLimit)
                _ = try skipString(limit: recordLimit)
            }
            _ = try skipString(limit: recordLimit)
            return nil
        }

        let x = xForm != 0 ? try readCoordinate(xForm) : nil
        let y = yForm != 0 ? try readCoordinate(yForm) : nil
        let label = hasLabel ? try readString(limit: recordLimit) : nil
        let attributeCount = try count(3)
        var attributes: [String: String] = [:]
        attributes.reserveCapacity(attributeCount)
        for _ in 0..<attributeCount {
            let key = try readString(limit: recordLimit)
            let value = try readString(limit: recordLimit)
            attributes[key] = value
        }
        let body = try readString(limit: recordLimit)
        return Plane(z: z, label: label, x: x, y: y, attributes: attributes, body: body)
    }

    /// Reads a plane's coordinates, optional label, attribute count, and body byte length without decoding the body.
    mutating func readPlaneSummary() throws -> DocumentPlaneSummary {
        let planeFlags = try byte()
        let zForm = Int(planeFlags & 3)
        let xForm = Int((planeFlags >> 2) & 3)
        let yForm = Int((planeFlags >> 4) & 3)
        let hasLabel = planeFlags & 0x40 != 0
        guard planeFlags & 0x80 == 0, zForm != 0 else { throw DocumentStorageError.invalidContainer }

        let z = try readCoordinate(zForm)
        let x = xForm != 0 ? try readCoordinate(xForm) : nil
        let y = yForm != 0 ? try readCoordinate(yForm) : nil
        let label = hasLabel ? try readString(limit: recordLimit) : nil
        let attributeCount = try count(3)
        for _ in 0..<attributeCount {
            _ = try skipString(limit: recordLimit)
            _ = try skipString(limit: recordLimit)
        }
        let bodyByteCount = try skipString(limit: recordLimit)
        return DocumentPlaneSummary(
            z: z,
            label: label,
            x: x,
            y: y,
            attributeCount: attributeCount,
            bodyByteCount: bodyByteCount
        )
    }

    // MARK: - Primitives

    @inline(__always)
    private mutating func byte() throws -> UInt8 {
        guard position < end else { throw DocumentStorageError.lengthMismatch }
        let value = bytes[position]
        position += 1
        return value
    }

    @inline(__always)
    private mutating func variable(maximumBytes: Int = 10) throws -> Int {
        try DocumentStorageStructured.readVariable(bytes, &position, end, maximumBytes: maximumBytes)
    }

    @inline(__always)
    private mutating func count(_ minimum: Int) throws -> Int {
        let value = try variable()
        guard value <= (end - position) / minimum else { throw DocumentStorageError.lengthMismatch }
        return value
    }

    @inline(__always)
    private mutating func readCoordinate(_ form: Int) throws -> Double {
        switch form {
        case 1:
            let encoded = UInt32(try variable(maximumBytes: 4))
            let integer = Int32(bitPattern: (encoded >> 1) ^ (0 &- (encoded & 1)))
            return Double(integer)
        case 2:
            guard end - position >= 4 else { throw DocumentStorageError.lengthMismatch }
            let bits = UInt32(littleEndian: UnsafeRawPointer(bytes + position).loadUnaligned(as: UInt32.self))
            position += 4
            let value = Double(Float(bitPattern: bits))
            guard value.isFinite else {
                throw DocumentStorageError.invalidDocument("Plane coordinates must be finite.")
            }
            guard !DocumentStorageStructured.isIntegerForm(value) else {
                throw DocumentStorageError.invalidContainer
            }
            return value
        default:
            guard end - position >= 8 else { throw DocumentStorageError.lengthMismatch }
            let bits = UInt64(littleEndian: UnsafeRawPointer(bytes + position).loadUnaligned(as: UInt64.self))
            position += 8
            let value = Double(bitPattern: bits)
            guard value.isFinite else {
                throw DocumentStorageError.invalidDocument("Plane coordinates must be finite.")
            }
            guard !DocumentStorageStructured.isIntegerForm(value), Double(Float(value)) != value else {
                throw DocumentStorageError.invalidContainer
            }
            return value
        }
    }

    @inline(__always)
    private mutating func skipCoordinate(_ form: Int) throws {
        switch form {
        case 1:
            _ = try variable(maximumBytes: 4)
        case 2:
            guard end - position >= 4 else { throw DocumentStorageError.lengthMismatch }
            position += 4
        default:
            guard end - position >= 8 else { throw DocumentStorageError.lengthMismatch }
            position += 8
        }
    }

    @inline(__always)
    private mutating func skipString(limit: Int) throws -> Int {
        let length = try variable()
        guard length <= end - position else { throw DocumentStorageError.lengthMismatch }
        guard length <= limit else { throw DocumentStorageError.oversizedRecord }
        position += length
        return length
    }

    private mutating func readString(limit: Int) throws -> String {
        let length = try variable()
        guard length <= end - position else { throw DocumentStorageError.lengthMismatch }
        guard length <= limit else { throw DocumentStorageError.oversizedRecord }
        let start = position
        position += length
        return try validateAndDecodeUTF8(start: start, length: length)
    }

    private func validateAndDecodeUTF8(start: Int, length: Int) throws -> String {
        guard length > 0 else { return "" }
        let base = bytes + start
        var text = String(decoding: UnsafeBufferPointer(start: base, count: length), as: UTF8.self)
        let valid = text.withUTF8 { utf8 -> Bool in
            guard utf8.count == length, let address = utf8.baseAddress else { return false }
            return memcmp(address, base, length) == 0
        }
        guard valid else { throw DocumentStorageError.invalidUTF8 }
        return text
    }
}
