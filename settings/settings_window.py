from PyQt6.QtWidgets import (
    QDialog, QVBoxLayout, QHBoxLayout, QPushButton,
    QTabWidget, QWidget, QListWidget, QLabel,
)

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

        # ── General tab ───────────────────────────────────────────────────────
        general_tab = QWidget()
        g_layout = QVBoxLayout(general_tab)
        g_layout.addWidget(QLabel("General settings — coming soon."))
        g_layout.addStretch()
        tabs.addTab(general_tab, "General")

        self._refresh_list()

    def _refresh_list(self):
        self.profile_list.clear()
        for p in load_profiles():
            self.profile_list.addItem(p.name)

    def _add_profile(self):
        from fetchi.profiles import Profile
        blank = Profile(
            name="New Profile", type="ollama",
            url="http://localhost:11434", model="", api_key="", color="#185FA5",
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
