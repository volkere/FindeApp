# Hein Blöd

Lokaler deutscher KI-Agent mit der Mankei-Modellfamilie von [Keyvan AI](https://huggingface.co/keyvan-ai).

**Hein Blöd** antwortet auf Deutsch, nutzt optional RAG mit Embedder und Reranker und läuft vollständig lokal auf der CPU.

## Architektur

```text
Frage
  -> Mankei-326M-Embedder (Retrieval, PyTorch)
  -> Mankei-326M-Reranker (Feinsortierung, PyTorch)
  -> Mankei-1B-Chat-GGUF (Antwort, llama.cpp im Subprozess)
  -> Hein Blöd
```

Der Chat läuft bewusst in einem isolierten Subprozess ohne PyTorch, damit llama.cpp und die RAG-Modelle stabil nebeneinander funktionieren.

Verwendete Modelle:

| Rolle | Modell | Hugging Face |
|---|---|---|
| Chat | Mankei-1B-Chat-GGUF (Q4_K_M) | [Link](https://huggingface.co/keyvan-ai/Mankei-1B-Chat-GGUF) |
| Embeddings | Mankei-326M-Embedder | [Link](https://huggingface.co/keyvan-ai/Mankei-326M-Embedder) |
| Reranking | Mankei-326M-Reranker | [Link](https://huggingface.co/keyvan-ai/Mankei-326M-Reranker) |

Hinweis: Der Link `Mankei-1B-Reranker` zeigt auf dasselbe Reranker-Modell wie `Mankei-326M-Reranker`.

## Voraussetzungen

- Python 3.10+
- ca. 4 GB freier RAM (Modelle nacheinander geladen)
- ca. 2 GB Speicherplatz für Modell-Downloads
- Internet nur beim ersten Modell-Download

## Installation

```bash
cd hein-bloed
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Optional: Modelle vorab laden (sonst passiert das beim ersten Chat-Start):

```bash
python scripts/setup_models.py
```

## Chat starten

```bash
python scripts/run_chat.py
```

Befehle in der CLI:

- `/exit` oder `/quit` — beenden
- `/clear` — Gesprächsverlauf löschen

Optionen:

```bash
python scripts/run_chat.py --no-rag          # nur Chat, ohne Wissensbasis
python scripts/run_chat.py --ingest          # Wissensbasis neu einlesen
```

## Wissensbasis erweitern

Textdateien (`.txt`, `.md`) unter `data/knowledge/` ablegen und einlesen:

```bash
python scripts/ingest.py
```

## Konfiguration

Alles in `config.yaml`:

- `inference.backend`: `gguf` (Standard, CPU-effizient) oder `transformers`
- `inference.n_threads`: CPU-Threads für llama.cpp
- `rag.top_k_retrieval` / `rag.top_k_rerank`: Retrieval-Parameter
- Modell-Repos und Pfade

## Projektstruktur

```text
hein-bloed/
  config.yaml
  requirements.txt
  hein_bloed/
    agent.py
    chat.py
    embedder.py
    reranker.py
    vector_store.py
    knowledge.py
    personality.py
  scripts/
    run_chat.py
    ingest.py
    setup_models.py
    test_agent.py
  data/
    knowledge/
    vector_store/
```

## Smoke-Test

```bash
python scripts/test_agent.py
```

## Troubleshooting

- **Langsamer erster Start:** Modelle werden von Hugging Face geladen (~2 GB).
- **GGUF statt Transformers:** In `config.yaml` steht `inference.backend: gguf` (empfohlen für CPU).
- **Transformers-Fallback:** Bei GGUF-Problemen `inference.backend: transformers` setzen.
- **Kleinerer PyTorch-Download:** `pip install torch --index-url https://download.pytorch.org/whl/cpu`

Die Mankei-Modelle stehen unter Apache-2.0. Dieser Agent-Code ist Teil des Finde-Projekts.
