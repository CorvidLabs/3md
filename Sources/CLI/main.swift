import Foundation
import ThreeMD

// MARK: - Entry Point

let arguments = CommandLine.arguments.dropFirst()

guard let subcommand = arguments.first else {
    printUsage()
    exit(1)
}

let remainingArguments = Array(arguments.dropFirst())

switch subcommand {
case "validate":
    runValidate(arguments: remainingArguments)
case "info":
    runInfo(arguments: remainingArguments)
case "html":
    runHTML(arguments: remainingArguments)
case "links":
    runLinks(arguments: remainingArguments)
case "check-links":
    runCheckLinks(arguments: remainingArguments)
case "encode":
    runEncode(arguments: remainingArguments)
case "decode":
    runDecode(arguments: remainingArguments)
case "inspect":
    runInspect(arguments: remainingArguments)
case "bundle":
    runBundle(arguments: remainingArguments)
case "--help", "-h", "help":
    printUsage()
    exit(0)
default:
    writeStandardError("threemd: unknown subcommand '\(subcommand)'\n")
    printUsage()
    exit(1)
}


// MARK: - Subcommands

/// Parses a file and exits non-zero with the error on failure, or prints "ok".
private func runValidate(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd validate [--json] <file>")
    let source = readFile(at: fileArguments.path)
    let parser = Parser()
    do {
        _ = try parser.parse(source)
        if fileArguments.json {
            printJSON(ValidateOutput(ok: true, error: nil))
        } else {
            print("ok")
        }
    } catch {
        if fileArguments.json {
            printJSON(ValidateOutput(ok: false, error: ErrorOutput(error)))
        } else {
            writeStandardError("\(error.localizedDescription)\n")
        }
        exit(1)
    }
}

/// Prints version, axis, title, plane count, and each plane's z and label.
private func runInfo(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd info [--json] <file>")
    let document = parseDocument(at: fileArguments.path, json: fileArguments.json)

    if fileArguments.json {
        printJSON(
            InfoOutput(
                document: document,
                planeCount: document.planes.count,
                linkCount: document.links().count,
                danglingLinkCount: document.danglingLinks().count,
                graph: document.linkGraph()
            )
        )
        return
    }

    print("version: \(document.version)")
    print("axis:    \(document.axis.rawValue)")
    print("title:   \(document.title ?? "(none)")")
    print("planes:  \(document.planes.count)")

    for plane in document.planes {
        var parts = ["z=\(formatZ(plane.z))"]
        if let label = plane.label { parts.append("label=\(label)") }
        if let x = plane.x { parts.append("x=\(formatZ(x))") }
        if let y = plane.y { parts.append("y=\(formatZ(y))") }
        for key in plane.attributes.keys.sorted() {
            if let value = plane.attributes[key] { parts.append("\(key)=\(value)") }
        }
        print("  " + parts.joined(separator: " "))
    }
}

/// Prints extracted cross-plane links and a compact graph summary.
private func runLinks(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd links [--json] <file>")
    let document = parseDocument(at: fileArguments.path, json: fileArguments.json)
    let links = document.links()
    let danglingLinks = links.filter { !$0.targetExists }
    let graph = document.linkGraph()

    if fileArguments.json {
        printJSON(LinksOutput(ok: danglingLinks.isEmpty, links: links, danglingLinks: danglingLinks, graph: graph))
        return
    }

    print("links: \(links.count)")
    print("dangling: \(danglingLinks.count)")
    for link in links {
        print(linkLine(link))
    }
}

/// Validates that all cross-plane links resolve to existing planes.
private func runCheckLinks(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd check-links [--json] <file>")
    let document = parseDocument(at: fileArguments.path, json: fileArguments.json)
    let links = document.links()
    let danglingLinks = document.danglingLinks()
    let graph = document.linkGraph()

    if fileArguments.json {
        printJSON(LinksOutput(ok: danglingLinks.isEmpty, links: links, danglingLinks: danglingLinks, graph: graph))
    } else if danglingLinks.isEmpty {
        print("ok")
    } else {
        writeStandardError("dangling links: \(danglingLinks.count)\n")
        for link in danglingLinks {
            writeStandardError(linkLine(link) + "\n")
        }
    }

    if !danglingLinks.isEmpty {
        exit(1)
    }
}

