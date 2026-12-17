use super::*;

#[test]
fn check_targets_keep_their_order() {
    let args = ["-Ck", "qml", "rust"].map(str::to_string);
    assert!(matches!(Invocation::parse(&args),
        Ok(Invocation::Run { command: Command::Check(ref checks), keep_going: true })
            if checks == &[Check::Qml, Check::Rust]));
}

#[test]
fn a_test_filter_goes_after_the_separator() {
    let args = ["--test", "rust", "--", "qml"].map(str::to_string);
    assert!(matches!(Invocation::parse(&args),
        Ok(Invocation::Run { command: Command::Test(ref plan), .. })
        if plan.suites == [TestSuite::Rust] && plan.rust_filter == Some("qml")));

    let args = ["-T", "qml", "rust"].map(str::to_string);
    assert!(matches!(Invocation::parse(&args),
        Ok(Invocation::Run { command: Command::Test(ref plan), .. })
        if plan.suites == [TestSuite::Qml, TestSuite::Rust] && plan.rust_filter.is_none()));
}

#[test]
fn build_mode_is_separate_from_the_operation() {
    let args = ["-B", "--release", "plugin", "shaders"].map(str::to_string);
    assert!(matches!(Invocation::parse(&args),
        Ok(Invocation::Run { command: Command::Build(ref args), .. })
        if args.release && args.targets == [BuildTarget::Plugin, BuildTarget::Shaders]));

    let args = ["-B", "--release", "shaders"].map(str::to_string);
    assert!(Invocation::parse(&args).is_err());
}

#[test]
fn two_operations_are_rejected() {
    let args = ["-CT", "qml"].map(str::to_string);
    assert!(Invocation::parse(&args).is_err());
}

#[test]
fn help_uses_the_selected_operation_and_its_options() {
    let args = ["-Bh"].map(str::to_string);
    assert!(matches!(
        Invocation::parse(&args),
        Ok(Invocation::Help(Some(Operation::Build)))
    ));
    let help = Operation::help(Some(Operation::Build));
    assert!(help.starts_with("usage:  cargo ci {-B --build} [options] <target> [...]\n"));
    assert!(help.contains("targets: plugin, qml-tree, shaders\n"));
    assert!(help.contains("--release"));

    let args = ["-T", "--release"].map(str::to_string);
    assert!(Invocation::parse(&args).is_err());
    assert!(!Operation::help(Some(Operation::Test)).contains("--release"));
}

#[test]
fn gnu_line_names_what_it_knows() {
    let mut problem = Problem::in_file("shell/a.qml", "not formatted", "qmlformat");
    assert_eq!(gnu_line(&problem), "shell/a.qml: not formatted [qmlformat]");
    problem.line = Some(5);
    problem.column = Some(1);
    assert_eq!(
        gnu_line(&problem),
        "shell/a.qml:5:1: not formatted [qmlformat]"
    );
    let general = Problem::general("the plugin does not build", "cargo build");
    assert_eq!(
        gnu_line(&general),
        "cargo ci: the plugin does not build [cargo build]"
    );
}

#[test]
fn annotation_escapes_properties_and_data() {
    let mut problem = Problem::in_file("a,b:c.qml", "50%\ndone", "qmllint");
    problem.line = Some(3);
    assert_eq!(
        annotation(Check::Qml, &problem),
        "::error file=a%2Cb%3Ac.qml,line=3,title=qml::50%25%0Adone [qmllint]"
    );
}
