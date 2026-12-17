use super::*;

fn areas_of(path: &str) -> Vec<&'static str> {
    let paths = [path.to_string()];
    Area::ALL
        .into_iter()
        .filter(|&area| touched(area, &paths))
        .map(Area::name)
        .collect()
}

#[test]
fn a_qml_file_needs_the_build_format_lint_and_tests() {
    assert_eq!(
        areas_of("shell/modules/bar/Bar.qml"),
        ["build", "format", "qml", "test"]
    );
}

#[test]
fn qml_test_inputs_need_the_tests() {
    for path in [
        "tests/auto/config/tst_Config.qml",
        "tests/auto/config/tst_Config.toml",
        "tests/shared/shell.qml",
        "default/lonerism/config.toml",
        "shell/assets/messages.json",
    ] {
        assert!(areas_of(path).contains(&"test"), "{path}");
    }
}

#[test]
fn documentation_needs_nothing() {
    assert!(areas_of("docs/contributing/checks.md").is_empty());
    assert!(areas_of("README.md").is_empty());
}

#[test]
fn the_lock_file_needs_every_rust_build() {
    assert_eq!(
        areas_of("Cargo.lock"),
        ["build", "cpp", "qml", "rust", "test"]
    );
}

#[test]
fn a_workflow_needs_its_own_jobs() {
    assert_eq!(
        areas_of(".github/workflows/build.yml"),
        ["build", "shaders", "workflows"]
    );
    assert_eq!(
        areas_of(".github/workflows/lint.yml"),
        ["scripts", "workflows", "cpp", "qml", "rust"]
    );
    assert_eq!(
        areas_of(".github/workflows/test.yml"),
        ["workflows", "test"]
    );
}

#[test]
fn tools_ci_needs_every_area() {
    assert_eq!(areas_of("tools/ci/src/main.rs").len(), Area::ALL.len());
    assert_eq!(areas_of("tools/ci/Dockerfile").len(), Area::ALL.len());
}

#[test]
fn the_rust_side_of_the_bridge_needs_clang_tidy() {
    assert!(areas_of("shell/plugin/src/bridge.rs").contains(&"cpp"));
}

#[test]
fn the_cpp_side_of_the_bridge_needs_the_tests() {
    assert!(areas_of("shell/plugin/Bridge.cpp").contains(&"test"));
    assert!(areas_of("shell/plugin/Bridge.h").contains(&"test"));
}

#[test]
fn a_manifest_needs_the_format() {
    assert!(areas_of("Cargo.toml").contains(&"format"));
    assert!(areas_of("shell/plugin/Cargo.toml").contains(&"format"));
}

#[test]
fn a_shader_needs_its_check_and_the_build() {
    assert_eq!(
        areas_of("shell/assets/shaders/box.frag"),
        ["build", "shaders", "test"]
    );
}

#[test]
fn a_developer_script_needs_only_its_lint_and_the_build() {
    assert_eq!(areas_of("tools/run.sh"), ["build", "scripts"]);
}
