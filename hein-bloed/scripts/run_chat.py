#!/usr/bin/env python3
from __future__ import annotations

import argparse
import shutil
import sys
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from rich.console import Console
from rich.markdown import Markdown
from rich.panel import Panel

from hein_bloed.agent import HeinBloedAgent
from hein_bloed.config import load_config
from hein_bloed.knowledge import ingest_directory


def main() -> int:
    parser = argparse.ArgumentParser(description="Hein Blöd — lokaler Mankei-KI-Agent")
    parser.add_argument("--config", type=Path, default=None, help="Pfad zur config.yaml")
    parser.add_argument("--ingest", action="store_true", help="Wissensbasis neu einlesen")
    parser.add_argument("--no-rag", action="store_true", help="RAG deaktivieren")
    args = parser.parse_args()

    console = Console()
    config = load_config(args.config)
    if args.no_rag:
        config = replace(config, rag=replace(config.rag, enabled=False))

    console.print(
        Panel.fit(
            "[bold cyan]Hein Blöd[/bold cyan]\n"
            "Lokaler deutscher KI-Agent auf Mankei-Modellen.\n"
            "Tippe [bold]/exit[/bold] oder [bold]/quit[/bold] zum Beenden.",
            title="Willkommen",
        )
    )

    console.print("[dim]Lade Modelle … (beim ersten Start werden sie heruntergeladen)[/dim]")
    agent = HeinBloedAgent(config)

    if args.ingest:
        added = ingest_directory(config, agent.embedder, agent.store)
        console.print(f"[green]Wissensbasis eingelesen:[/green] {added} Chunks")

    console.print(
        f"[dim]Wissens-Chunks: {agent.store.chunk_count} | "
        f"Chat-Backend: {config.inference.backend}[/dim]\n"
    )

    history: list[dict[str, str]] = []
    while True:
        try:
            question = console.input("[bold green]Du:[/bold green] ").strip()
        except (EOFError, KeyboardInterrupt):
            console.print("\n[dim]Tschüss![/dim]")
            return 0

        if not question:
            continue
        if question.lower() in {"/exit", "/quit", "exit", "quit"}:
            console.print("[dim]Tschüss![/dim]")
            return 0
        if question.lower() == "/clear":
            history.clear()
            console.print("[dim]Verlauf gelöscht.[/dim]")
            continue

        with console.status("[bold cyan]Hein Blöd denkt nach …[/bold cyan]"):
            response = agent.ask(question, history=history)

        history.append({"role": "user", "content": question})
        history.append({"role": "assistant", "content": response.answer})

        meta = []
        if response.used_rag:
            meta.append("RAG aktiv")
        if response.sources:
            meta.append("Quellen: " + ", ".join(response.sources))
        if meta:
            console.print(f"[dim]{' | '.join(meta)}[/dim]")

        console.print(Panel(Markdown(response.answer), title="Hein Blöd", border_style="cyan"))


if __name__ == "__main__":
    raise SystemExit(main())
