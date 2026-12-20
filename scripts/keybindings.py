"""Shared Markdown rendering and verification for compositor keybinding references."""

import sys
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True, slots=True)
class Keybinding:
    action: str
    section: str
    shortcut: str


def escape_markdown(value: str) -> str:
    """Escape Markdown table separators in a cell value."""
    return value.replace("|", "\\|")


def render_table(
    keybindings: Sequence[Keybinding],
    format_shortcut: Callable[[str], str],
) -> str:
    """Render a padded Markdown table of shortcuts and actions."""
    rows: list[list[str]] = [
        ["Shortcut", "Action"],
        *(
            [format_shortcut(item.shortcut), escape_markdown(item.action)]
            for item in keybindings
        ),
    ]
    column_widths = [
        max(len(row[index]) for row in rows) for index in range(len(rows[0]))
    ]

    def render_row(row: Sequence[str]) -> str:
        cells = " | ".join(
            cell.ljust(column_widths[index]) for index, cell in enumerate(row)
        )
        return f"| {cells} |"

    return "\n".join(
        [
            render_row(rows[0]),
            render_row(["-" * width for width in column_widths]),
            *(render_row(row) for row in rows[1:]),
        ]
    )


def render_sections(
    keybindings: Sequence[Keybinding],
    format_shortcut: Callable[[str], str],
) -> str:
    """Group keybindings by section in first-seen order and render Markdown sections."""
    sections: dict[str, list[Keybinding]] = {}
    for item in keybindings:
        sections.setdefault(item.section, []).append(item)
    return "\n\n".join(
        f"## {section}\n\n{render_table(items, format_shortcut)}"
        for section, items in sections.items()
    )


def sync_reference(
    output_path: Path,
    reference: str,
    *,
    check_only: bool,
    script_relpath: str,
) -> bool:
    """Write or verify a generated keybinding reference; return False when stale."""
    if not check_only:
        output_path.write_text(reference, encoding="utf-8")
        return True

    existing = (
        output_path.read_text(encoding="utf-8") if output_path.is_file() else None
    )
    if reference != existing:
        print(
            f"{output_path} is stale. Run python3 {script_relpath}.",
            file=sys.stderr,
        )
        return False
    return True
