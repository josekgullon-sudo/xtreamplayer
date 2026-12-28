// swift-tools-version: 5.9
import PackageDescription

// Binario oficial de VideoLAN. No se guarda en el repositorio: Xcode lo baja
// al generar el proyecto. El checksum es el del Package.swift de vlckit.
let package = Package(
    name: "VLCKit",
    platforms: [
        .iOS(.v15),
        .tvOS(.v15),
    ],
    products: [
        .library(name: "VLCKit", targets: ["VLCKit"]),
    ],
    targets: [
        .binaryTarget(
            name: "VLCKit",
            url: "https://download.videolan.org/cocoapods/prod/VLCKit-4.0-20261217-1231.zip",
            checksum: "e591ce378ebcb8ee3f8d1317b880cfd9aa40d52a5572a1cf322c8b90de681270"
        ),
    ]
)
