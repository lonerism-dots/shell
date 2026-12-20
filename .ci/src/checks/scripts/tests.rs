use super::*;

#[test]
fn reads_a_syntax_error() {
    let problems = syntax_errors(
        "tools/run.sh: line 3: syntax error near unexpected token `fi'\n\
         tools/run.sh: line 3: `fi'\n",
    );
    assert_eq!(problems.len(), 1);
    assert_eq!(problems[0].path.as_deref(), Some("tools/run.sh"));
    assert_eq!(problems[0].line, Some(3));
    assert_eq!(
        problems[0].message,
        "syntax error near unexpected token `fi'"
    );
}
