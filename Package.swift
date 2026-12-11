// swift-tools-version:5.9
// Пакет только для проверки астрономии без Xcode (Linux, macOS): swift test.
// Приложение собирается из ios/Moon.xcodeproj.
import PackageDescription

let package = Package(
    name: "MoonAstronomy",
    targets: [
        .target(name: "MoonAstronomy", path: "ios/Moon/Astronomy"),
        .testTarget(
            name: "MoonAstronomyTests",
            dependencies: ["MoonAstronomy"],
            path: "ios/MoonTests",
            sources: ["AstronomyTests.swift", "TimeAndDateReference.swift"]
        ),
    ]
)
