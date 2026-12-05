
"""Crop-aware search over FarmGuide agricultural guides."""

import os
import re
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

GUIDE_DIR = Path(
    os.environ.get(
        "GUIDE_DIR",
        Path(__file__).resolve().parent.parent / "guides"
    )
)

MIN_SCORE = float(os.environ.get("RAG_MIN_SCORE", "0.08"))

CROP_ALIASES = {
    "potato": ["potato", "potatoes", "irish potato"],
    "tomato": ["tomato", "tomatoes"],
    "grape": ["grape", "grapes", "grapevine", "vineyard"],
    "maize": ["maize", "corn"],
    "wheat": ["wheat"],
    "rice": ["rice", "paddy"],
    "cotton": ["cotton"],
    "onion": ["onion", "onions"],
    "chilli": ["chilli", "chili", "chillies"],
    "apple": ["apple", "apples"],
    "mango": ["mango", "mangoes"],
    "banana": ["banana", "bananas"],
    "citrus": ["citrus", "orange", "oranges", "lemon", "lemons"],
}


@dataclass
class Chunk:
    text: str
    source: str
    page: int | None
    crop: str | None = None


def _contains_term(text: str, term: str) -> bool:
    pattern = r"(?<![a-z])" + re.escape(term) + r"(?![a-z])"
    return re.search(pattern, text.lower()) is not None


def detect_crop_name(text: str) -> str | None:
    text = text.lower()

    for crop, aliases in CROP_ALIASES.items():
        if any(_contains_term(text, alias) for alias in aliases):
            return crop

    return None


def _chunks_from_text(
    text,
    source,
    page,
    size=900,
    overlap=150,
    document_crop=None
):
    text = re.sub(r"\s+", " ", text).strip()

    out = []
    i = 0

    # Use document crop when the passage itself does not name a crop.
    detected_crop = detect_crop_name(text) or document_crop

    while i < len(text):
        piece = text[i:i + size]

        if len(piece) > 120:
            piece_crop = detect_crop_name(piece) or detected_crop

            out.append(
                Chunk(
                    text=piece,
                    source=source,
                    page=page,
                    crop=piece_crop
                )
            )

        i += size - overlap

    return out


def load_chunks(folder: Path) -> list[Chunk]:
    chunks = []

    if not folder.exists():
        print("Guide folder not found:", folder)
        return chunks

    for f in sorted(folder.iterdir()):
        if not f.is_file():
            continue

        name = f.stem.replace("_", " ")
        document_crop = detect_crop_name(name)

        if f.suffix.lower() == ".pdf":
            from pypdf import PdfReader

            try:
                for n, pg in enumerate(PdfReader(str(f)).pages, 1):
                    chunks.extend(
                        _chunks_from_text(
                            pg.extract_text() or "",
                            name,
                            n,
                            document_crop=document_crop
                        )
                    )
            except Exception as e:
                print("Could not read", f.name, e)

        elif f.suffix.lower() in {".txt", ".md"}:
            chunks.extend(
                _chunks_from_text(
                    f.read_text(errors="ignore"),
                    name,
                    None,
                    document_crop=document_crop
                )
            )

    return chunks


class GuideSearch:
    def __init__(self, folder: Path = GUIDE_DIR):
        self.chunks = load_chunks(folder)
        self.vec = None
        self.matrix = None

        if self.chunks:
            self.vec = TfidfVectorizer(
                sublinear_tf=True,
                ngram_range=(1, 2),
                stop_words="english",
                min_df=1
            )

            self.matrix = self.vec.fit_transform(
                [chunk.text for chunk in self.chunks]
            )

    @property
    def size(self) -> int:
        return len(self.chunks)

    def detect_crop(self, query: str) -> str | None:
        return detect_crop_name(query)

    def _matches_crop(self, chunk: Chunk, crop: str) -> bool:
        requested = crop.lower()

        # Prefer crop metadata established from the guide document.
        if chunk.crop:
            return chunk.crop == requested

        # Fall back to explicit crop names in the passage or filename.
        aliases = CROP_ALIASES.get(requested, [requested])
        text = chunk.text + " " + chunk.source

        return any(_contains_term(text, alias) for alias in aliases)

    def search(
        self,
        query: str,
        k=4,
        crop: str | None = None
    ) -> list[tuple[Chunk, float]]:

        if self.vec is None or not query.strip():
            return []

        selected_crop = (
            crop.strip().lower()
            if crop and crop.strip()
            else self.detect_crop(query)
        )

        q = self.vec.transform([query])
        raw = (self.matrix @ q.T).toarray().ravel()

        if selected_crop:
            candidates = [
                i for i, chunk in enumerate(self.chunks)
                if self._matches_crop(chunk, selected_crop)
            ]
        else:
            candidates = list(range(len(self.chunks)))

        ranked = sorted(
            candidates,
            key=lambda i: raw[i],
            reverse=True
        )

        results = []

        for i in ranked:
            if raw[i] < MIN_SCORE:
                continue

            results.append((self.chunks[i], float(raw[i])))

            if len(results) >= k:
                break

        return results
