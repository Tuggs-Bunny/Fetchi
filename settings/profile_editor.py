import requests
from PyQt6.QtWidgets import (
    QDialog, QFormLayout, QVBoxLayout, QHBoxLayout,
    QPushButton, QLineEdit, QComboBox, QColorDialog, QWidget, QLabel, QFrame,
)
from PyQt6.QtGui import QColor, QPalette
from PyQt6.QtCore import Qt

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

        color_row = QWidget()
        color_layout = QHBoxLayout(color_row)
        color_layout.setContentsMargins(0, 0, 0, 0)
        self.color_swatch = QFrame()
        self.color_swatch.setFixedSize(24, 24)
        self.color_swatch.setFrameShape(QFrame.Shape.Box)
        pick_btn = QPushButton("Pick…")
        pick_btn.clicked.connect(self._pick_color)
        color_layout.addWidget(self.color_swatch)
        color_layout.addWidget(pick_btn)
        color_layout.addStretch()
        self._refresh_color_btn()
        form.addRow("Color:", color_row)

        self.error_label = QLabel("")
        self.error_label.setStyleSheet("color: #f38ba8;")
        self.error_label.setWordWrap(True)
        self.error_label.setVisible(False)
        layout.addWidget(self.error_label)

        btn_row = QHBoxLayout()
        save_btn = QPushButton("Save")
        cancel_btn = QPushButton("Cancel")
        btn_row.addStretch()
        btn_row.addWidget(save_btn)
        btn_row.addWidget(cancel_btn)
        layout.addLayout(btn_row)

        self.type_combo.currentTextChanged.connect(self._on_type_changed)
        self.fetch_btn.clicked.connect(self._fetch_models)
        save_btn.clicked.connect(self._save)
        cancel_btn.clicked.connect(self.reject)

        self._on_type_changed(self.type_combo.currentText())

    def _on_type_changed(self, type_text):
        is_anthropic = type_text.lower() == "anthropic"
        self.url_label.setVisible(not is_anthropic)
        self.url_edit.setVisible(not is_anthropic)
        self.fetch_btn.setVisible(not is_anthropic)
        self.api_key_label.setVisible(is_anthropic)
        self.api_key_edit.setVisible(is_anthropic)

    def _refresh_color_btn(self):
        palette = self.color_swatch.palette()
        palette.setColor(QPalette.ColorRole.Window, self._color)
        self.color_swatch.setAutoFillBackground(True)
        self.color_swatch.setPalette(palette)

    def _pick_color(self):
        color = QColorDialog.getColor(self._color, self, "Pick Profile Color")
        if color.isValid():
            self._color = color
            self._refresh_color_btn()

    def _fetch_models(self):
        url = self.url_edit.text().rstrip("/")
        if not url:
            self._show_error("No URL set.")
            return
        self.fetch_btn.setText("Fetching…")
        self.fetch_btn.setEnabled(False)
        self.error_label.setVisible(False)
        try:
            resp = requests.get(f"{url}/api/tags", timeout=5)
            resp.raise_for_status()
            data = resp.json()
            models = [m["name"] for m in data.get("models", [])]
        except Exception as e:
            self._show_error(str(e))
            self.fetch_btn.setText("Fetch Models")
            self.fetch_btn.setEnabled(True)
            return
        self.fetch_btn.setText("Fetch Models")
        self.fetch_btn.setEnabled(True)
        current = self.model_combo.currentText()
        self.model_combo.clear()
        self.model_combo.addItems(models)
        if current in models:
            self.model_combo.setCurrentText(current)

    def _show_error(self, msg):
        self.error_label.setText(msg)
        self.error_label.setVisible(True)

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
