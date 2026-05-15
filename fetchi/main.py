import sys
import threading
from pathlib import Path

from PyQt6.QtWidgets import QApplication, QSystemTrayIcon, QMenu
from PyQt6.QtGui import QIcon, QAction
from PyQt6.QtCore import QObject, pyqtSignal

from flask import Flask, request, Response, jsonify

from fetchi.selection import get_selected_text
from fetchi.profiles import load_profiles
from fetchi.config import load_config, save_config
from fetchi.ollama import OllamaStreamer
from fetchi.anthropic_backend import AnthropicStreamer

flask_app = Flask(__name__)
_qt_app = None
_settings_window = None


class _Bridge(QObject):
    open_settings = pyqtSignal()


_bridge = _Bridge()


def _find_profile(name):
    profiles = load_profiles()
    for p in profiles:
        if p.name.lower() == name.lower():
            return p
    return profiles[0] if profiles else None


@flask_app.route("/selected-text", methods=["GET"])
def route_selected_text():
    return jsonify({"text": get_selected_text()})


@flask_app.route("/ask", methods=["POST"])
def route_ask():
    data = request.get_json(force=True, silent=True) or {}
    prompt = data.get("prompt", "")
    profile_name = data.get("profile", "")

    profile = _find_profile(profile_name)
    if profile is None:
        return jsonify({"error": "No profiles configured"}), 404

    def generate():
        streamer = AnthropicStreamer() if profile.type == "anthropic" else OllamaStreamer()
        for token in streamer.stream(profile, prompt):
            yield token

    return Response(
        generate(),
        mimetype="text/plain",
        headers={"X-Accel-Buffering": "no", "Cache-Control": "no-cache"},
    )


@flask_app.route("/settings", methods=["GET"])
def route_settings():
    _bridge.open_settings.emit()
    return jsonify({"ok": True})


@flask_app.route("/appearance", methods=["GET"])
def route_appearance_get():
    config = load_config()
    return jsonify(config.get("appearance", {"input_color": "#13131f"}))


@flask_app.route("/appearance", methods=["POST"])
def route_appearance_post():
    data = request.get_json(force=True, silent=True) or {}
    config = load_config()
    config.setdefault("appearance", {}).update(data)
    save_config(config)
    return jsonify({"ok": True})


@flask_app.route("/profiles", methods=["GET"])
def route_profiles():
    profiles = load_profiles()
    return jsonify(
        [
            {
                "name": p.name,
                "type": p.type,
                "url": p.url,
                "model": p.model,
                "color": p.color,
            }
            for p in profiles
        ]
    )


def _run_server():
    flask_app.run(
        host="127.0.0.1",
        port=9876,
        debug=False,
        threaded=True,
        use_reloader=False,
    )


def _open_settings():
    global _settings_window
    from settings.settings_window import SettingsWindow
    _settings_window = SettingsWindow()
    _settings_window.show()
    _settings_window.raise_()


def main():
    global _qt_app
    _qt_app = QApplication(sys.argv)
    _qt_app.setQuitOnLastWindowClosed(False)

    icon_path = Path(__file__).parent.parent / "logo.png"
    tray = QSystemTrayIcon(QIcon(str(icon_path)), _qt_app)

    menu = QMenu()
    settings_action = QAction("Settings", menu)
    quit_action = QAction("Quit", menu)
    settings_action.triggered.connect(_open_settings)
    quit_action.triggered.connect(_qt_app.quit)
    menu.addAction(settings_action)
    menu.addSeparator()
    menu.addAction(quit_action)
    tray.setContextMenu(menu)
    tray.show()

    _bridge.open_settings.connect(_open_settings)

    server_thread = threading.Thread(target=_run_server, daemon=True)
    server_thread.start()

    sys.exit(_qt_app.exec())


if __name__ == "__main__":
    main()
