"""Isolierter GGUF-Chat-Worker (ohne PyTorch)."""
from __future__ import annotations

import json
import sys


def main() -> int:
    payload = json.load(sys.stdin)
    from llama_cpp import Llama

    llm = Llama(
        model_path=payload["model_path"],
        n_ctx=payload["n_ctx"],
        n_threads=payload["n_threads"],
        verbose=False,
    )
    response = llm.create_chat_completion(
        messages=payload["messages"],
        temperature=payload["temperature"],
        top_p=payload["top_p"],
        repeat_penalty=payload["repeat_penalty"],
        max_tokens=payload["max_tokens"],
    )
    answer = response["choices"][0]["message"]["content"].strip()
    json.dump({"answer": answer}, sys.stdout)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
