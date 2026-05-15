import json
import requests


class OllamaStreamer:
    def stream(self, profile, prompt):
        url = f"{profile.url.rstrip('/')}/api/generate"
        try:
            with requests.post(
                url,
                json={"model": profile.model, "prompt": prompt, "stream": True, "system": "You are a concise assistant. Respond in 1-5 sentences maximum. Never use bullet points, headers, or lengthy explanations. Give only the direct answer. If asked to fix text, return only the fixed text with no commentary.", "options": {"num_predict": 300, "temperature": 0.7}},
                stream=True,
                timeout=60,
            ) as resp:
                resp.raise_for_status()
                for line in resp.iter_lines():
                    if not line:
                        continue
                    try:
                        data = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    token = data.get("response", "")
                    if token:
                        yield token
                    if data.get("done"):
                        break
        except Exception as e:
            yield f"\n[Error: {e}]"
