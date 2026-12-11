#!/usr/bin/env python3
"""Eva Creator 0.4.0 · spec §15.18 project localisation mockups.

Reuses the 0.4.0 helpers (../../src/pass040.py, same tokens, no new colours). Two extra Lucide icons
(grip-vertical, arrow-down; ISC, see ./lucide/NOTICE.md) are added to the sprite.

Build from the repository root (needs chromium):
    python3 docs/design/2026-12-10-ui-pass2/mockups-040/src-l10n/l10n.py [--only NAME]
Output: ../11-…png … ../15-…png
"""
from __future__ import annotations

import argparse
import pathlib
import re
import shutil
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
SRC = HERE.parent.parent / "src"
sys.path.insert(0, str(SRC))

import build  # noqa: E402
import mockups as m  # noqa: E402
import pass3 as p3  # noqa: E402
import pass040 as P  # noqa: E402
from mockups import T as t, ic, NODE  # noqa: E402

OUT = HERE.parent
LUCIDE_L10N = HERE / "lucide"


def _sprite_l10n() -> str:
    parts = ['<svg width="0" height="0" style="position:absolute">']
    for p in sorted(LUCIDE_L10N.glob("*.svg")):
        inner = re.search(r"<svg[^>]*>(.*)</svg>", p.read_text(), re.S).group(1).strip()
        parts.append(f'<symbol id="i-{p.stem}" viewBox="0 0 24 24">{inner}</symbol>')
    parts.append("</svg>")
    return "".join(parts)


CSS = f"""
.ltag{{display:inline-flex;align-items:center;gap:4px;height:16px;padding:0 4px;border:1px solid {t['border_subtle']};
  font-family:'PlexMono';font-weight:500;font-size:11px;line-height:14px;letter-spacing:.06em;color:{t['text2']};
  text-transform:uppercase;flex:none}}
.ltag.miss{{border-color:{t['warn']};color:{t['warn']}}}
.lrow{{display:flex;align-items:center;height:40px;padding:0 4px 0 0;gap:8px;border-top:1px solid {t['border_subtle']}}}
.lrow:first-child{{border-top:0}}
.code{{display:inline-flex;align-items:center;height:24px;width:72px;padding:0 8px;background:{t['base']};
  border:1px solid {t['border_subtle']};font-family:'PlexMono';font-weight:500;font-size:12px;flex:none}}
.srctag{{width:80px;flex:none;display:flex}}
.pitem{{height:28px;padding:0 12px 0 8px;display:flex;align-items:center;gap:8px;font-size:14px;white-space:nowrap}}
.pitem.h{{background:{t['selected']}}}
.pitem .slot{{width:16px;height:16px;flex:none;display:flex;align-items:center;justify-content:center}}
.psep{{height:1px;background:{t['border_subtle']};margin:4px 0}}
.ph{{color:{t['faint']}}}
"""


def shell(w, h, body):
    return P.shell(w, h, _sprite_l10n() + f"<style>{CSS}</style>" + body)


def tag(code, missing=False):
    col = t["warn"] if missing else t["text2"]
    txt = f"{code} · MISSING" if missing else code
    return f'<span class="ltag{" miss" if missing else ""}">{ic("languages", 12, col)}<span>{txt}</span></span>'


def cap_row(caption, code=None, missing=False, counter=""):
    tg = tag(code, missing) if code else ""
    ctr = f'<span class="mono t12 muted">{counter}</span>' if counter else ""
    return (f'<div class="row" style="gap:8px;height:16px"><span class="cap">{caption}</span>{tg}'
            f'<span style="flex:1"></span>{ctr}</div>')


def area(text, h=96, placeholder=False, focus=False):
    cls = "input area" + (" focused" if focus else "")
    inner = f'<span class="ph">{text}</span>' if placeholder else text
    return f'<div class="{cls}" style="height:{h}px;margin-top:4px">{inner}</div>'


def line(text, placeholder=False, mono=False, extra=""):
    inner = f'<span class="ph">{text}</span>' if placeholder else text
    return f'<div class="input{" mono t12" if mono else ""}" style="margin-top:4px;{extra}">{inner}</div>'


