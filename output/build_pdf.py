"""Convert markdown SOP files to clean PDF using fpdf2."""
import re
from fpdf import FPDF

def md_to_pdf(md_path, pdf_path, title):
    with open(md_path, "r", encoding="utf-8") as f:
        text = f.read()

    pdf = FPDF(orientation="P", unit="mm", format="A4")
    pdf.set_auto_page_break(auto=True, margin=15)
    pdf.add_page()
    pdf.set_margins(15, 15, 15)

    lines = text.split("\n")
    in_table = False
    table_rows = []

    def flush_table():
        nonlocal table_rows
        if not table_rows:
            return
        # Filter separator rows like |---|---|
        rows = [r for r in table_rows if not re.match(r"^\s*\|?\s*[-: ]+\s*\|", r) or r.count("|") < 2 or not all(re.match(r"^[-: ]+$", c.strip()) for c in r.strip().strip("|").split("|"))]
        # Simpler: skip rows that are just dashes
        clean = []
        for r in table_rows:
            cells = [c.strip() for c in r.strip().strip("|").split("|")]
            if all(set(c) <= set("-: ") for c in cells if c):
                continue
            clean.append(cells)
        if not clean:
            table_rows = []
            return
        ncol = max(len(r) for r in clean)
        page_w = pdf.w - 2 * pdf.l_margin
        col_w = page_w / ncol
        pdf.set_font("Helvetica", "B", 9)
        for j, c in enumerate(clean[0]):
            txt = _safe(c)
            pdf.cell(col_w, 7, txt[:max(1,int(col_w*0.55))], border=1, align="L", new_x="RIGHT", new_y="TOP")
        pdf.ln()
        pdf.set_font("Helvetica", "", 9)
        for row in clean[1:]:
            for j in range(ncol):
                cell = row[j] if j < len(row) else ""
                txt = _safe(cell)
                pdf.cell(col_w, 6, txt[:max(1,int(col_w*0.55))], border=1, align="L", new_x="RIGHT", new_y="TOP")
            pdf.ln()
        pdf.ln(2)
        table_rows = []

    def _safe(s):
        # fpdf2 with core fonts: replace unicode that latin-1 can't handle
        s = (s.replace("→", "->").replace("≥", ">=").replace("≤", "<=")
                 .replace("—", "-").replace("–", "-").replace("…", "...")
                 .replace("•", "*").replace("✅", "[X]").replace("❌", "[ ]")
                 .replace("▲", "^").replace("▼", "v"))
        s = s.encode("latin-1", "replace").decode("latin-1")
        # break super long unbroken tokens (incl. underscores) to avoid FPDF overflow
        out = []
        for w in s.split(" "):
            if len(w) >= 60:
                # break every 50 chars
                out.append(" ".join(w[i:i+50] for i in range(0, len(w), 50)))
            else:
                out.append(w)
        return " ".join(out)

    # Title
    pdf.set_font("Helvetica", "B", 16)
    pdf.cell(0, 10, _safe(title), ln=True, align="C")
    pdf.ln(3)
    pdf.set_draw_color(180, 180, 180)
    pdf.line(15, pdf.get_y(), pdf.w - 15, pdf.get_y())
    pdf.ln(4)

    for raw in lines:
        line = raw.rstrip()
        pdf.set_x(pdf.l_margin)
        # Table detection
        if line.strip().startswith("|") and line.count("|") >= 2:
            in_table = True
            table_rows.append(line)
            continue
        elif in_table:
            flush_table()
            in_table = False

        if not line.strip():
            pdf.ln(2)
            continue

        # Headings
        if line.startswith("# "):
            pdf.set_font("Helvetica", "B", 14)
            pdf.ln(2)
            pdf.multi_cell(0, 7, _safe(line[2:]))
            pdf.ln(1)
        elif line.startswith("## "):
            pdf.set_font("Helvetica", "B", 12)
            pdf.ln(2)
            pdf.multi_cell(0, 6, _safe(line[3:]))
        elif line.startswith("### "):
            pdf.set_font("Helvetica", "B", 11)
            pdf.multi_cell(0, 5, _safe(line[4:]))
        elif line.startswith("#### "):
            pdf.set_font("Helvetica", "B", 10)
            pdf.multi_cell(0, 5, _safe(line[5:]))
        elif line.strip().startswith("```"):
            continue  # skip code fences
        elif line.strip().startswith("> "):
            pdf.set_font("Helvetica", "I", 9)
            pdf.set_text_color(80, 80, 80)
            pdf.multi_cell(0, 5, "  " + _safe(line.strip()[2:]))
            pdf.set_text_color(0, 0, 0)
        elif line.strip().startswith("---"):
            pdf.ln(1)
            pdf.line(15, pdf.get_y(), pdf.w - 15, pdf.get_y())
            pdf.ln(2)
        elif re.match(r"^\s*[-*]\s", line):
            pdf.set_font("Helvetica", "", 10)
            pdf.multi_cell(0, 5, "  - " + _safe(re.sub(r"^\s*[-*]\s", "", line)))
        elif re.match(r"^\s*\d+\.\s", line):
            pdf.set_font("Helvetica", "", 10)
            pdf.multi_cell(0, 5, "  " + _safe(line.strip()))
        else:
            pdf.set_font("Helvetica", "", 10)
            txt = re.sub(r"\*\*(.+?)\*\*", r"\1", line)
            txt = re.sub(r"`([^`]+)`", r"\1", txt)
            txt = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1 (\2)", txt)
            # break super long unbroken tokens
            safe_txt = " ".join([w if len(w) < 60 else w[:60] + "..." for w in _safe(txt).split(" ")])
            pdf.multi_cell(0, 5, safe_txt)

    if in_table:
        flush_table()

    pdf.output(pdf_path)
    print(f"OK: {pdf_path}")


md_to_pdf("/app/output/Golden_Antelier_V2_SOP.md",
          "/app/output/Golden_Antelier_V2_SOP.pdf",
          "Golden Antelier V2 - EA SOP")

md_to_pdf("/app/output/Golden_Antelier_V2_Manual_SOP.md",
          "/app/output/Golden_Antelier_V2_Manual_SOP.pdf",
          "Manual Trade SOP - Golden Antelier V2")
