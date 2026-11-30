import Foundation

/// A strict SemVer 2.0.0 version. Build metadata is parsed but ignored for
/// precedence, as required by the specification.
public struct Semver: Equatable, Comparable, CustomStringConvertible {
    public enum Identifier: Equatable {
        case number(Int)
        case text(String)
    }

    public let major: Int
    public let minor: Int
    public let patch: Int
    public let prerelease: [Identifier]
    public let build: String?

    public init?(string raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var main = trimmed
        var buildRaw: String? = nil

        if let plus = main.firstIndex(of: "+") {
            buildRaw = String(main[main.index(after: plus)...])
            main = String(main[..<plus])
            guard let buildRaw, Semver.isValidDotList(buildRaw) else { return nil }
        }

        var core = main
        var prereleaseRaw: String? = nil
        if let dash = main.firstIndex(of: "-") {
            prereleaseRaw = String(main[main.index(after: dash)...])
            core = String(main[..<dash])
            guard let prereleaseRaw, Semver.isValidDotList(prereleaseRaw) else { return nil }
        }

        let parts = core.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3,
              let ma = Semver.parseNumber(parts[0]),
              let mi = Semver.parseNumber(parts[1]),
              let pa = Semver.parseNumber(parts[2]) else { return nil }

        var pre: [Identifier] = []
        if let prereleaseRaw {
            for token in prereleaseRaw.split(separator: ".", omittingEmptySubsequences: false) {
                let text = String(token)
                if let number = Semver.parseNumber(text) {
                    pre.append(.number(number))
                } else if Semver.isValidIdentifier(text) {
                    pre.append(.text(text))
                } else {
                    return nil
                }
            }
        }

        major = ma
        minor = mi
        patch = pa
        prerelease = pre
        build = buildRaw
    }

    private static func parseNumber(_ value: String) -> Int? {
        guard !value.isEmpty,
              value.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
        // SemVer forbids leading zeroes in numeric identifiers.
        if value.count > 1, value.first == "0" { return nil }
        return Int(value)
    }

    private static func isValidIdentifier(_ value: String) -> Bool {
        !value.isEmpty && value.utf8.allSatisfy { byte in
            (byte >= 48 && byte <= 57) || (byte >= 65 && byte <= 90) ||
            (byte >= 97 && byte <= 122) || byte == 45
        }
    }

    private static func isValidDotList(_ value: String) -> Bool {
        !value.isEmpty && value.split(separator: ".", omittingEmptySubsequences: false)
            .allSatisfy { isValidIdentifier(String($0)) }
    }

    public static func == (lhs: Semver, rhs: Semver) -> Bool {
        lhs.major == rhs.major && lhs.minor == rhs.minor && lhs.patch == rhs.patch &&
            lhs.prerelease == rhs.prerelease
    }

    public static func < (lhs: Semver, rhs: Semver) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }

        if lhs.prerelease.isEmpty && !rhs.prerelease.isEmpty { return false }
        if !lhs.prerelease.isEmpty && rhs.prerelease.isEmpty { return true }

        for (left, right) in zip(lhs.prerelease, rhs.prerelease) {
            if left == right { continue }
            switch (left, right) {
            case (.number(let a), .number(let b)): return a < b
            case (.number, .text): return true
            case (.text, .number): return false
            case (.text(let a), .text(let b)): return a < b
            }
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }

    public var description: String {
        var value = "\(major).\(minor).\(patch)"
        if !prerelease.isEmpty {
            let ids = prerelease.map { id -> String in
                switch id {
                case .number(let number): return String(number)
                case .text(let text): return text
                }
            }
            value += "-" + ids.joined(separator: ".")
        }
        if let build { value += "+" + build }
        return value
    }
}
