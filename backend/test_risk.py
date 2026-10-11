from app.services.risk_service import assess_symptom_risk


tests = [
    (["cough"], 3),
    (["cough"], 5),
    (["cough"], 8),
    (["chest pain"], 6),
    (["chest pain"], 7),
    (["Chest Pain"], 8),
    (["chest_pain"], 9),
    (["breathing difficulty"], 6),
    (["breathing difficulty"], 7),
    (["shortness of breath"], 9),
    (["vomiting"], 8),
    (["abdominal pain"], 8),
]


for symptoms, severity in tests:
    result = assess_symptom_risk(symptoms, severity)

    print(
        f"Symptoms: {symptoms} | "
        f"Severity: {severity} | "
        f"Risk: {result}"
    )