#!/usr/bin/env python3
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from huggingface_hub import hf_hub_download

from hein_bloed.config import load_config
from hein_bloed.embedder import MankeiEmbedder
from hein_bloed.reranker import MankeiReranker


def download_gguf(config) -> str:
    models_dir = config.paths.models_dir
    models_dir.mkdir(parents=True, exist_ok=True)
    return hf_hub_download(
        repo_id=config.models.chat_gguf_repo,
        filename=config.models.chat_gguf_file,
        local_dir=str(models_dir),
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Mankei-Modelle für Hein Blöd vorab laden")
    parser.add_argument("--config", type=Path, default=None)
    parser.add_argument("--chat-only", action="store_true")
    args = parser.parse_args()

    config = load_config(args.config)
    print("Lade Chat-GGUF …")
    chat_path = download_gguf(config)
    print(f"  -> {chat_path}")

    if args.chat_only:
        return 0

    print("Lade Embedder …")
    MankeiEmbedder(config)
    print("  -> OK")

    print("Lade Reranker …")
    MankeiReranker(config)
    print("  -> OK")

    print("Alle Modelle bereit.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
