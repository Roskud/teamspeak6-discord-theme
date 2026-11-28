#!/usr/bin/env python3
"""Build the TeamSpeak 6 theme extension (extension/) from the sources in src/.

    python scripts/build.py            regenerate extension/
    python scripts/build.py --check    verify that extension/ is up to date (exit code 1 if not)

Sources
    src/manifest.json    extension metadata and the list of themes
    src/palettes/*.css   colour palettes (--dc-* tokens)
    src/css/*.css        style partials shared by every theme, concatenated in file-name order
    src/css/variants/    partials a theme opts into (its "variants" in the manifest)
    src/icons/*.svg      icons, inlined into the stylesheets as data URIs
    src/preview.svg      thumbnail shown in the TeamSpeak theme picker (template)

Every theme is the shared partials plus its variants, rendered with one palette.
Partials never contain colour literals: they reference palette tokens as
var(--dc-<name>), and the build substitutes the literal values, so the
generated stylesheets do not depend on custom properties at runtime.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "src"
CSS_DIR = SRC_DIR / "css"
VARIANT_DIR = CSS_DIR / "variants"
ICON_DIR = SRC_DIR / "icons"
PALETTE_DIR = SRC_DIR / "palettes"
PREVIEW_TEMPLATE = SRC_DIR / "preview.svg"
MANIFEST = SRC_DIR / "manifest.json"
INSTALLER = ROOT / "install.ps1"
OUT_DIR = ROOT / "extension"

TOKEN_REF = re.compile(r"var\(\s*(--dc-[a-z0-9-]+)\s*\)")
TOKEN_DEF = re.compile(r"(--dc-[a-z0-9-]+)\s*:\s*([^;{}]+?)\s*;")
ICON_REF = re.compile(r'url\("icons/([^"]+)"\)')
CSS_COMMENT = re.compile(r"/\*.*?\*/", re.S)
XML_COMMENT = re.compile(r"<!--.*?-->", re.S)
COLOR_LITERAL = re.compile(r"#[0-9a-fA-F]{3,8}\b|\b(?:rgba?|hsla?)\([^)]*\)")
# Plain black drop shadows look the same in every palette, so they may stay literal.
SHADOW_LITERAL = re.compile(r"rgba\(0, 0, 0, [0-9.]+\)")
# TeamSpeak validates package.json against a schema that is not published and silently skips
# an extension that fails it. Stay within what manifests that are known to load use.
MAX_DESCRIPTION_LENGTH = 160
MAX_KEYWORDS = 5


class BuildError(Exception):
    """A problem in the sources that has to be fixed before the theme can be built."""


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def relative(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def strip_comments(css: str) -> str:
    return CSS_COMMENT.sub("", css)


def blank_comments(css: str) -> str:
    """Remove comments but keep the line structure, for line-accurate messages."""
    return CSS_COMMENT.sub(lambda match: "\n" * match.group(0).count("\n"), css)


# --------------------------------------------------------------------------- sources


def load_manifest() -> dict:
    manifest = json.loads(read_text(MANIFEST))
    themes = manifest.get("themes") or []
    if not themes:
        raise BuildError(f"{relative(MANIFEST)} lists no themes")
    for theme in themes:
        missing = [key for key in ("name", "source", "palette", "image") if key not in theme]
        if missing:
            raise BuildError(f"{relative(MANIFEST)}: a theme entry lacks {', '.join(missing)}")
        theme.setdefault("variants", [])
    for key in ("name", "source"):
        values = [theme[key] for theme in themes]
        if len(set(values)) != len(values):
            raise BuildError(f"{relative(MANIFEST)}: theme '{key}' values must be unique")
    package = manifest["package"]
    if len(package.get("description", "")) > MAX_DESCRIPTION_LENGTH:
        raise BuildError(f"{relative(MANIFEST)}: keep the description within {MAX_DESCRIPTION_LENGTH} characters")
    if len(package.get("keywords", [])) > MAX_KEYWORDS:
        raise BuildError(f"{relative(MANIFEST)}: keep the keywords to at most {MAX_KEYWORDS}")
    return manifest


def load_palette(name: str) -> dict[str, str]:
    path = PALETTE_DIR / f"{name}.css"
    if not path.is_file():
        raise BuildError(f"palette not found: {relative(path)}")
    palette: dict[str, str] = {}
    for token, value in TOKEN_DEF.findall(strip_comments(read_text(path))):
        if token in palette:
            raise BuildError(f"{relative(path)}: {token} is defined twice")
        palette[token] = value
    if not palette:
        raise BuildError(f"{relative(path)}: no --dc-* tokens found")
    return palette


def partial_paths() -> list[Path]:
    """The partials every theme is built from, in cascade order."""
    paths = sorted(CSS_DIR.glob("*.css"))
    if not paths:
        raise BuildError(f"no partials found in {relative(CSS_DIR)}")
    return paths


def variant_path(name: str) -> Path:
    path = VARIANT_DIR / f"{name}.css"
    if not path.is_file():
        raise BuildError(f"variant not found: {relative(path)}")
    return path


def theme_paths(theme: dict) -> list[Path]:
    """Shared partials first, then the theme's variants: later rules win the cascade."""
    return partial_paths() + [variant_path(name) for name in theme["variants"]]


