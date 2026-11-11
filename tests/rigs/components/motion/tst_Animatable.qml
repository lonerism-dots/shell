import QtQuick
import QtTest
import qs.components.motion

Item {
    id: root

    width: 600
    height: 120

    TestCase {
        name: "Animatable"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Animatable.qml");
            verify(component.status === Component.Ready, component.errorString());
            return createTemporaryObject(component, root);
        }

        function highest(motion) {
            const seen = {
                value: motion.value
            };
            motion.valueChanged.connect(() => seen.value = Math.max(seen.value, motion.value));
            return seen;
        }

        // Turning back, it keeps its speed, so it goes on a little before it
        // comes back instead of starting over from rest.
        function test_reversal() {
            const scene = load();
            const motion = scene.motion;
            scene.play();
            tryVerify(() => motion.value >= 0.5);
            const turned = motion.value;
            verify(motion.velocity > 0, `velocity ${motion.velocity} when it turns`);
            const seen = highest(motion);
            scene.play();
            tryVerify(() => motion.settled);
            verify(seen.value > turned, `turned at ${turned} and went no further`);
            compare(motion.value, 0);
        }

        function test_snap() {
            const scene = load();
            const motion = scene.motion;
            scene.play();
            tryVerify(() => motion.value > 0);
            motion.snap();
            compare(motion.value, 1);
            compare(motion.velocity, 0);
            verify(motion.settled);
        }

        function test_launch() {
            const scene = load();
            const motion = scene.motion;
            const seen = highest(motion);
            motion.launch(0.5, 4);
            compare(motion.value, 0.5);
            tryVerify(() => motion.settled);
            verify(seen.value > 0.5, `launched up from 0.5, it reached only ${seen.value}`);
            compare(motion.value, 0);
        }

        function test_springless() {
            const scene = load();
            const motion = scene.motion;
            scene.spring = "none";
            scene.play();
            compare(motion.value, 1);
        }
    }
}
