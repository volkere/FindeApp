from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml


@dataclass(frozen=True)
class AgentConfig:
    name: str
    language: str


@dataclass(frozen=True)
class ModelConfig:
    chat_gguf_repo: str
    chat_gguf_file: str
    chat_transformers_repo: str
    embedder_repo: str
    reranker_repo: str


@dataclass(frozen=True)
class InferenceConfig:
    backend: str
    n_ctx: int
    n_threads: int
    temperature: float
    top_p: float
    repetition_penalty: float
    max_new_tokens: int


@dataclass(frozen=True)
class RagConfig:
    enabled: bool
    top_k_retrieval: int
    top_k_rerank: int
    chunk_size: int
    chunk_overlap: int


@dataclass(frozen=True)
class PathConfig:
    models_dir: Path
    knowledge_dir: Path
    vector_store: Path


@dataclass(frozen=True)
class Config:
    agent: AgentConfig
    models: ModelConfig
    inference: InferenceConfig
    rag: RagConfig
    paths: PathConfig
    root: Path


def load_config(config_path: Path | None = None) -> Config:
    root = Path(__file__).resolve().parent.parent
    path = config_path or (root / "config.yaml")
    raw: dict[str, Any] = yaml.safe_load(path.read_text(encoding="utf-8"))

    paths_raw = raw["paths"]
    return Config(
        agent=AgentConfig(**raw["agent"]),
        models=ModelConfig(**raw["models"]),
        inference=InferenceConfig(**raw["inference"]),
        rag=RagConfig(**raw["rag"]),
        paths=PathConfig(
            models_dir=root / paths_raw["models_dir"],
            knowledge_dir=root / paths_raw["knowledge_dir"],
            vector_store=root / paths_raw["vector_store"],
        ),
        root=root,
    )
