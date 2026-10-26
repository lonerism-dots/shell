import QtQuick
import qs.components
import qs.components.motion
import "motion/Spring.js" as Spring

// Follows `to` on `spring`, or at once without one, and stretches with the
// speed of `transformOrigin`. Up to eleven Morphs inside it draw as one shape.
Item {
    id: root

    property rect to
    property var spring: Motion.smooth
    property int stretch: Motion.Regular
    property int blend: Motion.Regular
    property color color: root.parent?._morph === true ? root.parent.color : "transparent"
    property real radius: Appearance.corner.element
    property real power: Appearance.corner.power
    property real restDistance: Motion.restDistance

    // In px/s, at transformOrigin.
    readonly property point velocity: Qt.point(root._speed[0] + root._origin.x * root._speed[2], root._speed[1] + root._origin.y * root._speed[3])
    readonly property bool settled: !root._moving

    readonly property bool _morph: true
    readonly property bool _joinedToParent: root.parent?._joined?.includes(root) ?? false
    // Drawn by z, as items are; a Repeater stacks its items without telling
    // `children`, so their order there can be out of date.
    readonly property list<Item> _joined: Array.from(root.children)
        .map((child, index) => ({ child: child, index: index }))
        .filter(entry => entry.child._morph === true && entry.child.visible)
        .sort((a, b) => a.child.z - b.child.z || a.index - b.index)
        .map(entry => entry.child)
        .slice(0, 11)

    // x, y, width and height, and their velocities.
    property var _at: [0, 0, 0, 0]
    property var _speed: [0, 0, 0, 0]
    // Without a spring, x, y, width and height at the previous frame.
    property var _previous: [0, 0, 0, 0]
    // The color drawn, as red, green, blue and alpha, and their velocities.
    property var _paint: [0, 0, 0, 0]
    property var _paintSpeed: [0, 0, 0, 0]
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
        root._paint = root._paintTarget();
        root._paintSpeed = [0, 0, 0, 0];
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

    function _paintTarget() {
        return [root.color.r, root.color.g, root.color.b, root.color.a];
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

    // The velocity is the change since the previous frame.
    function _follow(seconds) {
        const speeds = root._at.map((value, index) => seconds > 0 ? (value - root._previous[index]) / seconds : 0);
        root._previous = root._at;
        return { values: root._at, speeds: speeds, resting: speeds.every(speed => speed === 0) };
    }

    function _advance(seconds) {
        const geometry = root.spring ? root._step(root._at, root._speed, root._target(), root.spring, seconds) : root._follow(seconds);
        root._at = geometry.values;
        root._speed = geometry.speeds;

        const paint = root._step(root._paint, root._paintSpeed, root._paintTarget(), root.spring ?? Motion.smooth, seconds);
        root._paint = paint.values;
        root._paintSpeed = paint.speeds;

        const velocity = root.velocity;
        const matrix = root._step(root._matrix, root._matrixSpeed, root._stretchTarget(velocity.x, velocity.y, root.width, root.height), Motion.bouncy, seconds);
        root._matrix = matrix.values;
        root._matrixSpeed = matrix.speeds;

        root._moving = !geometry.resting || !paint.resting || !matrix.resting;
    }

    onToChanged: {
        if (!root._ready)
            return;
        if (!root.spring)
            root._at = root._target();
        root._moving = true;
    }

    onColorChanged: {
        if (root._ready)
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

    readonly property real _band: Motion.blend[root.blend] * Math.min(root.width, root.height)

    function _rect(item) {
        return item === root ? Qt.rect(0, 0, root.width, root.height) : Qt.rect(item.x, item.y, item.width, item.height);
    }

    // By row: rect; inverted stretch; origin, radius and blend band; color,
    // premultiplied.
    function _pack(item) {
        if (!item)
            return Qt.matrix4x4(0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        // The canvas takes the root's opacity itself.
        const alpha = item._paint[3] * (item === root ? 1 : item.opacity);
        const rect = root._rect(item);
        const matrix = item._matrix;
        const determinant = matrix[0] * matrix[2] - matrix[1] * matrix[1];
        return Qt.matrix4x4(
            rect.x - canvas.x, rect.y - canvas.y, rect.width, rect.height,
            matrix[2] / determinant, -matrix[1] / determinant, matrix[0] / determinant, 0,
            rect.x + item._origin.x * rect.width - canvas.x, rect.y + item._origin.y * rect.height - canvas.y, item.radius, item._band,
            item._paint[0] * alpha, item._paint[1] * alpha, item._paint[2] * alpha, alpha);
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
        readonly property real power: root.power
        readonly property matrix4x4 shape0: root._pack(canvas._shapes[0])
        readonly property matrix4x4 shape1: root._pack(canvas._shapes[1])
        readonly property matrix4x4 shape2: root._pack(canvas._shapes[2])
        readonly property matrix4x4 shape3: root._pack(canvas._shapes[3])
        readonly property matrix4x4 shape4: root._pack(canvas._shapes[4])
        readonly property matrix4x4 shape5: root._pack(canvas._shapes[5])
        readonly property matrix4x4 shape6: root._pack(canvas._shapes[6])
        readonly property matrix4x4 shape7: root._pack(canvas._shapes[7])
        readonly property matrix4x4 shape8: root._pack(canvas._shapes[8])
        readonly property matrix4x4 shape9: root._pack(canvas._shapes[9])
        readonly property matrix4x4 shape10: root._pack(canvas._shapes[10])
        readonly property matrix4x4 shape11: root._pack(canvas._shapes[11])

        fragmentShader: Qt.resolvedUrl("../assets/shaders/morph.frag.qsb")
    }
}
