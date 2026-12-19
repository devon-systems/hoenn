#!/usr/bin/env python3
"""Generate or check the Niri keyboard reference Markdown files."""

import re
import sys
from dataclasses import dataclass
from pathlib import Path

from _keybindings import Keybinding, render_sections, sync_reference

REPOSITORY_ROOT = Path(__file__).resolve().parent.parent
CONFIG_DIRECTORY = REPOSITORY_ROOT / "nix/modules/niri"
COMMON_CONFIG_PATH = CONFIG_DIRECTORY / "config.kdl"
SCRIPT_RELPATH = "scripts/generate-niri-keybindings.py"

VARIANTS: tuple[tuple[str, Path, Path], ...] = (
    ("Niri", CONFIG_DIRECTORY / "README.md", CONFIG_DIRECTORY / "noctalia.kdl"),
    (
        "Niri with Dux Shell",
        CONFIG_DIRECTORY / "README-dux.md",
        CONFIG_DIRECTORY / "dux.kdl",
    ),
)

COMMENT_PATTERN = re.compile(r"^//\s*(.+?)\s*$")


@dataclass(frozen=True, slots=True)
class KdlToken:
    kind: str
    value: str


@dataclass(frozen=True, slots=True)
class KdlNode:
    name: str
    arguments: tuple[str, ...]
    properties: dict[str, str]
    children: tuple["KdlNode", ...]
    leading_comments: tuple[str, ...]


def tokenize_kdl(text: str, config_path: Path) -> list[KdlToken]:
    """Tokenize the KDL subset used by Niri configuration files."""
    tokens: list[KdlToken] = []
    index = 0
    length = len(text)

    while index < length:
        char = text[index]

        if char in " \t\r":
            index += 1
            continue

        if char == "\n":
            tokens.append(KdlToken("NEWLINE", "\n"))
            index += 1
            continue

        if text.startswith("//", index):
            end = text.find("\n", index)
            if end == -1:
                end = length
            tokens.append(KdlToken("COMMENT", text[index:end]))
            index = end
            continue

        if text.startswith("/*", index):
            depth = 1
            index += 2
            while index < length and depth > 0:
                if text.startswith("/*", index):
                    depth += 1
                    index += 2
                elif text.startswith("*/", index):
                    depth -= 1
                    index += 2
                else:
                    index += 1
            if depth != 0:
                raise ValueError(f"Unclosed block comment in {config_path}")
            continue

        if char in "{};=":
            tokens.append(KdlToken(char, char))
            index += 1
            continue

        if char == "r" and index + 1 < length and text[index + 1] in '#"':
            hashes = 0
            cursor = index + 1
            while cursor < length and text[cursor] == "#":
                hashes += 1
                cursor += 1
            if cursor < length and text[cursor] == '"':
                cursor += 1
                closing = '"' + "#" * hashes
                end = text.find(closing, cursor)
                if end == -1:
                    raise ValueError(f"Unclosed raw string in {config_path}")
                tokens.append(KdlToken("STRING", text[cursor:end]))
                index = end + len(closing)
                continue

        if char == '"':
            index += 1
            chars: list[str] = []
            while index < length and text[index] != '"':
                if text[index] == "\\":
                    index += 1
                    if index >= length:
                        raise ValueError(f"Unclosed escape in {config_path}")
                    escaped = text[index]
                    escapes = {"n": "\n", "r": "\r", "t": "\t", '"': '"', "\\": "\\"}
                    chars.append(escapes.get(escaped, escaped))
                else:
                    chars.append(text[index])
                index += 1
            if index >= length:
                raise ValueError(f"Unclosed string in {config_path}")
            index += 1
            tokens.append(KdlToken("STRING", "".join(chars)))
            continue

        start = index
        while index < length and text[index] not in ' \t\r\n{};="':
            if text.startswith("//", index) or text.startswith("/*", index):
                break
            index += 1
        tokens.append(KdlToken("ATOM", text[start:index]))

    return tokens


