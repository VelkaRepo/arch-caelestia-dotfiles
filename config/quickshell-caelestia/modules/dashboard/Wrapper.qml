pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.filedialog
import qs.utils

Item {
    id: root

    required property ScreenState screenState
    readonly property FileDialog facePicker: FileDialog {
        title: Tr.tr("Select a profile picture")
        filterLabel: Tr.tr("Image files")
        filters: Images.validImageExtensions
        onAccepted: path => {
            if (CUtils.copyFile(Qt.resolvedUrl(path), Qt.resolvedUrl(`${Paths.home}/.face`)))
                // TRANSLATORS: %1 = a file path
                Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-u", "low", "-h", `STRING:image-path:${path}`, Tr.tr("Profile picture changed"), Tr.tr("Profile picture changed to %1").arg(Paths.shortenHome(path))]);
            else
                // TRANSLATORS: %1 = a file path
                Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-u", "critical", Tr.tr("Unable to change profile picture"), Tr.tr("Failed to change profile picture to %1").arg(Paths.shortenHome(path))]);
        }
    }

    readonly property real nonAnimHeight: (content.item as Content)?.nonAnimHeight ?? 0
    readonly property bool shouldBeActive: screenState.dashboard && Config.dashboard.enabled
    property real offsetScale: shouldBeActive ? 0 : 1

    visible: Config.dashboard.enabled
    anchors.topMargin: (-implicitHeight - 5) * offsetScale
    implicitHeight: content.implicitHeight
    implicitWidth: content.implicitWidth || 580 // Hard coded fallback for first open

    Behavior on offsetScale {
        Anim {}
    }

    ListModel {
        id: shelfModel
    }

    DropArea {
        anchors.top: parent.top
        anchors.topMargin: (root.implicitHeight + 5) * root.offsetScale
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: Math.max(Config.border.minThickness, Config.border.thickness) + 12
        enabled: Config.dashboard.enabled && !root.shouldBeActive

        onEntered: drag => {
            if (!drag.hasUrls)
                return;
            root.screenState.dashboard = true;
            root.screenState.dashboardTab = (content.item as Content)?.shelfTabIndex ?? 4;
        }
    }

    Loader {
        id: content

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom

        visible: root.offsetScale < 1
        opacity: 1 - root.offsetScale
        active: root.shouldBeActive || root.offsetScale < 1

        sourceComponent: Content {
            screenState: root.screenState
            facePicker: root.facePicker
            shelfModel: shelfModel
        }
    }
}
