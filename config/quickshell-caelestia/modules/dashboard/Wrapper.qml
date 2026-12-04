pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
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
    readonly property bool shelfDragging: (content.item as Content)?.shelfDragging ?? false
    readonly property bool shouldBeActive: (screenState.dashboard || shelfDragging) && Config.dashboard.enabled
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

    // shortcut: single-monitor only (Wrapper is per-screen); move to singleton if adding a 2nd monitor
    IpcHandler {
        target: "shelf"

        function add(paths: string): void {
            const lines = paths.split("\n").map(p => p.trim()).filter(p => p.length > 0);
            let added = 0;
            for (let i = 0; i < lines.length; i++) {
                const filePath = lines[i];
                const encoded = filePath.split("/").map(encodeURIComponent).join("/");
                const rawUrl = encoded.startsWith("/") ? `file://${encoded}` : `file:///${encoded}`;

                let exists = false;
                for (let j = 0; j < shelfModel.count; j++) {
                    if (shelfModel.get(j).url === rawUrl) {
                        exists = true;
                        break;
                    }
                }
                if (exists)
                    continue;

                const parts = filePath.split("/");
                const fileName = parts[parts.length - 1] || filePath;
                shelfModel.append({
                    url: rawUrl,
                    name: fileName,
                    isImage: Images.isValidImageByName(fileName.toLowerCase()),
                    sizeText: ""
                });
                added += 1;
            }
            if (added > 0)
                Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "Shelf", `Added ${added} item(s) to Shelf`]);
        }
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
