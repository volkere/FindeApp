from __future__ import annotations

from abc import ABC, abstractmethod

from hein_bloed.config import Config


class ChatModel(ABC):
    @abstractmethod
    def generate(self, messages: list[dict[str, str]]) -> str:
        raise NotImplementedError


class GgufChatModel(ChatModel):
    def __init__(self, config: Config) -> None:
        from huggingface_hub import hf_hub_download

        models_dir = config.paths.models_dir
        models_dir.mkdir(parents=True, exist_ok=True)

        self._model_path = hf_hub_download(
            repo_id=config.models.chat_gguf_repo,
            filename=config.models.chat_gguf_file,
            local_dir=str(models_dir),
        )
        self._n_ctx = config.inference.n_ctx
        self._n_threads = config.inference.n_threads
        self._temperature = config.inference.temperature
        self._top_p = config.inference.top_p
        self._repeat_penalty = config.inference.repetition_penalty
        self._max_tokens = config.inference.max_new_tokens

    def generate(self, messages: list[dict[str, str]]) -> str:
        import json
        import subprocess
        import sys
        from pathlib import Path

        payload = {
            "model_path": self._model_path,
            "n_ctx": self._n_ctx,
            "n_threads": self._n_threads,
            "temperature": self._temperature,
            "top_p": self._top_p,
            "repeat_penalty": self._repeat_penalty,
            "max_tokens": self._max_tokens,
            "messages": messages,
        }
        worker = Path(__file__).resolve().parent / "chat_worker.py"
        result = subprocess.run(
            [sys.executable, str(worker)],
            input=json.dumps(payload),
            text=True,
            capture_output=True,
            check=False,
        )
        if result.returncode != 0:
            raise RuntimeError(result.stderr.strip() or "GGUF-Chat-Worker fehlgeschlagen")
        return json.loads(result.stdout)["answer"]


class TransformersChatModel(ChatModel):
    def __init__(self, config: Config) -> None:
        import torch
        from transformers import AutoModelForCausalLM, AutoTokenizer

        self._tokenizer = AutoTokenizer.from_pretrained(config.models.chat_transformers_repo)
        self._model = AutoModelForCausalLM.from_pretrained(
            config.models.chat_transformers_repo,
            dtype=torch.bfloat16,
        )
        self._model.eval()
        self._temperature = config.inference.temperature
        self._top_p = config.inference.top_p
        self._repeat_penalty = config.inference.repetition_penalty
        self._max_new_tokens = config.inference.max_new_tokens

    def generate(self, messages: list[dict[str, str]]) -> str:
        import torch

        encoded = self._tokenizer.apply_chat_template(
            messages,
            add_generation_prompt=True,
            return_tensors="pt",
            tokenize=True,
        )
        if hasattr(encoded, "input_ids"):
            input_ids = encoded["input_ids"]
        else:
            input_ids = encoded

        with torch.no_grad():
            output = self._model.generate(
                input_ids,
                max_new_tokens=self._max_new_tokens,
                temperature=self._temperature,
                top_p=self._top_p,
                repetition_penalty=self._repeat_penalty,
                do_sample=True,
            )
        return self._tokenizer.decode(
            output[0][input_ids.shape[1]:],
            skip_special_tokens=True,
        ).strip()


def create_chat_model(config: Config) -> ChatModel:
    backend = config.inference.backend.lower()
    if backend == "transformers":
        return TransformersChatModel(config)
    if backend == "gguf":
        try:
            return GgufChatModel(config)
        except Exception as exc:
            print(f"GGUF-Backend nicht verfügbar ({exc}), wechsle zu transformers …")
            return TransformersChatModel(config)
    raise ValueError(f"Unbekannter Chat-Backend: {backend}")
