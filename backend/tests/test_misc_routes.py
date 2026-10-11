import os


def test_medication_create_list_delete(client):
    create_resp = client.post(
        "/api/medications",
        json={"name": "Paracetamol", "dose": "500mg", "time": "8:00 AM, 8:00 PM", "frequency": "Twice daily"},
    )
    assert create_resp.status_code == 201
    med_id = create_resp.json()["id"]

    list_resp = client.get("/api/medications")
    assert any(m["id"] == med_id for m in list_resp.json())

    delete_resp = client.delete(f"/api/medications/{med_id}")
    assert delete_resp.status_code == 204

    list_after = client.get("/api/medications").json()
    assert not any(m["id"] == med_id for m in list_after)


def test_delete_nonexistent_medication_returns_404(client):
    resp = client.delete("/api/medications/999999")
    assert resp.status_code == 404


def test_health_record_create_and_list(client):
    create_resp = client.post(
        "/api/health-records",
        json={"metric_type": "blood_pressure", "value": "118/76", "unit": "mmHg"},
    )
    assert create_resp.status_code == 201
    body = create_resp.json()
    assert body["manually_entered"] is True

    list_resp = client.get("/api/health-records")
    assert any(r["value"] == "118/76" for r in list_resp.json())


def test_health_record_rejects_invalid_metric_type(client):
    resp = client.post(
        "/api/health-records",
        json={"metric_type": "unknown_metric", "value": "42"},
    )
    assert resp.status_code == 422


def test_chat_send_and_history(client):
    send_resp = client.post("/api/chat", json={"message": "What does the Grad-CAM heatmap mean?"})
    assert send_resp.status_code == 200
    body = send_resp.json()
    session_id = body["session_id"]
    assert "heatmap" in body["reply"]["text"].lower() or "explainability" in body["reply"]["text"].lower()

    # Second message in the same session
    send_resp_2 = client.post("/api/chat", json={"session_id": session_id, "message": "Thanks!"})
    assert send_resp_2.status_code == 200
    assert send_resp_2.json()["session_id"] == session_id

    history_resp = client.get(f"/api/chat/history?session_id={session_id}")
    assert history_resp.status_code == 200
    messages = history_resp.json()["messages"]
    assert len(messages) == 4  # 2 user + 2 assistant


def test_chat_emergency_keyword_routes_to_safety_response(client):
    resp = client.post("/api/chat", json={"message": "I think I can't breathe"})
    assert resp.status_code == 200
    assert "108" in resp.json()["reply"]["text"]


def test_reports_create_and_list(client):
    create_resp = client.post("/api/reports", json={"title": "My Symptom Report", "type": "Symptom"})
    assert create_resp.status_code == 201

    body = create_resp.json()
    # Phase 11: real PDF generation — file_path now points at an actual
    # rendered file instead of staying null (Phase 3 stub behaviour).
    assert body["file_path"] is not None
    assert body["file_path"].endswith(".pdf")
    assert os.path.exists(body["file_path"])

    list_resp = client.get("/api/reports")
    assert any(r["title"] == "My Symptom Report" for r in list_resp.json())

    download_resp = client.get(f"/api/reports/{body['id']}/download")
    assert download_resp.status_code == 200
    assert download_resp.headers["content-type"] == "application/pdf"


def test_report_symptom_assessment_link_must_be_owned(client):
    resp = client.post(
        "/api/reports",
        json={"type": "Symptom", "symptom_assessment_id": 999999},
    )
    assert resp.status_code == 404


def test_download_nonexistent_report_returns_404(client):
    resp = client.get("/api/reports/999999/download")
    assert resp.status_code == 404
