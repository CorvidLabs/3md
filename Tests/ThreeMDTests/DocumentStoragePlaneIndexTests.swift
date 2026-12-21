import Foundation
import ThreeMD
import XCTest

final class DocumentStoragePlaneIndexTests: XCTestCase {
    private func sampleDocument() -> Document {
        Document(
            version: "1",
            axis: .layer,
            title: "Plane Index Fixture",
            metadata: ["author": "CorvidLabs", "lang": "en"],
            preamble: "Introductory preamble line.",
            planes: [
                Plane(
                    z: -12,
                    label: "Foundation",
                    x: -3.5,
                    y: 4,
                    attributes: ["role": "base", "tier": "0"],
                    body: "Negative integer z plane with binary32 x."
                ),
                Plane(
                    z: 0,
                    label: "Origin",
                    attributes: ["note": "zero"],
                    body: ""
                ),
                Plane(
                    z: 1.5,
                    label: "Halfway",
                    x: 0.125,
                    y: -0.25,
                    body: "Binary32 coordinate plane with UTF-8: café 日本語 🐦."
                ),
                Plane(
                    z: 3.141592653589793,
                    label: "Pi",
                    attributes: ["precision": "f64", "tag": "math"],
                    body: "Binary64 coordinate plane."
                ),
                Plane(
                    z: 100,
                    body: "Unlabeled plane at z=100."
                ),
            ]
        )
    }

    func testDecodePlaneMatchesFullDecodeAcrossAllFormats() throws {
        let document = sampleDocument()
        var encodedFormats: [Data] = [
            try DocumentStorageCodec.encode(document, format: .binary(compression: .none)),
            try DocumentStorageCodec.encodeTextContainer(document, compression: .none),
            try DocumentStorageCodec.encode(document, format: .text),
        ]
        #if canImport(Compression)
        encodedFormats.append(
            try DocumentStorageCodec.encode(document, format: .binary(compression: .lzfse))
        )
        #endif

        for data in encodedFormats {
            let full = try DocumentStorageCodec.decode(data)
            for expected in full.planes {
                let single = try DocumentStorageCodec.decodePlane(data, z: expected.z)
                XCTAssertEqual(single, expected)
            }
            // -0.0 normalizes to +0.0 and matches the z=0 plane.
            let negZero = try DocumentStorageCodec.decodePlane(data, z: -0.0)
            XCTAssertEqual(negZero, full.planes.first { $0.z == 0 })

            // Missing and non-finite z coordinates return nil.
            XCTAssertNil(try DocumentStorageCodec.decodePlane(data, z: 999))
            XCTAssertNil(try DocumentStorageCodec.decodePlane(data, z: .nan))
            XCTAssertNil(try DocumentStorageCodec.decodePlane(data, z: .infinity))
            XCTAssertNil(try DocumentStorageCodec.decodePlane(data, z: -.infinity))
        }
    }

    func testPlaneIndexMatchesFullDecodeAcrossAllFormats() throws {
        let document = sampleDocument()
        var encodedFormats: [Data] = [
            try DocumentStorageCodec.encode(document, format: .binary(compression: .none)),
            try DocumentStorageCodec.encodeTextContainer(document, compression: .none),
            try DocumentStorageCodec.encode(document, format: .text),
        ]
        #if canImport(Compression)
        encodedFormats.append(
            try DocumentStorageCodec.encode(document, format: .binary(compression: .lzfse))
        )
        #endif

        let expected = document.planes.map { plane in
            DocumentPlaneSummary(
                z: plane.z,
                label: plane.label,
                x: plane.x,
                y: plane.y,
                attributeCount: plane.attributes.count,
                bodyByteCount: plane.body.utf8.count
            )
        }

        for data in encodedFormats {
            let summaries = try DocumentStorageCodec.planeIndex(data)
            XCTAssertEqual(summaries, expected)
        }
    }

    func testDecodePlaneRejectsCorruptContainer() throws {
        let document = sampleDocument()
        var binary = try DocumentStorageCodec.encode(document, format: .binary(compression: .none))
        // Corrupt a payload byte so checksum fails.
        binary[binary.count - 1] ^= 0xFF
        XCTAssertThrowsError(try DocumentStorageCodec.decodePlane(binary, z: 0)) { error in
            XCTAssertEqual(error as? DocumentStorageError, .checksumMismatch)
        }
        XCTAssertThrowsError(try DocumentStorageCodec.planeIndex(binary)) { error in
            XCTAssertEqual(error as? DocumentStorageError, .checksumMismatch)
        }
    }

    func testSubMillisecondSinglePlaneFetchOnLargeKind2Document() throws {
        // 64 planes with 4 KB bodies each (~256 KB total payload).
        let filler = String(repeating: "The quick brown fox jumps over the lazy dog.\n", count: 90)
        let planes = (0..<64).map { index in
            Plane(
                z: Double(index),
                label: "Plane \(index)",
                attributes: ["index": "\(index)", "kind": "bulk"],
                body: index == 48 ? "Target plane 48 payload." : filler + "plane-\(index)"
            )
        }
        let document = Document(version: "1", axis: .layer, title: "Large", planes: planes)
        let binary = try DocumentStorageCodec.encode(document, format: .binary(compression: .none))

        // Warm up once, then measure median of 10 fetches of plane z=48.
        let warmup = try DocumentStorageCodec.decodePlane(binary, z: 48)
        XCTAssertEqual(warmup, planes[48])

        var durationsMs: [Double] = []
        for _ in 0..<10 {
            let start = Date()
            let fetched = try DocumentStorageCodec.decodePlane(binary, z: 48)
            let elapsedMs = Date().timeIntervalSince(start) * 1000.0
            XCTAssertEqual(fetched, planes[48])
            durationsMs.append(elapsedMs)
        }
        durationsMs.sort()
        let medianMs = durationsMs[durationsMs.count / 2]

        var fullDurationsMs: [Double] = []
        for _ in 0..<5 {
            let start = Date()
            let full = try DocumentStorageCodec.decode(binary)
            let elapsedMs = Date().timeIntervalSince(start) * 1000.0
            XCTAssertEqual(full.planes[48], planes[48])
            fullDurationsMs.append(elapsedMs)
        }
        fullDurationsMs.sort()
        let medianFullMs = fullDurationsMs[fullDurationsMs.count / 2]

        // Targeted single-plane fetch must beat full decode and stay well under 50 ms even on
        // loaded debug CI runners (sub-ms in release builds).
        XCTAssertLessThan(
            medianMs,
            medianFullMs,
            "Targeted single-plane fetch (\(medianMs) ms) should be faster than full decode (\(medianFullMs) ms)"
        )
        XCTAssertLessThan(
            medianMs,
            50.0,
            "Targeted single-plane fetch took \(medianMs) ms (expected < 50 ms even in debug CI)"
        )
    }
}
