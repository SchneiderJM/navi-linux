#!/usr/bin/env python3
"""Render daily_driver_readiness.md to a standalone colour-coded HTML preview."""
from pathlib import Path
import html
import re

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
MD = DOCS / "daily_driver_readiness.md"
OUT = DOCS / "daily_driver_readiness.html"


def inline(text):
    parts = text.split("`")
    out = []
    for i, part in enumerate(parts):
        if i % 2 == 1:
            out.append("<code>" + html.escape(part) + "</code>")
        else:
            s = html.escape(part)
            s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
            s = re.sub(r"\*(.+?)\*", r"<em>\1</em>", s)
            out.append(s)
    return "".join(out)


def status_class(cell_text):
    t = cell_text.strip()
    if t == "Working":
        return "status-working"
    if t in ("Partial", "Untested"):
        return "status-warn"
    if t in ("Not implemented", "Not working"):
        return "status-bad"
    if t.startswith("Deferred") or t.startswith("N/A"):
        return "status-muted"
    return None


def status_cell(cell):
    cls = status_class(cell)
    inner = inline(cell)
    if cls:
        return (
            f'<td class="status-cell {cls}">'
            f'<span class="status-badge {cls}">{inner}</span></td>'
        )
    return f"<td>{inner}</td>"


def render():
    md = MD.read_text().splitlines()
    html_lines = []
    i = 0
    in_ul = False
    in_ol = False
    para = []

    def close_lists():
        nonlocal in_ul, in_ol
        if in_ul:
            html_lines.append("</ul>")
            in_ul = False
        if in_ol:
            html_lines.append("</ol>")
            in_ol = False

    def flush_para():
        nonlocal para
        if para:
            html_lines.append("<p>" + inline(" ".join(para)) + "</p>")
            para = []

    while i < len(md):
        stripped = md[i].strip()

        if (
            stripped.startswith("|")
            and i + 1 < len(md)
            and re.match(r"^\s*\|[\s:|-]+\|\s*$", md[i + 1])
        ):
            flush_para()
            close_lists()
            header = [c.strip() for c in stripped.strip("|").split("|")]
            html_lines.append("<table>")
            html_lines.append(
                "<thead><tr>"
                + "".join(f"<th>{inline(c)}</th>" for c in header)
                + "</tr></thead>"
            )
            html_lines.append("<tbody>")
            i += 2
            while i < len(md) and md[i].strip().startswith("|"):
                row = [c.strip() for c in md[i].strip().strip("|").split("|")]
                cells = []
                for idx, c in enumerate(row):
                    if idx == 1 and status_class(c):
                        cells.append(status_cell(c))
                    else:
                        cells.append(f"<td>{inline(c)}</td>")
                html_lines.append("<tr>" + "".join(cells) + "</tr>")
                i += 1
            html_lines.append("</tbody></table>")
            continue

        if not stripped:
            flush_para()
            close_lists()
            i += 1
            continue

        m = re.match(r"^(#{1,6})\s+(.*)$", stripped)
        if m:
            flush_para()
            close_lists()
            level = len(m.group(1))
            html_lines.append(f"<h{level}>{inline(m.group(2))}</h{level}>")
            i += 1
            continue

        m = re.match(r"^-\s+(.*)$", stripped)
        if m:
            flush_para()
            if in_ol:
                html_lines.append("</ol>")
                in_ol = False
            if not in_ul:
                html_lines.append("<ul>")
                in_ul = True
            html_lines.append("<li>" + inline(m.group(1)) + "</li>")
            i += 1
            continue

        m = re.match(r"^\d+\.\s+(.*)$", stripped)
        if m:
            flush_para()
            if in_ul:
                html_lines.append("</ul>")
                in_ul = False
            if not in_ol:
                html_lines.append("<ol>")
                in_ol = True
            html_lines.append("<li>" + inline(m.group(1)) + "</li>")
            i += 1
            continue

        para.append(stripped)
        i += 1

    flush_para()
    close_lists()

    body = "\n".join(html_lines)
    doc = f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Navi daily-driver readiness matrix</title>
