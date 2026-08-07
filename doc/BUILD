load("@bazel_skylib//rules:diff_test.bzl", "diff_test")
load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@io_bazel_stardoc//stardoc:stardoc.bzl", "stardoc")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")

stardoc(
    name = "defs_doc",
    out = "defs.gen.md",
    input = "//:defs.bzl",
    tags = ["no-cache"],
    deps = ["//:defs"],
)

write_file(
    name = "gen_update",
    out = "update.sh",
    content = [
        "#!/usr/bin/env bash",
        "set -euo pipefail",
        "cp -fv doc/defs.gen.md \"$BUILD_WORKSPACE_DIRECTORY/doc/README.md\"",
    ],
)

sh_binary(
    name = "update",
    srcs = ["update.sh"],
    data = ["defs.gen.md"],
)

diff_test(
    name = "check_defs",
    failure_message = "\nPlease update the docs by running\n    bazel run //doc:update",
    file1 = "defs.gen.md",
    file2 = "README.md",
)
