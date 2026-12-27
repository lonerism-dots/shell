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

    function test_paths() {
        compare(Paths.absoluteFilePath("/a/b"), "/a/b");
        compare(Paths.absoluteFilePath("~/a"), Paths.home + "/a");
        compare(Paths.absoluteFilePath("a/~/b"), Paths.appConfig + "/a/~/b");
        compare(Paths.absoluteFilePath("a"), Paths.appConfig + "/a");
        compare(Paths.absoluteFilePath("$HOME/a"), Paths.home + "/a");
        compare(Paths.absoluteFilePath("${XDG_DATA_HOME}/a"), Paths.data + "/a");
        compare(Paths.absoluteFilePath("/a/$LANG.svg"), "/a/C.UTF-8.svg");
        compare(Paths.absoluteFilePath("$LONERISM_UNSET/a"), Paths.appConfig + "/$LONERISM_UNSET/a");
    }
}
