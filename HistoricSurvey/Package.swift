// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HistoricSurvey",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "HistoricSurvey",
            targets: ["HistoricSurvey"]
        )
    ],
    targets: [
        .target(
            name: "HistoricSurvey",
            dependencies: [],
            path: "Sources/HistoricSurvey"
        ),
        .testTarget(
            name: "HistoricSurveyTests",
            dependencies: ["HistoricSurvey"],
            path: "Tests/HistoricSurveyTests"
        )
    ]
)
