import QtQuick
import qs.sdk
import qs.reusables

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property bool playing: main !== null && main.phase === "playing"
    readonly property string label: {
        if (isPreview) return plugin.t("name", "Radio");
        if (!playing || isVertical) return "";
        const choice = plugin.setting("barText");
        return choice === "none" ? "" : (choice === "song" && main.song !== "" ? main.song : main.station.name);
    }

    tooltip: main && main.station ? main.station.name + (main.phase === "stopped" ? "" : "\n" + main.statusText()) : ""

    onClicked: root.togglePopup("radio")
    onMiddleClicked: if (!isPreview && main) main.toggle()
    onScrolled: delta => {
        if (!isPreview && main) plugin.setSetting("volume", Math.max(0, Math.min(1, main.volume + (delta > 0 ? 0.05 : -0.05))));
    }

    Row {
        spacing: root.s(8)

        PluginIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰐹"
            font.pixelSize: root.s(16)
            color: root.playing ? plugin.theme.mauve : plugin.theme.text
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