<style>
  :root {{ color-scheme: light dark; }}
  body {{
    font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif;
    line-height: 1.45;
    max-width: 1150px;
    margin: 0 auto;
    padding: 2rem 1.5rem 4rem;
    color: #1f2328;
    background: #ffffff;
  }}
  h1 {{ font-size: 1.9rem; margin-top: 0; border-bottom: 2px solid #d0d7de; padding-bottom: .35rem; }}
  h2 {{ font-size: 1.35rem; margin-top: 2rem; border-bottom: 1px solid #d8dee4; padding-bottom: .25rem; }}
  h3 {{ font-size: 1.1rem; margin-top: 1.5rem; }}
  p, li {{ font-size: 0.95rem; }}
  code {{
    font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
    font-size: 0.88em;
    background: #f3f4f6;
    border: 1px solid #e5e7eb;
    border-radius: 4px;
    padding: 0.08em 0.3em;
  }}
  table {{
    width: 100%;
    border-collapse: collapse;
    margin: 0.75rem 0 1.5rem;
    font-size: 0.9rem;
    display: table;
  }}
  th, td {{
    border: 1px solid #d0d7de;
    padding: 0.42rem 0.55rem;
    vertical-align: top;
    text-align: left;
  }}
  th {{ background: #f6f8fa; font-weight: 600; }}
  tbody tr:nth-child(even) {{ background: #fbfcfd; }}
  tbody tr:hover {{ background: #f0f7ff; }}
  ul, ol {{ padding-left: 1.5rem; }}

  .status-cell {{ white-space: nowrap; }}
  .status-badge {{
    display: inline-block;
    padding: 0.12rem 0.45rem;
    border-radius: 999px;
    font-weight: 600;
    font-size: 0.82rem;
    border: 1px solid transparent;
  }}
  .status-working .status-badge,
  .status-badge.status-working {{
    background: #dcfce7;
    color: #166534;
    border-color: #86efac;
  }}
  .status-warn .status-badge,
  .status-badge.status-warn {{
    background: #fef3c7;
    color: #92400e;
    border-color: #fcd34d;
  }}
  .status-bad .status-badge,
  .status-badge.status-bad {{
    background: #fee2e2;
    color: #991b1b;
    border-color: #fca5a5;
  }}
  .status-muted .status-badge,
  .status-badge.status-muted {{
    background: #e5e7eb;
    color: #374151;
    border-color: #cbd5e1;
  }}
  .status-cell.status-working {{ background: #f0fdf4; }}
  .status-cell.status-warn {{ background: #fffbeb; }}
  .status-cell.status-bad {{ background: #fef2f2; }}
  .status-cell.status-muted {{ background: #f3f4f6; }}

  @media (max-width: 700px) {{
    body {{ padding: 1rem; }}
    table {{ font-size: 0.82rem; }}
    th, td {{ padding: 0.3rem; }}
  }}
  @media (prefers-color-scheme: dark) {{
    body {{ color: #e6edf3; background: #0d1117; }}
    h1, h2 {{ border-color: #30363d; }}
    code {{ background: #161b22; border-color: #30363d; }}
    th, td {{ border-color: #30363d; }}
    th {{ background: #161b22; }}
    tbody tr:nth-child(even) {{ background: #11161d; }}
    tbody tr:hover {{ background: #1b2430; }}
    .status-cell.status-working {{ background: #0f2a1b; }}
    .status-cell.status-warn {{ background: #2b2410; }}
    .status-cell.status-bad {{ background: #2d1416; }}
    .status-cell.status-muted {{ background: #1b2027; }}
    .status-badge.status-working {{ background: #14532d; color: #bbf7d0; border-color: #166534; }}
    .status-badge.status-warn {{ background: #78350f; color: #fde68a; border-color: #92400e; }}
    .status-badge.status-bad {{ background: #7f1d1d; color: #fecaca; border-color: #991b1b; }}
    .status-badge.status-muted {{ background: #374151; color: #e5e7eb; border-color: #4b5563; }}
  }}
</style>
</head>
<body>
{body}
</body>
</html>
'''
    OUT.write_text(doc)
    print(f"Wrote {OUT} ({len(doc)} bytes)")


if __name__ == "__main__":
    render()
