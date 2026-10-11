import os
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

def set_cell_background(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    tcPr.append(shd)

def set_cell_margins(cell, top=100, bottom=100, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = parse_xml(f'<w:tcMar {nsdecls("w")}><w:top w:w="{top}" w:type="dxa"/><w:bottom w:w="{bottom}" w:type="dxa"/><w:left w:w="{left}" w:type="dxa"/><w:right w:w="{right}" w:type="dxa"/></w:tcMar>')
    tcPr.append(tcMar)

def create_report():
    doc = Document()

    # Set Margins (1 inch all sides)
    for section in doc.sections:
        section.top_margin = Inches(1)
        section.bottom_margin = Inches(1)
        section.left_margin = Inches(1)
        section.right_margin = Inches(1)

    # Base Font Styles
    style_normal = doc.styles['Normal']
    font_normal = style_normal.font
    font_normal.name = 'Calibri'
    font_normal.size = Pt(11)
    font_normal.color.rgb = RGBColor(0x22, 0x22, 0x22)

    # -------------------------------------------------------------
    # TITLE PAGE
    # -------------------------------------------------------------
    p_top = doc.add_paragraph()
    p_top.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_sub = p_top.add_run("A SOFTWARE GROUP PROJECT REPORT\nOn\n")
    r_sub.bold = True
    r_sub.font.size = Pt(14)
    r_sub.font.color.rgb = RGBColor(0x55, 0x55, 0x55)

    p_title = doc.add_paragraph()
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_title = p_title.add_run("MedVision AI: Multi-Lingual AI Triage &\nDiagnostic Intelligence Platform\n")
    r_title.bold = True
    r_title.font.size = Pt(22)
    r_title.font.color.rgb = RGBColor(0x00, 0x5A, 0x9E)

    doc.add_paragraph()

    p_subm = doc.add_paragraph()
    p_subm.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_by = p_subm.add_run("Submitted by:\n")
    r_by.bold = True
    r_by.font.size = Pt(12)
    r_names = p_subm.add_run("Student 1 (Enrollment No: 21010101001)\nStudent 2 (Enrollment No: 21010101002)\nStudent 3 (Enrollment No: 21010101003)\n\n")
    r_names.font.size = Pt(11)

    r_guide = p_subm.add_run("Guided by:\nProf. Project Guide Name\n\n")
    r_guide.bold = True
    r_guide.font.size = Pt(11)

    r_deg = p_subm.add_run("In partial fulfillment for the award of the degree of\n")
    r_deg.font.size = Pt(11)
    r_btech = p_subm.add_run("BACHELOR OF TECHNOLOGY\nIn\nCOMPUTER ENGINEERING\n\n")
    r_btech.bold = True
    r_btech.font.size = Pt(14)
    r_btech.font.color.rgb = RGBColor(0x00, 0x5A, 0x9E)

    p_uni = doc.add_paragraph()
    p_uni.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_inst = p_uni.add_run("DEPARTMENT OF COMPUTER ENGINEERING\nINSTITUTE OF TECHNOLOGY AND ENGINEERING\nINDUS UNIVERSITY CAMPUS, RANCHARDA, VIA-THALTEJ\nAHMEDABAD-382115, GUJARAT, INDIA\n")
    r_inst.bold = True
    r_inst.font.size = Pt(11)
    r_web = p_uni.add_run("WEB: www.indusuni.ac.in\nAcademic Session: Nov-Dec 2025 / 2026")
    r_web.font.size = Pt(10)

    doc.add_page_break()

    # -------------------------------------------------------------
    # CERTIFICATE & ACKNOWLEDGEMENT
    # -------------------------------------------------------------
    h_cert = doc.add_heading("BONAFIDE CERTIFICATE", level=1)
    h_cert.runs[0].font.color.rgb = RGBColor(0x00, 0x5A, 0x9E)

    p_cert_body = doc.add_paragraph(
        "This is to certify that the project report entitled \"MedVision AI: Multi-Lingual AI Triage & Diagnostic Intelligence Platform\" "
        "submitted by Student 1 (21010101001), Student 2 (21010101002), and Student 3 (21010101003) is a bonafide record of work carried out "
        "by them under my guidance and supervision in partial fulfillment of the requirements for the award of the degree of Bachelor of Technology "
        "in Computer Engineering at Indus University, Ahmedabad."
    )
    p_cert_body.paragraph_format.line_spacing = 1.25

    doc.add_paragraph("\n\n______________________\nInternal Guide Name\nAssistant Professor, CE Dept.\nIndus University, Ahmedabad")
    doc.add_paragraph("______________________\nHead of Department\nComputer Engineering Dept.\nIndus University, Ahmedabad")

    doc.add_page_break()

    h_ack = doc.add_heading("ACKNOWLEDGEMENT", level=1)
    h_ack.runs[0].font.color.rgb = RGBColor(0x00, 0x5A, 0x9E)

    p_ack_body = doc.add_paragraph(
        "We express our deep sense of gratitude and sincere thanks to our project guide, Prof. Project Guide Name, Department of Computer Engineering, "
        "for providing continuous guidance, valuable suggestions, and encouragement throughout the design and implementation of MedVision AI.\n\n"
        "We are immensely grateful to Head of Department, Computer Engineering, and the management of Indus University, Ahmedabad for extending "
        "excellent infrastructure, laboratory facilities, and resources to complete this software group project.\n\n"
        "Finally, we extend our heartfelt thanks to our parents, faculty members, and peers for their unflagging moral support and constructive feedback during the project lifecycle."
    )
    p_ack_body.paragraph_format.line_spacing = 1.25

    doc.add_page_break()

    # Read Markdown content and build Word content
    md_path = r"C:\Users\PRIYAL\.gemini\antigravity\brain\12f762ac-1429-4d69-9529-d6f60e27c6c5\medvision_ai_project_report.md"
    if os.path.exists(md_path):
        with open(md_path, 'r', encoding='utf-8') as f:
            lines = f.readlines()

        in_code_block = False
        code_lines = []

        for line in lines:
            line_str = line.strip()

            if line_str.startswith("```"):
                if in_code_block:
                    # End code block
                    code_text = "\n".join(code_lines)
                    p_code = doc.add_paragraph()
                    p_code.paragraph_format.left_indent = Inches(0.4)
                    r_c = p_code.add_run(code_text)
                    r_c.font.name = 'Consolas'
                    r_c.font.size = Pt(9.5)
                    r_c.font.color.rgb = RGBColor(0x00, 0x40, 0x80)
                    code_lines = []
                    in_code_block = False
                else:
                    in_code_block = True
                    code_lines = []
                continue

            if in_code_block:
                code_lines.append(line.rstrip())
                continue

            if line_str.startswith("# "):
                doc.add_page_break()
                h = doc.add_heading(line_str[2:], level=1)
                h.runs[0].font.color.rgb = RGBColor(0x00, 0x5A, 0x9E)
            elif line_str.startswith("## "):
                h = doc.add_heading(line_str[3:], level=2)
                h.runs[0].font.color.rgb = RGBColor(0x2B, 0x57, 0x9A)
            elif line_str.startswith("### "):
                h = doc.add_heading(line_str[4:], level=3)
                h.runs[0].font.color.rgb = RGBColor(0x33, 0x33, 0x33)
            elif line_str.startswith("- ") or line_str.startswith("* "):
                p = doc.add_paragraph(style='List Bullet')
                r = p.add_run(line_str[2:])
                r.font.size = Pt(11)
            elif line_str.startswith("![") and "](" in line_str:
                # Image embedding
                try:
                    img_path = line_str.split("](")[1].rstrip(")").replace("file:///", "").replace("/", "\\")
                    if os.path.exists(img_path):
                        p_img = doc.add_paragraph()
                        p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
                        run_img = p_img.add_run()
                        run_img.add_picture(img_path, width=Inches(5.8))
                except Exception:
                    pass
            elif line_str:
                p = doc.add_paragraph()
                p.paragraph_format.line_spacing = 1.2
                r = p.add_run(line_str)
                r.font.size = Pt(11)

    out_docx_project = r"c:\Users\PRIYAL\Documents\Sem-7\SGP-Sem-7-main\MedVision_AI_Software_Group_Project_Report.docx"
    out_docx_artifact = r"C:\Users\PRIYAL\.gemini\antigravity\brain\12f762ac-1429-4d69-9529-d6f60e27c6c5\MedVision_AI_Software_Group_Project_Report.docx"

    doc.save(out_docx_project)
    doc.save(out_docx_artifact)
    print("Word document generated successfully!")

if __name__ == '__main__':
    create_report()
