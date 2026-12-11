#!/usr/bin/env python3
"""Eva Creator UI pass 2 mockups (offline, deterministic).

Renders every page of mockups.py with headless Chromium into ../mockups/.
Fonts come from the product bundle (assets/fonts, SIL OFL 1.1) and are embedded as data URIs,
Lucide icons from assets/icons (ISC), the app icon from ./assets (approved Bolt Notch masters).
No network access is needed.

Usage (from the repository root):
    python3 docs/design/2026-12-10-ui-pass2/src/build.py [--chromium PATH] [--only NAME] [--set pass2|pass3|040]

--set pass3 renders pass3.pages() into ../mockups-pass3/ (pass 2 output stays for comparison).
--set 040 renders pass040.pages() (spec §15, addendum 0.4.0) into ../mockups-040/.
"""
from __future__ import annotations

import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import mockups  # noqa: E402

OUT = HERE.parent / "mockups"
OUT3 = HERE.parent / "mockups-pass3"


def shoot(chromium: str, html_path: pathlib.Path, w: int, h: int, out: pathlib.Path) -> None:
    subprocess.run(
        [
            chromium, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-sandbox",
            "--force-device-scale-factor=1", f"--window-size={w},{h}", "--font-render-hinting=none",
            "--virtual-time-budget=3000", f"--screenshot={out}", html_path.as_uri(),
        ],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    print("wrote", out.name, f"{w}x{h}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--chromium", default=shutil.which("chromium") or "chromium")
    ap.add_argument("--only", default="")
    ap.add_argument("--set", default="pass2", choices=["pass2", "pass3", "040"])
    args = ap.parse_args()
    if args.set == "040":
        import pass040
        mod, out = pass040, HERE.parent / "mockups-040"
    elif args.set == "pass3":
        import pass3
        mod, out = pass3, OUT3
    else:
        mod, out = mockups, OUT
    out.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        for name, (w, h, body) in mod.pages().items():
            if args.only and args.only not in name:
                continue
            p = pathlib.Path(td) / f"{name}.html"
            p.write_text(mod.shell(w, h, body), encoding="utf-8")
            shoot(args.chromium, p, w, h, out / f"{name}.png")


if __name__ == "__main__":
    main()
