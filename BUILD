load("@bazel_skylib//:bzl_library.bzl", "bzl_library")

exports_files(
    glob(["*.bzl"]),
    visibility = ["//doc:__pkg__"],
)

bzl_library(
    name = "defs",
    srcs = ["defs.bzl"],
    visibility = ["//visibility:public"],
    deps = [":respawn"],
)

bzl_library(
    name = "respawn",
    srcs = ["respawn.bzl"],
    visibility = ["//visibility:public"],
    deps = [
        "//internal:constants",
        "@bazel_skylib//lib:shell",
    ],
)