def select_box(text, w=None, extra=""):
    ws = f"width:{w}px;" if w else ""
    return (f'<div class="input select" style="{ws}{extra}"><span>{text}</span>'
            f'<span class="chev">{ic("chevron-down",16)}</span></div>')


def tip(x, y, html, w=None):
    ws = f"white-space:normal;width:{w}px;display:block;" if w else ""
    return f'<div class="tip" style="left:{x}px;top:{y}px;{ws}">{html}</div>'


def kbd(k):
    return f'<span style="font-family:PlexMono;color:{t["text2"]};margin-left:12px">{k}</span>'


EN_TXT = "Evening mist settles over the cape. The heavy lighthouse door creaks open for a late visitor."
RU_TXT = "Вечерний туман опускается на мыс. В башне маяка слышен скрип тяжёлой двери — на пороге стоит поздний гость."
DE_TXT = "Abendnebel legt sich über das Kap. Die schwere Tür des Leuchtturms knarrt: ein später Gast."


# ------------------------------------------------------------------------------------------------
# inspector bodies
# ------------------------------------------------------------------------------------------------
def insp_header(ntype, nid):
    return (f'<div class="row" style="gap:8px;height:28px"><span class="chip" style="color:{NODE[ntype][0]};'
            f'border-color:{NODE[ntype][0]}">{ntype}</span><span class="mono t12 muted" style="flex:1">{nid}</span>'
            f'<div class="tool sm">{ic("crosshair",16)}</div></div>')


def insp_speech(code, text, missing=False, source_text="", actor="Guest", focus=False, counter=None):
    ctr = counter if counter is not None else (f"{len(text)} / 200" if not missing else "0 / 200")
    body = area(source_text if missing else text, 112, placeholder=missing, focus=focus)
    return (f'<div style="padding:12px 16px 12px 12px">{insp_header("SPEECH", "s1_open_01")}'
            f'<div class="cap" style="margin-top:12px">ID</div>'
            f'<div class="row" style="gap:8px;margin:4px 0 12px"><div class="input mono t12" style="flex:1">s1_open_01</div>'
            f'<div class="btn secondary">Rename</div></div>'
            f'<div class="row" style="gap:8px"><div class="col" style="flex:1"><span class="cap">Actor</span>'
            f'{select_box(actor, extra="margin-top:4px")}</div>'
            f'<div class="col" style="flex:1"><span class="cap">Emotion</span>{select_box("neutral", extra="margin-top:4px")}</div></div>'
            f'<div style="height:12px"></div>{cap_row("Text", code, missing, ctr)}{body}'
            f'<div style="height:12px"></div><div class="cap">Notes</div>'
            f'{area("Opening beat inside the lighthouse watch room.", 56)}'
            f'<div style="height:12px"></div><div class="cap">Voice</div>'
            f'<div class="t12 muted" style="margin-top:4px">No clips bound.</div></div>')


def option_card(n, oid, code, text, missing=False, src=""):
    return (f'<div style="background:{t["surface"]};border:1px solid {t["border_subtle"]};padding:8px;margin-top:8px">'
            f'<div class="row" style="height:28px"><span class="t12 sb" style="flex:1">Option {n}</span>'
            f'<div class="tool sm">{ic("x",16)}</div></div>'
            f'<div class="cap" style="margin-top:4px">Option ID</div>{line(oid, mono=True)}'
            f'<div style="height:12px"></div>{cap_row("Text", code, missing, ("0" if missing else str(len(text))) + " / 60")}'
            f'{area(src if missing else text, 52, placeholder=missing)}'
            f'<div class="cap" style="margin-top:12px">Show condition</div>{line("optional", placeholder=True, mono=True)}</div>')


def insp_choice(code):
    return (f'<div style="padding:12px 16px 12px 12px">{insp_header("CHOICE", "s2_door")}'
            f'{option_card(1, "opt_open", code, "Öffne die Tür.")}'
            f'{option_card(2, "opt_wait", code, "", True, "Wait for the knock to repeat.")}'
            f'<div class="btn ghost" style="margin-top:8px">{ic("plus",16)}Add option</div></div>')


