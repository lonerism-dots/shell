import QtQuick
import QtTest

Item {
    id: root

    width: 400
    height: 300

    TestCase {
        name: "Box"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Box.qml");
            verify(component.status === Component.Ready, component.errorString());
            return createTemporaryObject(component, root);
        }

        function coverage(pixel, background, fill) {
            return (pixel.r - background.r) / (fill.r - background.r);
        }

        // The first pixel on the diagonal from the box's top left corner that
        // is at least half covered.
        function crossing(scene) {
            const image = grabImage(scene);
            const box = scene.box;
            for (let step = 0; step < Math.min(box.width, box.height) / 2; step++) {
                if (coverage(image.pixel(box.x + step, box.y + step), scene.background.color, box.color) >= 0.5)
                    return step;
            }
            return -1;
        }

        // A superellipse |x|^p + |y|^p = r^p meets the diagonal at
        // r × 2^(-1/p) from its center, so r × (1 - 2^(-1/p)) from the
        // corner. A pixel is half covered when its center, half a pixel in,
        // is past that point, to within a pixel.
        function expectedCrossing(radius, power) {
            return Math.ceil(radius * (1 - Math.pow(2, -1 / power)) - 0.5);
        }

        function test_square() {
            const scene = load();
            scene.radius = 0;
            const image = grabImage(scene);
            const box = scene.box;
            compare(image.pixel(box.x, box.y), box.color, "the corner pixel");
            compare(image.pixel(box.x - 1, box.y - 1), scene.background.color, "the pixel outside the corner");
        }

        function test_corner_data() {
            return [
                {
                    tag: "power 2",
                    power: 2
                },
                {
                    tag: "power 4",
                    power: 4
                }
            ];
        }

        function test_corner(data) {
            const scene = load();
            scene.radius = 48;
            scene.power = data.power;
            const expected = expectedCrossing(48, data.power);
            const measured = crossing(scene);
            verify(Math.abs(measured - expected) <= 1, `the corner meets the diagonal at ${measured} px, expected ${expected}`);
        }

        // At half its shorter side, the corner is a quarter circle whatever
        // its power, so the end is round.
        function test_round_end() {
            const scene = load();
            scene.wide = true;
            scene.radius = 96;
            scene.power = 4;
            const radius = Math.min(scene.box.width, scene.box.height) / 2;
            const expected = expectedCrossing(radius, 2);
            const measured = crossing(scene);
            verify(Math.abs(measured - expected) <= 1, `the end meets the diagonal at ${measured} px, a round one at ${expected}`);
        }

        function test_translucent() {
            const scene = load();
            scene.box.color = Qt.rgba(1, 0, 0, 0.5);
            const color = scene.box.color;
            const background = scene.background.color;
            const pixel = grabImage(scene).pixel(scene.width / 2, scene.height / 2);
            for (const channel of ["r", "g", "b"]) {
                const expected = color[channel] * color.a + background[channel] * (1 - color.a);
                verify(Math.abs(pixel[channel] - expected) <= 1 / 255, `${channel} ${pixel[channel]}, blended ${expected}`);
            }
        }
    }
}
