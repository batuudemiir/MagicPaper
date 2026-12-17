// swift-tools-version:5.9
// ONNX Runtime for iOS, local package (17 Aralık 2026).
//
// microsoft/onnxruntime-swift-package-manager is gone, so this rebuilds what it was:
// the official Objective-C wrapper (`objectivec/`, MIT, copied from microsoft/onnxruntime
// v1.32.0 without the training API) on top of the official `onnxruntime.xcframework`.
// The xcframework is too big for git (~150 MB): `Scripts/fetch_onnxruntime.sh` takes it
// from Microsoft's signed NuGet package (Microsoft.ML.OnnxRuntime 1.32.0, sha256-checked)
// and puts it next to this file. CI runs the script before resolving packages.
import PackageDescription

let package = Package(
    name: "OnnxRuntime",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "onnxruntime", targets: ["OnnxRuntimeBindings"]),
    ],
    targets: [
        .target(
            name: "OnnxRuntimeBindings",
            dependencies: ["onnxruntime"],
            path: "objectivec",
            exclude: ["ReadMe.md"],
            cxxSettings: [
                .define("SPM_BUILD"),
                .unsafeFlags(["-fobjc-arc-exceptions"]),
            ],
            // Statik onnxruntime CoreML önbelleği için sqlite3 ister.
            linkerSettings: [.linkedLibrary("c++"), .linkedLibrary("sqlite3"), .linkedFramework("CoreML")]
        ),
        .binaryTarget(name: "onnxruntime", path: "onnxruntime.xcframework"),
    ],
    cxxLanguageStandard: .cxx17
)
