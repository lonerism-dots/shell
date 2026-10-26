import QtQuick
import qs.components
import qs.components.motion
import "motion/Spring.js" as Spring

// Follows `to`, in the parent's coordinates, on `spring`, or at once without
// one, and stretches along its motion as fast as `transformOrigin` moves. Up to four Morphs right inside
// it are drawn with it as one shape and flow into each other as they near; its
// other content does not stretch.
Item {
    id: root

    property rect to
    property var spring: Motion.smooth
    property int stretch: Motion.Regular
    property int blend: Motion.Regular
    property color color
    property real radius: Appearance.corner.element
    property real power: Appearance.corner.power
    property real restDistance: Motion.restDistance

    // In px/s, at transformOrigin.
    readonly property point velocity: Qt.point(root._speed[0] + root._origin.x * root._speed[2], root._speed[1] + root._origin.y * root._speed[3])
    readonly property bool settled: !root._moving

    readonly property bool _morph: true
    readonly property bool _joinedToParent: root.parent?._morph === true
    readonly property list<Item> _joined: Array.from(root.children).filter(child => child._morph === true).slice(0, 4)

    // x, y, width and height, and their velocities.
    property var _at: [0, 0, 0, 0]
    property var _speed: [0, 0, 0, 0]
    // Without a spring, x, y, width and height at the previous frame.
    property var _previous: [0, 0, 0, 0]
    // The stretch matrix's xx, xy and yy, and their velocities.
    property var _matrix: [1, 0, 1]
    property var _matrixSpeed: [0, 0, 0]
    property bool _moving: false
    property bool _launched: false
    property bool _ready: false

    readonly property point _origin: {
        switch (root.transformOrigin) {
        case Item.TopLeft:
            return Qt.point(0, 0);
        case Item.Top:
            return Qt.point(0.5, 0);
        case Item.TopRight:
            return Qt.point(1, 0);
        case Item.Left:
            return Qt.point(0, 0.5);
        case Item.Right:
            return Qt.point(1, 0.5);
        case Item.BottomLeft:
            return Qt.point(0, 1);
        case Item.Bottom:
            return Qt.point(0.5, 1);
        case Item.BottomRight:
            return Qt.point(1, 1);
        default:
            return Qt.point(0.5, 0.5);
        }
    }

    x: root._at[0]
    y: root._at[1]
    width: Math.max(0, root._at[2])
    height: Math.max(0, root._at[3])

    function snap() {
        root._at = root._target();
        root._previous = root._at;
        root._speed = [0, 0, 0, 0];
        root._matrix = [1, 0, 1];
        root._matrixSpeed = [0, 0, 0];
        root._moving = false;
    }

    // `velocity` is the speed of x, y, width and height in px/s.
    function launch(from, velocity) {
        const speed = velocity ?? Qt.rect(0, 0, 0, 0);
        root._launched = true;
        root._at = [from.x, from.y, from.width, from.height];
        root._speed = [speed.x, speed.y, speed.width, speed.height];
        root._moving = true;
    }

    function _target() {
        return [root.to.x, root.to.y, root.to.width, root.to.height];
    }

    // The symmetric matrix that stretches by `along` in the direction of the
    // motion and squashes across it, keeping the area.
    function _stretchTarget(speedX, speedY, width, height) {
        const speed = Math.hypot(speedX, speedY);
        const cos = speed > 0 ? speedX / speed : 1;
        const sin = speed > 0 ? speedY / speed : 0;
        const length = Math.abs(cos) * width + Math.abs(sin) * height;
        const along = length > 0 ? 1 + Math.min(speed / length * Motion.stretch[root.stretch], Motion.maxStretch) : 1;
        return [along * cos * cos + sin * sin / along, (along - 1 / along) * cos * sin, along * sin * sin + cos * cos / along];
    }

    function _step(values, speeds, targets, spring, seconds) {
        const next = { values: [], speeds: [], resting: true };
        for (let i = 0; i < values.length; i++) {
            const stepped = Spring.step(values[i], speeds[i], targets[i], spring, seconds);
            if (Spring.resting(stepped.value, stepped.velocity, targets[i], spring, root.restDistance)) {
                next.values.push(targets[i]);
                next.speeds.push(0);
            } else {
                next.values.push(stepped.value);
                next.speeds.push(stepped.velocity);
                next.resting = false;
            }
        }
        return next;
    }

    // Without a spring the geometry is `to` at once, and the velocity is its
    // change since the previous frame.
    function _follow(seconds) {
        const speeds = root._at.map((value, index) => seconds > 0 ? (value - root._previous[index]) / seconds : 0);
        root._previous = root._at;
        return { values: root._at, speeds: speeds, resting: speeds.every(speed => speed === 0) };
    }

    function _advance(seconds) {
        const geometry = root.spring ? root._step(root._at, root._speed, root._target(), root.spring, seconds) : root._follow(seconds);
        root._at = geometry.values;
        root._speed = geometry.speeds;

        const velocity = root.velocity;
        const matrix = root._step(root._matrix, root._matrixSpeed, root._stretchTarget(velocity.x, velocity.y, root.width, root.height), Motion.bouncy, seconds);
        root._matrix = matrix.values;
        root._matrixSpeed = matrix.speeds;

        root._moving = !geometry.resting || !matrix.resting;
    }

    onToChanged: {
        if (!root._ready)
            return;
        if (!root.spring)
            root._at = root._target();
        root._moving = true;
    }

    property bool _joinedTicker: false

    on_MovingChanged: root._tick()

    function _tick() {
        if (root._joinedTicker === root._moving)
            return;
        root._joinedTicker = root._moving;
        if (root._joinedTicker)
            FrameTicker.join();
        else
            FrameTicker.leave();
    }

    // The order of onCompleted handlers is undefined, so a launch from the
    // owner's may come first.
    Component.onCompleted: {
        root._ready = true;
        if (!root._launched)
            root.snap();
        root._tick();
    }
    Component.onDestruction: {
        if (root._joinedTicker)
            FrameTicker.leave();
    }

    readonly property Connections _frames: Connections {
        target: FrameTicker
        enabled: root._joinedTicker

        function onTicked(seconds) {
            root._advance(seconds);
        }
    }

    // The matrix inverted, for the shader to map a point back onto the box.
    function _inverse(matrix) {
        const determinant = matrix[0] * matrix[2] - matrix[1] * matrix[1];
        return Qt.vector4d(matrix[2] / determinant, -matrix[1] / determinant, matrix[0] / determinant, 0);
    }

    readonly property real _band: Motion.blend[root.blend] * Math.min(root.width, root.height)

    function _rect(item) {
        return item === root ? Qt.rect(0, 0, root.width, root.height) : Qt.rect(item.x, item.y, item.width, item.height);
    }

    function _box(item) {
        const rect = root._rect(item);
        return Qt.vector4d(rect.x - canvas.x, rect.y - canvas.y, rect.width, rect.height);
    }

    function _form(item) {
        const rect = root._rect(item);
        return Qt.vector4d(rect.x + item._origin.x * rect.width - canvas.x, rect.y + item._origin.y * rect.height - canvas.y, item.radius, item._band);
    }

    ShaderEffect {
        id: canvas

        readonly property var _shapes: [root].concat(root._joined)
        readonly property var _bounds: {
            let left = Infinity;
            let top = Infinity;
            let right = -Infinity;
            let bottom = -Infinity;
            for (const shape of canvas._shapes) {
                const rect = root._rect(shape);
                // Room for the shape at its widest stretch, and for a blend,
                // which bulges by up to a quarter of its band.
                const room = Motion.maxStretch * Math.max(rect.width, rect.height) + shape._band / 4 + 1;
                left = Math.min(left, rect.x - room);
                top = Math.min(top, rect.y - room);
                right = Math.max(right, rect.x + rect.width + room);
                bottom = Math.max(bottom, rect.y + rect.height + room);
            }
            return Qt.rect(Math.floor(left), Math.floor(top), Math.ceil(right) - Math.floor(left), Math.ceil(bottom) - Math.floor(top));
        }

        x: canvas._bounds.x
        y: canvas._bounds.y
        width: canvas._bounds.width
        height: canvas._bounds.height
        visible: !root._joinedToParent

        readonly property vector2d size: Qt.vector2d(canvas.width, canvas.height)
        readonly property color color: root.color
        readonly property real power: root.power

        readonly property vector4d rect0: root._box(root)
        readonly property vector4d stretch0: root._inverse(root._matrix)
        readonly property vector4d origin0: root._form(root)
        readonly property vector4d rect1: root._joined.length > 0 ? root._box(root._joined[0]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d stretch1: root._joined.length > 0 ? root._inverse(root._joined[0]._matrix) : Qt.vector4d(1, 0, 1, 0)
        readonly property vector4d origin1: root._joined.length > 0 ? root._form(root._joined[0]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d rect2: root._joined.length > 1 ? root._box(root._joined[1]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d stretch2: root._joined.length > 1 ? root._inverse(root._joined[1]._matrix) : Qt.vector4d(1, 0, 1, 0)
        readonly property vector4d origin2: root._joined.length > 1 ? root._form(root._joined[1]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d rect3: root._joined.length > 2 ? root._box(root._joined[2]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d stretch3: root._joined.length > 2 ? root._inverse(root._joined[2]._matrix) : Qt.vector4d(1, 0, 1, 0)
        readonly property vector4d origin3: root._joined.length > 2 ? root._form(root._joined[2]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d rect4: root._joined.length > 3 ? root._box(root._joined[3]) : Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d stretch4: root._joined.length > 3 ? root._inverse(root._joined[3]._matrix) : Qt.vector4d(1, 0, 1, 0)
        readonly property vector4d origin4: root._joined.length > 3 ? root._form(root._joined[3]) : Qt.vector4d(0, 0, 0, 0)

        fragmentShader: Qt.resolvedUrl("../assets/shaders/morph.frag.qsb")
    }
}
