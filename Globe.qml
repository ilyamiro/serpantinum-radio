import QtQuick
import qs.sdk
import "World.js" as World

Item {
    id: root

    property var plugin: null
    property string picked: ""
    property bool shown: false

    readonly property real radius: Math.min(width, height) / 2 - plugin.s(10)
    readonly property bool turning: drag.active
    readonly property string aimed: turning ? crossed : picked
    readonly property var places: World.countries.map(country => ({
        "code": country.code,
        "at": country.at,
        "point": toPoint(country.at[0], country.at[1]),
        "dot": country.rings.length === 0,
        "rings": country.rings.map(outline),
        "detail": country.detail,
        "outlines": null
    }))

    property real zoom: 1
    property real magnified: zoom
    readonly property real reach: radius * magnified
    readonly property bool near: magnified > 1.5
    property real longitude: 10
    property real latitude: 25
    property point grabbed: Qt.point(0, 0)
    property double moved: 0
    property string crossed: ""

    signal chosen(string code)

    function toPoint(east, north) {
        const a = east * Math.PI / 180;
        const b = north * Math.PI / 180;
        return [Math.cos(b) * Math.cos(a), Math.cos(b) * Math.sin(a), Math.sin(b)];
    }

    function dot(a, b) {
        return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    }

    function outline(ring) {
        const points = [];
        const radians = Math.PI / 180;
        let sumX = 0;
        let sumY = 0;
        let sumZ = 0;
        for (let i = 0; i < ring.length; i += 2) {
            const east = ring[i] * radians;
            const north = ring[i + 1] * radians;
            const x = Math.cos(north) * Math.cos(east);
            const y = Math.cos(north) * Math.sin(east);
            const z = Math.sin(north);
            points.push(x, y, z);
            sumX += x;
            sumY += y;
            sumZ += z;
        }
        const length = Math.sqrt(sumX * sumX + sumY * sumY + sumZ * sumZ);
        const centre = [sumX / length, sumY / length, sumZ / length];
        let least = 1;
        for (let i = 0; i < points.length; i += 3) least = Math.min(least, points[i] * centre[0] + points[i + 1] * centre[1] + points[i + 2] * centre[2]);
        return { "ring": ring, "points": points, "centre": centre, "spread": Math.acos(Math.max(-1, least)) };
    }

    function outlines(place) {
        if (!near) return place.rings;
        if (!place.outlines) place.outlines = place.detail.map(outline);
        return place.outlines;
    }

    function within(shape, direction, angle) {
        return Math.acos(Math.max(-1, Math.min(1, dot(shape.centre, direction)))) < shape.spread + angle;
    }

    function wrap(degrees) {
        return ((degrees + 180) % 360 + 360) % 360 - 180;
    }

    function inside(ring, east, north) {
        let result = false;
        for (let i = 0, j = ring.length - 2; i < ring.length; j = i, i += 2) {
            if (ring[i + 1] > north !== ring[j + 1] > north && east < (ring[j] - ring[i]) * (north - ring[i + 1]) / (ring[j + 1] - ring[i + 1]) + ring[i]) result = !result;
        }
        return result;
    }

    function countryAt(east, north) {
        const x = wrap(east);
        const here = toPoint(x, north);
        let nearest = "";
        let closest = -1;
        for (const place of places) {
            const closeness = dot(place.point, here);
            if (place.dot && closeness > 0.9998) return place.code;
            if (closeness > closest) {
                closest = closeness;
                nearest = place.code;
            }
        }
        for (let i = places.length - 1; i >= 0; i--) {
            if (outlines(places[i]).some(shape => within(shape, here, 0.01) && (inside(shape.ring, x, north) || inside(shape.ring, x + 360, north)))) return places[i].code;
        }
        return nearest;
    }

    function choose(code) {
        face(code);
        chosen(code);
    }

    function face(code) {
        const place = places.find(one => one.code === code);
        if (!place) return;
        travel.stop();
        eastward.to = longitude + wrap(place.at[0] - longitude);
        northward.to = Math.max(-75, Math.min(75, place.at[1]));
        travel.start();
    }

    function place(x, y) {
        const right = (x - width / 2) / reach;
        const up = (height / 2 - y) / reach;
        const front = Math.sqrt(1 - right * right - up * up);
        const tilt = latitude * Math.PI / 180;
        const north = Math.asin(up * Math.cos(tilt) + front * Math.sin(tilt));
        const east = Math.atan2(right, front * Math.cos(tilt) - up * Math.sin(tilt));
        return [longitude + east * 180 / Math.PI, north * 180 / Math.PI];
    }

    onShownChanged: {
        if (!shown) return;
        const place = places.find(one => one.code === picked);
        travel.stop();
        eastward.to = place ? place.at[0] : 10;
        northward.to = place ? Math.max(-75, Math.min(75, place.at[1])) : 25;
        zoom = 1;
        longitude = eastward.to - 90;
        latitude = 0;
        travel.start();
    }
    onLongitudeChanged: canvas.requestPaint()
    onLatitudeChanged: canvas.requestPaint()
    onAimedChanged: canvas.requestPaint()
    onMagnifiedChanged: canvas.requestPaint()

    Behavior on magnified {
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: travel

        NumberAnimation { id: eastward; target: root; property: "longitude"; duration: 900; easing.type: Easing.OutExpo }
        NumberAnimation { id: northward; target: root; property: "latitude"; duration: 900; easing.type: Easing.OutExpo }
    }

    Connections {
        target: root.plugin.theme

        function onSurface1Changed() {
            canvas.requestPaint();
        }

        function onMauveChanged() {
            canvas.requestPaint();
        }
    }

    Canvas {
        id: canvas

        anchors.fill: parent

        onPaint: {
            if (root.turning) root.crossed = root.countryAt(root.longitude, root.latitude);
            const ctx = getContext("2d");
            const middle = width / 2;
            const centre = height / 2;
            const corner = Math.min(root.plugin.theme.borderRadius, centre);
            const reach = root.reach;
            const a = root.longitude * Math.PI / 180;
            const b = root.latitude * Math.PI / 180;
            const right = [-Math.sin(a), Math.cos(a), 0];
            const up = [-Math.sin(b) * Math.cos(a), -Math.sin(b) * Math.sin(a), Math.cos(b)];
            const front = [Math.cos(b) * Math.cos(a), Math.cos(b) * Math.sin(a), Math.sin(b)];
            const along = root.dot;
            const view = Math.asin(Math.min(1, Math.hypot(middle, centre) / reach));
            const land = root.plugin.theme.overlay0;
            const accent = root.plugin.theme.mauve;
            const border = root.plugin.theme.surface1;
            const [rightX, rightY] = right;
            const [upX, upY, upZ] = up;
            const [frontX, frontY, frontZ] = front;

            ctx.reset();
            ctx.beginPath();
            ctx.moveTo(0, height);
            ctx.arc(corner, corner, corner, Math.PI, Math.PI * 1.5);
            ctx.arc(width - corner, corner, corner, Math.PI * 1.5, Math.PI * 2);
            ctx.lineTo(width, height);
            ctx.closePath();
            ctx.clip();
            ctx.beginPath();
            ctx.arc(middle, centre, reach, 0, Math.PI * 2);
            ctx.fillStyle = border;
            ctx.fill();
            ctx.clip();
            ctx.lineWidth = 1;

            for (const place of root.places) {
                ctx.fillStyle = place.code === root.aimed ? accent : land;
                ctx.strokeStyle = place.code === root.aimed ? accent : border;
                for (const shape of root.outlines(place)) {
                    if (!root.within(shape, front, view)) continue;
                    ctx.beginPath();
                    const points = shape.points;
                    const count = points.length;
                    let lastX = -1000;
                    let lastY = -1000;
                    for (let i = 0; i < count; i += 3) {
                        const pointX = points[i];
                        const pointY = points[i + 1];
                        const pointZ = points[i + 2];
                        let x = pointX * rightX + pointY * rightY;
                        let y = pointX * upX + pointY * upY + pointZ * upZ;
                        if (pointX * frontX + pointY * frontY + pointZ * frontZ < 0) {
                            const length = Math.sqrt(x * x + y * y) || 1;
                            x /= length;
                            y /= length;
                        }
                        x = middle + x * reach;
                        y = centre - y * reach;
                        const stepX = x - lastX;
                        const stepY = y - lastY;
                        if (stepX * stepX + stepY * stepY < 0.25) continue;
                        ctx.lineTo(x, y);
                        lastX = x;
                        lastY = y;
                    }
                    ctx.closePath();
                    ctx.fill();
                    ctx.stroke();
                }
                if (place.dot && along(place.point, front) > 0) {
                    ctx.beginPath();
                    ctx.arc(middle + along(place.point, right) * reach, centre - along(place.point, up) * reach, (place.code === root.aimed ? 4 : 1.2) * Math.sqrt(root.magnified), 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        visible: root.turning
        width: root.plugin.s(6)
        height: width
        radius: width / 2
        color: root.plugin.theme.text
    }

    DragHandler {
        id: drag

        target: null
        onActiveChanged: {
            travel.stop();
            if (active) {
                root.grabbed = Qt.point(root.longitude, root.latitude);
                root.crossed = root.countryAt(root.longitude, root.latitude);
                return;
            }
            const push = Date.now() - root.moved > 60 ? 0 : 0.2 * 180 / Math.PI / root.reach;
            root.choose(root.countryAt(root.longitude - centroid.velocity.x * push, Math.max(-75, Math.min(75, root.latitude + centroid.velocity.y * push))));
        }
        onActiveTranslationChanged: {
            if (!active) return;
            root.moved = Date.now();
            root.longitude = root.grabbed.x - activeTranslation.x / root.reach * 180 / Math.PI;
            root.latitude = Math.max(-75, Math.min(75, root.grabbed.y + activeTranslation.y / root.reach * 180 / Math.PI));
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.zoom = Math.max(1, Math.min(6, root.zoom * Math.pow(1.2, event.angleDelta.y / 120)))
    }

    TapHandler {
        onTapped: event => {
            const x = event.position.x - root.width / 2;
            const y = event.position.y - root.height / 2;
            if (x * x + y * y < root.reach * root.reach) root.choose(root.countryAt(...root.place(event.position.x, event.position.y)));
        }
    }

    HoverHandler {
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    }
}
