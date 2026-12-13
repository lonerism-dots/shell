use super::*;
use crate::test_support::value_writer::TestValueWriter;

fn written(text: &str) -> String {
    let mut writer = TestValueWriter::default();
    let read = read_into(text, &mut writer);
    assert!(read.ok, "{}", read.reason);
    writer.text()
}

#[test]
fn writes_each_kind_of_value() {
    assert_eq!(written("null"), "null");
    assert_eq!(written("true"), "true");
    assert_eq!(written(r#""text""#), r#""text""#);
    assert_eq!(written("[]"), "startArray(0) endArray");
    assert_eq!(written("{}"), "startMap endMap");
}

#[test]
fn writes_a_key_before_its_value() {
    assert_eq!(
        written(r#"{"a": null, "b": [true, "x"]}"#),
        r#"startMap "a" null "b" startArray(2) true "x" endArray endMap"#
    );
}

#[test]
fn writes_integers_apart_from_floats() {
    assert_eq!(
        written("[1, -1, 1.5, 1e2, 18446744073709551615]"),
        "startArray(5) 1 -1 1.5 100.0 1.8446744073709552e19 endArray"
    );
}

#[test]
fn an_error_has_its_line_and_a_reason_without_the_position() {
    let mut writer = TestValueWriter::default();
    let read = read_into("{\n  \"a\": 1,\n}", &mut writer);
    assert!(!read.ok);
    assert_eq!(read.error_line, 3);
    assert_eq!(read.reason, "trailing comma");
    assert_eq!(writer.text(), "");
}

#[test]
fn a_panic_while_writing_clears_the_value() {
    let mut writer = TestValueWriter {
        panic_at: Some(1),
        ..TestValueWriter::default()
    };
    let read = read_into(r#"{"a": 1}"#, &mut writer);
    assert!(!read.ok);
    assert_eq!(read.error_line, 0);
    assert_eq!(read.reason, "the test writer panics");
    assert_eq!(writer.text(), "startMap clear");
}
