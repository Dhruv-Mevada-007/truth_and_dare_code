"""
Thin client around the Mistral AI chat completions API.

The API key is read from settings (sourced from an environment variable),
never from the client app. If the key is missing, callers get a clear
error so the Flutter app can fall back to the static question bank.
"""

import json
import logging

import requests
from django.conf import settings

logger = logging.getLogger(__name__)

MISTRAL_CHAT_URL = "https://api.mistral.ai/v1/chat/completions"


class MistralNotConfigured(Exception):
    """Raised when no Mistral API key is configured on the server."""


class MistralRequestError(Exception):
    """Raised when the Mistral API call fails or returns malformed data."""


def _build_prompt(target_name, asker_name, mode, category, recent_questions, round_number):
    recent_block = ""
    if recent_questions:
        recent_list = "\n".join(f"- {q}" for q in recent_questions[-6:])
        recent_block = (
            "\nAvoid repeating or closely resembling any of these recently used "
            f"prompts:\n{recent_list}\n"
        )

    asker_line = (
        f"{asker_name} is asking {target_name}."
        if mode == "one_to_one"
        else f"The whole group is asking {target_name} together."
    )

    category_line = (
        f"Lean toward the '{category}' vibe where it fits naturally."
        if category and category != "random"
        else "Mix the vibe freely (funny, friendship, lightly embarrassing) but keep it tasteful."
    )

    return f"""You are the witty host of a party game called Truth & Dare, currently on round {round_number}.
{asker_line}
{category_line}
{recent_block}
Generate fresh, fun, party-appropriate content for {target_name}. Avoid anything explicit, cruel,
dangerous, or that targets protected characteristics. Keep each item short enough to read aloud in
one breath (max ~20 words).

Respond with ONLY valid JSON, no markdown fences, no preamble, in exactly this shape:
{{
  "truths": ["question 1", "question 2", "question 3"],
  "dares": ["dare 1", "dare 2", "dare 3"]
}}"""


def generate_suggestions(
    target_name,
    asker_name=None,
    mode="group",
    category=None,
    recent_questions=None,
    round_number=1,
):
    """
    Calls Mistral to generate 3 truth questions + 3 dares tailored to the
    current turn. Returns a dict: {"truths": [...], "dares": [...]}.
    """
    api_key = getattr(settings, "MISTRAL_API_KEY", None)
    if not api_key or api_key.strip() in ("", "your_mistral_api_key_here"):
        raise MistralNotConfigured("MISTRAL_API_KEY is not set on the server.")

    prompt = _build_prompt(
        target_name=target_name,
        asker_name=asker_name or "Someone",
        mode=mode,
        category=category,
        recent_questions=recent_questions or [],
        round_number=round_number,
    )

    payload = {
        "model": "mistral-small-latest",
        "messages": [{"role": "user", "content": prompt}],
        "temperature": 0.9,
        "max_tokens": 500,
        "response_format": {"type": "json_object"},
    }
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }

    try:
        response = requests.post(MISTRAL_CHAT_URL, json=payload, headers=headers, timeout=15)
        response.raise_for_status()
    except requests.RequestException as exc:
        logger.warning("Mistral API request failed: %s", exc)
        raise MistralRequestError(str(exc)) from exc

    try:
        data = response.json()
        content = data["choices"][0]["message"]["content"]
        parsed = json.loads(content)
        truths = [str(t) for t in parsed.get("truths", [])][:5]
        dares = [str(d) for d in parsed.get("dares", [])][:5]
        if not truths and not dares:
            raise ValueError("Empty truths/dares in Mistral response")
        return {"truths": truths, "dares": dares}
    except (KeyError, ValueError, json.JSONDecodeError) as exc:
        logger.warning("Mistral API returned unexpected payload: %s", exc)
        raise MistralRequestError("Mistral returned an unexpected response format.") from exc