# ------------------------------------------------------------------------------------------------
# 11 · language menu
# ------------------------------------------------------------------------------------------------
def topbar_right(code, hover=False):
    return (f'<div class="row" style="height:44px;padding:0 6px;background:{t["raised"]};gap:2px;'
            f'border-bottom:1px solid {t["deep"]}">'
            f'<div class="tselect{" hover" if hover else ""}" style="padding:0 8px;gap:8px">{ic("scroll-text",16,t["icon"])}'
            f'<span class="mono t11 caps">{code}</span>{ic("chevron-down",12,t["icon"])}</div>{m.vsep()}'
            f'<div class="btn ghost">Settings</div><div class="btn ghost">Help</div></div>')


def lang_popup(items, hover=None, w=264):
    rows = []
    for i, it in enumerate(items):
        if it == "-":
            rows.append('<div class="psep"></div>')
            continue
        code, name, suffix, checked = it
        slot = ic("check", 16, t["text"]) if checked else ""
        # Godot PopupMenu: one string per item, one font and colour (no per-item rich text).
        txt = f"{code} — {name}" if code else name
        if suffix:
            txt += f" · {suffix}"
        label = f'<span>{txt}</span>'
        suf = ""
        rows.append(f'<div class="pitem{" h" if hover == i else ""}"><span class="slot">{slot}</span>{label}{suf}</div>')
    return (f'<div style="width:{w}px;background:{t["raised"]};border:1px solid {t["border_strong"]};padding:4px 0">'
            f'{"".join(rows)}</div>')


