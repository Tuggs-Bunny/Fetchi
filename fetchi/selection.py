import subprocess


def get_selected_text():
    commands = [
        ["wl-paste", "--primary", "--no-newline"],
        ["xsel", "--primary"],
        ["xclip", "-selection", "primary"],
    ]
    for cmd in commands:
        try:
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=2)
            if result.returncode == 0:
                return result.stdout
        except Exception:
            continue
    return ""
