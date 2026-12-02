pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge
    property string activeCategory: "all"
    readonly property bool showCategories: search.text.length === 0 && !list.showWallpapers
    readonly property var categories: [
        { id: "all", label: "All" },
        { id: "dev", label: "Dev" },
        { id: "web", label: "Web" },
        { id: "media", label: "Media" },
        { id: "games", label: "Games" },
        { id: "sys", label: "Sys" },
        { id: "sec", label: "Sec" }
    ]

    function cycleCategory(delta: int): void {
        const idx = categories.findIndex(c => c.id === activeCategory);
        activeCategory = categories[(idx + delta + categories.length) % categories.length].id;
    }

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + pills.height + pills.anchors.bottomMargin + listWrapper.height + listWrapper.anchors.bottomMargin + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: pills.top
        anchors.bottomMargin: root.showCategories ? Tokens.spacing.small : root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - pills.implicitHeight - pills.anchors.bottomMargin - root.padding * 3
            search: search
            activeCategory: root.activeCategory
            padding: root.padding
            rounding: root.rounding
        }
    }

    Item {
        id: pills

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.showCategories ? Tokens.spacing.small : 0

        implicitWidth: pillsRow.implicitWidth
        implicitHeight: root.showCategories ? pillsRow.implicitHeight : 0
        opacity: root.showCategories ? 1 : 0
        visible: opacity > 0
        clip: true

        Behavior on implicitHeight {
            Anim {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Row {
            id: pillsRow

            spacing: Tokens.spacing.small

            Repeater {
                model: root.categories

                delegate: StyledRect {
                    id: pill

                    required property var modelData
                    readonly property bool active: root.activeCategory === modelData.id

                    implicitWidth: label.implicitWidth + Tokens.padding.small * 2 + 4
                    implicitHeight: label.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainerHigh

                    StateLayer {
                        radius: parent.radius
                        color: pill.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface

                        onClicked: {
                            root.activeCategory = pill.modelData.id;
                            search.forceActiveFocus();
                        }
                    }

                    StyledText {
                        id: label

                        anchors.centerIn: parent
                        text: pill.modelData.label
                        font: Tokens.font.body.small
                        color: pill.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        onTextChanged: {
            if (text.length > 0 && root.activeCategory !== "all")
                root.activeCategory = "all";
        }

        onAccepted: {
            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: list.currentList?.decrementCurrentIndex()
        Keys.onDownPressed: list.currentList?.incrementCurrentIndex()

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            if (!GlobalConfig.launcher.vimKeybinds && root.showCategories) {
                if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                    root.cycleCategory(-1);
                    event.accepted = true;
                    return;
                } else if (event.key === Qt.Key_Tab) {
                    root.cycleCategory(1);
                    event.accepted = true;
                    return;
                }
            }

            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher) {
                    search.text = "";
                    root.activeCategory = "all";
                }
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }
}