def page_menu():
    W, H = 1440, 640
    o = [p3.sheet(W, H, "§15.18 · Scenario language menu (top bar, next to Settings)",
                  "Same ToolbarSelect as §15.3 · popup lists the project languages in project order · check = active · "
                  "source and missing count as a suffix · separator · Manage languages… · Ctrl+L opens, Alt+L toggles source ↔ last language")]
    items = [("RU", "Русский", "source", False), ("EN", "English", "", True), ("DE", "Deutsch", "37 missing", False),
             "-", ("", "Manage languages…", "", False)]
    # A open, EN active, hover on DE
    ax = 40
    o.append(p3.lbl(ax, 100, "A · open · EN active · hover DE"))
    o.append(f'<div class="abs" style="left:{ax}px;top:124px">{topbar_right("EN", True)}</div>')
    o.append(f'<div class="abs" style="left:{ax}px;top:{124+40}px">{lang_popup(items, hover=2)}</div>')
    o.append(P.anno(ax + 272, 124 + 48, "28 / item", 60))
    # B hover manage
    bx = 400
    o.append(p3.lbl(bx, 100, "B · hover Manage languages…"))
    o.append(f'<div class="abs" style="left:{bx}px;top:124px">{topbar_right("EN", True)}</div>')
    o.append(f'<div class="abs" style="left:{bx}px;top:{124+40}px">{lang_popup(items, hover=4)}</div>')
    # C closed + tooltip
    cx = 760
    o.append(p3.lbl(cx, 100, "C · closed · hover tooltip"))
    o.append(f'<div class="abs" style="left:{cx}px;top:124px">{topbar_right("EN", True)}</div>')
    o.append(tip(cx, 172, "Scenario language: English (EN)<br><span class='muted'>Canvas previews, simulator and Voice Job export."
                 "<br>Ctrl+L opens this menu · Alt+L switches to the source and back.</span>", 340))
    # D RU interface
    dx = 1120
    o.append(p3.lbl(dx, 100, "D · RU interface · data never translated"))
    ru_items = [("RU", "Русский", "исходный", False), ("EN", "English", "", False), ("DE", "Deutsch", "без перевода: 37", True),
                "-", ("", "Управление языками…", "", False)]
    o.append(f'<div class="abs" style="left:{dx}px;top:124px">{topbar_right("DE", False).replace(">Settings<", ">Настройки<").replace(">Help<", ">Справка<")}</div>')
    o.append(f'<div class="abs" style="left:{dx}px;top:{124+40}px">{lang_popup(ru_items, w=280)}</div>')
    # notes
    o.append(p3.note(40, 380, 640,
                     "<b>Items.</b> One string per item (Godot PopupMenu: one font, one colour): “CODE — label” from the project list, "
                     "never translated, + “ · source” for the source language, + “ · N missing” when the language has untranslated "
                     "texts (0 → no suffix). The suffix words are UI strings and are translated. "
                     "Check icon 16 in the slot of the active language; the slot exists on every item (§15.14 #15).<br><br>"
                     "<b>Manage languages…</b> is the last item after a 1 px BORDER_SUBTLE separator. Choosing it does not change the "
                     "active language: the select re-selects the active item and opens the dialog (12).<br><br>"
                     "<b>One project language</b>: the menu shows that language (with “source”), the separator and Manage languages…"))
    o.append(p3.note(720, 380, 640,
                     "<b>Width.</b> engine-sized to the longest item (PopupMenu); a label is cut to 32 characters with “…” in the menu only.<br><br>"
                     "<b>Keys.</b> Ctrl+L opens the popup with focus on the active item; Up/Down move, Enter picks, Esc closes. "
                     "Alt+L switches between the source and the last non-source language used (works with focus in a text field; "
                     "the focused field keeps focus and caret after the switch).<br><br>"
                     "<b>Up to 16 languages.</b> The popup scrolls past 12 items (Godot PopupMenu max height = 12 × 28 + 8)."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# 12 · manage languages dialog
# ------------------------------------------------------------------------------------------------
def lang_row(code, label, source=False, first=False, last=False, hover=None):
    up_cls = "tool sm disabled" if first else "tool sm"
    dn_cls = "tool sm disabled" if last else "tool sm"
    del_col = t["icon_dis"] if source else t["error"]
    del_cls = "tool sm disabled" if source else ("tool sm hover" if hover == "del" else "tool sm")
    st = tag("SOURCE").replace(ic("languages", 12, t["text2"]), "") if source else ""
    return (f'<div class="lrow"><div class="tool sm" style="cursor:grab">{ic("grip-vertical",16,t["text2"])}</div>'
            f'<span class="code">{code}</span><div class="input" style="flex:1">{label}</div>'
            f'<div class="srctag">{st}</div>'
            f'<div class="row" style="gap:4px"><div class="{up_cls}">{ic("arrow-up",16, t["icon_dis"] if first else t["icon"])}</div>'
            f'<div class="{dn_cls}">{ic("arrow-down",16, t["icon_dis"] if last else t["icon"])}</div>'
            f'<div class="{del_cls}">{ic("trash-2",16,del_col)}</div></div></div>')


def manage_body(rows_html, add_code="", add_label="", add_err="", src="RU — Русский", src_hint=None):
    hint = src_hint or ("Other languages fall back to the source text. An empty source text is an error; "
                        "a missing translation is a warning.")
    hint_col = t["warn"] if src_hint else t["text2"]
    err = (f'<div class="t12" style="color:{t["error"]};margin-top:4px">{add_err}</div>' if add_err else "")
    code_cls = "input mono t12 err" if add_err else "input mono t12"
    code_in = add_code if add_code else '<span class="ph">de, pt-BR</span>'
    label_in = add_label if add_label else '<span class="ph">Label</span>'
    return (f'<span class="cap">Source language</span>{select_box(src, 240, "margin-top:4px")}'
            f'<div class="t12" style="color:{hint_col};margin-top:4px">{hint}</div>'
            f'<div class="mono t11 caps muted" style="margin:24px 0 8px">Languages <span style="margin-left:4px">3</span></div>'
            f'<div style="background:{t["base"]};border:1px solid {t["border_subtle"]};padding:0 0 0 0">{rows_html}</div>'
            f'<div class="cap" style="margin-top:16px">Add language</div>'
            f'<div class="row" style="gap:8px;margin-top:4px"><div class="{code_cls}" style="width:120px">{code_in}</div>'
            f'<div class="input" style="flex:1">{label_in}</div>'
            f'<div class="btn secondary">{ic("plus",16)}Add</div></div>{err}')


def std_rows(hover=None):
    return (lang_row("RU", "Русский", source=True, first=True) + lang_row("EN", "English", hover=hover)
            + lang_row("DE", "Deutsch", last=True))


def page_manage():
    W, H = 1440, 960
    body = manage_body(std_rows())
    dlg = P.dialog(400, 190, 640, "Project languages", body,
                   footer_left='<span class="mono t12 muted">3 of 16 languages</span>',
                   buttons=[P.btn("Cancel", "ghost"), P.btn("Apply", "primary disabled")])
    scrim = f'<div class="abs" style="left:0;top:0;width:{W}px;height:{H}px;background:rgba(17,17,15,0.6)"></div>'
    ed = P.editor040(W, H, lambda cw, ch: P.demo_chain(cw, ch), "Inspector", "", toolbar=P.canvas_toolbar040("83%"))
    # disabled delete tooltip on the source row
    tp = tip(1004, 428,
             "The source language cannot be deleted.<br><span class='muted'>Choose another source language first.</span>", 260)
    ptr = (f'<svg class="abs" style="left:992px;top:410px" width="14" height="20" viewBox="0 0 14 20">'
           f'<path d="M1 1 L1 16 L5 12 L8 19 L10 18 L7 11 L12 11 Z" fill="{t["text"]}" stroke="{t["deep"]}" stroke-width="1"/></svg>')
    return W, H, ed + scrim + dlg + tp + ptr


# ------------------------------------------------------------------------------------------------
# 13 · manage languages states
# ------------------------------------------------------------------------------------------------
def page_manage_states():
    W, H = 1440, 1000
    o = [p3.sheet(W, H, "§15.18 · Project languages: states",
                  "Dialog 640 (§15.1) · rows 40, 1 px subtle between rows · code chip Mono 12 read-only · label editable · "
                  "↑ ↓ and grip reorder · delete asks first (Destructive) · Apply = one Undo step")]
    # A: add error invalid
    o.append(p3.lbl(40, 100, "A · add: invalid code"))
    o.append(P.dialog(40, 124, 640, "Project languages",
                      manage_body(std_rows(), add_code="german", add_err="Use a language code such as de, pt-BR or zh-Hans."),
                      footer_left='<span class="mono t12 muted">3 of 16 languages</span>',
                      buttons=[P.btn("Cancel", "ghost"), P.btn("Apply", "primary disabled")]))
    # B: after adding + change pending, Apply enabled; source change warning
    o.append(p3.lbl(760, 100, "B · source changed to DE · new row FR added · Apply enabled"))
    rows_b = (lang_row("RU", "Русский", first=True) + lang_row("EN", "English")
              + lang_row("DE", "Deutsch", source=True) + lang_row("FR", "Français", last=True))
    o.append(P.dialog(760, 124, 640, "Project languages",
                      manage_body(rows_b, src="DE — Deutsch",
                                  src_hint="DE has 37 empty texts. They become validation errors while DE is the source."
                                  ).replace(">3</span></div>", ">4</span></div>"),
                      footer_left='<span class="mono t12 muted">4 of 16 languages</span>',
                      buttons=[P.btn("Cancel", "ghost"), P.btn("Apply")]))
    # C: delete confirmation
    o.append(p3.lbl(40, 640, "C · delete EN → confirm · W 480 · Cancel focused"))
    cbody = (f'<div class="col" style="gap:8px"><span class="t16 sb">Delete EN — English?</span>'
             f'<span class="t14">412 texts in English will be removed from the project when you apply the changes.</span>'
             f'<span class="t12 muted">You can undo this with Ctrl+Z after applying.</span></div>')
    o.append(P.dialog(40, 664, 480, "Delete language", cbody,
                      buttons=[P.btn("Cancel", "ghost", "focus"),
                               f'<div class="btn destructive">{ic("trash-2",16,t["error"])}Delete language</div>']))
    # D: drag reorder
    o.append(p3.lbl(560, 640, "D · drag by the grip · insertion line 2 px accent"))
    drag = (f'<div style="width:590px;background:{t["base"]};border:1px solid {t["border_subtle"]};position:relative">'
            f'{lang_row("RU", "Русский", source=True, first=True)}'
            f'<div style="height:2px;background:{t["accent"]}"></div>'
            f'{lang_row("EN", "English")}<div style="opacity:.35">{lang_row("DE", "Deutsch", last=True)}</div></div>')
    lifted = (f'<div class="abs" style="left:24px;top:26px;width:560px;background:{t["selected"]};'
              f'border:1px solid {t["border_strong"]};box-shadow:0 4px 12px rgba(0,0,0,.5)">'
              f'{lang_row("DE", "Deutsch", last=True)}</div>')
    o.append(f'<div class="abs" style="left:560px;top:664px;width:600px;height:180px">{drag}{lifted}</div>')
    o.append(p3.note(560, 860, 600,
                     "Keyboard: with a row control focused, Alt+Up / Alt+Down move the row. ↑ is disabled on the first row and ↓ on "
                     "the last. Order sets the menu order and the l10n/strings.csv column order after the legacy ru,en pair."))
    o.append(p3.note(1180, 664, 220,
                     "Delete on the source row is disabled (tooltip in mockup 12).<br><br>Labels: free text up to 40 chars; "
                     "empty → code on Apply.<br><br>Codes are read-only after adding (rename = 0.5)."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# 14 · inspector translatable fields
# ------------------------------------------------------------------------------------------------
def panel(x, y, w, h, inner, title="Inspector"):
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{t["surface"]};overflow:hidden">'
            f'<div class="strip" style="padding-left:4px"><div class="tab sel">{title}</div><div class="tab">Simulator</div></div>'
            f'{inner}</div>')


def actor_form(code, name, missing=False, src=""):
    return (f'<div class="col" style="padding:12px;background:{t["base"]};border-top:1px solid {t["deep"]}">'
            f'<span class="cap">Actor ID</span>{line("guest", mono=True)}'
            f'<div style="height:12px"></div>{cap_row("Display name", code, missing)}'
            f'{line(src if missing else name, placeholder=missing)}'
            f'<span class="cap" style="margin-top:12px">Emotions</span>{line("warm, neutral, thoughtful", mono=True)}'
            f'<div class="row" style="justify-content:space-between;margin-top:12px">{P.btn("Apply")}'
            f'<div class="btn destructive" style="width:32px;padding:0">{ic("trash-2",16,t["error"])}</div></div></div>')


def episode_form(code, title, missing=False, src=""):
    return (f'<div class="col" style="padding:12px;background:{t["base"]};border-top:1px solid {t["deep"]}">'
            f'<span class="cap">Episode ID</span>{line("episode_04", mono=True)}'
            f'<div style="height:12px"></div>{cap_row("Title", code, missing)}'
            f'{line(src if missing else title, placeholder=missing)}'
            f'<div class="row" style="justify-content:space-between;margin-top:12px">{P.btn("Apply")}'
            f'<div class="btn destructive" style="width:32px;padding:0">{ic("trash-2",16,t["error"])}</div></div></div>')


def page_inspector():
    W, H = 1600, 1110
    o = [p3.sheet(W, H, "§15.18 · One field per translatable text, in the active language · translatable tag · missing state",
                  "Missing field: empty, source text as placeholder (TEXT_FAINT), tag “DE · MISSING” in TEXT_WARN · "
                  "technical fields (ID, Option ID, condition, emotions, notes) have no tag")]
    y0 = 124
    o.append(p3.lbl(40, y0 - 24, "A · SPEECH · active EN · translated"))
    o.append(panel(40, y0, 360, 610, insp_speech("EN", EN_TXT)))
    o.append(p3.lbl(420, y0 - 24, "B · SPEECH · DE · missing (RU source)"))
    o.append(panel(420, y0, 360, 610, insp_speech("DE", "", missing=True, source_text=RU_TXT, actor="Gast")))
    o.append(P.anno(432, y0 + 530, "tag tooltip (hover on DE · MISSING):"))
    o.append(tip(432, y0 + 548, "Missing Deutsch (DE) translation.<br><span class='muted'>The Русский (RU) source text is shown "
                 "as a placeholder and is used in previews, the simulator and exports.</span>", 330))
    o.append(p3.lbl(800, y0 - 24, "C · CHOICE · DE · option 2 missing"))
    o.append(panel(800, y0, 360, 610, insp_choice("DE")))
    o.append(p3.lbl(1180, y0 - 24, "D · tag anatomy · 3×"))
    zoom = (f'<div style="transform:scale(3);transform-origin:0 0;width:120px;white-space:nowrap">'
            f'<div style="background:{t["surface"]};padding:4px">{tag("EN")}</div>'
            f'<div style="background:{t["surface"]};padding:4px;margin-top:4px">{tag("DE", True)}</div></div>')
    o.append(f'<div class="abs" style="left:1180px;top:{y0}px;width:400px;height:220px">{zoom}</div>')
    o.append(p3.note(1180, y0 + 240, 380,
                     "h 16 = 1 + 14 + 1 · pad 0/4 · icon languages 12 · gap 4 · text caps Mono 11, +1 spacing<br>"
                     "normal: border #33332E, icon + text #99978E (5.71:1 on surface)<br>"
                     "missing: border, icon, text #E09B3E (7.10:1 on surface) · not colour-only: the word MISSING<br>"
                     "tooltip normal: “Translatable · English (EN)” + “Ctrl+L: change language”<br>"
                     "Tag sits 8 after the caption, in the caption row (h 16); counter stays right-aligned."))
    y1 = 774
    o.append(p3.lbl(40, y1 - 24, "E · Actors form · active EN"))
    o.append(f'<div class="abs" style="left:40px;top:{y1}px;width:260px;background:{t["surface"]}">{actor_form("EN", "Guest")}</div>')
    o.append(p3.lbl(320, y1 - 24, "F · Actors form · DE missing"))
    o.append(f'<div class="abs" style="left:320px;top:{y1}px;width:260px;background:{t["surface"]}">'
             f'{actor_form("DE", "", True, "Гость")}</div>')
    o.append(p3.lbl(600, y1 - 24, "G · Episodes form · active EN"))
    o.append(f'<div class="abs" style="left:600px;top:{y1}px;width:260px;background:{t["surface"]}">'
             f'{episode_form("EN", "Storm Over Cape Varden")}</div>')
    o.append(p3.lbl(880, y1 - 24, "H · Episodes form · DE missing"))
    o.append(f'<div class="abs" style="left:880px;top:{y1}px;width:260px;background:{t["surface"]}">'
             f'{episode_form("DE", "", True, "Шторм над мысом Варден")}</div>')
    o.append(p3.note(1180, y1, 380,
                     "Lists (Episodes, Actors) and the Actor select in the inspector show names in the active language; "
                     "a missing name shows the source name in TEXT_MUTED.<br><br>"
                     "Typing the first character clears MISSING at once; deleting all characters brings it back.<br><br>"
                     "The field border is never TEXT_WARN: a missing translation is not an input error."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# 15 · editor with DE active, missing markers, Issues
# ------------------------------------------------------------------------------------------------
def node_marker_html(x, y):
    """Missing marker in the node header, right side: 16 box, languages 12 warn."""
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:16px;height:16px;display:flex;align-items:center;'
            f'justify-content:center">{ic("languages",12,t["warn"])}</div>')


def italic_muted(txt):
    return f'<span style="font-style:italic;color:{t["text2"]}">{txt}</span>'


def issues_panel(h, width):
    rows = [
        ("warn", 'Node <span class="mono t12">s1_open_01</span>: 1 text not translated to DE'),
        ("warn", 'Node <span class="mono t12">s2_door</span>: 1 of 2 options not translated to DE'),
        ("warn", 'Node <span class="mono t12">s1_open_03</span>: 1 text not translated to DE'),
        ("warn", 'Actor <span class="mono t12">guest</span> has no DE display name'),
        ("warn", 'Episode <span class="mono t12">episode_04</span> has no DE title'),
        ("warn", 'EN: 12 of 480 texts not translated'),
    ]
    out = ""
    for i, (sev, txt) in enumerate(rows):
        sel = i == 0
        out += (f'<div class="row" style="min-height:48px;margin:0 4px;padding:4px 8px 4px 6px;gap:8px;align-items:flex-start;'
                f'background:{t["selected"] if sel else "transparent"};border-left:2px solid {t["accent"] if sel else "transparent"}">'
                f'<span style="margin-top:2px">{ic("languages" if i < 5 else "triangle-alert",16,t["warn"])}</span>'
                f'<span class="t14">{txt}</span></div>')
    tabs = P.tabs_left(4, "warn")
    return (f'<div class="abs" style="left:0;top:44px;width:{width}px;height:{h}px;background:{t["surface"]}">{tabs}'
            f'<div class="row" style="height:36px;padding:0 4px 0 12px"><span class="mono t11 caps">Issues '
            f'<span class="muted" style="margin-left:4px">6</span></span></div>{out}</div>')


def page_editor_missing():
    W, H = 1440, 960
    ch = H - 72

    def canvas_inner(cw, ch_):
        z = []
        wires = []
        n1, p1 = m.node(32, 120, "START", "start", '<div class="t14">Episode entry point</div>')
        n2, p2 = m.node(300, 100, "SPEECH", "s1_open_01",
                        m.speech_body("Gast", italic_muted("Вечерний туман опускается на мыс. В башне маяка…")),
                        body_h=76, state="selected")
        n3, p3_ = m.node(568, 100, "SPEECH", "s1_open_02",
                         m.speech_body("Wärter", "Das Barometer fällt seit drei Stunden."), body_h=76)
        n4, p4 = m.node(300, 300, "CHOICE", "s2_door", "", rows=["1. Öffne die Tür.", italic_muted("2. Подождать…")])
        n5, p5 = m.node(568, 300, "SPEECH", "s1_open_03",
                        m.speech_body("Gast", italic_muted("Простите за поздний визит.")), body_h=76)
        z += [n1, n2, n3, n4, n5]
        wires += [m.wire(p1["out0"], p2["in"], m.PORT_FLOW), m.wire(p2["out0"], p3_["in"], m.PORT_FLOW),
                  m.wire(p4["out0"], p5["in"], NODE["CHOICE"][0])]
        markers = node_marker_html(300 + 228 - 24, 100 + 9) + node_marker_html(300 + 228 - 24, 300 + 9) \
            + node_marker_html(568 + 228 - 24, 300 + 9)
        svg = f'<svg class="abs" style="left:0;top:0" width="{cw}" height="{ch_}">{"".join(wires)}</svg>'
        tp = tip(300 + 120, 100 - 30, "Missing Deutsch (DE) translation: 1 text")
        return svg + "".join(z) + markers + tp

    insp = insp_speech("DE", "", missing=True, source_text=RU_TXT, actor="Gast", focus=True)
    left = issues_panel(ch, 260)
    html = P.editor040(W, H, canvas_inner, "Inspector", insp, left=left, toolbar=P.canvas_toolbar040("100%"))
    html = html.replace('<span class="mono t11 caps">EN</span>', '<span class="mono t11 caps">DE</span>', 1)
    html = html.replace("Validation: 0 errors, 0 warnings", "Validation: 0 errors, 6 warnings")
    html = html.replace(f'{ic("triangle-alert",14,t["text2"])}0</span>', f'{ic("triangle-alert",14,t["text2"])}6</span>', 1)
    return W, H, html


def pages():
    return {
        "11-l10n-language-menu": page_menu(),
        "12-l10n-manage-languages-1440": page_manage(),
        "13-l10n-manage-languages-states": page_manage_states(),
        "14-l10n-inspector-tag-missing": page_inspector(),
        "15-l10n-editor-missing-de-1440": page_editor_missing(),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--chromium", default=shutil.which("chromium") or "chromium")
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    with tempfile.TemporaryDirectory() as td:
        for name, (w, h, body) in pages().items():
            if args.only and args.only not in name:
                continue
            p = pathlib.Path(td) / f"{name}.html"
            p.write_text(shell(w, h, body), encoding="utf-8")
            build.shoot(args.chromium, p, w, h, OUT / f"{name}.png")


if __name__ == "__main__":
    main()
