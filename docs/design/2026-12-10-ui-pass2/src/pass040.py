"""Eva Creator addendum 0.4.0 mockups (spec.md §15).

Same token table and CSS as pass 2 / pass 3; no new colours. New Lucide icons are read from
./assets/lucide-040 (ISC, see NOTICE.md there). Build: build.py --set 040 -> ../mockups-040/.
"""
from __future__ import annotations

import re

import mockups as m
import pass3 as p3
from mockups import T as t, ic, NODE, PORT_FLOW

LUCIDE_040 = m.HERE / "assets" / "lucide-040"


def _sprite040() -> str:
    parts = ['<svg width="0" height="0" style="position:absolute">']
    for p in sorted(LUCIDE_040.glob("*.svg")):
        inner = re.search(r"<svg[^>]*>(.*)</svg>", p.read_text(), re.S).group(1).strip()
        parts.append(f'<symbol id="i-{p.stem}" viewBox="0 0 24 24">{inner}</symbol>')
    parts.append("</svg>")
    return "".join(parts)


def css040() -> str:
    return f"""
.dlg{{position:absolute;background:{t['surface']};border:1px solid {t['border_strong']}}}
.dlg .tb{{height:40px;background:{t['raised']};border-bottom:1px solid {t['deep']};position:relative;
  display:flex;align-items:center;justify-content:center}}
.dlg .tb .x{{position:absolute;right:12px;top:5px}}
.dlg .ft{{min-height:56px;padding:0 24px;background:{t['base']};border-top:1px solid {t['deep']};
  display:flex;align-items:center;gap:8px}}
.dlg .ft .sp{{flex:1}}
.dlg .ft .btn{{min-width:88px}}
.kc{{display:inline-flex;align-items:center;height:20px;padding:0 4px;background:{t['base']};
  border:1px solid {t['border_subtle']};font-family:'PlexMono';font-weight:500;font-size:12px;line-height:16px}}
.kj{{font-family:'PlexMono';font-weight:500;font-size:12px;color:{t['text2']};margin:0 4px}}
.card{{background:{t['base']};border:1px solid {t['border_subtle']};padding:8px 12px;position:relative}}
.card.cur::before{{content:'';position:absolute;left:0;top:0;bottom:0;width:2px;background:{t['sim']}}}
.sh{{font-size:16px;line-height:24px;font-weight:600;padding-bottom:4px;border-bottom:1px solid {t['border_subtle']};
  margin:16px 0 8px}}
.dot{{position:absolute;width:8px;height:8px;background:{t['raised']};padding:1px}}
.dot i{{display:block;width:6px;height:6px}}
.mm{{position:absolute;background:{t['raised']};border:1px solid {t['border_subtle']};overflow:hidden}}
.mm .n{{position:absolute;background:{t['surface']};border:1px solid {t['faint']}}}
.mm .cam{{position:absolute;border:1px solid {t['accent']}}}
.dimln{{position:absolute;background:{t['mcp']}}}
.empty{{position:absolute;display:flex;flex-direction:column;align-items:center;text-align:center;width:360px}}
"""


def shell(w: int, h: int, body: str) -> str:
    return p3.shell(w, h, _sprite040() + f"<style>{css040()}</style>" + body)


def anno(x, y, txt, w=None):
    return f'<div class="abs anno" style="left:{x}px;top:{y}px;{f"width:{w}px;" if w else ""}">{txt}</div>'


def hline(x, y, w):
    return f'<div class="dimln" style="left:{x}px;top:{y}px;width:{w}px;height:1px"></div>'


def vline(x, y, h):
    return f'<div class="dimln" style="left:{x}px;top:{y}px;width:1px;height:{h}px"></div>'


# ------------------------------------------------------------------------------------------------
# §15.1 dialog chrome
# ------------------------------------------------------------------------------------------------
def dialog(x, y, w, title, body, footer_left="", buttons=(), x_state="", body_pad=24, h=None):
    btns = "".join(buttons)
    hh = f"height:{h}px;display:flex;flex-direction:column;" if h else ""
    return (f'<div class="dlg" style="left:{x}px;top:{y}px;width:{w}px;{hh}">'
            f'<div class="tb"><span class="t14 sb" style="max-width:{w-96}px;overflow:hidden;text-overflow:ellipsis;'
            f'white-space:nowrap">{title}</span>'
            f'<div class="tool sm x {x_state}">{ic("x", 16, t["text"] if "hover" in x_state else t["icon"])}</div></div>'
            f'<div style="padding:{body_pad}px;{"flex:1;overflow:hidden;" if h else ""}">{body}</div>'
            f'<div class="ft">{footer_left}<span class="sp"></span>{btns}</div></div>')


def btn(txt, kind="primary", extra=""):
    return f'<div class="btn {kind} {extra}">{txt}</div>'


def about_body(ru=False):
    rows = [("Version", "Версия", "0.4.0"), ("Godot", "Godot", "4.7.2-stable"),
            ("Licence", "Лицензия", "MIT"), ("Fonts", "Шрифты", "IBM Plex, Archivo (OFL 1.1)")]
    tbl = "".join(f'<div class="row" style="height:32px;padding:0 12px;border-top:{"0" if i == 0 else "1px"} solid {t["border_subtle"]}">'
                  f'<span class="t12 muted" style="width:96px">{r if ru else e}</span><span class="mono t12">{v}</span></div>'
                  for i, (e, r, v) in enumerate(rows))
    intro = ("Редактор ветвящихся диалогов для визуальных новелл и игр на Godot. Сценарии хранятся в JSON и CSV."
             if ru else "A branching dialogue editor for visual novels and Godot games. Scenarios are stored as JSON and CSV.")
    return (f'<div class="row" style="gap:16px;align-items:flex-start">{m.img(m.APP_MASTER, 64)}'
            f'<div class="col" style="gap:4px"><span class="t20 sb">Eva Creator</span>'
            f'<span class="t14 muted">{intro}</span></div></div>'
            f'<div style="margin-top:16px;background:{t["base"]};border:1px solid {t["border_subtle"]}">{tbl}</div>')


