import QtQuick
import QtTest
import qs.components.motion

Item {
    id: root

    width: 600
    height: 450

    TestCase {
        name: "Morph"
        when: windowShown

        function load() {
            const component = Qt.createComponent("Morph.qml");
            verify(component.status === Component.Ready, component.errorString());
            const scene = createTemporaryObject(component, root);
            waitForRendering(scene);
            return scene;
        }

        // How far a pixel lies from the background toward the fill, on the
        // channel where the two differ most.
        function coverage(pixel, background, fill) {
            let span = 0;
            let share = 0;
            for (const channel of ["r", "g", "b"]) {
                const difference = fill[channel] - background[channel];
                if (Math.abs(difference) > Math.abs(span)) {
                    span = difference;
                    share = (pixel[channel] - background[channel]) / difference;
                }
            }
            return share;
        }

        // The pixels of row y, from x `from` to `to`, at least half covered
        // by the fill: each edge is then counted to within half a pixel.
        function filled(image, y, from, to, background, fill) {
            let count = 0;
            for (let x = from; x < to; x++) {
                if (coverage(image.pixel(x, y), background, fill) >= 0.5)
                    count++;
            }
            return count;
        }

        function eachFrame(done, action) {
            let frames = 0;
            const ticked = () => frames++;
            FrameTicker.ticked.connect(ticked);
            while (!done()) {
                const seen = frames;
                tryVerify(() => frames > seen);
                action();
            }
            FrameTicker.ticked.disconnect(ticked);
        }

        function test_travel() {
            const scene = load();
            const shape = scene.traveller;
            const background = scene.background.color;
            const row = shape.y + shape.height / 2;
            const start = grabImage(scene).pixel(shape.x + shape.width / 2, row);
            let farthest = shape.x;
            let fastest = 0;
            let widest = 0;
            let between = 0;
            shape.xChanged.connect(() => farthest = Math.max(farthest, shape.x));
            shape.velocityChanged.connect(() => fastest = Math.max(fastest, Math.abs(shape.velocity.x)));

            scene.play();
            const end = shape.color;
            eachFrame(() => shape.settled, () => {
                const image = grabImage(scene);
                const center = image.pixel(Math.round(shape.x + shape.width / 2), row);
                widest = Math.max(widest, filled(image, row, 0, scene.width, background, center));
                if (!Qt.colorEqual(center, start) && !Qt.colorEqual(center, end))
                    between++;
            });

            const asked = 1 + Math.min(fastest / shape.width * Motion.stretch[shape.stretch], Motion.maxStretch);
            verify(farthest <= shape.to.x, `passes its target: reaches ${farthest}, target ${shape.to.x}`);
            verify(widest > shape.width + 1, `does not stretch: widest ${widest} px, width ${shape.width}`);
            verify(widest <= asked * shape.width + 1, `stretches past what its speed asks: widest ${widest} px, asked ${asked * shape.width}`);
            verify(between > 0, "jumps from one color to the other in one frame");
        }

        function test_springless() {
            const scene = load();
            const shape = scene.follower;
            const lead = scene.lead;
            const background = scene.background.color;
            const row = shape.y + shape.height / 2;
            let stray = 0;
            let widest = 0;
            shape.xChanged.connect(() => stray = Math.max(stray, Math.abs(shape.x - lead.value)));

            scene.play();
            eachFrame(() => lead.settled, () => {
                const image = grabImage(scene);
                widest = Math.max(widest, filled(image, row, 0, scene.width, background, shape.color));
            });

            compare(stray, 0, "strays from its value");
            verify(widest > shape.width + 1, `does not stretch: widest ${widest} px, width ${shape.width}`);
        }

        // Square and without blend, the shape growing from the bar's edge
        // fills exactly its rectangle in every frame.
        function test_growth() {
            const scene = load();
            const shape = scene.grower;
            const background = scene.background.color;
            const fill = scene.bar.color;
            const top = scene.bar.y + shape.y;
            const left = scene.bar.x + shape.x;
            const center = left + shape.width / 2;
            // Clear of the bar's other shapes and of the shapes below it.
            const from = left - shape.width;
            const to = left + 2 * shape.width;
            const bottom = scene.traveller.y;
            scene.step = Motion.None;
            shape.radius = 0;

            scene.play();
            eachFrame(() => shape.settled, () => {
                const image = grabImage(scene);
                let rows = 0;
                for (let y = top; y < bottom; y++) {
                    if (coverage(image.pixel(center, y), background, fill) < 0.5)
                        continue;
                    rows++;
                    const width = filled(image, y, from, to, background, fill);
                    verify(Math.abs(width - shape.width) <= 1, `stretches across: ${width} px wide at y ${y}, width ${shape.width}`);
                }
                verify(Math.abs(rows - shape.height) <= 1, `stretches along: ${rows} px tall, height ${shape.height}`);
            });
        }

        // A joined shape is drawn with the bar as one shape, so blend fills the
        // corners where the two meet.
        function test_joined() {
            const scene = load();
            const shape = scene.grower;
            const background = scene.background.color;
            const fill = scene.bar.color;
            const row = scene.bar.y + scene.bar.height + 2;
            scene.play();
            tryVerify(() => shape.settled);

            scene.step = Motion.None;
            const apart = filled(grabImage(scene), row, 0, scene.width, background, fill);
            scene.step = Motion.Regular;
            const joined = filled(grabImage(scene), row, 0, scene.width, background, fill);

            verify(joined > apart, `blend fills no corner: ${joined} px with it, ${apart} px without`);
        }
    }
}