def parse_kdl_nodes(
    tokens: list[KdlToken],
    index: int,
    config_path: Path,
    *,
    stop_on_close_brace: bool,
) -> tuple[list[KdlNode], int]:
    """Parse a sequence of KDL nodes and their leading line comments."""
    nodes: list[KdlNode] = []
    comments: list[str] = []
    length = len(tokens)

    while index < length:
        token = tokens[index]

        if token.kind in ("NEWLINE", ";"):
            index += 1
            continue

        if token.kind == "COMMENT":
            comments.append(token.value)
            index += 1
            continue

        if token.kind == "}":
            if stop_on_close_brace:
                return nodes, index + 1
            raise ValueError(f"Unexpected '}}' in {config_path}")

        if token.kind not in ("ATOM", "STRING"):
            raise ValueError(f"Unexpected token {token.value!r} in {config_path}")

        node_name = token.value
        node_comments = tuple(comments)
        comments.clear()
        index += 1

        arguments: list[str] = []
        properties: dict[str, str] = {}
        children: list[KdlNode] = []

        while index < length:
            current = tokens[index]
            if current.kind in ("NEWLINE", ";"):
                index += 1
                break
            if current.kind == "COMMENT":
                index += 1
                continue
            if current.kind == "}":
                break
            if current.kind == "{":
                children, index = parse_kdl_nodes(
                    tokens,
                    index + 1,
                    config_path,
                    stop_on_close_brace=True,
                )
                break
            if current.kind in ("ATOM", "STRING"):
                if index + 1 < length and tokens[index + 1].kind == "=":
                    if index + 2 >= length or tokens[index + 2].kind not in (
                        "ATOM",
                        "STRING",
                    ):
                        raise ValueError(
                            f"Expected value after {current.value}= in {config_path}"
                        )
                    properties[current.value] = tokens[index + 2].value
                    index += 3
                else:
                    arguments.append(current.value)
                    index += 1
                continue
            raise ValueError(f"Unexpected token {current.value!r} in {config_path}")

        nodes.append(
            KdlNode(
                name=node_name,
                arguments=tuple(arguments),
                properties=properties,
                children=tuple(children),
                leading_comments=node_comments,
            )
        )

    if stop_on_close_brace:
        raise ValueError(f"Unclosed '{{' in {config_path}")
    return nodes, index


def format_shortcut(shortcut: str) -> str:
    return shortcut.replace("+", " + ")


def format_action(action: KdlNode) -> str:
    action_arguments = " ".join(action.arguments)
    if action.name == "spawn":
        return f"Run `{action_arguments}`"

    action_label = action.name.replace("-", " ")
    capitalized = f"{action_label[:1].upper()}{action_label[1:]}"
    return f"{capitalized} {action_arguments}" if action_arguments else capitalized


def get_section(binding: KdlNode) -> str | None:
    matched = [
        match.group(1)
        for comment in binding.leading_comments
        if (match := COMMENT_PATTERN.match(comment.strip())) is not None
    ]
    return matched[-1] if matched else None


def read_keybindings(config: str, config_path: Path) -> list[Keybinding]:
    tokens = tokenize_kdl(config, config_path)
    top_level, _ = parse_kdl_nodes(tokens, 0, config_path, stop_on_close_brace=False)
    bind_block = next((node for node in top_level if node.name == "binds"), None)
    if bind_block is None or not bind_block.children:
        raise ValueError(f"Could not find binds {{}} in {config_path}")

    keybindings: list[Keybinding] = []
    section = "Other"

    for binding in bind_block.children:
        section = get_section(binding) or section
        if len(binding.children) != 1:
            raise ValueError(f"Expected one action for {binding.name} in {config_path}")
        title = binding.properties.get("hotkey-overlay-title")
        keybindings.append(
            Keybinding(
                action=title
                if title is not None
                else format_action(binding.children[0]),
                section=section,
                shortcut=binding.name,
            )
        )

    return keybindings


def render_reference(name: str, keybindings: list[Keybinding]) -> str:
    rendered_sections = render_sections(keybindings, format_shortcut)
    return (
        f"<!-- This file is generated by {SCRIPT_RELPATH}. Do not edit it directly. -->\n\n"
        f"# {name} keyboard reference\n\n"
        "`Mod` is Super in a normal Niri session and Alt when Niri runs in a nested window.\n\n"
        f"{rendered_sections}\n"
    )


def main(argv: list[str]) -> int:
    check_only = "--check" in argv
    common_keybindings = read_keybindings(
        COMMON_CONFIG_PATH.read_text(encoding="utf-8"),
        COMMON_CONFIG_PATH,
    )

    ok = True
    for name, output_path, shell_config_path in VARIANTS:
        shell_keybindings = read_keybindings(
            shell_config_path.read_text(encoding="utf-8"),
            shell_config_path,
        )
        reference = render_reference(name, [*common_keybindings, *shell_keybindings])
        if not sync_reference(
            output_path,
            reference,
            check_only=check_only,
            script_relpath=SCRIPT_RELPATH,
        ):
            ok = False
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
