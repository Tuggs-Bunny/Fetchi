import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.icon: Qt.resolvedUrl("../images/logo.png")
    Plasmoid.title: "Fetchi"
    toolTipMainText: "Fetchi"
    toolTipSubText: "AI Assistant"

    // ─── Compact representation (tray icon) ───────────────────────────────────
    compactRepresentation: Item {
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            source: Qt.resolvedUrl("../images/logo.png")
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.expanded = !root.expanded
        }
    }

    // ─── Full representation (popup) ──────────────────────────────────────────
    fullRepresentation: Item {
        id: fullRep
        implicitWidth: 360
        implicitHeight: mainColumn.height

        // Colours
        readonly property color bg:           "#1e1e2e"
        property color bgDeep:       "#202326"
        readonly property color bgHover:      "#2a2a3d"
        readonly property color border:       "#45475a"
        readonly property color borderFaint:  "#313244"
        readonly property color textMain:     "#cdd6f4"
        readonly property color textMuted:    "#a6adc8"
        readonly property color textFaint:    "#6c7086"
        readonly property color textGhost:    "#45475a"
        readonly property color accentBlue:   "#89b4fa"
        readonly property color accentGreen:  "#a6e3a1"
        readonly property color accentPurple: "#cba6f7"
        readonly property color accentPeach:  "#fab387"
        // State
        property string activeMode: ""
        property var    profiles:   []
        property string view: "menu"
        property string responseText: ""
        property bool   streaming: false

        function loadTheme() {
            var xhr = new XMLHttpRequest()
            xhr.open("GET", "http://127.0.0.1:9876/profiles")
            xhr.onload = function() {
                if (xhr.status === 200) {
                    try {
                        var fetched = JSON.parse(xhr.responseText)
                        fullRep.profiles = fetched
                        if (fullRep.activeMode === "" && fetched.length > 0)
                            fullRep.activeMode = fetched[0].name
                    } catch(e) {}
                }
            }
            xhr.send()

            var axhr = new XMLHttpRequest()
            axhr.open("GET", "http://127.0.0.1:9876/appearance")
            axhr.onload = function() {
                if (axhr.status === 200) {
                    try {
                        var a = JSON.parse(axhr.responseText)
                        if (a.input_color) fullRep.bgDeep = a.input_color
                    } catch(e) {}
                }
            }
            axhr.send()
        }

        Component.onCompleted: loadTheme()

        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) fullRep.loadTheme() }
        }

        // ── Backend communication ─────────────────────────────────────────────

        function buildPrompt(actionLabel, customText, selectedText) {
            var templates = {
                "Respond to this":      "Please provide a thoughtful response to the following:\n\n",
                "Fix grammar & spelling": "Fix the grammar and spelling. Return only the corrected text:\n\n",
                "Summarise":            "Summarise the following text concisely:\n\n",
                "Explain this code":    "Explain what this code does:\n\n"
            }
            if (actionLabel === "custom") {
                return selectedText ? (customText + "\n\n" + selectedText) : customText
            }
            var prefix = templates[actionLabel] || ""
            return prefix + selectedText
        }

        function _streamAsk(prompt) {
            var profileName = fullRep.activeMode
            var xhr = new XMLHttpRequest()
            xhr.open("POST", "http://127.0.0.1:9876/ask")
            xhr.setRequestHeader("Content-Type", "application/json")

            var lastPos = 0
            xhr.onprogress = function() {
                if (fullRep.view === "thinking") fullRep.view = "response"
                var chunk = xhr.responseText.substring(lastPos)
                lastPos = xhr.responseText.length
                fullRep.responseText += chunk
            }
            xhr.onload = function() {
                if (fullRep.view === "thinking") fullRep.view = "response"
                var chunk = xhr.responseText.substring(lastPos)
                if (chunk) fullRep.responseText += chunk
                fullRep.streaming = false
            }
            xhr.onerror = function() {
                fullRep.view = "response"
                fullRep.responseText = "Error: Could not connect to the Fetchi daemon. Make sure it is running."
                fullRep.streaming = false
            }
            xhr.send(JSON.stringify({ prompt: prompt, profile: profileName }))
        }

        function triggerAction(actionLabel, customText) {
            fullRep.view = "thinking"
            fullRep.responseText = ""
            fullRep.streaming = true

            var selXhr = new XMLHttpRequest()
            selXhr.open("GET", "http://127.0.0.1:9876/selected-text")
            selXhr.onload = function() {
                var selectedText = ""
                if (selXhr.status === 200) {
                    try { selectedText = JSON.parse(selXhr.responseText).text || "" } catch(e) {}
                }
                fullRep._streamAsk(fullRep.buildPrompt(actionLabel, customText || "", selectedText))
            }
            selXhr.onerror = function() {
                fullRep._streamAsk(fullRep.buildPrompt(actionLabel, customText || "", ""))
            }
            selXhr.send()
        }

        function goBack() {
            view = "menu"
            responseText = ""
            streaming = false
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: 0

            // Hidden TextEdit used only to push text onto the system clipboard
            TextEdit {
                id: clipboardHelper
                visible: false
                text: ""
            }

            Column {
                id: mainColumn
                anchors { left: parent.left; right: parent.right; top: parent.top }
                spacing: 0

                // ── Pills row ─────────────────────────────────────────────
                Item {
                    width: parent.width
                    height: 48

                    Row {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 14 }
                        spacing: 6

                        Repeater {
                            model: fullRep.profiles
                            delegate: Rectangle {
                                property bool active: fullRep.activeMode === modelData.name
                                property color pillColor: modelData.color || "#444"
                                width: pillText.implicitWidth + 32; height: 28; radius: 999
                                color: active ? pillColor : bgHover
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    id: pillText
                                    anchors.centerIn: parent
                                    text: modelData.name
                                    font.pixelSize: 12; font.weight: Font.DemiBold
                                    color: active ? "#ffffff" : textFaint
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: fullRep.activeMode = modelData.name
                                }
                            }
                        }
                    }

                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 }
                        spacing: 2

                        Rectangle {
                            width: 28; height: 28; radius: 8
                            color: closeHover.containsMouse ? Qt.rgba(243/255,139/255,168/255,0.12) : "transparent"
                            anchors.verticalCenter: parent.verticalCenter
                            Text { anchors.centerIn: parent; text: "—"; font.pixelSize: 16
                                color: closeHover.containsMouse ? "#f38ba8" : textFaint }
                            MouseArea {
                                id: closeHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.expanded = false
                            }
                        }
                    }
                }

                Rectangle { width: parent.width - 28; height: 1; color: borderFaint; anchors.horizontalCenter: parent.horizontalCenter }

                // ── MENU VIEW ─────────────────────────────────────────────
                Column {
                    width: parent.width
                    visible: view === "menu"
                    spacing: 0

                    Column {
                        width: parent.width; topPadding: 8; bottomPadding: 8; spacing: 0

                        Repeater {
                            model: [
                                { icon: "↩",   iconClass: "blue",   label: "Respond to this" },
                                { icon: "✎",   iconClass: "green",  label: "Fix grammar & spelling" },
                                { icon: "≡",   iconClass: "purple", label: "Summarise" },
                                { icon: "</>", iconClass: "peach",  label: "Explain this code" }
                            ]
                            delegate: Rectangle {
                                width: parent.width - 16; height: 46
                                anchors.horizontalCenter: parent.horizontalCenter
                                radius: 10
                                color: rowHover.containsMouse ? bgHover : "transparent"
                                Row {
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 }
                                    spacing: 12
                                    Rectangle {
                                        width: 30; height: 30; radius: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: {
                                            switch(modelData.iconClass) {
                                                case "blue":   return Qt.rgba(137/255,180/255,250/255,0.12)
                                                case "green":  return Qt.rgba(166/255,227/255,161/255,0.12)
                                                case "purple": return Qt.rgba(203/255,166/255,247/255,0.12)
                                                case "peach":  return Qt.rgba(250/255,179/255,135/255,0.12)
                                                default: return bgHover
                                            }
                                        }
                                        Text {
                                            anchors.centerIn: parent; text: modelData.icon
                                            font.pixelSize: 13; font.family: "monospace"
                                            color: {
                                                switch(modelData.iconClass) {
                                                    case "blue":   return accentBlue
                                                    case "green":  return accentGreen
                                                    case "purple": return accentPurple
                                                    case "peach":  return accentPeach
                                                    default: return textMain
                                                }
                                            }
                                        }
                                    }
                                    Text {
                                        text: modelData.label; font.pixelSize: 14
                                        color: textMain; anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea {
                                    id: rowHover; anchors.fill: parent
                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: triggerAction(modelData.label, "")
                                }
                            }
                        }
                    }

                    Rectangle { width: parent.width - 28; height: 1; color: borderFaint; anchors.horizontalCenter: parent.horizontalCenter }

                    Item {
                        width: parent.width; height: 60; implicitHeight: 60
                        Row {
                            id: textRow
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                            spacing: 8
                            Rectangle {
                                width: parent.width - 52; height: 44; radius: 10
                                color: bgDeep
                                border.color: customInput.activeFocus ? (fullRep.profiles.find(function(p){ return p.name === fullRep.activeMode }) || {color: borderFaint}).color : borderFaint
                                border.width: 1
                                TextArea {
                                    id: customInput
                                    anchors { fill: parent; margins: 1 }
                                    background: Item {}
                                    placeholderText: "Ask anything about the selected text…"
                                    placeholderTextColor: textGhost
                                    color: textMain; font.pixelSize: 13
                                    wrapMode: TextArea.Wrap; padding: 8; leftPadding: 12
                                    Keys.onReturnPressed: (event) => {
                                        if (event.modifiers & Qt.ShiftModifier) { event.accepted = false }
                                        else { triggerAction("custom", customInput.text); event.accepted = true }
                                    }
                                }
                            }
                            Rectangle {
                                width: 44; height: 44; radius: 10
                                color: sendHover.containsMouse ? "#b4befe" : accentBlue
                                Text { anchors.centerIn: parent; text: "→"; font.pixelSize: 18; color: "#1e1e2e" }
                                MouseArea {
                                    id: sendHover; anchors.fill: parent
                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: triggerAction("custom", customInput.text)
                                }
                            }
                        }
                    }
                }

                // ── THINKING / RESPONSE VIEW ──────────────────────────────
                Column {
                    width: parent.width
                    visible: view === "thinking" || view === "response"
                    topPadding: 14
                    spacing: 0

                    Row {
                        spacing: 4; visible: view === "thinking"; bottomPadding: 10
                        Text { text: "Thinking"; font.pixelSize: 13; font.italic: true; color: textFaint; anchors.verticalCenter: parent.verticalCenter }
                        Row {
                            spacing: 2; anchors.verticalCenter: parent.verticalCenter
                            Repeater {
                                model: 3
                                Text {
                                    text: "."; font.pixelSize: 13; font.italic: true; color: textFaint
                                    SequentialAnimation on opacity {
                                        loops: Animation.Infinite; running: view === "thinking"
                                        NumberAnimation { to: 0.2; duration: 200 }
                                        PauseAnimation { duration: index * 200 }
                                        NumberAnimation { to: 1.0; duration: 200 }
                                        PauseAnimation { duration: (2 - index) * 200 + 400 }
                                    }
                                }
                            }
                        }
                    }

                    // ── Response content: scroll area + separator + footer ──
                    Column {
                        visible: view === "response"
                        width: parent.width
                        spacing: 0
                        topPadding: 0; bottomPadding: 14

                        ScrollView {
                            id: responseScroll
                            width: parent.width - 28
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: Math.min(responseTextItem.implicitHeight, 200)
                            clip: true
                            background: null
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            ScrollBar.vertical.policy: ScrollBar.AsNeeded
                            ScrollBar.vertical.anchors.rightMargin: 6

                            Text {
                                id: responseTextItem
                                width: responseScroll.availableWidth
                                text: responseText
                                font.pixelSize: 14
                                color: textMain
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                lineHeight: 1.7
                            }
                        }

                        Rectangle {
                            visible: view === "response" && !streaming
                            width: parent.width - 28
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 1
                            color: Qt.rgba(69/255,71/255,90/255,0.5)
                        }

                        Item {
                            visible: view === "response" && !streaming
                            width: parent.width - 28
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 40
                            Rectangle {
                                id: copyRect
                                property bool copied: false
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: copyLabel.implicitWidth + 28; height: 32; radius: 999
                                color: copied ? Qt.rgba(166/255,227/255,161/255,0.1) : bgHover
                                border.color: copied ? accentGreen : border; border.width: 1
                                Text { id: copyLabel; anchors.centerIn: parent; font.pixelSize: 12
                                    text: copyRect.copied ? "✓ Copied!" : "Copy to clipboard"
                                    color: copyRect.copied ? accentGreen : textMuted }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        clipboardHelper.text = responseText
                                        clipboardHelper.selectAll()
                                        clipboardHelper.copy()
                                        copyRect.copied = true
                                        copyTimer.restart()
                                    }
                                }
                                Timer { id: copyTimer; interval: 2000; onTriggered: copyRect.copied = false }
                            }
                            Rectangle {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                width: backLabel.implicitWidth + 20; height: 32; radius: 8
                                color: backHover.containsMouse ? bgHover : "transparent"
                                Text { id: backLabel; anchors.centerIn: parent; text: "← back"
                                    font.pixelSize: 12; color: backHover.containsMouse ? textMuted : textFaint }
                                MouseArea {
                                    id: backHover; anchors.fill: parent
                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: goBack()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
