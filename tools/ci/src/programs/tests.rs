use super::*;

#[test]
fn reads_a_line_with_severity_and_rule() {
    let problem = gnu_problem(
        "shell/plugin/Bridge.cpp:12:5: error: code should be clang-formatted [-Wclang-format-violations]",
        "clang-format",
        &["error"],
    )
    .unwrap();
    assert_eq!(problem.path.as_deref(), Some("shell/plugin/Bridge.cpp"));
    assert_eq!(problem.line, Some(12));
    assert_eq!(problem.column, Some(5));
    assert_eq!(problem.message, "code should be clang-formatted");
    assert_eq!(problem.source, "clang-format -Wclang-format-violations");
}

#[test]
fn reads_a_line_without_severity() {
    let problem = gnu_problem(
        ".github/workflows/lint.yml:3:1: unexpected key \"job\" [syntax-check]",
        "actionlint",
        &[],
    )
    .unwrap();
    assert_eq!(problem.message, "unexpected key \"job\"");
    assert_eq!(problem.source, "actionlint syntax-check");
}

#[test]
fn reads_a_line_without_column() {
    let problem = gnu_problem("a.sh:4: warning: quote this", "shellcheck", &["warning"]).unwrap();
    assert_eq!(problem.line, Some(4));
    assert_eq!(problem.column, None);
    assert_eq!(problem.message, "quote this");
}

#[test]
fn leaves_out_other_lines() {
    assert!(gnu_problem("error: could not compile `x`", "clippy", &["error"]).is_none());
    assert!(gnu_problem("a.cpp:1:2: note: declared here", "clang-tidy", &["error"]).is_none());
    assert!(gnu_problem("    int x;", "clang-format", &["error"]).is_none());
}
