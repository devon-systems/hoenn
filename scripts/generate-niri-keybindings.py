#!/usr/bin/env python3
"""Generate or check the Niri keyboard reference Markdown files."""

import re
import sys
from dataclasses import dataclass
from pathlib import Path

from _keybindings import (  # noqa: PLC2701
    Keybinding,
    render_sections,
    sync_reference,
)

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


STRING_ESCAPES: dict[str, str] = {
    "n": "\n",
    "r": "\r",
    "t": "\t",
    '"': '"',
    "\\": "\\",
}


def _read_line_comment(text: str, index: int) -> tuple[KdlToken, int]:
    end = text.find("\n", index)
    if end == -1:
        end = len(text)
    return KdlToken("COMMENT", text[index:end]), end


def _skip_block_comment(text: str, index: int, config_path: Path) -> int:
    depth = 1
    index += 2
    length = len(text)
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
    return index


def _read_raw_string(
    text: str, index: int, config_path: Path
) -> tuple[KdlToken, int] | None:
    length = len(text)
    if index + 1 >= length or text[index + 1] not in '#"':
        return None
    cursor = index + 1
    while cursor < length and text[cursor] == "#":
        cursor += 1
    if cursor >= length or text[cursor] != '"':
        return None
    hashes = cursor - (index + 1)
    closing = '"' + "#" * hashes
    end = text.find(closing, cursor + 1)
    if end == -1:
        raise ValueError(f"Unclosed raw string in {config_path}")
    return KdlToken("STRING", text[cursor + 1 : end]), end + len(closing)


def _read_quoted_string(
    text: str, index: int, config_path: Path
) -> tuple[KdlToken, int]:
    index += 1
    length = len(text)
    chars: list[str] = []
    while index < length and text[index] != '"':
        if text[index] == "\\":
            index += 1
            if index >= length:
                raise ValueError(f"Unclosed escape in {config_path}")
            escaped = text[index]
            chars.append(STRING_ESCAPES.get(escaped, escaped))
        else:
            chars.append(text[index])
        index += 1
    if index >= length:
        raise ValueError(f"Unclosed string in {config_path}")
    return KdlToken("STRING", "".join(chars)), index + 1


def _read_atom(text: str, index: int) -> tuple[KdlToken, int]:
    start = index
    length = len(text)
    while index < length and text[index] not in ' \t\r\n{};="':
        if text.startswith("//", index) or text.startswith("/*", index):
            break
        index += 1
    return KdlToken("ATOM", text[start:index]), index


def _read_value_token(text: str, index: int, config_path: Path) -> tuple[KdlToken, int]:
    char = text[index]
    if char in "{};=":
        return KdlToken(char, char), index + 1
    if char == "r" and (raw := _read_raw_string(text, index, config_path)) is not None:
        return raw
    if char == '"':
        return _read_quoted_string(text, index, config_path)
    return _read_atom(text, index)


def tokenize_kdl(text: str, config_path: Path) -> list[KdlToken]:
    """Tokenize the KDL subset used by Niri configuration files."""
    tokens: list[KdlToken] = []
    index = 0
    length = len(text)

    while index < length:
        char = text[index]
        if char in " \t\r":
            index += 1
        elif char == "\n":
            tokens.append(KdlToken("NEWLINE", "\n"))
            index += 1
        elif text.startswith("//", index):
            token, index = _read_line_comment(text, index)
            tokens.append(token)
        elif text.startswith("/*", index):
            index = _skip_block_comment(text, index, config_path)
        else:
            token, index = _read_value_token(text, index, config_path)
            tokens.append(token)

    return tokens


def _parse_kdl_node_entry(
    tokens: list[KdlToken],
    index: int,
    config_path: Path,
    *,
    arguments: list[str],
    properties: dict[str, str],
) -> int:
    current = tokens[index]
    if index + 1 < len(tokens) and tokens[index + 1].kind == "=":
        if index + 2 >= len(tokens) or tokens[index + 2].kind not in (
            "ATOM",
            "STRING",
        ):
            raise ValueError(f"Expected value after {current.value}= in {config_path}")
        properties[current.value] = tokens[index + 2].value
        return index + 3
    arguments.append(current.value)
    return index + 1


def _parse_kdl_node(
    tokens: list[KdlToken],
    index: int,
    config_path: Path,
    leading_comments: tuple[str, ...],
) -> tuple[KdlNode, int]:
    node_name = tokens[index].value
    index += 1
    length = len(tokens)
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
        if current.kind not in ("ATOM", "STRING"):
            raise ValueError(f"Unexpected token {current.value!r} in {config_path}")
        index = _parse_kdl_node_entry(
            tokens,
            index,
            config_path,
            arguments=arguments,
            properties=properties,
        )

    node = KdlNode(
        name=node_name,
        arguments=tuple(arguments),
        properties=properties,
        children=tuple(children),
        leading_comments=leading_comments,
    )
    return node, index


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

        node, index = _parse_kdl_node(tokens, index, config_path, tuple(comments))
        comments.clear()
        nodes.append(node)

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
        f"<!-- This file is generated by {SCRIPT_RELPATH}. "
        "Do not edit it directly. -->\n\n"
        f"# {name} keyboard reference\n\n"
        "`Mod` is Super in a normal Niri session and Alt when Niri runs in a "
        "nested window.\n\n"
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
