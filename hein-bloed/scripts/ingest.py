#!/usr/bin/env python3
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from hein_bloed.config import load_config
from hein_bloed.embedder import MankeiEmbedder
from hein_bloed.knowledge import ingest_directory
from hein_bloed.vector_store import VectorStore


def main() -> int:
    parser = argparse.ArgumentParser(description="Wissensbasis für Hein Blöd einlesen")
    parser.add_argument("--config", type=Path, default=None)
    parser.add_argument("--dir", type=Path, default=None, help="Wissensverzeichnis")
    parser.add_argument("--rebuild", action="store_true", help="Vector Store neu aufbauen")
    args = parser.parse_args()

    config = load_config(args.config)
    if args.rebuild and config.paths.vector_store.exists():
        shutil.rmtree(config.paths.vector_store)

    embedder = MankeiEmbedder(config)
    store = VectorStore(config.paths.vector_store)

    knowledge_dir = args.dir or config.paths.knowledge_dir
    added = ingest_directory(config, embedder, store, knowledge_dir=knowledge_dir)
    print(f"Fertig: {added} Chunks aus {knowledge_dir}")
    print(f"Gesamt im Vector Store: {store.chunk_count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
