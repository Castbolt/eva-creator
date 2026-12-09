"""HTML pages for the Eva Creator UI pass 2 mockups.

Every visual value comes from the token table T (Castbolt Product UI System v2, unchanged palette)
and the proposed metrics M (spacing step 4 px, type scale 11/12/14/16/20). The CSS classes mirror
the Godot theme variations in spec.md, so a state drawn here is the state the theme must produce.
"""
from __future__ import annotations

import base64
import pathlib
import re

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[3]
FONTS = ROOT / "assets" / "fonts"
ICONS = ROOT / "assets" / "icons"
CASTBOLT_MARK = ROOT / "assets" / "icon" / "castbolt-mark.svg"
APP_MASTER = HERE / "assets" / "eva-creator-master.svg"
APP_SMALL = HERE / "assets" / "eva-creator-small.svg"
APP_16 = HERE / "assets" / "eva-creator-16.svg"

T = {
    "deep": "#11110F", "base": "#161614", "surface": "#1E1E1B", "raised": "#272723",
    "selected": "#34342F", "pressed": "#2E2E29", "dis_border": "#2C2C27",
    "border_subtle": "#33332E", "border_strong": "#6B6A61",
    "text": "#F3EFE6", "text2": "#99978E", "text2_sel": "#AAA89F", "faint": "#828078",
    "icon": "#C7C4B9", "icon_dis": "#56554E",
    "accent": "#709B91", "accent_h": "#83AEA4", "fill": "#3F635B", "fill_h": "#497269",
    "fill_p": "#32514A",
    "ok": "#7DB06A", "warn": "#E09B3E", "error": "#D6635B", "info": "#8298AA", "rec": "#D94B3D",
    "grid_minor": "#1C1C19", "grid_major": "#252521",
    "sim": "#E0A444", "mcp": "#6CC4BC", "brand": "#F5C400",
}
NODE = {
    "START": ("#7BA16A", "play"), "SPEECH": ("#7494AD", "menu"), "CHOICE": ("#CC944B", "network"),
    "BRANCH": ("#9C7EA8", "circle-help"), "SET_VAR": ("#669C96", "variable"),
    "COMMAND": ("#C4775A", "square-terminal"), "END": ("#C26F78", "square"),
}
PORT_FLOW = "#7494AD"


# ------------------------------------------------------------------------------------------------
# Assets
# ------------------------------------------------------------------------------------------------
def _b64(path: pathlib.Path) -> str:
    return base64.b64encode(path.read_bytes()).decode()


def _fonts_css() -> str:
    faces = [
        ("Plex", "IBMPlexSans-Regular.ttf", 400), ("Plex", "IBMPlexSans-SemiBold.ttf", 600),
        ("PlexMono", "IBMPlexMono-Medium.ttf", 500), ("Archivo", "ArchivoBlack-Regular.ttf", 400),
    ]
    return "\n".join(
        f"@font-face{{font-family:'{fam}';src:url(data:font/ttf;base64,{_b64(FONTS / f)}) "
        f"format('truetype');font-weight:{w};}}" for fam, f, w in faces
    )


def _sprite() -> str:
    parts = ['<svg width="0" height="0" style="position:absolute">']
    for p in sorted(ICONS.glob("*.svg")):
        inner = re.search(r"<svg[^>]*>(.*)</svg>", p.read_text(), re.S).group(1).strip()
        parts.append(f'<symbol id="i-{p.stem}" viewBox="0 0 24 24">{inner}</symbol>')
    parts.append("</svg>")
    return "".join(parts)


def img(path: pathlib.Path, size: int, extra: str = "") -> str:
    return (f'<img src="data:image/svg+xml;base64,{_b64(path)}" width="{size}" height="{size}" '
            f'style="display:block;{extra}">')


def ic(name: str, size: int = 16, color: str = "currentColor", sw: float = 2.0) -> str:
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" '
            f'style="flex:none;display:block"><use href="#i-{name}"/></svg>')


# ------------------------------------------------------------------------------------------------
# CSS: component classes == Godot theme variations (spec.md §5)
# ------------------------------------------------------------------------------------------------
def css() -> str:
    t = T
    return f"""
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{background:{t['deep']};color:{t['text']};font-family:'Plex';font-size:14px;line-height:20px;
  -webkit-font-smoothing:antialiased;overflow:hidden}}
.mono{{font-family:'PlexMono';font-weight:500}}
.caps{{text-transform:uppercase;letter-spacing:.06em}}
.t11{{font-size:11px;line-height:16px}} .t12{{font-size:12px;line-height:16px}}
.t14{{font-size:14px;line-height:20px}} .t16{{font-size:16px;line-height:24px}}
.t20{{font-size:20px;line-height:28px}}
.sb{{font-weight:600}}
.muted{{color:{t['text2']}}} .faint{{color:{t['faint']}}}
.row{{display:flex;align-items:center}} .col{{display:flex;flex-direction:column}}
.abs{{position:absolute}}
/* sheet chrome (not product UI) */
.sheet{{padding:32px 40px;background:{t['deep']}}}
.sheet h1{{font-size:20px;line-height:28px;font-weight:600;margin-bottom:4px}}
.sheet .sub{{color:{t['text2']};font-size:12px;line-height:16px;margin-bottom:20px}}
.lbl{{font-family:'PlexMono';font-weight:500;font-size:11px;line-height:16px;color:{t['text2']};
  text-transform:uppercase;letter-spacing:.06em}}
.note{{font-size:12px;line-height:16px;color:{t['text2']}}}
.anno{{font-family:'PlexMono';font-weight:500;font-size:11px;line-height:14px;color:{t['mcp']}}}
.dim{{position:absolute;border-color:{t['mcp']};border-style:solid;border-width:0}}
/* buttons: height 32, pad 0 12, gap 8, radius 2 */
.btn{{height:32px;padding:0 12px;border-radius:2px;border:1px solid transparent;display:inline-flex;
  align-items:center;justify-content:center;gap:8px;font-size:14px;color:{t['text']};white-space:nowrap;
  position:relative;color:{t['text']}}}
.btn.primary{{background:{t['fill']};}}
.btn.primary.hover{{background:{t['fill_h']}}} .btn.primary.pressed{{background:{t['fill_p']}}}
.btn.secondary{{background:{t['raised']};border-color:{t['border_strong']}}}
.btn.secondary.hover{{background:{t['selected']};border-color:{t['text2']}}}
.btn.secondary.pressed{{background:{t['pressed']};border-color:{t['accent']}}}
.btn.ghost{{background:transparent}}
.btn.ghost.hover{{background:{t['selected']}}} .btn.ghost.pressed{{background:{t['pressed']}}}
.btn.destructive{{background:transparent;border-color:{t['error']}}}
.btn.destructive.hover{{background:{t['selected']}}} .btn.destructive.pressed{{background:{t['pressed']}}}
.btn.disabled{{background:{t['raised']};border-color:{t['dis_border']};color:{t['faint']}}}
.btn.ghost.disabled{{background:transparent;border-color:transparent}}
.btn.destructive.disabled{{background:transparent;border-color:{t['dis_border']}}}
.focus{{outline:2px solid {t['accent']};outline-offset:2px}}
.btn.link{{height:auto;padding:0 2px;color:{t['accent']}}}
/* tool buttons: 32 top bar / 28 canvas + inline */
.tool{{width:32px;height:32px;border-radius:2px;display:inline-flex;align-items:center;justify-content:center;
  color:{t['icon']};border:1px solid transparent;flex:none;position:relative}}
.tool.sm{{width:28px;height:28px}}
.tool.hover{{background:{t['selected']};color:{t['text']}}}
.tool.pressed{{background:{t['pressed']};color:{t['text']}}}
.tool.on{{background:{t['selected']};border-color:{t['accent']};color:{t['accent_h']}}}
.tool.disabled{{color:{t['icon_dis']}}}
/* inputs: 32 high, pad 0 8, well = bg_deep */
.input{{height:32px;padding:0 8px;background:{t['deep']};border:1px solid {t['border_strong']};border-radius:2px;
  display:flex;align-items:center;gap:8px;font-size:14px;color:{t['text']};white-space:nowrap;overflow:hidden;
  position:relative}}
.input.hover{{border-color:{t['text2']}}}
.input.focused{{border-color:{t['accent']};box-shadow:inset 0 0 0 1px {t['accent']}}}
.input.disabled{{background:{t['raised']};border-color:{t['dis_border']};color:{t['faint']}}}
.input.readonly{{background:{t['base']};border-color:{t['border_subtle']};color:{t['text']}}}
.input.err{{border-color:{t['error']}}}
.input .ph{{color:{t['faint']}}}
.area{{height:auto;align-items:flex-start;padding:6px 8px;white-space:normal;line-height:20px}}
.select{{justify-content:space-between}}
.select .chev{{color:{t['icon']};margin-right:-2px}}
.tselect{{height:32px;padding:0 8px;border-radius:2px;display:inline-flex;align-items:center;gap:6px;color:{t['text']}}}
.tselect.hover{{background:{t['selected']}}}
.cap{{font-size:12px;line-height:16px;color:{t['text2']}}}
/* toggle 36x20, square knob 12 */
.toggle{{width:36px;height:20px;border-radius:2px;border:1px solid {t['border_strong']};background:{t['deep']};
  position:relative;flex:none}}
.toggle::after{{content:'';position:absolute;top:3px;left:3px;width:12px;height:12px;background:{t['icon']}}}
.toggle.hover{{border-color:{t['text2']}}} .toggle.hover::after{{background:{t['text']}}}
.toggle.on{{background:{t['fill']};border-color:{t['accent']}}}
.toggle.on::after{{left:19px;background:{t['text']}}}
.toggle.on.hover{{background:{t['fill_h']};border-color:{t['accent_h']}}}
.toggle.disabled{{border-color:{t['dis_border']};background:{t['base']}}}
.toggle.disabled::after{{background:{t['icon_dis']}}}
.toggle.on.disabled{{background:{t['pressed']};border-color:{t['dis_border']}}}
/* checkbox 16 */
.check{{width:16px;height:16px;border-radius:2px;border:1px solid {t['border_strong']};background:{t['deep']};
  flex:none;display:flex;align-items:center;justify-content:center;color:{t['text']};position:relative}}
.check.hover{{border-color:{t['text2']}}}
.check.on{{background:{t['fill']};border-color:{t['accent']}}}
.check.on.hover{{background:{t['fill_h']};border-color:{t['accent_h']}}}
.check.disabled{{border-color:{t['dis_border']};background:{t['base']};color:{t['icon_dis']}}}
.check.on.disabled{{background:{t['pressed']}}}
/* tabs on a raised strip, 40 high */
.strip{{background:{t['raised']};height:40px;display:flex;align-items:stretch;border-bottom:1px solid {t['deep']}}}
.tab{{padding:0 12px;display:flex;align-items:center;gap:8px;color:{t['text2']};position:relative;font-size:14px}}
.tab.sel{{color:{t['text']}}}
.tab.sel::after{{content:'';position:absolute;left:0;right:0;bottom:0;height:2px;background:{t['accent']}}}
.tab.hover{{background:{t['selected']};color:{t['text']}}}
.itab{{width:40px;display:flex;align-items:center;justify-content:center;color:{t['icon']};position:relative}}
.itab.sel{{color:{t['accent']}}}
.itab.sel::after{{content:'';position:absolute;left:0;right:0;bottom:0;height:2px;background:{t['accent']}}}
.itab.hover{{background:{t['selected']};color:{t['text']}}}
/* chips / tags: 0 radius */
.chip{{display:inline-flex;align-items:center;height:20px;padding:0 6px;border:1px solid {t['border_strong']};
  font-family:'PlexMono';font-weight:500;font-size:11px;letter-spacing:.06em;text-transform:uppercase}}
/* scrollbar: 8 hit, 4 visual */
.sbar{{position:absolute;width:8px}}
.sbar i{{position:absolute;left:2px;width:4px;background:{t['selected']}}}
.sbar.hover i{{background:{t['border_strong']}}} .sbar.drag i{{background:{t['accent']}}}
.hbar{{position:absolute;height:8px}}
.hbar i{{position:absolute;top:2px;height:4px;background:{t['selected']}}}
/* popup / tooltip */
.popup{{background:{t['raised']};border:1px solid {t['border_strong']};padding:4px 0;position:absolute}}
.popup .it{{height:28px;padding:0 12px;display:flex;align-items:center;gap:8px;font-size:14px}}
.popup .it.h{{background:{t['selected']}}}
/* utilities last so they win over component font sizes */
.t11{{font-size:11px;line-height:16px}} .t12{{font-size:12px;line-height:16px}}
.t14{{font-size:14px;line-height:20px}} .t16{{font-size:16px;line-height:24px}}
.t20{{font-size:20px;line-height:28px}}
.input.t12,.btn.t12{{font-size:12px}}
.tip{{background:{t['raised']};border:1px solid {t['border_strong']};padding:4px 8px;font-size:12px;line-height:16px;
  position:absolute;white-space:nowrap}}
"""


