from __future__ import annotations

import torch
import torch.nn as nn
from huggingface_hub import hf_hub_download
from transformers import AutoModel, AutoTokenizer

from hein_bloed.config import Config


class MankeiReranker:
    def __init__(self, config: Config) -> None:
        repo = config.models.reranker_repo
        self._tokenizer = AutoTokenizer.from_pretrained(repo)
        base = AutoModel.from_pretrained(repo, dtype=torch.bfloat16).eval()
        self._base = base
        self._head = nn.Linear(base.config.hidden_size, 1)
        head_path = hf_hub_download(repo, "head.pt")
        self._head.load_state_dict(torch.load(head_path, map_location="cpu", weights_only=True))
        self._head.eval()

    @torch.no_grad()
    def score(self, query: str, passages: list[str]) -> list[float]:
        if not passages:
            return []

        pairs = [f"Frage: {query}\nPassage: {passage}" for passage in passages]
        encoded = self._tokenizer(
            pairs,
            padding=True,
            truncation=True,
            max_length=192,
            return_tensors="pt",
        )
        hidden = self._base(**encoded).last_hidden_state
        last_indices = encoded.attention_mask.sum(1) - 1
        pooled = hidden[torch.arange(hidden.size(0)), last_indices].float()
        scores = self._head(pooled).squeeze(-1)
        return scores.tolist()

    def rerank(self, query: str, passages: list[str], top_k: int) -> list[tuple[float, str]]:
        scores = self.score(query, passages)
        ranked = sorted(zip(scores, passages), reverse=True)
        return ranked[:top_k]
