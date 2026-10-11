"""Report generation service.

Phase 11: generates a real PDF for a Report row — patient info, the
AI result(s) it's based on, and the standard medical disclaimer — and
writes it into settings.report_dir. Phase 3's stub (`file_path` always
null) is gone; `generate_report_pdf()` below is what fills it in.
"""

from __future__ import annotations

import os
from google import genai

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.platypus import (
    Image as RLImage,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)

from ..config import settings
from ..database.models import ImageAnalysis, Profile, Report, SymptomAssessment

DISCLAIMER = (
    "This application provides AI-assisted health information and screening only. "
    "It does not provide a definitive medical diagnosis. AI results may be "
    "inaccurate. Consult a qualified healthcare professional for diagnosis and "
    "treatment."
)


def build_report_title(report_type: str) -> str:
    if report_type == "Symptom":
        return "Symptom Assessment Report"
    if report_type == "Image":
        return "Chest X-Ray Analysis Report"
    return "Combined Health Report"


def _styles():
    styles = getSampleStyleSheet()
    styles.add(ParagraphStyle(
        name="MVTitle", parent=styles["Title"], textColor=colors.HexColor("#1565C0"),
    ))
    styles.add(ParagraphStyle(
        name="MVSectionHeading", parent=styles["Heading2"], spaceBefore=14, spaceAfter=6,
        textColor=colors.HexColor("#1565C0"),
    ))
    styles.add(ParagraphStyle(
        name="MVDisclaimer", parent=styles["Normal"], textColor=colors.HexColor("#616161"),
        fontSize=8.5, leading=11,
    ))
    return styles


def _risk_color_hex(risk_level: str) -> str:
    return {
        "LOW": "#2E7D32",
        "MODERATE": "#F9A825",
        "HIGH": "#EF6C00",
        "EMERGENCY": "#C62828",
    }.get((risk_level or "").upper(), "#616161")


def _key_value_table(rows: list[tuple[str, str]]) -> Table:
    table = Table(rows, colWidths=[4.5 * cm, 11 * cm])
    table.setStyle(TableStyle([
        ("FONTNAME", (0, 0), (0, -1), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 10),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("LINEBELOW", (0, 0), (-1, -1), 0.4, colors.HexColor("#E0E0E0")),
    ]))
    return table


def _symptom_section(styles, assessment: SymptomAssessment) -> list:
    flow = [Paragraph("Symptom Assessment", styles["MVSectionHeading"])]

    flow.append(_key_value_table([
        ("Reported symptoms", assessment.symptoms.replace(",", ", ")),
        ("Duration", assessment.duration or "—"),
        ("Severity (1-10)", str(assessment.severity) if assessment.severity is not None else "—"),
        ("AI-predicted condition", assessment.predicted_condition or "—"),
        ("Confidence", f"{assessment.confidence * 100:.1f}%" if assessment.confidence is not None else "—"),
    ]))

    flow.append(Spacer(1, 6))
    flow.append(Paragraph(
        f'<font color="{_risk_color_hex(assessment.risk_level)}"><b>'
        f"Risk level: {assessment.risk_level}</b></font>",
        styles["Normal"],
    ))

    if assessment.history_notes:
        flow.append(Spacer(1, 6))
        flow.append(Paragraph(f"<b>Notes:</b> {assessment.history_notes}", styles["Normal"]))

    return flow


def _image_section(styles, analysis: ImageAnalysis) -> list:
    is_skin = "skin" in (analysis.image_path or "").lower()
    section_title = "Skin Lesion Screening Analysis" if is_skin else "Chest X-Ray Analysis"
    flow = [Paragraph(section_title, styles["MVSectionHeading"])]

    flow.append(_key_value_table([
        ("AI prediction", analysis.prediction or "—"),
        ("Confidence", f"{analysis.confidence * 100:.1f}%" if analysis.confidence is not None else "—"),
    ]))

    flow.append(Spacer(1, 6))
    flow.append(Paragraph(
        f'<font color="{_risk_color_hex(analysis.risk_level)}"><b>'
        f"Risk level: {analysis.risk_level}</b></font>",
        styles["Normal"],
    ))

    # Embed analyzed medical image scan
    img_candidates = []
    if analysis.image_path:
        img_candidates.append(analysis.image_path)
        img_candidates.append(os.path.join(settings.upload_dir, os.path.basename(analysis.image_path)))

    valid_img = next((p for p in img_candidates if os.path.exists(p)), None)
    if valid_img:
        flow.append(Spacer(1, 10))
        flow.append(Paragraph("<b>Analyzed Medical Image / Scan Preview:</b>", styles["Normal"]))
        flow.append(Spacer(1, 6))
        try:
            flow.append(RLImage(valid_img, width=8 * cm, height=8 * cm))
        except Exception:
            pass

    # Embed AI Grad-CAM heatmap visualization
    map_candidates = []
    if analysis.heatmap_path:
        map_candidates.append(analysis.heatmap_path)
        map_candidates.append(os.path.join(settings.heatmap_dir, os.path.basename(analysis.heatmap_path)))

    valid_map = next((p for p in map_candidates if os.path.exists(p)), None)
    if valid_map:
        flow.append(Spacer(1, 10))
        flow.append(Paragraph("<b>AI Grad-CAM Heatmap Visualization:</b>", styles["Normal"]))
        flow.append(Spacer(1, 6))
        try:
            flow.append(RLImage(valid_map, width=8 * cm, height=8 * cm))
        except Exception:
            pass

    return flow


