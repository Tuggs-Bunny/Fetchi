import requests
from PyQt6.QtWidgets import (
    QDialog, QFormLayout, QVBoxLayout, QHBoxLayout,
    QPushButton, QLineEdit, QComboBox, QColorDialog, QWidget, QLabel,
)
from PyQt6.QtGui import QColor

from fetchi.profiles import Profile


class ProfileEditor(QDialog):
    def __init__(self, profile: Profile, parent=None):
        super().__init__(parent)
        self.setWindowTitle("Edit Profile")
        self.setMinimumWidth(380)
        self._profile = profile
        self._color = QColor(profile.color)

        layout = QVBoxLayout(self)
        form = QFormLayout()
        layout.addLayout(form)

        self.name_edit = QLineEdit(profile.name)
        form.addRow("Name:", self.name_edit)

        self.type_combo = QComboBox()
        self.type_combo.addItems(["Ollama", "Anthropic"])
        self.type_combo.setCurrentText(profile.type.capitalize())
        form.addRow("Type:", self.type_combo)

        self.url_label = QLabel("URL:")
        self.url_edit = QLineEdit(profile.url)
        form.addRow(self.url_label, self.url_edit)

        # Model row — combo + fetch button in a container widget
        model_container = QWidget()
        model_layout = QHBoxLayout(model_container)
        model_layout.setContentsMargins(0, 0, 0, 0)
        self.model_combo = QComboBox()
        self.model_combo.setEditable(True)
        self.model_combo.addItem(profile.model)
        self.model_combo.setCurrentText(profile.model)
        self.fetch_btn = QPushButton("Fetch Models")
        model_layout.addWidget(self.model_combo)
        model_layout.addWidget(self.fetch_btn)
        form.addRow("Model:", model_container)

        self.api_key_label = QLabel("API Key:")
        self.api_key_edit = QLineEdit(profile.api_key)
        self.api_key_edit.setEchoMode(QLineEdit.EchoMode.Password)
        form.addRow(self.api_key_label, self.api_key_edit)

        self.color_btn = QPushButton()
        self._refresh_color_btn()
        form.addRow("Color:", self.color_btn)

        btn_row = QHBoxLayout()
        save_btn = QPushButton("Save")
        cancel_btn = QPushButton("Cancel")
        btn_row.addStretch()
        btn_row.addWidget(save_btn)
        btn_row.addWidget(cancel_btn)
        layout.addLayout(btn_row)

        self.type_combo.currentTextChanged.connect(self._on_type_changed)
        self.fetch_btn.clicked.connect(self._fetch_models)
        self.color_btn.clicked.connect(self._pick_color)
        save_btn.clicked.connect(self._save)
        cancel_btn.clicked.connect(self.reject)

        self._on_type_changed(self.type_combo.currentText())

    def _on_type_changed(self, type_text):
        is_anthropic = type_text.lower() == "anthropic"
        self.url_label.setVisible(not is_anthropic)
        self.url_edit.setVisible(not is_anthropic)
        self.api_key_label.setVisible(is_anthropic)
        self.api_key_edit.setVisible(is_anthropic)

    def _refresh_color_btn(self):
        self.color_btn.setText(self._color.name())
        self.color_btn.setStyleSheet(
            f"background-color: {self._color.name()}; color: {'#000' if self._color.lightness() > 128 else '#fff'};"
        )

    def _pick_color(self):
        color = QColorDialog.getColor(self._color, self, "Pick Profile Color")
        if color.isValid():
            self._color = color
            self._refresh_color_btn()

    def _fetch_models(self):
        url = self.url_edit.text().rstrip("/")
        try:
            resp = requests.get(f"{url}/api/tags", timeout=5)
            resp.raise_for_status()
            data = resp.json()
            models = [m["name"] for m in data.get("models", [])]
        except Exception as e:
            self.fetch_btn.setText("Error")
            self.fetch_btn.setToolTip(str(e))
            return
        current = self.model_combo.currentText()
        self.model_combo.clear()
        self.model_combo.addItems(models)
        if current in models:
            self.model_combo.setCurrentText(current)

    def _save(self):
        self._profile = Profile(
            name=self.name_edit.text(),
            type=self.type_combo.currentText().lower(),
            url=self.url_edit.text(),
            model=self.model_combo.currentText(),
            api_key=self.api_key_edit.text(),
            color=self._color.name(),
        )
        self.accept()

    @property
    def profile(self):
        return self._profile
