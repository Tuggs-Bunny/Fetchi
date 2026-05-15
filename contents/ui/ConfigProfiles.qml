import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ColumnLayout {
    id: root
    spacing: 12

    property var profiles: []
    property string innerColor: "#202326"

    function isValidHex(s) { return s.length === 7 && s.charAt(0) === "#" }

    Component.onCompleted: {
        loadProfiles()
        var xhr = new XMLHttpRequest()
        xhr.open("GET", "http://127.0.0.1:9876/appearance", true)
        xhr.onload = function() {
            if (xhr.status === 200) {
                try {
                    var data = JSON.parse(xhr.responseText)
                    if (data.input_color) { root.innerColor = data.input_color; innerField.text = data.input_color }
                } catch(e) {}
            }
        }
        xhr.send()
    }

    function loadProfiles() {
        var xhr = new XMLHttpRequest()
        xhr.open("GET", "http://127.0.0.1:9876/profiles", true)
        xhr.onload = function() {
            if (xhr.status === 200) {
                try {
                    root.profiles = JSON.parse(xhr.responseText)
                } catch(e) {
                    root.profiles = []
                }
            }
        }
        xhr.onerror = function() {
            statusLabel.text = "Could not reach Fetchi daemon (is it running?)"
        }
        xhr.send()
    }

    Label {
        text: "Profiles"
        font.bold: true
        font.pixelSize: 14
    }

    // Profile list
    Rectangle {
        Layout.fillWidth: true
        height: profileColumn.implicitHeight + 16
        color: "#1e1e2e"
        radius: 8
        border.color: "#45475a"
        border.width: 1

        Column {
            id: profileColumn
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 0

            Repeater {
                model: root.profiles
                delegate: RowLayout {
                    width: parent.width
                    height: 38

                    Rectangle {
                        width: 12; height: 12; radius: 6
                        color: modelData.color || "#888"
                    }

                    Label {
                        text: modelData.name
                        font.pixelSize: 13
                        color: "#cdd6f4"
                        Layout.fillWidth: true
                    }

                    Label {
                        text: modelData.type === "anthropic" ? "Anthropic" : "Ollama"
                        font.pixelSize: 11
                        color: "#6c7086"
                    }

                    Label {
                        text: modelData.model
                        font.pixelSize: 11
                        color: "#6c7086"
                        Layout.minimumWidth: 120
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }

            Label {
                visible: root.profiles.length === 0
                text: "No profiles found"
                color: "#6c7086"
                font.pixelSize: 13
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 8; bottomPadding: 8
            }
        }
    }

    Label {
        id: statusLabel
        text: ""
        color: "#f38ba8"
        font.pixelSize: 12
        visible: text !== ""
    }

    RowLayout {
        Layout.fillWidth: true

        Button {
            text: "Refresh"
            onClicked: {
                statusLabel.text = ""
                loadProfiles()
            }
        }

        Button {
            text: "Open Profile Editor…"
            onClicked: {
                var xhr = new XMLHttpRequest()
                xhr.open("GET", "http://127.0.0.1:9876/settings", true)
                xhr.onerror = function() {
                    statusLabel.text = "Could not reach Fetchi daemon."
                }
                xhr.send()
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: "#313244" }

    Label { text: "Appearance"; font.bold: true; font.pixelSize: 13 }

    RowLayout {
        spacing: 8
        Label { text: "Inner text box colour:" }
        Rectangle {
            width: 20; height: 20; radius: 4
            color: isValidHex(innerField.text) ? innerField.text : root.innerColor
            border.color: "#45475a"; border.width: 1
        }
        TextField {
            id: innerField
            text: root.innerColor
            placeholderText: "#202326"
            maximumLength: 7
            Layout.preferredWidth: 100
        }
        Button {
            text: "Pick…"
            onClicked: colorPickerDialog.open()
        }
        Button {
            text: "Save"
            onClicked: {
                if (!isValidHex(innerField.text)) {
                    statusLabel.text = "Invalid hex — use #rrggbb"
                    return
                }
                var xhr = new XMLHttpRequest()
                xhr.open("POST", "http://127.0.0.1:9876/appearance", true)
                xhr.setRequestHeader("Content-Type", "application/json")
                xhr.onload = function() {
                    root.innerColor = innerField.text
                    statusLabel.text = xhr.status === 200 ? "Saved!" : "Error saving."
                    clearTimer.restart()
                }
                xhr.onerror = function() {
                    statusLabel.text = "Could not reach Fetchi daemon."
                    clearTimer.restart()
                }
                xhr.send(JSON.stringify({ input_color: innerField.text }))
            }
        }
        Timer { id: clearTimer; interval: 2500; onTriggered: statusLabel.text = "" }
    }

    ColorDialog {
        id: colorPickerDialog
        title: "Pick inner text box colour"
        selectedColor: isValidHex(innerField.text) ? innerField.text : root.innerColor
        onAccepted: innerField.text = selectedColor.toString().substring(0, 7)
    }
}
