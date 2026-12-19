"""Select cluster build targets whose outputs are missing from binary caches.

Each target evaluates to a content-addressed store path. If that output already
exists in Cachix or cache.nixos.org, an earlier build produced it and the build
job can skip. Lookup errors count as cache misses so an outage causes extra
builds rather than skipped ones.

When a pull request edits the workflow or this planner and every target in a
platform group is cached, one representative target in that group is still
selected so the build job exercises its setup.
"""

import argparse
import http.client
import json
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from http import HTTPStatus
from pathlib import Path, PurePosixPath
from typing import Literal

TargetKind = Literal["nixos", "darwin", "system-manager", "devshell"]
PlanScope = Literal["all", "nixos", "darwin", "system-manager", "devshell"]

TARGET_KINDS: tuple[TargetKind, ...] = ("nixos", "darwin", "system-manager", "devshell")
PLAN_SCOPES: tuple[PlanScope, ...] = ("all", *TARGET_KINDS)

CACHES = (
    "https://alyraffauf.cachix.org",
    "https://cache.nixos.org",
)
LOOKUP_TIMEOUT_SECONDS = 10
LOOKUP_WORKERS = 16
# Cachix rejects urllib's default User-Agent.
USER_AGENT = "devon-systems-ci-plan"


@dataclass(frozen=True, slots=True)
class TargetDecision:
    kind: TargetKind
    name: str
    output_path: str
    should_build: bool
    reason: str


def _parse_target_map(label: str, raw: object) -> dict[str, str]:
    if not isinstance(raw, dict) or not all(
        isinstance(key, str) and isinstance(value, str) for key, value in raw.items()
    ):
        raise ValueError(f"Unexpected nix eval output for {label}: {raw!r}")
    return dict(sorted(raw.items()))


def evaluate_targets(scope: PlanScope) -> dict[TargetKind, dict[str, str]]:
    """Evaluate output paths for every target in the requested scope."""
    installable = ".#lib.ciTargets" if scope == "all" else f".#lib.ciTargets.{scope}"
    result = subprocess.run(
        [
            "nix",
            "eval",
            "--json",
            "--no-update-lock-file",
            installable,
        ],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    )
    raw = json.loads(result.stdout)
    if scope != "all":
        return {scope: _parse_target_map(scope, raw)}
    if not isinstance(raw, dict):
        raise TypeError(f"Unexpected nix eval output for all: {raw!r}")
    grouped: dict[TargetKind, dict[str, str]] = {}
    for kind in TARGET_KINDS:
        if kind not in raw:
            raise ValueError(f"Missing target group {kind!r} in ciTargets")
        grouped[kind] = _parse_target_map(kind, raw[kind])
    return grouped


def find_cache(output_path: str) -> str | None:
    """Return the cache hostname holding output_path, or None if missing.

    Lookup errors return None so cache outages never skip required builds.
    """
    digest = PurePosixPath(output_path).name.split("-", 1)[0]
    for cache in CACHES:
        request = urllib.request.Request(
            f"{cache}/{digest}.narinfo",
            headers={"User-Agent": USER_AGENT},
            method="HEAD",
        )
        try:
            with urllib.request.urlopen(request, timeout=LOOKUP_TIMEOUT_SECONDS):
                return urllib.parse.urlparse(cache).netloc
        except urllib.error.HTTPError as error:
            if error.code != HTTPStatus.NOT_FOUND:
                print(f"{cache}: HTTP {error.code} for {output_path}", file=sys.stderr)
        except (OSError, http.client.HTTPException) as error:
            print(f"{cache}: {error!r} for {output_path}", file=sys.stderr)
    return None


def workflow_files_changed(base: str, workflow: str) -> bool:
    """Return whether the workflow or this planner changed relative to base."""
    tracked = [workflow, "scripts/ci-plan.py"]
    changed = subprocess.run(
        ["git", "diff", "--name-only", "--no-renames", base, "HEAD", "--", *tracked],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    ).stdout.splitlines()
    return bool(changed)


