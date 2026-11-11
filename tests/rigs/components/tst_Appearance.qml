import QtQuick
import QtTest
import qs.components
import qs.services

Item {
    id: root

    width: 480
    height: 320

    TestCase {
        name: "Appearance"
        when: windowShown

        function cleanup() {
            Config.reset();
            Compositor.reset();
            Reporter.reset();
        }

        function lengths() {
            return {
                small: Appearance.spacing.small,
                regular: Appearance.spacing.regular,
                large: Appearance.spacing.large,
                larger: Appearance.spacing.larger,
                smallType: Appearance.type.size.small,
                regularType: Appearance.type.size.regular,
                largeType: Appearance.type.size.large
            };
        }

        function test_scene() {
            const component = Qt.createComponent("Appearance.qml");
            verify(component.status === Component.Ready, component.errorString());
        }

        function test_scale_data() {
            return [
                {
                    tag: "0.75",
                    scale: 0.75
                },
                {
                    tag: "1.5",
                    scale: 1.5
                },
                {
                    tag: "2",
                    scale: 2
                }
            ];
        }

        // Every length is its length at scale 1 times the scale, rounded to
        // whole pixels.
        function test_scale(data) {
            const single = lengths();
            Config.set("appearance.scale", data.scale);
            compare(Appearance.scale, data.scale);
            const scaled = lengths();
            for (const name in single)
                compare(scaled[name], Math.round(single[name] * data.scale), name);
        }

        function test_element_data() {
            return [
                {
                    tag: "auto",
                    corners: "auto",
                    radius: 20,
                    expected: Math.round(20 * Appearance.corner.elementShare)
                },
                {
                    tag: "auto, radius unknown",
                    corners: "auto",
                    radius: -1,
                    expected: Math.round(Appearance.corner.assumedRadius * Appearance.corner.elementShare)
                },
                {
                    tag: "a number",
                    corners: 8.4,
                    radius: 20,
                    expected: 8
                }
            ];
        }

        function test_element(data) {
            Compositor.windowRadius = data.radius;
            Config.set("appearance.elementCorners", data.corners);
            compare(Appearance.corner.element, data.expected);
        }

        // Round corners end every box round, however long its sides.
        function test_round() {
            Config.set("appearance.elementCorners", "round");
            const box = createTemporaryQmlObject("import qs.components; Box { width: 4000; height: 3000 }", root);
            compare(box.exponent, 2);
            verify(box.radius >= Math.min(box.width, box.height) / 2, `radius ${box.radius}`);
        }

        function test_power_data() {
            return [
                {
                    tag: "known",
                    power: 3,
                    expected: 3
                },
                {
                    tag: "unknown",
                    power: -1,
                    expected: Appearance.corner.assumedPower
                }
            ];
        }

        function test_power(data) {
            Compositor.windowRoundingPower = data.power;
            compare(Appearance.corner.power, data.expected);
        }

        function test_missing_font() {
            Config.set("appearance.font", "No Such Font");
            const report = Reporter.reports.find(report => report.kind === "missingTextFont");
            verify(report !== undefined, "no report of the missing font");
            compare(report.values.family, "No Such Font");
        }
    }
}