/// Renders the document to HTML and prints it to stdout.
private func runHTML(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd html <file>")
    let document = parseDocument(at: fileArguments.path, json: false)
    print(HTMLRenderer().render(document), terminator: "")
}

/// Encodes a `.3md` text document into a kind-2 binary `.3mdb` container.
private func runEncode(arguments: [String]) {
    let usage = "usage: threemd encode [--compression none|lzfse] <input.3md> -o <output.3mdb>"
    var compression: DocumentCompression = .none
    var outputPath: String?
    var inputs: [String] = []
    var index = 0

    while index < arguments.count {
        let argument = arguments[index]
        if argument == "--compression" {
            index += 1
            guard index < arguments.count else {
                writeStandardError("\(usage)\n")
                exit(1)
            }
            compression = parseCompression(arguments[index])
        } else if argument.hasPrefix("--compression=") {
            compression = parseCompression(String(argument.dropFirst("--compression=".count)))
        } else if argument == "-o" || argument == "--output" {
            index += 1
            guard index < arguments.count else {
                writeStandardError("\(usage)\n")
                exit(1)
            }
            outputPath = arguments[index]
        } else if argument.hasPrefix("--output=") {
            outputPath = String(argument.dropFirst("--output=".count))
        } else {
            inputs.append(argument)
        }
        index += 1
    }

    guard inputs.count == 1, let inputPath = inputs.first, let output = outputPath else {
        writeStandardError("\(usage)\n")
        exit(1)
    }

    let data = readData(at: inputPath)
    do {
        let document = try DocumentStorageCodec.decode(data)
        let encoded = try DocumentStorageCodec.encode(document, format: .binary(compression: compression))
        writeOutputData(encoded, to: output)
    } catch {
        writeStandardError("threemd: \(error.localizedDescription)\n")
        exit(1)
    }
}

/// Decodes a `.3mdb` binary container (or `.3md` file) back to canonical `.3md` text, or extracts one plane.
private func runDecode(arguments: [String]) {
    let usage = "usage: threemd decode [--plane <z>] <input.3mdb>"
    var planeZ: Double?
    var inputs: [String] = []
    var index = 0

    while index < arguments.count {
        let argument = arguments[index]
        if argument == "--plane" {
            index += 1
            guard index < arguments.count else {
                writeStandardError("\(usage)\n")
                exit(1)
            }
            planeZ = parsePlaneZ(arguments[index])
        } else if argument.hasPrefix("--plane=") {
            planeZ = parsePlaneZ(String(argument.dropFirst("--plane=".count)))
        } else {
            inputs.append(argument)
        }
        index += 1
    }

    guard inputs.count == 1, let inputPath = inputs.first else {
        writeStandardError("\(usage)\n")
        exit(1)
    }

    let data = readData(at: inputPath)
    do {
        if let z = planeZ {
            guard let plane = try DocumentStorageCodec.decodePlane(data, z: z) else {
                writeStandardError("threemd: plane z=\(formatZ(z)) not found\n")
                exit(1)
            }
            print(renderCanonicalPlane(plane), terminator: "")
        } else {
            let document = try DocumentStorageCodec.decode(data)
            let canonical = try DocumentStorageCodec.encode(document, format: .text)
            print(String(decoding: canonical, as: UTF8.self), terminator: "")
        }
    } catch {
        writeStandardError("threemd: \(error.localizedDescription)\n")
        exit(1)
    }
}