def plan_targets(
    scope: PlanScope,
    *,
    base: str | None,
    workflow: str | None,
    force: bool,
) -> list[TargetDecision]:
    """Decide which targets need a build and why."""
    grouped = evaluate_targets(scope)
    entries = [
        (kind, name, output_path)
        for kind, targets in grouped.items()
        for name, output_path in targets.items()
    ]

    if force:
        return [
            TargetDecision(
                kind=kind,
                name=name,
                output_path=output_path,
                should_build=True,
                reason="forced",
            )
            for kind, name, output_path in entries
        ]

    output_paths = [output_path for _, _, output_path in entries]
    with ThreadPoolExecutor(LOOKUP_WORKERS) as pool:
        hits = list(pool.map(find_cache, output_paths))

    decisions = [
        TargetDecision(
            kind=kind,
            name=name,
            output_path=output_path,
            should_build=cache_host is None,
            reason="not cached" if cache_host is None else f"cached ({cache_host})",
        )
        for (kind, name, output_path), cache_host in zip(entries, hits, strict=True)
    ]

    if (
        decisions
        and base is not None
        and workflow is not None
        and workflow_files_changed(base, workflow)
    ):
        # Ensure workflow edits still exercise at least one Linux and one Darwin
        # build when all outputs in a platform are already cached.
        platform_groups: tuple[tuple[TargetKind, ...], ...] = (
            ("nixos", "system-manager", "devshell"),
            ("darwin",),
        )
        for kinds in platform_groups:
            group_indices = [
                index
                for index, decision in enumerate(decisions)
                if decision.kind in kinds
            ]
            if group_indices and all(
                not decisions[index].should_build for index in group_indices
            ):
                first_index = group_indices[0]
                first = decisions[first_index]
                decisions[first_index] = TargetDecision(
                    kind=first.kind,
                    name=first.name,
                    output_path=first.output_path,
                    should_build=True,
                    reason="workflow changed",
                )

    return decisions


def write_github_outputs(path: Path, decisions: list[TargetDecision]) -> None:
    """Append boolean build flags to GITHUB_OUTPUT."""
    lines = [
        f"{decision.name}={'true' if decision.should_build else 'false'}\n"
        for decision in decisions
    ]
    with path.open("a", encoding="utf-8") as handle:
        handle.writelines(lines)


def write_summary(path: Path, decisions: list[TargetDecision]) -> None:
    """Append a Markdown table of build decisions to GITHUB_STEP_SUMMARY."""
    rows = [
        "| Kind | Target | Action | Reason | Store path |\n",
        "| --- | --- | --- | --- | --- |\n",
    ]
    for decision in decisions:
        action = "build" if decision.should_build else "skip"
        store_name = PurePosixPath(decision.output_path).name
        rows.append(
            f"| `{decision.kind}` | `{decision.name}` | {action} | {decision.reason} | `{store_name}` |\n"
        )
    with path.open("a", encoding="utf-8") as handle:
        handle.writelines(rows)


def main() -> None:
    """Evaluate targets, check binary caches, and emit workflow outputs."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scope", choices=PLAN_SCOPES)
    parser.add_argument("--base", help="Base commit SHA for a pull request")
    parser.add_argument("--workflow", help="Workflow file path for CI-change detection")
    parser.add_argument(
        "--force",
        action="store_true",
        help="Build every target regardless of cache status",
    )
    parser.add_argument(
        "--github-output",
        type=Path,
        help="Path to GITHUB_OUTPUT for per-target boolean flags",
    )
    parser.add_argument(
        "--summary",
        type=Path,
        help="Path to GITHUB_STEP_SUMMARY for a Markdown table",
    )
    arguments = parser.parse_args()

    decisions = plan_targets(
        arguments.scope,
        base=arguments.base or None,
        workflow=arguments.workflow or None,
        force=arguments.force,
    )
    if arguments.github_output is not None:
        write_github_outputs(arguments.github_output, decisions)
    if arguments.summary is not None:
        write_summary(arguments.summary, decisions)

    payload = {
        decision.name: {
            "kind": decision.kind,
            "build": decision.should_build,
            "reason": decision.reason,
            "outPath": decision.output_path,
        }
        for decision in decisions
    }
    print(json.dumps(payload, indent=2))


if __name__ == "__main__":
    main()
