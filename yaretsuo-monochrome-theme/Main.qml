import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    id: root
    width: 1280
    height: 800
    color: "#000000"

    readonly property var greeter: sddm
    readonly property var users: userModel
    readonly property var sessions: sessionModel
    readonly property var layouts: keyboard
    readonly property real unit: Math.min(width / 1672, height / 941)
    readonly property real margin: Math.round(width * 0.056)
    readonly property color foreground: "#fafafa"
    readonly property string typeface: {
        var families = Qt.fontFamilies()
        var preferred = ["JetBrainsMono Nerd Font", "JetBrainsMono Nerd Font Mono", "JetBrains Mono"]
        for (let i = 0; i < preferred.length; ++i) {
            if (families.indexOf(preferred[i]) >= 0)
                return preferred[i]
        }
        return "monospace"
    }

    property date now: new Date()
    property bool passwordVisible: false
    property bool signingIn: false
    property string message: ""
    property int chosenSession: -1

    function submit() {
        if (signingIn)
            return
        var account = username.text.trim()
        if (!account.length) {
            message = qsTr("Enter your username.")
            username.forceActiveFocus()
            return
        }
        if (session.currentIndex < 0 || session.currentIndex >= session.count) {
            message = qsTr("No desktop session is available.")
            return
        }
        message = qsTr("Signing in…")
        passwordVisible = false
        signingIn = true
        greeter.login(account, password.text, session.currentIndex)
    }

    Component.onCompleted: {
        var previous = users.lastUser || ""
        var index = accountPicker.find(previous, Qt.MatchExactly)
        if (index >= 0)
            accountPicker.currentIndex = index
        username.text = previous || accountPicker.currentText
        if (username.text.length)
            password.forceActiveFocus(Qt.OtherFocusReason)
        else
            username.forceActiveFocus(Qt.OtherFocusReason)
    }

    Connections {
        target: root.greeter

        function onLoginFailed() {
            root.signingIn = false
            root.passwordVisible = false
            password.clear()
            root.message = qsTr("Sign-in failed. Check your username and password.")
            password.forceActiveFocus()
        }

        function onLoginSucceeded() {
            password.clear()
        }

        function onInformationMessage(text) {
            if (text.length)
                root.message = text
        }
    }

    Timer {
        id: clockTick
        interval: 60000 - root.now.getSeconds() * 1000 - root.now.getMilliseconds()
        running: true
        onTriggered: {
            root.now = new Date()
            clockTick.restart()
        }
    }

    component Glyph: Canvas {
        id: glyph
        required property string kind
        onKindChanged: requestPaint()
        onAvailableChanged: if (available) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            ctx.scale(width / 24, height / 24)
            ctx.strokeStyle = root.foreground
            ctx.fillStyle = root.foreground
            ctx.lineWidth = 1.65
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.beginPath()
            switch (kind) {
            case "arch":
                ctx.moveTo(12, 0)
                ctx.bezierCurveTo(10.9, 2.3, 10.1, 4.2, 9.2, 6.1)
                ctx.bezierCurveTo(10.1, 7.0, 11.2, 7.9, 12.0, 8.9)
                ctx.bezierCurveTo(10.8, 8.3, 9.7, 7.7, 8.7, 7.0)
                ctx.bezierCurveTo(6.6, 11.2, 4.1, 16.3, 0.4, 23.7)
                ctx.bezierCurveTo(3.9, 21.6, 6.9, 19.9, 9.6, 19.4)
                ctx.bezierCurveTo(9.4, 16.1, 10.5, 13.8, 12, 13.8)
                ctx.bezierCurveTo(13.5, 13.8, 14.6, 16.1, 14.4, 19.4)
                ctx.bezierCurveTo(17.2, 20.0, 20.3, 21.7, 23.6, 23.7)
                ctx.lineTo(20.8, 18.5)
                ctx.quadraticCurveTo(19.2, 17.6, 17.7, 17.3)
                ctx.quadraticCurveTo(19.1, 17.2, 20.2, 17.4)
                ctx.bezierCurveTo(16.9, 10.9, 14.3, 5.2, 12, 0)
                ctx.closePath()
                ctx.fill()
                return
            case "user":
                ctx.arc(12, 6.4, 4.1, 0, 2 * Math.PI)
                ctx.moveTo(3, 21)
                ctx.bezierCurveTo(3, 12.2, 21, 12.2, 21, 21)
                ctx.closePath()
                break
            case "lock":
                ctx.rect(4.5, 11, 15, 11)
                ctx.moveTo(7.7, 11)
                ctx.lineTo(7.7, 7.1)
                ctx.bezierCurveTo(7.7, 1.2, 16.3, 1.2, 16.3, 7.1)
                ctx.lineTo(16.3, 11)
                ctx.moveTo(12, 15.4)
                ctx.lineTo(12, 17.6)
                break
            case "eye":
            case "eye-off":
                ctx.moveTo(3, 12)
                ctx.bezierCurveTo(7.5, 4.5, 16.5, 4.5, 21, 12)
                ctx.bezierCurveTo(16.5, 19.5, 7.5, 19.5, 3, 12)
                ctx.moveTo(14.4, 12)
                ctx.arc(12, 12, 2.4, 0, 2 * Math.PI)
                if (kind === "eye-off") {
                    ctx.moveTo(4, 3.5)
                    ctx.lineTo(20, 20.5)
                }
                break
            case "arrow":
                ctx.moveTo(3, 12)
                ctx.lineTo(20, 12)
                ctx.moveTo(13, 5)
                ctx.lineTo(20, 12)
                ctx.lineTo(13, 19)
                break
            case "monitor":
                ctx.rect(2.4, 3, 19.2, 13.5)
                ctx.moveTo(12, 16.5)
                ctx.lineTo(12, 21)
                ctx.moveTo(8, 21)
                ctx.lineTo(16, 21)
                break
            case "keyboard": {
                ctx.rect(1.7, 6, 20.6, 12)
                for (var key = 0; key < 5; ++key) {
                    var keyX = 5.6 + key * 3.2
                    ctx.moveTo(keyX, 9.6)
                    ctx.lineTo(keyX + 0.15, 9.6)
                    ctx.moveTo(keyX, 12.2)
                    ctx.lineTo(keyX + 0.15, 12.2)
                }
                ctx.moveTo(9, 15)
                ctx.lineTo(15, 15)
                break
            }
            case "restart":
                ctx.arc(12, 12, 8.8, -2.57, 2.78)
                ctx.moveTo(3.7, 3.8)
                ctx.lineTo(3.7, 8)
                ctx.lineTo(8, 8)
                break
            case "power":
                ctx.arc(12, 12.8, 8.6, -0.96, 4.1)
                ctx.moveTo(12, 2.2)
                ctx.lineTo(12, 10.5)
                break
            case "suspend":
                ctx.moveTo(12, 3)
                ctx.lineTo(4, 3)
                ctx.lineTo(4, 21)
                ctx.lineTo(12, 21)
                ctx.moveTo(8, 12)
                ctx.lineTo(21, 12)
                ctx.moveTo(16, 7)
                ctx.lineTo(21, 12)
                ctx.lineTo(16, 17)
                break
            case "chevron":
                ctx.moveTo(5, 9)
                ctx.lineTo(12, 16)
                ctx.lineTo(19, 9)
                break
            }
            ctx.stroke()
        }
    }

    component FocusLine: Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(1, Math.round(root.unit))
        color: root.foreground
    }

    component IconButton: Button {
        id: button
        required property string glyphKind
        property real iconSize: 36 * root.unit

        width: Math.round(44 * root.unit)
        height: width
        hoverEnabled: true
        activeFocusOnTab: true
        opacity: !enabled ? 0.38 : (down ? 0.7 : 1)
        Accessible.name: text
        Keys.onReturnPressed: if (enabled) clicked()
        Keys.onEnterPressed: if (enabled) clicked()

        contentItem: Glyph {
            anchors.centerIn: parent
            width: Math.round(button.iconSize)
            height: width
            kind: button.glyphKind
        }

        background: Item {
            FocusLine { visible: button.visualFocus || button.hovered }
        }
    }

    component Entry: TextField {
        color: root.foreground
        placeholderTextColor: "#888888"
        selectionColor: "#5c5c5c"
        selectedTextColor: "#ffffff"
        font.family: root.typeface
        font.pixelSize: Math.round(32 * root.unit)
        padding: 0
        selectByMouse: true
        verticalAlignment: TextInput.AlignVCenter
        Accessible.name: placeholderText
        readOnly: root.signingIn
        background: null
    }

    component ChoiceOption: ItemDelegate {
        id: option
        required property int index

        width: ListView.view ? ListView.view.width : 0
        height: Math.round(42 * root.unit)
        hoverEnabled: true

        contentItem: Text {
            text: option.text
            font: option.font
            color: root.foreground
            textFormat: Text.PlainText
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            color: option.highlighted || option.hovered ? "#333333" : "transparent"
        }
    }

    component Choice: ComboBox {
        id: control
        required property string glyphKind
        property bool iconOnly: false
        property bool opensUp: true
        property string label: currentText
        property real menuWidth: width
        readonly property real leadingSpace: iconOnly ? 0 : 50 * root.unit

        height: Math.round(44 * root.unit)
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        hoverEnabled: true
        activeFocusOnTab: true
        enabled: count > 0 && !root.signingIn
        font.family: root.typeface
        font.pixelSize: Math.round(24 * root.unit)
        Keys.onReturnPressed: if (enabled) popup.open()
        Keys.onEnterPressed: if (enabled) popup.open()

        contentItem: Text {
            leftPadding: control.leadingSpace
            rightPadding: 20 * root.unit
            text: control.iconOnly ? "" : control.label
            font: control.font
            color: root.foreground
            textFormat: Text.PlainText
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        background: Item {
            Glyph {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(36 * root.unit)
                height: width
                kind: control.glyphKind
            }

            FocusLine { visible: control.visualFocus || control.hovered }
        }

        indicator: Glyph {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(22 * root.unit)
            height: width
            kind: "chevron"
            visible: !control.iconOnly && control.enabled
        }

        // An explicit Component keeps the delegate compatible with Qt 5.
        delegate: optionDelegate

        Component {
            id: optionDelegate

            ChoiceOption {
                text: control.textAt(index)
                font: control.font
                highlighted: control.highlightedIndex === index
            }
        }

        popup: Popup {
            y: control.opensUp ? -height - 6 * root.unit : control.height + 6 * root.unit
            width: control.menuWidth
            padding: Math.max(1, Math.round(4 * root.unit))
            implicitHeight: Math.min(options.contentHeight, 210 * root.unit) + 2 * padding

            contentItem: ListView {
                id: options
                clip: true
                model: control.delegateModel
                currentIndex: control.highlightedIndex
                ScrollIndicator.vertical: ScrollIndicator {}
            }

            background: Rectangle {
                color: "#101010"
                border.color: "#777777"
            }
        }
    }

    Image {
        anchors.fill: parent
        source: config.stringValue("background")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Glyph {
        x: root.margin - root.unit
        y: Math.round(root.height * 0.075)
        width: Math.round(81 * root.unit)
        height: width
        kind: "arch"
    }

    Text {
        x: root.margin - 4 * root.unit
        y: Math.round(root.height * 0.237)
        text: Qt.formatTime(root.now, "HH:mm")
        color: root.foreground
        font.family: root.typeface
        font.pixelSize: Math.round(98 * root.unit)
    }

    Text {
        x: root.margin
        y: Math.round(root.height * 0.365)
        text: root.now.toLocaleDateString(Qt.locale(), "ddd, MMM d")
        color: root.foreground
        font.family: root.typeface
        font.pixelSize: Math.round(38 * root.unit)
    }

    Rectangle {
        x: root.margin
        y: Math.round(root.height * 0.477)
        width: Math.round(39 * root.unit)
        height: Math.max(1, Math.round(3 * root.unit))
        color: root.foreground
    }

    Item {
        id: form
        x: root.margin
        y: Math.round(root.height * 0.558)
        width: Math.round(504 * root.unit)
        height: Math.round(137 * root.unit)
        readonly property int inset: Math.round(60 * root.unit)
        readonly property int rowHeight: Math.round(52 * root.unit)

        Choice {
            id: accountPicker
            objectName: "accountPicker"
            width: 43 * root.unit
            height: form.rowHeight
            menuWidth: form.width
            glyphKind: "user"
            iconOnly: true
            opensUp: false
            model: root.users
            textRole: "name"
            Accessible.name: qsTr("Choose username")
            onActivated: function(index) {
                username.text = textAt(index)
                password.clear()
                root.passwordVisible = false
                root.message = ""
                password.forceActiveFocus()
            }
        }

        Entry {
            id: username
            objectName: "username"
            x: form.inset
            width: form.width - x
            height: form.rowHeight
            placeholderText: qsTr("Username")
            font.weight: Font.Medium
            inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            background: Item {
                FocusLine { visible: username.activeFocus }
            }
            onAccepted: {
                if (password.text.length)
                    root.submit()
                else
                    password.forceActiveFocus()
            }
        }

        Item {
            id: passwordRow
            y: Math.round(75 * root.unit)
            width: form.width
            height: form.rowHeight

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                kind: "lock"
                width: Math.round(36 * root.unit)
                height: width
            }

            Entry {
                id: password
                objectName: "password"
                x: form.inset
                width: parent.width - x
                height: parent.height
                rightPadding: signInButton.width + (reveal.visible ? reveal.width : 0)
                placeholderText: qsTr("Password")
                echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                onAccepted: root.submit()
            }

            IconButton {
                id: reveal
                objectName: "reveal"
                anchors.right: signInButton.left
                anchors.verticalCenter: parent.verticalCenter
                iconSize: 29 * root.unit
                text: root.passwordVisible ? qsTr("Hide password") : qsTr("Show password")
                glyphKind: root.passwordVisible ? "eye-off" : "eye"
                visible: password.length > 0
                enabled: !root.signingIn
                onClicked: root.passwordVisible = !root.passwordVisible
            }

            IconButton {
                id: signInButton
                objectName: "signInButton"
                anchors.right: parent.right
                anchors.rightMargin: -4 * root.unit
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Sign in")
                glyphKind: "arrow"
                enabled: !root.signingIn && session.count > 0
                onClicked: root.submit()
            }

            Rectangle {
                x: form.inset
                y: parent.height + 2 * root.unit
                width: parent.width - x
                height: Math.max(1, Math.round(2 * root.unit))
                color: root.foreground
            }
        }

        Text {
            id: statusText
            objectName: "statusText"
            x: form.inset
            y: passwordRow.y + passwordRow.height + 13 * root.unit
            width: parent.width - x
            text: root.message || (session.count === 0 ? qsTr("No desktop session is available.") : "")
            textFormat: Text.PlainText
            color: root.foreground
            font.family: root.typeface
            font.pixelSize: Math.round(17 * root.unit)
            wrapMode: Text.Wrap
        }
    }

    Item {
        id: footer
        x: root.margin
        y: Math.round(root.height * 0.907 - height / 2)
        width: root.width - 2 * x
        height: Math.round(44 * root.unit)

        Choice {
            id: session
            objectName: "session"
            width: Math.min(244 * root.unit, Math.max(201 * root.unit, sessionText.width + 75 * root.unit))
            menuWidth: 330 * root.unit
            glyphKind: "monitor"
            model: root.sessions
            textRole: "name"
            label: currentText || qsTr("Session")
            currentIndex: {
                var preferred = root.chosenSession >= 0 ? root.chosenSession : root.sessions.lastIndex
                return preferred >= 0 && preferred < count ? preferred : (count > 0 ? 0 : -1)
            }
            onActivated: function(index) { root.chosenSession = index }
            Accessible.name: qsTr("Desktop session")

            TextMetrics {
                id: sessionText
                text: session.label
                font: session.font
            }
        }

        Rectangle {
            anchors.left: session.right
            anchors.leftMargin: Math.round(52 * root.unit)
            anchors.right: actions.left
            anchors.rightMargin: Math.round(66 * root.unit)
            anchors.verticalCenter: parent.verticalCenter
            height: Math.max(1, Math.round(2 * root.unit))
            color: "#e5e5e5"
        }

        Row {
            id: actions
            anchors.right: parent.right
            height: parent.height
            spacing: Math.round(32 * root.unit)

            Choice {
                id: layoutPicker
                objectName: "layoutPicker"
                width: Math.round(105 * root.unit)
                menuWidth: 225 * root.unit
                glyphKind: "keyboard"
                model: {
                    var entries = []
                    var available = root.layouts.layouts
                    for (var index = 0; index < available.length; ++index)
                        entries.push(available[index].longName || available[index].shortName)
                    return entries
                }
                currentIndex: count > 0 ? root.layouts.currentLayout : -1
                label: currentIndex >= 0 && currentIndex < count
                       ? root.layouts.layouts[currentIndex].shortName.toUpperCase() : qsTr("—")
                Accessible.name: qsTr("Keyboard layout")
                onActivated: function(index) { root.layouts.currentLayout = index }
            }

            Item {
                width: Math.round(34 * root.unit)
                height: parent.height

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(1, Math.round(root.unit))
                    height: Math.round(31 * root.unit)
                    color: "#999999"
                }
            }

            IconButton {
                objectName: "powerButton"
                text: qsTr("Shut down")
                glyphKind: "power"
                enabled: root.greeter.canPowerOff && !root.signingIn
                onClicked: root.greeter.powerOff()
            }

            IconButton {
                objectName: "restartButton"
                text: qsTr("Restart")
                glyphKind: "restart"
                enabled: root.greeter.canReboot && !root.signingIn
                onClicked: root.greeter.reboot()
            }

            IconButton {
                objectName: "suspendButton"
                text: qsTr("Suspend")
                glyphKind: "suspend"
                enabled: root.greeter.canSuspend && !root.signingIn
                onClicked: root.greeter.suspend()
            }
        }
    }
}
