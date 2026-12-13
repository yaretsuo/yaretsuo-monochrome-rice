import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    id: root
    width: 1280
    height: 800
    color: "#0d0d0d"

    readonly property var greeter: sddm
    readonly property var users: userModel
    readonly property var sessions: sessionModel
    readonly property url wallpaperSource: config.stringValue("background")
    readonly property url blurredSource: config.stringValue("blurredBackground")
    readonly property real unit: Math.max(0.55, Math.min(2.4, width / 1440, height / 900))
    readonly property int margin: Math.round(40 * unit)
    readonly property string typeface: Qt.fontFamilies().indexOf("JetBrainsMono Nerd Font") >= 0
                                       ? "JetBrainsMono Nerd Font" : "JetBrains Mono"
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
        message = ""
        passwordVisible = false
        signingIn = true
        greeter.login(account, password.text, session.currentIndex)
    }

    Component.onCompleted: {
        if (username.text.length)
            password.forceActiveFocus()
        else
            username.forceActiveFocus()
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
            ctx.strokeStyle = "#efefef"
            ctx.lineWidth = 1.65
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.beginPath()
            switch (kind) {
            case "user":
                ctx.arc(12, 8, 3.2, 0, 2 * Math.PI)
                ctx.moveTo(5, 20)
                ctx.bezierCurveTo(5, 12.5, 19, 12.5, 19, 20)
                ctx.closePath()
                break
            case "lock":
                ctx.rect(6.5, 11, 11, 9.5)
                ctx.moveTo(8.7, 11)
                ctx.lineTo(8.7, 7.5)
                ctx.bezierCurveTo(8.7, 3.2, 15.3, 3.2, 15.3, 7.5)
                ctx.lineTo(15.3, 11)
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
            case "restart":
                ctx.arc(12, 12, 7.7, -0.8, 5.2)
                ctx.moveTo(17.25, 4)
                ctx.lineTo(17.25, 8.5)
                ctx.lineTo(12.75, 8.5)
                break
            case "power":
                ctx.arc(12, 12.5, 7.5, -0.94, 4.08)
                ctx.moveTo(12, 3)
                ctx.lineTo(12, 12)
                break
            case "chevron":
                ctx.moveTo(7, 10)
                ctx.lineTo(12, 15)
                ctx.lineTo(17, 10)
                break
            }
            ctx.stroke()
        }
    }

    component DarkButton: Button {
        id: button
        property string glyphKind: ""
        property real uiScale: 1
        property bool emphasis: false

        hoverEnabled: true
        activeFocusOnTab: true
        opacity: enabled ? 1 : 0.35
        Accessible.name: text
        Keys.onReturnPressed: if (enabled) clicked()
        Keys.onEnterPressed: if (enabled) clicked()

        background: Rectangle {
            radius: Math.round(6 * button.uiScale)
            color: button.down ? "#595959"
                               : (button.hovered || button.activeFocus ? "#484848"
                                  : (button.emphasis ? "#424242" : "transparent"))
            border.width: 1
            border.color: button.activeFocus ? "#c9c9c9"
                                            : (button.emphasis ? "#616161" : "transparent")

            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on border.color { ColorAnimation { duration: 140 } }
        }

        contentItem: Item {
            Text {
                anchors.centerIn: parent
                visible: button.glyphKind === ""
                text: button.text
                font: button.font
                color: "#f7f7f7"
                textFormat: Text.PlainText
            }

            Glyph {
                anchors.centerIn: parent
                visible: button.glyphKind !== ""
                kind: button.glyphKind
                width: Math.round(23 * button.uiScale)
                height: width
            }
        }
    }

    component CredentialField: TextField {
        id: field
        required property string glyphKind
        property real uiScale: 1
        property real trailingSpace: 0

        height: Math.round(55 * uiScale)
        leftPadding: Math.round(50 * uiScale)
        rightPadding: Math.round(16 * uiScale + trailingSpace)
        activeFocusOnTab: true
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        color: "#ffffff"
        placeholderTextColor: "#b9b9b9"
        selectionColor: "#747474"
        selectedTextColor: "#ffffff"
        Accessible.name: placeholderText

        background: Rectangle {
            color: "#8c111111"
            border.width: 1
            border.color: field.activeFocus ? "#c9c9c9" : "#6b6b6b"
            radius: Math.round(6 * field.uiScale)

            Behavior on border.color { ColorAnimation { duration: 140 } }

            Glyph {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(15 * field.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                kind: field.glyphKind
                width: Math.round(21 * field.uiScale)
                height: width
            }
        }
    }

    Image {
        id: wallpaper
        anchors.fill: parent
        source: root.wallpaperSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Rectangle {
        anchors.fill: parent
        color: "#20000000"
    }

    Item {
        id: interfaceLayer
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        Row {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: root.margin
            height: Math.round(45 * root.unit)
            spacing: Math.round(12 * root.unit)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf303"
                color: "#f7f7f7"
                font.family: root.typeface
                font.pixelSize: Math.round(30 * root.unit)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "archlinux"
                color: "#f7f7f7"
                font.family: root.typeface
                font.pixelSize: Math.round(20 * root.unit)
            }
        }

        Row {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: root.margin
            spacing: Math.round(10 * root.unit)

            DarkButton {
                id: restartButton
                objectName: "restartButton"
                width: Math.round(45 * root.unit)
                height: width
                text: qsTr("Restart")
                glyphKind: "restart"
                uiScale: root.unit
                enabled: root.greeter.canReboot && !root.signingIn
                onClicked: root.greeter.reboot()
            }

            DarkButton {
                id: powerButton
                objectName: "powerButton"
                width: Math.round(45 * root.unit)
                height: width
                text: qsTr("Shut down")
                glyphKind: "power"
                uiScale: root.unit
                enabled: root.greeter.canPowerOff && !root.signingIn
                onClicked: root.greeter.powerOff()
            }
        }

        Column {
            id: loginStack
            objectName: "loginStack"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(root.width - 2 * root.margin, Math.round(670 * root.unit))
            y: Math.min(Math.round(root.height * 0.19), root.height - height - root.margin)
            spacing: Math.round(34 * root.unit)

            Column {
                width: parent.width
                spacing: Math.round(5 * root.unit)

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatTime(root.now, "HH:mm")
                    color: "#f8f8f8"
                    font.family: root.typeface
                    font.pixelSize: Math.round(84 * root.unit)
                    font.letterSpacing: Math.round(2 * root.unit)
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.now.toLocaleDateString(Qt.locale(), "ddd, d MMM yyyy")
                    color: "#d0d0d0"
                    font.family: root.typeface
                    font.pixelSize: Math.round(22 * root.unit)
                }
            }

            Item {
                id: panel
                objectName: "panel"
                width: parent.width
                height: form.height + 2 * form.inset
                readonly property real corner: Math.round(14 * root.unit)

                Canvas {
                    id: glass
                    anchors.fill: parent
                    readonly property real backdropWidth: wallpaper.paintedWidth
                    readonly property real backdropHeight: wallpaper.paintedHeight
                    readonly property real backdropX: (root.width - backdropWidth) / 2 - loginStack.x
                    readonly property real backdropY: (root.height - backdropHeight) / 2 - loginStack.y - panel.y

                    function loadBackdrop() {
                        if (available && root.blurredSource.toString().length && !isImageLoaded(root.blurredSource))
                            loadImage(root.blurredSource)
                        requestPaint()
                    }

                    onAvailableChanged: loadBackdrop()
                    onImageLoaded: requestPaint()
                    onBackdropWidthChanged: requestPaint()
                    onBackdropHeightChanged: requestPaint()
                    onBackdropXChanged: requestPaint()
                    onBackdropYChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        var r = panel.corner
                        ctx.reset()
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath()
                        ctx.moveTo(r, 0)
                        ctx.arcTo(width, 0, width, height, r)
                        ctx.arcTo(width, height, 0, height, r)
                        ctx.arcTo(0, height, 0, 0, r)
                        ctx.arcTo(0, 0, width, 0, r)
                        ctx.closePath()
                        ctx.clip()
                        // The cropped background is preblurred, so the greeter
                        // only samples it when the panel geometry changes.
                        if (backdropWidth > 0 && backdropHeight > 0 && isImageLoaded(root.blurredSource)) {
                            ctx.drawImage(root.blurredSource, backdropX, backdropY, backdropWidth, backdropHeight)
                        }
                        var tint = ctx.createLinearGradient(0, 0, 0, height)
                        tint.addColorStop(0, "rgba(35,35,35,0.72)")
                        tint.addColorStop(1, "rgba(20,20,20,0.64)")
                        ctx.fillStyle = tint
                        ctx.fillRect(0, 0, width, height)
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: panel.corner
                    color: "transparent"
                    border.width: 1
                    border.color: "#777777"
                }

                Column {
                    id: form
                    readonly property int inset: Math.round(31 * root.unit)
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: inset
                    spacing: Math.round(15 * root.unit)

                    CredentialField {
                        id: username
                        objectName: "username"
                        width: parent.width
                        uiScale: root.unit
                        glyphKind: "user"
                        placeholderText: qsTr("Username")
                        text: root.users.lastUser || ""
                        font.family: root.typeface
                        font.pixelSize: Math.round(20 * root.unit)
                        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                        readOnly: root.signingIn
                        onAccepted: {
                            if (password.text.length)
                                root.submit()
                            else
                                password.forceActiveFocus()
                        }
                    }

                    Item {
                        width: parent.width
                        height: password.height

                        CredentialField {
                            id: password
                            objectName: "password"
                            width: parent.width
                            uiScale: root.unit
                            glyphKind: "lock"
                            trailingSpace: reveal.width + Math.round(4 * root.unit)
                            placeholderText: qsTr("Password")
                            font.family: root.typeface
                            font.pixelSize: Math.round(20 * root.unit)
                            echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            readOnly: root.signingIn
                            onAccepted: root.submit()
                        }

                        DarkButton {
                            id: reveal
                            objectName: "reveal"
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(8 * root.unit)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(40 * root.unit)
                            height: width
                            uiScale: root.unit
                            text: root.passwordVisible ? qsTr("Hide password") : qsTr("Show password")
                            glyphKind: root.passwordVisible ? "eye-off" : "eye"
                            enabled: !root.signingIn
                            onClicked: root.passwordVisible = !root.passwordVisible
                        }
                    }

                    DarkButton {
                        id: signInButton
                        objectName: "signInButton"
                        width: parent.width
                        height: Math.round(53 * root.unit)
                        emphasis: true
                        uiScale: root.unit
                        text: root.signingIn ? qsTr("Signing in…") : qsTr("Sign in")
                        font.family: root.typeface
                        font.pixelSize: Math.round(20 * root.unit)
                        enabled: !root.signingIn && session.count > 0
                        onClicked: root.submit()
                    }

                    Text {
                        id: statusText
                        objectName: "statusText"
                        width: parent.width
                        visible: text.length > 0
                        text: root.message || (session.count === 0 ? qsTr("No desktop session is available.") : "")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: "#f0f0f0"
                        font.family: root.typeface
                        font.pixelSize: Math.round(15 * root.unit)
                    }

                    ComboBox {
                        id: session
                        objectName: "session"
                        width: parent.width
                        height: Math.round(38 * root.unit)
                        hoverEnabled: true
                        activeFocusOnTab: true
                        model: root.sessions
                        textRole: "name"
                        currentIndex: {
                            var preferred = root.chosenSession >= 0 ? root.chosenSession : root.sessions.lastIndex
                            return preferred >= 0 && preferred < count ? preferred : (count > 0 ? 0 : -1)
                        }
                        onActivated: function(index) { root.chosenSession = index }
                        enabled: !root.signingIn && count > 0
                        Accessible.name: qsTr("Desktop session")
                        font.family: root.typeface
                        font.pixelSize: Math.round(16 * root.unit)

                        indicator: Glyph {
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(11 * root.unit)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(17 * root.unit)
                            height: width
                            kind: "chevron"
                        }

                        contentItem: Text {
                            leftPadding: Math.round(13 * root.unit)
                            rightPadding: Math.round(38 * root.unit)
                            text: session.currentIndex >= 0 ? qsTr("Session · %1").arg(session.currentText)
                                                            : qsTr("Session")
                            textFormat: Text.PlainText
                            font: session.font
                            color: "#dcdcdc"
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        background: Rectangle {
                            color: session.hovered || session.activeFocus ? "#373737" : "#7f161616"
                            border.width: 1
                            border.color: session.activeFocus ? "#c9c9c9" : "#545454"
                            radius: Math.round(6 * root.unit)
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        delegate: ItemDelegate {
                            id: sessionItem
                            required property int index
                            required property string name
                            width: session.width
                            height: Math.round(39 * root.unit)
                            text: name
                            font: session.font
                            highlighted: session.highlightedIndex === index
                            hoverEnabled: true

                            contentItem: Text {
                                text: sessionItem.text
                                textFormat: Text.PlainText
                                font: sessionItem.font
                                color: "#f0f0f0"
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            background: Rectangle {
                                color: sessionItem.highlighted || sessionItem.hovered ? "#494949" : "transparent"
                                radius: Math.round(4 * root.unit)
                            }
                        }

                        popup: Popup {
                            y: -height - Math.round(4 * root.unit)
                            width: session.width
                            padding: Math.round(4 * root.unit)
                            implicitHeight: Math.min(sessionList.contentHeight, Math.round(236 * root.unit)) + 2 * padding
                            contentItem: ListView {
                                id: sessionList
                                clip: true
                                model: session.delegateModel
                                currentIndex: session.highlightedIndex
                                ScrollIndicator.vertical: ScrollIndicator {
                                    id: sessionScroll
                                    contentItem: Rectangle {
                                        implicitWidth: Math.round(3 * root.unit)
                                        implicitHeight: Math.round(30 * root.unit)
                                        radius: width / 2
                                        color: "#909090"
                                        opacity: sessionScroll.active ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: 140 } }
                                    }
                                }
                            }
                            background: Rectangle {
                                color: "#242424"
                                border.color: "#747474"
                                border.width: 1
                                radius: Math.round(6 * root.unit)
                            }
                        }
                    }
                }
            }
        }
    }
}
