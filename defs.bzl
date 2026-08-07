"""Rules for restarting a binary whenever it exits unsuccessfully."""

load(":respawn.bzl", _respawn = "respawn")

respawn = _respawn
