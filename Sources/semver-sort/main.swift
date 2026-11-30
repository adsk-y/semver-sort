import Foundation
import SemverSort

let arguments = Array(CommandLine.arguments.dropFirst())
var options = SortOptions()
var paths: [String] = []

for argument in arguments {
    switch argument {
    case "--reverse":
        options.reverse = true
    case "--unique":
        options.unique = true
    case "--check":
        options.check = true
    case "--help", "-h":
        print("usage: semver-sort [--reverse] [--unique] [--check] [FILE ...]")
        exit(0)
    default:
        if argument.hasPrefix("-") {
            fputs("error: unknown option \(argument)\n", stderr)
            exit(2)
        }
        paths.append(argument)
    }
}

var text = ""
if paths.isEmpty {
    text = String(data: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? ""
} else {
    for path in paths {
        guard let data = FileManager.default.contents(atPath: path),
              let contents = String(data: data, encoding: .utf8) else {
            fputs("error: cannot read \(path)\n", stderr)
            exit(2)
        }
        text += contents
        if !text.hasSuffix("\n") { text += "\n" }
    }
}

let result = SemverSorter.process(text: text, options: options)
if let error = result.error { fputs("error: \(error)\n", stderr) }
for line in result.lines { print(line) }
exit(result.status)
