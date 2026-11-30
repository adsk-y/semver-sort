# semver-sort

A small Swift package (library + CLI) that sorts [SemVer 2.0.0](https://semver.org/)
versions correctly. It compares numeric components as integers, implements the
prerelease precedence rules, and ignores build metadata for ordering. No dependencies.

## CLI

```sh
printf '2.0.0\n1.10.0\n1.2.10\n1.2.9\n' | swift run semver-sort
# 1.2.9
# 1.2.10
# 1.10.0
# 2.0.0

swift run semver-sort versions.txt --reverse
swift run semver-sort versions.txt --unique
```

`--check` is designed for CI: it prints nothing and exits `0` when the input is
already sorted, or `1` with the first offending line when it is not. An invalid
version exits `2` with the line number. Input may be stdin or one or more files.

## Library

```swift
import SemverSort

let versions = ["1.0.0-rc.1", "2.0.0", "1.0.0"].compactMap { Semver(string: $0) }
let sorted = versions.sorted()          // 1.0.0-rc.1, 1.0.0, 2.0.0
let result = SemverSorter.process(text: "2.0.0\n1.0.0\n", options: SortOptions())
```

`SemverSorter.process` keeps the original input strings, so formatting is never
silently rewritten.

## Tests

```sh
swift test
```

## License

MIT — see [LICENSE](LICENSE).
