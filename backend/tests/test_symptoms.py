def test_analyze_symptoms_low_risk(client):
    payload = {
        "age": 25,
        "gender": "Female",
        "symptoms": ["Headache", "Dizziness"],
        "duration": "1-3 days",
        "severity": 3,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 200
    body = resp.json()
    assert body["risk_level"] == "LOW"
    assert "disclaimer" in body
    assert "diagnosis" in body["disclaimer"].lower()


def test_analyze_symptoms_emergency_red_flag(client):
    payload = {
        "age": 40,
        "gender": "Male",
        "symptoms": ["Chest Pain", "Breathing Difficulty"],
        "duration": "Less than a day",
        "severity": 9,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 200
    assert resp.json()["risk_level"] == "EMERGENCY"


def test_analyze_symptoms_validation_error(client):
    # severity out of allowed 1-10 range
    payload = {
        "age": 25,
        "gender": "Female",
        "symptoms": ["Fever"],
        "duration": "1-3 days",
        "severity": 15,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 422


def test_symptom_history_returns_saved_assessment(client):
    payload = {
        "age": 30,
        "gender": "Male",
        "symptoms": ["Fever", "Cough"],
        "duration": "4-7 days",
        "severity": 5,
    }
    create_resp = client.post("/api/symptoms/analyze", json=payload)
    assert create_resp.status_code == 200

    history_resp = client.get("/api/symptoms/history")
    assert history_resp.status_code == 200
    items = history_resp.json()
    assert len(items) >= 1
    assert any("Fever" in item["symptoms"] for item in items)


def test_analyze_symptoms_ml_fungal_infection(client):
    payload = {
        "age": 28,
        "gender": "Male",
        "symptoms": ["itching", "skin_rash", "nodal_skin_eruptions"],
        "duration": "1-3 days",
        "severity": 3,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 200
    body = resp.json()
    assert body["predicted_condition"] == "Fungal infection"
    assert body["confidence"] > 0.70
    assert body["risk_level"] == "LOW"


def test_analyze_symptoms_ml_allergy_with_mixed_casing(client):
    payload = {
        "age": 35,
        "gender": "Female",
        "symptoms": ["Continuous Sneezing", "Chills", "Shivering"],
        "duration": "Less than a day",
        "severity": 4,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 200
    body = resp.json()
    assert body["predicted_condition"] == "Allergy"
    assert body["confidence"] > 0.70


def test_analyze_symptoms_unrecognized_fallback(client):
    payload = {
        "age": 50,
        "gender": "Other",
        "symptoms": ["completely_unrecognized_custom_symptom"],
        "duration": "1-3 days",
        "severity": 2,
    }
    resp = client.post("/api/symptoms/analyze", json=payload)
    assert resp.status_code == 200
    body = resp.json()
    assert body["predicted_condition"] == "Undetermined Condition"
    assert body["confidence"] == 0.0

