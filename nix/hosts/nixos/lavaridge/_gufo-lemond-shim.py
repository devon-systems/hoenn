#!@python3@/bin/python3
"""Translate lemond llama-server CLI flags into gufo serve llm."""

import argparse
import json
import os
from pathlib import Path

GUFO = "@gufo@"
SERVED_MODEL_NAMES: list[str] = json.loads("""@servedModelNames@""")
EXTRA_ARGS: list[str] = json.loads("""@extraArgs@""")


def main() -> None:
    """Parse llama-server arguments and exec gufo directly."""
    parser = argparse.ArgumentParser(allow_abbrev=False)
    parser.add_argument("-m", "--model", required=True)
    parser.add_argument("--mmproj")
    parser.add_argument("-c", "--ctx-size", type=int)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("-p", "--port", required=True)
    args, _unknown = parser.parse_known_args()

    cmd = [
        GUFO,
        "serve",
        "llm",
        "-m",
        args.model,
        "-i",
        args.host,
        "-p",
        str(args.port),
    ]
    if args.mmproj:
        cmd += ["--mmproj", args.mmproj]
    if args.ctx_size and args.ctx_size > 0:
        cmd += ["-c", str(args.ctx_size)]
    names = list(SERVED_MODEL_NAMES)
    basename = Path(args.model).name
    if basename and basename not in names:
        names.append(basename)
    for name in names:
        cmd += ["--served-model-name", name]
    cmd += EXTRA_ARGS

    env = {key: value for key, value in os.environ.items() if key != "LD_LIBRARY_PATH"}
    os.execve(GUFO, cmd, env)


if __name__ == "__main__":
    main()
