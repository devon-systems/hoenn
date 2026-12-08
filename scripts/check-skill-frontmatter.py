"""Lint the YAML header that skill loaders read from each SKILL.md."""

import sys
from pathlib import Path

import yaml
from yamllint import linter
from yamllint.config import YamlLintConfig

RULES = YamlLintConfig("rules: {key-duplicates: enable, comments: enable}")


def check(path: Path) -> None:
    lines = path.read_text().splitlines(keepends=True)
    if not lines or lines[0].rstrip("\r\n") != "---":
        raise ValueError("expected YAML frontmatter on line 1")
    end = next(
        (i for i in range(1, len(lines)) if lines[i].rstrip("\r\n") == "---"), None
    )
    if end is None:
        raise ValueError("missing closing frontmatter delimiter")
    header = "".join(lines[:end])
    for problem in linter.run(header, RULES):
        raise ValueError(str(problem))
    fields = yaml.safe_load(header)
    for key in ("name", "description"):
        if (
            not isinstance(fields, dict)
            or not isinstance(fields.get(key), str)
            or not fields[key].strip()
        ):
            raise ValueError(f"expected a nonempty {key}")
    # YAML discards trailing comments before the skill loader sees the description.
    for key, value in yaml.compose(header).value:
        if key.value == "description" and value.style not in ("|", ">"):
            if (
                header[value.end_mark.index :]
                .split("\n", 1)[0]
                .lstrip()
                .startswith("#")
            ):
                raise ValueError("quote the description to preserve a literal #")


for filename in sys.argv[1:]:
    try:
        check(Path(filename))
    except (ValueError, yaml.YAMLError) as error:
        sys.exit(f"{filename}: {error}")
