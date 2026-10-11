def test_doctors_list_is_seeded(client):
    resp = client.get("/api/doctors")
    assert resp.status_code == 200
    doctors = resp.json()
    assert len(doctors) == 4
    assert all(d["is_demo"] for d in doctors)
    assert all(len(d["available_slots"]) > 0 for d in doctors)


def test_appointment_full_crud_flow(client):
    doctors = client.get("/api/doctors").json()
    doctor_id = doctors[0]["id"]

    create_resp = client.post(
        "/api/appointments",
        json={"doctor_id": doctor_id, "scheduled_at": "2026-09-01T10:00:00"},
    )
    assert create_resp.status_code == 201
    appt = create_resp.json()
    assert appt["status"] == "Upcoming"
    appt_id = appt["id"]

    list_resp = client.get("/api/appointments")
    assert list_resp.status_code == 200
    assert any(a["id"] == appt_id for a in list_resp.json())

    update_resp = client.put(f"/api/appointments/{appt_id}", json={"status": "Completed"})
    assert update_resp.status_code == 200
    assert update_resp.json()["status"] == "Completed"

    delete_resp = client.delete(f"/api/appointments/{appt_id}")
    assert delete_resp.status_code == 204

    list_after_delete = client.get("/api/appointments").json()
    assert not any(a["id"] == appt_id for a in list_after_delete)


def test_appointment_rejects_unknown_doctor(client):
    resp = client.post(
        "/api/appointments",
        json={"doctor_id": 999999, "scheduled_at": "2026-09-01T10:00:00"},
    )
    assert resp.status_code == 404


def test_update_nonexistent_appointment_returns_404(client):
    resp = client.put("/api/appointments/999999", json={"status": "Completed"})
    assert resp.status_code == 404