/// Inspects a `.3mdb` container header and per-plane index without decoding plane bodies.
private func runInspect(arguments: [String]) {
    let fileArguments = parseFileArguments(arguments, usage: "usage: threemd inspect [--json] <input.3mdb>")
    let data = readData(at: fileArguments.path)

    do {
        guard let info = try DocumentStorageCodec.containerInfo(data) else {
            let message = "Input is not a binary .3mdb container."
            if fileArguments.json {
                printJSON(ValidateOutput(ok: false, error: ErrorOutput(code: "notBinary", message: message)))
            } else {
                writeStandardError("threemd: \(message)\n")
            }
            exit(1)
        }
        let planes = try DocumentStorageCodec.planeIndex(data)
        let compressionName = compressionDescription(info.compression)

        if fileArguments.json {
            printJSON(
                InspectOutput(
                    containerVersion: info.containerVersion,
                    payloadKind: info.payloadKind.rawValue,
                    payloadKindName: info.payloadKind.description,
                    compression: info.compression,
                    compressionName: compressionName,
                    encodedPayloadBytes: info.encodedPayloadByteCount,
                    decodedPayloadBytes: info.decodedPayloadByteCount,
                    checksum: info.checksum,
                    planeCount: planes.count,
                    planes: planes
                )
            )
            return
        }

        print("container:   v\(info.containerVersion)")
        print("kind:        \(info.payloadKind.description) (\(info.payloadKind.rawValue))")
        print("compression: \(compressionName) (\(info.compression))")
        print("encoded:     \(info.encodedPayloadByteCount) bytes")
        print("decoded:     \(info.decodedPayloadByteCount) bytes")
        print("planes:      \(planes.count)")
        for plane in planes {
            var parts = ["z=\(formatZ(plane.z))"]
            if let label = plane.label { parts.append("label=\(label)") }
            if let x = plane.x { parts.append("x=\(formatZ(x))") }
            if let y = plane.y { parts.append("y=\(formatZ(y))") }
            if plane.attributeCount > 0 { parts.append("attributes=\(plane.attributeCount)") }
            parts.append("bytes=\(plane.bodyByteCount)")
            print("  " + parts.joined(separator: " "))
        }
    } catch {
        if fileArguments.json {
            printJSON(ValidateOutput(ok: false, error: ErrorOutput(error)))
        } else {
            writeStandardError("threemd: \(error.localizedDescription)\n")
        }
        exit(1)
    }
}

