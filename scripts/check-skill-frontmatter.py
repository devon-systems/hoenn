"""Lint the YAML header that skill loaders read from each SKILL.md."""

import sys
from collections.abc import Sequence
from pathlib import Path

import yaml
from yamllint import linter
from yamllint.config import YamlLintConfig

RULES = YamlLintConfig("rules: {key-duplicates: enable, comments: enable}")


def check(path: Path) -> str:
    """Validate one SKILL.md frontmatter header and return its skill name."""
    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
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

    skill_name: str = fields["name"].strip()
    if skill_name != path.parent.name:
        raise ValueError(
            f"frontmatter name {skill_name!r} does not match directory "
            f"{path.parent.name!r}"
        )

    # YAML discards trailing comments before the skill loader sees the description.
    for key, value in yaml.compose(header).value:
        if (
            key.value == "description"
            and value.style not in ("|", ">")
            and header[value.end_mark.index :]
            .split("\n", 1)[0]
            .lstrip()
            .startswith("#")
        ):
            raise ValueError("quote the description to preserve a literal #")

    return skill_name


def main(argv: Sequence[str]) -> None:
    seen_names: dict[str, Path] = {}
    for filename in argv:
        path = Path(filename)
        try:
            skill_name = check(path)
            if skill_name in seen_names:
                raise ValueError(
                    f"duplicate skill name {skill_name!r} "
                    f"(also in {seen_names[skill_name]})"
                )
            seen_names[skill_name] = path
        except (ValueError, yaml.YAMLError) as error:
            sys.exit(f"{filename}: {error}")


if __name__ == "__main__":
    main(sys.argv[1:])
