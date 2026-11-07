import QtQuick
import QtTest

Item {
    id: root

    width: 400
    height: 300

    TestCase {
        name: "Blur"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Blur.qml");
            verify(component.status === Component.Ready, component.errorString());
            const scene = createTemporaryObject(component, root);
            waitForRendering(scene);
            return scene;
        }

        // The spread of red along the row through the circle's center, inside
        // the circle: the stripes' contrast under it.
        function contrast(scene) {
            const image = grabImage(scene);
            const circle = scene.circle;
            const y = circle.y + circle.height / 2;
            let lowest = 1;
            let highest = 0;
            for (let x = circle.x + circle.width / 4; x < circle.x + circle.width * 3 / 4; x++) {
                const red = image.pixel(x, y).r;
                lowest = Math.min(lowest, red);
                highest = Math.max(highest, red);
            }
            return highest - lowest;
        }

        function test_shown() {
            const scene = load();
            const sharp = contrast(scene);
            scene.blur.shown = true;
            tryVerify(() => scene.blur.progress === 1);
            const blurred = contrast(scene);
            verify(blurred < sharp, `does not blur: contrast ${blurred} under the circle, ${sharp} without the blur`);
        }

        // At zero progress, an effect renders the same as no effect at all.
        // Only the stripes are compared: the label above them, drawn again
        // with the same text, does not come out pixel for pixel the same.
        function test_hidden() {
            const scene = load();
            const before = grabImage(scene.stripes);
            scene.blur.shown = true;
            tryVerify(() => scene.blur.progress === 1);
            scene.blur.shown = false;
            tryVerify(() => scene.blur.progress === 0);
            verify(!scene.blur.visible, "stays visible once hidden");
            verify(grabImage(scene.stripes).equals(before), "draws once hidden");
        }
    }
}
