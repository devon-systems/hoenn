#!/usr/bin/env python3
"""Verify Kubernetes telemetry endpoints and Alloy redaction rules match NixOS."""

import argparse
import re
import sys
from pathlib import Path

import yaml

REDACT_BLOCK_PATTERN = re.compile(
    r'loki\.process\s+"redact"\s*\{(.*?)\n\}',
    re.DOTALL,
)
REPLACE_STAGE_PATTERN = re.compile(
    r"stage\.replace\s*\{(.*?)\}",
    re.DOTALL,
)


def extract_redact_stages(text: str, label: Path) -> list[str]:
    """Extract normalized stage.replace blocks from a loki.process "redact" block."""
    block_match = REDACT_BLOCK_PATTERN.search(text)
    if block_match is None:
        raise ValueError(f'{label}: missing loki.process "redact" block')
    stages = [
        re.sub(r"\s+", " ", match.group(1)).strip()
        for match in REPLACE_STAGE_PATTERN.finditer(block_match.group(1))
    ]
    if not stages:
        raise ValueError(f'{label}: loki.process "redact" defines no stage.replace')
    return stages


def check_parity(
    *,
    k8s_alloy_path: Path,
    host_alloy_path: Path,
    terrarium_release_path: Path,
    prometheus_url: str,
    loki_url: str,
) -> list[str]:
    """Return a list of parity violations across Alloy and Terrarium configs."""
    errors: list[str] = []
    k8s_alloy = k8s_alloy_path.read_text(encoding="utf-8")
    host_alloy = host_alloy_path.read_text(encoding="utf-8")

    expected_prom_write = f'url = "{prometheus_url}/api/v1/write"'
    if expected_prom_write not in k8s_alloy:
        errors.append(
            f"{k8s_alloy_path}: missing expected remote_write endpoint "
            f"{expected_prom_write}"
        )

    expected_loki_write = f'url = "{loki_url}/loki/api/v1/push"'
    if expected_loki_write not in k8s_alloy:
        errors.append(
            f"{k8s_alloy_path}: missing expected loki.write endpoint "
            f"{expected_loki_write}"
        )

    k8s_stages = extract_redact_stages(k8s_alloy, k8s_alloy_path)
    host_stages = extract_redact_stages(host_alloy, host_alloy_path)
    if k8s_stages != host_stages:
        errors.append(
            f"{k8s_alloy_path}: loki.process redact stages differ from "
            f"{host_alloy_path}"
        )

    release = yaml.safe_load(terrarium_release_path.read_text(encoding="utf-8"))
    actual_prom = (release or {}).get("spec", {}).get("values", {}).get("prometheus")
    if actual_prom != prometheus_url:
        errors.append(
            f"{terrarium_release_path}: spec.values.prometheus is {actual_prom!r}, "
            f"expected {prometheus_url!r}"
        )

    return errors


def main(argv: list[str]) -> int:
    """Parse CLI arguments and exit non-zero on any telemetry parity mismatch."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--k8s-alloy", type=Path, required=True)
    parser.add_argument("--host-alloy", type=Path, required=True)
    parser.add_argument("--terrarium-release", type=Path, required=True)
    parser.add_argument("--prometheus-url", required=True)
    parser.add_argument("--loki-url", required=True)
    args = parser.parse_args(argv)

    try:
        errors = check_parity(
            k8s_alloy_path=args.k8s_alloy,
            host_alloy_path=args.host_alloy,
            terrarium_release_path=args.terrarium_release,
            prometheus_url=args.prometheus_url,
            loki_url=args.loki_url,
        )
    except (OSError, ValueError, yaml.YAMLError) as error:
        print(f"monitoring-parity: {error}", file=sys.stderr)
        return 1

    if errors:
        for error in errors:
            print(f"monitoring-parity: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
