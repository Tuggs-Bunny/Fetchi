import requests
from PyQt6.QtWidgets import (
    QDialog, QVBoxLayout, QHBoxLayout, QPushButton,
    QTabWidget, QWidget, QListWidget, QListWidgetItem, QLabel, QFormLayout, QFrame,
)
from PyQt6.QtGui import QColor, QPixmap, QIcon, QPalette
from PyQt6.QtCore import Qt

from fetchi.profiles import load_profiles, save_profiles
from settings.profile_editor import ProfileEditor


class SettingsWindow(QDialog):
    def __init__(self, parent=None):
        super().__init__(parent)
        self.setWindowTitle("Fetchi Settings")
        self.setMinimumSize(420, 320)

        layout = QVBoxLayout(self)
        tabs = QTabWidget()
        layout.addWidget(tabs)

        # ── Profiles tab ──────────────────────────────────────────────────────
        profiles_tab = QWidget()
        p_layout = QVBoxLayout(profiles_tab)

        self.profile_list = QListWidget()
        p_layout.addWidget(self.profile_list)

        btn_row = QHBoxLayout()
        add_btn = QPushButton("Add")
        edit_btn = QPushButton("Edit")
        delete_btn = QPushButton("Delete")
        btn_row.addWidget(add_btn)
        btn_row.addWidget(edit_btn)
        btn_row.addWidget(delete_btn)
        btn_row.addStretch()
        p_layout.addLayout(btn_row)

        add_btn.clicked.connect(self._add_profile)
        edit_btn.clicked.connect(self._edit_profile)
        delete_btn.clicked.connect(self._delete_profile)
        self.profile_list.doubleClicked.connect(self._edit_profile)

        tabs.addTab(profiles_tab, "Profiles")

        # ── Appearance tab ────────────────────────────────────────────────────
        appearance_tab = QWidget()
        a_layout = QVBoxLayout(appearance_tab)
        form = QFormLayout()
        a_layout.addLayout(form)

        color_row = QWidget()
        color_layout = QHBoxLayout(color_row)
        color_layout.setContentsMargins(0, 0, 0, 0)
        self.input_color_swatch = QFrame()
        self.input_color_swatch.setFixedSize(24, 24)
        self.input_color_swatch.setFrameShape(QFrame.Shape.Box)
        self._input_color = QColor("#13131f")
        pick_input_btn = QPushButton("Pick…")
        pick_input_btn.clicked.connect(self._pick_input_color)
        color_layout.addWidget(self.input_color_swatch)
        color_layout.addWidget(pick_input_btn)
        color_layout.addStretch()
        form.addRow("Text box color:", color_row)

        save_appearance_btn = QPushButton("Save Appearance")
        save_appearance_btn.clicked.connect(self._save_appearance)
        a_layout.addWidget(save_appearance_btn)
        a_layout.addStretch()
        tabs.addTab(appearance_tab, "Appearance")

        self._refresh_list()
        self._load_appearance()

    def _refresh_list(self):
        self.profile_list.clear()
        for p in load_profiles():
            px = QPixmap(16, 16)
            px.fill(QColor(p.color))
            item = QListWidgetItem(QIcon(px), p.name)
            self.profile_list.addItem(item)

    def _add_profile(self):
        from fetchi.profiles import Profile
        existing = load_profiles()
        default_url = next((p.url for p in existing if p.type == "ollama" and p.url), "http://localhost:11434")
        blank = Profile(
            name="New Profile", type="ollama",
            url=default_url, model="", api_key="", color="#185FA5",
        )
        editor = ProfileEditor(blank, self)
        if editor.exec():
            profiles = load_profiles()
            profiles.append(editor.profile)
            save_profiles(profiles)
            self._refresh_list()

    def _edit_profile(self):
        row = self.profile_list.currentRow()
        if row < 0:
            return
        profiles = load_profiles()
        editor = ProfileEditor(profiles[row], self)
        if editor.exec():
            profiles[row] = editor.profile
            save_profiles(profiles)
            self._refresh_list()

    def _delete_profile(self):
        row = self.profile_list.currentRow()
        if row < 0:
            return
        profiles = load_profiles()
        profiles.pop(row)
        save_profiles(profiles)
        self._refresh_list()

    def _load_appearance(self):
        try:
            resp = requests.get("http://127.0.0.1:9876/appearance", timeout=2)
            data = resp.json()
            self._input_color = QColor(data.get("input_color", "#13131f"))
        except Exception:
            pass
        self._refresh_input_swatch()

    def _refresh_input_swatch(self):
        palette = self.input_color_swatch.palette()
        palette.setColor(QPalette.ColorRole.Window, self._input_color)
        self.input_color_swatch.setAutoFillBackground(True)
        self.input_color_swatch.setPalette(palette)

    def _pick_input_color(self):
        from PyQt6.QtWidgets import QColorDialog
        color = QColorDialog.getColor(self._input_color, self, "Pick Text Box Color")
        if color.isValid():
            self._input_color = color
            self._refresh_input_swatch()

    def _save_appearance(self):
        try:
            requests.post(
                "http://127.0.0.1:9876/appearance",
                json={"input_color": self._input_color.name()},
                timeout=2,
            )
        except Exception:
            pass
