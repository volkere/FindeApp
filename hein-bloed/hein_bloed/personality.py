from __future__ import annotations

from hein_bloed.config import AgentConfig


def build_system_prompt(config: AgentConfig, rag_context: str | None = None) -> str:
    base = f"""Du bist {config.name}, ein freundlicher lokaler Assistent.

Antworte kurz auf Deutsch. Wenn du etwas nicht sicher weißt, sag das ehrlich.
Erfinde keine Fakten."""

    if rag_context:
        base += f"""

Nutze bevorzugt diese Notizen:
{rag_context}"""

    return base
