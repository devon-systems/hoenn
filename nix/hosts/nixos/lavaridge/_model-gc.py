"""Prune superseded Hugging Face snapshots and undeclared inference models."""

from __future__ import annotations

import argparse
import http.client
import json
import os
import shutil
import sys
import time
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from typing import Any


@dataclass(frozen=True)
class RepoPolicy:
    """Retention rules for a declared Hugging Face cache repository."""

    pinned_revisions: frozenset[str]
    allowed_subdirs: frozenset[str]


@dataclass(frozen=True)
class GcConfig:
    """Parsed model garbage-collection configuration."""

    hub_dir: Path
    undeclared_max_age_days: int
    allowed_repos: dict[str, RepoPolicy]
    ollama_port: int | None
    ollama_allowed_models: frozenset[str]


def load_config(path: Path) -> GcConfig:
    """Load and validate the JSON garbage-collection config."""
    raw: dict[str, Any] = json.loads(path.read_text(encoding="utf-8"))
    allowed_repos: dict[str, RepoPolicy] = {}
    for repo_name, entry in raw.get("allowed_repos", {}).items():
        allowed_repos[str(repo_name)] = RepoPolicy(
            pinned_revisions=frozenset(
                str(rev) for rev in entry.get("pinned_revisions", [])
            ),
            allowed_subdirs=frozenset(
                str(sub) for sub in entry.get("allowed_subdirs", [])
            ),
        )
    ollama_port_raw = raw.get("ollama_port")
    ollama_port = int(ollama_port_raw) if ollama_port_raw is not None else None
    ollama_allowed = frozenset(
        str(name) for name in raw.get("ollama_allowed_models", [])
    )
    return GcConfig(
        hub_dir=Path(str(raw["hub_dir"])),
        undeclared_max_age_days=int(raw.get("undeclared_max_age_days", 14)),
        allowed_repos=allowed_repos,
        ollama_port=ollama_port,
        ollama_allowed_models=ollama_allowed,
    )


def active_revisions(repo_dir: Path, policy: RepoPolicy) -> set[str]:
    """Return pinned revisions plus the revision recorded in refs/main."""
    revisions = set(policy.pinned_revisions)
    main_ref = repo_dir / "refs" / "main"
    if main_ref.is_file():
        ref_value = main_ref.read_text(encoding="utf-8").strip()
        if ref_value:
            revisions.add(ref_value)
    return revisions


def newest_mtime_seconds(root: Path) -> float:
    """Return the latest modification timestamp across root and its children."""
    latest = root.stat().st_mtime
    for dirpath, _, filenames in os.walk(root):
        dir_path = Path(dirpath)
        try:
            latest = max(latest, dir_path.stat().st_mtime)
        except OSError:
            continue
        for filename in filenames:
            try:
                latest = max(latest, (dir_path / filename).lstat().st_mtime)
            except OSError:
                continue
    return latest


def prune_unreferenced_blobs(repo_dir: Path) -> int:
    """Delete files in repo_dir/blobs not referenced by any snapshot symlink."""
    snapshots_dir = repo_dir / "snapshots"
    blobs_dir = repo_dir / "blobs"
    if not snapshots_dir.is_dir() or not blobs_dir.is_dir():
        return 0

    referenced: set[Path] = set()
    symlink_count = 0
    for dirpath, _, filenames in os.walk(snapshots_dir):
        dir_path = Path(dirpath)
        for filename in filenames:
            candidate = dir_path / filename
            if candidate.is_symlink():
                symlink_count += 1
                referenced.add(candidate.resolve())

    if symlink_count == 0:
        return 0

    removed = 0
    for blob in blobs_dir.iterdir():
        if blob.is_file() and blob.resolve() not in referenced:
            blob.unlink()
            removed += 1
    return removed


def prune_declared_repo(repo_dir: Path, policy: RepoPolicy) -> None:
    """Remove superseded snapshots, disallowed subdirectories, and orphan blobs."""
    snapshots_dir = repo_dir / "snapshots"
    if not snapshots_dir.is_dir():
        return

    keep_revisions = active_revisions(repo_dir, policy)
    if not keep_revisions:
        print(f"Skipping {repo_dir.name}: no active revisions found")
        return

    for snapshot in sorted(snapshots_dir.iterdir()):
        if not snapshot.is_dir():
            continue
        if snapshot.name not in keep_revisions:
            rel = f"{repo_dir.name}/snapshots/{snapshot.name}"
            print(f"Removing superseded snapshot {rel}")
            shutil.rmtree(snapshot)
            continue
        if policy.allowed_subdirs:
            for child in sorted(snapshot.iterdir()):
                if child.is_dir() and child.name not in policy.allowed_subdirs:
                    rel = f"{repo_dir.name}/snapshots/{snapshot.name}/{child.name}"
                    print(f"Removing undeclared subdir {rel}")
                    shutil.rmtree(child)

    removed_blobs = prune_unreferenced_blobs(repo_dir)
    if removed_blobs > 0:
        print(f"Removed {removed_blobs} unreferenced blob(s) in {repo_dir.name}")


