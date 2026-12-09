#!/usr/bin/env python3
"""Offline WCAG 2.1 contrast + Machado 2009 CVD check for UI pass 2-3 colour pairs.

Standalone: no third-party packages. Usage: python3 contrast_check.py > ../mockups/contrast-report.txt
Formulas: WCAG 2.1 relative luminance; Machado, Oliveira & Fernandes 2009 (severity 1.0, linear RGB);
CIEDE2000 colour difference.
"""
from __future__ import annotations

import math
import sys

from mockups import NODE, PORT_FLOW, T

MACHADO_2009 = {
    "prot": (
        (0.152286, 1.052583, -0.204868),
        (0.114503, 0.786281, 0.099216),
        (-0.003882, -0.048116, 1.051998),
    ),
    "deut": (
        (0.367322, 0.860646, -0.227968),
        (0.280085, 0.672501, 0.047413),
        (-0.011820, 0.042940, 0.968881),
    ),
    "trit": (
        (1.255528, -0.076749, -0.178779),
        (-0.078411, 0.930809, 0.147602),
        (0.004733, 0.691367, 0.303900),
    ),
}


def hex_to_rgb(hex_color: str) -> tuple[float, float, float]:
    h = hex_color.strip().lstrip("#")
    if len(h) != 6:
        raise ValueError(f"Expected 6-digit hex color, got: {hex_color!r}")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def rgb_to_hex(rgb: tuple[float, float, float]) -> str:
    return "#" + "".join(f"{max(0, min(255, round(c * 255.0))):02X}" for c in rgb)


def srgb_to_linear(channel: float) -> float:
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def linear_to_srgb(channel: float) -> float:
    c = max(0.0, min(1.0, channel))
    return 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1.0 / 2.4)) - 0.055


def relative_luminance(hex_color: str) -> float:
    r, g, b = (srgb_to_linear(c) for c in hex_to_rgb(hex_color))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast_ratio(hex_a: str, hex_b: str) -> float:
    l1 = relative_luminance(hex_a)
    l2 = relative_luminance(hex_b)
    hi, lo = (l1, l2) if l1 >= l2 else (l2, l1)
    return (hi + 0.05) / (lo + 0.05)


def simulate_cvd(hex_color: str, mode: str) -> str:
    if mode == "normal":
        return hex_color.upper()
    lin = tuple(srgb_to_linear(c) for c in hex_to_rgb(hex_color))
    m = MACHADO_2009[mode]
    out = tuple(max(0.0, min(1.0, m[i][0] * lin[0] + m[i][1] * lin[1] + m[i][2] * lin[2])) for i in range(3))
    return rgb_to_hex(tuple(linear_to_srgb(c) for c in out))


