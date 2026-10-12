import os
import zipfile
import html

# Helper for XML escaping
def esc(text):
    if text is None:
        return ""
    return html.escape(str(text), quote=True)

class DocxGenerator:
    def __init__(self):
        self.paragraphs = []
        self.doc_rels = [
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>',
            '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/header" Target="header1.xml"/>',
            '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/>',
        ]
        
    def add_p(self, text, style="Normal", align="left", space_before=100, space_after=120, line_spacing=276, bold=False, italic=False, color="1E293B", size=22):
        jc = f'<w:jc w:val="{align}"/>' if align != "left" else ""
        rPr = f'<w:rPr>'
        if bold: rPr += '<w:b/>'
        if italic: rPr += '<w:i/>'
        if color: rPr += f'<w:color w:val="{color}"/>'
        if size: rPr += f'<w:sz w:val="{size}"/>'
        rPr += '</w:rPr>'
        
        xml = f'''<w:p>
  <w:pPr>
    <w:spacing w:before="{space_before}" w:after="{space_after}" w:line="{line_spacing}" w:lineRule="auto"/>
    {jc}
  </w:pPr>
  <w:r>
    {rPr}
    <w:t xml:space="preserve">{esc(text)}</w:t>
  </w:r>
</w:p>'''
        self.paragraphs.append(xml)

    def add_runs_p(self, runs, align="left", space_before=100, space_after=120, line_spacing=276):
        # runs is list of dict: {"text": str, "bold": bool, "italic": bool, "color": str, "size": int, "font": str, "code": bool}
        jc = f'<w:jc w:val="{align}"/>' if align != "left" else ""
        runs_xml = ""
        for r in runs:
            rPr = '<w:rPr>'
            if r.get("bold"): rPr += '<w:b/>'
            if r.get("italic"): rPr += '<w:i/>'
            color = r.get("color", "1E293B")
            if color: rPr += f'<w:color w:val="{color}"/>'
            size = r.get("size", 22)
            if size: rPr += f'<w:sz w:val="{size}"/>'
            font = r.get("font", "Calibri")
            if r.get("code"):
                font = "Consolas"
                rPr += '<w:shd w:fill="F1F5F9" w:val="clear"/>'
            rPr += f'<w:rFonts w:ascii="{font}" w:hAnsi="{font}"/>'
            rPr += '</w:rPr>'
            runs_xml += f'''<w:r>
  {rPr}
  <w:t xml:space="preserve">{esc(r.get("text", ""))}</w:t>
</w:r>'''

        xml = f'''<w:p>
  <w:pPr>
    <w:spacing w:before="{space_before}" w:after="{space_after}" w:line="{line_spacing}" w:lineRule="auto"/>
    {jc}
  </w:pPr>
  {runs_xml}
</w:p>'''
        self.paragraphs.append(xml)

    def add_h1(self, text):
        self.paragraphs.append(f'''<w:p>
  <w:pPr>
    <w:pBdr>
      <w:bottom w:val="single" w:sz="18" w:space="8" w:color="0D9488"/>
    </w:pBdr>
    <w:spacing w:before="360" w:after="160" w:line="320" w:lineRule="auto"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI Semibold" w:hAnsi="Segoe UI Semibold"/>
      <w:b/>
      <w:color w:val="0F172A"/>
      <w:sz w:val="34"/>
    </w:rPr>
    <w:t>{esc(text)}</w:t>
  </w:r>
</w:p>''')

    def add_h2(self, text):
        self.paragraphs.append(f'''<w:p>
  <w:pPr>
    <w:spacing w:before="260" w:after="120" w:line="300" w:lineRule="auto"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI Semibold" w:hAnsi="Segoe UI Semibold"/>
      <w:b/>
      <w:color w:val="0D9488"/>
      <w:sz w:val="28"/>
    </w:rPr>
    <w:t>{esc(text)}</w:t>
  </w:r>
</w:p>''')

    def add_h3(self, text):
        self.paragraphs.append(f'''<w:p>
  <w:pPr>
    <w:spacing w:before="180" w:after="80" w:line="280" w:lineRule="auto"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI Semibold" w:hAnsi="Segoe UI Semibold"/>
      <w:b/>
      <w:color w:val="1E293B"/>
      <w:sz w:val="24"/>
    </w:rPr>
    <w:t>{esc(text)}</w:t>
  </w:r>
</w:p>''')

    def add_bullet(self, bold_prefix, text, level=0):
        indent = 360 + (level * 360)
        hanging = 240
        xml = f'''<w:p>
  <w:pPr>
    <w:ind w:left="{indent}" w:hanging="{hanging}"/>
    <w:spacing w:before="40" w:after="80" w:line="260" w:lineRule="auto"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
      <w:color w:val="0D9488"/>
      <w:b/>
    </w:rPr>
    <w:t>• </w:t>
  </w:r>
  <w:r>
    <w:rPr>
      <w:b/>
      <w:color w:val="0F172A"/>
      <w:sz w:val="22"/>
    </w:rPr>
    <w:t>{esc(bold_prefix)}: </w:t>
  </w:r>
  <w:r>
    <w:rPr>
      <w:color w:val="334155"/>
      <w:sz w:val="22"/>
    </w:rPr>
    <w:t>{esc(text)}</w:t>
  </w:r>
</w:p>'''
        self.paragraphs.append(xml)

    def add_callout(self, title, body_text, border_color="0D9488", bg_color="F8FAFC"):
        xml = f'''<w:p>
  <w:pPr>
    <w:pBdr>
      <w:left w:val="single" w:sz="36" w:space="15" w:color="{border_color}"/>
    </w:pBdr>
    <w:shd w:val="clear" w:fill="{bg_color}"/>
    <w:spacing w:before="160" w:after="60" w:line="280" w:lineRule="auto"/>
    <w:ind w:left="240" w:right="240"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:rFonts w:ascii="Segoe UI Semibold" w:hAnsi="Segoe UI Semibold"/>
      <w:b/>
      <w:color w:val="{border_color}"/>
      <w:sz w:val="22"/>
    </w:rPr>
    <w:t>{esc(title)}</w:t>
  </w:r>
</w:p>
<w:p>
  <w:pPr>
    <w:pBdr>
      <w:left w:val="single" w:sz="36" w:space="15" w:color="{border_color}"/>
    </w:pBdr>
    <w:shd w:val="clear" w:fill="{bg_color}"/>
    <w:spacing w:before="0" w:after="160" w:line="260" w:lineRule="auto"/>
    <w:ind w:left="240" w:right="240"/>
  </w:pPr>
  <w:r>
    <w:rPr>
      <w:color w:val="334155"/>
      <w:sz w:val="21"/>
    </w:rPr>
    <w:t>{esc(body_text)}</w:t>
  </w:r>
</w:p>'''
        self.paragraphs.append(xml)

    def add_table(self, headers, rows, col_widths, col_aligns=None):
        # col_widths in twips (e.g., [1200, 2000, 3000, ...])
        total_width = sum(col_widths)
        if col_aligns is None:
            col_aligns = ["left"] * len(headers)
            
        grid_xml = "".join([f'<w:gridCol w:w="{w}"/>' for w in col_widths])
        
        # Header Row
        header_cells = []
        for i, h in enumerate(headers):
            w = col_widths[i]
            align = col_aligns[i]
            jc = f'<w:jc w:val="{align}"/>' if align != "left" else ""
            cell_xml = f'''<w:tc>
  <w:tcPr>
    <w:tcW w:w="{w}" w:type="dxa"/>
    <w:shd w:val="clear" w:fill="1E293B"/>
    <w:tcMar>
      <w:top w:w="120" w:type="dxa"/>
      <w:bottom w:w="120" w:type="dxa"/>
      <w:left w:w="140" w:type="dxa"/>
      <w:right w:w="140" w:type="dxa"/>
    </w:tcMar>
    <w:vAlign w:val="center"/>
  </w:tcPr>
  <w:p>
    <w:pPr>
      <w:spacing w:before="40" w:after="40" w:line="240" w:lineRule="auto"/>
      {jc}
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI Semibold" w:hAnsi="Segoe UI Semibold"/>
        <w:b/>
        <w:color w:val="FFFFFF"/>
        <w:sz w:val="20"/>
      </w:rPr>
      <w:t>{esc(h)}</w:t>
    </w:r>
  </w:p>
</w:tc>'''
            header_cells.append(cell_xml)
            
        header_tr = f'''<w:tr>
  <w:trPr>
    <w:tblHeader/>
    <w:cantSplit/>
  </w:trPr>
  {"".join(header_cells)}
</w:tr>'''

        # Body Rows
        body_trs = []
        for r_idx, row in enumerate(rows):
            is_even = (r_idx % 2 == 1)
            bg = "F8FAFC" if is_even else "FFFFFF"
            cells_xml = []
            for c_idx, val in enumerate(row):
                w = col_widths[c_idx]
                align = col_aligns[c_idx] if c_idx < len(col_aligns) else "left"
                jc = f'<w:jc w:val="{align}"/>' if align != "left" else ""
                
                # Check for badge formatting
                badge_bg = None
                badge_color = None
                text_to_show = str(val)
                bold_cell = False
                
                if text_to_show in ["CRITICAL", "BLOCKER"]:
                    badge_bg = "FEE2E2"
                    badge_color = "991B1B"
                    bold_cell = True
                elif text_to_show in ["HIGH"]:
                    badge_bg = "FEF3C7"
                    badge_color = "92400E"
                    bold_cell = True
                elif text_to_show in ["MEDIUM"]:
                    badge_bg = "E0F2FE"
                    badge_color = "075985"
                    bold_cell = True
                elif text_to_show in ["LOW", "ENHANCEMENT"]:
                    badge_bg = "F1F5F9"
                    badge_color = "475569"
                    bold_cell = True
                elif text_to_show in ["RESOLVED", "PASSED", "VERIFIED"]:
                    badge_bg = "DCFCE7"
                    badge_color = "166534"
                    bold_cell = True
                
                cell_bg = badge_bg if badge_bg else bg
                text_color = badge_color if badge_color else "334155"
                b_xml = "<w:b/>" if bold_cell else ""
                
                c_xml = f'''<w:tc>
  <w:tcPr>
    <w:tcW w:w="{w}" w:type="dxa"/>
    <w:shd w:val="clear" w:fill="{cell_bg}"/>
    <w:tcMar>
      <w:top w:w="100" w:type="dxa"/>
      <w:bottom w:w="100" w:type="dxa"/>
      <w:left w:w="130" w:type="dxa"/>
      <w:right w:w="130" w:type="dxa"/>
    </w:tcMar>
    <w:vAlign w:val="center"/>
  </w:tcPr>
  <w:p>
    <w:pPr>
      <w:spacing w:before="30" w:after="30" w:line="240" w:lineRule="auto"/>
      {jc}
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
        {b_xml}
        <w:color w:val="{text_color}"/>
        <w:sz w:val="19"/>
      </w:rPr>
      <w:t>{esc(text_to_show)}</w:t>
    </w:r>
  </w:p>
</w:tc>'''
                cells_xml.append(c_xml)
                
            body_trs.append(f'''<w:tr>
  <w:trPr>
    <w:cantSplit/>
  </w:trPr>
  {"".join(cells_xml)}
</w:tr>''')
            
        tbl_xml = f'''<w:tbl>
  <w:tblPr>
    <w:tblW w:w="{total_width}" w:type="dxa"/>
    <w:tblBorders>
      <w:top w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>
      <w:left w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>
      <w:bottom w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>
      <w:right w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>
      <w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>
      <w:insideV w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>
    </w:tblBorders>
    <w:tblLayout w:type="fixed"/>
  </w:tblPr>
  <w:tblGrid>
    {grid_xml}
  </w:tblGrid>
  {header_tr}
  {"".join(body_trs)}
</w:tbl>
<w:p><w:pPr><w:spacing w:before="60" w:after="120"/></w:pPr></w:p>'''
        self.paragraphs.append(tbl_xml)

    def add_page_break(self):
        self.paragraphs.append('''<w:p>
  <w:r>
    <w:br w:type="page"/>
  </w:r>
</w:p>''')

    def build_docx(self, output_path):
        content_types = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
  <Override PartName="/word/header1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"/>
  <Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>
