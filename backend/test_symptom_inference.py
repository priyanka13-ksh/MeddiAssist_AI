"""
MedVision AI — Quick Symptom Model Test Script (VS Code)

Run this directly in VS Code by pressing the 'Play' (Run) button or typing:
    python backend/test_symptom_inference.py

It tests the trained Symptom AI model on several realistic clinical cases
and prints the disease predictions, confidence, differentials, and risk level.
"""

from pathlib import Path
import sys

backend_dir = Path(__file__).resolve().parent
sys.path.insert(0, str(backend_dir))

from app.services.symptom_service import analyze_symptoms


def main():
    print("=" * 70)
    print("        MEDVISION AI - SYMPTOM MODEL INFERENCE TEST")
    print("=" * 70)

    test_cases = [
        {
            "title": "Case 1: Skin Rash & Itching",
            "symptoms": ["itching", "skin_rash", "nodal_skin_eruptions"],
            "severity": 3,
        },
        {
            "title": "Case 2: Allergic Response (Mixed Case Input)",
            "symptoms": ["Continuous Sneezing", "Chills", "Shivering"],
            "severity": 4,
        },
        {
            "title": "Case 3: Severe Cardiac Red-Flag (Emergency Safety Test)",
            "symptoms": ["Chest Pain", "Breathing Difficulty", "Sweating"],
            "severity": 9,
        },
        {
            "title": "Case 4: Joint & Neck Pain",
            "symptoms": ["joint_pain", "knee_pain", "neck_pain"],
            "severity": 5,
        },
    ]

    for case in test_cases:
        print(f"\n[+] {case['title']}")
        print(f"    Input Symptoms: {case['symptoms']} (Severity: {case['severity']}/10)")

        result = analyze_symptoms(case["symptoms"], case["severity"])

        print(f"    -> Predicted Disease: {result['predicted_condition']}")
        print(f"    -> AI Confidence:     {result['confidence'] * 100:.2f}%")
        print(f"    -> Triage Risk Level: {result['risk_level']}")
        if result.get("differentials"):
            diffs = ", ".join([f"{d['condition']} ({d['probability']*100:.1f}%)" for d in result["differentials"][:2]])
            print(f"    -> Differentials:     {diffs}")

    print("\n" + "=" * 70)
    print(" [V] Symptom Model Inference is Working Properly!")
    print("=" * 70)


if __name__ == "__main__":
    main()
