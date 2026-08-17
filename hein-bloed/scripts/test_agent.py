#!/usr/bin/env python3
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from hein_bloed.agent import HeinBloedAgent


def main() -> int:
    agent = HeinBloedAgent()
    cases = [
        ("Was ist die Finde-App?", True),
        ("Was ist die Hauptstadt von Bayern?", False),
    ]

    for question, expect_rag in cases:
        response = agent.ask(question)
        assert response.answer.strip(), f"Leere Antwort für: {question}"
        if expect_rag:
            assert response.used_rag, f"RAG erwartet für: {question}"
        print(f"OK: {question}")
        print(f"    {response.answer[:160]}...\n")

    print("Smoke-Test bestanden.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
