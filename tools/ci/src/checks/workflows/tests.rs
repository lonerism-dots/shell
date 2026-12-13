use super::*;

#[test]
fn a_commented_call_does_not_count() {
    let yaml = "      # run: cargo ci check qml\n      run: cargo ci check rust\n";
    let text = without_comments(yaml);
    assert!(!mentions(&text, "cargo ci check qml"));
    assert!(mentions(&text, "cargo ci check rust"));
}

#[test]
fn finds_words_only_whole() {
    assert!(mentions("run: cargo ci qml\n", "cargo ci qml"));
    assert!(mentions("run: cargo ci changed HEAD^1", "cargo ci changed"));
    assert!(mentions(
        "steps.areas.outputs.qml == 'true'",
        "steps.areas.outputs.qml"
    ));
    assert!(!mentions("run: cargo ci qmlx\n", "cargo ci qml"));
    assert!(!mentions("run: cargo ci\n", "cargo ci qml"));
    assert!(!mentions(
        "steps.areas.outputs.qml_old",
        "steps.areas.outputs.qml"
    ));
}