/// Bundles multiple `.3md` files or a directory of `.3md` files into a `.3mdb` container.
private func runBundle(arguments: [String]) {
    let usage = "usage: threemd bundle [--json] [--compression none|lzfse] <dir-or-files...> -o <output.3mdb>"
    var json = false
    var compression: DocumentCompression = .none
    var outputPath: String?
    var inputs: [String] = []
    var index = 0

    while index < arguments.count {
        let argument = arguments[index]
        if argument == "--json" {
            json = true
        } else if argument == "--compression" {
            index += 1
            guard index < arguments.count else {
                writeStandardError("\(usage)\n")
                exit(1)
            }
            compression = parseCompression(arguments[index])
        } else if argument.hasPrefix("--compression=") {
            compression = parseCompression(String(argument.dropFirst("--compression=".count)))
        } else if argument == "-o" || argument == "--output" {
            index += 1
            guard index < arguments.count else {
                writeStandardError("\(usage)\n")
                exit(1)
            }
            outputPath = arguments[index]
        } else if argument.hasPrefix("--output=") {
            outputPath = String(argument.dropFirst("--output=".count))
        } else {
            inputs.append(argument)
        }
        index += 1
    }

    guard !inputs.isEmpty, let output = outputPath else {
        writeStandardError("\(usage)\n")
        exit(1)
    }

    let resolvedFiles = collectBundleFiles(from: inputs, json: json)
    guard !resolvedFiles.isEmpty else {
        let message = "No .3md files found in the supplied inputs."
        if json {
            printJSON(ValidateOutput(ok: false, error: ErrorOutput(code: "noInputs", message: message)))
        } else {
            writeStandardError("threemd: \(message)\n")
        }
        exit(1)
    }

    do {
        let firstData = readData(at: resolvedFiles[0].diskPath)
        let firstDocument = try DocumentStorageCodec.decode(firstData)
        let mode: String
        let bundledDocument: Document

        if firstDocument.metadata["3md-files"] != nil {
            mode = "composition"
            let sources = resolvedFiles.map { entry in
                DocumentFileSource(path: entry.relativePath, data: readData(at: entry.diskPath))
            }
            let result = try DocumentFileComposition.resolve(
                rootPath: resolvedFiles[0].relativePath,
                sources: sources
            )
            bundledDocument = try DocumentCompositionCodec.document(for: result.composition)
        } else {
            mode = "multi-plane"
            var rawPlanes: [(plane: Plane, stem: String)] = []
            for (fileIndex, entry) in resolvedFiles.enumerated() {
                let document: Document
                if fileIndex == 0 {
                    document = firstDocument
                } else {
                    document = try DocumentStorageCodec.decode(readData(at: entry.diskPath))
                }
                let stem = URL(fileURLWithPath: entry.diskPath).deletingPathExtension().lastPathComponent
                for plane in document.planes {
                    rawPlanes.append((plane: plane, stem: stem))
                }
            }
            var seenZ: Set<Double> = []
            var hasCollision = false
            for item in rawPlanes where !seenZ.insert(item.plane.z == 0 ? 0.0 : item.plane.z).inserted {
                hasCollision = true
                break
            }
            let planes: [Plane] = rawPlanes.enumerated().map { offset, item in
                let plane = item.plane
                let label = plane.label ?? item.stem
                return Plane(
                    z: hasCollision ? Double(offset) : plane.z,
                    label: label,
                    x: plane.x,
                    y: plane.y,
                    attributes: plane.attributes,
                    body: plane.body
                )
            }
            let fallbackTitle: String? =
                inputs.count == 1 && isDirectory(inputs[0])
                ? URL(fileURLWithPath: inputs[0]).lastPathComponent
                : nil
            bundledDocument = Document(
                version: firstDocument.version,
                axis: firstDocument.axis,
                title: firstDocument.title ?? fallbackTitle,
                metadata: firstDocument.metadata,
                preamble: firstDocument.preamble,
                planes: planes
            )
        }

        let encoded = try DocumentStorageCodec.encode(
            bundledDocument,
            format: .binary(compression: compression)
        )
        writeOutputData(encoded, to: output)

        if json {
            printJSON(
                BundleOutput(
                    ok: true,
                    mode: mode,
                    output: output,
                    inputCount: resolvedFiles.count,
                    planeCount: bundledDocument.planes.count,
                    bytes: encoded.count,
                    inputs: resolvedFiles.map(\.relativePath)
                )
            )
        } else {
            print(
                "bundled \(resolvedFiles.count) file(s) (\(bundledDocument.planes.count) planes, "
                    + "\(encoded.count) bytes) -> \(output)"
            )
        }
    } catch {
        if json {
            printJSON(ValidateOutput(ok: false, error: ErrorOutput(error)))
        } else {
            writeStandardError("threemd: \(error.localizedDescription)\n")
        }
        exit(1)
    }
}


// MARK: - Helpers

/// Parsed common file command arguments.
private struct FileArguments {
    /// File path to read, or `-` for standard input.
    let path: String
    /// Whether the command should print JSON.
    let json: Bool
}

/// JSON payload for validation.
private struct ValidateOutput: Encodable {
    /// Whether parsing succeeded.
    let ok: Bool
    /// Error details when parsing failed.
    let error: ErrorOutput?
}

/// JSON payload for `info`.
private struct InfoOutput: Encodable {
    /// The parsed document.
    let document: Document
    /// Number of planes.
    let planeCount: Int
    /// Number of cross-plane links.
    let linkCount: Int
    /// Number of dangling cross-plane links.
    let danglingLinkCount: Int
    /// Compact cross-plane link graph.
    let graph: [CrossPlaneLinkEdge]
}

/// JSON payload for link inspection commands.
private struct LinksOutput: Encodable {
    /// Whether all links resolve.
    let ok: Bool
    /// All extracted links.
    let links: [CrossPlaneLink]
    /// Links whose target plane does not exist.
    let danglingLinks: [CrossPlaneLink]
    /// Compact cross-plane link graph.
    let graph: [CrossPlaneLinkEdge]
}

