"""Eva Creator UI pass 3 mockups: local polish on top of pass 2 (mockups.py).

Pages render into ../mockups-pass3/ via `python3 build.py --set pass3`.
Pass 2 pages stay in ../mockups/ untouched for side-by-side comparison.
Everything is offline: fonts and Lucide icons come from the product bundle.
"""
from __future__ import annotations

import math
import random

import mockups as m
from mockups import NODE, PORT_FLOW, S, T, ic, img

t = T
NODE_W, HDR_H = m.NODE_W, m.HDR_H

# Lucide (ISC) icons not yet bundled in the product; the spec lists them for assets/icons/.
EXTRA_ICONS = {
    "lock": '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    "wifi-off": ('<path d="M12 20h.01"/><path d="M8.5 16.429a5 5 0 0 1 7 0"/><path d="M5 12.859a10 10 0 0 1 5.17-2.69"/>'
                 '<path d="M19 12.859a10 10 0 0 0-2.007-1.523"/><path d="M2 8.82a15 15 0 0 1 4.177-2.643"/>'
                 '<path d="M22 8.82a15 15 0 0 0-11.288-3.764"/><path d="m2 2 20 20"/>'),
    "loader-circle": '<path d="M21 12a9 9 0 1 1-6.219-8.56"/>',
    "mic-off": ('<path d="M12 19v3"/><path d="M15 9.34V5a3 3 0 0 0-5.68-1.33"/><path d="M16.95 16.95A7 7 0 0 1 5 12v-2"/>'
                '<path d="M18.89 13.23A7 7 0 0 0 19 12v-2"/><path d="m2 2 20 20"/><path d="M9 9v3a3 3 0 0 0 5.12 2.12"/>'),
    "mic": ('<path d="M12 19v3"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/>'
            '<rect x="9" y="2" width="6" height="13" rx="3"/>'),
    "unplug": ('<path d="m19 5 3-3"/><path d="m2 22 3-3"/><path d="M6.3 20.3a2.4 2.4 0 0 0 3.4 0L12 18l-6-6-2.3 2.3a2.4 2.4 0 0 0 0 3.4Z"/>'
               '<path d="M7.5 13.5 10 11"/><path d="M10.5 16.5 13 14"/><path d="m12 6 6 6 2.3-2.3a2.4 2.4 0 0 0 0-3.4l-2.6-2.6a2.4 2.4 0 0 0-3.4 0Z"/>'),
}


def _extra_sprite() -> str:
    return ('<svg width="0" height="0" style="position:absolute">'
            + "".join(f'<symbol id="i-{k}" viewBox="0 0 24 24">{v}</symbol>' for k, v in EXTRA_ICONS.items())
            + "</svg>")


def css3() -> str:
    """Pass 3 component changes. Appended after pass 2 CSS so these rules win."""
    return f"""
.btn.primary.hover{{background:{t['fill']};box-shadow:inset 0 0 0 1px {t['accent_h']}}}
.btn.primary.cand{{background:#456D64;box-shadow:inset 0 0 0 1px {t['accent_h']}}}
.btn.secondary{{background:{t['raised']};border-color:{t['border_strong']}}}
.btn.secondary.hover{{background:{t['selected']};border-color:{t['text2']}}}
.btn.secondary.pressed{{background:{t['deep']};border-color:{t['border_strong']}}}
.btn.destructive{{background:{t['surface']};border-color:{t['error']}}}
.btn.destructive.hover{{background:{t['selected']}}}
.btn.destructive.pressed{{background:{t['deep']}}}
.btn.ghost.pressed{{background:{t['deep']}}}
.btn.disabled{{background:{t['raised']};border-color:{t['dis_border']};color:{t['faint']};box-shadow:none}}
.btn.destructive.disabled{{background:{t['surface']};border-color:{t['dis_border']}}}
.sbar i,.hbar i{{background:{t['faint']}}}
.sbar.hover i,.hbar.hover i{{background:{t['text2']}}}
.sbar.drag i,.hbar.drag i{{background:{t['accent']}}}
.chip{{font-size:11px}}
.input.readonly{{background:{t['base']};border-color:{t['border_subtle']};color:{t['text']}}}
.tip{{background:{t['raised']};border:1px solid {t['border_strong']};padding:4px 8px;font-size:12px;line-height:16px;
  position:absolute;white-space:nowrap;display:flex;gap:12px;align-items:center;z-index:5}}
.tip .k{{font-family:'PlexMono';font-weight:500;color:{t['text2']}}}
.grp{{font-family:'PlexMono';font-weight:500;font-size:11px;line-height:16px;letter-spacing:.06em;text-transform:uppercase;
  color:{t['text2']};padding-bottom:4px;border-bottom:1px solid {t['border_subtle']};margin-bottom:8px}}
.prog{{height:4px;background:{t['border_subtle']};position:relative}}
.prog i{{position:absolute;left:0;top:0;bottom:0;background:{t['accent']}}}
.cvd-deut{{filter:url(#deut)}} .cvd-prot{{filter:url(#prot)}} .cvd-trit{{filter:url(#trit)}} .gray{{filter:grayscale(1)}}
"""


def shell(w: int, h: int, body: str) -> str:
    return m.shell(w, h, _extra_sprite() + m._cvd_filters() + f"<style>{css3()}</style>" + body)


def sheet(w: int, h: int, title: str, sub: str) -> str:
    return (f'<div class="sheet abs" style="left:0;top:0;width:{w}px;height:{h}px"><h1>{title}</h1>'
            f'<div class="sub">{sub}</div></div>')


def lbl(x, y, txt, color=None, w=None):
    return (f'<div class="abs lbl" style="left:{x}px;top:{y}px;{f"width:{w}px;" if w else ""}'
            f'{f"color:{color};" if color else ""}">{txt}</div>')


def note(x, y, w, txt, color=None):
    return f'<div class="abs note" style="left:{x}px;top:{y}px;width:{w}px;{f"color:{color};" if color else ""}">{txt}</div>'


def port3(x, y, color, state="free"):
    """8x8 port. Fill tells link presence only: free/hover = outline, connected/hover_c = solid.
    hover/hover_c add a 1 px ivory ring 14x14 (pointer or drag source/target). invalid = error outline + x."""
    s = []
    if state in ("free", "hover", "invalid"):
        col = t["error"] if state == "invalid" else color
        s.append(f'<div class="abs" style="left:{x-4}px;top:{y-4}px;width:8px;height:8px;background:{t["deep"]};'
                 f'border:1px solid {col}"></div>')
        if state == "invalid":
            s.append(f'<svg class="abs" style="left:{x-4}px;top:{y-4}px" width="8" height="8">'
                     f'<path d="M2 2L6 6M6 2L2 6" stroke="{t["error"]}" stroke-width="1"/></svg>')
    else:
        s.append(f'<div class="abs" style="left:{x-4}px;top:{y-4}px;width:8px;height:8px;background:{color}"></div>')
    if state in ("hover", "hover_c"):
        s.append(f'<div class="abs" style="left:{x-7}px;top:{y-7}px;width:14px;height:14px;border:1px solid {t["text"]}"></div>')
    return "".join(s)


# ------------------------------------------------------------------------------------------------
# Node card v3: combinable states, ports from an explicit state list
# ------------------------------------------------------------------------------------------------
def node3(x, y, ntype, nid, body="", *, body_h=36, rows=None, selected=False, live=False, mcp=False,
          in_state="connected", out_states=None, port_override=None):
    """Pass 3 node. Border priority: LIVE > MCP > selected. Selection always = header #34342F + 2 px accent bar
    under the header + ID in text2_sel. Tags LIVE and MCP are never dropped.
    in_state/out_states: free | connected | hover | invalid | None (no port)."""
    col, icon = NODE[ntype]
    out_color = col if ntype in ("CHOICE", "BRANCH") else PORT_FLOW
    if live:
        border, bw = t["sim"], 2
    elif mcp:
        border, bw = t["mcp"], 2
    elif selected:
        border, bw = t["accent"], 2
    else:
        border, bw = t["border_subtle"], 1
    hdr_bg = t["selected"] if selected else t["raised"]
    if rows:
        body_h = 8 + 24 * len(rows) + 8
    total_h = HDR_H + 1 + body_h
    h = [f'<div class="abs" style="left:{x}px;top:{y}px;width:{NODE_W}px;height:{total_h}px;background:{t["surface"]}">']
    h.append(f'<div class="abs" style="left:0;top:0;width:{NODE_W}px;height:{HDR_H}px;background:{hdr_bg};'
             f'border-top:3px solid {col}"></div>')
    tags = []
    if live:
        tags.append(f'<span class="chip" style="height:18px;color:{t["sim"]};border-color:{t["sim"]};gap:4px;padding:0 4px">'
                    f'{ic("play",10,t["sim"],2.5)}LIVE</span>')
    if mcp:
        tags.append(f'<span class="chip" style="height:18px;color:{t["mcp"]};border-color:{t["mcp"]};padding:0 4px">MCP</span>')
    idc = t["text2_sel"] if selected else t["text2"]
    h.append(f'<div class="abs row" style="left:8px;top:3px;height:29px;width:{NODE_W-16}px;gap:8px">'
             f'<div style="width:16px;height:16px;background:{col};display:flex;align-items:center;'
             f'justify-content:center;flex:none">{ic(icon, 12, t["base"], 2.5)}</div>'
             f'<span class="mono t11 caps" style="color:{t["text"]};flex:none">{ntype}</span>'
             f'<span class="mono t11" style="color:{idc};overflow:hidden;text-overflow:ellipsis;white-space:nowrap;flex:1;'
             f'min-width:0">{nid}</span>{"".join(tags)}</div>')
    # seam / selection bar
    if selected:
        h.append(f'<div class="abs" style="left:0;top:{HDR_H}px;width:{NODE_W}px;height:2px;background:{t["accent"]}"></div>')
    else:
        h.append(f'<div class="abs" style="left:0;top:{HDR_H}px;width:{NODE_W}px;height:1px;background:{t["deep"]}"></div>')
    ports: dict = {}
    by = HDR_H + 1
    if rows:
        for i, r in enumerate(rows):
            ry = by + 8 + 24 * i
            h.append(f'<div class="abs t14" style="left:16px;right:16px;top:{ry+2}px;text-align:right;'
                     f'white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{r}</div>')
            ports[f"out{i}"] = (x + NODE_W, y + ry + 12)
        ports["in"] = (x, y + by + 8 + 12)
    else:
        h.append(f'<div class="abs" style="left:12px;right:12px;top:{by+8}px">{body}</div>')
        ports["in"] = (x, y + by + body_h / 2)
        ports["out0"] = (x + NODE_W, y + by + body_h / 2)
    h.append(f'<div class="abs" style="left:0;top:0;width:{NODE_W}px;height:{total_h}px;'
             f'box-shadow:inset 0 0 0 {bw}px {border};pointer-events:none"></div>')
    h.append("</div>")
    ph = []
    if in_state:
        ph.append(port3(ports["in"][0], ports["in"][1], PORT_FLOW, in_state))
    else:
        ports.pop("in")
    nout = len(rows) if rows else 1
    outs = out_states if out_states is not None else ["connected"] * nout
    for i in range(nout):
        st = outs[i] if i < len(outs) else None
        if st:
            ph.append(port3(ports[f"out{i}"][0], ports[f"out{i}"][1], out_color, st))
        else:
            ports.pop(f"out{i}", None)
    ports["h"] = total_h
    return "".join(h) + "".join(ph), ports


def wire(a, b, color, width=2.0, dash=None, opacity=1.0):
    x1, y1 = a
    x2, y2 = b
    d = max(40.0, abs(x2 - x1) * 0.5)
    da = f' stroke-dasharray="{dash}"' if dash else ""
    return (f'<path d="M{x1} {y1} C{x1+d} {y1} {x2-d} {y2} {x2} {y2}" fill="none" stroke="{t["deep"]}" '
            f'stroke-width="{width+2}" opacity="{opacity}"/>'
            f'<path d="M{x1} {y1} C{x1+d} {y1} {x2-d} {y2} {x2} {y2}" fill="none" stroke="{color}" '
            f'stroke-width="{width}"{da} opacity="{opacity}"/>')


def svg(w, h, inner, x=0, y=0):
    return f'<svg class="abs" style="left:{x}px;top:{y}px;overflow:visible" width="{w}" height="{h}">{inner}</svg>'


def canvas(x, y, w, h, inner, grid=True):
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{t["deep"]};'
            f'overflow:hidden;border:1px solid {t["border_subtle"]}">{m.grid_bg(w, h, "dots") if grid else ""}{inner}</div>')


def sp(text, speaker="Narrator"):
    return m.speech_body(speaker, text)


