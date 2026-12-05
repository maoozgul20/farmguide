import io, os
from PIL import Image
from fastapi.testclient import TestClient
from app.main import app

c = TestClient(app)

def img():
    b = io.BytesIO(); Image.new("RGB", (300, 300), (60, 140, 70)).save(b, "JPEG"); return b.getvalue()

def test_health():
    r = c.get("/health").json(); assert r["ok"] and r["model_loaded"] and r["guide_chunks"] > 0

def test_diagnose():
    r = c.post("/diagnose", files={"image": ("a.jpg", img(), "image/jpeg")}, data={"lang": "en"})
    assert r.status_code == 200, r.text
    j = r.json(); assert {"crop", "disease", "confidence", "top3", "needs_retake", "steps", "sources"} <= set(j)
    assert 0 <= j["confidence"] <= 1 and len(j["top3"]) == 3
    print(j["crop"], j["disease"], round(j["confidence"], 3), j["needs_retake"])

def test_bad_photo():
    assert c.post("/diagnose", files={"image": ("a.jpg", b"notanimage", "image/jpeg")}).status_code == 400

def test_ask_found():
    j = c.post("/ask", json={"question": "Should I spray in calm weather?", "crop": "Tomato", "disease": "Early blight"}).json()
    assert j["from_guides"] and j["sources"], j

def test_ask_unknown():
    j = c.post("/ask", json={"question": "What is the capital of France quantum?", "crop": "Tomato"}).json()
    assert not j["from_guides"], j
