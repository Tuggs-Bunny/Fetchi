import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 12

    property var profiles: []

    Component.onCompleted: loadProfiles()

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
}
