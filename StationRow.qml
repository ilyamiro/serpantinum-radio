import QtQuick
import QtQuick.Layouts
import qs as Shell
import qs.sdk

Rectangle {
    id: root

    required property var modelData
    property var plugin: null
    readonly property var main: plugin.main
    readonly property bool current: main.station !== null && main.station.id === modelData.id
    readonly property bool favourite: main.isFavourite(modelData)

    signal picked()

    height: plugin.s(52)
    radius: plugin.theme.borderRadius
    color: current || hover.hovered ? plugin.theme.surface1 : plugin.theme.surface0

    Behavior on color { ColorAnimation { duration: 150 } }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.picked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: plugin.s(8)
        anchors.rightMargin: plugin.s(8)
        layoutDirection: Shell.I18n.layoutDirection
        spacing: plugin.s(12)

        StationLogo {
            plugin: root.plugin
            station: root.modelData
            size: root.plugin.s(36)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: plugin.s(1)

            PluginText {
                Layout.fillWidth: true
                horizontalAlignment: Shell.I18n.textAlignment
                text: root.modelData.name
                textFormat: Text.PlainText
                font.bold: true
                color: root.current ? plugin.theme.mauve : plugin.theme.text
                elide: Text.ElideRight
            }

            PluginText {
                Layout.fillWidth: true
                visible: text !== ""
                horizontalAlignment: Shell.I18n.textAlignment
                text: root.main.about(root.modelData)
                textFormat: Text.PlainText
                font.pixelSize: plugin.s(11)
                color: plugin.theme.subtext0
                elide: Text.ElideRight
            }
        }

        PluginIconButton {
            visible: root.favourite || hover.hovered
            icon: root.favourite ? "󰋑" : "󰋕"
            size: plugin.s(30)
            accentColor: root.color
            textColor: root.favourite ? plugin.theme.mauve : plugin.theme.subtext0
            onClicked: root.main.toggleFavourite(root.modelData)
        }
    }
}
