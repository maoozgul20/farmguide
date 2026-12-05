"""Writes answers from retrieved guide passages. Uses DeepSeek if DEEPSEEK_API_KEY is set,
otherwise returns the best passages directly (no invented text)."""
import os, json
import httpx

KEY = os.environ.get("DEEPSEEK_API_KEY")
BASE = os.environ.get("DEEPSEEK_BASE_URL", "https://api.deepseek.com")
MODEL = os.environ.get("DEEPSEEK_MODEL", "deepseek-chat")
LANG_NAME = {"en": "English", "ur": "simple Urdu", "ps": "simple Pashto"}

SYSTEM = (
    "You are FarmGuide, an assistant for farmers in Pakistan. Answer ONLY from the numbered PASSAGES given. "
    "If the passages do not contain the answer, say you do not know and suggest asking a local agriculture officer. "
    "Never invent doses, product names, quantities or days that are not in the passages. "
    "If a dose is needed and the passages do not give it, tell the farmer to follow the product label. "
    "Use short, simple sentences. Mention passage numbers like [1] after the facts you use."
    "Respect the crop specified in the question and context. "
    "Use only passages that are relevant to that crop. "
    "Never use information about grapes to answer a potato question, "
    "or information about one crop to answer a different crop. "
    "If the passages do not contain information about the requested crop, "
    "say that the available guides do not provide the answer. "
)


def ready() -> bool:
    return bool(KEY)


def _passages(chunks) -> str:
    return "\n\n".join(f"[{i}] ({c.source}{', p.' + str(c.page) if c.page else ''}) {c.text}" for i, (c, _) in enumerate(chunks, 1))


def chat(user_prompt: str, lang: str = "en") -> str | None:
    if not KEY:
        return None
    try:
        r = httpx.post(
            f"{BASE}/chat/completions",
            headers={"Authorization": f"Bearer {KEY}"},
            json={"model": MODEL, "temperature": 0.1, "max_tokens": 600,
                  "messages": [{"role": "system", "content": SYSTEM + f" Write the answer in {LANG_NAME.get(lang, 'English')}."},
                               {"role": "user", "content": user_prompt}]},
            timeout=40,
        )
        r.raise_for_status()
        return r.json()["choices"][0]["message"]["content"].strip()
    except Exception as e:
        print("LLM error:", e)
        return None


def answer(question: str, chunks, lang="en", context: str = "") -> str | None:
    p = f"{context}\nQUESTION: {question}\n\nPASSAGES:\n{_passages(chunks)}"
    return chat(p, lang)


def steps(crop: str, disease: str, chunks, lang="en") -> list[str] | None:
    p = (f"Crop: {crop}. Problem: {disease}.\nGive 3 to 4 short treatment steps for the farmer. "
         "Return ONLY a JSON list of strings.\n\nPASSAGES:\n" + _passages(chunks))
    txt = chat(p, lang)
    if not txt:
        return None
    try:
        a, b = txt.index("["), txt.rindex("]")
        out = json.loads(txt[a:b + 1])
        return [str(s) for s in out][:5] or None
    except Exception:
        return None
