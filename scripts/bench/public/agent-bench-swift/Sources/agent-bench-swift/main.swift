// Public-evidence measurement for REQ-ThreeMD-048 (Swift).
//
// Same five measurements as the other languages over the pinned agent corpus:
// text parse, text encode, kind-2 decode, kind-2 encode, and single-plane
// selection (z=500) through the existing public API. Prints METRIC lines.
// Method: one warm-up, probe-chosen repetitions (>= 20 ms per timed pass),
// median of N samples (default 5).
//
// Usage: agent-bench-swift --corpus FILE [--samples N]

import Dispatch
import Foundation
import ThreeMD

func nowSeconds() -> Double {
    Double(DispatchTime.now().uptimeNanoseconds) / 1e9
}

let mib = 1_048_576.0
let probeTarget = 0.020
let selectZ = 500.0

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("agent-bench-swift: \(message)\n".utf8))
    exit(1)
}

var corpusPath: String?
var samples = 5
var args = Array(CommandLine.arguments.dropFirst())
var index = 0
while index < args.count {
    switch args[index] {
    case "--corpus":
        index += 1
        guard index < args.count else { fail("--corpus needs a value") }
        corpusPath = args[index]
    case "--samples":
        index += 1
        guard index < args.count, let value = Int(args[index]) else { fail("--samples needs a number") }
        samples = value
    default:
        fail("unknown argument \(args[index])")
    }
    index += 1
}
guard let corpusPath, let data = FileManager.default.contents(atPath: corpusPath) else {
    fail("missing or unreadable --corpus")
}
guard let text = String(data: data, encoding: .utf8) else { fail("corpus is not valid UTF-8") }
let bytes = Double(data.count)

let parser = Parser()
let document: Document
do {
    document = try parser.parse(text)
} catch {
    fail("parse: \(error)")
}
guard document.planes.contains(where: { $0.z == selectZ }) else { fail("corpus has no plane with z=\(selectZ)") }
let kind2: Data
do {
    kind2 = try DocumentStorageCodec.encode(document, format: .binary(compression: .none))
} catch {
    fail("kind2 encode: \(error)")
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    let count = sorted.count
    return count % 2 == 1 ? sorted[count / 2] : (sorted[count / 2 - 1] + sorted[count / 2]) / 2
}

// Each operation returns its wall time in seconds for one pass.
let operations: [(name: String, run: () throws -> Double)] = [
    ("text_parse", {
        let started = nowSeconds()
        _ = try parser.parse(text)
        return nowSeconds() - started
    }),
    ("kind2_decode", {
        let started = nowSeconds()
        _ = try DocumentStorageCodec.decode(kind2)
        return nowSeconds() - started
    }),
    ("text_encode", {
        let started = nowSeconds()
        _ = try DocumentStorageCodec.encode(document, format: .text)
        return nowSeconds() - started
    }),
    ("kind2_encode", {
        let started = nowSeconds()
        _ = try DocumentStorageCodec.encode(document, format: .binary(compression: .none))
        return nowSeconds() - started
    }),
]

// Warm-up.
for operation in operations {
    do { _ = try operation.run() } catch { fail("\(operation.name): \(error)") }
}

var medians: [Double] = []
for operation in operations {
    var onePass: Double = 0
    do { onePass = max(try operation.run(), 0.000001) } catch { fail("\(operation.name): \(error)") }
    let reps = max(Int((probeTarget / onePass).rounded(.up)), 1)
    var times: [Double] = []
    for _ in 0 ..< samples {
        let started = nowSeconds()
        for _ in 0 ..< reps {
            do { _ = try operation.run() } catch { fail("\(operation.name): \(error)") }
        }
        times.append((nowSeconds() - started) / Double(reps))
    }
    medians.append(median(times))
}

func selectOnce(withParse: Bool) throws -> Double {
    let started = nowSeconds()
    let source = withParse ? try parser.parse(text) : document
    let found = source.planes.contains { $0.z == selectZ }
    let elapsed = nowSeconds() - started
    guard found else { fail("selection lost the plane") }
    return elapsed
}

var selectTimes: [Double] = []
var totalTimes: [Double] = []
for _ in 0 ..< samples {
    selectTimes.append(try selectOnce(withParse: false) * 1000)
    totalTimes.append(try selectOnce(withParse: true) * 1000)
}

print("corpus: \(corpusPath) (\(data.count) bytes, \(document.planes.count) planes)")
for (position, operation) in operations.enumerated() {
    print("METRIC swift_\(operation.name)_MiB_s=" + String(format: "%.3f", bytes / mib / medians[position]))
}
print("METRIC swift_plane_select_ms=" + String(format: "%.4f", median(selectTimes)))
print("METRIC swift_plane_select_total_ms=" + String(format: "%.4f", median(totalTimes)))
