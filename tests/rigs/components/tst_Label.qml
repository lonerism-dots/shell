import QtQuick
import QtTest
import qs.services

Item {
    id: root

    width: 640
    height: 200

    TestCase {
        name: "Label"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Label.qml");
            verify(component.status === Component.Ready, component.errorString());
            return createTemporaryObject(component, root);
        }

        function cleanup() {
            Config.reset();
        }

        // The pixels the label covers, as the sum of how far each lies from
        // the background toward its color.
        function ink(scene, label) {
            const image = grabImage(scene);
            const background = scene.background.color;
            const at = label.mapToItem(scene, 0, 0);
            let sum = 0;
            for (let y = 0; y < label.height; y++) {
                for (let x = 0; x < label.width; x++)
                    sum += Math.max(0, (image.pixel(at.x + x, at.y + y).r - background.r) / (label.color.r - background.r));
            }
            return sum;
        }

        function test_scale() {
            const scene = load();
            const label = scene.label(1, 1);
            const single = label.implicitHeight;
            Config.set("appearance.scale", 2);
            verify(Math.abs(label.implicitHeight - 2 * single) <= 1, `at scale 2, ${label.implicitHeight} px tall, at 1 ${single} px`);
        }

        // One label in one place, as a label elsewhere covers other pixels
        // at the same weight.
        function test_weight() {
            const scene = load();
            const label = scene.label(1, 1);
            label.textStyle.weight = scene.weights[0];
            const light = ink(scene, label);
            label.textStyle.weight = scene.weights[2];
            const heavy = ink(scene, label);
            verify(heavy > light, `heavy covers ${heavy} px, light ${light} px`);
        }

        // A family the user did not name is the application's, at every
        // weight.
        function test_family() {
            const scene = load();
            const families = [0, 1, 2].map(weight => scene.label(1, weight).fontInfo.family);
            verify(families.every(family => family === families[0]), `the weights draw in ${families.join(", ")}`);
        }

        // As rich text, the markup would draw one bold letter.
        function test_plain() {
            const scene = load();
            const label = scene.label(1, 1);
            scene.text = "a";
            const letter = label.implicitWidth;
            scene.text = "<b>a</b>";
            verify(label.implicitWidth > 2 * letter, `"<b>a</b>" is ${label.implicitWidth} px wide, "a" ${letter} px`);
        }
    }
}
