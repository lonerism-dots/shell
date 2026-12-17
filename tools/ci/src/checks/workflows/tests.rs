use super::*;

#[test]
fn a_commented_call_does_not_count() {
    let yaml = "      # run: cargo ci --check qml\n      run: cargo ci --check rust\n";
    let (checks, _, _) = coverage(&without_comments(yaml));
    assert_eq!(checks, [Check::Rust]);
}

#[test]
fn selected_checks_and_suites_count_in_either_form() {
    let yaml = "      - name: Checks\n\
      run: cargo ci -C qml rust\n\
      run: cargo ci --test rust -- workspace\n\
      - run: cargo ci -T qml\n\
      run: cargo ci --changed HEAD^1 >>\"$GITHUB_OUTPUT\"\n";
    let (checks, suites, changed) = coverage(yaml);
    assert_eq!(checks, [Check::Qml, Check::Rust]);
    assert_eq!(suites, [TestSuite::Qml]);
    assert!(changed);
}

#[test]
fn finds_words_only_whole() {
    assert!(mentions(
        "steps.areas.outputs.qml == 'true'",
        "steps.areas.outputs.qml"
    ));
    assert!(!mentions(
        "steps.areas.outputs.qml_old",
        "steps.areas.outputs.qml"
    ));
}
