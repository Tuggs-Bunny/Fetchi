import json
import requests


class AnthropicStreamer:
    def stream(self, profile, prompt):
        headers = {
            "x-api-key": profile.api_key,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json",
        }
        body = {
            "model": profile.model,
            "max_tokens": 300,
            "stream": True,
            "system": "You are a concise assistant. Respond in 1-5 sentences maximum. Never use bullet points, headers, or lengthy explanations. Give only the direct answer. If asked to fix text, return only the fixed text with no commentary.",
            "messages": [{"role": "user", "content": prompt}],
        }
        try:
            with requests.post(
                "https://api.anthropic.com/v1/messages",
                headers=headers,
                json=body,
                stream=True,
                timeout=60,
            ) as resp:
                resp.raise_for_status()
                for raw_line in resp.iter_lines():
                    if not raw_line:
                        continue
                    line = raw_line.decode("utf-8") if isinstance(raw_line, bytes) else raw_line
                    if not line.startswith("data:"):
                        continue
                    data_str = line[5:].strip()
                    if data_str == "[DONE]":
                        break
                    try:
                        data = json.loads(data_str)
                    except json.JSONDecodeError:
                        continue
                    if data.get("type") == "content_block_delta":
                        delta = data.get("delta", {})
                        if delta.get("type") == "text_delta":
                            text = delta.get("text", "")
                            if text:
                                yield text
        except Exception as e:
            yield f"\n[Error: {e}]"