def shell(w: int, h: int, body: str) -> str:
    return (f"<!doctype html><html><head><meta charset='utf-8'><style>{_fonts_css()}{css()}"
            f"html,body{{width:{w}px;height:{h}px}}</style></head><body>{_sprite()}{body}</body></html>")


# ------------------------------------------------------------------------------------------------
# Node card + ports (spec.md §6)
# ------------------------------------------------------------------------------------------------
NODE_W = 228
HDR_H = 32  # 3 px stripe + 29 px row, then a 1 px bg_deep seam


def port(x: float, y: float, color: str, state: str = "free", bg: str | None = None) -> str:
    """8x8 square centred on (x, y). States: free, connected, hover, invalid."""
    bg = bg or T["deep"]
    s = []
    if state in ("free", "invalid"):
        col = T["error"] if state == "invalid" else color
        s.append(f'<div class="abs" style="left:{x-4}px;top:{y-4}px;width:8px;height:8px;background:{bg};'
                 f'border:1px solid {col}"></div>')
        if state == "invalid":
            s.append(f'<svg class="abs" style="left:{x-4}px;top:{y-4}px" width="8" height="8">'
                     f'<path d="M2 2L6 6M6 2L2 6" stroke="{T["error"]}" stroke-width="1"/></svg>')
    else:
        s.append(f'<div class="abs" style="left:{x-4}px;top:{y-4}px;width:8px;height:8px;background:{color}"></div>')
    if state == "hover":
        s.append(f'<div class="abs" style="left:{x-7}px;top:{y-7}px;width:14px;height:14px;'
                 f'border:1px solid {T["text"]}"></div>')
    return "".join(s)


def node(x: int, y: int, ntype: str, nid: str, body: str, *, body_h: int = 36, rows: list[str] | None = None,
         state: str = "", in_port: str | None = "connected", out_ports: list[str] | None = None,
         out_color: str | None = None) -> tuple[str, dict]:
    """Returns (html, port coordinates). rows -> Choice/Branch style 24 px rows with right ports."""
    col, icon = NODE[ntype]
    out_color = out_color or (col if ntype in ("CHOICE", "BRANCH") else PORT_FLOW)
    border, bw = T["border_subtle"], 1
    hdr_bg = T["raised"]
    if state == "selected":
        border, bw, hdr_bg = T["accent"], 2, T["selected"]
    elif state == "sim":
        border, bw = T["sim"], 2
    elif state == "mcp":
        border, bw = T["mcp"], 2
    if rows:
        body_h = 8 + 24 * len(rows) + 8
    total_h = HDR_H + 1 + body_h
    h = [f'<div class="abs" style="left:{x}px;top:{y}px;width:{NODE_W}px;height:{total_h}px;'
         f'background:{T["surface"]};outline:{bw}px solid {border};outline-offset:-{bw}px">']
    # header
    h.append(f'<div class="abs" style="left:0;top:0;width:{NODE_W}px;height:{HDR_H}px;background:{hdr_bg};'
             f'border-top:3px solid {col}"></div>')
    if bw == 2:  # keep the border visible over the header sides
        h.append(f'<div class="abs" style="left:0;top:3px;width:{NODE_W}px;height:{total_h-3}px;'
                 f'border:2px solid {border};border-top:0"></div>')
    h.append(f'<div class="abs row" style="left:8px;top:3px;height:29px;width:{NODE_W-16}px;gap:8px">'
             f'<div style="width:16px;height:16px;background:{col};display:flex;align-items:center;'
             f'justify-content:center;flex:none">{ic(icon, 12, T["base"], 2.5)}</div>'
             f'<span class="mono t11 caps" style="color:{T["text"]}">{ntype}</span>'
             f'<span class="mono t11" style="color:{T["text2_sel"] if state=="selected" else T["text2"]};'
             f'overflow:hidden;text-overflow:ellipsis;white-space:nowrap">{nid}</span></div>')
    if state == "sim":
        h.append(f'<span class="abs chip" style="right:8px;top:8px;height:16px;color:{T["sim"]};'
                 f'border-color:{T["sim"]};font-size:10px">LIVE</span>')
    if state == "mcp":
        h.append(f'<span class="abs chip" style="right:8px;top:8px;height:16px;color:{T["mcp"]};'
                 f'border-color:{T["mcp"]};font-size:10px">MCP</span>')
    # seam
    h.append(f'<div class="abs" style="left:{bw}px;top:{HDR_H}px;width:{NODE_W-2*bw}px;height:1px;'
             f'background:{T["deep"]}"></div>')
    ports: dict = {}
    by = HDR_H + 1
    if rows:
        for i, r in enumerate(rows):
            ry = by + 8 + 24 * i
            h.append(f'<div class="abs t14" style="left:16px;right:16px;top:{ry+2}px;text-align:right;'
                     f'white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{r}</div>')
            ports[f"out{i}"] = (x + NODE_W, y + ry + 12)
        if in_port:
            ports["in"] = (x, y + by + 8 + 12)
    else:
        h.append(f'<div class="abs" style="left:12px;right:12px;top:{by+8}px">{body}</div>')
        ports["in"] = (x, y + by + body_h / 2)
        ports["out0"] = (x + NODE_W, y + by + body_h / 2)
    h.append("</div>")
    ph = []
    if in_port:
        ph.append(port(ports["in"][0], ports["in"][1], PORT_FLOW, in_port))
    else:
        ports.pop("in", None)
    outs = out_ports if out_ports is not None else ["connected"] * (len(rows) if rows else 1)
    for i, st in enumerate(outs):
        if st and f"out{i}" in ports:
            ph.append(port(ports[f"out{i}"][0], ports[f"out{i}"][1], out_color, st))
    if out_ports == []:
        for k in [k for k in ports if k.startswith("out")]:
            ports.pop(k)
    return "".join(h) + "".join(ph), ports