</Types>'''

        rels = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>'''

        doc_rels = f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  {"".join(self.doc_rels)}
</Relationships>'''

        styles = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>
        <w:sz w:val="22"/>
        <w:color w:val="1E293B"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:spacing w:after="120" w:line="276" w:lineRule="auto"/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>
</w:styles>'''

        header_xml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:hdr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:p>
    <w:pPr>
      <w:pBdr>
        <w:bottom w:val="single" w:sz="6" w:space="4" w:color="E2E8F0"/>
      </w:pBdr>
      <w:jc w:val="right"/>
      <w:spacing w:after="100"/>
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
        <w:sz w:val="16"/>
        <w:color w:val="64748B"/>
      </w:rPr>
      <w:t>D's API Saver — Comprehensive Bug Resolution &amp; QA Audit Report</w:t>
    </w:r>
  </w:p>
</w:hdr>'''

        footer_xml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:p>
    <w:pPr>
      <w:pBdr>
        <w:top w:val="single" w:sz="6" w:space="4" w:color="E2E8F0"/>
      </w:pBdr>
      <w:spacing w:before="100"/>
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
        <w:sz w:val="16"/>
        <w:color w:val="64748B"/>
      </w:rPr>
      <w:t>Confidential — D's API Saver Engineering Team</w:t>
    </w:r>
    <w:r>
      <w:rPr><w:sz w:val="16"/><w:color w:val="64748B"/></w:rPr>
      <w:tab/>
    </w:r>
    <w:r>
      <w:rPr><w:sz w:val="16"/><w:color w:val="64748B"/></w:rPr>
      <w:tab/>
    </w:r>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
        <w:sz w:val="16"/>
        <w:color w:val="64748B"/>
      </w:rPr>
      <w:t>Page </w:t>
    </w:r>
    <w:fldSimple w:instr="PAGE"/>
    <w:r>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI"/>
        <w:sz w:val="16"/>
        <w:color w:val="64748B"/>
      </w:rPr>
      <w:t> of </w:t>
    </w:r>
    <w:fldSimple w:instr="NUMPAGES"/>
  </w:p>
</w:ftr>'''

        body_content = "".join(self.paragraphs)
        document_xml = f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <w:body>
    {body_content}
    <w:sectPr>
      <w:headerReference w:type="default" r:id="rId2"/>
      <w:footerReference w:type="default" r:id="rId3"/>
      <w:pgSz w:w="12240" w:h="15840"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="720" w:footer="720" w:gutter="0"/>
    </w:sectPr>
  </w:body>
</w:document>'''

        os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
        with zipfile.ZipFile(output_path, 'w', zipfile.ZIP_DEFLATED) as z:
            z.writestr('[Content_Types].xml', content_types)
            z.writestr('_rels/.rels', rels)
            z.writestr('word/_rels/document.xml.rels', doc_rels)
            z.writestr('word/styles.xml', styles)
            z.writestr('word/header1.xml', header_xml)
            z.writestr('word/footer1.xml', footer_xml)
            z.writestr('word/document.xml', document_xml)

print("DocxGenerator class ready.")
