"""Search over the agriculture guides (PDF, TXT, MD in guides/). TF-IDF keeps the server small."""
import os, re
from dataclasses import dataclass
from pathlib import Path
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

GUIDE_DIR = Path(os.environ.get("GUIDE_DIR", Path(__file__).resolve().parent.parent / "guides"))
MIN_SCORE = float(os.environ.get("RAG_MIN_SCORE", "0.08"))


@dataclass
class Chunk:
    text: str
    source: str   # file name without extension
    page: int | None


def _chunks_from_text(text: str, source: str, page: int | None, size=900, overlap=150):
    text = re.sub(r"\s+", " ", text).strip()
    out, i = [], 0
    while i < len(text):
        piece = text[i:i + size]
        if len(piece) > 120:
            out.append(Chunk(piece, source, page))
        i += size - overlap
    return out


def load_chunks(folder: Path) -> list[Chunk]:
    chunks: list[Chunk] = []
    if not folder.exists():
        return chunks
    for f in sorted(folder.iterdir()):
        name = f.stem.replace("_", " ")
        if f.suffix.lower() == ".pdf":
            from pypdf import PdfReader
            try:
                for n, pg in enumerate(PdfReader(str(f)).pages, 1):
                    chunks += _chunks_from_text(pg.extract_text() or "", name, n)
            except Exception as e:  # a broken PDF must not stop the server
                print("could not read", f.name, e)
        elif f.suffix.lower() in {".txt", ".md"}:
            chunks += _chunks_from_text(f.read_text(errors="ignore"), name, None)
    return chunks


class GuideSearch:
    def __init__(self, folder: Path = GUIDE_DIR):
        self.chunks = load_chunks(folder)
        self.vec = None
        if self.chunks:
            self.vec = TfidfVectorizer(sublinear_tf=True, ngram_range=(1, 2), stop_words="english", min_df=1)
            self.matrix = self.vec.fit_transform([c.text for c in self.chunks])

    @property
    def size(self) -> int:
        return len(self.chunks)

    def search(self, query: str, k=4, crop: str | None = None) -> list[tuple[Chunk, float]]:
        if not self.vec:
            return []
        q = self.vec.transform([query])
        raw = (self.matrix @ q.T).toarray().ravel()
        scores = raw.copy()
        if crop:  # gently prefer passages that mention the crop
            names = {crop.lower()} | ({"corn"} if crop.lower() == "maize" else set())
            boost = np.array([0.04 if any(c in ch.text.lower() or c in ch.source.lower() for c in names) else 0.0 for ch in self.chunks])
            scores = scores + boost * (scores > 0)
        idx = np.argsort(-scores)[:k]
        return [(self.chunks[i], float(scores[i])) for i in idx if raw[i] >= MIN_SCORE]
