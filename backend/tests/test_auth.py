def test_auth_verify_creates_user_and_default_profile(client):
    resp = client.post("/api/auth/verify")
    assert resp.status_code == 200
    body = resp.json()
    assert body["user"]["email"] == "test@example.com"
    assert body["default_profile"]["relation"] == "Self"


def test_protected_route_requires_auth_when_override_removed(client):
    # Temporarily remove the test's auth bypass to prove the route is
    # actually protected by get_current_user, not just working because of
    # the override — then restore it so later tests are unaffected.
    from app.core.security import get_current_user
    from app.main import app

    original = app.dependency_overrides.pop(get_current_user, None)
    try:
        resp = client.post("/api/auth/verify")
        assert resp.status_code == 401
    finally:
        if original is not None:
            app.dependency_overrides[get_current_user] = original