def wire(a: tuple, b: tuple, color: str, width: float = 2.0) -> str:
    x1, y1 = a
    x2, y2 = b
    d = max(40.0, abs(x2 - x1) * 0.5)
    return (f'<path d="M{x1} {y1} C{x1+d} {y1} {x2-d} {y2} {x2} {y2}" fill="none" stroke="{color}" '
            f'stroke-width="{width}"/>')


def grid_bg(w: int, h: int, mode: str = "dots", ox: int = 0, oy: int = 0, major: str | None = None,
            minor: str | None = None, step: int = 20) -> str:
    """Mirrors GraphEdit._draw_grid. mode: dots (C), lines2 (B: minor every step, major every 5),
    lines (A: Godot LINES, major every 10 steps = current look)."""
    minor = minor or T["grid_minor"]
    uid = f"{mode}{ox}{oy}{w}"
    if mode == "dots":
        major = major or T["border_subtle"]
        def dots(pid, size, col):
            r = "".join(f'<rect x="{cx-1}" y="{cy-1}" width="3" height="3" fill="{col}"/>'
                        for cx in (0, size) for cy in (0, size))
            return f'<pattern id="{pid}" width="{size}" height="{size}" patternUnits="userSpaceOnUse" x="{ox}" y="{oy}">{r}</pattern>'
        pat = dots(f"a{uid}", step, minor) + dots(f"b{uid}", step * 5, major)
    else:
        major = major or T["grid_major"]
        k = 5 if mode == "lines2" else 10
        pat = (f'<pattern id="a{uid}" width="{step}" height="{step}" patternUnits="userSpaceOnUse" x="{ox}" y="{oy}">'
               f'<path d="M0 0.5H{step}M0.5 0V{step}" stroke="{minor}" stroke-width="1"/></pattern>'
               f'<pattern id="b{uid}" width="{step*k}" height="{step*k}" patternUnits="userSpaceOnUse" x="{ox}" y="{oy}">'
               f'<path d="M0 0.5H{step*k}M0.5 0V{step*k}" stroke="{major}" stroke-width="1"/></pattern>')
    layers = f'<rect width="{w}" height="{h}" fill="url(#a{uid})"/><rect width="{w}" height="{h}" fill="url(#b{uid})"/>'
    return f'<svg class="abs" style="left:0;top:0" width="{w}" height="{h}"><defs>{pat}</defs>{layers}</svg>'


def speech_body(speaker: str, text: str) -> str:
    return (f'<div class="t12 sb" style="color:{T["text2"]}">{speaker}</div>'
            f'<div class="t14" style="display:-webkit-box;-webkit-line-clamp:3;-webkit-box-orient:vertical;'
            f'overflow:hidden">{text}</div>')


# ------------------------------------------------------------------------------------------------
# Strings
# ------------------------------------------------------------------------------------------------
S = {
    "en": dict(settings="Settings", help="Help", episodes="Episodes", inspector="Inspector", simulator="Simulator",
               id="ID", rename="Rename", actor="Actor", emotion="Emotion", text="Text", notes="Notes", voice="Voice",
               noclips="No clips bound.", apply="Apply", add="Add", none="None", narrator="Narrator",
               status="Validation: 0 errors, 0 warnings", entry="Episode entry point", preview="Preview",
               ep_title="Episode 1", epi="episode_01 — Episode 1", note_txt="Opening beat inside the lighthouse watch room.",
               lang="EN"),
    "ru": dict(settings="Настройки", help="Справка", episodes="Эпизоды", inspector="Инспектор", simulator="Симулятор",
               id="ID", rename="Переименовать", actor="Актор", emotion="Эмоция", text="Текст", notes="Заметки",
               voice="Озвучка", noclips="Клипы не привязаны.", apply="Применить", add="Добавить", none="Нет",
               narrator="Рассказчик", status="Проверка: ошибок 0, предупреждений 0", entry="Точка входа эпизода",
               preview="Превью", ep_title="Эпизод 1", epi="episode_01 — Эпизод 1",
               note_txt="Вступление в вахтенной комнате маяка.", lang="RU"),
}
RU_TEXT = "Вечерний туман опускается на мыс. В башне маяка слышен скрип тяжёлой двери — на пороге стоит поздний гость."
EN_TEXT = "Evening mist settles over the cape. The heavy lighthouse door creaks open for a late visitor."


# ------------------------------------------------------------------------------------------------
# Editor (spec.md §4, §7, §9)
# ------------------------------------------------------------------------------------------------
def vsep(h: int = 20) -> str:
    return f'<div style="width:1px;height:{h}px;background:{T["border_subtle"]};margin:0 6px;flex:none"></div>'


def top_bar(w: int, s: dict) -> str:
    t = T
    left = (f'<div class="tool">{ic("menu",18)}</div>{vsep()}'
            f'<div class="tool">{ic("file-plus",18)}</div><div class="tool">{ic("folder-open",18)}</div>'
            f'<div class="tool">{ic("save",18)}</div>{vsep()}'
            f'<div class="tool">{ic("undo-2",18)}</div><div class="tool disabled">{ic("redo-2",18)}</div>{vsep()}'
            f'<div class="tool">{ic("circle-check-big",18)}</div><div class="tool">{ic("play",18,t["ok"])}</div>')
    center = (f'<span class="t14 sb">Cape Lighthouse</span>'
              f'<span style="width:6px;height:6px;background:{t["warn"]};margin:0 8px"></span>'
              f'<span class="mono t12 muted">demo_story.story.json</span>')
    right = (f'<div class="tselect">{ic("languages",16,t["icon"])}<span class="mono t12">{s["lang"]}</span>'
             f'{ic("chevron-down",14,t["icon"])}</div>{vsep()}'
             f'<div class="btn ghost">{s["settings"]}</div><div class="btn ghost">{s["help"]}</div>')
    return (f'<div class="abs row" style="left:0;top:0;width:{w}px;height:44px;background:{t["raised"]};'
            f'border-bottom:1px solid {t["deep"]};padding:0 6px;justify-content:space-between">'
            f'<div class="row" style="gap:2px">{left}</div>'
            f'<div class="row abs" style="left:0;right:0;justify-content:center;pointer-events:none">{center}</div>'
            f'<div class="row" style="gap:2px">{right}</div></div>')


def left_panel(h: int, s: dict, width: int = 260) -> str:
    t = T
    tabs = "".join(f'<div class="itab{" sel" if i == 0 else ""}">{ic(n,18)}</div>'
                   for i, n in enumerate(["clapperboard", "users", "variable", "square-terminal", "triangle-alert"]))
    return (f'<div class="abs" style="left:0;top:44px;width:{width}px;height:{h}px;background:{t["surface"]}">'
            f'<div class="strip" style="padding-left:4px">{tabs}</div>'
            f'<div class="row" style="height:36px;padding:0 4px 0 12px;justify-content:space-between">'
            f'<span class="mono t11 caps">{s["episodes"]}</span><div class="tool sm">{ic("plus",16)}</div></div>'
            f'<div class="row" style="height:28px;margin:0 4px;background:{t["selected"]};border-left:2px solid {t["accent"]};'
            f'padding:0 8px 0 6px;justify-content:space-between"><span class="t14">{s["epi"]}</span>'
            f'<span class="mono t12" style="color:{t["text2_sel"]}">53</span></div>'
            f'<div class="abs col" style="left:0;bottom:0;width:{width}px;padding:12px;gap:4px;background:{t["base"]};'
            f'border-top:1px solid {t["deep"]}">'
            f'<span class="cap">ID</span><div class="input mono t12">episode_01</div>'
            f'<span class="cap" style="margin-top:8px">{"Title" if s["lang"] == "EN" else "Название"}</span>'
            f'<div class="input">{s["ep_title"]}</div>'
            f'<div class="row" style="justify-content:space-between;margin-top:12px">'
            f'<div class="btn primary">{s["apply"]}</div><div class="tool sm">{ic("trash-2",16,t["error"])}</div></div>'
            f'</div></div>')


def canvas_toolbar(s: dict) -> str:
    t = T
    return (f'<div class="abs row" style="left:8px;top:8px;height:36px;padding:0 4px;gap:2px;background:{t["raised"]};'
            f'border:1px solid {t["border_strong"]}">'
            f'<div class="tselect" style="height:28px">{ic("square-plus",16,t["icon"])}<span>{s["add"]}</span>'
            f'{ic("chevron-down",14,t["icon"])}</div>{vsep(16)}'
            f'<div class="tool sm">{ic("trash-2",16)}</div><div class="tool sm">{ic("unlink",16)}</div>'
            f'<div class="tool sm">{ic("network",16)}</div>{vsep(16)}'
            f'<div class="tool sm">{ic("hand",16)}</div><div class="tool sm">{ic("scan",16)}</div>'
            f'<div class="tool sm">{ic("zoom-out",16)}</div><span class="mono t12" style="width:44px;text-align:center">100%</span>'
            f'<div class="tool sm">{ic("zoom-in",16)}</div>{vsep(16)}'
            f'<div class="tool sm on">{ic("magnet",16)}</div><div class="tool sm">{ic("map",16)}</div></div>')


