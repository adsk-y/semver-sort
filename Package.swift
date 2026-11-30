// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "semver-sort",
    products: [
        .library(name: "SemverSort", targets: ["SemverSort"]),
        .executable(name: "semver-sort", targets: ["semver-sort"]),
    ],
    targets: [
        .target(name: "SemverSort"),
        .executableTarget(name: "semver-sort", dependencies: ["SemverSort"]),
        .testTarget(name: "SemverSortTests", dependencies: ["SemverSort"]),
    ]
)
