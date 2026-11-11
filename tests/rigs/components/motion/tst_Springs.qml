import QtQuick
import QtTest
import qs.components.motion

Item {
    id: root

    width: 600
    height: 310

    TestCase {
        name: "Springs"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Springs.qml");
            verify(component.status === Component.Ready, component.errorString());
            return createTemporaryObject(component, root);
        }

        function run(scene) {
            const peaks = {};
            let longest = 0;
            const ticked = seconds => longest = Math.max(longest, seconds);
            FrameTicker.ticked.connect(ticked);
            for (const name of scene.springs) {
                const motion = scene.motion(name);
                peaks[name] = 0;
                motion.valueChanged.connect(() => peaks[name] = Math.max(peaks[name], motion.value));
            }
            scene.play();
            tryVerify(() => scene.springs.every(name => scene.motion(name).settled));
            FrameTicker.ticked.disconnect(ticked);
            return {
                peaks: peaks,
                longest: longest
            };
        }

        function test_overshoot() {
            const scene = load();
            const result = run(scene);
            for (const name of scene.springs) {
                const spring = Motion[name];
                const ratio = 1 - spring.bounce;
                const frequency = 2 * Math.PI / spring.duration;
                const expected = ratio < 1 ? Math.exp(-Math.PI * ratio / Math.sqrt(1 - ratio * ratio)) : 0;
                // At the peak the velocity is 0 and the acceleration
                // frequency² × overshoot, so a frame that misses it by up to
                // half its length samples, to second order, at most this much
                // lower.
                const miss = 0.5 * frequency * frequency * expected * Math.pow(result.longest / 2, 2);
                const overshoot = result.peaks[name] - 1;
                verify(overshoot <= expected && overshoot >= expected - miss, `${name}: overshoot ${overshoot}, expected ${expected} less at most ${miss}`);
            }
        }

        function test_rest() {
            const scene = load();
            run(scene);
            for (const name of scene.springs) {
                compare(scene.motion(name).value, 1, `${name}: value at rest`);
                compare(scene.motion(name).velocity, 0, `${name}: velocity at rest`);
            }
        }
    }
}