def prune_hf_hub(config: GcConfig, now_seconds: float) -> None:
    """Prune superseded snapshots and aged-out undeclared repos under hub_dir."""
    if not config.hub_dir.is_dir():
        return

    max_age_seconds = config.undeclared_max_age_days * 86400
    for entry in sorted(config.hub_dir.iterdir()):
        if not entry.is_dir() or not entry.name.startswith("models--"):
            continue
        policy = config.allowed_repos.get(entry.name)
        if policy is not None:
            prune_declared_repo(entry, policy)
            continue
        age_seconds = now_seconds - newest_mtime_seconds(entry)
        age_days = age_seconds / 86400
        max_days = config.undeclared_max_age_days
        if age_seconds >= max_age_seconds:
            print(
                f"Removing undeclared HF repo {entry.name} "
                f"(modified {age_days:.1f}d ago >= {max_days}d)"
            )
            shutil.rmtree(entry)
        else:
            print(
                f"Keeping recent undeclared HF repo {entry.name} "
                f"(modified {age_days:.1f}d ago < {max_days}d)"
            )


def is_ollama_model_allowed(model_name: str, allowed_models: frozenset[str]) -> bool:
    """Match exact tag or base name when a declared model omits a tag."""
    if model_name in allowed_models:
        return True
    base_name = model_name.split(":", maxsplit=1)[0]
    return base_name in allowed_models


def parse_iso_timestamp(value: str) -> float | None:
    """Parse an RFC 3339 timestamp returned by Ollama into Unix seconds."""
    if not value:
        return None
    normalized = value.replace("Z", "+00:00")
    try:
        parsed = datetime.fromisoformat(normalized)
    except ValueError:
        return None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=UTC)
    return parsed.timestamp()


def prune_ollama_models(config: GcConfig, now_seconds: float) -> None:
    """Remove undeclared Ollama models older than undeclared_max_age_days."""
    if config.ollama_port is None:
        return

    try:
        conn = http.client.HTTPConnection("127.0.0.1", config.ollama_port, timeout=10)
        conn.request("GET", "/api/tags")
        response = conn.getresponse()
        body = response.read()
        conn.close()
    except OSError as exc:
        print(
            f"Skipping Ollama GC: API unreachable on port {config.ollama_port} ({exc})"
        )
        return

    if response.status != 200:
        print(f"Skipping Ollama GC: /api/tags returned HTTP {response.status}")
        return

    payload: dict[str, Any] = json.loads(body.decode("utf-8"))
    max_age_seconds = config.undeclared_max_age_days * 86400
    for model in payload.get("models", []):
        name = str(model.get("name", ""))
        if not name or is_ollama_model_allowed(name, config.ollama_allowed_models):
            continue
        modified_at = parse_iso_timestamp(str(model.get("modified_at", "")))
        if modified_at is None:
            print(f"Keeping undeclared Ollama model {name}: unparseable modified_at")
            continue
        age_seconds = now_seconds - modified_at
        age_days = age_seconds / 86400
        if age_seconds < max_age_seconds:
            print(
                f"Keeping recent undeclared Ollama model {name} "
                f"(modified {age_days:.1f}d ago < {config.undeclared_max_age_days}d)"
            )
            continue
        print(
            f"Deleting undeclared Ollama model {name} "
            f"(modified {age_days:.1f}d ago >= {config.undeclared_max_age_days}d)"
        )
        delete_conn = http.client.HTTPConnection(
            "127.0.0.1", config.ollama_port, timeout=30
        )
        delete_body = json.dumps({"name": name}).encode("utf-8")
        delete_conn.request(
            "DELETE",
            "/api/delete",
            body=delete_body,
            headers={"Content-Type": "application/json"},
        )
        delete_response = delete_conn.getresponse()
        delete_response.read()
        delete_conn.close()
        if delete_response.status != 200:
            print(
                f"Warning: delete {name} returned HTTP {delete_response.status}",
                file=sys.stderr,
            )


def main(argv: list[str] | None = None) -> int:
    """Entry point for weekly model cache garbage collection."""
    parser = argparse.ArgumentParser(description="Prune stale inference model caches")
    parser.add_argument(
        "--config", type=Path, required=True, help="Path to JSON GC policy"
    )
    args = parser.parse_args(argv)
    config = load_config(args.config)
    now_seconds = time.time()
    prune_hf_hub(config, now_seconds)
    prune_ollama_models(config, now_seconds)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
