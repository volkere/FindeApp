from __future__ import annotations

from dataclasses import dataclass

from hein_bloed.chat import ChatModel, create_chat_model
from hein_bloed.config import Config, load_config
from hein_bloed.embedder import MankeiEmbedder
from hein_bloed.knowledge import ingest_directory
from hein_bloed.personality import build_system_prompt
from hein_bloed.reranker import MankeiReranker
from hein_bloed.vector_store import VectorStore


@dataclass
class AgentResponse:
    answer: str
    used_rag: bool
    sources: list[str]


class HeinBloedAgent:
    def __init__(self, config: Config | None = None) -> None:
        self.config = config or load_config()
        self.embedder = MankeiEmbedder(self.config)
        self.reranker = MankeiReranker(self.config)
        self.store = VectorStore(self.config.paths.vector_store)

        if self.config.rag.enabled and self.store.chunk_count == 0:
            ingest_directory(self.config, self.embedder, self.store)

        self.chat: ChatModel = create_chat_model(self.config)

    def ask(self, question: str, history: list[dict[str, str]] | None = None) -> AgentResponse:
        history = history or []
        rag_context: str | None = None
        sources: list[str] = []

        if self.config.rag.enabled and self.store.chunk_count > 0:
            candidates = self.store.search(
                self.embedder,
                question,
                top_k=self.config.rag.top_k_retrieval,
            )
            passages = [chunk.text for _, chunk in candidates]
            ranked = self.reranker.rerank(
                question,
                passages,
                top_k=self.config.rag.top_k_rerank,
            )
            if ranked:
                rag_context = "\n---\n".join(passage for _, passage in ranked)
                source_map = {chunk.text: chunk.source for _, chunk in candidates}
                sources = []
                for _, passage in ranked:
                    source = source_map.get(passage)
                    if source and source not in sources:
                        sources.append(source)

        messages: list[dict[str, str]] = [
            {"role": "system", "content": build_system_prompt(self.config.agent, rag_context)},
            *history,
            {"role": "user", "content": question},
        ]
        answer = self.chat.generate(messages)
        return AgentResponse(
            answer=answer,
            used_rag=bool(rag_context),
            sources=sources,
        )