def hex_to_lab(hex_color: str) -> tuple[float, float, float]:
    r, g, b = (srgb_to_linear(c) for c in hex_to_rgb(hex_color))
    x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
    y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b) / 1.00000
    z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883

    def _f(t: float) -> float:
        return t ** (1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0

    fx, fy, fz = _f(x), _f(y), _f(z)
    return (116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


def delta_e2000(hex_a: str, hex_b: str) -> float:
    l1, a1, b1 = hex_to_lab(hex_a)
    l2, a2, b2 = hex_to_lab(hex_b)
    c1 = math.hypot(a1, b1)
    c2 = math.hypot(a2, b2)
    c_bar = 0.5 * (c1 + c2)
    c_bar7 = c_bar**7
    g = 0.5 * (1.0 - math.sqrt(c_bar7 / (c_bar7 + 25.0**7)))
    a1p = (1.0 + g) * a1
    a2p = (1.0 + g) * a2
    c1p = math.hypot(a1p, b1)
    c2p = math.hypot(a2p, b2)
    h1p = (math.degrees(math.atan2(b1, a1p)) % 360.0) if c1p > 1e-9 else 0.0
    h2p = (math.degrees(math.atan2(b2, a2p)) % 360.0) if c2p > 1e-9 else 0.0
    dlp = l2 - l1
    dcp = c2p - c1p
    if c1p * c2p == 0.0:
        dhp = 0.0
    elif abs(h2p - h1p) <= 180.0:
        dhp = h2p - h1p
    elif h2p - h1p > 180.0:
        dhp = h2p - h1p - 360.0
    else:
        dhp = h2p - h1p + 360.0
    dh_cap = 2.0 * math.sqrt(c1p * c2p) * math.sin(math.radians(0.5 * dhp))
    l_bar = 0.5 * (l1 + l2)
    c_barp = 0.5 * (c1p + c2p)
    if c1p * c2p == 0.0:
        h_barp = h1p + h2p
    elif abs(h1p - h2p) <= 180.0:
        h_barp = 0.5 * (h1p + h2p)
    elif h1p + h2p < 360.0:
        h_barp = 0.5 * (h1p + h2p + 360.0)
    else:
        h_barp = 0.5 * (h1p + h2p - 360.0)
    t_val = (
        1.0
        - 0.17 * math.cos(math.radians(h_barp - 30.0))
        + 0.24 * math.cos(math.radians(2.0 * h_barp))
        + 0.32 * math.cos(math.radians(3.0 * h_barp + 6.0))
        - 0.20 * math.cos(math.radians(4.0 * h_barp - 63.0))
    )
    d_theta = 30.0 * math.exp(-(((h_barp - 275.0) / 25.0) ** 2))
    c_barp7 = c_barp**7
    rc = 2.0 * math.sqrt(c_barp7 / (c_barp7 + 25.0**7))
    sl = 1.0 + (0.015 * ((l_bar - 50.0) ** 2)) / math.sqrt(20.0 + (l_bar - 50.0) ** 2)
    sc = 1.0 + 0.045 * c_barp
    sh = 1.0 + 0.015 * c_barp * t_val
    rt = -math.sin(math.radians(2.0 * d_theta)) * rc
    return math.sqrt(
        (dlp / sl) ** 2
        + (dcp / sc) ** 2
        + (dh_cap / sh) ** 2
        + rt * (dcp / sc) * (dh_cap / sh)
    )



# ------------------------------------------------------------------------------------------------
# Pass 3 rules
#  * WCAG column = normal vision only (WCAG 2.1 SC 1.4.3 text 4.5:1, SC 1.4.11 non-text 3:1).
#  * CVD column = internal Castbolt criterion: the same threshold under Machado 2009 deut/prot/trit.
#    It never says PASS; it says OK or BELOW, and BELOW must name the non-colour channel.
#  * Exceptions are explicit: decorative, disabled (WCAG exempt), forbidden (combination banned by rule).
# ------------------------------------------------------------------------------------------------
MODES = ("normal", "deut", "prot", "trit")
CVD_MODES = ("deut", "prot", "trit")
NEED = {"text": 4.5, "ui": 3.0, "deco": 0.0, "disabled": 0.0, "forbidden": 3.0}

t = T
# Candidates proposed in the Pass 2 review. Not approved tokens.
CAND = {"hover": "#456D64", "error_text": "#EA8179", "border": "#77766D"}
# Pass 3 contextual aliases (existing values only, no new colours).
SCROLL_GRABBER = t["faint"]          # #828078, was selected #34342F (1.34:1)
BORDER_ON_RAISED = t["faint"]        # fallback if a bordered control must sit on raised


def C(cid, label, fg, bg, kind, channel="", need=None):
    return dict(id=cid, label=label, fg=fg, bg=bg, kind=kind, channel=channel,
                need=need if need is not None else NEED[kind])


CHECKS = [
    # --- text 4.5:1 -------------------------------------------------------------------------
    C("T01", "Text primary on deep (canvas, input well, pressed button)", t["text"], t["deep"], "text"),
    C("T02", "Text primary on base (footers, insets, read-only)", t["text"], t["base"], "text"),
    C("T03", "Text primary on surface (panels, node body)", t["text"], t["surface"], "text"),
    C("T04", "Text primary on raised (chrome, node header, secondary)", t["text"], t["raised"], "text"),
    C("T05", "Text primary on selected (hover, selected row)", t["text"], t["selected"], "text"),
    C("T06", "Primary label on fill #3F635B (default, and hover = fill + accent_h border)", t["text"], t["fill"], "text"),
    C("T07", "Primary label on fill_h #497269 (Pass 2 hover; NOT used in Pass 3)", t["text"], t["fill_h"], "text", "replaced by T06 + border"),
    C("T08", "Primary label on fill_p #32514A (pressed)", t["text"], t["fill_p"], "text"),
    C("T09", "Muted text2 on surface (labels, hints)", t["text2"], t["surface"], "text"),
    C("T10", "Muted text2 on base", t["text2"], t["base"], "text"),
    C("T11", "Muted text2 on raised (node ID, idle tab, tooltip shortcut)", t["text2"], t["raised"], "text"),
    C("T12", "Muted text2 on deep (placeholder)", t["text2"], t["deep"], "text"),
    C("T13", "Muted text2 on selected (FORBIDDEN, use text2_sel)", t["text2"], t["selected"], "forbidden", "rule: muted on L5 = text2_sel", 4.5),
    C("T14", "Muted text2_sel on selected (counter in selected row, selected node ID)", t["text2_sel"], t["selected"], "text"),
    C("T15", "Link accent_h on surface", t["accent_h"], t["surface"], "text"),
    C("T16", "Link accent_h on base", t["accent_h"], t["base"], "text"),
    C("T17", "Error message text: primary on surface (Pass 3 rule: light text + icon + border)", t["text"], t["surface"], "text"),
    C("T18", "Error text in #D6635B on surface (Pass 2; NOT used for text in Pass 3)", t["error"], t["surface"], "text", "replaced by T17"),
    C("T19", "OK tag text on base (UP TO DATE)", t["ok"], t["base"], "text"),
    C("T20", "Info tag text on base (UPDATE AVAILABLE)", t["info"], t["base"], "text"),
    C("T21", "Warn counter text on surface (>= 90 % of limit)", t["warn"], t["surface"], "text"),
    C("T22", "Dark label #161614 on accent body (REC active: STOP RECORDING, timer)", "#161614", t["accent"], "text"),
    C("T23", "Ivory label on fill (REC idle: Record take)", t["text"], t["fill"], "text"),
    C("T24", "Disabled text faint on raised", t["faint"], t["raised"], "disabled"),
    C("T25", "Disabled text faint on surface", t["faint"], t["surface"], "disabled"),
    # --- non-text 3:1 -----------------------------------------------------------------------
    C("U01", "Field / secondary / checkbox border_strong on surface", t["border_strong"], t["surface"], "ui"),
    C("U02", "Field border_strong on base (left form, dialog footer)", t["border_strong"], t["base"], "ui"),
    C("U03", "Field border_strong on deep (canvas toolbar edge, popup on canvas)", t["border_strong"], t["deep"], "ui"),
    C("U04", "Field border_strong on raised (FORBIDDEN combination)", t["border_strong"], t["raised"], "forbidden", "rule: no bordered controls on raised"),
    C("U05", "Contextual BORDER_ON_RAISED = faint #828078 on raised (fallback)", BORDER_ON_RAISED, t["raised"], "ui"),
    C("U06", "Focus ring accent on surface", t["accent"], t["surface"], "ui"),
    C("U07", "Focus ring accent on base", t["accent"], t["base"], "ui"),
    C("U08", "Focus ring accent on deep", t["accent"], t["deep"], "ui"),
    C("U09", "Focus ring accent on raised", t["accent"], t["raised"], "ui"),
    C("U10", "Focus ring accent on selected (focused hovered row)", t["accent"], t["selected"], "ui"),
    C("U11", "Primary hover border accent_h vs surface", t["accent_h"], t["surface"], "ui"),
    C("U12", "Primary hover border accent_h vs fill (inner edge)", t["accent_h"], t["fill"], "deco",
      "hover is pointer feedback; the outer edge U11 (6.81) carries it"),
    C("U13", "Toggle off knob icon vs track deep", t["icon"], t["deep"], "ui"),
    C("U14", "Toggle on knob ivory vs fill", t["text"], t["fill"], "ui"),
    C("U15", "Toggle on track border accent vs surface", t["accent"], t["surface"], "ui"),
    C("U16", "Checkbox check glyph ivory vs fill", t["text"], t["fill"], "ui"),
    C("U17", "Destructive border error vs surface", t["error"], t["surface"], "ui"),
    C("U18", "Destructive border error vs base", t["error"], t["base"], "ui"),
    C("U19", "Error field border / icon vs surface", t["error"], t["surface"], "ui"),
    C("U20", "Tab selected bar accent vs raised", t["accent"], t["raised"], "ui"),
    C("U21", "Toolbar icon vs raised", t["icon"], t["raised"], "ui"),
    C("U22", "Toolbar on: accent_h icon vs selected", t["accent_h"], t["selected"], "ui"),
    C("U23", "Scrollbar grabber idle SCROLL_GRABBER (faint) vs surface", SCROLL_GRABBER, t["surface"], "ui"),
    C("U24", "Scrollbar grabber idle vs deep (canvas)", SCROLL_GRABBER, t["deep"], "ui"),
    C("U25", "Scrollbar grabber idle vs raised (popup list)", SCROLL_GRABBER, t["raised"], "ui"),
    C("U26", "Scrollbar grabber idle vs base (launcher notes)", SCROLL_GRABBER, t["base"], "ui"),
    C("U27", "Scrollbar grabber hover text2 vs surface", t["text2"], t["surface"], "ui"),
    C("U28", "Scrollbar grabber drag accent vs surface", t["accent"], t["surface"], "ui"),
    C("U29", "Scrollbar grabber idle selected #34342F (Pass 2; replaced)", t["selected"], t["surface"], "ui", "replaced by U23"),
    C("U30", "Port flow #7494AD vs deep", PORT_FLOW, t["deep"], "ui"),
    C("U31", "Port flow vs surface (half on card)", PORT_FLOW, t["surface"], "ui"),
    C("U32", "Port CHOICE vs deep", NODE["CHOICE"][0], t["deep"], "ui"),
    C("U33", "Port BRANCH vs deep", NODE["BRANCH"][0], t["deep"], "ui"),
    C("U34", "Port hover ring ivory vs deep", t["text"], t["deep"], "ui"),
    C("U35", "Port invalid error x/outline vs deep", t["error"], t["deep"], "ui"),
    C("U36", "Wire flow vs deep", PORT_FLOW, t["deep"], "ui"),
    C("U37", "Node marker glyph #161614 on START", "#161614", NODE["START"][0], "ui"),
    C("U38", "Node marker glyph on SPEECH", "#161614", NODE["SPEECH"][0], "ui"),
    C("U39", "Node marker glyph on CHOICE", "#161614", NODE["CHOICE"][0], "ui"),
    C("U40", "Node marker glyph on BRANCH", "#161614", NODE["BRANCH"][0], "ui"),
    C("U41", "Node marker glyph on SET_VAR", "#161614", NODE["SET_VAR"][0], "ui"),
    C("U42", "Node marker glyph on COMMAND", "#161614", NODE["COMMAND"][0], "ui"),
    C("U43", "Node marker glyph on END (graphic glyph, 3:1 applies)", "#161614", NODE["END"][0], "ui"),
    C("U44", "Selected border accent vs deep", t["accent"], t["deep"], "ui"),
    C("U45", "LIVE border #E0A444 vs deep", t["sim"], t["deep"], "ui"),
    C("U46", "MCP border #6CC4BC vs deep", t["mcp"], t["deep"], "ui"),
    C("U47", "Selection bar accent (2 px under header) vs selected header", t["accent"], t["selected"], "ui"),
    C("U48", "LIVE tag text/border vs raised header", t["sim"], t["raised"], "ui"),
    C("U49", "MCP tag text/border vs raised header", t["mcp"], t["raised"], "ui"),
    C("U50", "Info stripe vs base", t["info"], t["base"], "ui"),
    C("U51", "REC stop square #11110F on module #D94B3D", "#11110F", t["rec"], "ui", "square shape + label + timer"),
    C("U52", "REC accent body vs surface (button boundary)", t["accent"], t["surface"], "ui"),
    C("U53", "REC module #D94B3D vs surface", t["rec"], t["surface"], "ui", "body boundary U52 + stop glyph + label"),
    C("U54", "REC level meter accent bars vs deep well", t["accent"], t["deep"], "ui"),
    C("U55", "Idle REC dot ivory vs fill", t["text"], t["fill"], "ui"),
    C("U56", "Progress bar fill accent vs deep track", t["accent"], t["deep"], "ui"),
    C("U57", "Disabled icon icon_dis on raised", t["icon_dis"], t["raised"], "disabled"),
    C("U58", "Primary button fill vs surface (boundary; label identifies the control)", t["fill"], t["surface"], "deco",
      "label text T06 identifies the control (SC 1.4.11 does not require the boundary)"),
    # --- decorative ---------------------------------------------------------------------------
    C("D01", "Grid minor dot #1C1C19 vs deep", t["grid_minor"], t["deep"], "deco", "spatial texture only; snap is shown by node movement"),
    C("D02", "Grid major dot border_subtle vs deep", t["border_subtle"], t["deep"], "deco", "spatial texture only"),
    C("D03", "Seam deep vs raised", t["deep"], t["raised"], "deco", "structure; regions also differ by content"),
    C("D04", "Row separator border_subtle vs surface", t["border_subtle"], t["surface"], "deco", "grouping is also given by spacing"),
    C("D05", "Read-only field border_subtle vs surface", t["border_subtle"], t["surface"], "deco",
      "read-only is not operable for input; text T02 stays readable and selectable"),
]

# State pairs that must stay distinguishable: CIEDE2000 between simulated colours, plus grayscale dL*.
DIST = [
    ("Port free (deep fill) vs connected (flow fill)", t["deep"], PORT_FLOW, "fill vs outline"),
    ("Port connected vs invalid", PORT_FLOW, t["error"], "x glyph"),
    ("Port CHOICE connected vs invalid", NODE["CHOICE"][0], t["error"], "x glyph"),
    ("Toggle track off deep vs on fill", t["deep"], t["fill"], "knob position + On/Off label"),
    ("Secondary default raised vs hover selected", t["raised"], t["selected"], "pointer only (hover)"),
    ("Secondary hover selected vs pressed deep", t["selected"], t["deep"], "pointer only"),
    ("Destructive default surface vs hover selected", t["surface"], t["selected"], "pointer only"),
    ("Primary default fill vs pressed fill_p", t["fill"], t["fill_p"], "pointer only"),
    ("Primary default vs hover candidate #456D64", t["fill"], CAND["hover"], "accent_h border"),
    ("Status ok vs warn", t["ok"], t["warn"], "icon shape"),
    ("Status ok vs error", t["ok"], t["error"], "icon shape"),
    ("Selected accent vs LIVE", t["accent"], t["sim"], "LIVE tag"),
    ("LIVE vs MCP", t["sim"], t["mcp"], "tags"),
    ("Selected accent vs MCP", t["accent"], t["mcp"], "MCP tag + selected header"),
    ("REC module vs accent body", t["rec"], t["accent"], "1 px #161614 seam + stop square"),
    ("REC idle fill vs active body", t["fill"], t["accent"], "label + dot vs square + timer"),
    ("Node START vs END", NODE["START"][0], NODE["END"][0], "glyph + type label"),
    ("Node SPEECH vs SET_VAR", NODE["SPEECH"][0], NODE["SET_VAR"][0], "glyph + type label"),
    ("Node CHOICE vs COMMAND", NODE["CHOICE"][0], NODE["COMMAND"][0], "glyph + type label"),
    ("Node BRANCH vs SPEECH", NODE["BRANCH"][0], NODE["SPEECH"][0], "glyph + type label"),
]

# Candidate evaluation: (candidate key, label, fg, bg, kind)
CAND_CHECKS = [
    ("hover", "Primary label on hover candidate", t["text"], CAND["hover"], "text"),
    ("hover", "Hover candidate vs surface (boundary, informational)", CAND["hover"], t["surface"], "deco"),
    ("error_text", "Error text candidate on surface", CAND["error_text"], t["surface"], "text"),
    ("error_text", "Error text candidate on base", CAND["error_text"], t["base"], "text"),
    ("error_text", "Error text candidate on raised", CAND["error_text"], t["raised"], "text"),
    ("error_text", "Error text candidate on deep", CAND["error_text"], t["deep"], "text"),
    ("border", "Strong border candidate on raised", CAND["border"], t["raised"], "ui"),
    ("border", "Strong border candidate on surface", CAND["border"], t["surface"], "ui"),
    ("border", "Strong border candidate on base", CAND["border"], t["base"], "ui"),
    ("border", "Strong border candidate on deep", CAND["border"], t["deep"], "ui"),
]


def ratios(fg, bg):
    return {m: contrast_ratio(simulate_cvd(fg, m), simulate_cvd(bg, m)) for m in MODES}


def verdicts(kind, r, need):
    if kind == "deco":
        return "n/a deco", "n/a"
    if kind == "disabled":
        return "exempt", "n/a"
    w = "PASS" if r["normal"] >= need else "FAIL"
    if kind == "forbidden":
        w = "FORBIDDEN"
    worst = min(CVD_MODES, key=lambda m: r[m])
    cvd = "OK" if r[worst] >= need else f"BELOW ({worst})"
    return w, cvd


def lstar(h):
    return hex_to_lab(h)[0]


def main() -> int:
    out = sys.stdout
    unexpected = 0
    below = []
    out.write("Eva Creator UI pass 3 - contrast report (generated by src/contrast_check.py, offline)\n")
    out.write("WCAG column = normal vision (SC 1.4.3 text 4.5:1, SC 1.4.11 non-text 3:1).\n")
    out.write("CVD column  = internal Castbolt criterion, same threshold under Machado 2009 deut/prot/trit.\n")
    out.write("              It is not a WCAG requirement and never reads PASS: OK or BELOW + non-colour channel.\n")
    out.write("Static colour pairs only. Real pixels at UI scale 1.25/1.5/2.0 are verified after implementation.\n\n")
    hdr = f"{'id':<4} {'pair':<78} {'fg':>8} {'bg':>8} {'kind':<9} {'need':>4} {'normal':>6} {'WCAG':<10} {'deut':>5} {'prot':>5} {'trit':>5} {'CVD int.':<12} channel\n"
    out.write(hdr + "-" * (len(hdr) + 20) + "\n")
    for c in CHECKS:
        r = ratios(c["fg"], c["bg"])
        need = c["need"]
        w, cvd = verdicts(c["kind"], r, need)
        if w == "FAIL" and "replaced" not in c["channel"]:
            unexpected += 1
        if cvd.startswith("BELOW"):
            below.append((c, r, cvd))
        out.write(f"{c['id']:<4} {c['label']:<78} {c['fg']:>8} {c['bg']:>8} {c['kind']:<9} {need:>4.1f} {r['normal']:6.2f} {w:<10} "
                  f"{r['deut']:5.2f} {r['prot']:5.2f} {r['trit']:5.2f} {cvd:<12} {c['channel']}\n")

    out.write("\nExceptions (explicit)\n---------------------\n")
    for c in CHECKS:
        if c["kind"] in ("deco", "disabled", "forbidden") or "replaced" in c["channel"]:
            r = ratios(c["fg"], c["bg"])
            why = {"deco": "decorative / not needed to identify a control",
                   "disabled": "WCAG 1.4.3 / 1.4.11 exempt (inactive control); still >= 2:1 and labelled",
                   "forbidden": "combination banned by rule; must not appear in UI"}.get(c["kind"], "Pass 2 value, not used in Pass 3")
            if "replaced" in c["channel"]:
                why = "Pass 2 value, not used in Pass 3 (" + c["channel"] + ")"
            out.write(f"{c['id']:<4} {r['normal']:5.2f}  {c['label']}\n       -> {why}"
                      + (f"; {c['channel']}" if c['channel'] and 'replaced' not in c['channel'] else "") + "\n")
    out.write("\nBelow the internal CVD threshold (normal vision passes; non-colour channel required)\n")
    out.write("-------------------------------------------------------------------------------------\n")
    for c, r, cvd in below:
        if "replaced" in c["channel"] or c["kind"] == "forbidden":
            continue
        out.write(f"{c['id']:<4} {c['label']}: normal {r['normal']:.2f}, {cvd} {min(r[m] for m in CVD_MODES):.2f}"
                  f" -> channel: {c['channel'] or 'MISSING'}\n")
        if not c["channel"]:
            unexpected += 1

    out.write("\nCandidates from the Pass 2 review (NOT approved; for decision)\n--------------------------------------------------------------\n")
    for key, label, fg, bg, kind in CAND_CHECKS:
        r = ratios(fg, bg)
        w, cvd = verdicts(kind, r, NEED[kind])
        out.write(f"{key:<11} {label:<52} {fg:>8} {bg:>8} normal {r['normal']:5.2f} {w:<9} "
                  f"deut {r['deut']:5.2f} prot {r['prot']:5.2f} trit {r['trit']:5.2f} CVD {cvd}\n")

    out.write("\nState distinguishability (CIEDE2000 between simulated colours; gray dL* = grayscale lightness difference)\n")
    out.write("---------------------------------------------------------------------------------------------------------\n")
    out.write(f"{'pair':<52} {'normal':>6} {'deut':>6} {'prot':>6} {'trit':>6} {'gray dL*':>8}  non-colour channel\n")
    for label, a, b, ch in DIST:
        des = [delta_e2000(simulate_cvd(a, m), simulate_cvd(b, m)) for m in MODES]
        dl = abs(lstar(a) - lstar(b))
        out.write(f"{label:<52} " + " ".join(f"{d:6.1f}" for d in des) + f" {dl:8.1f}  {ch}\n")
    out.write(f"\nUnexpected WCAG failures (normal vision, non-exempt, not replaced): {unexpected}\n")
    return 1 if unexpected else 0


if __name__ == "__main__":
    raise SystemExit(main())
