# Fetchi

A KDE Plasma widget that sends selected text to a local Ollama model or the Anthropic Claude API and streams the response back inline. Click the panel icon, pick an action, and the answer appears in the popup.

---

## Requirements

- KDE Plasma 6
- Python 3.10+
- `pip` (comes with Python)
- At least one of:
  - A running [Ollama](https://ollama.com) instance (local or remote)
  - An Anthropic API key

Optional clipboard tools (the daemon tries each in order):

- `wl-paste` (Wayland — part of `wl-clipboard`)
- `xsel` or `xclip` (X11)

---

## Install

### 1. Clone the repo

```bash
git clone https://github.com/youruser/fetchi-plasmoid.git
cd fetchi-plasmoid
```

### 2. Add the tray icon

Place a PNG named `fetchi.png` in the project root. Any 64×64 (or larger) icon works. The daemon uses it for the system tray.

### 3. Install the Python daemon

```bash
pip install --user -e .
```

This installs the `fetchi` command and the three required Python packages (`PyQt6`, `flask`, `requests`).

Make sure `~/.local/bin` is on your `PATH`. If it is not, add this to your `~/.bashrc` or `~/.zshrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Then reload your shell:

```bash
source ~/.bashrc   # or ~/.zshrc
```

### 4. Install the Plasma widget and start the daemon

```bash
bash install.sh
```

This does everything in one step:
- Copies the widget files to `~/.local/share/plasma/plasmoids/com.monty.fetchi/`
- Copies `fetchi.service` to `~/.config/systemd/user/` and enables it so the daemon starts now and on every login
- Restarts `plasmashell`

After plasmashell restarts, right-click your panel → **Add Widgets** → search for **Fetchi** and add it.

Check the daemon started cleanly:

```bash
systemctl --user status fetchi
```

---

## Configure profiles

Right-click the tray icon and choose **Settings**.

### Ollama profile

| Field | Value |
|---|---|
| Type | Ollama |
| URL | `http://192.168.1.2:11434` (or wherever Ollama is running) |
| Model | Click **Fetch Models** to pull the list, or type a name like `qwen3:1.7b` |

### Anthropic profile

| Field | Value |
|---|---|
| Type | Anthropic |
| Model | `claude-sonnet-4-6` (or any Claude model name) |
| API Key | Your key from [console.anthropic.com](https://console.anthropic.com) |

Config is saved to `~/.config/fetchi/config.json`.

---

## Usage

1. Select some text anywhere on your desktop.
2. Click the Fetchi icon in the panel.
3. Choose **Local** or **Claude** with the pills at the top.
4. Click one of the preset actions, or type a custom prompt and press **Enter** (or click the arrow button).
5. The daemon reads your selected text and streams the AI response into the popup.
6. Click **Copy to clipboard** to copy the response, or **← back** to return to the menu.

---

## Updating

Pull the latest changes and re-run the installer:

```bash
git pull
bash install.sh
```

The daemon does not need reinstalling unless `fetchi/` Python files changed, in which case:

```bash
pip install --user -e .
systemctl --user restart fetchi
```

---

## Uninstall

```bash
systemctl --user disable --now fetchi
rm ~/.config/systemd/user/fetchi.service
systemctl --user daemon-reload

pip uninstall fetchi

rm -rf ~/.local/share/plasma/plasmoids/com.monty.fetchi
rm -rf ~/.config/fetchi
```

Then restart plasmashell:

```bash
kquitapp6 plasmashell && plasmashell --replace &
```