/// JSON payload for `inspect`.
private struct InspectOutput: Encodable {
    /// Independent container version.
    let containerVersion: UInt16
    /// Raw payload kind byte.
    let payloadKind: UInt8
    /// Human-readable payload kind name.
    let payloadKindName: String
    /// Raw compression identifier.
    let compression: UInt8
    /// Human-readable compression name.
    let compressionName: String
    /// Declared encoded payload byte count.
    let encodedPayloadBytes: UInt64
    /// Declared uncompressed payload byte count.
    let decodedPayloadBytes: UInt64
    /// Declared CRC-32/ISO-HDLC checksum.
    let checksum: UInt32
    /// Total plane count.
    let planeCount: Int
    /// Per-plane summaries.
    let planes: [DocumentPlaneSummary]
}

/// JSON payload for `bundle`.
private struct BundleOutput: Encodable {
    /// Whether bundling succeeded.
    let ok: Bool
    /// Bundling mode (`multi-plane` or `composition`).
    let mode: String
    /// Output `.3mdb` path.
    let output: String
    /// Number of bundled input files.
    let inputCount: Int
    /// Number of planes in the bundled container.
    let planeCount: Int
    /// Total encoded container bytes.
    let bytes: Int
    /// Relative paths of bundled input files.
    let inputs: [String]
}

/// One resolved input file for `bundle`.
private struct BundleInputFile {
    /// Path on disk.
    let diskPath: String
    /// Normalized relative path used for sorting and composition ledgers.
    let relativePath: String
}

/// JSON-friendly error details.
private struct ErrorOutput: Encodable {
    /// Stable machine-readable error code.
    let code: String
    /// Human-readable message.
    let message: String
    /// 1-based source line when available.
    let line: Int?
    /// Case-specific detail when available.
    let detail: String?

    /// Creates error output with an explicit code and message.
    init(code: String, message: String) {
        self.code = code
        self.message = message
        self.line = nil
        self.detail = nil
    }

    /// Creates error output from a thrown error.
    /// - Parameter error: The error to describe.
    init(_ error: Error) {
        if let parseError = error as? ParseError {
            self.code = parseError.code
            self.message = parseError.localizedDescription
            self.line = parseError.line
            self.detail = parseError.detail
        } else {
            self.code = "error"
            self.message = error.localizedDescription
            self.line = nil
            self.detail = nil
        }
    }
}

/// Parses common `[--json] <file>` arguments.
private func parseFileArguments(_ arguments: [String], usage: String) -> FileArguments {
    var json = false
    var paths: [String] = []

    for argument in arguments {
        if argument == "--json" {
            json = true
        } else {
            paths.append(argument)
        }
    }

    guard paths.count == 1, let path = paths.first else {
        writeStandardError("\(usage)\n")
        exit(1)
    }

    return FileArguments(path: path, json: json)
}

/// Parses a 3md document from a path, exiting with an error on failure.
private func parseDocument(at path: String, json: Bool) -> Document {
    let source = readFile(at: path)
    let parser = Parser()
    do {
        return try parser.parse(source)
    } catch {
        if json {
            printJSON(ValidateOutput(ok: false, error: ErrorOutput(error)))
        } else {
            writeStandardError("\(error.localizedDescription)\n")
        }
        exit(1)
    }
}

/// Reads the file at the given path, exiting on failure. A path of `-` reads
/// from standard input. Missing files and non-UTF-8 content give distinct errors.
private func readFile(at path: String) -> String {
    if path == "-" {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self)
    }
    guard FileManager.default.fileExists(atPath: path) else {
        writeStandardError("threemd: file not found: '\(path)'\n")
        exit(1)
    }
    guard let source = try? String(contentsOf: URL(fileURLWithPath: path), encoding: .utf8) else {
        writeStandardError("threemd: cannot read '\(path)' (is it valid UTF-8?)\n")
        exit(1)
    }
    return source
}

/// Formats a `Double` z position using integer form when the value is whole.
private func formatZ(_ value: Double) -> String {
    guard value == value.rounded(), abs(value) < 1e15 else { return String(value) }
    return String(Int(value))
}

