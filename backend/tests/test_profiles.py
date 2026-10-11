def test_self_profile_exists_by_default(client):
    resp = client.get("/api/profiles")
    assert resp.status_code == 200
    profiles = resp.json()
    assert len(profiles) == 1
    assert profiles[0]["relation"] == "Self"


def test_create_list_delete_family_profile(client):
    create_resp = client.post("/api/profiles", json={"name": "Mom", "relation": "Parent"})
    assert create_resp.status_code == 201
    profile = create_resp.json()
    assert profile["relation"] == "Parent"
    profile_id = profile["id"]

    list_resp = client.get("/api/profiles")
    assert any(p["id"] == profile_id for p in list_resp.json())

    delete_resp = client.delete(f"/api/profiles/{profile_id}")
    assert delete_resp.status_code == 204

    list_after = client.get("/api/profiles").json()
    assert not any(p["id"] == profile_id for p in list_after)


def test_create_profile_rejects_self_relation(client):
    resp = client.post("/api/profiles", json={"name": "Someone", "relation": "Self"})
    assert resp.status_code == 422  # only Parent/Child/Other are accepted


def test_self_profile_cannot_be_deleted(client):
    self_profile = client.get("/api/profiles").json()[0]
    resp = client.delete(f"/api/profiles/{self_profile['id']}")
    assert resp.status_code == 400


def test_delete_nonexistent_profile_returns_404(client):
    resp = client.delete("/api/profiles/999999")
    assert resp.status_code == 404