def canvas_graph(s: dict, cw: int, text: str, ox: int = 0) -> str:
    out, wires = [], []
    n1, p1 = node(40 + ox, 72, "START", "start", f'<div class="t14">{s["entry"]}</div>', in_port=None)
    n2, p2 = node(316 + ox, 72, "SPEECH", "s1_open_01", speech_body(s["narrator"], text), body_h=88, state="selected")
    n3, p3 = node(592 + ox, 72, "CHOICE", "ch_door_01", "", rows=["1. Open the heavy iron door", "2. Check the lamp first"]
                  if s["lang"] == "EN" else ["1. Открыть тяжёлую дверь", "2. Сначала проверить лампу"],
                  out_ports=["connected", "free"])
    n4, p4 = node(40 + ox, 300, "BRANCH", "br_lens_01", "", rows=["Amber lens", "else"], in_port="free")
    n5, p5 = node(316 + ox, 300, "SET_VAR", "sv_trust_01", '<div class="mono t12">keeper_trust += 1</div>')
    n6, p6 = node(592 + ox, 300, "END", "end_act_01", f'<div class="t14">{"End of scenario" if s["lang"]=="EN" else "Конец сценария"}</div>',
                  out_ports=[])
    out += [n1, n2, n3, n4, n5, n6]
    wires += [wire(p1["out0"], p2["in"], PORT_FLOW), wire(p2["out0"], p3["in"], PORT_FLOW),
              wire(p4["out0"], p5["in"], NODE["BRANCH"][0]), wire(p5["out0"], p6["in"], PORT_FLOW),
              wire(p3["out0"], (p3["out0"][0] + 60, p3["out0"][1] + 160), NODE["CHOICE"][0])]
    return (f'<svg class="abs" style="left:0;top:0" width="{cw+200}" height="900">{"".join(wires)}</svg>' + "".join(out))


def inspector(x: int, w: int, h: int, s: dict, lang: str) -> str:
    t = T
    ru_n, en_n = (107, 93)
    body = (
        f'<div class="row" style="gap:8px;margin-bottom:12px"><span class="chip" style="color:{NODE["SPEECH"][0]};'
        f'border-color:{NODE["SPEECH"][0]}">SPEECH</span><span class="mono t12 muted">s1_open_01</span></div>'
        f'<span class="cap">{s["id"]}</span>'
        f'<div class="row" style="gap:8px;margin:4px 0 12px"><div class="input mono t12" style="flex:1">s1_open_01</div>'
        f'<div class="btn secondary">{s["rename"]}</div></div>'
        f'<div class="row" style="gap:8px;margin-bottom:12px">'
        f'<div class="col" style="flex:1;gap:4px"><span class="cap">{s["actor"]}</span>'
        f'<div class="input select"><span>{s["narrator"]}</span><span class="chev">{ic("chevron-down",16)}</span></div></div>'
        f'<div class="col" style="flex:1;gap:4px"><span class="cap">{s["emotion"]}</span>'
        f'<div class="input select"><span>{s["none"]}</span><span class="chev">{ic("chevron-down",16)}</span></div></div></div>'
        f'<div class="row" style="justify-content:space-between"><span class="cap">{s["text"]} · RU</span>'
        f'<span class="mono t11" style="color:{t["ok"]}">{ru_n} / 200</span></div>'
        f'<div class="input area" style="height:92px;margin:4px 0 12px">{RU_TEXT}</div>'
        f'<div class="row" style="justify-content:space-between"><span class="row" style="gap:8px"><span class="cap">{s["text"]} · EN</span>'
        f'<span class="chip" style="height:16px;font-size:10px;color:{t["accent"]};border-color:{t["accent"]}">{s["preview"]}</span></span>'
        f'<span class="mono t11" style="color:{t["ok"]}">{en_n} / 200</span></div>'
        f'<div class="input area" style="height:92px;margin:4px 0 12px">{EN_TEXT}</div>'
        f'<span class="cap">{s["notes"]}</span>'
        f'<div class="input area" style="height:52px;margin:4px 0 12px">{s["note_txt"]}</div>'
        f'<span class="cap">{s["voice"]}</span><span class="t14 muted" style="margin-top:4px">{s["noclips"]}</span>'
    )
    return (f'<div class="abs" style="left:{x}px;top:44px;width:{w}px;height:{h}px;background:{t["surface"]}">'
            f'<div class="strip" style="padding-left:4px"><div class="tab sel">{s["inspector"]}</div>'
            f'<div class="tab">{s["simulator"]}</div></div>'
            f'<div class="col" style="padding:12px 16px 12px 12px">{body}</div>'
            f'<div class="sbar" style="right:0;top:48px;height:{h-56}px"><i style="top:0;height:{int((h-56)*0.8)}px"></i></div>'
            f'</div>')


def status_bar(w: int, h: int, s: dict) -> str:
    t = T
    items = (f'<span class="row" style="gap:4px">{ic("circle-x",14,t["text2"])}0</span>'
             f'<span class="row" style="gap:4px">{ic("triangle-alert",14,t["text2"])}0</span>'
             f'<span class="row" style="gap:4px">{ic("plug",14,t["text2"])}MCP off</span><span>v0.4.0</span>')
    return (f'<div class="abs row" style="left:0;top:{h-28}px;width:{w}px;height:28px;background:{t["raised"]};'
            f'border-top:1px solid {t["deep"]};padding:0 12px;justify-content:space-between">'
            f'<span class="t12 muted">{s["status"]}</span>'
            f'<span class="row mono t12 muted" style="gap:16px">{items}</span></div>')


def editor(w: int, h: int, lang: str = "en", annotate: bool = False, overlay: str = "") -> str:
    s = S[lang]
    t = T
    lw, rw = (260, 360) if w >= 1440 else (232, 320)
    cx, cw = lw + 1, w - lw - rw - 2
    ch = h - 44 - 28
    text = EN_TEXT if lang == "en" else RU_TEXT
    canvas = (f'<div class="abs" style="left:{cx}px;top:44px;width:{cw}px;height:{ch}px;background:{t["deep"]};overflow:hidden">'
              f'{grid_bg(cw, ch, "dots", 0, 0)}{canvas_graph(s, cw, text)}{canvas_toolbar(s)}'
              f'<div class="hbar" style="left:0;bottom:0;width:{cw-8}px"><i style="left:40px;width:{int(cw*0.55)}px"></i></div>'
              f'<div class="sbar" style="right:0;top:0;height:{ch-8}px"><i style="top:24px;height:{int(ch*0.6)}px"></i></div>'
              f'</div>')
    seams = (f'<div class="abs" style="left:{lw}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>'
             f'<div class="abs" style="left:{w-rw-1}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>')
    html = (f'<div class="abs" style="left:0;top:0;width:{w}px;height:{h}px;background:{t["base"]}">'
            f'{top_bar(w, s)}{left_panel(ch, s, lw)}{canvas}{inspector(w-rw, rw, ch, s, lang)}{seams}{status_bar(w, h, s)}'
            f'</div>')
    if annotate:
        def tag(x, y, txt):
            return (f'<div class="abs anno" style="left:{x}px;top:{y}px;background:{t["deep"]};border:1px solid {t["mcp"]};'
                    f'padding:2px 6px">{txt}</div>')
        html += (tag(560, 10, "L4 RAISED #272723 · chrome: top bar") +
                 tag(70, 54, "L4 RAISED · panel header strip") +
                 tag(40, 200, "L3 SURFACE #1E1E1B · panel") +
                 tag(cx + 300, 560, "L1 DEEP #11110F · work field (canvas)") +
                 tag(cx + 24, 52, "L4 RAISED · floating toolbar") +
                 tag(w - rw + 120, 54, "L4 RAISED · tab strip") +
                 tag(w - rw + 160, 168, "L1 DEEP · input well") +
                 tag(w - rw + 40, 760, "L3 SURFACE · panel body") +
                 tag(40, 832, "L2 BASE #161614 · inset / footer") +
                 tag(cx + 316, 52 + 72 + 40, "L5 SELECTED #34342F · state only") +
                 tag(560, h - 24, "L4 RAISED · status bar"))
    return html + overlay


# ------------------------------------------------------------------------------------------------
# Dialogs (spec.md §10, §11)
# ------------------------------------------------------------------------------------------------
def window(x: int, y: int, w: int, title: str, body: str, footer: str) -> str:
    t = T
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;background:{t["surface"]};'
            f'border:1px solid {t["border_strong"]}">'
            f'<div class="row" style="height:40px;background:{t["raised"]};border-bottom:1px solid {t["deep"]};'
            f'justify-content:center;position:relative"><span class="t14 sb">{title}</span>'
            f'<div class="tool sm" style="position:absolute;right:6px;top:6px">{ic("x",16)}</div></div>'
            f'{body}'
            f'<div class="row" style="min-height:56px;padding:12px 24px;background:{t["base"]};border-top:1px solid {t["deep"]};'
            f'justify-content:space-between;gap:16px">{footer}</div></div>')


