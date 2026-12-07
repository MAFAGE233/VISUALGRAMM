load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "VisualMode",
    module_name = "VisualMode",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        "//submodules/SSignalKit/SwiftSignalKit",
        "//submodules/Display",
        "//submodules/LegacyUI",
        "//submodules/AccountContext",
        "//submodules/TelegramCore",
    ],
    visibility = [
        "//visibility:public",
    ],
)
