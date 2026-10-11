import base64
import io

# A well-known minimal valid 1x1 transparent PNG, used purely to exercise
# the upload/validation/storage path — no real image content matters here
# since Phase 3's image_service is a placeholder (real model in Phase 5).
_TINY_PNG_B64 = (
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk"
    "+A8AAQUBAScY42YAAAAASUVORK5CYII="
)


def test_analyze_image_accepts_valid_png(client):
    png_bytes = base64.b64decode(_TINY_PNG_B64)
    files = {"file": ("xray.png", io.BytesIO(png_bytes), "image/png")}
    resp = client.post("/api/images/analyze", files=files)
    assert resp.status_code == 200
    body = resp.json()
    assert body["risk_level"] in {"LOW", "MODERATE", "HIGH", "EMERGENCY"}
    assert "gradcam_note" in body
    assert "image_url" in body


def test_analyze_image_rejects_wrong_content_type(client):
    files = {"file": ("notes.txt", io.BytesIO(b"just some text"), "text/plain")}
    resp = client.post("/api/images/analyze", files=files)
    assert resp.status_code == 400
    assert "Unsupported file type" in resp.json()["detail"]


def test_analyze_image_rejects_empty_file(client):
    files = {"file": ("empty.png", io.BytesIO(b""), "image/png")}
    resp = client.post("/api/images/analyze", files=files)
    assert resp.status_code == 400


def test_image_history_returns_saved_analysis(client):
    png_bytes = base64.b64decode(_TINY_PNG_B64)
    files = {"file": ("xray2.png", io.BytesIO(png_bytes), "image/png")}
    create_resp = client.post("/api/images/analyze", files=files)
    assert create_resp.status_code == 200

    history_resp = client.get("/api/images/history")
    assert history_resp.status_code == 200
    assert len(history_resp.json()) >= 1


def test_image_file_can_be_fetched_back(client):
    png_bytes = base64.b64decode(_TINY_PNG_B64)
    files = {"file": ("xray3.png", io.BytesIO(png_bytes), "image/png")}
    create_resp = client.post("/api/images/analyze", files=files)
    analysis_id = create_resp.json()["id"]

    file_resp = client.get(f"/api/images/file/{analysis_id}")
    assert file_resp.status_code == 200
    assert file_resp.content == png_bytes


def test_analyze_image_model_inference_output(client):
    from PIL import Image

    img = Image.new("RGB", (224, 224), color=(50, 50, 50))
    buf = io.BytesIO()
    img.save(buf, format="JPEG")
    jpeg_bytes = buf.getvalue()

    files = {"file": ("chest_xray_test.jpg", io.BytesIO(jpeg_bytes), "image/jpeg")}
    resp = client.post("/api/images/analyze", files=files)
    assert resp.status_code == 200
    body = resp.json()
    assert body["prediction"] in {"Normal", "Pneumonia"}
    assert 0.0 <= body["confidence"] <= 1.0
    assert body["risk_level"] in {"LOW", "MODERATE", "HIGH", "EMERGENCY"}
    assert "disclaimer" in body

