import qs.services
import LonerismTest

RunnerTestCase {
    name: "Config"

    function test_defaultsAndOverrides() {
        compare(Config.defaults.bar.workspacesShown, 5);
        compare(Config.value("bar.workspacesShown"), 7);
        compare(Config.value("bar.workspacesTotal"), 10);
    }

    function test_wildcardDefaultsAndOverrides() {
        compare(Array.from(Config.value("extension.theme.other-theme.addedTemplates")), ["common.conf.tpl"]);
        compare(Array.from(Config.value("extension.theme.test-theme.addedTemplates")), []);
        compare(Array.from(Config.value("extension.theme.test-theme.disabledScripts")), ["common.sh"]);
        compare(Array.from(Config.value("extension.theme.test-theme.disabledTemplates")), []);
    }
}