# ------------------------------------------------------------------------------------------------
# P0-2: controlled graph and port states
# ------------------------------------------------------------------------------------------------
def ports_controlled() -> str:
    W, H = 1440, 1560
    g, wires = [], []
    a, pa = node3(24, 40, "START", "start", '<div class="t14">Episode entry point</div>', in_state=None)
    b, pb = node3(300, 40, "SPEECH", "s1_open_01", sp("Mist settles over the cape."), body_h=64)
    c, pc = node3(576, 40, "CHOICE", "ch_door_01", rows=["1. Open the door", "2. Check the lamp", "3. Leave"],
                  out_states=["connected", "connected", "free"])
    d, pd = node3(852, 20, "SET_VAR", "sv_trust_01", '<div class="mono t12">keeper_trust += 1</div>')
    e, pe = node3(852, 132, "BRANCH", "br_lens_01", rows=["Amber lens", "else"])
    f, pf = node3(1128, 20, "SPEECH", "s2_hall_01", sp("The hall is cold."), body_h=64)
    gg, pg = node3(1128, 172, "END", "end_act_01", '<div class="t14">End of act</div>', out_states=[None])
    hh, ph = node3(1128, 292, "COMMAND", "cmd_bell_01", '<div class="t14">play_sfx bell (wait)</div>', out_states=["free"])
    g += [a, b, c, d, e, f, gg, hh]
    wires += [wire(pa["out0"], pb["in"], PORT_FLOW), wire(pb["out0"], pc["in"], PORT_FLOW),
              wire(pc["out0"], pd["in"], NODE["CHOICE"][0]), wire(pc["out1"], pe["in"], NODE["CHOICE"][0]),
              wire(pd["out0"], pf["in"], PORT_FLOW), wire(pe["out0"], pg["in"], NODE["BRANCH"][0]),
              wire(pe["out1"], ph["in"], NODE["BRANCH"][0])]
    # s2_hall output loops back to END: the input accepts several links
    x1, y1 = pf["out0"]; x2, y2 = pg["in"]
    wires.append(f'<path d="M{x1} {y1} C{x1+18} {y1} {x1+18} {y1+70} {x1-80} {y1+70} S{x2-40} {y2} {x2} {y2}" fill="none" '
                 f'stroke="{t["deep"]}" stroke-width="4"/><path d="M{x1} {y1} C{x1+18} {y1} {x1+18} {y1+70} {x1-80} {y1+70} '
                 f'S{x2-40} {y2} {x2} {y2}" fill="none" stroke="{PORT_FLOW}" stroke-width="2"/>')
    graph = canvas(40, 110, 1380, 400, svg(1380, 400, "".join(wires)) + "".join(g))
    legend = note(40, 520, 1360,
                  "Controlled graph: every link is on screen. Solid port = at least one visible link; outline = free "
                  "(ch_door_01 option 3, cmd_bell_01 output). end_act_01 has two incoming links: an input accepts many, "
                  "an output holds one link (current data model, unchanged).")

    def frame(i, cap, sub, inner):
        x0 = 40 + (i % 2) * 690
        y0 = 590 + (i // 2) * 240
        return (canvas(x0, y0, 670, 170, inner) + lbl(x0, y0 + 178, cap, t["text"], 670)
                + note(x0, y0 + 196, 670, sub))

    def pair(src="free", dst="free", dst_type="SPEECH"):
        n1, p1 = node3(24, 24, "CHOICE", "ch_01", rows=["1. Open", "2. Wait"], in_state="free", out_states=[src, "free"])
        if dst_type == "SPEECH":
            n2, p2 = node3(418, 40, dst_type, "s_02", sp("Hello."), body_h=48, in_state=dst, out_states=["free"])
        else:
            n2, p2 = node3(418, 40, dst_type, "ch_01", rows=["1. Open"], in_state=dst, out_states=["free"])
        return n1, p1, n2, p2

    C = NODE["CHOICE"][0]
    fr = []
    n1, p1, n2, p2 = pair("hover")
    fr.append(frame(0, "1 · HOVER (FREE OUTPUT)", "Outline stays (no link yet) + 1 px ivory ring 14×14. Tooltip after 500 ms: "
                    "\"Drag to connect\". Cursor: pointing hand.", n1 + n2))
    n1, p1, n2, p2 = pair("hover")
    cur = (p1["out0"][0] + 90, p1["out0"][1] + 50)
    fr.append(frame(1, "2 · DRAG", "Source keeps the ring; the loose wire follows the pointer in the source colour. "
                    "No target highlighted yet.", n1 + n2 + svg(670, 170, wire(p1["out0"], cur, C))))
    n1, p1, n2, p2 = pair("hover", "hover")
    fr.append(frame(2, "3 · VALID TARGET", "Pointer inside the input hit area: ring on the target, the wire snaps to its centre "
                    "and turns accent #709B91.", n1 + n2 + svg(670, 170, wire(p1["out0"], p2["in"], t["accent"]))))
    n1, p1, n2, p2 = pair("hover", "invalid", "CHOICE")
    tgt = (p2["in"][0] - 14, p2["in"][1] + 14)
    fr.append(frame(3, "4 · INVALID TARGET", "Rule fails (e.g. the link already exists): target shows error outline + ×, "
                    "the wire does not snap. Release = no change. (A3: keep in spec even if implementation moves.)",
                    n1 + n2 + svg(670, 170, wire(p1["out0"], tgt, C))))
    n1, p1, n2, p2 = pair("connected", "connected")
    fr.append(frame(4, "5 · CONNECTED", "Release on a valid target: both ports turn solid. Ctrl+Z restores the previous state.",
                    n1 + n2 + svg(670, 170, wire(p1["out0"], p2["in"], C))))
    n1, p1, n2, p2 = pair("free")
    ghost = svg(670, 170, wire(p1["out0"], (p1["out0"][0] + 90, p1["out0"][1] + 50), C, dash="3 3", opacity=.45))
    fr.append(frame(5, "6 · CANCEL", "Esc or release on empty canvas: the loose wire disappears at once (dashed only to show "
                    "where it was). Source returns to outline.", n1 + n2 + ghost))
    n1, p1, n2, p2 = pair("hover_c", "hover")
    lift = (p2["in"][0] - 60, p2["in"][1] + 40)
    fr.append(frame(6, "7 · DETACH (DRAG FROM INPUT)", "Press on a connected input lifts the link: the target turns to outline, "
                    "the wire ends at the pointer. Release on empty canvas = link removed, source turns to outline too.",
                    n1 + n2 + svg(670, 170, wire(p1["out0"], lift, C))))
    n1, p1, n2, p2 = pair("connected", "connected")
    fr.append(frame(7, "8 · DELETE LINK", "Existing behaviour only: right-drag from the input (right_disconnects) and release on empty "
                    "canvas, or the Disconnect tool (all links of the selected node). Hover tint on the wire, same thickness; "
                    "both ports update immediately.",
                    n1 + n2 + svg(670, 170, wire(p1["out0"], p2["in"], "#E6C79A"))
                    + '<div class="tip" style="left:300px;top:118px">Drag off to disconnect<span class="k">Right-drag</span></div>'))
    return (sheet(W, H, "Ports · controlled graph and interaction states (100 %)",
                  "Square 8×8 ports (A3). Outline = free, solid = linked, ivory ring = pointer / drag, error outline + × = invalid. "
                  "Wires 2 px with a 1 px canvas rim.")
            + lbl(40, 92, "Controlled graph") + graph + legend + lbl(40, 566, "Interaction states") + "".join(fr))


# ------------------------------------------------------------------------------------------------
# P0-2: hit area at zoom levels (material for A4)
# ------------------------------------------------------------------------------------------------
GAP = 48  # graph units between columns (auto layout: 276 - 228)


def hit_zoom() -> str:
    W, H = 1440, 1240
    zooms = [0.4, 0.8, 1.0, 1.5, 2.0]
    out = [sheet(W, H, "Port hit area across zoom · material for the A4 decision",
                 "Godot 4.7 computes the port hotzone in graph units (mouse / zoom), so its screen size scales with zoom. "
                 "A = theme constants inner 12 / outer 16 (Pass 2). B = EvaGraphEdit overrides _is_in_input_hotzone / "
                 "_is_in_output_hotzone: screen minimum 28 px, capped at half the 48-unit column gap so zones never overlap.")]
    colx = {"A": 40, "B": 740}
    out.append(lbl(colx["A"], 100, "A · theme constants (current Godot behaviour)", t["text"]))
    out.append(lbl(colx["B"], 100, "B · override: screen minimum, no overlap (proposed)", t["text"]))
    y = 124
    for z in zooms:
        cardh = (HDR_H + 1 + 8 + 72 + 8) * z
        rowh = max(132, int(cardh) + 40)
        for var in ("A", "B"):
            x0 = colx[var]
            if var == "A":
                inner_g, outer_g = 12.0, 16.0
            else:
                zz = min(z, 1.0)
                outer_g = min(16 / zz, GAP / 2)
                inner_g = min(12 / zz, 40)
            lx = 150
            rx = lx + GAP * z
            top = 20
            f = [f'<div class="abs" style="left:{x0}px;top:{y}px;width:660px;height:{rowh-10}px;background:{t["deep"]};'
                 f'border:1px solid {t["border_subtle"]};overflow:hidden">']
            f.append(f'<div class="abs" style="left:{lx-170*z}px;top:{top}px;width:{170*z}px;height:{cardh}px;'
                     f'background:{t["surface"]};box-shadow:inset 0 0 0 1px {t["border_subtle"]}"></div>')
            f.append(f'<div class="abs" style="left:{rx}px;top:{top}px;width:{170*z}px;height:{cardh}px;'
                     f'background:{t["surface"]};box-shadow:inset 0 0 0 1px {t["border_subtle"]}"></div>')
            overlap = outer_g * 2 > GAP + 1e-6
            rp = 24 * z
            ps = 8 * z
            for i in range(3):
                cy = top + (HDR_H + 1 + 8 + 12 + 24 * i) * z
                f.append(f'<div class="abs" style="left:{lx-inner_g*z}px;top:{cy-rp/2}px;width:{(inner_g+outer_g)*z}px;'
                         f'height:{rp}px;background:rgba(108,196,188,.10);outline:1px dashed {t["mcp"]};outline-offset:-1px"></div>')
                f.append(f'<div class="abs" style="left:{lx-ps/2}px;top:{cy-ps/2}px;width:{ps}px;height:{ps}px;'
                         f'background:{NODE["CHOICE"][0]}"></div>')
            cy = top + (HDR_H + 1 + 8 + 12) * z
            f.append(f'<div class="abs" style="left:{rx-outer_g*z}px;top:{cy-rp/2}px;width:{(inner_g+outer_g)*z}px;height:{rp}px;'
                     f'background:rgba(130,152,170,.14);outline:1px dashed {t["info"]};outline-offset:-1px"></div>')
            f.append(f'<div class="abs" style="left:{rx-ps/2}px;top:{cy-ps/2}px;width:{ps}px;height:{ps}px;background:{PORT_FLOW}"></div>')
            wpx, hpx = (inner_g + outer_g) * z, rp
            if wpx >= 27.5:
                verdict, vcol = (f"{wpx:.0f} px wide: meets 28", t["ok"])
            else:
                verdict, vcol = (f"{wpx:.0f} px wide: below 28", t["error"])
            hv = "height = row pitch" + (", below 24 px" if hpx < 23.5 else "")
            f.append(f'<div class="abs col" style="left:390px;top:8px;width:262px;gap:2px;padding:4px 8px;background:{t["deep"]};'
                     f'border:1px solid {t["border_subtle"]}">'
                     f'<span class="mono t12" style="color:{t["text"]}">zoom {int(z*100)} %</span>'
                     f'<span class="mono t12 muted">hit {wpx:.1f}×{hpx:.1f} px · port {ps:.1f}</span>'
                     f'<span class="t12" style="color:{vcol}">{verdict}</span>'
                     f'<span class="t12 muted">{hv}</span>'
                     f'<span class="t12" style="color:{t["error"] if overlap else t["text2"]}">'
                     f'{"zones overlap across the gap" if overlap else "no overlap"}</span></div>')
            f.append("</div>")
            out += f
        y += rowh
    out.append(note(40, y + 4, 1360,
                    "Cyan = output zones, blue-grey = input zone. Ports scale with the node (3.2 px at 40 %); "
                    "the on-screen wire width at each zoom is verified on implementation screenshots. Vertically the zone equals the 24-unit row pitch; below 100 % it cannot reach 24 px without "
                    "covering the next row, so B resolves ties by the nearest port centre. At 40 % B is capped at 21.6 px by the "
                    "no-overlap rule: precise linking at 40 % is not a goal (zoom in or use the Add-node popup)."))
    out.append(note(40, y + 56, 1360,
                    "Recommendation for A4: B. The 28 px value stays preliminary until implementation screenshots at "
                    "40 / 80 / 100 / 150 / 200 % pass acceptance (spec.md §0.4, §14 step 2).", t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P0-2: selected / LIVE / MCP combinations
# ------------------------------------------------------------------------------------------------
def node_combos() -> str:
    W, H = 1440, 760
    combos = [("NORMAL", {}), ("SELECTED", dict(selected=True)), ("LIVE", dict(live=True)), ("MCP", dict(mcp=True)),
              ("SELECTED + LIVE", dict(selected=True, live=True)), ("SELECTED + MCP", dict(selected=True, mcp=True)),
              ("LIVE + MCP", dict(live=True, mcp=True)), ("SELECTED + LIVE + MCP", dict(selected=True, live=True, mcp=True))]
    out = [sheet(W, H, "Node states · combinations",
                 "Border priority LIVE > MCP > selected (one 2 px outer border). Selection never depends on the border: "
                 "header #34342F + 2 px accent bar under the header + ID in #AAA89F. LIVE and MCP tags are always shown.")]
    bg = canvas(24, 96, 1392, 470, "")
    out.append(bg)
    for i, (cap, kw) in enumerate(combos):
        x = 48 + (i % 4) * 340
        y = 140 + (i // 4) * 220
        n, _ = node3(x, y, "SPEECH", "s1_open_01_long_identifier", sp("Evening mist settles over the cape."), body_h=72,
                     in_state="free", out_states=["free"], **kw)
        out.append(n + lbl(x, y - 22, cap, t["text"]))
    rules = [("Border", "LIVE #E0A444 (simulation running on this node) > MCP #6CC4BC (pulse, 1.2 s) > selected accent > 1 px border_subtle."),
             ("Selection", "Always the header fill #34342F, a 2 px accent bar replacing the 1 px seam, and the ID in text2_sel. Visible under any border."),
             ("Tags", "Mono 11 caps, 18 px, 1 px border in the state colour, at the header's right; order LIVE, MCP. The ID truncates first (ellipsis); full ID in the tooltip and the Inspector."),
             ("Why", "LIVE is persistent and matters while simulating; MCP is transient; selection has its own channel, so no state is lost.")]
    for i, (k, v) in enumerate(rules):
        out.append(f'<div class="abs row" style="left:40px;top:{590+i*26}px;gap:12px;align-items:flex-start">'
                   f'<span class="lbl" style="width:90px">{k}</span><span class="note" style="color:{t["text"]}">{v}</span></div>')
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P0-1: contrast fixes (Pass 2 -> Pass 3 -> candidate)
# ------------------------------------------------------------------------------------------------
import contrast_check as cc  # noqa: E402


def rr(fg, bg):
    r = [cc.contrast_ratio(fg, bg)] + [cc.contrast_ratio(cc.simulate_cvd(fg, k), cc.simulate_cvd(bg, k)) for k in ("deut", "prot", "trit")]
    return r


def rtxt(fg, bg, need):
    r = rr(fg, bg)
    w = "PASS" if r[0] >= need else "FAIL"
    cvd = min(r[1:])
    cvdv = "OK" if cvd >= need else "BELOW"
    wc = t["ok"] if w == "PASS" else t["error"]
    cc_ = t["ok"] if cvdv == "OK" else t["warn"]
    return (f'<span class="mono t11" style="color:{t["text2"]}">WCAG {r[0]:.2f} <span style="color:{wc}">{w}</span> · '
            f'CVD min {cvd:.2f} <span style="color:{cc_}">{cvdv}</span> (need {need:g})</span>')


def contrast_fixes() -> str:
    W, H = 1440, 1010
    out = [sheet(W, H, "Contrast fixes · Pass 2 → Pass 3 → candidate",
                 "WCAG = normal vision, SC 1.4.3 / 1.4.11. CVD = internal Castbolt criterion (Machado 2009 deut / prot / trit, same threshold); "
                 "never reported as PASS. Candidates are not approved tokens. Full table: mockups-pass3/contrast-report.txt.")]
    cols = [(260, "PASS 2 (AS BUILT)"), (640, "PASS 3 (RECOMMENDED, EXISTING TOKENS)"), (1040, "CANDIDATE (NEEDS APPROVAL)")]
    for x, c in cols:
        out.append(lbl(x, 96, c, t["text"]))
    rows = []

    def cell(x, y, bg, inner, metrics, w=360, h=64):
        return (f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{bg};'
                f'border:1px solid {t["border_subtle"]};display:flex;align-items:center;padding:0 16px;gap:12px">{inner}</div>'
                f'<div class="abs" style="left:{x}px;top:{y+h+4}px;width:{w}px">{metrics}</div>')

    y = 124
    # 1 primary hover
    rows.append((y, "Primary hover", "label on hover fill",
                 cell(260, y, t["surface"], f'<div class="btn primary" style="background:{t["fill_h"]}">Launch v0.4.0</div>', rtxt(t["text"], t["fill_h"], 4.5)),
                 cell(640, y, t["surface"], '<div class="btn primary hover">Launch v0.4.0</div>'
                      f'<span class="note">fill #3F635B + 1 px inset #83AEA4</span>',
                      rtxt(t["text"], t["fill"], 4.5) + '<br><span class="mono t11 muted">border vs surface 6.81 (U11)</span>', w=380),
                 cell(1040, y, t["surface"], '<div class="btn primary cand">Launch v0.4.0</div><span class="note">#456D64 + inset</span>',
                      rtxt(t["text"], "#456D64", 4.5) + '<br><span class="mono t11 muted">ΔE00 vs fill 3.5: needs the inset anyway</span>')))
    y += 120
    # 2 error text
    rows.append((y, "Error message", "text of the reason",
                 cell(260, y, t["surface"], f'<span class="t14" style="color:{t["error"]}">Port 18765 is busy</span>', rtxt(t["error"], t["surface"], 4.5)),
                 cell(640, y, t["surface"], f'<div class="row" style="gap:8px;border:1px solid {t["error"]};padding:6px 10px">'
                      f'{ic("circle-x",16,t["error"])}<span class="t14">Port 18765 is busy</span></div>'
                      f'<span class="note">ivory text + icon + border</span>',
                      rtxt(t["text"], t["surface"], 4.5) + '<br><span class="mono t11 muted">icon / border #D6635B 4.61 (3:1 non-text)</span>', w=380),
                 cell(1040, y, t["surface"], f'<span class="t14" style="color:#EA8179">Port 18765 is busy</span>'
                      f'<span class="note">only if coloured text is required</span>', rtxt("#EA8179", t["surface"], 4.5))))
    y += 120
    # 3 border on raised
    rows.append((y, "Field border on raised", "control edge",
                 cell(260, y, t["raised"], f'<div class="input" style="background:{t["deep"]};width:200px">20 px</div>',
                      rtxt(t["border_strong"], t["raised"], 3.0).replace("PASS", "PASS").replace("FAIL", "FORBIDDEN")),
                 cell(640, y, t["raised"], f'<div class="input" style="width:150px;border-color:{t["faint"]}">20 px</div>'
                      f'<span class="note">rule: no bordered controls on raised; if unavoidable BORDER_ON_RAISED = #828078</span>',
                      rtxt(t["faint"], t["raised"], 3.0), w=380),
                 cell(1040, y, t["raised"], f'<div class="input" style="width:150px;border-color:#77766D">20 px</div>'
                      f'<span class="note">#77766D as global border_strong</span>',
                      rtxt("#77766D", t["raised"], 3.0) + '<br><span class="mono t11 muted">surface 3.66 · base 3.97 · deep 4.14</span>')))
    y += 120
    # 4 scrollbar
    def bar(col):
        return (f'<div style="width:120px;height:40px;position:relative;background:{t["surface"]}">'
                f'<div style="position:absolute;right:2px;top:4px;width:4px;height:32px;background:{col}"></div></div>')
    rows.append((y, "Scrollbar grabber", "idle / hover / drag",
                 cell(260, y, t["surface"], bar(t["selected"]) + '<span class="note">#34342F idle</span>', rtxt(t["selected"], t["surface"], 3.0)),
                 cell(640, y, t["surface"], bar(t["faint"]) + bar(t["text2"]) + bar(t["accent"]),
                      rtxt(t["faint"], t["surface"], 3.0) + '<br><span class="mono t11 muted">idle #828078 · hover #99978E 5.71 · drag #709B91 5.40</span>', w=380),
                 ""))
    y += 120
    # 5 muted on selected
    rows.append((y, "Muted text on selected", "counter / ID in a selected row",
                 cell(260, y, t["selected"], f'<span class="t14">episode_01 — Episode 1</span><span class="mono t12" style="color:{t["text2"]}">53</span>',
                      rtxt(t["text2"], t["selected"], 4.5).replace("FAIL", "FORBIDDEN")),
                 cell(640, y, t["selected"], f'<span class="t14">episode_01 — Episode 1</span><span class="mono t12" style="color:{t["text2_sel"]}">53</span>'
                      f'<span class="note" style="color:{t["text2_sel"]}">muted on #34342F = text2_sel</span>',
                      rtxt(t["text2_sel"], t["selected"], 4.5), w=380),
                 ""))
    y += 120
    # 6 accent only with function
    rows.append((y, "Accent only with function (A7)", "status tags",
                 cell(260, y, t["base"], f'<span class="chip" style="height:16px;font-size:10px;color:{t["accent"]};border-color:{t["accent"]}">PREVIEW</span>'
                      f'<span class="chip" style="color:{t["accent"]};border-color:{t["accent"]};gap:6px">{ic("download",12,t["accent"])}Update available</span>',
                      '<span class="mono t11 muted">accent on non-interactive tags; 10 px text</span>'),
                 cell(640, y, t["base"], f'<span class="chip" style="height:18px;color:{t["text2"]};border-color:{t["border_subtle"]}">PREVIEW</span>'
                      f'<span class="chip" style="color:{t["info"]};border-color:{t["info"]};gap:6px">{ic("download",12,t["info"])}Update available</span>',
                      rtxt(t["info"], t["base"], 4.5) + '<br><span class="mono t11 muted">neutral PREVIEW text2 on base 6.19 · tags Mono 11</span>', w=380),
                 ""))
    y += 120
    # 7 counters
    rows.append((y, "Character counter", "normal / ≥ 90 % / over",
                 cell(260, y, t["surface"], f'<span class="mono t11" style="color:{t["ok"]}">107 / 200</span>',
                      '<span class="mono t11 muted">green for a normal count: colour without function</span>'),
                 cell(640, y, t["surface"], f'<span class="mono t11 muted">107 / 200</span>'
                      f'<span class="mono t11" style="color:{t["warn"]}">186 / 200</span>'
                      f'<span class="row mono t11" style="gap:4px">{ic("circle-x",12,t["error"])}214 / 200</span>',
                      rtxt(t["warn"], t["surface"], 4.5) + '<br><span class="mono t11 muted">over limit: icon + ivory text + error field border</span>', w=380),
                 ""))
    for (yy, k, sub, a, b, c) in rows:
        out.append(f'<div class="abs col" style="left:40px;top:{yy}px;width:200px"><span class="t14 sb">{k}</span>'
                   f'<span class="note">{sub}</span></div>' + a + b + c)
    out.append(note(40, y + 112, 1360,
                    "Exceptions kept on purpose (listed in the report): disabled text is exempt (SC 1.4.3); primary-button inner edge "
                    "#83AEA4 vs fill 2.72 is decorative (the outer edge carries hover); REC module vs surface 4.00 / prot 2.99 is backed by "
                    "the module outline 5.40, the stop glyph and the label; END stripe vs raised under protan 4.41 is above 3:1 non-text.",
                    t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P1: Component Sheet v3
# ------------------------------------------------------------------------------------------------
def component_sheet3() -> str:
    W, H = 1440, 1160
    cols = ["DEFAULT", "HOVER", "PRESSED", "FOCUS", "HOVER + FOCUS", "PRESSED + FOCUS", "DISABLED", "EXTRA"]
    cw, x0 = 150, 200
    out = [sheet(W, H, "Component Sheet · Pass 3",
                 "States differ by surface first (secondary #272723 → #34342F → #11110F). The focus ring (2 px accent, 2 px offset) is "
                 "independent of hover and pressed. Disabled (faint text, raised, dim border) is not read-only (base, ivory, selectable, lock).")]
    for i, c in enumerate(cols):
        out.append(lbl(x0 + i * cw, 92, c, t["text"]))
    rows = []

    def r(y, label, sub, cells, h=64):
        cells = cells + [""] * (8 - len(cells))
        return (f'<div class="abs" style="left:40px;top:{y}px;width:1360px;height:{h}px;border-top:1px solid {t["border_subtle"]}"></div>'
                f'<div class="abs col" style="left:40px;top:{y+10}px;width:150px"><span class="t14 sb">{label}</span>'
                f'<span class="note">{sub}</span></div>'
                + "".join(f'<div class="abs" style="left:{x0+i*cw}px;top:{y+14}px;width:{cw-10}px">{c}</div>' for i, c in enumerate(cells)))

    def btn(kind, st, txt="Apply", icon=None):
        ico = ic(icon, 16) if icon else ""
        return f'<div class="btn {kind} {st}">{ico}{txt}</div>'
    y = 116
    for kind, sub, extra in [("primary", "fill #3F635B", ""), ("secondary", "raised + border", ""),
                             ("ghost", "transparent", ""), ("destructive", "surface + error border", "")]:
        txt = {"primary": "Apply", "secondary": "Rename", "ghost": "Cancel", "destructive": "Delete"}[kind]
        cells = [btn(kind, "", txt), btn(kind, "hover", txt), btn(kind, "pressed", txt), btn(kind, "focus", txt),
                 btn(kind, "hover focus", txt), btn(kind, "pressed focus", txt), btn(kind, "disabled", txt)]
        rows.append(r(y, kind.capitalize(), sub, cells))
        y += 64
    rows.append(r(y, "Tool button", "32 / 28, no border",
                  [f'<div class="tool">{ic("save",18)}</div>', f'<div class="tool hover">{ic("save",18)}</div>',
                   f'<div class="tool" style="background:{t["deep"]};color:{t["text"]}">{ic("save",18)}</div>',
                   f'<div class="tool focus">{ic("save",18)}</div>', f'<div class="tool hover focus">{ic("save",18)}</div>',
                   f'<div class="tool focus" style="background:{t["deep"]};color:{t["text"]}">{ic("save",18)}</div>',
                   f'<div class="tool disabled">{ic("save",18)}</div>',
                   f'<div class="tool on">{ic("magnet",18)}</div><span class="note" style="margin-left:8px">on</span>']))
    y += 64
    rows.append(r(y, "Input", "well #11110F",
                  ['<div class="input">keeper_trust</div>', '<div class="input hover">keeper_trust</div>',
                   '<div class="input focused">keeper_tr|</div>', '<div class="input focused">keeper_tr|</div>',
                   '<div class="input focused">keeper_tr|</div>', "",
                   '<div class="input disabled">keeper_trust</div>',
                   f'<div class="input readonly" style="justify-content:space-between"><span>s1_open_01</span>{ic("lock",14,t["text2"])}</div>']))
    y += 64
    rows.append(r(y, "Input · error", "border + icon + light text",
                  [f'<div class="input err">1876</div><div class="row t12" style="gap:4px;margin-top:4px">{ic("circle-x",12,t["error"])}'
                   f'<span>Use 1024–65535</span></div>'], h=80))
    y += 80
    rows.append(r(y, "Toggle", "36×20, label On/Off",
                  [f'<div class="row" style="gap:8px"><span class="mono t12 muted">Off</span><div class="toggle"></div></div>',
                   f'<div class="row" style="gap:8px"><span class="mono t12 muted">Off</span><div class="toggle hover"></div></div>', "",
                   f'<div class="row" style="gap:8px"><span class="mono t12 muted">Off</span><div class="toggle focus"></div></div>',
                   f'<div class="row" style="gap:8px"><span class="mono t12">On</span><div class="toggle on hover focus"></div></div>', "",
                   f'<div class="row" style="gap:8px"><span class="mono t12 faint">Off</span><div class="toggle disabled"></div></div>',
                   f'<div class="row" style="gap:8px"><span class="mono t12">On</span><div class="toggle on"></div></div>']))
    y += 64
    chk = ic("check", 12, t["text"], 3)
    rows.append(r(y, "Checkbox", "16 box, 28 hit row",
                  [f'<div class="row" style="gap:8px"><div class="check"></div><span class="t14">Close</span></div>',
                   f'<div class="row" style="gap:8px"><div class="check hover"></div><span class="t14">Close</span></div>', "",
                   f'<div class="row focus" style="gap:8px;padding-right:4px;display:inline-flex"><div class="check"></div><span class="t14">Close</span></div>',
                   f'<div class="row focus" style="gap:8px;padding-right:4px;display:inline-flex"><div class="check on hover">{chk}</div><span class="t14">Close</span></div>', "",
                   f'<div class="row faint" style="gap:8px"><div class="check disabled"></div><span class="t14">Close</span></div>',
                   f'<div class="row" style="gap:8px;position:relative"><div class="check on">{chk}</div><span class="t14">Close</span>'
                   f'<div class="abs" style="left:-6px;top:-4px;width:84px;height:28px;outline:1px dashed {t["mcp"]}"></div></div>']))
    y += 64
    rows.append(r(y, "Tabs", "strip raised",
                  [f'<div class="strip" style="width:120px"><div class="tab">Simulator</div></div>',
                   f'<div class="strip" style="width:120px"><div class="tab hover">Simulator</div></div>', "",
                   f'<div class="strip" style="width:120px;padding:4px"><div class="tab focus" style="height:32px">Simulator</div></div>', "", "", "",
                   f'<div class="strip" style="width:120px"><div class="tab sel">Inspector</div></div>']))
    y += 64
    out.append(f'<div class="abs" style="left:190px;top:112px;width:1220px;height:{y-112}px;background:{t["surface"]}"></div>'
               f'<div class="abs note" style="left:1250px;top:{y+4}px">rows sit on surface #1E1E1B</div>')
    out += rows
    # surface ladder + long labels + popup + tooltip
    yy = y + 16
    out.append(lbl(40, yy, "Surface ladder for states", t["text"]))
    lad = [("Secondary", [t["raised"], t["selected"], t["deep"]]), ("Destructive", [t["surface"], t["selected"], t["deep"]]),
           ("Ghost", ["transparent", t["selected"], t["deep"]])]
    for i, (k, cs) in enumerate(lad):
        cells = "".join(f'<div class="col" style="gap:4px;align-items:center"><div style="width:72px;height:28px;background:{c};'
                        f'border:1px solid {t["border_subtle"]}"></div><span class="mono t11 muted">{c if c != "transparent" else "none"}</span></div>'
                        for c in cs)
        out.append(f'<div class="abs row" style="left:40px;top:{yy+28+i*56}px;gap:12px"><span class="t14" style="width:100px">{k}</span>'
                   f'{cells}<span class="note" style="width:80px">default → hover → pressed</span></div>')
    out.append(lbl(560, yy, "Long labels EN / RU (min width 88, no truncation in buttons)", t["text"]))
    out.append(f'<div class="abs row" style="left:560px;top:{yy+28}px;gap:8px;flex-wrap:wrap;width:840px">'
               f'<div class="btn primary">{ic("download",16)}Update to v0.4.0-dev.3</div>'
               f'<div class="btn primary">{ic("download",16)}Обновить до v0.4.0-dev.3</div>'
               f'<div class="btn secondary">Copy version info</div><div class="btn secondary">Скопировать сведения о версии</div></div>'
               f'<div class="abs row" style="left:560px;top:{yy+68}px;gap:8px">'
               f'<div class="btn destructive">Delete episode</div><div class="btn destructive">Удалить эпизод</div>'
               f'<div class="btn ghost">Roll back to v0.3.1</div><div class="btn ghost">Откатить до v0.3.1</div></div>'
               f'<div class="abs row" style="left:560px;top:{yy+112}px;gap:24px">'
               f'<div class="input select" style="width:240px"><span style="overflow:hidden;text-overflow:ellipsis">Открывать последний проект при запуске</span>'
               f'<span class="chev">{ic("chevron-down",16)}</span></div>'
               f'<div class="row" style="gap:8px"><div class="check on">{chk}</div><span class="t14">Закрывать после запуска</span></div></div>')
    # popup + tooltip
    py = yy + 214
    out.append(lbl(40, py, "Popup menu and tooltip", t["text"]))
    out.append(f'<div class="popup" style="left:40px;top:{py+28}px;width:240px">'
               f'<div class="it">{ic("file-plus",16,t["icon"])}New project<span style="margin-left:auto" class="mono t12 muted">Ctrl+N</span></div>'
               f'<div class="it h">{ic("folder-open",16,t["icon"])}Open…<span style="margin-left:auto" class="mono t12" style="color:{t["text2_sel"]}">'
               f'<span style="color:{t["text2_sel"]}">Ctrl+O</span></span></div>'
               f'<div class="it" style="color:{t["faint"]}">{ic("save",16,t["icon_dis"])}Save<span style="margin-left:auto" class="mono t12">Ctrl+S</span></div></div>')
    out.append(f'<div class="abs tool hover" style="left:330px;top:{py+28}px">{ic("save",18)}</div>'
               f'<div class="tip" style="left:330px;top:{py+66}px">Save project<span class="k">Ctrl+S</span></div>'
               f'<div class="abs note" style="left:330px;top:{py+100}px;width:200px">Tooltip after 500 ms: full name + shortcut if one exists.</div>')
    out.append(note(560, py + 28, 840,
                    "Focus rule: the 2 px ring sits outside the control with a 2 px gap, so it never changes the fill. Containers that hold "
                    "focusable controls keep 4 px inner padding, otherwise ScrollContainer clips the ring. Keyboard focus only "
                    "(gui/common/show_focus_state_on_pointer_event = false). Popup hover row uses text2_sel for the shortcut.",
                    t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P0-3: REC contract (Voice Asset Maker)
# ------------------------------------------------------------------------------------------------
def rec_card(state: str) -> str:
    """380x150 recorder card after reference-voice-asset-maker-recorder-operator.svg and example 06."""
    random.seed(7)
    fname = '<span class="mono t12 muted">speech/s1_open_01_ru.wav</span>'
    if state == "error":
        frame_b = f"1px solid {t['error']}"
    else:
        frame_b = f"1px solid {t['selected']}"
    h = [f'<div style="position:relative;width:380px;height:150px;background:{t["surface"]};border:{frame_b}">']
    if state == "idle":
        status = f'<span class="mono t11 caps muted">Ready</span>'
    elif state == "active":
        status = f'<span class="row mono t11 caps" style="gap:6px;color:{t["accent_h"]}"><span style="width:8px;height:8px;background:{t["rec"]}"></span>Recording</span>'
    else:
        status = f'<span class="row mono t11 caps" style="gap:6px">{ic("circle-x",12,t["error"])}Error</span>'
    h.append(f'<div class="abs row" style="left:12px;top:10px;right:12px;justify-content:space-between">{fname}{status}</div>')
    # level meter well
    bars = []
    for i in range(44):
        if state == "active":
            v = 4 + int(abs(math.sin(i * 0.55)) * 22 * random.uniform(.5, 1))
            col = t["accent"]
        elif state == "idle":
            v, col = 2, t["border_subtle"]
        else:
            v, col = 2, t["dis_border"]
        bars.append(f'<div style="position:absolute;left:{6+i*7}px;bottom:{(36-v)//2}px;width:4px;height:{v}px;background:{col}"></div>')
    h.append(f'<div class="abs" style="left:12px;top:34px;width:320px;height:36px;background:{t["deep"]}">{"".join(bars)}</div>')
    # vertical level meter with dB ticks (peak)
    lvl = 0.72 if state == "active" else 0.0
    h.append(f'<div class="abs" style="left:340px;top:34px;width:8px;height:36px;background:{t["deep"]}">'
             f'<div class="abs" style="left:0;bottom:0;width:8px;height:{36*lvl}px;background:{t["accent"]}"></div>'
             f'<div class="abs" style="left:0;top:6px;width:8px;height:1px;background:{t["text2"]}"></div></div>'
             f'<span class="abs mono t11 muted" style="left:352px;top:30px">0</span>'
             f'<span class="abs mono t11 muted" style="left:352px;top:58px">-24</span>')
    # controls
    if state == "idle":
        h.append(f'<div class="abs" style="left:12px;top:96px"><div class="btn primary" style="width:200px;height:32px;justify-content:flex-start;gap:10px">'
                 f'<span style="width:10px;height:10px;border-radius:50%;background:{t["text"]}"></span>'
                 f'<span class="mono sb caps t12">Record take</span></div></div>'
                 f'<span class="abs mono t20" style="left:232px;top:98px;color:{t["text2"]}">00:00.00</span>')
    elif state == "active":
        h.append(f'<div class="abs row" style="left:12px;top:96px;width:200px;height:32px;background:{t["accent"]}">'
                 f'<div style="width:32px;height:32px;background:{t["rec"]};display:flex;align-items:center;justify-content:center;'
                 f'border-right:1px solid {t["base"]};flex:none"><span style="width:10px;height:10px;background:{t["deep"]}"></span></div>'
                 f'<span class="mono caps t12" style="color:{t["base"]};font-weight:700;margin-left:12px">Stop recording</span></div>'
                 f'<span class="abs mono t20" style="left:232px;top:98px;color:{t["text"]}">00:14.82</span>')
    else:
        h.append(f'<div class="abs row" style="left:12px;top:76px;width:356px;gap:8px;align-items:flex-start">'
                 f'{ic("mic-off",16,t["error"])}<div class="col"><span class="t14">Microphone disconnected</span>'
                 f'<span class="t12 muted">The take was saved up to 00:09.40.</span></div></div>'
                 f'<div class="abs row" style="left:12px;top:116px;gap:8px"><div class="btn secondary" style="height:28px">'
                 f'{ic("refresh-cw",14,t["icon"])}Retry</div><div class="btn ghost" style="height:28px">Choose input…</div></div>')
    h.append("</div>")
    return "".join(h)


def rec_contract() -> str:
    W, H = 1440, 1010
    out = [sheet(W, H, "Voice Asset Maker · REC contract (idle / active / error)",
                 "After the operator's reference recorder SVG and example 06. Idle has no red. Active: copper body, dark label, red module "
                 "with a dark stop square and a 1 px #161614 seam, timer, level. Error: surface + 1 px error border + icon + light text.")]
    states = [("idle", "IDLE"), ("active", "ACTIVE · RECORDING"), ("error", "ERROR · MIC DISCONNECTED")]
    modes = [("", "NORMAL"), ("cvd-deut", "DEUTERANOPIA"), ("cvd-prot", "PROTANOPIA"), ("cvd-trit", "TRITANOPIA"), ("gray", "GRAYSCALE")]
    for j, (_, sc) in enumerate(states):
        out.append(lbl(200 + j * 410, 92, sc, t["text"]))
    for i, (cls, cap) in enumerate(modes):
        y = 116 + i * 166
        out.append(lbl(40, y + 60, cap))
        for j, (st, _) in enumerate(states):
            out.append(f'<div class="abs {cls}" style="left:{200+j*410}px;top:{y}px">{rec_card(st)}</div>')
    out.append(note(40, 116 + 5 * 166 + 4, 1360,
                    "Channels that survive CVD and grayscale: idle = round dot + RECORD TAKE + grey timer; active = square stop glyph + "
                    "STOP RECORDING + moving level + running ivory timer + RECORDING label; error = × icon + mic-off + light reason text + "
                    "Retry. Red is never the only signal. Keyboard: the same button toggles record / stop and keeps focus; Esc does not stop "
                    "a take. Level meter: peak hold line at -6 dB, clipping is reported as text after the take.", t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P1: Inspector A / B
# ------------------------------------------------------------------------------------------------
RU_LONG = ("Вечерний туман опускается на мыс. В башне маяка слышен скрип тяжёлой двери — на пороге стоит поздний гость, "
           "промокший до нитки, и просит переждать шторм у огня.")
EN_LONG = "Evening mist settles over the cape. The heavy lighthouse door creaks open for a late visitor, soaked to the bone."
ACTOR_LONG = "Смотритель маяка Аркадий Вениаминович"


def counter(n, limit=200):
    if n > limit:
        return f'<span class="row mono t11" style="gap:4px;color:{t["text"]}">{ic("circle-x",12,t["error"])}{n} / {limit}</span>'
    if n >= limit * 0.9:
        return f'<span class="mono t11" style="color:{t["warn"]}">{n} / {limit}</span>'
    return f'<span class="mono t11 muted">{n} / {limit}</span>'


def inspector3(x, y, w, h, lang="ru", variant="B", ru_text=RU_LONG, en_text=EN_LONG, actor=ACTOR_LONG, scroll=0, sbar=True):
    ru = lang == "ru"
    L = (lambda en, r: r if ru else en)
    nru, nen = len(ru_text), len(en_text)
    chev = ic("chevron-down", 16)

    def area(txt, n, minh=72):
        err = " err" if n > 200 else ""
        return f'<div class="input area{err}" style="min-height:{minh}px;margin:4px 0 0">{txt}</div>'
    head = (f'<div class="row" style="gap:8px;margin-bottom:12px"><span class="chip" style="color:{NODE["SPEECH"][0]};'
            f'border-color:{NODE["SPEECH"][0]}">SPEECH</span><span class="mono t12 muted">s1_open_01</span></div>')
    ident = (f'<span class="cap">ID</span>'
             f'<div class="row" style="gap:8px;margin:4px 0 12px"><div class="input mono t12" style="flex:1;min-width:0">s1_open_01</div>'
             f'<div class="btn secondary">{L("Rename", "Переименовать")}</div></div>'
             f'<div class="row" style="gap:8px">'
             f'<div class="col" style="flex:3;gap:4px;min-width:0"><span class="cap">{L("Actor", "Актор")}</span>'
             f'<div class="input select"><span style="overflow:hidden;text-overflow:ellipsis">{actor}</span><span class="chev">{chev}</span></div></div>'
             f'<div class="col" style="flex:2;gap:4px;min-width:0"><span class="cap">{L("Emotion", "Эмоция")}</span>'
             f'<div class="input select"><span style="overflow:hidden;text-overflow:ellipsis">{L("None", "Нет")}</span><span class="chev">{chev}</span></div></div></div>')
    dia = (f'<div class="row" style="justify-content:space-between"><span class="cap">{L("Text", "Текст")} · RU</span>{counter(nru)}</div>'
           f'{area(ru_text, nru)}'
           f'<div class="row" style="justify-content:space-between;margin-top:12px"><span class="row" style="gap:8px">'
           f'<span class="cap">{L("Text", "Текст")} · EN</span><span class="chip" style="height:18px;color:{t["text2"]};'
           f'border-color:{t["border_subtle"]}">{L("Preview", "Превью")}</span></span>{counter(nen)}</div>'
           f'{area(en_text, nen)}')
    meta = (f'<span class="cap">{L("Notes", "Заметки")}</span>'
            f'<div class="input area" style="min-height:52px;margin:4px 0 12px">{L("Opening beat inside the lighthouse watch room.", "Вступление в вахтенной комнате маяка.")}</div>'
            f'<span class="cap">{L("Voice", "Озвучка")}</span><span class="t14 muted" style="margin-top:4px">'
            f'{L("No clips bound.", "Клипы не привязаны.")}</span>')
    if variant == "A":
        body = head + ident + '<div style="height:12px"></div>' + dia + '<div style="height:12px"></div>' + meta
    else:
        def grp(name, inner, first=False):
            return f'<div class="grp" style="margin-top:{0 if first else 16}px">{name}</div>{inner}'
        body = (head + grp(L("Identity", "Идентификация"), ident, True) + grp(L("Dialogue", "Диалог"), dia)
                + grp(L("Metadata", "Метаданные"), meta))
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:{t["surface"]};overflow:hidden">'
            f'<div class="strip" style="padding-left:4px"><div class="tab sel">{L("Inspector", "Инспектор")}</div>'
            f'<div class="tab">{L("Simulator", "Симулятор")}</div></div>'
            f'<div style="height:{h-40}px;overflow:hidden;position:relative"><div class="col" style="padding:12px 16px 12px 12px;'
            f'margin-top:{-scroll}px">{body}</div></div>'
            + (f'<div class="sbar" style="right:0;top:44px;height:{h-48}px"><i style="top:{4+scroll//3}px;height:{int((h-48)*0.72)}px"></i></div>'
               if sbar else "") + '</div>')


def inspector_ab() -> str:
    W, H = 1440, 900
    hh = 800 - 44 - 28
    out = [sheet(W, H, "Inspector · A (flat, Pass 2) vs B (grouped) at the 1280×800 width (320 px)",
                 "Same fields, same actions, same text-area width. B adds IDENTITY / DIALOGUE / METADATA headers (Mono 11 caps, text2, one "
                 "1 px divider, 16 px before a group) and no boxes. Long Russian text, long actor name, counter states.")]
    out.append(lbl(40, 92, f"A · flat (RU, {len(RU_LONG)} chars)", t["text"]))
    out.append(inspector3(40, 116, 320, hh, "ru", "A", sbar=False))
    out.append(lbl(400, 92, f"B · grouped (RU, {len(RU_LONG)} chars)", t["text"]))
    out.append(inspector3(400, 116, 320, hh, "ru", "B", sbar=False))
    over = RU_LONG + " Он называет себя лоцманом и знает имя смотрителя, хотя видит его впервые."
    out.append(lbl(760, 92, "B · over limit (RU) and ≥ 90 % (EN), scrolled", t["text"]))
    out.append(inspector3(760, 116, 320, hh, "ru", "B", ru_text=over,
                          en_text=EN_LONG + " He calls himself a pilot and knows the keeper's name, though they never met.",
                          ))
    out.append(note(1120, 116, 280,
                    "B is recommended: groups give the eye anchors without extra surfaces, cost 3 × 28 px of height and no width. "
                    "At 1280×800 the text areas keep the same 292 px width in both variants.<br><br>"
                    "Counter: text2 below 90 %, warn #E09B3E from 90 % (7.10:1), over the limit circle-x + ivory number + error border "
                    "on the field. PREVIEW is a neutral tag (A7). The actor name truncates with an ellipsis; tooltip shows the full name.<br><br>"
                    "Fields scroll as one column; the grabber is visible (#828078, 4.22:1).", t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P1: editor with 30+ episodes, tooltips, inspector B
# ------------------------------------------------------------------------------------------------
EP_EN = ["Prologue", "Episode 1", "The Keeper's Logbook", "Storm Over Cape Varden and the Night of the Broken Lens",
         "Episode 4", "Fog Bell", "Lantern Room", "Episode 7", "The Pilot", "Episode 9"]
EP_RU = ["Пролог", "Эпизод 1", "Журнал смотрителя", "Шторм над мысом Варден и ночь разбитой линзы",
         "Эпизод 4", "Туманный колокол", "Фонарная", "Эпизод 7", "Лоцман", "Эпизод 9"]


def left_panel3(top, h, lang, width, hover_row=None, tab_hover=None):
    ru = lang == "ru"
    names = EP_RU if ru else EP_EN
    tabs = "".join(f'<div class="itab{" sel" if i == 0 else ""}{" hover" if i == tab_hover else ""}">{ic(n,18)}</div>'
                   for i, n in enumerate(["clapperboard", "users", "variable", "square-terminal", "triangle-alert"]))
    rows = []
    sel_i = 3
    first = 0
    for i in range(first, 34):
        nm = names[i % len(names)] if i < len(names) else (f"Эпизод {i}" if ru else f"Episode {i}")
        nodes = (i * 17) % 61 + 4
        sel = i == sel_i
        hov = i == hover_row
        bg = t["selected"] if sel or hov else "transparent"
        bl = f"border-left:2px solid {t['accent']}" if sel else "border-left:2px solid transparent"
        cnt = t["text2_sel"] if sel or hov else t["text2"]
        rows.append(f'<div class="row" style="height:28px;margin:0 4px;background:{bg};{bl};padding:0 8px 0 6px;gap:8px">'
                    f'<span class="t14" style="flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">'
                    f'<span class="mono t12" style="color:{cnt}">{i:02d}</span>&nbsp; {nm}</span>'
                    f'<span class="mono t12" style="color:{cnt}">{nodes}</span></div>')
    form_h = 196
    list_h = h - 40 - 36 - form_h
    return (f'<div class="abs" style="left:0;top:{top}px;width:{width}px;height:{h}px;background:{t["surface"]}">'
            f'<div class="strip" style="padding-left:4px">{tabs}</div>'
            f'<div class="row" style="height:36px;padding:0 4px 0 12px;justify-content:space-between">'
            f'<span class="mono t11 caps">{"Эпизоды" if ru else "Episodes"} <span class="muted">34</span></span>'
            f'<div class="tool sm">{ic("plus",16)}</div></div>'
            f'<div style="height:{list_h}px;overflow:hidden;position:relative;padding-right:8px">{"".join(rows)}'
            f'<div class="sbar" style="right:0;top:0;height:{list_h}px"><i style="top:0;height:{int(list_h*list_h/(34*28))}px"></i></div></div>'
            f'<div class="abs col" style="left:0;bottom:0;width:{width}px;height:{form_h}px;padding:12px;gap:4px;background:{t["base"]};'
            f'border-top:1px solid {t["deep"]}">'
            f'<span class="cap">ID</span><div class="input mono t12">episode_03</div>'
            f'<span class="cap" style="margin-top:8px">{"Название" if ru else "Title"}</span>'
            f'<div class="input"><span style="overflow:hidden;text-overflow:ellipsis">{names[3]}</span></div>'
            f'<div class="row" style="justify-content:space-between;margin-top:12px">'
            f'<div class="btn primary">{"Применить" if ru else "Apply"}</div>'
            f'<div class="tool sm">{ic("trash-2",16,t["error"])}</div></div></div></div>')


def canvas_graph3(lang, text):
    ru = lang == "ru"
    out, wires = [], []
    n1, p1 = node3(24, 72, "START", "start", f'<div class="t14">{"Точка входа эпизода" if ru else "Episode entry point"}</div>', in_state=None)
    n2, p2 = node3(300, 72, "SPEECH", "s1_open_01", m.speech_body("Рассказчик" if ru else "Narrator", text), body_h=88, selected=True)
    n3, p3 = node3(576, 72, "CHOICE", "ch_door_01", rows=(["1. Открыть тяжёлую дверь", "2. Сначала проверить лампу"] if ru
                                                          else ["1. Open the heavy iron door", "2. Check the lamp first"]),
                   out_states=["connected", "free"])
    n4, p4 = node3(24, 320, "BRANCH", "br_lens_01", rows=["Amber lens", "else"])
    n5, p5 = node3(300, 300, "SET_VAR", "sv_trust_01", '<div class="mono t12">keeper_trust += 1</div>', live=True)
    n6, p6 = node3(576, 360, "END", "end_act_01", f'<div class="t14">{"Конец сценария" if ru else "End of scenario"}</div>', out_states=[None])
    out += [n1, n2, n3, n4, n5, n6]
    x1, y1 = p3["out0"]; x2, y2 = p4["in"]
    wires += [wire(p1["out0"], p2["in"], PORT_FLOW), wire(p2["out0"], p3["in"], PORT_FLOW),
              wire(p4["out0"], p5["in"], NODE["BRANCH"][0]), wire(p4["out1"], p6["in"], NODE["BRANCH"][0]),
              wire(p5["out0"], p6["in"], PORT_FLOW),
              (lambda d: f'<path d="{d}" fill="none" stroke="{t["deep"]}" stroke-width="4"/>'
                         f'<path d="{d}" fill="none" stroke="{NODE["CHOICE"][0]}" stroke-width="2"/>')(
                  f"M{x1} {y1} H{x1+8} V{276} H{x2-12} V{y2} H{x2}")]
    return svg(1000, 700, "".join(wires)) + "".join(out)


def canvas_toolbar3(lang):
    return m.canvas_toolbar(S[lang])


def status_bar3(w, h, lang):
    return m.status_bar(w, h, S[lang])


def editor3(w, h, lang="en", hover_row=None, tab_hover=None, overlay=""):
    s = S[lang]
    lw, rw = (260, 360) if w >= 1440 else (232, 320)
    cx, cw = lw + 1, w - lw - rw - 2
    ch = h - 44 - 28
    text = m.EN_TEXT if lang == "en" else m.RU_TEXT
    canv = (f'<div class="abs" style="left:{cx}px;top:44px;width:{cw}px;height:{ch}px;background:{t["deep"]};overflow:hidden">'
            f'{m.grid_bg(cw, ch, "dots", 0, 0)}{canvas_graph3(lang, text)}{canvas_toolbar3(lang)}'
            f'<div class="hbar" style="left:0;bottom:0;width:{cw-8}px"><i style="left:40px;width:{int(cw*0.55)}px"></i></div>'
            f'<div class="sbar" style="right:0;top:0;height:{ch-8}px"><i style="top:24px;height:{int(ch*0.6)}px"></i></div></div>')
    seams = (f'<div class="abs" style="left:{lw}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>'
             f'<div class="abs" style="left:{w-rw-1}px;top:44px;width:1px;height:{ch}px;background:{t["deep"]}"></div>')
    ins = inspector3(w - rw, 44, rw, ch, lang, "B", ru_text=m.RU_TEXT, en_text=m.EN_TEXT,
                     actor=("Рассказчик" if lang == "ru" else "Narrator"), sbar=False)
    return (f'<div class="abs" style="left:0;top:0;width:{w}px;height:{h}px;background:{t["base"]}">'
            f'{m.top_bar(w, s)}{left_panel3(44, ch, lang, lw, hover_row, tab_hover)}{canv}{ins}{seams}{status_bar3(w, h, lang)}</div>'
            + overlay)


def editor_en():
    ov = (f'<div class="tip" style="left:44px;top:88px">Actors</div>'
          f'<div class="tip" style="left:120px;top:234px">03&nbsp; {EP_EN[3]}<span class="k">55 nodes</span></div>')
    return editor3(1440, 960, "en", tab_hover=1, overlay=ov)


def editor_ru():
    ov = f'<div class="tip" style="left:120px;top:234px">03&nbsp; {EP_RU[3]}<span class="k">55 узлов</span></div>'
    return editor3(1440, 960, "ru", overlay=ov)


def editor_1280():
    return editor3(1280, 800, "en")


# ------------------------------------------------------------------------------------------------
# P1: Settings (On/Off principle, MCP states, RU at UI scale 1.5)
# ------------------------------------------------------------------------------------------------
MCP_STATES = {
    "off": ("plug", "text2", ("Off", "Выключен")),
    "starting": ("loader-circle", "text2", ("Starting…", "Запуск…")),
    "running": ("plug-zap", "ok", ("Running on 127.0.0.1:18765", "Работает на 127.0.0.1:18765")),
    "error": ("circle-x", "error", ("Error: port 18765 is busy", "Ошибка: порт 18765 занят")),
}


def mcp_hint(state, ru=False):
    icon, col, txt = MCP_STATES[state]
    tc = t["text"] if state == "error" else t["text2"]
    return f'<span class="row t12" style="gap:6px;color:{tc}">{ic(icon,12,t[col])}{txt[1] if ru else txt[0]}</span>'


def settings3(lang="en", mcp="off", focus_row=-1, max_body=None, scroll=0):
    ru = lang == "ru"
    L = (lambda en, r: r if ru else en)

    def row(i, title, hint, control, hint_html=None):
        hint_el = hint_html or (f'<span class="t12 muted">{hint}</span>' if hint else "")
        return (f'<div class="row" style="min-height:56px;padding:10px 4px;gap:24px;border-top:1px solid {t["border_subtle"]}">'
                f'<div class="col" style="flex:1;min-width:0"><span class="t14">{title}</span>{hint_el}</div>'
                f'<div class="row" style="width:240px;justify-content:flex-end;gap:12px;flex:none">'
                f'{control.replace("FOCUS", " focus" if i == focus_row else "")}</div></div>')

    def section(title, rows):
        return (f'<div style="margin-top:24px"><div class="row" style="height:32px;align-items:flex-end;padding-bottom:8px">'
                f'<span class="t16 sb">{title}</span></div>{rows}</div>')

    def sel(v):
        return (f'<div class="input selectFOCUS" style="width:240px"><span style="overflow:hidden;text-overflow:ellipsis">{v}</span>'
                f'<span class="chev">{ic("chevron-down",16)}</span></div>')

    def spin(v, err=False):
        return (f'<div class="input{" err" if err else ""}FOCUS" style="width:120px;justify-content:flex-end;padding-right:2px">'
                f'<span class="mono t12">{v}</span><span class="col" style="margin-left:6px;color:{t["icon"]}">'
                f'<span style="transform:rotate(180deg)">{ic("chevron-down",12)}</span>{ic("chevron-down",12)}</span></div>')

    def tog(on, disabled=False):
        lab = L("On", "Вкл") if on else L("Off", "Выкл")
        col = t["faint"] if disabled else (t["text"] if on else t["text2"])
        return (f'<span class="mono t12" style="color:{col}">{lab}</span>'
                f'<div class="toggle{" on" if on else ""}{" disabled" if disabled else ""}FOCUS"></div>')
    on = mcp in ("starting", "running", "error")
    general = (row(0, L("Interface language", "Язык интерфейса"),
                   L("Menus, buttons and messages. Scenario text is not affected.", "Меню, кнопки и сообщения. Текст сценария не меняется."),
                   sel("Русский" if ru else "English"))
               + row(1, L("Interface scale", "Масштаб интерфейса"), L("Auto follows the display scale.", "«Авто» берёт масштаб экрана."),
                     sel(L("150%", "150%")))
               + row(2, L("On startup", "При запуске"), "", sel(L("Reopen last project", "Открывать последний проект"))))
    canvas = (row(3, L("Snap step", "Шаг привязки"), L("Grid snapping is toggled on the canvas toolbar.",
                                                      "Привязка к сетке включается на панели холста."), spin("20 px"))
              + row(4, L("Show minimap on wide canvases", "Мини-карта на широком холсте"),
                    L("Auto-hidden when the canvas is under 900 px wide.", "Скрывается, если холст уже 900 px."), tog(True)))
    port_err = mcp == "error"
    mcpr = (row(5, L("Local MCP server", "Локальный MCP-сервер"), "", tog(on), mcp_hint(mcp, ru))
            + row(6, L("Port", "Порт"), L("Used the next time the server starts.", "Применяется при следующем запуске сервера."),
                  spin("18765", port_err))
            + row(7, L("Start on launch", "Запускать при старте"), L("Listens on 127.0.0.1 only.", "Слушает только 127.0.0.1."), tog(False)))
    body = (f'<div style="padding:0 20px 24px">{section(L("General", "Общие"), general)}'
            f'{section(L("Canvas", "Холст"), canvas)}{section("MCP", mcpr)}</div>')
    if max_body:
        body = (f'<div style="height:{max_body}px;overflow:hidden;position:relative"><div style="margin-top:{-scroll}px">{body}</div>'
                f'<div class="sbar" style="right:0;top:4px;height:{max_body-8}px"><i style="top:{8+scroll//2}px;height:{int(max_body*0.55)}px"></i></div></div>')
    footer = (f'<span class="row" style="gap:8px;min-width:0"><span class="t12 muted">{L("Saved automatically to", "Сохраняется автоматически в")} '
              f'<span class="mono">user://settings.cfg</span></span>'
              f'<span class="btn link t12" style="color:{t["accent_h"]}">{L("Open folder", "Открыть папку")}{ic("external-link",12)}</span></span>'
              f'<div class="btn primary" style="min-width:88px">{L("Close", "Закрыть")}</div>')
    return m.window(0, 0, 640, L("Settings", "Настройки"), body, footer)


def settings_sheet() -> str:
    W, H = 1440, 880
    out = [sheet(W, H, "Settings · On/Off principle and MCP server states",
                 "Setting toggles always show their value as On / Off next to the switch (one source of truth: user://settings.cfg). "
                 "The MCP server row is different: its runtime state lives in the hint, because server state ≠ toggle value.")]
    out.append(f'<div class="abs" style="left:40px;top:96px">{settings3("en", "error", focus_row=6)}</div>')
    out.append(lbl(720, 96, "MCP server row · states", t["text"]))
    for i, st in enumerate(["off", "starting", "running", "error"]):
        y = 124 + i * 92
        on = st != "off"
        tog = (f'<span class="mono t12" style="color:{t["text"] if on else t["text2"]}">{"On" if on else "Off"}</span>'
               f'<div class="toggle{" on" if on else ""}"></div>')
        out.append(f'<div class="abs row" style="left:720px;top:{y}px;width:600px;min-height:56px;padding:10px 12px;gap:24px;'
                   f'background:{t["surface"]};border:1px solid {t["border_subtle"]}">'
                   f'<div class="col" style="flex:1"><span class="t14">Local MCP server</span>{mcp_hint(st)}</div>'
                   f'<div class="row" style="gap:12px">{tog}</div></div>'
                   f'<span class="abs mono t11 caps muted" style="left:1336px;top:{y+20}px">{st}</span>')
    out.append(note(720, 504, 640,
                    "Off: toggle Off, hint plug + \"Off\". Starting: toggle On at once, hint loader + \"Starting…\" (status bar shows the same), "
                    "port field read-only until it settles. Running: plug-zap in ok colour + address. Error: toggle stays On (the user's "
                    "intent), hint circle-x + ivory reason, Port field gets the error border and focus moves to it; the status bar shows "
                    "\"MCP error\". Retry = toggle Off/On or change the port.<br><br>"
                    "On/Off labels: Mono 12, text2 when Off, ivory when On, faint when disabled. Value labels never replace the switch: "
                    "the knob position is the non-colour channel.", t["text"]))
    return "".join(out)


def settings_ru_scale() -> str:
    """RU settings at UI scale 1.5 on a 1280x800 window: logical 853x533."""
    lw, lh = 853, 533
    dlg_h = lh - 32
    body_h = dlg_h - 40 - 56 - 2
    dlg = settings3("ru", "running", max_body=body_h, scroll=60)
    inner = (f'<div class="abs" style="left:0;top:0;width:{lw}px;height:{lh}px;background:{t["base"]}">'
             f'{m.top_bar(lw, S["ru"]).replace("Cape Lighthouse", "").replace("demo_story.story.json", "")}'
             f'<div class="abs" style="left:0;top:0;width:{lw}px;height:{lh}px;background:rgba(17,17,15,.72)"></div>'
             f'<div class="abs" style="left:{(lw-640)//2}px;top:16px">{dlg}</div></div>')
    return (f'<div class="abs" style="left:0;top:0;width:{lw}px;height:{lh}px;transform:scale(1.5);transform-origin:0 0">{inner}</div>')


# ------------------------------------------------------------------------------------------------
# P1: About
# ------------------------------------------------------------------------------------------------
def about3() -> str:
    meta = [("Version", '<span class="mono t12" style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap">0.5.0-dev.20261210+g1a2b3c4d</span>'
                        f'<span class="chip" style="height:18px;margin-left:8px;color:{t["text2"]};border-color:{t["border_subtle"]};flex:none">dev</span>'),
            ("Engine", '<span class="mono t12">Godot 4.7.2</span>'),
            ("Platform", '<span class="mono t12">Linux · GL Compatibility</span>'),
            ("License", '<span class="t12">MIT</span>'),
            ("Fonts", '<span class="t12">IBM Plex, Archivo Black · SIL OFL 1.1</span>'),
            ("Icons", '<span class="t12">Lucide · ISC</span>'),
            ("Source", f'<span class="btn link t12" style="padding:0;color:{t["accent_h"]}">github.com/Castbolt/eva-creator{ic("external-link",12)}</span>')]
    rows = "".join(f'<div class="row" style="height:32px;padding:0 12px;{"border-top:1px solid "+t["border_subtle"] if i else ""}">'
                   f'<span class="t12 muted" style="width:96px;flex:none">{k}</span><span class="row" style="min-width:0;flex:1">{v}</span></div>'
                   for i, (k, v) in enumerate(meta))
    body = (f'<div style="padding:24px">'
            f'<div class="row" style="gap:20px;align-items:flex-start">{img(m.APP_MASTER, 64)}'
            f'<div class="col" style="gap:4px;padding-top:4px"><span class="t20 sb">Eva Creator</span>'
            f'<span class="t14 muted">Visual scenario editor for branching visual novels.</span></div></div>'
            f'<div style="margin-top:20px;background:{t["base"]};border:1px solid {t["border_subtle"]}">{rows}</div></div>')
    footer = (f'<div class="row" style="gap:10px">{img(m.CASTBOLT_MARK, 24)}<div class="col">'
              f'<span style="font-family:Archivo;font-size:14px;line-height:16px;letter-spacing:.02em">CASTBOLT</span>'
              f'<span class="mono t11 muted caps">Games &amp; dev tools</span></div></div>'
              f'<div class="row" style="gap:8px"><div class="btn secondary focus">{ic("copy",16,t["icon"])}Copy version info</div>'
              f'<div class="btn primary" style="min-width:88px">Close</div></div>')
    return m.window(0, 0, 480, "About Eva Creator", body, footer)


def about_page() -> str:
    W, H = 1440, 600
    return (sheet(W, H, "About · long dev version, keyboard focus on Copy",
                  "Source link verified: github.com/Castbolt/eva-creator is public (API 200, visibility public, MIT; product registry "
                  "says public), so the link stays. Tab order: Source link → Copy version info → Close; Esc closes.")
            + f'<div class="abs" style="left:40px;top:100px">{about3()}</div>'
            + note(560, 100, 820,
                   "Version row: Mono 12, single line, ellipsis if wider than the row; the full string is the tooltip and is what "
                   "Copy version info puts on the clipboard (version, engine, platform). A neutral \"dev\" tag marks pre-release builds "
                   "(A7: no accent on non-interactive tags).<br><br>Keyboard focus is shown on the Secondary button: the focus ring is "
                   "independent of the button state, and the Primary keeps its own look. After Copy: tooltip \"Copied\" for 1.5 s, focus "
                   "stays on the button.<br><br>If the repository ever becomes private, hide the Source row (do not show a dead link): "
                   "about_dialog.gd REPO_URL is the single switch.", t["text"]))


# ------------------------------------------------------------------------------------------------
# P1: Launcher scenarios (A8)
# ------------------------------------------------------------------------------------------------
NOTES_SHORT = ["Castbolt Product UI System v2 (warm graphite, Oxidized Copper / Deep Patina)",
               "Bundled SIL OFL 1.1 fonts: IBM Plex Sans, IBM Plex Mono Medium, Archivo Black",
               "7 node cards with a 3 px category stripe and a 16×16 square marker",
               "Separate interface language (EN/RU) and per-project scenario language"]
NOTES_LONG = NOTES_SHORT + ["Square 8×8 ports: outline when free, solid when linked",
                            "Inspector groups: Identity, Dialogue, Metadata",
                            "Settings saved to user://settings.cfg with On/Off labels",
                            "Local MCP server shows Starting / Running / Error in Settings and the status bar",
                            "Launcher: cancel a download, roll back without touching projects",
                            "Episode list keeps its scroll position after rename",
                            "Fixed: undo after deleting a link restored the wrong port",
                            "Fixed: About dialog version could not be copied on Wayland",
                            "Fixed: snap step ignored after changing interface scale",
                            "Docs: keyboard shortcuts page"]


def launcher3(state: str) -> str:
    """States: quick | full | critical | downloading | neterror | offline | uptodate | rollback | longlog."""
    hdr = (f'<div class="row" style="height:64px;padding:0 16px 0 24px;background:{t["raised"]};'
           f'border-bottom:1px solid {t["deep"]};justify-content:space-between">'
           f'<div class="row" style="gap:12px">{img(m.APP_SMALL, 32)}<div class="col"><span class="t16 sb">Eva Creator</span>'
           f'<span class="mono t11 muted">Launcher 1.2.0</span></div></div>'
           f'<div class="row" style="gap:16px"><div class="row" style="gap:8px">{img(m.CASTBOLT_MARK, 18)}'
           f'<span style="font-family:Archivo;font-size:12px;letter-spacing:.02em">CASTBOLT</span></div>{m.vsep(20)}'
           f'<div class="tool{" disabled" if state == "downloading" else ""}">{ic("refresh-cw",18)}</div></div></div>')
    upd_tag = (f'<span class="chip" style="color:{t["info"]};border-color:{t["info"]};gap:6px">{ic("download",12,t["info"])}Update available</span>')
    ok_tag = f'<span class="chip" style="color:{t["ok"]};border-color:{t["ok"]};gap:6px">{ic("check",12,t["ok"])}Up to date</span>'
    crit_tag = f'<span class="chip" style="color:{t["warn"]};border-color:{t["warn"]};gap:6px">{ic("triangle-alert",12,t["warn"])}Critical fix</span>'
    installed = "v0.4.0" if state in ("uptodate", "rollback", "longlog") else "v0.3.1"
    latest, latest_sub, tag = "v0.4.0", "stable", upd_tag
    kind = "quick update (PCK)"
    if state == "full":
        latest, latest_sub, kind = "v0.5.0-dev.1", "dev build · full download 38 MB", "full build"
    if state == "critical":
        tag = crit_tag
    if state in ("uptodate", "rollback", "longlog"):
        tag, kind = ok_tag, "full build"
    if state == "offline":
        latest, latest_sub, tag = "v0.4.0", "last checked 2 h ago", ""
    if state == "neterror":
        latest, latest_sub, tag = "—", "", ""
    if state == "downloading":
        tag = ""
    dev_on = state == "full"
    chan = (f'<span class="row" style="gap:12px"><div class="toggle{" on" if dev_on else ""}{" disabled" if state == "downloading" else ""}"></div>'
            f'<span class="t14">Include dev builds</span><span class="mono t12" style="color:{t["text"] if dev_on else t["text2"]}">'
            f'{"On" if dev_on else "Off"}</span></span>')
    rows = [("Installed", f'<span class="mono t14">{installed}</span><span class="t12 muted" style="margin-left:12px">{kind}</span>', ""),
            ("Latest", f'<span class="mono t14">{latest}</span><span class="t12 muted" style="margin-left:12px">{latest_sub}</span>', tag),
            ("Channel", chan, "")]
    table = "".join(f'<div class="row" style="height:40px;padding:0 16px;{"border-top:1px solid "+t["border_subtle"] if i else ""}">'
                    f'<span class="t12 muted" style="width:96px">{k}</span><span class="row" style="flex:1">{v}</span>{g}</div>'
                    for i, (k, v, g) in enumerate(rows))
    card = ""
    if state == "downloading":
        card = (f'<div class="col" style="background:{t["base"]};border:1px solid {t["border_subtle"]};padding:12px 16px;gap:8px">'
                f'<div class="row" style="justify-content:space-between"><span class="t14">Downloading v0.4.0 (quick update)</span>'
                f'<span class="mono t12 muted">12.4 / 38.0 MB · 33 % · 0:24 left</span></div>'
                f'<div class="prog"><i style="width:33%"></i></div></div>')
    elif state == "neterror":
        card = (f'<div class="row" style="background:{t["surface"]};border:1px solid {t["error"]};padding:10px 14px;gap:10px;align-items:flex-start">'
                f'{ic("circle-x",16,t["error"])}<div class="col"><span class="t14">Could not reach the release server</span>'
                f'<span class="t12 muted">Timed out after 15 s. Your installed version still works.</span></div></div>')
    elif state == "offline":
        card = (f'<div class="row" style="height:40px;padding:0 13px;background:{t["surface"]};border:1px solid {t["border_subtle"]};'
                f'border-left:3px solid {t["info"]};gap:10px">{ic("wifi-off",16,t["info"])}'
                f'<span class="t14">Offline. Showing the last known release.</span></div>')
    elif state == "critical":
        card = (f'<div class="row" style="padding:10px 13px;background:{t["surface"]};border:1px solid {t["border_subtle"]};'
                f'border-left:3px solid {t["warn"]};gap:10px;align-items:flex-start">{ic("triangle-alert",16,t["warn"])}'
                f'<div class="col"><span class="t14">v0.3.1 can lose unsaved links on autosave. Update before editing.</span>'
                f'<span class="t12 muted">Concept: needs a <span class="mono">critical</span> flag in the release metadata (data change, approval).</span></div></div>')
    elif state == "quick":
        card = (f'<div class="row" style="height:40px;padding:0 8px 0 13px;background:{t["surface"]};border:1px solid {t["border_subtle"]};'
                f'border-left:3px solid {t["info"]};gap:10px">{ic("info",16,t["info"])}<span class="t14" style="flex:1">Launcher 1.3.0 is available '
                f'<span class="muted">(you have 1.2.0)</span></span>'
                f'<span class="btn ghost t14" style="color:{t["accent_h"]}">Release page{ic("external-link",14,t["accent_h"])}</span></div>')
    notes = NOTES_LONG if state == "longlog" else NOTES_SHORT
    notes_html = "".join(f'<div class="row t14" style="gap:10px;align-items:flex-start;min-height:20px"><span style="width:4px;height:4px;'
                         f'background:{t["text2"]};margin-top:8px;flex:none"></span><span>{n}</span></div>' for n in notes)
    nh = 240 if state == "longlog" else None
    notes_box = (f'<div class="col" style="background:{t["base"]};border:1px solid {t["border_subtle"]};padding:12px 20px 12px 16px;gap:4px;'
                 f'position:relative;{f"height:{nh}px;overflow:hidden" if nh else ""}">{notes_html}'
                 + (f'<div class="sbar" style="right:2px;top:4px;height:{nh-8}px"><i style="top:0;height:{int((nh-8)*0.62)}px"></i></div>' if nh else "")
                 + '</div>')
    if state == "neterror":
        notes_box = f'<div class="t14 muted" style="padding:12px 0">Release notes are unavailable offline.</div>'
    ver = "v0.5.0-dev.1" if state == "full" else "v0.4.0"
    body = (f'<div class="col" style="padding:20px 24px;gap:16px">'
            f'<div style="background:{t["base"]};border:1px solid {t["border_subtle"]}">{table}</div>{card}'
            f'<div class="col" style="gap:8px"><div class="row" style="gap:8px"><span class="lbl">What\'s new</span>'
            f'<span class="mono t11">{ver}</span></div>{notes_box}</div></div>')
    P, Sx, G = "btn primary", "btn secondary", "btn ghost"
    b = {
        "quick": f'<div class="{P}">{ic("download",16)}Update to v0.4.0</div><div class="{Sx}">{ic("play",16,t["icon"])}Launch v0.3.1</div>',
        "full": f'<div class="{P}">{ic("play",16)}Launch v0.3.1</div><div class="{Sx}">{ic("download",16,t["icon"])}Download v0.5.0-dev.1</div>',
        "critical": f'<div class="{P}">{ic("download",16)}Update to v0.4.0</div><div class="{G}">Launch v0.3.1 anyway</div>',
        "downloading": f'<div class="btn primary disabled">{ic("play",16,t["faint"])}Launch v0.3.1</div><div class="{Sx} focus">{ic("x",16,t["icon"])}Cancel download</div>',
        "neterror": f'<div class="{P}">{ic("play",16)}Launch v0.3.1</div><div class="{Sx}">{ic("refresh-cw",16,t["icon"])}Retry</div>',
        "offline": f'<div class="{P}">{ic("play",16)}Launch v0.3.1</div><div class="{G}">{ic("refresh-cw",16,t["icon"])}Retry</div>',
        "uptodate": f'<div class="{P}">{ic("play",16)}Launch v0.4.0</div><div class="{G}">{ic("history",16,t["icon"])}Roll back to v0.3.1</div>',
        "rollback": f'<div class="{P}">{ic("play",16)}Launch v0.4.0</div><div class="{G} pressed">{ic("history",16,t["icon"])}Roll back to v0.3.1</div>',
        "longlog": f'<div class="{P}">{ic("play",16)}Launch v0.4.0</div><div class="{G}">{ic("history",16,t["icon"])}Roll back to v0.3.1</div>',
    }[state]
    chk = ic("check", 12, t["text"], 3)
    footer = (f'<div class="abs row" style="left:0;bottom:0;width:960px;height:64px;padding:0 24px;background:{t["base"]};'
              f'border-top:1px solid {t["deep"]};justify-content:space-between"><div class="row" style="gap:8px">{b}</div>'
              f'<div class="row" style="gap:20px"><span class="row" style="gap:8px"><div class="check on">{chk}</div>'
              f'<span class="t14">Close after launch</span></span><span class="row" style="gap:8px"><div class="check"></div>'
              f'<span class="t14">App menu shortcut</span></span></div></div>')
    html = (f'<div class="abs" style="left:0;top:0;width:960px;height:640px;background:{t["surface"]}">{hdr}{body}{footer}</div>')
    if state == "rollback":
        dlg_body = (f'<div class="col" style="padding:20px 24px;gap:8px"><span class="t14">v0.4.0 will be replaced by v0.3.1.</span>'
                    f'<span class="t14 muted">Projects and settings are not changed. You can update again at any time.</span></div>')
        dlg_footer = (f'<span></span><div class="row" style="gap:8px"><div class="btn ghost">Cancel</div>'
                      f'<div class="btn primary focus">{ic("history",16)}Roll back</div></div>')
        html += (f'<div class="abs" style="left:0;top:0;width:960px;height:640px;background:rgba(17,17,15,.72)"></div>'
                 f'<div class="abs" style="left:240px;top:210px">{m.window(0, 0, 480, "Roll back to v0.3.1?", dlg_body, dlg_footer)}</div>')
    return html


# ------------------------------------------------------------------------------------------------
# P2: grid dots
# ------------------------------------------------------------------------------------------------
def dots_svg(w, h, z, size, step=20, minor=None, major=None, hidpi=1):
    minor = minor or t["grid_minor"]
    major = major or t["border_subtle"]
    sp_ = step * z
    show_minor = sp_ >= 12
    els = []
    i = 0
    x = 0.0
    while x <= w + 1:
        j = 0
        y = 0.0
        while y <= h + 1:
            maj = (i % 5 == 0) and (j % 5 == 0)
            if maj or show_minor:
                c = major if maj else minor
                o = size / 2
                els.append(f'<rect x="{round(x - o + .5 * (size % 2 == 0), 2) if False else int(round(x)) - size // 2}" '
                           f'y="{int(round(y)) - size // 2}" width="{size}" height="{size}" fill="{c}"/>')
            j += 1
            y += sp_
        i += 1
        x += sp_
    return f'<svg width="{w}" height="{h}" style="position:absolute;left:0;top:0;shape-rendering:crispEdges">{"".join(els)}</svg>'


def grid_dots() -> str:
    W, H = 1440, 960
    zooms = [0.4, 0.8, 1.0, 1.5, 2.0]
    out = [sheet(W, H, "Grid dots · 1×1 / 2×2 / 3×3 screen px, step 20, zoom 40–200 %",
                 "Godot 4.7 DOTS are hard-coded 3×3 screen px and fade minor dots by clamp(zoom − 0.4): invisible at 40 %, 60 % at 100 %. "
                 "1×1 and 2×2 need a custom _draw (show_grid = false). Same colours in every panel: minor #1C1C19, major #33332E every 5 steps, minor hidden "
                 "when the screen step is under 12 px.")]
    for j, z in enumerate(zooms):
        out.append(lbl(160 + j * 252, 104, f"zoom {int(z*100)} % · step {20*z:g} px", t["text"]))
    for i, size in enumerate([1, 2, 3]):
        y = 128 + i * 196
        out.append(f'<div class="abs col" style="left:40px;top:{y+60}px;width:110px"><span class="t14 sb">{size}×{size} px</span>'
                   f'<span class="note">{"custom _draw" if size < 3 else "Godot DOTS size"}</span></div>')
        for j, z in enumerate(zooms):
            x = 160 + j * 252
            frag, _ = node3(int(30), int(40), "SPEECH", "s1", sp("Hi."), body_h=48, in_state="free", out_states=["free"])
            nd = (f'<div class="abs" style="left:0;top:0;width:{228}px;transform:scale({z});transform-origin:0 0">'
                  f'<div class="abs" style="left:0;top:0">{frag}</div></div>')
            out.append(f'<div class="abs" style="left:{x}px;top:{y}px;width:240px;height:180px;background:{t["deep"]};overflow:hidden;'
                       f'border:1px solid {t["border_subtle"]}">{dots_svg(240, 180, z, size)}'
                       f'<div class="abs" style="left:16px;top:16px">{nd}</div></div>')
    # HiDPI magnifier
    y = 128 + 3 * 196 + 8
    out.append(lbl(40, y, "Magnified 4× crop at zoom 100 % · on a 2× display each logical px = 2×2 device px", t["text"]))
    for i, size in enumerate([1, 2, 3]):
        x = 40 + i * 300
        dev = size * 2
        out.append(f'<div class="abs" style="left:{x}px;top:{y+24}px;width:280px;height:160px;background:{t["deep"]};overflow:hidden;'
                   f'border:1px solid {t["border_subtle"]}"><div style="position:absolute;left:0;top:0;width:70px;height:40px;'
                   f'transform:scale(4);transform-origin:0 0;image-rendering:pixelated">{dots_svg(70, 40, 1.0, size)}</div></div>'
                   f'<span class="abs mono t11 muted" style="left:{x}px;top:{y+190}px">{size}×{size} logical = {dev}×{dev} device px</span>')
    out.append(note(960, y + 24, 440,
                    "Recommendation: 2×2 logical (4×4 device on HiDPI), keeping #1C1C19 / #33332E. With these colours 1×1 minor dots are "
                    "practically invisible on a 1× display (1.11:1, one pixel) and vanish under screen-sharing compression; 3×3 (current "
                    "Godot) reads as texture at 80 % where the step is 16 px. Dots must scale "
                    "with the UI scale factor, not with the graph zoom. Final choice after implementation screenshots on 1× and 2× displays.",
                    t["text"]))
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P2: dense graph (40 nodes, all 7 types)
# ------------------------------------------------------------------------------------------------
def dense_graph():
    random.seed(11)
    types = ["START", "SPEECH", "SPEECH", "CHOICE", "SPEECH", "BRANCH", "SET_VAR", "SPEECH",
             "COMMAND", "SPEECH", "CHOICE", "SPEECH", "SET_VAR", "BRANCH", "SPEECH", "END"]
    cols, rows_n = 6, 7
    nodes, pos = [], {}
    k = 0
    for c in range(cols):
        for r in range(rows_n):
            if c == 0 and r > 0:
                ty = ["SPEECH", "SET_VAR", "COMMAND", "SPEECH", "SPEECH", "SET_VAR"][r - 1]
            elif c == 0:
                ty = "START"
            elif c == cols - 1:
                ty = "END" if r % 2 == 0 else "SPEECH"
            else:
                ty = types[(k * 5 + r) % len(types)]
                if ty in ("START", "END"):
                    ty = "SPEECH"
            k += 1
            pos[(c, r)] = ty
    html, wires = [], []
    pts = {}
    for (c, r), ty in pos.items():
        x, y = 24 + c * 276, 24 + r * 140
        nid = f"{ty.lower()[:2]}_{c}{r}"
        kw = {}
        if c == 0 and ty != "START":
            kw["in_state"] = "free"
        if (c, r) == (3, 2):
            kw["selected"] = True
        if (c, r) == (4, 1):
            kw["live"] = True
        if (c, r) == (5, 3):
            kw["mcp"] = True
        last = c == cols - 1
        if ty in ("CHOICE", "BRANCH"):
            rws = ["1. Go on", "2. Wait", "3. Leave"] if ty == "CHOICE" else ["flag set", "else"]
            outs = ["free" if last else "connected"] * len(rws)
            n, p = node3(x, y, ty, nid, rows=rws, out_states=outs, **kw)
        elif ty == "START":
            n, p = node3(x, y, ty, nid, '<div class="t14">Entry</div>', in_state=None, **kw)
        elif ty == "END":
            n, p = node3(x, y, ty, nid, '<div class="t14">End</div>', out_states=[None], **kw)
        elif ty == "SET_VAR":
            n, p = node3(x, y, ty, nid, '<div class="mono t12">trust += 1</div>', out_states=["free" if last else "connected"], **kw)
        elif ty == "COMMAND":
            n, p = node3(x, y, ty, nid, '<div class="t14">play_sfx bell</div>', out_states=["free" if last else "connected"], **kw)
        else:
            n, p = node3(x, y, ty, nid, sp("Line of dialogue here."), body_h=56, out_states=["free" if last else "connected"], **kw)
        html.append(n)
        pts[(c, r)] = (ty, p)
    for (c, r), (ty, p) in pts.items():
        if c == cols - 1:
            continue
        outs = [kk for kk in p if kk.startswith("out")]
        for i, o in enumerate(sorted(outs)):
            tr = (r + i + (1 if i else 0)) % rows_n if ty in ("CHOICE", "BRANCH") else r
            tgt = pts[(c + 1, tr)][1]
            if "in" not in tgt:
                tr = (tr + 1) % rows_n
                tgt = pts[(c + 1, tr)][1]
            col = NODE[ty][0] if ty in ("CHOICE", "BRANCH") else PORT_FLOW
            wires.append(wire(p[o], tgt["in"], col))
    return svg(2300, 900, "".join(wires)) + "".join(html)


def dense_view(w, h, z, cls="", ox=0, oy=0):
    g = dense_graph()
    return (f'<div class="abs {cls}" style="left:0;top:0;width:{w}px;height:{h}px;background:{t["deep"]};overflow:hidden">'
            f'{dots_svg(w, h, z, 2)}<div class="abs" style="left:{-ox*z}px;top:{-oy*z}px;width:2300px;height:1100px;transform:scale({z});'
            f'transform-origin:0 0">{g}</div></div>')


def dense_80() -> str:
    return (f'<div class="abs" style="left:0;top:0">{dense_view(1440, 900, 0.8)}</div>'
            f'<div class="abs lbl" style="left:12px;top:870px;background:{t["deep"]};padding:2px 6px;color:{t["text"]}">'
            f'Dense graph · 42 nodes, 7 types · zoom 80 % · selected br_32, LIVE sp_41, MCP sp_53 · all filled ports have links</div>')


def dense_quad(z) -> str:
    W, H = 1440, 1000
    crop = "" if z < 0.5 else " Crop at 80 %: columns 3–5 (BRANCH, COMMAND, END, SET_VAR, SPEECH, selected, LIVE, MCP); START and CHOICE are on page 16."
    out = [sheet(W, H, f"Dense graph · zoom {int(z*100)} % · normal / deuteranopia / protanopia / grayscale",
                 "Category stays readable through the header icon and the type word where stripe colours merge "
                 "(BRANCH vs SPEECH under deut ΔE 1.5; SPEECH vs SET_VAR in grayscale ΔL* 0.8). Ports: fill vs outline survives every mode." + crop)]
    ox = 0 if z < 0.5 else 276 * 3 - 12
    for i, (cls, cap) in enumerate([("", "NORMAL"), ("cvd-deut", "DEUTERANOPIA"), ("cvd-prot", "PROTANOPIA"), ("gray", "GRAYSCALE")]):
        x = 40 + (i % 2) * 690
        y = 108 + (i // 2) * 440
        out.append(lbl(x, y, cap, t["text"]))
        out.append(f'<div class="abs" style="left:{x}px;top:{y+20}px;width:670px;height:400px;border:1px solid {t["border_subtle"]};'
                   f'overflow:hidden">{dense_view(670, 400, z, cls, ox, 0)}</div>')
    return "".join(out)


# ------------------------------------------------------------------------------------------------
# P1: Bolt Notch in a dock, 1x / 2x, light / dark (reference only; real dock after implementation)
# ------------------------------------------------------------------------------------------------
def icon_dock() -> str:
    W, H = 1440, 640
    out = [sheet(W, H, "Bolt Notch · simulated dock and title bar, 1× and 2×, light and dark",
                 "Approved drawings, unchanged: 16 = micro16, 24–32 = small, 48+ = master. 2× panels use the drawing chosen for the "
                 "device size (16 logical → 32 device = small). Real dock / taskbar screenshots are an implementation acceptance item.")]
    panels = [("#11110F", "DARK DOCK", "#99978E"), ("#E9E6DE", "LIGHT DOCK", "#4A4943")]
    for i, (bg, cap, fg) in enumerate(panels):
        y = 100 + i * 260
        out.append(f'<div class="abs" style="left:40px;top:{y}px;width:1360px;height:230px;background:{bg};border:1px solid {t["border_subtle"]}">'
                   f'<span class="abs mono t11" style="left:12px;top:8px;color:{fg}">{cap}</span>')
        cells = []
        for scale in (1, 2):
            for sz in (16, 24, 32, 48):
                dev = sz * scale
                src = m.APP_16 if dev <= 16 else (m.APP_SMALL if dev <= 32 else m.APP_MASTER)
                srcn = "micro16" if dev <= 16 else ("small" if dev <= 32 else "master")
                cells.append(f'<div class="col" style="align-items:center;gap:8px;width:150px">'
                             f'<div style="height:100px;display:flex;align-items:flex-end">{img(src, dev)}</div>'
                             f'<span class="mono t11" style="color:{fg}">{sz} @{scale}× = {dev} px · {srcn}</span></div>')
        out.append(f'<div class="abs row" style="left:20px;top:40px;gap:16px">{"".join(cells)}</div></div>')
    return "".join(out)


# ------------------------------------------------------------------------------------------------
def pages() -> dict[str, tuple[int, int, str]]:
    return {
        "01_contrast_fixes": (1440, 1010, contrast_fixes()),
        "02_component_sheet": (1440, 1160, component_sheet3()),
        "03_ports_controlled": (1440, 1560, ports_controlled()),
        "04_hit_area_zoom": (1440, 1240, hit_zoom()),
        "05_node_state_combos": (1440, 720, node_combos()),
        "06_rec_contract": (1440, 1010, rec_contract()),
        "07_inspector_ab_1280": (1440, 900, inspector_ab()),
        "08_editor_1440x960_en": (1440, 960, editor_en()),
        "09_editor_1440x960_ru": (1440, 960, editor_ru()),
        "10_editor_1280x800_en": (1280, 800, editor_1280()),
        "11_settings_states": (1440, 880, settings_sheet()),
        "12_settings_ru_scale150_1280x800": (1280, 800, settings_ru_scale()),
        "13_about": (1440, 600, about_page()),
        "14a_launcher_quick_update": (960, 640, launcher3("quick")),
        "14b_launcher_full_dev_update": (960, 640, launcher3("full")),
        "14c_launcher_critical_concept": (960, 640, launcher3("critical")),
        "14d_launcher_downloading": (960, 640, launcher3("downloading")),
        "14e_launcher_network_error": (960, 640, launcher3("neterror")),
        "14f_launcher_offline": (960, 640, launcher3("offline")),
        "14g_launcher_uptodate": (960, 640, launcher3("uptodate")),
        "14h_launcher_rollback_confirm": (960, 640, launcher3("rollback")),
        "14i_launcher_long_changelog": (960, 640, launcher3("longlog")),
        "15_grid_dots": (1440, 960, grid_dots()),
        "16_dense_graph_80": (1440, 900, dense_80()),
        "17_dense_graph_80_cvd": (1440, 1000, dense_quad(0.8)),
        "18_dense_graph_40_cvd": (1440, 1000, dense_quad(0.4)),
        "19_icon_dock_1x_2x": (1440, 640, icon_dock()),
    }
