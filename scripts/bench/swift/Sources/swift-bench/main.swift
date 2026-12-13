import Foundation
import ThreeMD

// Method mirrors scripts/bench/rust-bench: inputs are read once, every
// operation gets a warm-up pass, then `--samples` timed samples per input are
// aggregated and the per-operation median times drive the MiB/s report. The
// corpus rounds use the same three inputs as the Rust harness: synthetic-2000,
// sculpt-4096, and the 293 Examples/*.3md files as one aggregate.

struct Input {
    let name: String
    let bytes: [UInt8]
    let text: String
    let document: Document
    let kind2: [UInt8]
}

func loadInputs(benchDir: String) throws -> [Input] {
    var inputs: [Input] = []
    for name in ["synthetic-2000.3md", "sculpt-4096.3md"] {
        let url = URL(fileURLWithPath: benchDir).appendingPathComponent(name)
        let bytes = [UInt8](try Data(contentsOf: url))
        let text = String(decoding: bytes, as: UTF8.self)
        let document = try Parser().parse(text)
        let kind2 = [UInt8](try DocumentStorageCodec.encode(document, format: .binary(compression: .none)))
        inputs.append(Input(name: name, bytes: bytes, text: text, document: document, kind2: kind2))
    }
    let examplesDir = URL(fileURLWithPath: benchDir).deletingLastPathComponent()
        .appendingPathComponent("Examples")
    let files = try FileManager.default.contentsOfDirectory(at: examplesDir, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "3md" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    for file in files {
        let bytes = [UInt8](try Data(contentsOf: file))
        let text = String(decoding: bytes, as: UTF8.self)
        let document = try Parser().parse(text)
        let kind2 = [UInt8](try DocumentStorageCodec.encode(document, format: .binary(compression: .none)))
        inputs.append(Input(name: "examples/" + file.lastPathComponent, bytes: bytes, text: text, document: document, kind2: kind2))
    }
    return inputs
}

// A volatile sink so no operation is optimized away.
nonisolated(unsafe) var sink = 0

func timeOperation(_ body: () throws -> Int) throws -> Double {
    let start = DispatchTime.now()
    let value = try body()
    let end = DispatchTime.now()
    sink &+= value
    return Double(end.uptimeNanoseconds - start.uptimeNanoseconds) / 1e9
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    let mid = sorted.count / 2
    return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
}

func report(_ label: String, bytes: Int, seconds: Double) -> Double {
    let mib = Double(bytes) / (1024 * 1024)
    let rate = mib / seconds
    print("  \(label): \(String(format: "%.2f", rate)) MiB/s")
    return rate
}

nonisolated(unsafe) var onlyOpsStorage: Set<String> = []

func enabled(_ name: String) -> Bool { onlyOpsStorage.isEmpty || onlyOpsStorage.contains(name) }

let arguments = Array(CommandLine.arguments.dropFirst())
var samples = 7
var benchDir = "bench"
var iterator = arguments.makeIterator()
while let argument = iterator.next() {
    switch argument {
    case "--samples":
        if let value = iterator.next(), let parsed = Int(value) { samples = parsed }
    case "--bench-dir":
        if let value = iterator.next() { benchDir = value }
    case "--ops":
        if let value = iterator.next() { onlyOpsStorage = Set(value.split(separator: ",").map(String.init)) }
    default:
        break
    }
}

let inputs = try loadInputs(benchDir: benchDir)
print("swift-bench: \(inputs.count) inputs, \(samples) samples each")

var legacyTotals: [Double] = []
var kind2DecodeTotals: [Double] = []
var textEncodeTotals: [Double] = []
var kind2EncodeTotals: [Double] = []
var legacyBytes = 0
var kind2DecodeBytes = 0
var textEncodeBytes = 0
var kind2EncodeBytes = 0

for input in inputs {
    let isCorpus = input.name.hasPrefix("examples/")
    if !isCorpus { print("\(input.name): \(input.bytes.count) bytes") }

    // Warm-up passes.
    if enabled("legacy") { _ = try timeOperation { [input] in try Parser().parse(input.text).planes.count } }
    if enabled("kind2-decode") { _ = try timeOperation { [input] in try DocumentStorageCodec.decode(Data(input.kind2)).planes.count } }
    if enabled("text-encode") { _ = try timeOperation { [input] in try DocumentStorageCodec.encode(input.document, format: .text).count } }
    if enabled("kind2-encode") { _ = try timeOperation { [input] in try DocumentStorageCodec.encode(input.document, format: .binary(compression: .none)).count } }

    var legacyTimes: [Double] = []
    var kind2DecodeTimes: [Double] = []
    var textEncodeTimes: [Double] = []
    var kind2EncodeTimes: [Double] = []
    for _ in 0..<samples {
        if enabled("legacy") { legacyTimes.append(try timeOperation { [input] in try Parser().parse(input.text).planes.count }) }
        if enabled("kind2-decode") { kind2DecodeTimes.append(try timeOperation { [input] in try DocumentStorageCodec.decode(Data(input.kind2)).planes.count }) }
        if enabled("text-encode") { textEncodeTimes.append(try timeOperation { [input] in try DocumentStorageCodec.encode(input.document, format: .text).count }) }
        if enabled("kind2-encode") { kind2EncodeTimes.append(try timeOperation { [input] in try DocumentStorageCodec.encode(input.document, format: .binary(compression: .none)).count }) }
    }

    let legacy = median(legacyTimes)
    let kind2Decode = median(kind2DecodeTimes)
    let textEncode = median(textEncodeTimes)
    let kind2Encode = median(kind2EncodeTimes)
    if !isCorpus {
        report("legacy_parse", bytes: input.text.utf8.count, seconds: legacy)
        report("kind2_decode", bytes: input.kind2.count, seconds: kind2Decode)
        report("text_encode", bytes: input.text.utf8.count, seconds: textEncode)
        report("kind2_encode", bytes: input.kind2.count, seconds: kind2Encode)
    }

    legacyTotals.append(legacy)
    kind2DecodeTotals.append(kind2Decode)
    textEncodeTotals.append(textEncode)
    kind2EncodeTotals.append(kind2Encode)
    legacyBytes += input.text.utf8.count
    kind2DecodeBytes += input.kind2.count
    textEncodeBytes += input.text.utf8.count
    kind2EncodeBytes += input.kind2.count
}

func mibPerSecond(bytes: Int, times: [Double]) -> Double {
    // The totals span every input; each input contributed its median time.
    let total = times.reduce(0, +)
    return (Double(bytes) / (1024 * 1024)) / total
}

let legacyRate = enabled("legacy") ? mibPerSecond(bytes: legacyBytes, times: legacyTotals) : 0
let kind2DecodeRate = enabled("kind2-decode") ? mibPerSecond(bytes: kind2DecodeBytes, times: kind2DecodeTotals) : 0
let textEncodeRate = enabled("text-encode") ? mibPerSecond(bytes: textEncodeBytes, times: textEncodeTotals) : 0
let kind2EncodeRate = enabled("kind2-encode") ? mibPerSecond(bytes: kind2EncodeBytes, times: kind2EncodeTotals) : 0

print("METRIC swift_legacy_parse_MiB_s=\(String(format: "%.3f", legacyRate))")
print("METRIC swift_kind2_decode_MiB_s=\(String(format: "%.3f", kind2DecodeRate))")
print("METRIC swift_text_encode_MiB_s=\(String(format: "%.3f", textEncodeRate))")
print("METRIC swift_kind2_encode_MiB_s=\(String(format: "%.3f", kind2EncodeRate))")
print("sink \(sink)")
