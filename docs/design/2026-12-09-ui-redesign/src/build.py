#!/usr/bin/env python3
"""Builds the 0.4.0 UI mockups.

1. Inlines assets/icons/*.svg as an SVG <symbol> sprite into mockup.src.html and icons-grid.src.html.
2. Renders every state at 1440x960 and 1280x800 with headless Chromium into ../mockups/.

Usage (from the repository root):
    python3 docs/design/2026-12-09-ui-redesign/src/build.py [--chromium PATH]
Requires: python3, chromium (or `nix shell nixpkgs#chromium`), network access to Google Fonts
(falls back to DejaVu Sans otherwise).
"""
import argparse
import base64
import json
import pathlib
import re
import shutil
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[3]
ICONS = ROOT / "assets" / "icons"
APP_ICON = ROOT / "assets" / "icon" / "eva-creator-small.svg"
OUT = HERE.parent / "mockups"

EDITOR_STATES = ["normal", "tooltip", "main-menu", "help-menu", "settings-menu", "settings-dialog", "about"]
SIZES = [(1440, 960), (1280, 800)]
LAUNCHER_STATES = ["launcher", "launcher-update"]
LAUNCHER_SIZE = (960, 640)


def sprite() -> tuple[str, list[str]]:
    names = sorted(p.stem for p in ICONS.glob("*.svg"))
    parts = ['<svg width="0" height="0" style="position:absolute">']
    for name in names:
        src = (ICONS / f"{name}.svg").read_text()
        inner = re.search(r"<svg[^>]*>(.*)</svg>", src, re.S).group(1).strip()
        parts.append(f'<symbol id="i-{name}" viewBox="0 0 24 24">{inner}</symbol>')
    parts.append("</svg>")
    return "\n".join(parts), names


def build_html(tmp: pathlib.Path) -> tuple[pathlib.Path, pathlib.Path]:
    sp, names = sprite()
    icon_uri = "data:image/svg+xml;base64," + base64.b64encode(APP_ICON.read_bytes()).decode()
    mock = (HERE / "mockup.src.html").read_text().replace("<!--ICON_SPRITE-->", sp).replace("APP_ICON", icon_uri)
    grid = (HERE / "icons-grid.src.html").read_text().replace("<!--ICON_SPRITE-->", sp)
    grid = grid.replace("ICON_NAMES", json.dumps(names))
    mock_path, grid_path = tmp / "mockup.html", tmp / "icons-grid.html"
    mock_path.write_text(mock)
    grid_path.write_text(grid)
    return mock_path, grid_path


def shoot(chromium: str, url: str, size: tuple[int, int], out: pathlib.Path) -> None:
    subprocess.run(
        [
            chromium, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-sandbox",
            "--force-device-scale-factor=1", f"--window-size={size[0]},{size[1]}",
            "--virtual-time-budget=4000", f"--screenshot={out}", url,
        ],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    print("wrote", out.relative_to(ROOT))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--chromium", default=shutil.which("chromium") or "chromium")
    args = ap.parse_args()
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        mock, grid = build_html(pathlib.Path(td))
        for w, h in SIZES:
            for i, state in enumerate(EDITOR_STATES, 1):
                url = f"{mock.as_uri()}?w={w}&h={h}&state={state}"
                shoot(args.chromium, url, (w, h), OUT / f"{w}x{h}_{i:02d}_{state}.png")
        for i, state in enumerate(LAUNCHER_STATES, 1):
            w, h = LAUNCHER_SIZE
            shoot(args.chromium, f"{mock.as_uri()}?w={w}&h={h}&state={state}", (w, h),
                  OUT / f"launcher_{w}x{h}_{i:02d}_{state.replace('launcher-', '') if '-' in state else 'up_to_date'}.png")
        rows = (len(list(ICONS.glob('*.svg'))) + 3) // 4
        shoot(args.chromium, grid.as_uri(), (1200, 150 + rows * 61 + 24), OUT / "icons_grid_16_20px.png")


if __name__ == "__main__":
    main()
