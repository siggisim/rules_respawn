"""Implementation of the respawn rule.

The generated-instructions and runfiles-aware launcher pattern is adapted from
rules_multirun.
"""

load("@bazel_skylib//lib:shell.bzl", "shell")
load("//internal:constants.bzl", "RUNFILES_PREFIX", "rlocation_path")

_BinaryArgsEnvInfo = provider(
    doc = "Arguments and environment declared by an executable target.",
    fields = ["args", "env"],
)

def _binary_args_env_aspect_impl(target, ctx):
    if _BinaryArgsEnvInfo in target:
        return []

    is_executable = target.files_to_run != None and target.files_to_run.executable != None
    args = getattr(ctx.rule.attr, "args", [])
    env = dict(getattr(ctx.rule.attr, "env", {}))

    if RunEnvironmentInfo in target:
        env.update(target[RunEnvironmentInfo].environment)

    if not is_executable or not (args or env):
        return []

    expansion_targets = getattr(ctx.rule.attr, "data", [])
    if expansion_targets:
        args = [ctx.expand_location(arg, expansion_targets) for arg in args]
        env = {
            name: ctx.expand_location(value, expansion_targets)
            for name, value in env.items()
        }

    return [_BinaryArgsEnvInfo(args = args, env = env)]

_binary_args_env_aspect = aspect(
    implementation = _binary_args_env_aspect_impl,
)

def _respawn_impl(ctx):
    if ctx.attr.max_restarts < -1:
        fail("'max_restarts' must be -1 or greater", attr = "max_restarts")
    if ctx.attr.restart_delay_seconds < 0:
        fail("'restart_delay_seconds' must be non-negative", attr = "restart_delay_seconds")

    binary = ctx.attr.binary
    binary_info = binary[DefaultInfo]
    if binary_info.files_to_run == None:
        fail("%s is not executable" % binary.label, attr = "binary")
    binary_exe = binary_info.files_to_run.executable
    if binary_exe == None:
        fail("%s does not have an executable file" % binary.label, attr = "binary")

    args = []
    env = {}
    if _BinaryArgsEnvInfo in binary:
        args.extend(binary[_BinaryArgsEnvInfo].args)
        env.update(binary[_BinaryArgsEnvInfo].env)

    args.extend([
        ctx.expand_location(arg, targets = ctx.attr.data)
        for arg in ctx.attr.arguments
    ])
    env.update({
        name: ctx.expand_location(value, targets = ctx.attr.data)
        for name, value in ctx.attr.environment.items()
    })

    runner_info = ctx.attr._runner[DefaultInfo]
    runner_exe = runner_info.files_to_run.executable
    instructions_file = ctx.actions.declare_file(ctx.label.name + ".json")
    ctx.actions.write(
        output = instructions_file,
        content = json.encode(struct(
            args = args,
            binary = binary_exe.short_path,
            binary_label = str(binary.label),
            env = env,
            max_restarts = ctx.attr.max_restarts,
            print_restarts = ctx.attr.print_restarts,
            restart_delay_seconds = ctx.attr.restart_delay_seconds,
            run_from_workspace_root = ctx.attr.run_from_workspace_root,
            workspace_name = ctx.workspace_name,
        )),
    )

    script = """\
respawn_script="$(rlocation {})"
instructions="$(rlocation {})"
exec "$respawn_script" "$instructions" "$@"
""".format(
        shell.quote(rlocation_path(ctx, runner_exe)),
        shell.quote(rlocation_path(ctx, instructions_file)),
    )
    out_file = ctx.actions.declare_file(ctx.label.name + ".bash")
    ctx.actions.write(
        output = out_file,
        content = RUNFILES_PREFIX + script,
        is_executable = True,
    )

    transitive_runfiles = [
        ctx.attr._bash_runfiles[DefaultInfo].default_runfiles,
        runner_info.default_runfiles,
    ]
    if binary_info.default_runfiles != None:
        transitive_runfiles.append(binary_info.default_runfiles)
    for data_dep in ctx.attr.data:
        if data_dep[DefaultInfo].default_runfiles != None:
            transitive_runfiles.append(data_dep[DefaultInfo].default_runfiles)

    runfiles = ctx.runfiles(
        files = [instructions_file, runner_exe, binary_exe] + ctx.files.data,
    ).merge_all(transitive_runfiles)

    return [DefaultInfo(
        executable = out_file,
        files = depset([out_file]),
        runfiles = runfiles,
    )]

respawn = rule(
    implementation = _respawn_impl,
    attrs = {
        "binary": attr.label(
            mandatory = True,
            allow_files = True,
            executable = True,
            aspects = [_binary_args_env_aspect],
            cfg = "target",
            doc = "The executable target to supervise.",
        ),
        "arguments": attr.string_list(
            doc = "Arguments appended after the binary target's own args. Supports `$(location)` expansion against `data`.",
        ),
        "environment": attr.string_dict(
            doc = "Environment variables added to or overriding the binary target's environment. Supports `$(location)` expansion against `data`.",
        ),
        "data": attr.label_list(
            allow_files = True,
            doc = "Files needed by the binary at runtime.",
        ),
        "max_restarts": attr.int(
            default = -1,
            doc = "Maximum restarts after the initial run. -1 means unlimited; 0 disables restarts.",
        ),
        "restart_delay_seconds": attr.int(
            default = 0,
            doc = "Seconds to wait before restarting a failed binary.",
        ),
        "print_restarts": attr.bool(
            default = True,
            doc = "Whether to print a diagnostic before each restart.",
        ),
        "run_from_workspace_root": attr.bool(
            default = False,
            doc = "Run the binary from `BUILD_WORKSPACE_DIRECTORY` when available.",
        ),
        "_bash_runfiles": attr.label(
            default = Label("@bazel_tools//tools/bash/runfiles"),
        ),
        "_runner": attr.label(
            default = Label("//internal:respawn"),
            cfg = "target",
            executable = True,
        ),
    },
    executable = True,
    doc = """Runs one executable and restarts it whenever it exits with a
non-zero status. A zero exit stops the supervisor successfully. Once a finite
restart limit is exhausted, the rule exits with the binary's final status.

```bzl
load("@rules_respawn//:defs.bzl", "respawn")

respawn(
    name = "serve",
    binary = ":server",
    max_restarts = -1,
    restart_delay_seconds = 1,
)
```
""",
)
