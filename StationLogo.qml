import QtQuick
import QtQuick.Effects
import qs.sdk
import qs.reusables

Rectangle {
    id: root

    property var plugin: null
    property var station: null
    property real size: 0
    readonly property bool ready: picture.status === Image.Ready

    implicitWidth: size
    implicitHeight: size
    radius: Math.min(plugin.theme.borderRadius, size / 2)
    color: ready ? "transparent" : plugin.theme.surface2

    PluginText {
        anchors.centerIn: parent
        visible: root.station !== null && !root.ready
        text: root.station ? root.station.name.charAt(0).toUpperCase() : ""
        textFormat: Text.PlainText
        font.pixelSize: root.size * 0.42
        font.bold: true
        color: root.plugin.theme.subtext0
    }

    PluginIcon {
        anchors.centerIn: parent
        visible: root.station === null
        text: "󰐹"
        font.pixelSize: root.size * 0.45
        color: root.plugin.theme.subtext0
    }

    BoundedImage {
        id: picture

        anchors.fill: parent
        source: root.station ? root.station.logo : ""
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    Rectangle {
        id: mask

        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.ready
        source: picture
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
