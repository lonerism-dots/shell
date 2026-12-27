import Quickshell
import qs.services
import LonerismTest

RunnerTestCase {
    name: "Extensions"

    readonly property string _directory: Paths.appData + "/extensions"
    readonly property string _theme: _directory + "/alternate"
    readonly property string _log: Paths.state + "/extension-test.log"

    function _write(path, text) {
        const result = Files.write(path, text);
        verify(result.ok, result.reason);
    }

    function _register(enabled) {
        _write(_directory + "/extensions.toml", `[test-theme]\ntype = "theme"\nenabled = ${enabled}\npath = "alternate"\nsource = "https://example.org/theme.git"\n[future]\ntype = "command-palette"\nenabled = true\n[undecided]\ntype = "theme"\npath = "alternate"\n`);
    }

    function _configure(settings = "") {
        _write(Paths.appConfig + "/config.toml", `[appearance]\ntheme = "test-theme"\n${settings}`);
    }

    // The config and the registry are watched apart, so their changes can
    // arrive in either order.
    function _awaitAddedScripts(count) {
        tryVerify(() => Config.value("extension.theme.test-theme.addedScripts").length === count);
    }

    function test_registryAndThemeLifecycle() {
        compare(Object.keys(Extensions.entries).length, 0);
        _register(false);
        _write(_directory + "/future/manifest.toml", 'id = "future"\ntype = "command-palette"\nname = "Future"\nauthor = "Author"\nschemaVersion = 1\n');
        _write(_theme + "/manifest.toml", 'id = "test-theme"\ntype = "theme"\nname = "Test"\nauthor = "Author"\nschemaVersion = 1\n[theme]\ntemplates = ["lonerism.toml.tpl", "test.conf.tpl", "skip.conf.tpl", "literal.conf.tpl"]\nscripts = ["slow.sh", "next.sh"]\n');
        _write(_theme + "/colors.toml", '[colors]\ncustom = "#123456"\n');
        _write(_theme + "/lonerism.toml.tpl", Files.read(Quickshell.shellDir + "/assets/fallback-theme.toml").text);
        _write(_theme + "/test.conf.tpl", "author {{ custom }}\n");
        _write(_theme + "/skip.conf.tpl", "skip\n");
        _write(_theme + "/literal.conf.tpl", "{{ custom }} {{ absent }} {{ constructor.name }} {{ other syntax }}\n");
        _write(Paths.appConfig + "/test.conf.tpl", "user {{ custom }}\n");

        const fixtures = Quickshell.shellDir + "/tests/auto/extensions/";
        verify(Files.rename(fixtures + "slow.sh", _theme + "/slow.sh"));
        verify(Files.rename(fixtures + "next.sh", _theme + "/next.sh"));
        verify(Files.rename(fixtures + "custom.sh", Paths.appConfig + "/custom.sh"));
        _configure();
        tryVerify(() => Extensions.entries["test-theme"] !== undefined);
        compare(Extensions.entries["test-theme"].directory, _theme);
        compare(Extensions.entries["test-theme"].enabled, false);
        compare(Extensions.entries.future.manifest.type, "command-palette");
        compare(Extensions.entries.future.enabled, true);
        compare(Extensions.entries.undecided, undefined);
        compare(Theming.current, "");

        _configure('[extension.theme."*"]\naddedTemplates = ["test.conf.tpl"]\ndisabledScripts = ["slow.sh", "next.sh"]\n[extension.theme.test-theme]\ndisabledTemplates = ["skip.conf.tpl"]\naddedScripts = ["custom.sh"]\n');
        _awaitAddedScripts(1);
        _register(true);
        tryCompare(Theming, "current", "test-theme");
        compare(Files.read(Theming.output + "/test.conf").text, "user #123456\n");
        verify(!Files.isFile(Theming.output + "/skip.conf"));
        compare(Files.read(Theming.output + "/literal.conf").text, "#123456 {{ absent }} {{ constructor.name }} {{ other syntax }}\n");
        tryVerify(() => Files.read(_log).text === "custom\n");
        compare(Theme.current, "test-theme");

        _configure();
        tryVerify(() => Files.read(_log).text.includes("slow-start\n"));
        _register(false);
        tryCompare(Theming, "current", "");
        verify(!Files.isFile(Theming.output + "/test.conf"));
        tryCompare(Theme, "current", "");
        compare(Theme.content.primary.toString(), "#cecdc3");
        tryVerify(() => Files.read(_log).text.includes("slow-end\n"));
        compare(Files.read(_log).text, "custom\nslow-start\nslow-end\n");

        _configure('[extension.theme.test-theme]\ndisabledScripts = ["slow.sh"]\naddedScripts = ["custom.sh"]\n');
        _awaitAddedScripts(1);
        _register(true);
        tryCompare(Theming, "current", "test-theme");
        tryVerify(() => Files.read(_log).text === "custom\nslow-start\nslow-end\nnext\ncustom\n");
        _write(_theme + "/manifest.toml", 'id = "wrong-id"\ntype = "theme"\nname = "Test"\nauthor = "Author"\nschemaVersion = 1\n');
        tryVerify(() => Extensions.entries["test-theme"] === undefined);
        tryCompare(Theming, "current", "");
        verify(!Files.isFile(Theming.output + "/test.conf"));

        _write(_directory + "/flexoki-dark/manifest.toml", 'id = "flexoki-dark"\ntype = "theme"\nname = "Default"\nauthor = "Author"\nschemaVersion = 1\n[theme]\ntemplates = ["test.conf.tpl"]\n');
        _write(_directory + "/flexoki-dark/test.conf.tpl", "default\n");
        _configure('[extension.theme.flexoki-dark]\naddedTemplates = ["test.conf.tpl", "invalid.conf"]\naddedScripts = ["custom.sh", ""]\n');
        _write(_directory + "/extensions.toml", '[flexoki-dark]\ntype = "theme"\nenabled = true\n');
        tryCompare(Theming, "current", "flexoki-dark");
        compare(Files.read(Theming.output + "/test.conf").text, "default\n");
        compare(Files.read(_log).text, "custom\nslow-start\nslow-end\nnext\ncustom\n");

        _write(Paths.home + "/home.conf.tpl", "home\n");
        _write(_theme + "/absolute.conf.tpl", "absolute\n");
        _write(Paths.appConfig + "/relative.conf.tpl", "relative\n");
        _configure(`[extension.theme.flexoki-dark]\naddedTemplates = ["~/home.conf.tpl", "${_theme}/absolute.conf.tpl", "relative.conf.tpl"]\naddedScripts = ["custom.sh", "${_theme}/next.sh"]\n`);
        tryVerify(() => Files.read(_log).text === "custom\nslow-start\nslow-end\nnext\ncustom\ncustom\nnext\n");
        compare(Files.read(Theming.output + "/home.conf").text, "home\n");
        compare(Files.read(Theming.output + "/absolute.conf").text, "absolute\n");
        compare(Files.read(Theming.output + "/relative.conf").text, "relative\n");
    }
}
