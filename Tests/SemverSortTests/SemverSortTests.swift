import XCTest
@testable import SemverSort

final class SemverSortTests: XCTestCase {
    func testParsesSemverAndKeepsBuildMetadata() {
        let version = Semver(string: "1.2.3-alpha.1+build.7")
        XCTAssertNotNil(version)
        XCTAssertEqual(version?.major, 1)
        XCTAssertEqual(version?.minor, 2)
        XCTAssertEqual(version?.patch, 3)
        XCTAssertEqual(version?.prerelease.count, 2)
        XCTAssertEqual(version?.build, "build.7")
        XCTAssertEqual(version?.description, "1.2.3-alpha.1+build.7")
    }

    func testRejectsInvalidVersions() {
        for input in ["1.2", "v1.2.3", "1.2.03", "01.2.3", "1.2.3-", "1.2.3+", "1.2.3-a..b", "1.2.3-a_b"] {
            XCTAssertNil(Semver(string: input), "expected \(input) to be rejected")
        }
    }

    func testPrereleasePrecedenceFollowsSpecification() {
        let ordered = ["1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2", "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0"]
        let parsed = ordered.compactMap { Semver(string: $0) }
        XCTAssertEqual(parsed.count, ordered.count)
        XCTAssertEqual(parsed.sorted().map(\.description), ordered)
        XCTAssertLessThan(Semver(string: "1.0.0-1")!, Semver(string: "1.0.0-alpha")!)
    }

    func testBuildMetadataDoesNotAffectPrecedence() {
        XCTAssertEqual(Semver(string: "1.2.3+one"), Semver(string: "1.2.3+two"))
        XCTAssertFalse(Semver(string: "1.2.3+one")! < Semver(string: "1.2.3+two")!)
    }

    func testSortsNumericallyAndPreservesOriginalStrings() {
        let input = "2.0.0\n1.10.0\n1.2.10\n1.2.9\n"
        let result = SemverSorter.process(text: input, options: SortOptions())
        XCTAssertEqual(result.status, 0)
        XCTAssertNil(result.error)
        XCTAssertEqual(result.lines, ["1.2.9", "1.2.10", "1.10.0", "2.0.0"])
    }

    func testUniqueDropsEqualPrecedenceAndReverseWorks() {
        var options = SortOptions()
        options.unique = true
        let result = SemverSorter.process(
            text: "1.0.0+z\n1.0.0+a\n1.0.0\n1.0.0-rc.1\n",
            options: options
        )
        XCTAssertEqual(result.lines, ["1.0.0-rc.1", "1.0.0+z"])

        options.reverse = true
        let reversed = SemverSorter.process(text: "1.2.10\n1.2.9\n2.0.0\n", options: options)
        XCTAssertEqual(reversed.lines, ["2.0.0", "1.2.10", "1.2.9"])
    }

    func testCheckIsQuietOnSortedInputAndReportsFirstMismatch() {
        var options = SortOptions()
        options.check = true

        let good = SemverSorter.process(text: "1.0.0\n1.0.1\n2.0.0-rc.1\n2.0.0\n", options: options)
        XCTAssertEqual(good.status, 0)
        XCTAssertTrue(good.lines.isEmpty)
        XCTAssertNil(good.error)

        let bad = SemverSorter.process(text: "1.0.0\n2.0.0\n1.0.1\n", options: options)
        XCTAssertEqual(bad.status, 1)
        XCTAssertTrue(bad.lines.isEmpty)
        XCTAssertEqual(bad.error, "line 2: expected 1.0.1 but found 2.0.0")
    }

    func testInvalidLineReportsLineNumberAndStatusTwo() {
        let result = SemverSorter.process(text: "1.0.0\nnope\n2.0.0\n", options: SortOptions())
        XCTAssertEqual(result.status, 2)
        XCTAssertEqual(result.error, "line 2: invalid semantic version: nope")
        XCTAssertTrue(result.lines.isEmpty)
    }

    func testBlankLinesAreIgnored() {
        let result = SemverSorter.process(text: "\n  1.1.0 \n\n1.0.0\n", options: SortOptions())
        XCTAssertEqual(result.lines, ["1.0.0", "1.1.0"])
    }
}