def settings_dialog(lang: str = "en", focus_row: int = -1) -> tuple[str, int]:
    t = T
    ru = lang == "ru"
    L = (lambda en, r: r if ru else en)

    def row(i, title, hint, control, hint_html=None):
        hint_el = hint_html or (f'<span class="t12 muted">{hint}</span>' if hint else "")
        return (f'<div class="row" style="min-height:56px;padding:10px 0;gap:24px;border-top:1px solid {t["border_subtle"]}">'
                f'<div class="col" style="flex:1"><span class="t14">{title}</span>{hint_el}</div>'
                f'<div class="row" style="width:240px;justify-content:flex-end;gap:12px">{control.replace("FOCUS", " focus" if i == focus_row else "")}</div></div>')

    def section(title, rows):
        return (f'<div style="margin-top:24px"><div class="row" style="height:32px;align-items:flex-end;padding-bottom:8px">'
                f'<span class="t16 sb">{title}</span></div>{rows}</div>')

    def sel(v):
        return f'<div class="input select" style="width:240px"><span>{v}</span><span class="chev">{ic("chevron-down",16)}</span></div>'

    def spin(v):
        return (f'<div class="input" style="width:120px;justify-content:flex-end;padding-right:2px">'
                f'<span class="mono t12">{v}</span><span class="col" style="margin-left:6px;color:{t["icon"]}">'
                f'<span style="transform:rotate(180deg)">{ic("chevron-down",12)}</span>{ic("chevron-down",12)}</span></div>')

    def tog(on, label=None):
        lab = label if label is not None else (L("On", "Вкл") if on else L("Off", "Выкл"))
        return ((f'<span class="mono t12" style="color:{t["text"] if on else t["text2"]}">{lab}</span>' if lab else "")
                + f'<div class="toggle{" on" if on else ""}FOCUS"></div>')

    general = (row(0, L("Interface language", "Язык интерфейса"),
                   L("Menus, buttons and messages. Scenario text is not affected.",
                     "Меню, кнопки и сообщения. Текст сценария не меняется."), sel("English" if not ru else "Русский"))
               + row(1, L("Interface scale", "Масштаб интерфейса"), L("Auto follows the display scale.", "«Авто» берёт масштаб экрана."),
                     sel(L("Auto (100%)", "Авто (100%)")))
               + row(2, L("On startup", "При запуске"), "", sel(L("Reopen last project", "Открыть последний проект"))))
    canvas = (row(3, L("Snap step", "Шаг привязки"), L("Grid snapping is toggled on the canvas toolbar.",
                                                      "Привязка к сетке включается на панели холста."), spin("20 px"))
              + row(4, L("Show minimap on wide canvases", "Мини-карта на широком холсте"),
                    L("Auto-hidden when the canvas is under 900 px wide.", "Скрывается, если холст уже 900 px."), tog(True)))
    mcp_hint = (f'<span class="row t12 muted" style="gap:6px">{ic("plug",12,t["text2"])}'
                f'{L("Off", "Выключен")}</span>')
    mcp = (row(5, L("Local MCP server", "Локальный MCP-сервер"), "", tog(False, ""), mcp_hint)
           + row(6, L("Port", "Порт"), L("Used the next time the server starts.", "Применяется при следующем запуске сервера."),
                 spin("18765"))
           + row(7, L("Start on launch", "Запускать при старте"), L("Listens on 127.0.0.1 only.", "Слушает только 127.0.0.1."),
                 tog(False)))
    body = (f'<div style="padding:0 24px 24px">{section(L("General", "Общие"), general)}'
            f'{section(L("Canvas", "Холст"), canvas)}{section("MCP", mcp)}</div>')
    footer = (f'<span class="row" style="gap:8px"><span class="t12 muted">{L("Saved automatically to", "Сохраняется автоматически в")} '
              f'<span class="mono">user://settings.cfg</span></span>'
              f'<span class="btn link t12">{L("Open folder", "Открыть папку")}{ic("external-link",12)}</span></span>'
              f'<div class="btn primary" style="min-width:88px">{L("Close", "Закрыть")}</div>')
    return window(400, 96, 640, L("Settings", "Настройки"), body, footer), 640


def about_dialog() -> str:
    t = T
    meta = [("Version", '<span class="mono t12">0.4.0</span>'),
            ("Engine", '<span class="mono t12">Godot 4.7.2</span>'),
            ("Platform", '<span class="mono t12">Linux · GL Compatibility</span>'),
            ("License", '<span class="t12">MIT</span>'),
            ("Fonts", '<span class="t12">IBM Plex, Archivo Black · SIL OFL 1.1</span>'),
            ("Icons", '<span class="t12">Lucide · ISC</span>'),
            ("Source", f'<span class="btn link t12" style="padding:0">github.com/Castbolt/eva-creator{ic("external-link",12)}</span>')]
    rows = "".join(f'<div class="row" style="height:32px;padding:0 12px;{"border-top:1px solid "+t["border_subtle"] if i else ""}">'
                   f'<span class="t12 muted" style="width:96px">{k}</span>{v}</div>' for i, (k, v) in enumerate(meta))
    body = (f'<div style="padding:24px">'
            f'<div class="row" style="gap:20px;align-items:flex-start">{img(APP_MASTER, 64)}'
            f'<div class="col" style="gap:4px;padding-top:4px"><span class="t20 sb">Eva Creator</span>'
            f'<span class="t14 muted">Visual scenario editor for branching visual novels.</span></div></div>'
            f'<div style="margin-top:20px;background:{t["base"]};border:1px solid {t["border_subtle"]}">{rows}</div></div>')
    footer = (f'<div class="row" style="gap:10px">{img(CASTBOLT_MARK, 24)}<div class="col">'
              f'<span style="font-family:Archivo;font-size:14px;line-height:16px;letter-spacing:.02em">CASTBOLT</span>'
              f'<span class="mono t11 muted caps">Games &amp; dev tools</span></div></div>'
              f'<div class="row" style="gap:8px"><div class="btn secondary">{ic("copy",16,t["icon"])}Copy version info</div>'
              f'<div class="btn primary focus" style="min-width:88px">Close</div></div>')
    return window(480, 230, 480, "About Eva Creator", body, footer)


# ------------------------------------------------------------------------------------------------
# Launcher 960x640 (spec.md §12)
# ------------------------------------------------------------------------------------------------
def launcher(state: str = "update") -> str:
    t = T
    upd = state == "update"
    header = (f'<div class="row" style="height:64px;padding:0 16px 0 24px;background:{t["raised"]};'
              f'border-bottom:1px solid {t["deep"]};justify-content:space-between">'
              f'<div class="row" style="gap:12px">{img(APP_SMALL, 32)}<div class="col"><span class="t16 sb">Eva Creator</span>'
              f'<span class="mono t11 muted">Launcher 1.2.0</span></div></div>'
              f'<div class="row" style="gap:16px"><div class="row" style="gap:8px">{img(CASTBOLT_MARK, 18)}'
              f'<span style="font-family:Archivo;font-size:12px;letter-spacing:.02em">CASTBOLT</span></div>{vsep(20)}'
              f'<div class="tool">{ic("refresh-cw",18)}</div></div></div>')
    tag = (f'<span class="chip" style="color:{t["accent"]};border-color:{t["accent"]};gap:6px">{ic("download",12,t["accent"])}Update available</span>'
           if upd else f'<span class="chip" style="color:{t["ok"]};border-color:{t["ok"]};gap:6px">{ic("check",12,t["ok"])}Up to date</span>')
    inst = "v0.3.1" if upd else "v0.4.0"
    rows = [("Installed", f'<span class="mono t14">{inst}</span><span class="t12 muted" style="margin-left:12px">'
                          f'{"quick update (PCK)" if upd else "full build"}</span>', ""),
            ("Latest", '<span class="mono t14">v0.4.0</span><span class="t12 muted" style="margin-left:12px">stable</span>', tag),
            ("Channel", f'<span class="row" style="gap:8px"><div class="check"></div><span class="t14">Include dev builds</span></span>', "")]
    table = "".join(f'<div class="row" style="height:40px;padding:0 16px;{"border-top:1px solid "+t["border_subtle"] if i else ""}">'
                    f'<span class="t12 muted" style="width:96px">{k}</span><span class="row" style="flex:1">{v}</span>{g}</div>'
                    for i, (k, v, g) in enumerate(rows))
    notice = (f'<div class="row" style="height:40px;padding:0 8px 0 13px;background:{t["surface"]};'
              f'border:1px solid {t["border_subtle"]};border-left:3px solid {t["info"]};gap:10px">'
              f'{ic("info",16,t["info"])}<span class="t14" style="flex:1">Launcher 1.3.0 is available '
              f'<span class="muted">(you have 1.2.0)</span></span>'
              f'<span class="btn ghost t14" style="color:{t["accent"]}">Release page{ic("external-link",14,t["accent"])}</span></div>') if upd else ""
    notes = ["Castbolt Product UI System v2 (warm graphite, Oxidized Copper / Deep Patina)",
             "Bundled SIL OFL 1.1 fonts: IBM Plex Sans, IBM Plex Mono Medium, Archivo Black",
             "7 industrial node cards with 3 px category stripe and 16×16 square marker",
             "Separate Interface language (EN/RU) and per-project Scenario language"]
    notes_html = "".join(f'<div class="row t14" style="gap:10px;align-items:flex-start"><span style="width:4px;height:4px;'
                         f'background:{t["text2"]};margin-top:8px;flex:none"></span><span>{n}</span></div>' for n in notes)
    body = (f'<div class="col" style="padding:20px 24px;gap:16px">'
            f'<div style="background:{t["base"]};border:1px solid {t["border_subtle"]}">{table}</div>{notice}'
            f'<div class="col" style="gap:8px"><div class="row" style="gap:8px"><span class="lbl">What\'s new</span>'
            f'<span class="mono t11">v0.4.0</span></div>'
            f'<div class="col" style="background:{t["base"]};border:1px solid {t["border_subtle"]};padding:12px 16px;gap:4px">{notes_html}</div>'
            f'</div></div>')
    if upd:
        btns = (f'<div class="btn primary focus">{ic("download",16)}Update to v0.4.0</div>'
                f'<div class="btn secondary">{ic("play",16,t["icon"])}Launch v0.3.1</div>')
    else:
        btns = (f'<div class="btn primary focus">{ic("play",16)}Launch v0.4.0</div>'
                f'<div class="btn ghost">{ic("history",16,t["icon"])}Roll back to v0.3.1</div>')
    footer = (f'<div class="abs row" style="left:0;bottom:0;width:960px;height:64px;padding:0 24px;background:{t["raised"]};'
              f'border-top:1px solid {t["deep"]};justify-content:space-between"><div class="row" style="gap:8px">{btns}</div>'
              f'<div class="row" style="gap:20px"><span class="row" style="gap:8px"><div class="check on">{ic("check",12,t["text"],3)}</div>'
              f'<span class="t14">Close after launch</span></span><span class="row" style="gap:8px"><div class="check"></div>'
              f'<span class="t14">App menu shortcut</span></span></div></div>')
    return (f'<div class="abs" style="left:0;top:0;width:960px;height:640px;background:{t["surface"]}">'
            f'{header}{body}{footer}</div>')