# --------------------------------------------------------------------------- transforms


def resolve_tokens(text: str, palette: dict[str, str], where: str) -> str:
    """Replace every var(--dc-*) reference with the palette's literal value."""
    unknown: set[str] = set()

    def substitute(match: re.Match[str]) -> str:
        token = match.group(1)
        if token not in palette:
            unknown.add(token)
            return match.group(0)
        return palette[token]

    resolved = TOKEN_REF.sub(substitute, text)
    if unknown:
        raise BuildError(f"{where}: tokens missing from the palette: {', '.join(sorted(unknown))}")
    return resolved


def inline_icons(css: str) -> str:
    """Replace url("icons/<file>.svg") with a self-contained data URI."""
    cache: dict[str, str] = {}

    def substitute(match: re.Match[str]) -> str:
        name = match.group(1)
        if name not in cache:
            path = ICON_DIR / name
            if not path.is_file():
                raise BuildError(f"missing icon: {relative(path)}")
            svg = re.sub(r"\s+", " ", XML_COMMENT.sub("", read_text(path)).strip())
            # The icons are only used as mask images, so any opaque colour will do.
            svg = svg.replace("currentColor", "#000000")
            cache[name] = 'url("data:image/svg+xml,' + urllib.parse.quote(svg, safe=":/=") + '")'
        return cache[name]

    return ICON_REF.sub(substitute, css)


def banner(manifest: dict, theme: dict) -> str:
    package = manifest["package"]
    rule = "=" * 74
    return (
        f"/* {rule}\n"
        f"   {theme['name']} - {package['name']} for TeamSpeak 6, v{package['version']}\n"
        f"   Generated by scripts/build.py from src/ - do not edit this file directly.\n"
        f"   {rule} */\n"
    )


# --------------------------------------------------------------------------- checks


def check_balanced(css: str, where: str) -> None:
    """Cheap structural sanity check: every brace and parenthesis must be closed."""
    code = strip_comments(css)
    for opening, closing in ("{}", "()"):
        opened, closed = code.count(opening), code.count(closing)
        if opened != closed:
            raise BuildError(f"{where}: unbalanced '{opening}{closing}' ({opened} opened, {closed} closed)")


def lint_sources(manifest: dict, palettes: dict[str, dict[str, str]]) -> None:
    """Checks that keep every theme complete and the sources tidy."""
    reference_name, *other_names = sorted(palettes)
    reference = palettes[reference_name]
    for name in other_names:
        missing = sorted(set(reference) - set(palettes[name]))
        extra = sorted(set(palettes[name]) - set(reference))
        if missing or extra:
            raise BuildError(
                f"palettes '{reference_name}' and '{name}' define different tokens"
                + (f"; missing in {name}: {', '.join(missing)}" if missing else "")
                + (f"; only in {name}: {', '.join(extra)}" if extra else "")
            )

    used_tokens = set(TOKEN_REF.findall(read_text(PREVIEW_TEMPLATE)))
    used_icons: set[str] = set()
    used_variants = {name for theme in manifest["themes"] for name in theme["variants"]}
    unused_variants = sorted({path.stem for path in VARIANT_DIR.glob("*.css")} - used_variants)
    if unused_variants:
        raise BuildError(f"variants that no theme uses: {', '.join(unused_variants)}")

    for path in partial_paths() + [variant_path(name) for name in sorted(used_variants)]:
        text = read_text(path)
        check_balanced(text, relative(path))
        used_tokens.update(TOKEN_REF.findall(text))
        used_icons.update(ICON_REF.findall(text))
        for number, line in enumerate(blank_comments(text).splitlines(), 1):
            for literal in COLOR_LITERAL.findall(line):
                if not SHADOW_LITERAL.fullmatch(literal):
                    raise BuildError(
                        f"{relative(path)}:{number}: colour literal {literal} - "
                        f"use a palette token (src/palettes) so that every theme stays complete"
                    )

    unused_tokens = sorted(set(reference) - used_tokens)
    if unused_tokens:
        raise BuildError(f"palette tokens that nothing uses: {', '.join(unused_tokens)}")
    unused_icons = sorted({path.name for path in ICON_DIR.glob("*.svg")} - used_icons)
    if unused_icons:
        raise BuildError(f"icons that no partial references: {', '.join(unused_icons)}")


