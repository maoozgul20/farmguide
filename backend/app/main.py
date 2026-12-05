import os
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from . import llm
from .inference import Classifier, split_label
from .rag import GuideSearch

app = FastAPI(title="FarmGuide API", version="0.1.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

clf = Classifier()
guides = GuideSearch()
MAX_BYTES = 8 * 1024 * 1024

NO_GUIDE = {
    "en": "I could not find this in the guides, so I will not guess. Please ask a local agriculture officer.",
    "ur": "یہ بات رہنما کتابچوں میں نہیں ملی، اس لیے میں اندازہ نہیں لگاؤں گا۔ براہ کرم مقامی زرعی افسر سے پوچھیں۔",
    "ps": "I could not find this in the guides, so I will not guess. Please ask a local agriculture officer.",
}


def sources_of(chunks):
    seen, out = set(), []
    for c, _ in chunks:
        key = (c.source, c.page)
        if key not in seen:
            seen.add(key)
            out.append({"title": c.source, "page": c.page})
    return out


@app.get("/health")
def health():
    return {"ok": True, "model_loaded": clf.ready, "model_version": clf.version,
            "guide_chunks": guides.size, "llm": llm.ready()}


@app.post("/diagnose")
async def diagnose(image: UploadFile = File(...), lang: str = Form("en")):
    if not clf.ready:
        raise HTTPException(503, "The photo model is not loaded yet.")
    data = await image.read()
    if len(data) > MAX_BYTES:
        raise HTTPException(413, "Photo is too large.")
    try:
        res = clf.predict(data)
    except Exception:
        raise HTTPException(400, "Could not read this photo.")
    res["steps"], res["sources"], res["advice_available"] = [], [], False
    if not res["needs_retake"] and not res["healthy"]:
        found = guides.search(f"{res['crop']} {'corn ' if res['crop'] == 'Maize' else ''}{res['disease']} symptoms treatment management control", k=4, crop=res["crop"])
        if found:
            st = llm.steps(res["crop"], res["disease"], found, lang)
            res["steps"] = st or [c.text[:240].rsplit(" ", 1)[0] + "..." for c, _ in found[:3]]
            res["sources"] = sources_of(found)
            res["advice_available"] = True
    return res


class AskIn(BaseModel):
    question: str
    crop: str | None = None
    disease: str | None = None
    lang: str = "en"



@app.post("/ask")
def ask(body: AskIn):
    q = body.question.strip()

    if not q:
        raise HTTPException(400, "Empty question.")

    # Give a fixed response to simple greetings.
    if q.lower().strip(" !.,?") in {
        "hi", "hello", "hey", "good morning",
        "good afternoon", "good evening"
    }:
        greetings = {
            "en": "Hello! 👋 Welcome to FarmGuide AI. I'm here to help you with crop diseases, plant health, and farming advice. How can I help you today?",
            "ur": "السلام علیکم! 👋 فارم گائیڈ میں خوش آمدید۔ میں فصلوں کی بیماریوں اور زراعت سے متعلق مدد کے لیے حاضر ہوں۔ آپ کی کیا مدد کر سکتا ہوں؟",
            "ps": "سلام! 👋 FarmGuide ته ښه راغلاست. زه د فصلونو ناروغیو او کرنې په اړه ستاسو مرسته کولی شم. څنګه مرسته درسره وکړم؟"
        }
        return {
            "answer": greetings.get(body.lang, greetings["en"]),
            "sources": [],
            "from_guides": False
        }

    # Detect the crop even if the Android app does not send it separately.
    selected_crop = body.crop or guides.detect_crop(q)

    ctx = ""
    if selected_crop:
        ctx = f"The farmer's crop is {selected_crop}."

    if body.disease:
        ctx += f" The reported problem is {body.disease}."

    found = guides.search(q, k=4, crop=selected_crop)

    if not found:
        return {
            "answer": NO_GUIDE.get(body.lang, NO_GUIDE["en"]),
            "sources": [],
            "from_guides": False
        }

    text = llm.answer(q, found, body.lang, ctx)

    if not text:
        text = found[0][0].text[:420].rsplit(" ", 1)[0] + "..."

    return {
        "answer": text,
        "sources": sources_of(found),
        "from_guides": True
    }
