from __future__ import annotations

import torch
import torch.nn.functional as F
from transformers import AutoModel, AutoTokenizer

from hein_bloed.config import Config


class MankeiEmbedder:
    QUERY_PREFIX = "query: "
    PASSAGE_PREFIX = "passage: "

    def __init__(self, config: Config) -> None:
        repo = config.models.embedder_repo
        self._tokenizer = AutoTokenizer.from_pretrained(repo)
        self._model = AutoModel.from_pretrained(repo, dtype=torch.bfloat16).eval()

    def embed_queries(self, texts: list[str]) -> torch.Tensor:
        prefixed = [self._prefix(text, self.QUERY_PREFIX) for text in texts]
        return self._embed(prefixed)

    def embed_passages(self, texts: list[str]) -> torch.Tensor:
        prefixed = [self._prefix(text, self.PASSAGE_PREFIX) for text in texts]
        return self._embed(prefixed)

    @staticmethod
    def _prefix(text: str, prefix: str) -> str:
        return text if text.startswith(prefix) else f"{prefix}{text}"

    @torch.no_grad()
    def _embed(self, texts: list[str]) -> torch.Tensor:
        encoded = self._tokenizer(
            texts,
            padding=True,
            truncation=True,
            max_length=256,
            return_tensors="pt",
        )
        hidden = self._model(**encoded).last_hidden_state
        last_indices = encoded.attention_mask.sum(1) - 1
        pooled = hidden[torch.arange(hidden.size(0)), last_indices].float()
        return F.normalize(pooled, dim=-1)
