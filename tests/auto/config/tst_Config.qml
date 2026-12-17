import qs.services
import LonerismTest

RunnerTestCase {
    name: "Config"

    function test_defaultsAndOverrides() {
        compare(Config.defaults.bar.workspacesShown, 5);
        compare(Config.value("bar.workspacesShown"), 7);
        compare(Config.value("bar.workspacesTotal"), 10);
    }
}
