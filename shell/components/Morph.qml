import QtQuick
import qs.components
import qs.components.motion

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

    // In px/s, at transformOrigin.
    readonly property point velocity: Qt.point(atX.velocity + root._origin.x * atWidth.velocity, atY.velocity + root._origin.y * atHeight.velocity)
    readonly property bool settled: root._values.every(value => value.settled)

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

    readonly property list<QtObject> _values: [atX, atY, atWidth, atHeight, red, green, blue, alpha, stretchXX, stretchXY, stretchYY]
    // The color drawn, as red, green, blue and alpha.
    readonly property var _paint: [red.value, green.value, blue.value, alpha.value]
    // The stretch matrix's xx, xy and yy.
    readonly property var _matrix: [stretchXX.value, stretchXY.value, stretchYY.value]
    readonly property var _stretchTarget: root._stretchFor(root.velocity.x, root.velocity.y, root.width, root.height)
    readonly property var _paintSpring: root.spring ?? Motion.smooth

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

    x: atX.value
    y: atY.value
    width: Math.max(0, atWidth.value)
    height: Math.max(0, atHeight.value)

    // The symmetric matrix that stretches by `along` in the direction of the
    // motion and squashes across it, keeping the area.
    function _stretchFor(speedX, speedY, width, height) {
        const speed = Math.hypot(speedX, speedY);
        const cos = speed > 0 ? speedX / speed : 1;
        const sin = speed > 0 ? speedY / speed : 0;
        const length = Math.abs(cos) * width + Math.abs(sin) * height;
        const along = length > 0 ? 1 + Math.min(speed / length * Motion.stretch[root.stretch], Motion.maxStretch) : 1;
        return [along * cos * cos + sin * sin / along, (along - 1 / along) * cos * sin, along * sin * sin + cos * cos / along];
    }

    Animatable {
        id: atX

        to: root.to.x
        spring: root.spring
    }

    Animatable {
        id: atY

        to: root.to.y
        spring: root.spring
    }

    Animatable {
        id: atWidth

        to: root.to.width
        spring: root.spring
    }

    Animatable {
        id: atHeight

        to: root.to.height
        spring: root.spring
    }

    Animatable {
        id: red

        to: root.color.r
        spring: root._paintSpring
    }

    Animatable {
        id: green

        to: root.color.g
        spring: root._paintSpring
    }

    Animatable {
        id: blue

        to: root.color.b
        spring: root._paintSpring
    }

    Animatable {
        id: alpha

        to: root.color.a
        spring: root._paintSpring
    }

    Animatable {
        id: stretchXX

        to: root._stretchTarget[0]
        spring: Motion.bouncy
    }

    Animatable {
        id: stretchXY

        to: root._stretchTarget[1]
        spring: Motion.bouncy
    }

    Animatable {
        id: stretchYY

        to: root._stretchTarget[2]
        spring: Motion.bouncy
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
