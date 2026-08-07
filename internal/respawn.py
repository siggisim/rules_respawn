"""Runtime supervisor for the rules_respawn Starlark rule.

The JSON instruction and runfiles lookup approach is adapted from
rules_multirun's Python runner.
"""

import json
import os
import platform
import shutil
import signal
import subprocess
import sys
import threading
from typing import Dict, List, NamedTuple, Optional

from python.runfiles import runfiles


_RUNFILES = runfiles.Create()
_child: Optional[subprocess.Popen] = None
_stop_signal: Optional[int] = None
_stop_event = threading.Event()


class Instructions(NamedTuple):
    binary: str
    binary_label: str
    args: List[str]
    env: Dict[str, str]
    max_restarts: int
    restart_delay_seconds: int
    print_restarts: bool
    run_from_workspace_root: bool


def _rlocation(workspace_name: str, path: str) -> str:
    # Runfiles paths always use forward slashes, including on Windows.
    if path.startswith("../"):
        result = _RUNFILES.Rlocation(path[3:])
    else:
        result = _RUNFILES.Rlocation(f"{workspace_name}/{path}")
    if result is None:
        raise SystemExit(f"rules_respawn: could not locate binary in runfiles: {path}")
    return result


def _command(binary: str, args: List[str]) -> List[str]:
    if platform.system() != "Windows":
        return [binary] + args

    bash = os.environ.get("BAZEL_SH") or shutil.which("bash.exe")
    if not bash:
        raise SystemExit(
            "rules_respawn: bash not found; install MSYS2, Git Bash, or Cygwin "
            "and set BAZEL_SH"
        )
    return [bash, "-c", 'exec "$0" "$@"', binary] + args


def _forward_signal(signum: int, _frame: object) -> None:
    global _stop_signal
    _stop_signal = signum
    _stop_event.set()

    child = _child
    if child is None or child.poll() is not None:
        return

    try:
        if platform.system() == "Windows":
            if signum == signal.SIGINT and hasattr(signal, "CTRL_BREAK_EVENT"):
                child.send_signal(signal.CTRL_BREAK_EVENT)
            else:
                child.send_signal(signum)
        else:
            os.killpg(child.pid, signum)
    except (OSError, ProcessLookupError):
        pass


def _shell_exit_code(returncode: int) -> int:
    if returncode < 0:
        return 128 + abs(returncode)
    return returncode


def _spawn(command: List[str], env: Dict[str, str], cwd: Optional[str]) -> subprocess.Popen:
    kwargs = {}
    if platform.system() == "Windows":
        kwargs["creationflags"] = subprocess.CREATE_NEW_PROCESS_GROUP
    else:
        kwargs["start_new_session"] = True
    return subprocess.Popen(command, env=env, cwd=cwd, **kwargs)


def _run(instructions: Instructions, extra_args: List[str]) -> int:
    global _child

    env = dict(os.environ)
    env.update(instructions.env)
    cwd = None
    if instructions.run_from_workspace_root:
        cwd = os.environ.get("BUILD_WORKSPACE_DIRECTORY")

    command = _command(instructions.binary, instructions.args + extra_args)
    restarts = 0

    while True:
        try:
            _child = _spawn(command, env, cwd)
        except OSError as error:
            print(f"rules_respawn: failed to start {instructions.binary_label}: {error}", file=sys.stderr)
            return 127

        if _stop_signal is not None:
            _forward_signal(_stop_signal, None)

        returncode = _child.wait()
        _child = None

        if _stop_signal is not None:
            return 128 + _stop_signal
        if returncode == 0:
            return 0
        if instructions.max_restarts >= 0 and restarts >= instructions.max_restarts:
            return _shell_exit_code(returncode)

        restarts += 1
        if instructions.print_restarts:
            print(
                f"rules_respawn: {instructions.binary_label} exited with status "
                f"{_shell_exit_code(returncode)}; restarting (restart {restarts})",
                file=sys.stderr,
                flush=True,
            )

        if instructions.restart_delay_seconds:
            _stop_event.wait(instructions.restart_delay_seconds)
            if _stop_signal is not None:
                return 128 + _stop_signal


def _main(instructions_path: str, extra_args: List[str]) -> int:
    with open(instructions_path, encoding="utf-8") as instructions_file:
        blob = json.load(instructions_file)

    instructions = Instructions(
        binary=_rlocation(blob["workspace_name"], blob["binary"]),
        binary_label=blob["binary_label"],
        args=blob["args"],
        env=blob["env"],
        max_restarts=blob["max_restarts"],
        restart_delay_seconds=blob["restart_delay_seconds"],
        print_restarts=blob["print_restarts"],
        run_from_workspace_root=blob["run_from_workspace_root"],
    )
    return _run(instructions, extra_args)


if __name__ == "__main__":
    signal.signal(signal.SIGINT, _forward_signal)
    signal.signal(signal.SIGTERM, _forward_signal)
    sys.exit(_main(sys.argv[1], sys.argv[2:]))
