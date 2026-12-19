"""Gate GitHub Actions jobs on relevant changed paths before installing Nix."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

ZERO_SHA = "0" * 40


def append_line(path_env: str, text: str) -> None:
    """Append text to a GitHub Actions output or summary file if configured."""
    target = os.environ.get(path_env)
    if target:
        with Path(target).open("a", encoding="utf-8") as handle:
            handle.write(text)


def resolve_base_commit(
    *,
    event_name: str,
    pr_base: str,
    push_before: str,
    check_push: bool,
) -> str | None:
    """Return the base commit SHA to diff against, or None if incomparable."""
    if event_name == "pull_request" and pr_base:
        return pr_base
    if check_push and event_name == "push" and push_before and push_before != ZERO_SHA:
        return push_before
    return None


def ensure_commit_present(commit: str) -> bool:
    """Ensure commit exists locally, fetching shallowly from origin if needed."""
    present = subprocess.run(
        ["git", "cat-file", "-e", f"{commit}^{{commit}}"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    if present.returncode == 0:
        return True
    fetched = subprocess.run(
        ["git", "fetch", "--no-tags", "--depth=1", "origin", commit],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return fetched.returncode == 0


def changed_paths(base: str, pathspecs: list[str]) -> list[str]:
    """Return changed paths between base and HEAD matching pathspecs."""
    result = subprocess.run(
        ["git", "diff", "--name-only", base, "HEAD", "--", *pathspecs],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    )
    return [line for line in result.stdout.splitlines() if line]


def main(argv: list[str] | None = None) -> int:
    """Evaluate path filters and write GITHUB_OUTPUT / GITHUB_STEP_SUMMARY."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-key", default="run")
    parser.add_argument("--label", required=True)
    parser.add_argument("--skip-reason", required=True)
    parser.add_argument("--check-push", action="store_true")
    parser.add_argument("--list-changed", action="store_true")
    parser.add_argument("pathspecs", nargs="+")
    args = parser.parse_args(argv)

    if os.environ.get("FORCE") == "true":
        append_line("GITHUB_OUTPUT", f"{args.output_key}=true\n")
        return 0

    base = resolve_base_commit(
        event_name=os.environ.get("EVENT_NAME", ""),
        pr_base=os.environ.get("PR_BASE", ""),
        push_before=os.environ.get("PUSH_BEFORE", ""),
        check_push=args.check_push,
    )
    if base is None or not ensure_commit_present(base):
        append_line("GITHUB_OUTPUT", f"{args.output_key}=true\n")
        if args.list_changed:
            append_line(
                "GITHUB_STEP_SUMMARY",
                f"Running {args.label} (no comparable base commit).\n",
            )
        return 0

    matched = changed_paths(base, args.pathspecs)
    if matched:
        append_line("GITHUB_OUTPUT", f"{args.output_key}=true\n")
        if args.list_changed:
            lines = [f"Running {args.label} for changed paths:\n"] + [
                f"- `{path}`\n" for path in matched
            ]
            append_line("GITHUB_STEP_SUMMARY", "".join(lines))
    else:
        append_line("GITHUB_OUTPUT", f"{args.output_key}=false\n")
        append_line(
            "GITHUB_STEP_SUMMARY",
            f"Skipped {args.label} ({args.skip_reason}).\n",
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