# ------------------------------------------------------------------------------------------------
# Sheets
# ------------------------------------------------------------------------------------------------
def component_sheet() -> str:
    t = T
    cols = ["DEFAULT", "HOVER", "PRESSED / OPEN", "FOCUS (KEYBOARD)", "DISABLED", "ON / SELECTED / ERROR"]
    cw = 190

    def r(label, sub, cells, h=56):
        cells = cells + [""] * (6 - len(cells))
        return (f'<div class="row" style="height:{h}px;align-items:flex-start;padding-top:12px;border-top:1px solid {t["border_subtle"]}">'
                f'<div class="col" style="width:190px;flex:none"><span class="t14 sb">{label}</span><span class="note">{sub}</span></div>'
                + "".join(f'<div style="width:{cw}px;flex:none;position:relative">{c}</div>' for c in cells) + "</div>")

    def b(kind, txt, st="", icon=None, ic_col=None):
        f = " focus" if st == "focus" else ""
        cls = st if st in ("hover", "pressed", "disabled") else ""
        i = ic(icon, 16, ic_col or ("currentColor")) if icon else ""
        return f'<div class="btn {kind} {cls}{f}">{i}{txt}</div>'

    dash = '<span class="note">—</span>'
    rows = []
    rows.append(r("Primary", "PrimaryButton · 32 h", [b("primary", "Launch", s) for s in ["", "hover", "pressed", "focus", "disabled"]] + [dash]))
    rows.append(r("Secondary", "Button (default)", [b("secondary", "Update", s) for s in ["", "hover", "pressed", "focus", "disabled"]] + [dash]))
    rows.append(r("Ghost", "GhostButton", [b("ghost", "Cancel", s) for s in ["", "hover", "pressed", "focus", "disabled"]] + [dash]))
    rows.append(r("Destructive", "DestructiveButton", [b("destructive", "Delete", s, "trash-2", t["error"] if s != "disabled" else t["icon_dis"])
                                                     for s in ["", "hover", "pressed", "focus", "disabled"]] + [dash]))

    def tool(st, sm=False):
        f = " focus" if st == "focus" else ""
        cls = st if st in ("hover", "pressed", "disabled", "on") else ""
        return f'<div class="tool {"sm" if sm else ""} {cls}{f}">{ic("magnet", 16 if sm else 18)}</div>'
    rows.append(r("Toolbar button", "ToolButton 32 · Canvas 28",
                  [f'<div class="row" style="gap:16px">{tool(s)}{tool(s, True)}</div>' for s in ["", "hover", "pressed", "focus", "disabled", "on"]]))

    def inp(st, txt="episode_01"):
        f = " focus" if st == "focus" else ""
        cls = {"hover": "hover", "focus": "focused", "disabled": "disabled", "readonly": "readonly", "err": "err"}.get(st, "")
        caret = f'<span style="width:1px;height:16px;background:{t["text"]};margin-left:-7px"></span>' if st == "focus" else ""
        return f'<div class="input {cls}" style="width:168px">{txt}{caret}</div>'
    rows.append(r("Input", "LineEdit / TextEdit / SpinBox", [inp(""), inp("hover"),
                  inp("readonly", "s1_open_01") + '<div class="note" style="margin-top:4px">read-only</div>',
                  inp("focus"), inp("disabled"),
                  inp("err", "") + f'<div class="row note" style="gap:4px;margin-top:4px;color:{t["error"]}">{ic("circle-x",12,t["error"])}'
                  f'<span style="color:{t["text"]}">ID is required</span></div>'], h=76))

    def sel(st, txt="Narrator"):
        cls = {"hover": "hover", "pressed": "focused", "disabled": "disabled"}.get(st, "")
        f = " focus" if st == "focus" else ""
        return (f'<div class="input select {cls}{f}" style="width:168px"><span>{txt}</span>'
                f'<span class="chev" style="color:{t["icon_dis"] if st=="disabled" else t["icon"]}">{ic("chevron-down",16)}</span></div>')
    popup = (f'<div class="popup" style="left:0;top:36px;width:168px"><div class="it">{ic("check",16,t["accent"])}Narrator</div>'
             f'<div class="it h"><span style="width:16px"></span>Keeper</div><div class="it"><span style="width:16px"></span>Visitor</div></div>')
    tsel = (f'<div class="tselect">{ic("languages",16,t["icon"])}<span class="mono t12">EN</span>{ic("chevron-down",14,t["icon"])}</div>'
            f'<div class="note" style="margin-top:4px">ToolbarSelect (on raised)</div>')
    rows.append(r("Select", "OptionButton = field look", [sel(""), sel("hover"), sel("pressed") + popup, sel("focus"), sel("disabled"), tsel], h=150))

    def tog(st, on):
        f = " focus" if st == "focus" else ""
        cls = st if st in ("hover", "disabled") else ""
        lab = "On" if on else "Off"
        col = t["text"] if on and st != "disabled" else (t["faint"] if st == "disabled" else t["text2"])
        return (f'<div class="row" style="gap:12px"><span class="mono t12" style="color:{col};width:24px">{lab}</span>'
                f'<div class="toggle {"on" if on else ""} {cls}{f}"></div></div>')
    rows.append(r("Toggle · off", "CheckButton 36×20 · flat off", [tog("", False), tog("hover", False), dash, tog("focus", False), tog("disabled", False), dash]))
    rows.append(r("Toggle · on", "knob right + fill + border", [tog("", True), tog("hover", True), dash, tog("focus", True), tog("disabled", True), dash]))

    def chk(st, on):
        f = " focus" if st == "focus" else ""
        cls = st if st in ("hover", "disabled") else ""
        glyph = ic("check", 12, t["icon_dis"] if st == "disabled" else t["text"], 3) if on else ""
        col = t["faint"] if st == "disabled" else t["text"]
        return (f'<div class="row" style="gap:8px"><div class="check {"on" if on else ""} {cls}{f}">{glyph}</div>'
                f'<span style="color:{col}">Close after launch</span></div>')
    rows.append(r("Checkbox", "16×16 · label is the hit area", [chk("", False), chk("hover", False), chk("", True), chk("focus", False),
                                                                 chk("disabled", True), chk("hover", True)]))

    def tab(st):
        cls = {"hover": "hover", "sel": "sel"}.get(st, "")
        f = " focus" if st == "focus" else ""
        col = f' style="color:{t["faint"]}"' if st == "disabled" else ""
        return f'<div class="strip" style="display:inline-flex;border:0"><div class="tab {cls}{f}"{col}>Simulator</div></div>'
    itabs = (f'<div class="strip" style="display:inline-flex;border:0"><div class="itab sel">{ic("clapperboard",18)}</div>'
             f'<div class="itab hover">{ic("users",18)}</div><div class="itab">{ic("variable",18)}</div></div>')
    rows.append(r("Tab", "TabBar on raised strip · 40 h", [tab(""), tab("hover"), tab("sel"), tab("focus"), tab("disabled"), itabs], h=64))

    def sb(st):
        cls = {"hover": "hover", "pressed": "drag"}.get(st, "")
        return (f'<div style="position:relative;height:40px;width:120px;background:{t["surface"]}">'
                f'<div class="sbar {cls}" style="right:0;top:0;height:40px"><i style="top:6px;height:24px"></i></div>'
                f'<div class="hbar {cls}" style="left:0;bottom:0;width:104px"><i style="left:10px;width:50px"></i></div></div>')
    rows.append(r("Scrollbar", "8 px hit · 4 px grabber · no track", [sb(""), sb("hover"), sb("pressed"), dash, dash, dash], h=64))

    head = (f'<div class="row" style="height:24px"><div style="width:190px"></div>'
            + "".join(f'<div class="lbl" style="width:{cw}px">{c}</div>' for c in cols) + "</div>")

    def spec_line(size, lh, fam, weight, role, en, ru, color=None, caps=False):
        style = (f"font-family:{fam};font-weight:{weight};font-size:{size}px;line-height:{lh}px;"
                 f"{'text-transform:uppercase;letter-spacing:.06em;' if caps else ''}color:{color or t['text']}")
        return (f'<div class="row" style="height:{max(lh, 20)+12}px;border-top:1px solid {t["border_subtle"]}">'
                f'<span class="mono t11 muted" style="width:260px">{size}/{lh} · {role}</span>'
                f'<span style="{style};width:520px;white-space:nowrap;overflow:hidden">{en}</span>'
                f'<span style="{style};width:500px;white-space:nowrap;overflow:hidden">{ru}</span></div>')
    type_rows = "".join([
        spec_line(20, 28, "Plex", 600, "Title · Sans SemiBold", "Eva Creator", "О программе Eva Creator"),
        spec_line(16, 24, "Plex", 600, "Section · Sans SemiBold", "General", "Общие"),
        spec_line(14, 20, "Plex", 400, "Body / value · Sans", "Interface language", "Язык интерфейса"),
        spec_line(12, 16, "Plex", 400, "Label / hint · Sans", "Menus, buttons and messages.", "Меню, кнопки и сообщения.", t["text2"]),
        spec_line(12, 16, "PlexMono", 500, "Data · Mono Medium", "s1_open_01 · v0.4.0 · 107 / 200", "s1_open_01 · v0.4.0 · 107 / 200"),
        spec_line(11, 16, "PlexMono", 500, "Header caps · Mono", "Episodes · Speech", "Эпизоды · Реплика", None, True),
    ])
    return (f'<div class="sheet" style="width:1440px;height:1260px"><h1>Component Sheet · Eva Creator 0.4.x · pass 2</h1>'
            f'<div class="sub">Shown on panel surface #1E1E1B. Spacing step 4 px. Radius 2 px on buttons and fields, 0 px elsewhere. '
            f'Focus ring 2 px Oxidized Copper #709B91, offset 2 px. Palette unchanged.</div>'
            f'<div style="background:{t["surface"]};padding:8px 24px 16px;border:1px solid {t["border_subtle"]}">{head}{"".join(rows)}</div>'
            f'<div class="lbl" style="margin:24px 0 8px">Type scale · EN / RU · IBM Plex Sans + IBM Plex Mono Medium</div>'
            f'<div style="background:{t["surface"]};padding:0 24px;border:1px solid {t["border_subtle"]}">{type_rows}</div></div>')


