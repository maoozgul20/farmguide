
"""FarmGuide AI provider: Google Gemini."""

import os
import json
import httpx

KEY = os.environ.get("GEMINI_API_KEY", "").strip()
MODEL = os.environ.get("GEMINI_MODEL", "gemini-2.5-flash").strip()

API_URL = (
    f"https://generativelanguage.googleapis.com/v1beta/"
    f"models/{MODEL}:generateContent"
)

LANG_NAME = {
    "en": "simple English",
    "ur": "simple Urdu",
    "ps": "simple Pashto",
}

SYSTEM = """
You are FarmGuide, a friendly agricultural assistant for farmers in Pakistan.

Your purpose is to help with:
- Crops and farming
- Plant diseases and symptoms
- Pests and crop protection
- Soil, irrigation and fertilizers
- Agricultural practices

Conversation rules:
1. Talk naturally and politely. Respond to greetings naturally.
2. Understand follow-up questions using the conversation history.
3. Use supplied agricultural guide passages when they are relevant.
4. If no relevant guide passage is supplied, you may use your general
   agricultural knowledge. Do not pretend that general knowledge came
   from the guides.
5. Never use information about one crop as if it applies to another crop.
6. If the crop or problem is unclear, ask a short clarification question.
7. Never invent pesticide doses, chemical quantities, product names,
   or treatment schedules.
8. For pesticide use, advise following the registered product label
   and local agricultural officer's guidance.
9. Be honest when uncertain. Do not make unsupported claims.
10. Keep answers practical, clear, and easy for farmers to understand.
11. Do not answer unrelated questions except for brief polite conversation.
12. Answer in the language requested by the user.
"""


def ready() -> bool:
    return bool(KEY)


def _passages(chunks) -> str:
    if not chunks:
        return "No relevant passages were found in the FarmGuide documents."

    return "\n\n".join(
        f"[{i}] ({c.source}"
        f"{', page ' + str(c.page) if c.page else ''}) {c.text}"
        for i, (c, _) in enumerate(chunks, 1)
    )


def _clean_history(history):
    """Accept only valid user/assistant messages and limit their size."""
    cleaned = []

    for item in (history or [])[-10:]:
        if not isinstance(item, dict):
            continue

        role = item.get("role")
        content = item.get("content")

        if role not in ("user", "assistant"):
            continue

        if not isinstance(content, str) or not content.strip():
            continue

        cleaned.append({
            "role": "model" if role == "assistant" else "user",
            "parts": [{"text": content.strip()[:4000]}],
        })

    return cleaned


def chat(
    user_prompt: str,
    lang: str = "en",
    history=None,
    json_response: bool = False
) -> str | None:

    if not KEY:
        print("Gemini error: GEMINI_API_KEY is not configured.")
        return None

    language = LANG_NAME.get(lang, "simple English")

    contents = _clean_history(history)

    # The latest question is sent after the previous conversation.
    contents.append({
        "role": "user",
        "parts": [{"text": user_prompt}],
    })

    generation_config = {
        "temperature": 0.2,
        "maxOutputTokens": 900,
    }

    if json_response:
        generation_config["responseMimeType"] = "application/json"

    payload = {
        "systemInstruction": {
            "parts": [{
                "text": SYSTEM + f"\nRespond in {language}."
            }]
        },
        "contents": contents,
        "generationConfig": generation_config,
    }

    try:
        response = httpx.post(
            API_URL,
            headers={
                "x-goog-api-key": KEY,
                "Content-Type": "application/json",
            },
            json=payload,
            timeout=60,
        )

        response.raise_for_status()
        data = response.json()

        candidates = data.get("candidates", [])

        if not candidates:
            print("Gemini returned no candidates:", data)
            return None

        parts = candidates[0].get("content", {}).get("parts", [])

        answer_text = "".join(
            part.get("text", "")
            for part in parts
            if isinstance(part, dict)
        ).strip()

        return answer_text or None

    except httpx.HTTPStatusError as e:
        print(
            "Gemini HTTP error:",
            e.response.status_code,
            e.response.text[:1500]
        )
        return None

    except Exception as e:
        print("Gemini connection error:", repr(e))
        return None


def answer(
    question: str,
    chunks,
    lang="en",
    context="",
    history=None
) -> str | None:

    prompt = f"""
FARMER CONTEXT:
{context or "No additional crop context was supplied."}

FARMGUIDE DOCUMENT PASSAGES:
{_passages(chunks)}

LATEST FARMER QUESTION:
{question}

Answer the latest question. Use relevant passages when available.
If none are relevant, answer using careful general agricultural knowledge.
Do not claim that an answer is supported by a guide when it is not.
"""

    return chat(prompt, lang, history)


def steps(crop: str, disease: str, chunks, lang="en") -> list[str] | None:

    prompt = f"""
Crop: {crop}
Detected problem: {disease}

Relevant FarmGuide passages:
{_passages(chunks)}

Provide 3 to 4 short, practical treatment or management steps.

Use only information supported by the passages.
Do not invent pesticide doses, chemical quantities, product names,
or treatment schedules. If details are missing, tell the farmer to
follow the registered product label or ask a local agricultural officer.

Return ONLY a JSON array of short strings.
"""

    txt = chat(prompt, lang, json_response=True)

    if not txt:
        return None

    try:
        result = json.loads(txt)

        if not isinstance(result, list):
            return None

        result = [
            str(item).strip()
            for item in result
            if isinstance(item, str) and item.strip()
        ]

        return result[:4] or None

    except (json.JSONDecodeError, TypeError):
        print("Gemini did not return valid JSON for diagnosis steps.")
        return None
