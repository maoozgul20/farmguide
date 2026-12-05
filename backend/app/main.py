import os
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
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
    history: list[dict] = Field(default_factory=list)





@app.post("/ask")
def ask(body: AskIn):
    q = body.question.strip()

    if not q:
        raise HTTPException(400, "Empty question.")

    # Detect crop from the question if the app did not provide one.
    selected_crop = body.crop or guides.detect_crop(q)

    # Give DeepSeek useful context about the current crop.
    ctx_parts = []

    if selected_crop:
        ctx_parts.append(f"The farmer's crop is {selected_crop}.")

    if body.disease:
        ctx_parts.append(f"The reported disease is {body.disease}.")

    ctx = " ".join(ctx_parts)

    # Search for relevant agricultural guide passages.
    # An empty result does NOT prevent DeepSeek from answering.
    found = guides.search(q, k=4, crop=selected_crop)

    # Always call DeepSeek, even when no guide passages are found.
    text = llm.answer(
        question=q,
        chunks=found,
        lang=body.lang,
        context=ctx,
        history=body.history
    )

    if not text:
        raise HTTPException(
            status_code=503,
            detail="FarmGuide AI is temporarily unavailable. Please try again."
        )

    return {
        "answer": text,
        "sources": sources_of(found),
        "from_guides": bool(found)
    }

