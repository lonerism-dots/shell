import QtQuick
import QtTest
import qs.components.motion
import qs.services

Item {
    id: root

    width: 160
    height: 160

    TestCase {
        name: "Icon"
        when: windowShown

        function load(properties) {
            const component = Qt.createComponent("Icon.qml");
            verify(component.status === Component.Ready, component.errorString());
            return createTemporaryObject(component, root, properties ?? {});
        }

        function cleanup() {
            Theme.reset();
        }

        // How far the pixel at x, y of the icon lies from the background toward
        // the icon's color, from 0 to 1.
        function share(image, scene, x, y) {
            const at = scene.icon.mapToItem(scene, x, y);
            const background = scene.background.color;
            return (image.pixel(at.x, at.y).r - background.r) / (scene.icon.iconStyle.color.r - background.r);
        }

        // The sum of the shares over the icon, and the box of the pixels at
        // least half covered.
        function ink(scene) {
            const image = grabImage(scene);
            const icon = scene.icon;
            let sum = 0;
            let left = Infinity;
            let right = -Infinity;
            let top = Infinity;
            let bottom = -Infinity;
            for (let y = 0; y < icon.height; y++) {
                for (let x = 0; x < icon.width; x++) {
                    const covered = share(image, scene, x, y);
                    sum += Math.max(0, covered);
                    if (covered >= 0.5) {
                        left = Math.min(left, x);
                        right = Math.max(right, x);
                        top = Math.min(top, y);
                        bottom = Math.max(bottom, y);
                    }
                }
            }
            return {
                sum: sum,
                width: right - left + 1,
                height: bottom - top + 1
            };
        }

        // Fills the icon and calls `sample` on every frame until it returns
        // true.
        function followFill(scene, sample) {
            let frames = 0;
            const ticked = () => frames++;
            FrameTicker.ticked.connect(ticked);
            scene.filled = true;
            let done = false;
            while (!done) {
                const seen = frames;
                tryVerify(() => frames > seen, 5000, "the fill stops before its end");
                done = sample();
            }
            FrameTicker.ticked.disconnect(ticked);
        }

        function test_size() {
            const scene = load();
            compare(scene.icon.width, scene.size);
            compare(scene.icon.height, scene.size);
            const large = ink(scene);
            scene.size = scene.size / 2;
            compare(scene.icon.width, scene.size);
            const small = ink(scene);
            verify(Math.abs(small.width - large.width / 2) <= 1 && Math.abs(small.height - large.height / 2) <= 1, `half the size draws ${small.width}×${small.height} px, the full one ${large.width}×${large.height} px`);
        }

        function test_fill() {
            const outline = ink(load()).sum;
            const full = ink(load({
                filled: true
            })).sum;
            verify(full > outline, `a filled icon covers ${full} px, an outlined one ${outline} px`);

            const scene = load();
            let between = 0;
            followFill(scene, () => {
                const covered = ink(scene).sum;
                if (covered > outline + 1 && covered < full - 1)
                    between++;
                return Math.abs(covered - full) <= 1;
            });
            verify(between > 0, "the fill jumps in one frame");
        }

        // The stand-in's ring leaves a hole around the center, which the fill
        // covers from the center out.
        function test_revealFromCenter() {
            const scene = load();
            const center = scene.size / 2;
            const nearEdge = center + scene.size / 4;
            let centerFirst = false;
            let edgeFirst = false;
            followFill(scene, () => {
                const image = grabImage(scene);
                const atCenter = share(image, scene, center, center) >= 0.5;
                const atEdge = share(image, scene, nearEdge, center) >= 0.5;
                if (atCenter && !atEdge)
                    centerFirst = true;
                if (atEdge && !atCenter)
                    edgeFirst = true;
                return atCenter && atEdge;
            });
            verify(centerFirst && !edgeFirst, "the fill does not start at the center");
        }

        // A glyph lighter than the surface takes Material Symbols' lower grade,
        // which thins the strokes.
        function test_grade() {
            const scene = load();
            const onDark = ink(scene).sum;
            Theme.surface = "#f0f0f0";
            const onLight = ink(scene).sum;
            verify(onLight > onDark, `on a light surface the icon covers ${onLight} px, on a dark one ${onDark} px`);
        }
    }
}