def node_ports_sheet() -> str:
    t = T
    AX, AY = 200, 110  # anatomy origin (2x)
    n, pp = node(0, 0, "SPEECH", "s1_open_01", speech_body("Narrator", "Evening mist settles."), body_h=56)
    anat = f'<div class="abs" style="left:{AX}px;top:{AY}px;width:228px;height:100px;transform:scale(2);transform-origin:0 0">{n}</div>'

    def dim_h(x, y, w, txt):
        return (f'<div class="dim" style="left:{x}px;top:{y}px;width:{w}px;height:6px;border-width:0 1px 1px 1px"></div>'
                f'<div class="abs anno" style="left:{x}px;top:{y+8}px;width:{max(w,60)}px;text-align:center">{txt}</div>')

    def dim_v(x, y, h, txt, left=False):
        lab_x = x - 186 if left else x + 12
        return (f'<div class="dim" style="left:{x}px;top:{y}px;width:6px;height:{h}px;border-width:1px {"0 1px 1px" if left else "1px 1px 0"}"></div>'
                f'<div class="abs anno" style="left:{lab_x}px;top:{y+h/2-7}px;width:180px;{"text-align:right" if left else ""}">{txt}</div>')
    bot = AY + 2 * (HDR_H + 1 + 56)
    annos = (dim_h(AX, bot + 6, 456, "228 (CARD_WIDTH, unchanged)") +
             dim_v(AX + 466, AY, 6, "3 stripe (category)") + dim_v(AX + 466, AY + 6, 58, "29 header row") +
             dim_v(AX + 466, AY + 64, 2, "1 seam #11110F") + dim_v(AX + 466, AY + 66, 112, "body: pad 8/12/10, auto h") +
             dim_v(AX - 12, AY + 22, 32, "marker 16×16, glyph 12", True) + dim_v(AX - 12, AY + 82, 32, "speaker 12/16 SemiBold", True) +
             dim_v(AX - 12, AY + 114, 40, "text 14/20, ≤ 3 lines", True))
    legend = [
        ("Header", "surface_raised #272723 (selected: #34342F). 3 px category stripe on top. 1 px seam #11110F under it."),
        ("Marker", "16×16, 0 radius, category colour, glyph 12 px #161614. Never used as a port."),
        ("Type / ID", "IBM Plex Mono Medium 11. Type: caps, +0.06 em, text_primary. ID: text_secondary #99978E (selected: #AAA89F), ellipsis."),
        ("Body", "surface #1E1E1B, pad 8 top / 12 sides / 10 bottom. Speaker 12 SemiBold secondary; text 14/20."),
        ("Border", "1 px border_subtle; selected 2 px accent; sim 2 px #E0A444 + LIVE tag; MCP 2 px #6CC4BC + MCP tag."),
        ("Port", "8×8 square centred on the card edge (port_h_offset 0). Input always steel #7494AD; output = flow / Choice / Branch colour."),
        ("Wire", "2.0 px, antialiased, curvature 0.5 (unchanged), rim colour = canvas #11110F, ends in the port centre."),
        ("Hit area", "GraphEdit hotzone: 12 px inside + 16 px outside = 28 px wide × slot row height (≥ 24 px)."),
    ]
    leg = "".join(f'<div class="row" style="align-items:flex-start;gap:12px;height:22px"><span class="lbl" style="width:80px;flex:none">{k}</span>'
                  f'<span class="note" style="color:{t["text"]}">{v}</span></div>' for k, v in legend)
    states = [("free", "FREE", "outline 1 px, canvas fill", "free"), ("connected", "CONNECTED", "solid fill", "connected"),
              ("hover", "HOVER", "+ 1 px ivory ring, gap 2", "hover"), ("drag", "DRAG SOURCE / VALID TARGET", "ring + wire snaps", "hover"),
              ("invalid", "INCOMPATIBLE", "error outline + ×, no snap", "invalid"), ("hit", "HIT AREA (debug)", "28 × row height", "free")]
    cells = []
    for i, (key, cap, sub, st) in enumerate(states):
        x0 = 40 + i * 228
        inner = (f'<div class="abs" style="left:0;top:0;width:52px;height:40px;background:{t["deep"]}"></div>'
                 f'<div class="abs" style="left:0;top:4px;width:26px;height:32px;background:{t["surface"]};'
                 f'border-right:1px solid {t["border_subtle"]}"></div>')
        inner += port(26, 20, NODE["CHOICE"][0], st)
        if key == "drag":
            inner += f'<svg class="abs" style="left:0;top:0" width="52" height="40">{wire((26, 20), (60, 30), NODE["CHOICE"][0])}</svg>'
        if key == "hit":
            inner += f'<div class="abs" style="left:14px;top:8px;width:28px;height:24px;border:1px dashed {t["mcp"]}"></div>'
        cells.append(f'<div class="abs" style="left:{x0}px;top:600px;width:208px;height:160px;overflow:hidden;'
                     f'border:1px solid {t["border_subtle"]}"><div class="abs" style="left:0;top:0;width:52px;height:40px;'
                     f'transform:scale(4);transform-origin:0 0">{inner}</div>'
                     f'<div class="abs" style="left:150px;top:112px;width:52px;height:40px;outline:1px solid {t["border_subtle"]}">{inner}</div>'
                     f'<div class="abs anno" style="left:150px;top:96px">1:1</div></div>'
                     f'<div class="abs lbl" style="left:{x0}px;top:768px;width:208px;color:{t["text"]}">{cap}</div>'
                     f'<div class="abs note" style="left:{x0}px;top:784px;width:208px">{sub}</div>')
    types = []
    samples = {"START": "Episode entry point", "SET_VAR": "keeper_trust += 1",
               "COMMAND": "play_sfx (wait)", "END": "End of scenario"}
    x = 40
    for k in ["START", "SPEECH", "CHOICE", "BRANCH", "SET_VAR", "COMMAND", "END"]:
        if k in ("CHOICE", "BRANCH"):
            h_, _ = node(x, 850, k, k.lower()[:2] + "_01", "", rows=["1. Open the door"] if k == "CHOICE" else ["Amber lens", "else"],
                         out_ports=["connected"] if k == "CHOICE" else ["connected", "free"])
        elif k == "SPEECH":
            h_, _ = node(x, 850, k, "s1_intro_01", speech_body("Narrator", "Evening mist."), body_h=56)
        else:
            body = f'<div class="{"mono t12" if k == "SET_VAR" else "t14"}">{samples[k]}</div>'
            h_, _ = node(x, 850, k, k.lower() + "_01", body, in_port=None if k == "START" else "connected",
                         out_ports=[] if k == "END" else None)
        types.append(f'<div class="abs" style="left:0;top:0;transform:scale(.8);transform-origin:{x}px 850px">{h_}</div>')
        x += 196
    st_nodes = []
    for i, (st, cap) in enumerate([("", "NORMAL"), ("selected", "SELECTED"), ("sim", "SIM_ACTIVE"), ("mcp", "MCP PULSE")]):
        nx, ny = 880 + (i % 2) * 270, 120 + (i // 2) * 150
        h_, _ = node(nx, ny, "SPEECH", "s1_open_01", speech_body("Narrator", "Evening mist settles."), body_h=56, state=st)
        st_nodes.append(h_ + f'<div class="abs lbl" style="left:{nx}px;top:{ny-20}px">{cap}</div>')
    return (f'<div class="sheet abs" style="left:0;top:0;width:1440px;height:1000px">'
            f'<h1>Node anatomy and square ports</h1><div class="sub">Canvas #11110F. Sizes at 100 % zoom. Category colours, stripe and marker '
            f'unchanged; ports, ID weight, seam and wire weight change.</div></div>'
            f'<div class="abs lbl" style="left:{AX}px;top:90px">ANATOMY ×2</div>{anat}{annos}'
            f'<div class="abs" style="left:40px;top:360px;width:800px">{leg}</div>'
            f'<div class="abs" style="left:860px;top:80px;width:540px;height:400px;background:{t["deep"]};border:1px solid {t["border_subtle"]}"></div>'
            + "".join(st_nodes) +
            f'<div class="abs lbl" style="left:40px;top:576px">PORT STATES (Choice output shown) · ×4 + 1:1</div>{"".join(cells)}'
            f'<div class="abs lbl" style="left:40px;top:826px">ALL SEVEN TYPES (80 %)</div>{"".join(types)}')


def grid_sheet() -> str:
    t = T
    variants = [("A · CURRENT", "Lines. Minor every 20 px (#1C1C19, ~invisible), major every 200 px (#252521). "
                 "Reads as a coarse 200 px lattice.", "lines", None),
                ("B · TWO-LEVEL LINES", "Lines every 20 px #1C1C19 + every 100 px #252521. Needs a custom _draw "
                 "(Godot draws majors only every 10 steps).", "lines2", None),
                ("C · DOTS (RECOMMENDED)", "GraphEdit.grid_pattern = DOTS. 3×3 dots every 20 px #1C1C19, major every 100 px "
                 "#33332E. Built-in; minor dots fade below 40 % zoom.", "dots", None)]
    out = []
    for i, (title, note, mode, maj) in enumerate(variants):
        x0 = 40 + i * 464
        w, h = 440, 380
        n1, p1 = node(24, 40, "SPEECH", "s1_open_01", speech_body("Narrator", "Evening mist settles over the cape."), body_h=72)
        n2, p2 = node(188, 220, "CHOICE", "ch_door_01", "", rows=["1. Open the door", "2. Check the lamp"], out_ports=["free", "free"])
        g = grid_bg(w, h, mode, 0, 0) if mode != "lines" else grid_bg(w, h, "lines", 0, 0)
        wires = ""
        out.append(f'<div class="abs" style="left:{x0}px;top:120px;width:{w}px;height:{h}px;background:{t["deep"]};overflow:hidden;'
                   f'border:1px solid {t["border_subtle"]}">{g}{wires}{n1}{n2}</div>'
                   f'<div class="abs lbl" style="left:{x0}px;top:98px;color:{t["text"]}">{title}</div>'
                   f'<div class="abs note" style="left:{x0}px;top:512px;width:{w}px">{note}</div>')
    return (f'<div class="sheet abs" style="left:0;top:0;width:1440px;height:600px"><h1>Canvas grid · three options</h1>'
            f'<div class="sub">Snap step stays 20 px (Settings → Snap step). The grid is drawn from snapping_distance in all three options.</div></div>'
            + "".join(out))


def _cvd_filters() -> str:
    m = {"deut": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
         "prot": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
         "trit": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900))}
    f = []
    for k, mat in m.items():
        vals = " ".join(" ".join(f"{v:.6f}" for v in row) + " 0 0" for row in mat) + " 0 0 0 1 0"
        f.append(f'<filter id="{k}" color-interpolation-filters="linearRGB"><feColorMatrix type="matrix" values="{vals}"/></filter>')
    return f'<svg width="0" height="0" style="position:absolute"><defs>{"".join(f)}</defs></svg>'