/// Formats one cross-plane link for human-readable CLI output.
private func linkLine(_ link: CrossPlaneLink) -> String {
    var parts = [
        "source=\(formatZ(link.sourceZ))",
        "target=\(formatZ(link.targetZ))",
        "status=\(link.targetExists ? "ok" : "dangling")",
    ]
    if let text = link.text {
        parts.append("text=\(text)")
    }
    return "  " + parts.joined(separator: " ")
}

/// Prints an encodable payload as pretty, sorted JSON.
private func printJSON<Payload: Encodable>(_ payload: Payload) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    do {
        let data = try encoder.encode(payload)
        guard let string = String(data: data, encoding: .utf8) else {
            writeStandardError("threemd: failed to encode JSON as UTF-8\n")
            exit(1)
        }
        print(string)
    } catch {
        writeStandardError("threemd: failed to encode JSON: \(error.localizedDescription)\n")
        exit(1)
    }
}

/// Reads raw bytes from `path`, or standard input when `path` is `-`.
private func readData(at path: String) -> Data {
    if path == "-" {
        return FileHandle.standardInput.readDataToEndOfFile()
    }
    guard FileManager.default.fileExists(atPath: path) else {
        writeStandardError("threemd: file not found: '\(path)'\n")
        exit(1)
    }
    do {
        return try Data(contentsOf: URL(fileURLWithPath: path))
    } catch {
        writeStandardError("threemd: cannot read '\(path)': \(error.localizedDescription)\n")
        exit(1)
    }
}

/// Writes binary output to `path`, or standard output when `path` is `-`.
private func writeOutputData(_ data: Data, to path: String) {
    if path == "-" {
        FileHandle.standardOutput.write(data)
        return
    }
    do {
        try data.write(to: URL(fileURLWithPath: path), options: .atomic)
    } catch {
        writeStandardError("threemd: cannot write '\(path)': \(error.localizedDescription)\n")
        exit(1)
    }
}

/// Parses `--compression` flag value (`none` or `lzfse`).
private func parseCompression(_ value: String) -> DocumentCompression {
    switch value.lowercased() {
    case "none":
        return .none
    case "lzfse":
        return .lzfse
    default:
        writeStandardError("threemd: unsupported compression '\(value)' (expected 'none' or 'lzfse')\n")
        exit(1)
    }
}

/// Parses `--plane` z coordinate value.
private func parsePlaneZ(_ value: String) -> Double {
    guard let parsed = Double(value), parsed.isFinite else {
        writeStandardError("threemd: invalid plane z coordinate '\(value)'\n")
        exit(1)
    }
    return parsed == 0 ? 0.0 : parsed
}

/// Human-readable compression name for `inspect`.
private func compressionDescription(_ rawValue: UInt8) -> String {
    switch rawValue {
    case DocumentCompression.none.rawValue: return "none"
    case DocumentCompression.lzfse.rawValue: return "lzfse"
    default: return "unknown(\(rawValue))"
    }
}

/// Renders a single plane as its canonical `@plane` directive line followed by its body.
private func renderCanonicalPlane(_ plane: Plane) -> String {
    var parts = ["@plane", "z=\(formatZ(plane.z))"]
    if let label = plane.label {
        parts.append("label=\(quoteCanonical(label))")
    }
    if let x = plane.x {
        parts.append("x=\(formatZ(x))")
    }
    if let y = plane.y {
        parts.append("y=\(formatZ(y))")
    }
    for key in plane.attributes.keys.sorted() {
        if let value = plane.attributes[key] {
            parts.append("\(key)=\(quoteCanonical(value))")
        }
    }
    let directive = parts.joined(separator: " ")
    if plane.body.isEmpty {
        return directive + "\n"
    }
    return directive + "\n" + plane.body + "\n"
}

/// Wraps `value` in double quotes, escaping `\` and `"`.
private func quoteCanonical(_ value: String) -> String {
    var escaped = "\""
    for scalar in value.unicodeScalars {
        if scalar == "\\" || scalar == "\"" { escaped.unicodeScalars.append("\\") }
        escaped.unicodeScalars.append(scalar)
    }
    escaped.append("\"")
    return escaped
}

