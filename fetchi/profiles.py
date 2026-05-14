from dataclasses import dataclass
from fetchi.config import load_config, save_config


@dataclass
class Profile:
    name: str
    type: str  # "ollama" or "anthropic"
    url: str
    model: str
    api_key: str
    color: str


def load_profiles():
    config = load_config()
    return [Profile(**p) for p in config.get("profiles", [])]


def save_profiles(profiles):
    config = load_config()
    config["profiles"] = [
        {
            "name": p.name,
            "type": p.type,
            "url": p.url,
            "model": p.model,
            "api_key": p.api_key,
            "color": p.color,
        }
        for p in profiles
    ]
    save_config(config)
