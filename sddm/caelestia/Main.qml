import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Effects
import SddmComponents 2.0

Rectangle {
    id: root

    width: parseInt(config.ScreenWidth) || Screen.width
    height: parseInt(config.ScreenHeight) || Screen.height
    color: config.Background || "#110d11"

    readonly property color colBg: config.Background || "#110d11"
    readonly property color colSurface: config.Surface || "#1e181d"
    readonly property color colSurfaceHigh: config.SurfaceHigh || "#241d24"
    readonly property color colText: config.Text || "#f0e1ec"
    readonly property color colSubtext: config.Subtext || "#b4a7b1"
    readonly property color colPrimary: config.Primary || "#e1bae1"
    readonly property color colOnPrimary: config.OnPrimary || "#533655"
    readonly property color colSecondary: config.Secondary || "#d7bfd5"
    readonly property color colError: config.Error || "#f97386"
    readonly property string fontFamily: config.Font || "Sans Serif"
    readonly property real uiScale: Math.min(1.0, height / 900)

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string statusText: ""
    property bool isError: false

    function currentUserName(): string {
        if (userCombo.currentText && userCombo.currentText.length > 0)
            return userCombo.currentText;
        return userModel.lastUser || "dion";
    }

    function submitLogin(): void {
        if (passwordInput.text.length === 0) {
            statusText = "Enter password";
            isError = true;
            return;
        }
        statusText = "Unlocking...";
        isError = false;
        sddm.login(currentUserName(), passwordInput.text, sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed(): void {
            root.statusText = "Incorrect password";
            root.isError = true;
            passwordInput.text = "";
            passwordInput.forceActiveFocus();
        }
        function onLoginSucceeded(): void {
            root.statusText = "";
            root.isError = false;
        }
    }

    // Blurred wallpaper background
    Image {
        id: wallpaperImg
        anchors.fill: parent
        source: config.Wallpaper || "wallpaper.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaperImg
        blurEnabled: true
        blur: parseFloat(config.BlurAmount) || 0.65
        blurMax: 48
        autoPaddingEnabled: false
    }

    // Scrim overlay for contrast
    Rectangle {
        anchors.fill: parent
        color: root.colBg
        opacity: parseFloat(config.ScrimOpacity) || 0.45
    }

    // Center Caelestia-style lockscreen column
    ColumnLayout {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -20
        width: Math.min(parent.width * 0.85, 380)
        spacing: 14

        // Two-tone big clock (Hours in Primary, Minutes in Secondary)
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            Text {
                id: hourText
                text: Qt.formatTime(new Date(), "HH")
                color: root.colPrimary
                font.family: root.fontFamily
                font.pixelSize: Math.round(92 * root.uiScale)
                font.weight: Font.Bold
            }

            Text {
                text: ":"
                color: root.colSubtext
                font.family: root.fontFamily
                font.pixelSize: Math.round(84 * root.uiScale)
                font.weight: Font.Light
                anchors.verticalCenter: hourText.verticalCenter
                anchors.verticalCenterOffset: -6
            }

            Text {
                id: minuteText
                text: Qt.formatTime(new Date(), "mm")
                color: root.colSecondary
                font.family: root.fontFamily
                font.pixelSize: Math.round(92 * root.uiScale)
                font.weight: Font.Bold
            }
        }

        // Date label
        Text {
            id: dateText
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -8
            text: Qt.formatDate(new Date(), "dddd • d MMM").toUpperCase()
            color: root.colText
            font.family: root.fontFamily
            font.pixelSize: Math.round(15 * root.uiScale)
            font.weight: Font.DemiBold
            font.letterSpacing: 1.5
        }

        // User avatar with Caelestia circular mask, diagonal gradient ring, glow, and breathing/focus pulse
        Item {
            id: avatarWrapper

            readonly property int avatarSize: Math.round(84 * root.uiScale)
            readonly property int ringGap: 3
            readonly property real ringThickness: 2.5
            readonly property int ringSize: avatarSize + (ringGap + Math.ceil(ringThickness)) * 2
            readonly property bool isFocused: passwordInput.activeFocus
            property real breathPhase: 0
            property real typeBump: 0

            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            implicitWidth: ringSize
            implicitHeight: ringSize

            SequentialAnimation on breathPhase {
                loops: Animation.Infinite
                running: true
                NumberAnimation { to: 1; duration: 2200; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 2200; easing.type: Easing.InOutSine }
            }

            SequentialAnimation {
                id: typePulseAnim
                NumberAnimation { target: avatarWrapper; property: "typeBump"; to: 1; duration: 90; easing.type: Easing.OutQuad }
                NumberAnimation { target: avatarWrapper; property: "typeBump"; to: 0; duration: 280; easing.type: Easing.OutCubic }
            }

            Connections {
                target: passwordInput
                function onTextChanged(): void {
                    typePulseAnim.restart();
                }
            }

            // Soft Primary/Secondary glow behind ring
            MultiEffect {
                anchors.fill: avatarRing
                source: avatarRing
                blurEnabled: true
                blur: 0.85
                blurMax: 28
                autoPaddingEnabled: true
                scale: avatarRing.scale + 0.04
                opacity: (avatarWrapper.isFocused ? 0.65 : 0.35) + 0.2 * avatarWrapper.breathPhase + 0.25 * avatarWrapper.typeBump

                Behavior on opacity {
                    NumberAnimation { duration: 200 }
                }
            }

            // Diagonal Primary -> Secondary gradient ring
            Canvas {
                id: avatarRing

                anchors.centerIn: parent
                width: avatarWrapper.ringSize
                height: avatarWrapper.ringSize
                antialiasing: true
                scale: 1.0 + 0.022 * avatarWrapper.breathPhase + 0.045 * avatarWrapper.typeBump
                opacity: (avatarWrapper.isFocused ? 0.95 : 0.72) + 0.15 * avatarWrapper.breathPhase

                property color c1: root.colPrimary
                property color c2: root.colSecondary
                onC1Changed: requestPaint()
                onC2Changed: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const lw = avatarWrapper.ringThickness;
                    const r = (width - lw) / 2;
                    const grad = ctx.createLinearGradient(0, 0, width, height);
                    grad.addColorStop(0, c1.toString());
                    grad.addColorStop(1, c2.toString());
                    ctx.strokeStyle = grad;
                    ctx.lineWidth = lw;
                    ctx.beginPath();
                    ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2);
                    ctx.stroke();
                }
            }

            // Anti-aliased circular mask source
            Rectangle {
                id: avatarMask
                anchors.centerIn: parent
                width: avatarWrapper.avatarSize
                height: avatarWrapper.avatarSize
                radius: width / 2
                color: "white"
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            // Avatar surface + fallback initial
            Rectangle {
                id: avatarSurface
                anchors.centerIn: parent
                width: avatarWrapper.avatarSize
                height: avatarWrapper.avatarSize
                radius: width / 2
                color: root.colSurface

                Text {
                    anchors.centerIn: parent
                    text: root.currentUserName().charAt(0).toUpperCase()
                    color: root.colPrimary
                    font.family: root.fontFamily
                    font.pixelSize: Math.round(34 * root.uiScale)
                    font.weight: Font.Bold
                    visible: avatarImg.status !== Image.Ready
                }
            }

            // Circularly masked avatar image via MultiEffect
            Image {
                id: avatarImg
                anchors.centerIn: parent
                width: avatarWrapper.avatarSize
                height: avatarWrapper.avatarSize
                source: "/home/" + root.currentUserName() + "/.face"
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            MultiEffect {
                anchors.centerIn: parent
                width: avatarWrapper.avatarSize
                height: avatarWrapper.avatarSize
                source: avatarImg
                maskEnabled: true
                maskSource: avatarMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                visible: avatarImg.status === Image.Ready
            }
        }

        // Hidden/compact user selector if multiple users exist
        Controls.ComboBox {
            id: userCombo
            Layout.alignment: Qt.AlignHCenter
            visible: userModel.count > 1
            model: userModel
            textRole: "name"
            currentIndex: root.userIndex
            onCurrentIndexChanged: root.userIndex = currentIndex
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.currentUserName()
            color: root.colSubtext
            font.family: root.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
            visible: userModel.count <= 1
        }

        // Pill / Capsule password input
        Rectangle {
            id: passwordPill
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            width: 290
            height: 46
            radius: height / 2
            color: root.colSurface
            border.width: passwordInput.activeFocus ? 2 : 1
            border.color: root.isError ? root.colError : (passwordInput.activeFocus ? root.colPrimary : root.colSurfaceHigh)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 6
                spacing: 10

                Text {
                    text: "󰌾"
                    color: root.isError ? root.colError : root.colPrimary
                    font.family: config.FontMono || "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                }

                TextInput {
                    id: passwordInput
                    Layout.fillWidth: true
                    color: root.colText
                    font.family: root.fontFamily
                    font.pixelSize: 14
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    clip: true
                    Keys.onReturnPressed: root.submitLogin()
                    Keys.onEnterPressed: root.submitLogin()

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Password"
                        color: root.colSubtext
                        font: passwordInput.font
                        visible: passwordInput.text.length === 0
                    }
                }

                // Caps Lock indicator badge
                Rectangle {
                    visible: typeof keyboard !== "undefined" && keyboard.capsLock
                    implicitWidth: capsLabel.implicitWidth + 12
                    height: 22
                    radius: 11
                    color: Qt.alpha(root.colError, 0.18)
                    border.width: 1
                    border.color: root.colError

                    Text {
                        id: capsLabel
                        anchors.centerIn: parent
                        text: "CAPS"
                        color: root.colError
                        font.family: config.FontMono || "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }

                // Circular submit button inside pill
                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: submitMouse.containsMouse ? root.colPrimary : root.colSurfaceHigh

                    Text {
                        anchors.centerIn: parent
                        text: "󰁔"
                        color: submitMouse.containsMouse ? root.colOnPrimary : root.colText
                        font.family: config.FontMono || "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                    }

                    MouseArea {
                        id: submitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.submitLogin()
                    }
                }
            }
        }

        // Status / Error message
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.statusText
            color: root.isError ? root.colError : root.colSubtext
            font.family: root.fontFamily
            font.pixelSize: 12
            visible: root.statusText.length > 0
        }
    }

    // Bottom bar: Session selector (left) & Power controls (right)
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 20

        // Session selector pill
        Rectangle {
            height: 36
            width: sessionCombo.implicitWidth + 24
            radius: 18
            color: root.colSurface
            border.width: 1
            border.color: root.colSurfaceHigh

            Controls.ComboBox {
                id: sessionCombo
                anchors.centerIn: parent
                model: sessionModel
                textRole: "name"
                currentIndex: root.sessionIndex
                onCurrentIndexChanged: root.sessionIndex = currentIndex

                background: Item {}
                contentItem: Text {
                    text: sessionCombo.displayText
                    color: root.colText
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    leftPadding: 8
                    rightPadding: 18
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Power / Reboot / Suspend pills
        Row {
            spacing: 8

            Repeater {
                model: [
                    { label: "󰤄  Suspend", action: "suspend" },
                    { label: "󰜉  Reboot", action: "reboot" },
                    { label: "󰐥  Power Off", action: "poweroff" }
                ]

                delegate: Rectangle {
                    required property var modelData
                    height: 36
                    width: btnText.implicitWidth + 24
                    radius: 18
                    color: btnMouse.containsMouse ? root.colSurfaceHigh : root.colSurface
                    border.width: 1
                    border.color: btnMouse.containsMouse ? root.colPrimary : root.colSurfaceHigh

                    Text {
                        id: btnText
                        anchors.centerIn: parent
                        text: modelData.label
                        color: root.colText
                        font.family: config.FontMono || "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.action === "suspend") sddm.suspend();
                            else if (modelData.action === "reboot") sddm.reboot();
                            else sddm.powerOff();
                        }
                    }
                }
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            const now = new Date();
            hourText.text = Qt.formatTime(now, "HH");
            minuteText.text = Qt.formatTime(now, "mm");
            dateText.text = Qt.formatDate(now, "dddd • d MMM").toUpperCase();
        }
    }

    Component.onCompleted: passwordInput.forceActiveFocus()
}
