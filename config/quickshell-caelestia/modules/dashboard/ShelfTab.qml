pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property ListModel shelfModel

    property bool dragActive: false
    property bool draggingOut: false
    property int hoveredTileCount: 0
    property var dragCategories: []
    property string selectedUrl: ""
    readonly property bool showingActions: dragActive || selectedUrl.length > 0

    Component.onCompleted: refreshMissingSizes()
    Component.onDestruction: {
        draggingOut = false;
        selectedUrl = "";
    }

    Item {
        id: dragProxy

        property string dragUrl: ""

        width: 1
        height: 1
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.mimeData: ({
            "text/uri-list": `${dragUrl}\r\n`
        })
        Drag.onDragFinished: {
            root.draggingOut = false;
        }
    }

    readonly property var dropActions: [
        { id: "shelf", label: Tr.tr("Shelf"), icon: "inventory_2", accepts: "all" },
        { id: "zip", label: Tr.tr("ZIP"), icon: "folder_zip", accepts: "all" },
        { id: "extract", label: Tr.tr("Extract"), icon: "unarchive", accepts: "archive" },
        { id: "shrink_image", label: Tr.tr("Shrink Image"), icon: "photo_size_select_large", accepts: "image" },
        { id: "shrink_video", label: Tr.tr("Shrink Video"), icon: "video_file", accepts: "video" },
        { id: "copy", label: Tr.tr("Copy to..."), icon: "file_copy", accepts: "all" },
        { id: "move", label: Tr.tr("Move to..."), icon: "drive_file_move", accepts: "all" },
        { id: "open", label: Tr.tr("Open with"), icon: "open_in_new", accepts: "all" },
        { id: "trash", label: Tr.tr("Trash"), icon: "delete", accepts: "all" },
        { id: "zapzap", label: Tr.tr("ZapZap"), icon: "chat", accepts: "all" }
    ]

    Timer {
        id: dragHideTimer

        interval: 180
        onTriggered: {
            if (!dropArea.containsDrag && root.hoveredTileCount === 0)
                root.dragActive = false;
        }
    }

    Process {
        id: sizeProc

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const tab = lines[i].indexOf("\t");
                    if (tab <= 0)
                        continue;
                    const bytes = parseInt(lines[i].slice(0, tab), 10);
                    const filePath = lines[i].slice(tab + 1);
                    if (isNaN(bytes))
                        continue;
                    const formatted = root.formatBytes(bytes);
                    for (let j = 0; j < root.shelfModel.count; j++) {
                        if (root.urlToPath(root.shelfModel.get(j).url) === filePath)
                            root.shelfModel.setProperty(j, "sizeText", formatted);
                    }
                }
            }
        }
    }

    function formatBytes(bytes: real): string {
        if (bytes < 1024)
            return `${bytes} B`;
        if (bytes < 1024 * 1024)
            return `${(bytes / 1024).toFixed(1)} KB`;
        if (bytes < 1024 * 1024 * 1024)
            return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
        return `${(bytes / (1024 * 1024 * 1024)).toFixed(1)} GB`;
    }

    function refreshMissingSizes(): void {
        const paths = [];
        for (let i = 0; i < shelfModel.count; i++) {
            const item = shelfModel.get(i);
            if (!item.sizeText)
                paths.push(urlToPath(item.url));
        }
        if (paths.length > 0)
            sizeProc.exec(["stat", "-c", "%s\t%n", "--", ...paths]);
    }

    function runAction(cmd: list<string>): void {
        Quickshell.execDetached(cmd);
    }

    function urlToPath(rawUrl: string): string {
        const stripped = rawUrl.startsWith("file://") ? rawUrl.slice(7) : rawUrl;
        try {
            return decodeURIComponent(stripped);
        } catch (e) {
            return stripped;
        }
    }

    function getFileCategory(fileName: string): string {
        const dot = fileName.lastIndexOf(".");
        const ext = dot > 0 ? fileName.slice(dot).toLowerCase() : "";
        if ([".png", ".jpg", ".jpeg", ".webp", ".gif"].includes(ext))
            return "image";
        if ([".mp4", ".mkv", ".webm", ".mov", ".avi"].includes(ext))
            return "video";
        if ([".zip", ".tar", ".gz", ".xz", ".7z", ".rar"].includes(ext))
            return "archive";
        if ([".txt", ".log", ".md", ".json", ".yaml", ".yml", ".toml", ".py", ".rs", ".lua", ".qml", ".sh", ".fish", ".csv"].includes(ext))
            return "text";
        return "other";
    }

    function setDragUrls(urls: list<url>): void {
        const cats = [];
        for (let i = 0; i < urls.length; i++) {
            const p = urlToPath(urls[i].toString());
            const name = p.split("/").pop() || p;
            const cat = getFileCategory(name);
            if (!cats.includes(cat))
                cats.push(cat);
        }
        dragCategories = cats;
    }

    function isActionEnabled(accepts: string): bool {
        return accepts === "all" || dragCategories.includes(accepts);
    }

    function openActionsFor(fileUrl: string): void {
        setDragUrls([fileUrl]);
        selectedUrl = fileUrl;
    }

    function executeDropAction(actionId: string, urls: list<url>): void {
        if (actionId === "shelf") {
            addUrls(urls);
            return;
        }

        const paths = [];
        for (let i = 0; i < urls.length; i++) {
            const p = urlToPath(urls[i].toString());
            if (p)
                paths.push(p);
        }
        if (paths.length === 0)
            return;

        if (actionId === "zapzap") {
            const singleImage = paths.length === 1 && getFileCategory(paths[0].split("/").pop() || paths[0]) === "image";
            const focusAndNotify = '; hyprctl dispatch focuswindow \'class:^(zapzap|com\\.rtosta\\.zapzap)$\' >/dev/null 2>&1 || (zapzap >/dev/null 2>&1 &); notify-send -a caelestia-shell "Shelf" "Ready for ZapZap — press Ctrl+V in chat"';
            if (singleImage) {
                Quickshell.execDetached(["sh", "-c", 'wl-copy -t "$(file -b --mime-type "$1")" < "$1"' + focusAndNotify, "_", paths[0]]);
            } else {
                const rawUrls = [];
                for (let i = 0; i < urls.length; i++) {
                    const u = urls[i].toString();
                    if (u)
                        rawUrls.push(u);
                }
                if (rawUrls.length > 0)
                    Quickshell.execDetached(["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy -t text/uri-list' + focusAndNotify, "_", ...rawUrls]);
            }
            return;
        }

        const scripts = {
            copy: 'dest=$(zenity --file-selection --directory --title="Copy to...") || exit 0; cp -r -- "$@" "$dest/" && notify-send -a caelestia-shell "Shelf" "Copied $# item(s) to $dest" || notify-send -a caelestia-shell -u critical "Shelf" "Copy failed"',
            move: 'dest=$(zenity --file-selection --directory --title="Move to...") || exit 0; mv -- "$@" "$dest/" && notify-send -a caelestia-shell "Shelf" "Moved $# item(s) to $dest" || notify-send -a caelestia-shell -u critical "Shelf" "Move failed"',
            open: 'for f in "$@"; do xdg-open "$f" >/dev/null 2>&1 & done',
            trash: 'gio trash -- "$@" && notify-send -a caelestia-shell "Shelf" "Moved $# item(s) to Trash" || notify-send -a caelestia-shell -u critical "Shelf" "Trash failed"',
            zip: 'out="${1%.*}.zip"; 7z a -tzip -- "$out" "$@" >/dev/null 2>&1 && notify-send -a caelestia-shell "Shelf" "Created $(basename "$out")" || notify-send -a caelestia-shell -u critical "Shelf" "ZIP failed"',
            extract: 'ok=1; for f in "$@"; do d="${f%.*}"; mkdir -p "$d" && bsdtar -xf "$f" -C "$d" || ok=0; done; [ "$ok" -eq 1 ] && notify-send -a caelestia-shell "Shelf" "Extracted $# archive(s)" || notify-send -a caelestia-shell -u critical "Shelf" "Extract failed"',
            shrink_image: 'ok=1; for f in "$@"; do ext="${f##*.}"; base="${f%.*}"; ffmpeg -y -i "$f" -vf "scale=\'min(1920,iw)\':-2" -q:v 5 "${base}_small.${ext}" >/dev/null 2>&1 || ok=0; done; [ "$ok" -eq 1 ] && notify-send -a caelestia-shell "Shelf" "Shrunk $# image(s)" || notify-send -a caelestia-shell -u critical "Shelf" "Image shrink failed"',
            shrink_video: 'notify-send -a caelestia-shell "Shelf" "Shrinking $# video(s)..."; ok=1; for f in "$@"; do base="${f%.*}"; ffmpeg -y -i "$f" -vcodec libx264 -crf 28 -preset fast -acodec aac "${base}_small.mp4" >/dev/null 2>&1 || ok=0; done; [ "$ok" -eq 1 ] && notify-send -a caelestia-shell "Shelf" "Shrunk $# video(s)" || notify-send -a caelestia-shell -u critical "Shelf" "Video shrink failed"'
        };

        const script = scripts[actionId];
        if (script)
            Quickshell.execDetached(["sh", "-c", script, "_", ...paths]);
    }

    function getActionsForFile(fileName: string, rawUrl: string): var {
        const filePath = urlToPath(rawUrl);
        const cat = getFileCategory(fileName);
        const trashAction = {
            icon: "delete",
            trash: true,
            command: ["sh", "-c", 'gio trash -- "$1" && notify-send -a caelestia-shell "Shelf" "Moved to Trash: $(basename "$1")"', "_", filePath]
        };
        if (cat === "image") {
            return [
                { icon: "content_copy", trash: false, command: ["sh", "-c", 'wl-copy < "$1"', "_", filePath] },
                { icon: "wallpaper", trash: false, command: ["caelestia", "wallpaper", "-f", filePath] },
                trashAction
            ];
        }
        if (cat === "archive") {
            return [
                { icon: "folder_zip", trash: false, command: ["sh", "-c", 'dir="$HOME/Downloads/$(basename "$1" | sed \'s/\\.[^.]*$//\')" && mkdir -p "$dir" && bsdtar -xf "$1" -C "$dir"', "_", filePath] },
                trashAction
            ];
        }
        if (cat === "text") {
            return [
                { icon: "edit_note", trash: false, command: ["xdg-open", filePath] },
                { icon: "content_copy", trash: false, command: ["sh", "-c", 'wl-copy < "$1"', "_", filePath] },
                trashAction
            ];
        }
        return [
            { icon: "link", trash: false, command: ["wl-copy", "--", filePath] },
            trashAction
        ];
    }

    function addUrls(urls: list<url>): void {
        let added = false;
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
                isImage: Images.isValidImageByName(fileName.toLowerCase()),
                sizeText: ""
            });
            added = true;
        }
        if (added)
            refreshMissingSizes();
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
                visible: root.selectedUrl.length > 0
                icon: "arrow_back"
                text: Tr.tr("Back")
                type: IconTextButton.Tonal
                onClicked: root.selectedUrl = ""
            }

            IconTextButton {
                visible: root.shelfModel.count > 0
                icon: "delete_sweep"
                text: Tr.tr("Clear All")
                type: IconTextButton.Tonal
                onClicked: {
                    root.selectedUrl = "";
                    root.shelfModel.clear();
                }
            }
        }

        StyledRect {
            id: dropSurface

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.rounding.large
            color: root.dragActive
                ? Qt.alpha(Colours.palette.m3primary, 0.12)
                : Colours.tPalette.m3surfaceContainer
            border.width: root.dragActive ? 2 : 1
            border.color: root.dragActive
                ? Colours.palette.m3primary
                : Colours.palette.m3outlineVariant

            DropArea {
                id: dropArea

                anchors.fill: parent
                onEntered: drag => {
                    if (root.draggingOut || !drag.hasUrls)
                        return;
                    dragHideTimer.stop();
                    root.setDragUrls(drag.urls);
                    root.dragActive = true;
                    drag.accept();
                }
                onExited: dragHideTimer.restart()
                onDropped: drop => {
                    dragHideTimer.stop();
                    root.hoveredTileCount = 0;
                    root.dragActive = false;
                    if (drop.hasUrls)
                        root.addUrls(drop.urls);
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Tokens.spacing.small
                visible: !root.showingActions && root.shelfModel.count === 0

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

            GridLayout {
                id: dropActionGrid

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                columns: 5
                columnSpacing: Tokens.spacing.small
                rowSpacing: Tokens.spacing.small
                visible: root.showingActions

                Repeater {
                    model: root.dropActions

                    delegate: StyledRect {
                        id: tile

                        required property var modelData
                        readonly property bool actionEnabled: root.isActionEnabled(modelData.accepts) && !(root.selectedUrl.length > 0 && modelData.id === "shelf")
                        readonly property bool hovered: (tileDrop.containsDrag || tileMouse.containsMouse) && actionEnabled

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Tokens.rounding.medium
                        opacity: actionEnabled ? 1 : 0.28
                        color: hovered
                            ? Qt.alpha(Colours.palette.m3primary, 0.22)
                            : (actionEnabled ? Colours.tPalette.m3surfaceContainerHigh : Colours.tPalette.m3surfaceContainerLow)
                        border.width: hovered ? 2 : 1
                        border.color: hovered ? Colours.palette.m3primary : Colours.palette.m3outlineVariant

                        DropArea {
                            id: tileDrop

                            anchors.fill: parent
                            onEntered: drag => {
                                if (root.draggingOut || !drag.hasUrls)
                                    return;
                                dragHideTimer.stop();
                                root.hoveredTileCount += 1;
                                if (tile.actionEnabled)
                                    drag.accept();
                            }
                            onExited: {
                                root.hoveredTileCount = Math.max(0, root.hoveredTileCount - 1);
                                dragHideTimer.restart();
                            }
                            onDropped: drop => {
                                dragHideTimer.stop();
                                root.hoveredTileCount = 0;
                                root.dragActive = false;
                                if (drop.hasUrls && tile.actionEnabled)
                                    root.executeDropAction(tile.modelData.id, drop.urls);
                            }
                        }

                        MouseArea {
                            id: tileMouse

                            anchors.fill: parent
                            hoverEnabled: root.selectedUrl.length > 0
                            enabled: root.selectedUrl.length > 0 && tile.actionEnabled
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const targetUrl = root.selectedUrl;
                                root.executeDropAction(tile.modelData.id, [targetUrl]);
                                if (tile.modelData.id === "trash") {
                                    for (let i = 0; i < root.shelfModel.count; i++) {
                                        if (root.shelfModel.get(i).url === targetUrl) {
                                            root.shelfModel.remove(i);
                                            break;
                                        }
                                    }
                                }
                                root.selectedUrl = "";
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Tokens.spacing.extraSmall

                            MaterialIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: tile.modelData.icon
                                fontStyle: Tokens.font.icon.large
                                color: tile.hovered
                                    ? Colours.palette.m3primary
                                    : (tile.actionEnabled ? Colours.palette.m3onSurface : Colours.palette.m3onSurfaceVariant)
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: tile.modelData.label
                                font: Tokens.font.body.small
                                color: tile.hovered
                                    ? Colours.palette.m3primary
                                    : (tile.actionEnabled ? Colours.palette.m3onSurface : Colours.palette.m3onSurfaceVariant)
                            }
                        }
                    }
                }
            }

            GridView {
                id: grid

                anchors.fill: parent
                anchors.margins: Tokens.padding.small
                visible: !root.showingActions && root.shelfModel.count > 0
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
                    required property string sizeText

                    width: grid.cellWidth
                    height: grid.cellHeight

                    StyledRect {
                        id: card

                        anchors.fill: parent
                        anchors.margins: Tokens.spacing.extraSmall
                        radius: Tokens.rounding.medium
                        color: cardHover.hovered
                            ? Colours.tPalette.m3surfaceContainerHigh
                            : Colours.tPalette.m3surfaceContainerLow
                        border.width: 1
                        border.color: cardHover.hovered
                            ? Colours.palette.m3primary
                            : Colours.palette.m3outlineVariant

                        HoverHandler {
                            id: cardHover
                        }

                        MouseArea {
                            id: cardMouse

                            property point pressPos

                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.OpenHandCursor
                            onPressed: mouse => {
                                if (mouse.button === Qt.LeftButton)
                                    pressPos = Qt.point(mouse.x, mouse.y);
                            }
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton)
                                    root.openActionsFor(cardWrapper.url);
                            }
                            onPositionChanged: mouse => {
                                if (!(mouse.buttons & Qt.LeftButton) || root.draggingOut)
                                    return;
                                const dx = mouse.x - pressPos.x;
                                const dy = mouse.y - pressPos.y;
                                if (dx * dx + dy * dy >= 64) {
                                    dragProxy.dragUrl = cardWrapper.url;
                                    root.draggingOut = true;
                                    dragProxy.Drag.startDrag(Qt.CopyAction);
                                    root.draggingOut = false;
                                }
                            }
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

                                StyledRect {
                                    id: actionPill

                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottomMargin: 2
                                    implicitWidth: actionRow.implicitWidth + Tokens.padding.small
                                    implicitHeight: 26
                                    radius: Tokens.rounding.full
                                    color: Colours.palette.m3secondaryContainer
                                    opacity: cardHover.hovered && !root.draggingOut ? 1 : 0
                                    visible: opacity > 0

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 120
                                        }
                                    }

                                    Row {
                                        id: actionRow

                                        anchors.centerIn: parent
                                        spacing: 2

                                        Repeater {
                                            model: root.getActionsForFile(cardWrapper.name, cardWrapper.url)

                                            delegate: StyledRect {
                                                id: actionBtn

                                                required property var modelData
                                                property bool confirmed: false

                                                implicitWidth: 22
                                                implicitHeight: 22
                                                radius: Tokens.rounding.full
                                                color: actionMouse.containsMouse
                                                    ? Qt.alpha(Colours.palette.m3onSecondaryContainer, 0.15)
                                                    : "transparent"

                                                Timer {
                                                    id: confirmTimer

                                                    interval: 1200
                                                    onTriggered: actionBtn.confirmed = false
                                                }

                                                MaterialIcon {
                                                    anchors.centerIn: parent
                                                    text: actionBtn.confirmed ? "check" : actionBtn.modelData.icon
                                                    fontStyle: Tokens.font.icon.small
                                                    color: Colours.palette.m3onSecondaryContainer
                                                }

                                                MouseArea {
                                                    id: actionMouse

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        root.runAction(actionBtn.modelData.command);
                                                        if (actionBtn.modelData.trash) {
                                                            root.shelfModel.remove(cardWrapper.index);
                                                            return;
                                                        }
                                                        actionBtn.confirmed = true;
                                                        confirmTimer.restart();
                                                    }
                                                }
                                            }
                                        }

                                        StyledRect {
                                            implicitWidth: 22
                                            implicitHeight: 22
                                            radius: Tokens.rounding.full
                                            color: moreMouse.containsMouse
                                                ? Qt.alpha(Colours.palette.m3onSecondaryContainer, 0.15)
                                                : "transparent"

                                            MaterialIcon {
                                                anchors.centerIn: parent
                                                text: "more_horiz"
                                                fontStyle: Tokens.font.icon.small
                                                color: Colours.palette.m3onSecondaryContainer
                                            }

                                            MouseArea {
                                                id: moreMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.openActionsFor(cardWrapper.url)
                                            }
                                        }
                                    }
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

                            StyledText {
                                Layout.fillWidth: true
                                visible: cardWrapper.sizeText.length > 0
                                text: cardWrapper.sizeText
                                font: Tokens.font.body.builders.small.scale(0.85).build()
                                color: Colours.palette.m3onSurfaceVariant
                                elide: Text.ElideRight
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
