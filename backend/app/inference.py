"""Leaf photo -> crop, disease, confidence. Uses the ONNX model made by the training notebook."""
import io, json, os
from pathlib import Path
import numpy as np
from PIL import Image, ImageOps

MODEL_DIR = Path(os.environ.get("MODEL_DIR", Path(__file__).resolve().parent.parent / "models"))
MEAN = np.array([0.485, 0.456, 0.406], dtype=np.float32)
STD = np.array([0.229, 0.224, 0.225], dtype=np.float32)


class Classifier:
    def __init__(self):
        self.session = None
        self.labels: list[str] = []
        self.size = 224
        self.temperature = 1.0
        self.threshold = 0.70
        self.version = None
        self._load()

    def _load(self):
        onnx = sorted(MODEL_DIR.glob("*.onnx"))
        if not onnx:
            return
        import onnxruntime as ort
        path = onnx[-1]
        run = path.stem
        self.session = ort.InferenceSession(str(path), providers=["CPUExecutionProvider"])
        self.labels = json.loads((MODEL_DIR / f"{run}_labels.json").read_text())
        card_path = MODEL_DIR / f"{run}_model_card.json"
        if card_path.exists():
            card = json.loads(card_path.read_text())
            self.size = int(card.get("img_size", 224))
            self.temperature = float(card.get("temperature", 1.0))
            self.threshold = float(card.get("recommended_conf_threshold", self.threshold))
        self.version = run

    @property
    def ready(self) -> bool:
        return self.session is not None

    def predict(self, data: bytes) -> dict:
        if not self.ready:
            raise RuntimeError("model_not_loaded")
        img = Image.open(io.BytesIO(data))
        img = ImageOps.exif_transpose(img).convert("RGB").resize((self.size, self.size), Image.BILINEAR)
        x = (np.asarray(img, dtype=np.float32) / 255.0 - MEAN) / STD
        x = x.transpose(2, 0, 1)[None].astype(np.float32)
        logits = self.session.run(None, {"image": x})[0][0] / self.temperature
        e = np.exp(logits - logits.max())
        p = e / e.sum()
        order = np.argsort(-p)[:3]
        top = [{"label": self.labels[i], **split_label(self.labels[i]), "confidence": float(p[i])} for i in order]
        best = top[0]
        return {
            "crop": best["crop"], "disease": best["disease"], "healthy": best["healthy"],
            "confidence": best["confidence"], "top3": top,
            "needs_retake": best["confidence"] < self.threshold,
            "model_version": self.version,
        }


def split_label(label: str) -> dict:
    crop, _, disease = label.partition("___")
    crop = crop.replace("_(maize)", "").replace(",_bell", "").replace("_", " ").strip()
    if crop.lower().startswith("corn"):
        crop = "Maize"
    disease = disease.replace("_", " ").strip(" ")
    return {"crop": crop, "disease": disease, "healthy": disease.lower() == "healthy"}
