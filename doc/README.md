<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Rules for restarting a binary whenever it exits unsuccessfully.

<a id="respawn"></a>

## respawn

<pre>
load("@rules_respawn//:defs.bzl", "respawn")

respawn(<a href="#respawn-name">name</a>, <a href="#respawn-data">data</a>, <a href="#respawn-arguments">arguments</a>, <a href="#respawn-binary">binary</a>, <a href="#respawn-environment">environment</a>, <a href="#respawn-max_restarts">max_restarts</a>, <a href="#respawn-print_restarts">print_restarts</a>,
        <a href="#respawn-restart_delay_seconds">restart_delay_seconds</a>, <a href="#respawn-run_from_workspace_root">run_from_workspace_root</a>)
</pre>

Runs one executable and restarts it whenever it exits with a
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

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="respawn-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="respawn-data"></a>data |  Files needed by the binary at runtime.   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="respawn-arguments"></a>arguments |  Arguments appended after the binary target's own args. Supports `$(location)` expansion against `data`.   | List of strings | optional |  `[]`  |
| <a id="respawn-binary"></a>binary |  The executable target to supervise.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="respawn-environment"></a>environment |  Environment variables added to or overriding the binary target's environment. Supports `$(location)` expansion against `data`.   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="respawn-max_restarts"></a>max_restarts |  Maximum restarts after the initial run. -1 means unlimited; 0 disables restarts.   | Integer | optional |  `-1`  |
| <a id="respawn-print_restarts"></a>print_restarts |  Whether to print a diagnostic before each restart.   | Boolean | optional |  `True`  |
| <a id="respawn-restart_delay_seconds"></a>restart_delay_seconds |  Seconds to wait before restarting a failed binary.   | Integer | optional |  `0`  |
| <a id="respawn-run_from_workspace_root"></a>run_from_workspace_root |  Run the binary from `BUILD_WORKSPACE_DIRECTORY` when available.   | Boolean | optional |  `False`  |


