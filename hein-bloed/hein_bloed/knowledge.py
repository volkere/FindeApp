from __future__ import annotations

import re
from pathlib import Path

from hein_bloed.config import Config
from hein_bloed.embedder import MankeiEmbedder
from hein_bloed.vector_store import StoredChunk, VectorStore


def split_text(text: str, chunk_size: int, chunk_overlap: int) -> list[str]:
    text = re.sub(r"\s+", " ", text.strip())
    if not text:
        return []

    if len(text) <= chunk_size:
        return [text]

    chunks: list[str] = []
    start = 0
    while start < len(text):
        end = min(start + chunk_size, len(text))
        chunk = text[start:end].strip()
        if chunk:
            chunks.append(chunk)
        if end >= len(text):
            break
        start = max(end - chunk_overlap, start + 1)
    return chunks


def ingest_directory(
    config: Config,
    embedder: MankeiEmbedder,
    store: VectorStore,
    knowledge_dir: Path | None = None,
) -> int:
    source_dir = knowledge_dir or config.paths.knowledge_dir
    if not source_dir.exists():
        return 0

    added = 0
    for path in sorted(source_dir.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in {".txt", ".md"}:
            continue

        text = path.read_text(encoding="utf-8")
        chunks = split_text(text, config.rag.chunk_size, config.rag.chunk_overlap)
        stored_chunks: list[StoredChunk] = []

        for index, chunk in enumerate(chunks):
            chunk_id = f"{path.stem}-{index}"
            stored_chunks.append(
                StoredChunk(
                    id=chunk_id,
                    text=chunk,
                    source=str(path.relative_to(source_dir)),
                )
            )

        store.add_chunks(embedder, stored_chunks)
        added += len(stored_chunks)

    return added
