# rules_respawn

`rules_respawn` provides a Bazel rule that runs one executable and restarts it
whenever it exits with a non-zero status. A successful exit stops the
supervisor. This is useful for development servers and other long-running
processes that should recover from crashes.

## Usage

```bzl
load("@rules_respawn//:defs.bzl", "respawn")

sh_binary(
    name = "server",
    srcs = ["server.sh"],
)

respawn(
    name = "serve",
    binary = ":server",
    restart_delay_seconds = 1,
)
```

Run the supervisor with Bazel:

```console
bazel run //:serve
```

Arguments after `--` are appended to the binary's configured arguments on
every run:

```console
bazel run //:serve -- --port=8080
```

By default, retries are unlimited. `max_restarts` counts restarts after the
initial run: `-1` is unlimited, `0` runs only once, and `3` permits at most
three restarts. If the limit is exhausted, the supervisor returns the final
non-zero exit status.

The rule also supports `arguments`, `environment`, `data`,
`restart_delay_seconds`, `print_restarts`, and `run_from_workspace_root`. The
wrapped target's own `args`, `env`, runfiles, and `RunEnvironmentInfo` are
preserved.

See [the generated API documentation](doc/README.md) for the complete API.

## Installation

Add `rules_respawn` to your `MODULE.bazel` and pin the published GitHub
repository:

```bzl
bazel_dep(name = "rules_respawn", version = "0")

git_override(
    module_name = "rules_respawn",
    commit = "05f9c24853e396c037b965810df064f3d2f7ec5a",
    remote = "https://github.com/siggisim/rules_respawn.git",
)
```
