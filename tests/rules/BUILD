load("@rules_nu//nu:rules.bzl", "nu_library")

exports_files(glob(["data/*"]))

exports_files(glob(["srcs/*"]))

exports_files(glob(["fixtures/*"]))

nu_library(
    name = "math",
    srcs = ["modules/math.nu"],
    visibility = ["//:__subpackages__"],
)

# On Linux x86_64, exercise the wrappers and genrules on the local worker
# while also building standalone binaries for ARM64 (Bazel 9):
# bazel test --platforms=//:linux_arm64 --repo_contents_cache= \
#   --@bazel_tools//tools/test:incompatible_use_default_test_toolchain=false //...
platform(
    name = "linux_arm64",
    constraint_values = [
        "@platforms//cpu:aarch64",
        "@platforms//os:linux",
    ],
)