def installer_problems(manifest: dict) -> list[str]:
    """install.ps1 carries its own copy of the theme table; make sure it has not drifted."""
    installer = read_text(INSTALLER)
    problems = []
    for theme in manifest["themes"]:
        entry = r'Name\s*=\s*"{}"\s*;\s*File\s*=\s*"{}"'.format(re.escape(theme["name"]), re.escape(theme["source"]))
        if not re.search(entry, installer):
            problems.append(f"install.ps1 does not list theme '{theme['name']}' ({theme['source']})")
    version = manifest["package"]["version"]
    if f'"{version}"' not in installer:
        problems.append(f"install.ps1 does not mention version {version}")
    if not installer.isascii():
        # Windows PowerShell 5.1 misreads non-ASCII characters when the script is piped through "irm | iex".
        problems.append("install.ps1 must stay pure ASCII")
    return problems


# --------------------------------------------------------------------------- rendering


def render_theme(manifest: dict, theme: dict, palette: dict[str, str]) -> str:
    body = "\n".join(read_text(path) for path in theme_paths(theme))
    css = banner(manifest, theme) + "\n" + body
    css = inline_icons(resolve_tokens(css, palette, theme["source"]))
    check_balanced(css, theme["source"])
    return css


def render_package(manifest: dict) -> str:
    package = dict(manifest["package"])
    package["content"] = {
        "themes": [
            {"name": theme["name"], "source": theme["source"], "apiVersion": 1, "image": theme["image"]}
            for theme in manifest["themes"]
        ]
    }
    return json.dumps(package, indent=2, ensure_ascii=False) + "\n"


def render_all(manifest: dict) -> dict[str, str]:
    """Return every generated file as {file name inside extension/: content}."""
    palettes = {theme["palette"]: load_palette(theme["palette"]) for theme in manifest["themes"]}
    lint_sources(manifest, palettes)

    preview = read_text(PREVIEW_TEMPLATE)
    outputs: dict[str, str] = {}
    for theme in manifest["themes"]:
        palette = palettes[theme["palette"]]
        outputs[theme["source"]] = render_theme(manifest, theme, palette)
        outputs[theme["image"]] = resolve_tokens(preview, palette, theme["image"])
    outputs["package.json"] = render_package(manifest)
    return outputs


def output_problems(outputs: dict[str, str]) -> list[str]:
    """Compare extension/ with what the sources produce (line endings are ignored)."""
    problems = []
    for name, content in outputs.items():
        path = OUT_DIR / name
        if not path.is_file():
            problems.append(f"extension/{name} is missing - run: python scripts/build.py")
        elif read_text(path).replace("\r\n", "\n") != content:
            problems.append(f"extension/{name} is out of date - run: python scripts/build.py")
    return problems


def stray_outputs(outputs: dict[str, str]) -> list[str]:
    """Files in extension/ that the build does not produce would still be shipped to users."""
    if not OUT_DIR.is_dir():
        return []
    return sorted(path.name for path in OUT_DIR.iterdir() if path.name not in outputs)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build the TeamSpeak 6 theme extension from src/.")
    parser.add_argument("--check", action="store_true", help="only verify that extension/ is up to date")
    args = parser.parse_args(argv)

    try:
        manifest = load_manifest()
        outputs = render_all(manifest)
    except BuildError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    problems = installer_problems(manifest)
    problems += [f"extension/{name} is not produced by the build - delete it" for name in stray_outputs(outputs)]

    if args.check:
        problems += output_problems(outputs)
    else:
        OUT_DIR.mkdir(exist_ok=True)
        for name, content in outputs.items():
            (OUT_DIR / name).write_text(content, encoding="utf-8")
            print(f"wrote extension/{name} ({len(content.encode('utf-8')):,} bytes)")

    for problem in problems:
        print(f"error: {problem}", file=sys.stderr)
    if args.check and not problems:
        print(f"extension/ is up to date ({len(outputs)} files)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
