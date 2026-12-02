pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property ListModel shelfModel

    function addUrls(urls: list<url>): void {
        for (let i = 0; i < urls.length; i++) {
            const rawUrl = urls[i].toString();
            if (!rawUrl)
                continue;

            let exists = false;
            for (let j = 0; j < shelfModel.count; j++) {
                if (shelfModel.get(j).url === rawUrl) {
                    exists = true;
                    break;
                }
            }
            if (exists)
                continue;

            const parts = rawUrl.split("/");
            const rawName = parts[parts.length - 1] || rawUrl;
            const fileName = decodeURIComponent(rawName);
            shelfModel.append({
                url: rawUrl,
                name: fileName,
                isImage: Images.isValidImageByName(fileName.toLowerCase())
            });
        }
    }

    implicitWidth: 620
    implicitHeight: 340

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "inventory_2"
                fontStyle: Tokens.font.icon.large
                color: Colours.palette.m3primary
            }

            StyledText {
                text: root.shelfModel.count > 0
                    ? Tr.tr("Shelf (%1)").arg(root.shelfModel.count)
                    : Tr.tr("Shelf")
                font: Tokens.font.body.builders.medium.weight(Font.DemiBold).build()
                color: Colours.palette.m3onSurface
            }

            Item {
                Layout.fillWidth: true
            }

            IconTextButton {
                visible: root.shelfModel.count > 0
                icon: "delete_sweep"
                text: Tr.tr("Clear All")
                type: IconTextButton.Tonal
                onClicked: root.shelfModel.clear()
            }
        }

        StyledRect {
            id: dropSurface

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.rounding.large
            color: dropArea.containsDrag
                ? Qt.alpha(Colours.palette.m3primary, 0.12)
                : Colours.tPalette.m3surfaceContainer
            border.width: dropArea.containsDrag ? 2 : 1
            border.color: dropArea.containsDrag
                ? Colours.palette.m3primary
                : Colours.palette.m3outlineVariant

            DropArea {
                id: dropArea

                anchors.fill: parent
                onEntered: drag => {
                    if (drag.hasUrls)
                        drag.accept();
                }
                onDropped: drop => {
                    if (drop.hasUrls)
                        root.addUrls(drop.urls);
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Tokens.spacing.small
                visible: root.shelfModel.count === 0

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: dropArea.containsDrag ? "file_download" : "move_to_inbox"
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.6).build()
                    color: dropArea.containsDrag
                        ? Colours.palette.m3primary
                        : Colours.palette.m3onSurfaceVariant
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: dropArea.containsDrag
                        ? Tr.tr("Drop files to pin to Shelf")
                        : Tr.tr("Drag files here for quick access")
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurface
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.tr("Drag items out to drop into other apps")
                    font: Tokens.font.body.small
                    color: Colours.palette.m3onSurfaceVariant
                }
            }

            GridView {
                id: grid

                anchors.fill: parent
                anchors.margins: Tokens.padding.small
                visible: root.shelfModel.count > 0
                clip: true
                cellWidth: Math.floor(width / 4)
                cellHeight: 112
                model: root.shelfModel

                delegate: Item {
                    id: cardWrapper

                    required property int index
                    required property string url
                    required property string name
                    required property bool isImage

                    width: grid.cellWidth
                    height: grid.cellHeight

                    Item {
                        id: dragProxy

                        width: 1
                        height: 1
                        Drag.active: cardMouse.drag.active
                        Drag.dragType: Drag.Automatic
                        Drag.supportedActions: Qt.CopyAction
                        Drag.mimeData: ({
                            "text/uri-list": cardWrapper.url
                        })
                    }

                    StyledRect {
                        id: card

                        anchors.fill: parent
                        anchors.margins: Tokens.spacing.extraSmall
                        radius: Tokens.rounding.medium
                        color: cardMouse.containsMouse
                            ? Colours.tPalette.m3surfaceContainerHigh
                            : Colours.tPalette.m3surfaceContainerLow
                        border.width: 1
                        border.color: cardMouse.containsMouse
                            ? Colours.palette.m3primary
                            : Colours.palette.m3outlineVariant

                        MouseArea {
                            id: cardMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.OpenHandCursor
                            drag.target: dragProxy
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Tokens.padding.small
                            spacing: Tokens.spacing.extraSmall

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Image {
                                    anchors.fill: parent
                                    visible: cardWrapper.isImage
                                    source: cardWrapper.isImage ? cardWrapper.url : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize: Qt.size(120, 120)
                                    clip: true
                                }

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    visible: !cardWrapper.isImage
                                    text: "draft"
                                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.4).build()
                                    color: Colours.palette.m3primary
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: cardWrapper.name
                                font: Tokens.font.body.small
                                color: Colours.palette.m3onSurface
                                elide: Text.ElideMiddle
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        IconButton {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 2
                            icon: "close"
                            type: IconButton.Text
                            onClicked: root.shelfModel.remove(cardWrapper.index)
                        }
                    }
                }
            }
        }
    }
}
