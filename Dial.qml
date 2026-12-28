import QtQuick
import qs as Shell
import qs.reusables

Item {
    id: root

    property var plugin: null
    property int count: 0
    property int current: -1
    property bool playing: false
    property bool connecting: false
    property bool shown: false

    readonly property int stride: 6
    readonly property real gap: plugin.s(7)
    readonly property int half: Math.ceil(width / gap / 2) + 1
    readonly property int aimed: Math.max(0, Math.min(count - 1, Math.round(offset / stride)))
    readonly property bool turning: drag.active
    readonly property var levels: Shell.Spectrum.barLevels

    property real offset: Math.max(0, current) * stride
    property real grabbed: 0
    property real ripple: 0

    signal tuned(int index)

    function settle() {
        offset = Qt.binding(() => Math.max(0, current) * stride);
    }

    function level(distance) {
        if (connecting) return 0.16 * Math.pow(Math.max(0, Math.cos(distance * 0.3 - ripple)), 3) * Math.exp(-distance / 16);
        if (!playing || turning) return 0;
        const band = Math.min(levels.length - 2, Math.round(distance * 1.5) + 1);
        return (levels[band - 1] + levels[band] * 2 + levels[band + 1]) / 4;
    }

    Behavior on offset {
        enabled: !root.turning
        NumberAnimation { duration: 600; easing.type: Easing.OutExpo }
    }

    NumberAnimation on ripple {
        running: root.connecting && root.shown
        from: 0
        to: Math.PI * 2
        duration: 1800
        loops: Animation.Infinite
    }

    SubscriptionGate {
        target: Shell.Spectrum
        wanted: root.playing && root.shown
    }

    Repeater {
        model: root.half * 2 + 1

        Rectangle {
            required property int index
            readonly property int tick: Math.round(root.offset) + index - root.half
            readonly property real distance: Math.abs(tick - root.offset)
            readonly property bool stop: tick >= 0 && tick % root.stride === 0 && tick / root.stride < root.count
            readonly property real level: root.level(Math.round(distance))

            x: root.width / 2 + (tick - root.offset) * root.gap - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: root.plugin.s(3)
            height: Math.min(root.height, root.plugin.s(stop ? 16 : 7) + root.plugin.s(14) * Math.exp(-distance * distance / 10) + root.height * 0.6 * level)
            radius: width / 2
            color: Qt.tint(stop ? root.plugin.theme.subtext0 : root.plugin.theme.surface2, Qt.alpha(root.plugin.theme.mauve, root.playing ? Math.min(0.9, level * 2) : 0))
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.plugin.s(4)
        height: root.height
        radius: width / 2
        color: root.plugin.theme.text
    }

    DragHandler {
        id: drag

        target: null
        yAxis.enabled: false
        enabled: root.count > 0
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onActiveChanged: {
            if (active) {
                root.grabbed = root.offset;
                return;
            }
            const picked = root.aimed;
            root.settle();
            if (picked !== root.current) root.tuned(picked);
        }
        onActiveTranslationChanged: {
            if (active) root.offset = Math.max(0, Math.min((root.count - 1) * root.stride, root.grabbed - activeTranslation.x / root.gap));
        }
    }

    HoverHandler {
        cursorShape: Qt.OpenHandCursor
    }
}