def _ai_summary_section(
    styles,
    profile: Profile,
    symptom_assessment: SymptomAssessment | None,
    image_analysis: ImageAnalysis | None,
) -> list:
    summary_text = ""
    patient_name = profile.name
    if (not patient_name or patient_name == "Self") and getattr(profile, "user", None) and profile.user.name:
        patient_name = profile.user.name
    if not patient_name:
        patient_name = "Patient"

    relation_str = f" ({profile.relation})" if profile.relation and profile.relation != "Self" else ""
    patient_display = f"{patient_name}{relation_str}"

    try:
        if settings.gemini_api_key:
            client = genai.Client(api_key=settings.gemini_api_key)
            prompt = (
                f"You are a medical AI assistant generating a clinical summary section for patient {patient_display}. "
                f"Symptom Assessment: {symptom_assessment.predicted_condition if symptom_assessment else 'None'} "
                f"(Symptoms: {symptom_assessment.symptoms if symptom_assessment else 'N/A'}, Risk: {symptom_assessment.risk_level if symptom_assessment else 'N/A'}). "
                f"Radiology Analysis: {image_analysis.prediction if image_analysis else 'None'} "
                f"(Risk: {image_analysis.risk_level if image_analysis else 'N/A'}). "
                "Provide a concise, professional 3-4 sentence clinical AI summary with key observations, precautions, and recommended doctor consultation advice."
            )
            resp = client.models.generate_content(
                model=settings.gemini_model or "gemini-1.5-flash",
                contents=prompt,
            )
            summary_text = resp.text.strip() if resp.text else ""
    except Exception as e:
        pass

    if not summary_text:
        cond = symptom_assessment.predicted_condition if symptom_assessment else (image_analysis.prediction if image_analysis else "General Health Evaluation")
        risk = symptom_assessment.risk_level if symptom_assessment else (image_analysis.risk_level if image_analysis else "LOW")
        summary_text = (
            f"MedVision AI clinical analysis evaluated patient parameters and identified pattern matching for {cond} with {risk} risk prioritization. "
            "It is strongly recommended to review these findings with a licensed healthcare professional for definitive clinical evaluation, diagnostic confirmation, and therapeutic guidance."
        )

    flow = [
        Paragraph("AI Clinical Intelligence Summary", styles["MVSectionHeading"]),
        Paragraph(summary_text, styles["Normal"]),
        Spacer(1, 10),
    ]
    return flow


def generate_report_pdf(
    report: Report,
    profile: Profile,
    symptom_assessment: SymptomAssessment | None = None,
    image_analysis: ImageAnalysis | None = None,
) -> str:
    styles = _styles()
    file_path = os.path.join(settings.report_dir, f"report_{report.id}.pdf")

    patient_name = profile.name
    if (not patient_name or patient_name == "Self") and getattr(profile, "user", None) and profile.user.name:
        patient_name = profile.user.name
    if not patient_name:
        patient_name = "Patient"

    relation_str = f" ({profile.relation})" if profile.relation and profile.relation != "Self" else ""
    patient_display = f"{patient_name}{relation_str}"

    doc = SimpleDocTemplate(
        file_path,
        pagesize=A4,
        topMargin=2 * cm,
        bottomMargin=2 * cm,
        leftMargin=2 * cm,
        rightMargin=2 * cm,
        title=report.title,
    )

    flow = [
        Paragraph("MedVision AI", styles["MVTitle"]),
        Paragraph(report.title, styles["Heading3"]),
        Spacer(1, 10),
        _key_value_table([
            ("Patient Name", patient_display),
            ("Report Type", report.type),
            ("Generated on", report.created_at.strftime("%d %b %Y, %H:%M")),
        ]),
    ]

    if symptom_assessment is not None:
        flow += _symptom_section(styles, symptom_assessment)

    if image_analysis is not None:
        flow += _image_section(styles, image_analysis)

    flow += _ai_summary_section(styles, profile, symptom_assessment, image_analysis)

    flow.append(Spacer(1, 18))
    flow.append(Paragraph("Medical Disclaimer", styles["MVSectionHeading"]))
    flow.append(Paragraph(DISCLAIMER, styles["MVDisclaimer"]))

    doc.build(flow)

    return file_path
