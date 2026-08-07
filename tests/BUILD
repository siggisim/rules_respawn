load("@rules_shell//shell:sh_binary.bzl", "sh_binary")
load("@rules_shell//shell:sh_test.bzl", "sh_test")
load("//:defs.bzl", "respawn")

sh_binary(
    name = "flaky",
    srcs = ["flaky.sh"],
    args = ["target-argument"],
    env = {"TARGET_ENV": "target-value"},
)

respawn(
    name = "eventually_succeeds",
    arguments = ["rule-argument"],
    binary = ":flaky",
    environment = {
        "FAILURES_BEFORE_SUCCESS": "2",
        "RULE_ENV": "rule-value",
    },
)

respawn(
    name = "limited_restarts",
    arguments = ["rule-argument"],
    binary = ":flaky",
    environment = {
        "FAILURES_BEFORE_SUCCESS": "10",
        "RULE_ENV": "rule-value",
    },
    max_restarts = 2,
    print_restarts = False,
)

respawn(
    name = "restarts_disabled",
    arguments = ["rule-argument"],
    binary = ":flaky",
    environment = {
        "FAILURES_BEFORE_SUCCESS": "1",
        "RULE_ENV": "rule-value",
    },
    max_restarts = 0,
)

sh_test(
    name = "test",
    srcs = ["test.sh"],
    data = [
        ":eventually_succeeds",
        ":limited_restarts",
        ":restarts_disabled",
    ],
)
