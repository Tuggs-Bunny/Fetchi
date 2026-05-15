import json
from pathlib import Path

CONFIG_PATH = Path.home() / ".config" / "fetchi" / "config.json"


def _default_config():
    return {
        "profiles": [
            {
                "name": "Local",
                "type": "ollama",
                "url": "http://192.168.1.2:11434",
                "model": "qwen3:1.7b",
                "api_key": "",
                "color": "#185FA5",
            },
            {
                "name": "Claude",
                "type": "anthropic",
                "url": "",
                "model": "claude-sonnet-4-6",
                "api_key": "",
                "color": "#DA7756",
            },
        ],
        "active_profile": 0,
        "appearance": {
            "input_color": "#202326",
        },
    }


def load_config():
    if not CONFIG_PATH.exists():
        return _default_config()
    try:
        with open(CONFIG_PATH) as f:
            return json.load(f)
    except Exception:
        return _default_config()


def save_config(config):
    CONFIG_PATH.parent.mkdir(parents=True, exist_ok=True)
    with open(CONFIG_PATH, "w") as f:
        json.dump(config, f, indent=2)