def page_dialog_anatomy():
    W, H = 1440, 1060
    o = [p3.sheet(W, H, "§15.1 Dialog anatomy · one chrome for Settings, About, Shortcuts, FileDialog, launcher rollback",
                  "Title bar 40 = 39 raised + 1 deep seam · title 14 SemiBold centred · × InlineToolButton 28, top 6, right 12 · "
                  "body surface, pad 24 · footer ≥ 56, base + 1 deep seam, pad 0/24, buttons right, Primary rightmost, gap 8, min 88×32")]
    # A: About EN, normal, with dimension annotations
    ax, ay = 40, 128
    o.append(p3.lbl(ax, ay - 24, "A · About EN · normal · W 480"))
    about_en = dialog(ax, ay, 480, "About Eva Creator", about_body(False),
                      footer_left=f'<span class="t12 muted">by <span class="mono">Castbolt</span></span>',
                      buttons=[btn("Copy version info", "ghost"), btn("Close")])
    o.append(about_en)
    o += [vline(ax + 480 + 8, ay, 40), anno(ax + 480 + 14, ay + 12, "40"),
          anno(ax + 480 + 14, ay + 337, "56")]
    # B: About RU, same width, close hover + tooltip
    bx = 560
    o.append(p3.lbl(bx, ay - 24, "B · About RU · W 480 (text wraps) · × hover + tooltip"))
    o.append(dialog(bx, ay, 480, "О программе Eva Creator", about_body(True),
                    footer_left=f'<span class="t12 muted">by <span class="mono">Castbolt</span></span>',
                    buttons=[btn("Копировать версию", "ghost"), btn("Закрыть")], x_state="hover"))
    o.append(f'<div class="tip" style="left:{bx + 480 - 60}px;top:{ay + 38}px">Закрыть<span class="k" '
             f'style="font-family:PlexMono;color:{t["text2"]};margin-left:12px">Esc</span></div>')
    # C: Rollback (launcher) with Cancel focused
    cx = 1080
    o.append(p3.lbl(cx, ay - 24, "C · Launcher rollback · W 480 · Cancel focused"))
    rb = (f'<div class="col" style="gap:8px"><span class="t16 sb">Roll back to 0.3.2?</span>'
          f'<span class="t14">0.4.0 will be replaced by 0.3.2.</span>'
          f'<span class="t12 muted">Projects and settings are not changed. You can update again at any time.</span></div>')
    o.append(dialog(cx, ay, 320, "Roll back", rb, buttons=[btn("Cancel", "ghost", "focus"), btn("Roll back")]))
    o.append(p3.note(cx, ay + 236, 320, "Real width is 480; drawn at 320 to fit the sheet. Enter activates the focused button; "
                     "the order is the same on every OS."))
    # D: Settings bottom: scrollbar inset 4, Mono path in footer, × focus ring
    dx, dy = 40, 548
    o.append(p3.lbl(dx, dy - 24, "D · Settings · height capped → body scrolls · scrollbar 4 px inside frame · × focus"))
    rows = ""
    for title, hint, ctl in [("Interface scale", "Using 120%: the window is too small for 150%.", "150%"),
                             ("On startup", "", "Reopen last project"),
                             ("Snap step", "Grid snapping is toggled on the canvas toolbar.", "20 px"),
                             ("Touchpad speed", "Two-finger scrolling on a touchpad. Mouse wheels are not affected.", "Auto")]:
        hc = t["warn"] if title == "Interface scale" else t["text2"]
        rows += (f'<div class="row" style="min-height:56px;padding:10px 4px;gap:24px;border-top:1px solid {t["border_subtle"]}">'
                 f'<div class="col" style="flex:1"><span class="t14">{title}</span>'
                 f'{f"<span class=t12 style=color:{hc}>{hint}</span>" if hint else ""}</div>'
                 f'<div class="input select" style="width:240px"><span>{ctl}</span><span class="chev">{ic("chevron-down",16)}</span></div></div>')
    body = (f'<div style="position:relative;height:280px;overflow:hidden;margin-right:-20px;padding-right:20px">'
            f'<div class="t16 sb" style="height:32px">General</div>{rows}'
            f'<div class="sbar" style="right:4px;top:0;height:280px"><i style="top:40px;height:150px"></i></div></div>')
    o.append(dialog(dx, dy, 640, "Settings", body,
                    footer_left=f'<span class="t12 muted">Saved to <span class="mono">~/.local/share/eva-creator/settings.cfg</span></span>',
                    buttons=[btn("Close")], x_state="focus"))
    o.append(anno(dx + 686, dy + 160, "← scrollbar 4 px inside the frame", 60))
    # E: rules list
    ex = 760
    o.append(p3.lbl(ex, dy - 24, "Size rule (§15.1)"))
    o.append(p3.note(ex, dy, 640,
                     "W = clamp(content, W_min, W_max), capped to host − 32.<br>"
                     "H = 40 + body_h + 56, body_h measured after one layout pass at the final W.<br>"
                     "Capped at host − 32 → body scrolls. Never an empty band.<br><br>"
                     "About 480 · Settings 640 · Shortcuts 640 · Rollback 480 · FileDialog 800 × 560 · generic 400–560.<br><br>"
                     "× states: normal icon #C7C4B9 · hover fill selected, icon ivory · pressed fill pressed · focus 2 px accent ring.<br>"
                     "No #FFFFFF anywhere in the × box. Tooltip “Close (Esc)”. Last in the Tab cycle."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# Editor frame for 0.4.0
# ------------------------------------------------------------------------------------------------
def top_bar040(w, lang_code="EN", title=("Cape Lighthouse", "demo_story.story.json")):
    t_ = t
    left = (f'<div class="tool">{ic("menu",18)}</div>{m.vsep()}'
            f'<div class="tool">{ic("file-plus",18)}</div><div class="tool">{ic("folder-open",18)}</div>'
            f'<div class="tool">{ic("save",18)}</div>{m.vsep()}'
            f'<div class="tool">{ic("undo-2",18)}</div><div class="tool disabled">{ic("redo-2",18)}</div>{m.vsep()}'
            f'<div class="tool">{ic("circle-check-big",18)}</div><div class="tool">{ic("play",18,t_["ok"])}</div>')
    center = f'<span class="t14 sb">{title[0]}</span><span class="mono t12 muted" style="margin-left:8px">{title[1]}</span>'
    right = (f'<div class="tselect" style="padding:0 8px;gap:8px">{ic("scroll-text",16,t_["icon"])}'
             f'<span class="mono t11 caps">{lang_code}</span>{ic("chevron-down",12,t_["icon"])}</div>{m.vsep()}'
             f'<div class="btn ghost">Settings</div><div class="btn ghost">Help</div>')
    return (f'<div class="abs row" style="left:0;top:0;width:{w}px;height:44px;background:{t_["raised"]};'
            f'border-bottom:1px solid {t_["deep"]};padding:0 6px;justify-content:space-between">'
            f'<div class="row" style="gap:2px">{left}</div>'
            f'<div class="row abs" style="left:0;right:0;justify-content:center;pointer-events:none">{center}</div>'
            f'<div class="row" style="gap:2px">{right}</div></div>')


def tabs_left(sel=0, issues=None):
    names = ["clapperboard", "users", "variable", "square-terminal", "triangle-alert"]
    out = []
    for i, n in enumerate(names):
        dot = ""
        if i == 4 and issues:
            col = t["error"] if issues == "error" else t["warn"]
            # icon box 18 centred in 40 → x 11..29, y 11..29; dot 6×6 at x 30..36, y 8..14 (8×8 raised outline)
            dot = f'<span class="dot" style="left:29px;top:7px"><i style="background:{col}"></i></span>'
        out.append(f'<div class="itab{" sel" if i == sel else ""}">{ic(n,18)}{dot}</div>')
    return f'<div class="strip" style="padding-left:4px">{"".join(out)}</div>'


EPIS = ["Prologue", "Episode 1", "The Keeper's Logbook", "Storm Over Cape Varden", "The Broken Lens", "Epilogue"]


def left_panel040(h, width, sel_row=None, form=None, issues=None, rows=EPIS, header="Episodes", counts=None):
    out = []
    for i, nm in enumerate(rows):
        sel = i == sel_row
        bg = t["selected"] if sel else "transparent"
        bl = t["accent"] if sel else "transparent"
        cc = t["text2_sel"] if sel else t["text2"]
        out.append(f'<div class="row" style="height:28px;margin:0 4px;background:{bg};border-left:2px solid {bl};'
                   f'padding:0 8px 0 6px;gap:8px"><span class="mono t12" style="color:{cc}">{i+1:02d}</span>'
                   f'<span class="t14" style="flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">{nm}</span>'
                   f'<span class="mono t12" style="color:{cc}">{counts[i] if counts else (i*17)%61+4}</span></div>')
    f = form or ""
    return (f'<div class="abs" style="left:0;top:44px;width:{width}px;height:{h}px;background:{t["surface"]}">'
            f'{tabs_left(0, issues)}'
            f'<div class="row" style="height:36px;padding:0 4px 0 12px;justify-content:space-between">'
            f'<span class="mono t11 caps">{header} <span class="muted" style="margin-left:4px">{len(rows)}</span></span>'
            f'<div class="tool sm">{ic("plus",16)}</div></div>{"".join(out)}{f}</div>')


def ep_form(width, mode="edit"):
    title = (f'<span class="t12 sb" style="margin-bottom:8px">New episode</span>' if mode == "create" else "")
    btns = (f'<div class="row" style="gap:8px;margin-top:12px">{btn("Create")}{btn("Cancel","ghost")}</div>' if mode == "create" else
            f'<div class="row" style="justify-content:space-between;margin-top:12px">{btn("Apply","primary","")}'
            f'<div class="btn destructive" style="width:32px;padding:0">{ic("trash-2",16,t["error"])}</div></div>')
    idv = "" if mode == "create" else "episode_04"
    tv = "" if mode == "create" else "Storm Over Cape Varden"
    return (f'<div class="abs col" style="left:0;bottom:0;width:{width}px;padding:12px;background:{t["base"]};'
            f'border-top:1px solid {t["deep"]}">{title}'
            f'<span class="cap">ID</span><div class="input mono t12" style="margin-top:4px">{idv}</div>'
            f'<span class="cap" style="margin-top:12px">Title</span><div class="input" style="margin-top:4px">{tv}</div>{btns}</div>')


def right_panel(x, w, h, tab, inner):
    tabs = "".join(f'<div class="tab{" sel" if n == tab else ""}">{n}</div>' for n in ["Inspector", "Simulator"])
    return (f'<div class="abs" style="left:{x}px;top:44px;width:{w}px;height:{h}px;background:{t["surface"]};overflow:hidden">'
            f'<div class="strip" style="padding-left:4px">{tabs}</div>'
            f'<div class="abs" style="left:0;top:41px;width:{w}px;height:{h-41}px">{inner}</div></div>')


def canvas_toolbar040(zoom="100%", minimap="off"):
    mmcls = {"off": "", "on": "on", "disabled": "disabled"}[minimap]
    return (f'<div class="abs row" style="left:8px;top:8px;height:36px;padding:0 4px;gap:2px;background:{t["raised"]};'
            f'border:1px solid {t["border_subtle"]}">'
            f'<div class="tselect" style="height:28px">{ic("square-plus",16,t["icon"])}<span>Add</span>'
            f'{ic("chevron-down",14,t["icon"])}</div>{m.vsep(16)}'
            f'<div class="tool sm">{ic("trash-2",16)}</div><div class="tool sm">{ic("unlink",16)}</div>'
            f'<div class="tool sm">{ic("network",16)}</div>{m.vsep(16)}'
            f'<div class="tool sm">{ic("hand",16)}</div><div class="tool sm">{ic("scan",16)}</div>'
            f'<div class="tool sm">{ic("zoom-out",16)}</div><span class="mono t12" style="width:48px;text-align:center">{zoom}</span>'
            f'<div class="tool sm">{ic("zoom-in",16)}</div>{m.vsep(16)}'
            f'<div class="tool sm on">{ic("magnet",16)}</div><div class="tool sm {mmcls}">{ic("map",16)}</div></div>')


def status040(w, h, txt="Validation: 0 errors, 0 warnings"):
    return (f'<div class="abs row" style="left:0;top:{h-28}px;width:{w}px;height:28px;background:{t["raised"]};'
            f'border-top:1px solid {t["deep"]};padding:0 12px;justify-content:space-between">'
            f'<span class="t12 muted">{txt}</span><span class="row mono t12 muted" style="gap:16px">'
            f'<span class="row" style="gap:4px">{ic("circle-x",14,t["text2"])}0</span>'
            f'<span class="row" style="gap:4px">{ic("triangle-alert",14,t["text2"])}0</span><span>v0.4.0</span></span></div>')


def editor040(w, h, canvas_inner, right_tab, right_inner, left=None, toolbar=None, lw=260, rw=360, overlay="", title=None):
    cx, cw = lw + 1, w - lw - rw - 2
    ch = h - 44 - 28
    canv = (f'<div class="abs" style="left:{cx}px;top:44px;width:{cw}px;height:{ch}px;background:{t["deep"]};overflow:hidden">'
            f'{m.grid_bg(cw, ch, "dots", 0, 0)}{canvas_inner(cw, ch)}{toolbar or canvas_toolbar040()}</div>')
    seams = (f'<div class="abs" style="left:{lw}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>'
             f'<div class="abs" style="left:{w-rw-1}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>')
    lp = left if left is not None else left_panel040(ch, lw)
    return (f'<div class="abs" style="left:0;top:0;width:{w}px;height:{h}px;background:{t["base"]}">'
            f'{top_bar040(w, title=title) if title else top_bar040(w)}{lp}{canv}{right_panel(w-rw, rw, ch, right_tab, right_inner)}{seams}{status040(w, h)}</div>' + overlay)


def empty_state(cx, cy, icon, title, body, actions="", hint=""):
    """Centred in host: icon 32 · 16 · title 20/28 · 8 · body 14/20 · 24 · actions · 16 · hint 12."""
    parts = []
    if icon:
        parts.append(f'<div style="margin-bottom:16px">{ic(icon, 32, t["icon"], 1.5)}</div>')
    parts.append(f'<div class="t20 sb" style="margin-bottom:8px">{title}</div>')
    parts.append(f'<div class="t14 muted">{body}</div>')
    if actions:
        parts.append(f'<div class="row" style="gap:8px;margin-top:24px">{actions}</div>')
    if hint:
        parts.append(f'<div class="t12 muted" style="margin-top:16px">{hint}</div>')
    return (f'<div class="empty" style="left:{cx-180}px;top:{cy}px;transform:translateY(-50%)">{"".join(parts)}</div>')


# ------------------------------------------------------------------------------------------------
# §15.5 empty new project
# ------------------------------------------------------------------------------------------------
def page_empty():
    W, H = 1440, 960

    def canvas_inner(cw, ch):
        return empty_state(cw // 2, ch // 2, "network", "This episode is empty",
                           "Add a Start node to begin the story, or open the demo project to look around.",
                           btn("Add Start node") + btn("Open demo project", "ghost"),
                           '<span class="mono">Shift+A</span> adds a node at the pointer')

    ch = H - 72
    insp = empty_state(180, (ch - 41) // 2, "mouse-pointer-click", "Nothing selected",
                       "Select a node on the canvas to edit it. Double-click a node to zoom to it.")
    left = left_panel040(ch, 260, sel_row=0, rows=["Episode 1"], counts=[0])
    return W, H, editor040(W, H, canvas_inner, "Inspector", insp, left=left, title=("Untitled", "not saved"))


def page_simulator():
    W, H = 1440, 960
    o = [p3.sheet(W, H, "§15.5 / §15.6 Simulator · idle empty state and running cards",
                  "Cards base + 1 subtle, pad 8/12, gap 8, header 12 SemiBold muted, body 14/20 · current card: 2 px sim-active bar only · "
                  "(empty) muted · section headers 16 above / 8 below with a subtle rule · auto-scroll keeps last card + 8 visible")]
    rw, ph = 360, 800
    # idle
    idle = empty_state(180, (ph - 41) // 2, "play", "Not running",
                       "Run the scenario to read it line by line and watch variables change.",
                       f'<div class="btn primary">{ic("play",16)}Run from start</div>')
    o.append(f'<div class="abs" style="left:40px;top:120px;width:{rw}px;height:{ph}px">'
             f'{right_panel(0, rw, ph, "Simulator", idle).replace("top:44px", "top:0")}</div>')
    o.append(p3.lbl(40, 96, "Idle · Actions and Variables headers hidden"))
    # running
    tb = (f'<div class="row" style="height:40px;padding:0 8px;gap:2px;border-bottom:1px solid {t["border_subtle"]}">'
          f'<div class="tool sm">{ic("play",16,t["ok"])}</div><div class="tool sm">{ic("step-back",16)}</div>'
          f'<div class="tool sm">{ic("step-forward",16)}</div><div class="tool sm">{ic("rotate-ccw",16)}</div></div>'
          f'<div class="row" style="height:24px;margin-top:4px;padding:0 12px;gap:8px"><span class="t12 muted">Line</span>'
          f'<span class="mono t12">s1_open_02</span></div>')
    cards = [("Narrator", m.EN_TEXT, False, False), ("SET", '<span class="mono t12">keeper_trust = 1</span>', True, False),
             ("Keeper", "Come in, quickly. The lamp will not hold for long tonight.", False, True)]
    ch = ""
    for hd, body, sys_, cur in cards:
        head = (f'<span class="chip" style="height:16px;font-size:11px;color:{t["text2"]};border-color:{t["border_subtle"]}">{hd}</span>'
                if sys_ else f'<span class="t12 sb muted">{hd}</span>')
        ch += (f'<div class="card{" cur" if cur else ""}" style="margin-bottom:8px"><div style="margin-bottom:4px">{head}</div>'
               f'<div class="t14">{body}</div></div>')
    choices = "".join(f'<div class="btn secondary" style="justify-content:flex-start;margin-bottom:8px;width:100%">{c}</div>'
                      for c in ["1. Open the heavy iron door", "2. Check the lamp first"])
    var_rows = "".join(f'<div class="row" style="height:24px;gap:12px"><span class="mono t12" style="width:140px">{n}</span>'
                       f'<span class="mono t12" style="color:{t["text2"] if v == "(empty)" else t["text"]}">{v}</span></div>'
                       for n, v in [("keeper_trust", "1"), ("lens_colour", "(empty)"), ("door_open", "false")])
    run = (f'{tb}<div style="padding:8px 12px">{ch}'
           f'<div class="sh">Actions</div>{choices}'
           f'<div class="sh">Variables</div>'
           f'<div class="row" style="height:20px;gap:12px"><span class="mono t11 caps muted" style="width:140px">Name</span>'
           f'<span class="mono t11 caps muted">Value</span></div>{var_rows}</div>')
    o.append(f'<div class="abs" style="left:480px;top:120px;width:{rw}px;height:{ph}px">'
             f'{right_panel(0, rw, ph, "Simulator", run).replace("top:44px", "top:0")}</div>')
    o.append(p3.lbl(480, 96, "Running · 3 steps · current card has the 2 px bar"))
    o.append(p3.note(920, 120, 460,
                     "Removed: coloured card borders, “(empty)” in green, [EN] chip on the Line row.<br><br>"
                     "Toolbar row 40 · Line row 24, 4 below the toolbar · “Line” 12 muted + id Mono 12.<br><br>"
                     "Variables: header caps Mono 11 muted; name and value Mono 12; empty value muted.<br><br>"
                     "After each step the canvas pans so the LIVE node is inside the safe rect (§15.12 UX-3)."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# §15.2 minimap
# ------------------------------------------------------------------------------------------------
def demo_chain(cw, ch, zoom=0.83, cols=7, top=None):
    """Demo chain (§15.11 first view): START at S.left + 32, columns 340 apart, cards 228 wide, scaled."""
    out = []
    types = ["START", "SPEECH", "SPEECH", "CHOICE", "SPEECH", "SET_VAR", "BRANCH", "SPEECH"]
    ids = ["start", "s1_open_01", "s1_open_02", "ch_door_01", "s1_hall_01", "sv_trust_01", "br_lens_01", "s1_lamp_01"]
    bodies = ["Episode entry point", "Evening mist settles over the cape.", "The heavy door creaks open.",
              "", "A cold hall smells of oil and salt.", '<span class="mono t12">keeper_trust += 1</span>', "", "The lamp flickers."]
    S_top = 8 + 36 + 8
    y0 = top if top is not None else int(S_top + (ch - S_top - 140 * zoom) / 2)   # centre the row in S
    inner = []
    wires = []
    for i in range(cols):
        x = i * 340
        ty = types[i % len(types)]
        body = bodies[i % len(bodies)]
        kw = {}
        if ty == "CHOICE":
            kw = dict(rows=["1. Open the door", "2. Check the lamp"], out_states=["connected", "connected"])
        elif ty == "BRANCH":
            kw = dict(rows=["Amber lens", "else"], out_states=["connected", "connected"])
        else:
            body = f'<div class="t14">{body}</div>' if not body.startswith("<span") else f'<div>{body}</div>'
        n, prt = p3.node3(x, 0, ty, ids[i % len(ids)], body, in_state=None if ty == "START" else "connected", **kw)
        inner.append(n)
        if i:
            wires.append((prev, prt["in"]))
        prev = prt["out0"]
    wsvg = p3.svg(cols * 340 + 200, 400, "".join(p3.wire(a, b, PORT_FLOW) for a, b in wires))
    out.append(f'<div class="abs" style="left:32px;top:{y0}px;transform:scale({zoom});transform-origin:0 0">{wsvg}{"".join(inner)}</div>')
    return "".join(out)


def minimap(cw, ch, w, h, zoom=0.83, cols=53):
    # graph: 53 columns x 340 = ~18000 units wide; map scaled to minimap width
    gw = cols * 340
    sc = (w - 8) / gw
    nodes = "".join(f'<div class="n" style="left:{4 + int(i*340*sc)}px;top:{h//2 - 4 + (6 if i % 7 == 3 else 0)}px;'
                    f'width:{max(3, int(228*sc))}px;height:{max(4, int(110*sc*3))}px"></div>' for i in range(cols))
    camw = max(6, int(cw / zoom * sc))
    camh = max(6, int((ch - 52) / zoom * sc))
    return (f'<div class="mm" style="left:{cw-12-w}px;top:{ch-12-h}px;width:{w}px;height:{h}px">{nodes}'
            f'<div class="cam" style="left:3px;top:{h//2-camh//2}px;width:{camw}px;height:{camh}px"></div></div>')


def page_minimap():
    W, H = 1440, 960
    ch = H - 72

    def canvas_inner(cw, ch_):
        return demo_chain(cw, ch_) + minimap(cw, ch_, 192, 120)

    tip = (f'<div class="tip" style="left:{261+8+400}px;top:{44+8+40}px">Hide minimap<span class="k" '
           f'style="font-family:PlexMono;color:{t["text2"]};margin-left:12px">M</span></div>')
    left = left_panel040(ch, 260, sel_row=1, issues="warn")
    return W, H, editor040(W, H, canvas_inner, "Inspector",
                           empty_state(180, (ch - 41) // 2, "mouse-pointer-click", "Nothing selected",
                                       "Select a node on the canvas to edit it. Double-click a node to zoom to it."),
                           left=left, toolbar=canvas_toolbar040("83%", "on"), overlay=tip)


def page_minimap_states():
    W, H = 1440, 700
    o = [p3.sheet(W, H, "§15.2 Minimap · sizes by canvas width and the disabled state",
                  "w = clamp(16·floor(cw/64), 160, 240) · h = 4·round(w·5/32) · panel raised + 1 subtle, radius 0 · node surface + 1 faint · "
                  "camera 1 px accent, no fill · opacity 1.0 · no resizer · 12 from the canvas right/bottom (engine)")]
    x = 40
    for cw, (w, h) in [(502, (160, 100)), (726, (176, 112)), (818, (192, 120)), (1298, (240, 152))]:
        box_w, box_h = 300, 200
        o.append(p3.lbl(x, 96, f"canvas {cw} → {w} × {h}"))
        o.append(f'<div class="abs" style="left:{x}px;top:120px;width:{box_w}px;height:{box_h}px;background:{t["deep"]};'
                 f'border:1px dashed {t["border_subtle"]};overflow:hidden">'
                 f'<div class="abs" style="left:{box_w - w - 12}px;top:{box_h - h - 12}px;width:{w}px;height:{h}px">'
                 f'{minimap(w, h, w, h, 0.83 if cw < 1000 else 0.99).replace(f"left:{w-12-w}px;top:{h-12-h}px", "left:0;top:0")}</div></div>')
        x += 340
    # disabled
    o.append(p3.lbl(40, 360, "Canvas < 480 × 320 → MinimapButton disabled, minimap hidden, tooltip explains"))
    o.append(f'<div class="abs" style="left:40px;top:388px;width:470px;height:260px;background:{t["deep"]};overflow:hidden">'
             f'{m.grid_bg(470, 260, "dots", 0, 0)}{canvas_toolbar040("100%", "disabled")}</div>')
    o.append(f'<div class="tip" style="left:200px;top:440px;white-space:normal;width:300px;display:block">Minimap needs a canvas at least '
             f'480 × 320 px. Widen the window or narrow the side panels.</div>')
    o.append(p3.note(560, 388, 820,
                     "Single control: the canvas toolbar toggle (persists to canvas/minimap). The Settings row "
                     "“Show minimap on wide canvases” is removed.<br><br>"
                     "Built-in minimap limits (Godot 4.7): node rectangles take the GraphNode panel colour, so per-type colours "
                     "need a custom minimap → 0.5. Node visibility comes from the 1 px faint border (3.79:1 on raised).<br><br>"
                     "The camera rectangle is the only accent element in the minimap."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# §15.7 FileDialog
# ------------------------------------------------------------------------------------------------
def page_file_dialog():
    W, H = 1440, 960
    files = [("folder", "demo", ""), ("folder", "episodes", ""), ("folder", "voice", ""),
             ("file", "cape_lighthouse.story.json", "24 KB"), ("file", "storm_night.story.json", "61 KB"),
             ("file", "tutorial.story.json", "8 KB")]
    rows = ""
    for i, (k, n, sz) in enumerate(files):
        sel = i == 3
        rows += (f'<div class="row" style="height:28px;padding:0 8px 0 6px;gap:8px;background:{t["selected"] if sel else "transparent"};'
                 f'border-left:2px solid {t["accent"] if sel else "transparent"}">{ic(k,16,t["icon"])}'
                 f'<span class="t14" style="flex:1">{n}</span><span class="mono t12 muted">{sz}</span></div>')
    nav = (f'<div class="row" style="gap:4px">'
           f'<div class="tool sm">{ic("chevron-left",16)}</div><div class="tool sm disabled">{ic("chevron-right",16)}</div>'
           f'<div class="tool sm">{ic("arrow-up",16)}</div>'
           f'<span class="t12 muted" style="margin:0 4px 0 8px">Path:</span>'
           f'<div class="input mono t12" style="flex:1">~/Documents/Stories/</div>'
           f'<div class="tool sm">{ic("refresh-cw",16)}</div><div class="tool sm">{ic("eye",16)}</div>'
           f'</div>')  # Open: folder creation off (§15.7)
    body = (f'{nav}<div class="t12 muted" style="margin:12px 0 4px">Directories &amp; Files:</div>'
            f'<div style="height:332px;background:{t["deep"]};border:1px solid {t["border_strong"]}">{rows}</div>'
            f'<div class="row" style="gap:8px;margin-top:12px"><span class="t12 muted" style="width:40px">File:</span>'
            f'<div class="input" style="flex:1">cape_lighthouse.story.json</div></div>')
    filt = (f'<div class="input select" style="width:200px"><span class="t12">Story Project JSON</span>'
            f'<span class="chev">{ic("chevron-down",16)}</span></div>')
    dlg = dialog(320, 200, 800, "Open a File", body, footer_left=filt,
                 buttons=[btn("Cancel", "ghost"), btn("Open")], body_pad=16, h=560)
    scrim = f'<div class="abs" style="left:0;top:0;width:{W}px;height:{H}px;background:rgba(17,17,15,0.6)"></div>'

    def canvas_inner(cw, ch_):
        return demo_chain(cw, ch_)

    ed = editor040(W, H, canvas_inner, "Inspector", "", toolbar=canvas_toolbar040("83%"))
    return W, H, ed + scrim + dlg


def page_file_dialog_ru():
    W, H = 1000, 700
    rows = "".join(f'<div class="row" style="height:28px;padding:0 8px 0 6px;gap:8px;border-left:2px solid transparent">'
                   f'{ic(k,16,t["icon"])}<span class="t14">{n}</span></div>'
                   for k, n in [("folder", "demo"), ("folder", "voice"), ("file", "cape_lighthouse.story.json")])
    nav = (f'<div class="row" style="gap:4px"><div class="tool sm">{ic("chevron-left",16)}</div>'
           f'<div class="tool sm disabled">{ic("chevron-right",16)}</div><div class="tool sm">{ic("arrow-up",16)}</div>'
           f'<span class="t12 muted" style="margin:0 4px 0 8px">Путь:</span>'
           f'<div class="input mono t12" style="flex:1">~/Documents/Stories/</div>'
           f'<div class="tool sm">{ic("refresh-cw",16)}</div><div class="tool sm">{ic("eye",16)}</div>'
           f'<div class="tool sm">{ic("folder-plus",16)}</div></div>')
    body = (f'{nav}<div class="t12 muted" style="margin:12px 0 4px">Папки и файлы:</div>'
            f'<div style="height:332px;background:{t["deep"]};border:1px solid {t["border_strong"]}">{rows}</div>'
            f'<div class="row" style="gap:8px;margin-top:12px"><span class="t12 muted" style="width:40px">Файл:</span>'
            f'<div class="input" style="flex:1">new_story.story.json</div></div>')
    filt = (f'<div class="input select" style="width:200px"><span class="t12">Проект сценария (JSON)</span>'
            f'<span class="chev">{ic("chevron-down",16)}</span></div>')
    tipx = (f'<div class="tip" style="left:{100+800-150}px;top:{70+40+40}px">Создать новую папку.</div>')
    return W, H, (f'<div class="abs" style="left:0;top:0;width:{W}px;height:{H}px;background:{t["deep"]}"></div>'
                  + dialog(100, 70, 800, "Сохранить файл", body, footer_left=filt,
                           buttons=[btn("Отмена", "ghost"), btn("Сохранить")], body_pad=16, h=560) + tipx)


# ------------------------------------------------------------------------------------------------
# §15.8 Shortcuts
# ------------------------------------------------------------------------------------------------
def keys(spec):
    """'Ctrl+Shift+S / Ctrl+Y' → chips + joiners."""
    out = []
    for gi, alt in enumerate(spec.split(" / ")):
        if gi:
            out.append('<span class="kj">/</span>')
        for ki, k in enumerate(alt.split("+")):
            if ki:
                out.append('<span class="kj">+</span>')
            out.append(f'<span class="kc">{k}</span>')
    return "".join(out)


SHORTCUT_GROUPS = [
    ("File", [("Ctrl+N", "New project"), ("Ctrl+O", "Open project…"), ("Ctrl+S", "Save project"),
              ("Ctrl+Shift+S", "Save as…"), ("Ctrl+E", "Export scenario folder…")]),
    ("Edit", [("Ctrl+Z", "Undo"), ("Ctrl+Shift+Z / Ctrl+Y", "Redo"), ("Delete / Backspace", "Delete selected node")]),
    ("Canvas", [("Shift+A", "Add node at the pointer"), ("Shift+1", "Fit all nodes"), ("Shift+2", "Zoom to selection"),
                ("Double-click", "Zoom to node"), ("M", "Toggle minimap"), ("Ctrl+Shift+L", "Auto layout")]),
    ("Panels", [("Ctrl+1", "Episodes"), ("Ctrl+2", "Actors"), ("Ctrl+3", "Variables"), ("Ctrl+4", "Commands"), ("Ctrl+5", "Issues")]),
]


def page_shortcuts():
    W, H = 1440, 960
    body = ""
    for gi, (g, rows) in enumerate(SHORTCUT_GROUPS):
        body += (f'<div class="mono t11 caps muted" style="margin:{0 if gi == 0 else 16}px 0 8px">{g}</div>')
        for ri, (k, a) in enumerate(rows):
            bb = f"border-bottom:1px solid {t['border_subtle']}" if ri < len(rows) - 1 else ""
            body += (f'<div class="row" style="min-height:28px;gap:24px;{bb}"><div class="row" style="width:232px;flex:none">{keys(k)}</div>'
                     f'<span class="t14">{a}</span></div>')
    body = (f'<div style="height:640px;overflow:hidden;position:relative;margin-right:-20px;padding-right:20px">{body}'
            f'<div class="sbar" style="right:4px;top:0;height:640px"><i style="top:0;height:520px"></i></div></div>')
    dlg = dialog(400, 72, 640, "Keyboard and gestures", body, buttons=[btn("Close")])
    scrim = f'<div class="abs" style="left:0;top:0;width:{W}px;height:{H}px;background:rgba(17,17,15,0.6)"></div>'
    ed = editor040(W, H, lambda cw, ch: demo_chain(cw, ch), "Inspector", "", toolbar=canvas_toolbar040("83%"))
    return W, H, ed + scrim + dlg


# ------------------------------------------------------------------------------------------------
# §15.9 / §15.10 left panel, tabstrips, issues dot; §15.3 scenario language
# ------------------------------------------------------------------------------------------------
def page_left_panel():
    W, H = 1440, 900
    o = [p3.sheet(W, H, "§15.9 / §15.10 / §15.3 · left panel, tab strips 40, Issues dot, scenario-language select",
                  "Rows 28 pitch, inset 4, index Mono 12, no separators, selected = selected fill + 2 px accent bar · header 36: caps title + "
                  "count · form only on selection/create, labels above fields, Delete destructive icon 32 · Issues dot 6×6 beside the icon")]
    ph = 560
    for i, (lab, sel, form) in enumerate([("No selection · form hidden", None, None),
                                         ("Selected · edit form", 3, "edit"),
                                         ("+ pressed · create mode", None, "create")]):
        x = 40 + i * 300
        o.append(p3.lbl(x, 96, lab))
        lp = left_panel040(ph, 260, sel_row=sel, form=ep_form(260, form) if form else None,
                           issues="error" if i == 0 else None).replace("top:44px", "top:0")
        o.append(f'<div class="abs" style="left:{x}px;top:120px;width:260px;height:{ph}px">{lp}</div>')
    # issues tab zoom
    zx = 960
    o.append(p3.lbl(zx, 96, "Issues dot · 4× zoom of the tab (40 × 40)"))
    o.append(f'<div class="abs" style="left:{zx}px;top:120px;width:160px;height:160px;transform-origin:0 0">'
             f'<div style="width:40px;height:40px;transform:scale(4);transform-origin:0 0;background:{t["raised"]};position:relative">'
             f'<div class="itab" style="height:40px;position:relative">{ic("triangle-alert",18)}'
             f'<span class="dot" style="left:29px;top:7px"><i style="background:{t["error"]}"></i></span></div></div></div>')
    o.append(p3.note(zx + 180, 120, 260, "Icon box x 11–29, y 11–29 · dot x 30–36, y 8–14 · 1 px raised outline · "
                     "error red if any error, else warn amber · hidden at 0.<br><br>Count lives in the Issues header, the tab tooltip "
                     "“Issues (Ctrl+5) · 3 errors, 2 warnings” and the status bar."))
    # issues list
    o.append(p3.lbl(zx, 300, "Issues rows · wrap to 2 lines · ids Mono"))
    irows = ""
    for sev, txt in [("error", 'Episode <span class="mono t12">episode_02</span> has no START node'),
                     ("warn", 'Choice <span class="mono t12">ch_door_01</span> option 2 leads nowhere'),
                     ("warn", 'Variable <span class="mono t12">lens_colour</span> is never read')]:
        col = t["error"] if sev == "error" else t["warn"]
        icn = "circle-x" if sev == "error" else "triangle-alert"
        irows += (f'<div class="row" style="min-height:48px;margin:0 4px;padding:4px 8px;gap:8px;align-items:flex-start">'
                  f'<span style="margin-top:2px">{ic(icn,16,col)}</span><span class="t14">{txt}</span></div>')
    o.append(f'<div class="abs" style="left:{zx}px;top:324px;width:260px;background:{t["surface"]};padding-bottom:8px">'
             f'<div class="row" style="height:36px;padding:0 12px"><span class="mono t11 caps">Issues <span class="muted">3</span></span></div>'
             f'{irows}</div>')
    # scenario language select
    o.append(p3.lbl(zx, 560, "Top bar · scenario language (not the interface language)"))
    o.append(f'<div class="abs row" style="left:{zx}px;top:584px;height:44px;padding:0 6px;background:{t["raised"]};gap:2px">'
             f'<div class="tselect hover" style="padding:0 8px;gap:8px">{ic("scroll-text",16,t["icon"])}'
             f'<span class="mono t11 caps">EN</span>{ic("chevron-down",12,t["icon"])}</div>{m.vsep()}'
             f'<div class="btn ghost">Настройки</div></div>')
    o.append(f'<div class="tip" style="left:{zx}px;top:636px;white-space:normal;width:400px;display:block">Язык сценария: English<br>'
             f'<span class="muted">Превью на холсте, симулятор и экспорт Voice Job. Язык интерфейса — в настройках.</span></div>')
    o.append(p3.note(zx, 712, 420, "RU interface, EN scenario: the code stays “EN” (caps Mono 11, never translated). "
                     "Icon scroll-text replaces languages."))
    return W, H, "".join(o)


# ------------------------------------------------------------------------------------------------
# §15.11 / §15.12 first view + inspector "show on canvas"
# ------------------------------------------------------------------------------------------------
def page_first_view():
    W, H = 1440, 960
    ch = H - 72

    def canvas_inner(cw, ch_):
        return demo_chain(cw, ch_, zoom=0.83, cols=4) + minimap(cw, ch_, 192, 120)

    insp = (f'<div style="padding:12px 16px 12px 12px">'
            f'<div class="row" style="gap:8px;height:28px"><span class="chip" style="color:{NODE["SPEECH"][0]};'
            f'border-color:{NODE["SPEECH"][0]}">SPEECH</span><span class="mono t12 muted" style="flex:1">s1_open_01</span>'
            f'<div class="tool sm hover">{ic("crosshair",16,t["text"])}</div></div>'
            f'<div class="cap" style="margin-top:12px">ID</div>'
            f'<div class="row" style="gap:8px;margin:4px 0 12px"><div class="input mono t12" style="flex:1">s1_open_01</div>'
            f'<div class="btn secondary">Rename</div></div>'
            f'<div class="cap">Text · EN</div><div class="input area" style="height:92px;margin-top:4px">{m.EN_TEXT}</div></div>')
    tip = f'<div class="tip" style="left:{1440-360+150}px;top:{44+41+12+32}px">Show on canvas<span style="font-family:PlexMono;color:{t["text2"]};margin-left:12px">Shift+2</span></div>'
    left = left_panel040(ch, 260, sel_row=1)
    ann = (f'<div class="abs" style="left:261px;top:{44+52}px;width:{1440-260-360-2}px;height:1px;'
           f'border-top:1px dashed {t["mcp"]}"></div>' + anno(261 + 600, 44 + 56, "S.top = toolbar bottom + 8")
           + f'<div class="abs" style="left:{261+32}px;top:{44+52}px;width:1px;height:400px;border-left:1px dashed {t["mcp"]}"></div>'
           + anno(261 + 36, 44 + 300, "START at S.left + 32"))
    return W, H, editor040(W, H, canvas_inner, "Inspector", insp, left=left,
                           toolbar=canvas_toolbar040("83%", "on"), overlay=tip + ann)


def pages() -> dict[str, tuple[int, int, str]]:
    return {
        "01-dialog-anatomy": page_dialog_anatomy(),
        "02-minimap-1440": page_minimap(),
        "03-minimap-sizes-disabled": page_minimap_states(),
        "04-empty-new-project-1440": page_empty(),
        "05-simulator": page_simulator(),
        "06-file-dialog-1440": page_file_dialog(),
        "07-file-dialog-ru": page_file_dialog_ru(),
        "08-shortcuts-1440": page_shortcuts(),
        "09-left-panel-tabs-language": page_left_panel(),
        "10-first-view-show-on-canvas-1440": page_first_view(),
    }
