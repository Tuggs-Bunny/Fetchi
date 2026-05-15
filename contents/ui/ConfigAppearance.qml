import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    anchors.fill: parent

    property string innerColor: "#202326"

    function isValidHex(s) {
        return s.length === 7 && s.charAt(0) === "#"
    }

    Component.onCompleted: {
        var xhr = new XMLHttpRequest()
        xhr.open("GET", "http://127.0.0.1:9876/appearance", true)
        xhr.onload = function() {
            if (xhr.status === 200) {
                try {
                    var data = JSON.parse(xhr.responseText)
                    if (data.input_color) {
                        root.innerColor   = data.input_color
                        innerField.text   = data.input_color
                    }
                } catch(e) {}
            }
        }
        xhr.send()
    }

    ColumnLayout {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 14

        Label {
            text: "Appearance"
            font.bold: true
            font.pixelSize: 14
        }

        // ── Inner text box background ────────────────────────────────────────
        Label { text: "Inner text box background:"; font.pixelSize: 12 }

        RowLayout {
            spacing: 8
            Rectangle {
                width: 24; height: 24; radius: 4
                color: isValidHex(innerField.text) ? innerField.text : root.innerColor
                border.color: "#45475a"; border.width: 1
            }
            TextField {
                id: innerField
                text: root.innerColor
                placeholderText: "#202326"
                maximumLength: 7
                Layout.preferredWidth: 110
            }
        }

        Label {
            text: "Note: the outer text box border automatically\nmatches the active model colour (Local / Claude)."
            font.pixelSize: 11
            opacity: 0.6
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Button {
            text: "Save"
            onClicked: {
                if (!isValidHex(innerField.text)) {
                    statusLabel.text = "Invalid — use format #rrggbb"
                    statusLabel.isError = true
                    saveTimer.restart()
                    return
                }
                var xhr = new XMLHttpRequest()
                xhr.open("POST", "http://127.0.0.1:9876/appearance", true)
                xhr.setRequestHeader("Content-Type", "application/json")
                xhr.onload = function() {
                    if (xhr.status === 200) {
                        root.innerColor  = innerField.text
                        statusLabel.text = "Saved!"
                        statusLabel.isError = false
                    } else {
                        statusLabel.text = "Error saving."
                        statusLabel.isError = true
                    }
                    saveTimer.restart()
                }
                xhr.onerror = function() {
                    statusLabel.text = "Could not reach Fetchi daemon."
                    statusLabel.isError = true
                    saveTimer.restart()
                }
                xhr.send(JSON.stringify({ input_color: innerField.text }))
            }
        }

        Label {
            id: statusLabel
            property bool isError: false
            text: ""
            color: isError ? "#f38ba8" : "#a6e3a1"
            font.pixelSize: 12
            visible: text !== ""
            Timer { id: saveTimer; interval: 2500; onTriggered: statusLabel.text = "" }
        }
    }
}
