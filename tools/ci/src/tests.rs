use super::*;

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
