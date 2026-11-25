#!/usr/bin/env python3
"""Report Mistral Vibe state to Herdr.

Wired up from ~/.vibe/hooks.toml. Reads Vibe's hook payload (JSON on stdin)
and calls `herdr pane report-agent` / `release-agent` for the pane Vibe runs in.
Does nothing outside Herdr, and never fails the hook.

Set VIBE_HERDR_DEBUG=1 to append payloads and herdr calls to
~/.vibe/logs/herdr-hook.log.
"""

import json
import os
import subprocess
import sys
import time

SOURCE = "custom:vibe"
AGENT = "vibe"
DEBUG_LOG = os.path.expanduser("~/.vibe/logs/herdr-hook.log")


def debug(msg):
    if os.environ.get("VIBE_HERDR_DEBUG") != "1":
        return
    try:
        with open(DEBUG_LOG, "a", encoding="utf-8") as f:
            f.write(f"{time.strftime('%H:%M:%S')} {msg}\n")
    except OSError:
        pass


def herdr(bin_path, args):
    debug(f"herdr {' '.join(args)}")
    try:
        r = subprocess.run(
            [bin_path, *args],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            timeout=2,
            text=True,
        )
        if r.returncode != 0:
            debug(f"  -> exit {r.returncode}: {r.stderr.strip()}")
    except (OSError, subprocess.SubprocessError) as e:
        debug(f"  -> failed: {e}")


def main():
    pane = os.environ.get("HERDR_PANE_ID")
    bin_path = os.environ.get("HERDR_BIN_PATH")
    if os.environ.get("HERDR_ENV") != "1" or not pane or not bin_path:
        return

    try:
        payload = json.load(sys.stdin)
    except (ValueError, OSError):
        return
    debug(f"payload {json.dumps(payload)[:500]}")

    event = payload.get("hook_event_name")
    session_id = payload.get("session_id")
    is_subagent = payload.get("parent_session_id") is not None
    # Microseconds: strictly increasing across restarts, and JSON-safe.
    seq = str(time.time_ns() // 1000)
    base = ["--source", SOURCE, "--agent", AGENT, "--seq", seq]

    def report(state, message=None, with_resume=False):
        args = ["pane", "report-agent", pane, *base, "--state", state]
        if message:
            args += ["--message", message[:200]]
        if with_resume and session_id:
            args += ["--agent-session-id", session_id, "--", "vibe", "--resume", session_id]
        herdr(bin_path, args)

    if event == "session_start":
        if not is_subagent:
            report("idle", with_resume=True)
    elif event == "pre_agent":
        report("working")
    elif event == "post_tool":
        # A tool ran, so any approval prompt has been answered.
        report("working")
    elif event == "notification":
        kind = payload.get("notification_type")
        if kind in ("approval_requested", "question_asked"):
            report("blocked", payload.get("message"))
        elif kind in ("turn_completed", "turn_failed"):
            report("idle")
    elif event == "session_end":
        # clear/other: a new session_start follows and re-reports.
        if payload.get("reason") == "exit" and not is_subagent:
            herdr(bin_path, ["pane", "release-agent", pane, *base])


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # never break Vibe
        debug(f"error: {e!r}")
    sys.exit(0)
