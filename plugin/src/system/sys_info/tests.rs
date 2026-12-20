use super::*;

#[test]
fn unquotes_a_value_in_matching_quotes() {
    assert_eq!(unquote("\"arch\""), "arch");
    assert_eq!(unquote("'arch'"), "arch");
    assert_eq!(unquote("arch"), "arch");
    assert_eq!(unquote("\"arch'"), "\"arch'");
    assert_eq!(unquote("\""), "\"");
}
