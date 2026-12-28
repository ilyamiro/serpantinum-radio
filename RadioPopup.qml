import QtQuick
import QtQuick.Layouts
import qs as Shell
import qs.sdk
import qs.reusables

Popup {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var station: main ? (dial.turning ? main.band[dial.aimed] : main.station) : null
    readonly property bool on: main !== null && main.player !== null
    readonly property bool onGlobe: main !== null && main.tab === "globe" && !main.searching
    readonly property string notice: {
        if (!main || main.shown.length > 0) return "";
        if (!main.online) return plugin.t("blocked", "Allow this plugin to run programs and use the internet in its settings");
        if (main.tab === "favourites" && !main.searching) return plugin.t("no_favourites", "Press the heart on a station to keep it here");
        if (main.loading) return "";
        return main.unreachable ? plugin.t("unreachable", "The list of stations could not be loaded") : plugin.t("no_stations", "No stations found");
    }

    property real introMain: 0
    property real introContent: 0
    property var exitCallback: null

    function startExit(done) {
        exitCallback = done;
        introAnim.stop();
        exitAnim.restart();
    }

    function finishExit() {
        exitCallback();
        if (visible) introAnim.restart();
    }

    onVisibleChanged: {
        introAnim.stop();
        exitAnim.stop();
        introMain = 0;
        introContent = 0;
        if (visible) introAnim.restart();
    }
    onShownChanged: {
        if (!main) return;
        if (!shown) search.clear();
        else if (main.found.length === 0) main.load();
    }

    Binding {
        target: root.main
        property: "popupShown"
        value: root.shown
        when: root.main !== null
    }

    ParallelAnimation {
        id: introAnim

        NumberAnimation { target: root; property: "introMain"; to: 1; duration: 800; easing.type: Easing.OutExpo }
        SequentialAnimation {
            PauseAnimation { duration: 100 }
            NumberAnimation { target: root; property: "introContent"; to: 1; duration: 700; easing.type: Easing.OutExpo }
        }
    }

    SequentialAnimation {
        id: exitAnim

        ParallelAnimation {
            NumberAnimation { target: root; property: "introContent"; to: 0; duration: 150; easing.type: Easing.InCubic }
            SequentialAnimation {
                PauseAnimation { duration: 50 }
                NumberAnimation { target: root; property: "introMain"; to: 0; duration: 150; easing.type: Easing.InQuart }
            }
        }
        ScriptAction { script: root.finishExit() }
    }

    component Rise: Translate {
        y: root.plugin.s(15) * (1 - root.introContent)
    }

    component Control: PluginIconButton {
        size: root.plugin.s(36)
        accentColor: root.plugin.theme.surface1
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin.theme.base
        opacity: root.introMain
        scale: 0.95 + 0.05 * root.introMain
        transform: Translate { y: root.plugin.s(20) * (1 - root.introMain) }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: plugin.s(16)
            visible: root.main !== null
            spacing: plugin.s(12)

            PluginCard {
                Layout.fillWidth: true
                implicitHeight: receiver.implicitHeight + plugin.s(32)

                ColumnLayout {
                    id: receiver

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: plugin.s(16)
                    spacing: plugin.s(16)

                    RowLayout {
                        Layout.fillWidth: true
                        layoutDirection: Shell.I18n.layoutDirection
                        spacing: plugin.s(12)

                        StationLogo {
                            plugin: root.plugin
                            station: root.station
                            size: root.plugin.s(52)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: plugin.s(2)

                            MarqueeText {
                                Layout.fillWidth: true
                                horizontalAlignment: Shell.I18n.textAlignment
                                text: root.station ? root.station.name : plugin.t("name", "Radio")
                                font.pixelSize: plugin.s(18)
                                font.weight: Font.Black
                                active: root.shown
                            }

                            MarqueeText {
                                Layout.fillWidth: true
                                horizontalAlignment: Shell.I18n.textAlignment
                                text: !root.main ? "" : (dial.turning ? root.main.about(root.station) : root.main.statusText())
                                color: plugin.theme.subtext0
                                font.pixelSize: plugin.s(13)
                                active: root.shown
                            }
                        }

                        Control {
                            visible: root.station !== null
                            icon: root.main && root.main.isFavourite(root.station) ? "󰋑" : "󰋕"
                            textColor: root.main && root.main.isFavourite(root.station) ? plugin.theme.mauve : plugin.theme.text
                            onClicked: root.main.toggleFavourite(root.station)
                        }
                    }

                    Dial {
                        id: dial

                        Layout.fillWidth: true
                        Layout.leftMargin: -plugin.s(16)
                        Layout.rightMargin: -plugin.s(16)
                        implicitHeight: plugin.s(64)
                        clip: true
                        plugin: root.plugin
                        count: root.main ? root.main.band.length : 0
                        current: root.main ? root.main.position : -1
                        playing: root.main !== null && root.main.phase === "playing"
                        connecting: root.main !== null && root.main.phase === "connecting"
                        shown: root.shown
                        onTuned: index => root.main.play(root.main.band[index])
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: plugin.s(8)

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: dice.height

                            Control {
                                id: dice

                                icon: "󰒝"
                                onClicked: root.main.surprise()
                            }
                        }

                        Control {
                            icon: "󰒮"
                            onClicked: root.main.step(-1)
                        }

                        Control {
                            size: plugin.s(48)
                            iconFontSize: plugin.s(22)
                            icon: root.on ? "󰓛" : "󰐊"
                            accentColor: plugin.theme.mauve
                            textColor: plugin.theme.base
                            onClicked: root.main.toggle()
                        }

                        Control {
                            icon: "󰒭"
                            onClicked: root.main.step(1)
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: loudness.height

                            PluginSlider {
                                id: loudness

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: root.plugin.s(96)
                                from: 0
                                to: 1
                                stepSize: 0.01
                                settingKey: "volume"
                                defaultValue: 1
                                valueFormatter: value => Math.round(value * 100) + "%"
                                onMoved: value => root.main.loudness(value)
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Shell.I18n.layoutDirection
                spacing: plugin.s(8)
                opacity: root.introContent
                transform: Rise {}

                PluginInput {
                    id: search

                    Layout.fillWidth: true
                    baseColor: root.plugin.theme.surface0
                    leadingIcon: "󰍉"
                    showClearButton: true
                    placeholderText: root.plugin.t("search", "Search stations")
                    onTextEdited: text => root.main.query = text
                    onCleared: root.main.query = ""
                }
            }

            ListView {
                id: tabs

                Layout.fillWidth: true
                implicitHeight: plugin.s(30)
                orientation: ListView.Horizontal
                layoutDirection: Shell.I18n.layoutDirection
                spacing: plugin.s(6)
                clip: true
                opacity: root.introContent
                transform: Rise {}
                model: root.main ? ["favourites", "globe", "popular"].concat(root.main.genres) : []

                delegate: PluginButton {
                    required property string modelData
                    readonly property bool picked: root.main.tab === modelData && !root.main.searching

                    height: tabs.height
                    maxWidth: plugin.s(170)
                    text: modelData === "favourites" ? "" : (modelData === "globe" ? root.main.countryName(root.main.country) : plugin.t("tab_" + modelData.replace(" ", "_"), modelData))
                    icon: ({ "favourites": "󰋑", "globe": "󰇧" })[modelData] || ""
                    accentColor: picked ? plugin.theme.mauve : plugin.theme.surface0
                    textColor: picked ? plugin.theme.base : plugin.theme.text
                    onClicked: {
                        search.clear();
                        if (root.main.tab === modelData) root.main.load();
                        root.main.tab = modelData;
                    }
                    onWheel: event => tabs.flick((event.angleDelta.y || event.angleDelta.x) * 6, 0)
                }
            }

            PluginCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                opacity: root.introContent
                transform: Rise {}

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: plugin.s(16)
                    visible: root.onGlobe
                    spacing: plugin.s(12)

                    Globe {
                        id: globe

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.topMargin: -plugin.s(16)
                        Layout.leftMargin: -plugin.s(16)
                        Layout.rightMargin: -plugin.s(16)
                        Layout.bottomMargin: -plugin.s(4)
                        plugin: root.plugin
                        picked: root.main ? root.main.country : ""
                        shown: root.shown && root.onGlobe
                        onChosen: code => root.main.country = code
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        layoutDirection: Shell.I18n.layoutDirection
                        spacing: plugin.s(8)

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: plugin.s(2)

                            PluginText {
                                Layout.fillWidth: true
                                horizontalAlignment: Shell.I18n.textAlignment
                                text: root.main ? root.main.countryName(globe.aimed) || plugin.t("everywhere", "Everywhere") : ""
                                font.pixelSize: plugin.s(16)
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            PluginText {
                                Layout.fillWidth: true
                                visible: root.notice !== "" && !globe.turning
                                horizontalAlignment: Shell.I18n.textAlignment
                                text: root.notice
                                font.pixelSize: plugin.s(11)
                                color: plugin.theme.subtext0
                                elide: Text.ElideRight
                            }
                        }

                        Control {
                            visible: root.main !== null && root.main.country !== ""
                            icon: "󰅖"
                            onClicked: root.main.country = ""
                        }

                        Control {
                            icon: "󰐊"
                            accentColor: plugin.theme.mauve
                            textColor: plugin.theme.base
                            enabled: root.main !== null && !root.main.loading && root.main.found.length > 0
                            onClicked: root.main.play(root.main.found[0], root.main.found)
                        }
                    }
                }

                ListView {
                    id: list

                    visible: !root.onGlobe
                    anchors.fill: parent
                    anchors.margins: plugin.s(8)
                    clip: true
                    opacity: root.main && root.main.loading && root.main.tab !== "favourites" ? 0.4 : 1
                    spacing: plugin.s(2)
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.main ? root.main.shown : []
                    delegate: StationRow {
                        width: ListView.view.width
                        plugin: root.plugin
                        onPicked: root.main.play(modelData, root.main.shown)
                    }

                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                PluginText {
                    anchors.centerIn: parent
                    visible: !root.onGlobe
                    width: parent.width - plugin.s(64)
                    horizontalAlignment: Text.AlignHCenter
                    text: root.notice
                    color: plugin.theme.subtext0
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
