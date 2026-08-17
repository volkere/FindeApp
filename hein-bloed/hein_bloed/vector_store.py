from __future__ import annotations

import json
from dataclasses import asdict, dataclass
from pathlib import Path

import numpy as np
import torch

from hein_bloed.embedder import MankeiEmbedder


@dataclass
class StoredChunk:
    id: str
    text: str
    source: str


class VectorStore:
    def __init__(self, store_dir: Path) -> None:
        self._store_dir = store_dir
        self._store_dir.mkdir(parents=True, exist_ok=True)
        self._meta_path = self._store_dir / "chunks.json"
        self._embeddings_path = self._store_dir / "embeddings.npy"
        self._chunks: list[StoredChunk] = []
        self._embeddings: np.ndarray | None = None
        self._load()

    @property
    def chunk_count(self) -> int:
        return len(self._chunks)

    def _load(self) -> None:
        if self._meta_path.exists():
            raw = json.loads(self._meta_path.read_text(encoding="utf-8"))
            self._chunks = [StoredChunk(**item) for item in raw]
        if self._embeddings_path.exists():
            self._embeddings = np.load(self._embeddings_path)

    def _save(self) -> None:
        self._meta_path.write_text(
            json.dumps([asdict(chunk) for chunk in self._chunks], ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        if self._embeddings is not None:
            np.save(self._embeddings_path, self._embeddings)

    def add_chunks(self, embedder: MankeiEmbedder, chunks: list[StoredChunk]) -> None:
        if not chunks:
            return

        texts = [chunk.text for chunk in chunks]
        vectors = embedder.embed_passages(texts).cpu().numpy()

        if self._embeddings is None:
            self._embeddings = vectors
        else:
            self._embeddings = np.vstack([self._embeddings, vectors])

        self._chunks.extend(chunks)
        self._save()

    def search(self, embedder: MankeiEmbedder, query: str, top_k: int) -> list[tuple[float, StoredChunk]]:
        if not self._chunks or self._embeddings is None:
            return []

        query_vec = embedder.embed_queries([query]).cpu().numpy()
        scores = (self._embeddings @ query_vec.T).squeeze()
        if scores.ndim == 0:
            indices = np.array([int(np.argmax(scores))])
            score_values = np.array([float(scores)])
        else:
            top_indices = np.argsort(scores)[::-1][:top_k]
            indices = top_indices
            score_values = scores[top_indices]

        return [(float(score), self._chunks[int(index)]) for score, index in zip(score_values, indices)]