/// Returns whether `path` is an existing directory.
private func isDirectory(_ path: String) -> Bool {
    var isDir: ObjCBool = false
    return FileManager.default.fileExists(atPath: path, isDirectory: &isDir) && isDir.boolValue
}

/// Expands directory and file arguments into a deterministically ordered list of `.3md` / `.3mdb` files.
private func collectBundleFiles(from inputs: [String], json: Bool) -> [BundleInputFile] {
    let fileManager = FileManager.default
    var collected: [BundleInputFile] = []

    for input in inputs {
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: input, isDirectory: &isDir) else {
            let message = "file not found: '\(input)'"
            if json {
                printJSON(ValidateOutput(ok: false, error: ErrorOutput(code: "notFound", message: message)))
            } else {
                writeStandardError("threemd: \(message)\n")
            }
            exit(1)
        }
        if isDir.boolValue {
            let baseURL = URL(fileURLWithPath: input).standardizedFileURL
            let basePath = baseURL.path.hasSuffix("/") ? baseURL.path : baseURL.path + "/"
            var dirFiles: [BundleInputFile] = []
            if let enumerator = fileManager.enumerator(
                at: baseURL,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            ) {
                for case let fileURL as URL in enumerator {
                    guard (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else {
                        continue
                    }
                    let ext = fileURL.pathExtension.lowercased()
                    guard ext == "3md" || ext == "3mdb" else { continue }
                    let fullPath = fileURL.standardizedFileURL.path
                    let relative =
                        fullPath.hasPrefix(basePath)
                        ? String(fullPath.dropFirst(basePath.count))
                        : fileURL.lastPathComponent
                    dirFiles.append(BundleInputFile(diskPath: fullPath, relativePath: relative))
                }
            }
            dirFiles.sort { $0.relativePath.utf8.lexicographicallyPrecedes($1.relativePath.utf8) }
            collected.append(contentsOf: dirFiles)
        } else {
            let relative = URL(fileURLWithPath: input).lastPathComponent
            collected.append(BundleInputFile(diskPath: input, relativePath: relative))
        }
    }

    return collected
}

/// Prints usage information to stdout.
private func printUsage() {
    print(
        """
        Usage: threemd <subcommand> [options] <file>

        A file of '-' reads from standard input.

        Subcommands:
          validate [--json] <file>                                    Parse a .3md file; exit non-zero on failure, else print "ok".
          info [--json] <file>                                        Print document metadata, plane count, and each plane's attributes.
          links [--json] <file>                                       Print cross-plane links and graph edges.
          check-links [--json] <file>                                 Exit non-zero when any cross-plane link is dangling.
          html <file>                                                 Render the document to HTML and print to stdout.
          encode [--compression none|lzfse] <input.3md> -o <out.3mdb> Encode .3md text into a kind-2 binary .3mdb container.
          decode [--plane <z>] <input.3mdb>                           Decode .3mdb to canonical .3md text, or extract one plane.
          inspect [--json] <input.3mdb>                               Print binary container header and per-plane summary.
          bundle [--json] [--compression none|lzfse] <paths...> -o <out.3mdb>
                                                                      Bundle .3md files or a directory into a .3mdb container.
        """
    )
}

/// Writes a message to standard error without referencing the C `stderr` global,
/// which Glibc exposes as shared mutable state that Swift 6 strict concurrency rejects.
/// Like `fputs`, a failed write (closed descriptor, broken pipe) is ignored instead of
/// trapping, so the caller's exit code is preserved.
private func writeStandardError(_ message: String) {
    let descriptor = FileHandle.standardError.fileDescriptor
    var remaining = Array(message.utf8)[...]
    while !remaining.isEmpty {
        let written = remaining.withUnsafeBytes { buffer in
            write(descriptor, buffer.baseAddress, buffer.count)
        }
        guard written > 0 else { return }
        remaining = remaining.dropFirst(written)
    }
}
