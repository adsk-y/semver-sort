import Foundation

public struct SortOptions {
    public var reverse = false
    public var unique = false
    public var check = false

    public init() {}
}

public struct ProcessResult {
    public let lines: [String]
    public let error: String?
    public let status: Int32

    public init(lines: [String] = [], error: String? = nil, status: Int32 = 0) {
        self.lines = lines
        self.error = error
        self.status = status
    }
}

private struct Entry {
    let version: Semver
    let original: String
    let line: Int
}

public enum SemverSorter {
    /// Sorts one version per non-empty line. Returns the exact input strings so
    /// the CLI never rewrites a user's formatting.
    public static func process(text: String, options: SortOptions) -> ProcessResult {
        let rawLines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var entries: [Entry] = []

        for (index, rawLine) in rawLines.enumerated() {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            guard let version = Semver(string: trimmed) else {
                return ProcessResult(
                    error: "line \(index + 1): invalid semantic version: \(trimmed)",
                    status: 2
                )
            }
            entries.append(Entry(version: version, original: trimmed, line: index + 1))
        }

        // Stable on purpose: equal-precedence versions keep input order.
        let sorted = entries.sorted {
            if $0.version == $1.version { return $0.line < $1.line }
            return $0.version < $1.version
        }

        var result = sorted
        if options.unique {
            var deduped: [Entry] = []
            for entry in sorted {
                if let last = deduped.last, last.version == entry.version { continue }
                deduped.append(entry)
            }
            result = deduped
        }
        if options.reverse { result.reverse() }

        let output = result.map(\.original)

        if options.check {
            let input = entries.map(\.original)
            if input == output { return ProcessResult(status: 0) }
            for (index, pair) in zip(input, output).enumerated() {
                if pair.0 != pair.1 {
                    return ProcessResult(
                        error: "line \(index + 1): expected \(pair.1) but found \(pair.0)",
                        status: 1
                    )
                }
            }
            return ProcessResult(
                error: "line \(min(input.count, output.count) + 1): unexpected extra version",
                status: 1
            )
        }

        return ProcessResult(lines: output)
    }
}
