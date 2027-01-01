import QtQuick
import Quickshell
import qs as Shell
import qs.sdk
import qs.reusables

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property bool playing: main !== null && main.phase === "playing"
    readonly property string label: {
        const choice = plugin.setting("barText");
        if (choice === "none" || isVertical) return "";
        if (isPreview) return plugin.t("name", "World radio");
        if (!playing) return "";
        return choice === "song" && main.song !== "" ? main.song : main.station.name;
    }

    onClicked: root.togglePopup("radio")
    onMiddleClicked: if (!isPreview && main) main.toggle()
    onScrolled: delta => {
        if (!isPreview && main) main.setVolume(Math.max(0, Math.min(1, main.volume + (delta > 0 ? 0.05 : -0.05))));
    }

    Component.onDestruction: hoverMenu.hide()

    Shell.HoverMenuController {
        id: hoverMenu

        function hide() {
            resetHover();
            isVisible = false;
        }
    }

    Item {
        parent: root
        anchors.fill: parent

        HoverHandler {
            enabled: !root.isPreview && root.main !== null
            onHoveredChanged: {
                if (!hovered) {
                    hoverMenu.itemExited();
                    return;
                }
                const point = root.anchorPointFor(root);
                const position = root.barWindow.barPosition;
                Shell.TrayMenuController.hide();
                Shell.PrivacyMenuController.hide();
                hoverMenu.hoveredItems++;
                hoverMenu.place(root.barWindow.screen, point.x, point.y, position === "right", position === "bottom", root.isVertical);
                hoverMenu.isVisible = !root.main.popupShown;
            }
        }
    }

    Connections {
        target: root.main

        function onPopupShownChanged() {
            hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.TrayMenuController

        function onIsVisibleChanged() {
            if (Shell.TrayMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.PrivacyMenuController

        function onIsVisibleChanged() {
            if (Shell.PrivacyMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: root.isPreview ? null : root.barWindow

        function onBarPositionChanged() {
            hoverMenu.hide();
        }

        function onIsRevealedChanged() {
            if (!root.barWindow.isRevealed) hoverMenu.hide();
        }
    }

    LazyLoader {
        active: !root.isPreview && root.main !== null && root.barWindow !== null

        RadioPopout {
            plugin: root.plugin
            controller: hoverMenu
            bar: root.barWindow
            onClicked: root.togglePopup("radio")
        }
    }

    Row {
        spacing: root.s(8)

        PluginIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰐹"
            font.pixelSize: root.s(16)
            color: root.playing || root.isPreview ? plugin.theme.accentColor(plugin.setting("barAccent", "mauve")) : plugin.theme.text
        }

        MarqueeText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label !== ""
            width: Math.min(implicitWidth, root.s(160))
            text: root.label
            color: plugin.theme.text
            font.pixelSize: root.s(13)
            font.bold: true
        }
    }
}