def cvd_sheet() -> str:
    t = T

    def block():
        b = []
        b.append(f'<div class="abs" style="left:0;top:0;width:320px;height:470px;background:{t["deep"]}"></div>')
        for i, st in enumerate(["free", "connected", "hover", "invalid"]):
            b.append(f'<div class="abs" style="left:{16+i*76}px;top:16px;width:60px;height:36px;background:{t["surface"]}"></div>')
            b.append(f'<div class="abs" style="left:{16+i*76}px;top:16px;width:120px;height:36px;transform:scale(1)">'
                     + port(60, 18, NODE["CHOICE"][0], st) + "</div>")
        y = 72
        for k in ["START", "SPEECH", "CHOICE", "BRANCH", "SET_VAR", "COMMAND", "END"]:
            col, icon = NODE[k]
            b.append(f'<div class="abs row" style="left:16px;top:{y}px;width:288px;height:28px;background:{t["raised"]};'
                     f'border-top:3px solid {col};padding:0 8px;gap:8px"><div style="width:16px;height:16px;background:{col};display:flex;'
                     f'align-items:center;justify-content:center">{ic(icon,12,t["base"],2.5)}</div>'
                     f'<span class="mono t11 caps">{k}</span>'
                     f'<span class="abs" style="right:-4px;top:8px;width:8px;height:8px;background:{col if k in ("CHOICE","BRANCH") else PORT_FLOW}"></span></div>')
            y += 34
        b.append(f'<div class="abs row" style="left:16px;top:{y+6}px;gap:12px"><div class="toggle"></div><div class="toggle on"></div>'
                 f'<div class="check"></div><div class="check on">{ic("check",12,t["text"],3)}</div>'
                 f'<div class="btn primary" style="height:28px">Launch</div></div>')
        y += 46
        for col, icon, txt, style in [(t["ok"], "circle-check-big", "Up to date", "left"), (t["warn"], "triangle-alert", "2 warnings", "left"),
                                      (t["error"], "circle-x", "Microphone disconnected", "full"), (t["sim"], "play", "LIVE", "full")]:
            border = (f"border:1px solid {t['border_subtle']};border-left:3px solid {col}" if style == "left"
                      else f"border:1px solid {col}")
            b.append(f'<div class="abs row" style="left:16px;top:{y}px;width:288px;height:28px;background:{t["surface"]};{border};'
                     f'padding:0 8px;gap:8px">{ic(icon,14,col)}<span class="t12">{txt}</span></div>')
            y += 34
        return "".join(b)
    cols = []
    for i, (k, cap) in enumerate([("", "NORMAL"), ("deut", "DEUTERANOPIA"), ("prot", "PROTANOPIA"), ("trit", "TRITANOPIA")]):
        x0 = 40 + i * 344
        flt = f"filter:url(#{k});" if k else ""
        cols.append(f'<div class="abs lbl" style="left:{x0}px;top:84px;color:{t["text"]}">{cap}</div>'
                    f'<div class="abs" style="left:{x0}px;top:108px;width:320px;height:470px;{flt}">{block()}</div>')
    return (_cvd_filters() + f'<div class="sheet abs" style="left:0;top:0;width:1440px;height:620px"><h1>CVD check · Machado 2009, severity 1.0, linearRGB</h1>'
            f'<div class="sub">Every state keeps a non-colour channel: port fill vs outline vs ring vs ×; toggle knob position; check glyph; '
            f'stripe vs full border; icons and text.</div></div>' + "".join(cols))


def icon_sizes_sheet() -> str:
    t = T
    sizes = [(16, APP_16, "16"), (24, APP_SMALL, "small"), (32, APP_SMALL, "small"),
             (48, APP_MASTER, "master"), (64, APP_MASTER, "master"), (128, APP_MASTER, "master")]
    rows = []
    for bi, (bg, name, fg) in enumerate([(t["deep"], "DARK · #11110F", t["text2"]), ("#F3EFE6", "LIGHT · #F3EFE6", "#4A4943"),
                                         ("#FFFFFF", "LIGHT · #FFFFFF (system panels)", "#4A4943")]):
        y = 110 + bi * 200
        cells = "".join(
            f'<div class="col" style="align-items:center;gap:10px;width:150px">'
            f'<div style="height:128px;display:flex;align-items:flex-end">{img(path, sz)}</div>'
            f'<span class="mono t11" style="color:{fg}">{sz} px · {src}</span></div>'
            for sz, path, src in sizes)
        rows.append(f'<div class="abs" style="left:40px;top:{y}px;width:1060px;height:184px;background:{bg};'
                    f'border:1px solid {t["border_subtle"]}"><div class="abs mono t11" style="left:12px;top:8px;color:{fg}">{name}</div>'
                    f'<div class="abs row" style="left:20px;top:22px;gap:20px">{cells}</div></div>')
    return (f'<div class="sheet abs" style="left:0;top:0;width:1140px;height:740px"><h1>Bolt Notch app icon · 16 / 24 / 32 / 48 px check</h1>'
            f'<div class="sub">Approved operator SVGs, unchanged. 16 px uses the micro16 drawing, 24–32 px the small optical size, 48 px and up the master.</div></div>'
            + "".join(rows))


# ------------------------------------------------------------------------------------------------
def pages() -> dict[str, tuple[int, int, str]]:
    set_html, _ = settings_dialog("en", focus_row=4)
    set_ru, _ = settings_dialog("ru")
    return {
        "01_component_sheet": (1440, 1260, component_sheet()),
        "02_node_ports": (1440, 1000, node_ports_sheet()),
        "03_editor_1440x960_en": (1440, 960, editor(1440, 960, "en")),
        "04_editor_1440x960_ru": (1440, 960, editor(1440, 960, "ru")),
        "05_editor_1280x800_en": (1280, 800, editor(1280, 800, "en")),
        "06_surface_roles_1440x960": (1440, 960, editor(1440, 960, "en", annotate=True)),
        "07_grid_options": (1440, 600, grid_sheet()),
        "08_settings_en": (1440, 960, editor(1440, 960, "en") + set_html),
        "09_settings_ru": (1440, 960, editor(1440, 960, "ru") + set_ru),
        "10_about": (1440, 960, editor(1440, 960, "en") + about_dialog()),
        "11_launcher_960x640_update": (960, 640, launcher("update")),
        "12_launcher_960x640_uptodate": (960, 640, launcher("ok")),
        "13_cvd_check": (1440, 620, cvd_sheet()),
        "14_icon_sizes": (1140, 740, icon_sizes_sheet()),
    }
