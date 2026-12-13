use super::*;
use crate::test_support::value_writer::TestValueWriter;

fn written(text: &str) -> String {
    let mut writer = TestValueWriter::default();
    let read = read_into(text, &mut writer);
    assert!(read.ok, "{}", read.reason);
    writer.text()
}

fn lines(text: &str) -> Vec<String> {
    let read = read_into(text, &mut TestValueWriter::default());
    assert!(read.ok, "{}", read.reason);
    let mut lines: Vec<String> = read
        .lines
        .into_iter()
        .map(|line| format!("{}:{}", line.key, line.line))
        .collect();
    lines.sort();
    lines
}

#[test]
fn writes_each_kind_of_value() {
    assert_eq!(
        written("text = \"a\"\nflag = true\nnumber = 1\nfraction = 0.5\n"),
        r#"startMap "flag" true "fraction" 0.5 "number" 1 "text" "a" endMap"#
    );
}

#[test]
fn reads_integers_in_every_base() {
    assert_eq!(
        written("values = [0xff, 0o17, 0b101, 1_000, -5, +5]"),
        r#"startMap "values" startArray(6) 255 15 5 1000 -5 5 endArray endMap"#
    );
}

#[test]
fn reads_every_kind_of_float() {
    assert_eq!(
        written("values = [inf, -inf, nan, 1e3, 1_000.5]"),
        r#"startMap "values" startArray(5) inf -inf NaN 1000.0 1000.5 endArray endMap"#
    );
}

#[test]
fn writes_dates_and_times_as_their_text() {
    assert_eq!(
        written("when = 1979-05-27T07:32:00Z\nday = 1979-05-27\ntime = 07:32:00\n"),
        r#"startMap "day" "1979-05-27" "time" "07:32:00" "when" "1979-05-27T07:32:00Z" endMap"#
    );
}

#[test]
fn writes_tables_and_arrays_of_tables() {
    assert_eq!(
        written("[bar]\nsize = 2\n\n[[rule]]\nname = \"a\"\n\n[[rule]]\nname = \"b\"\n"),
        r#"startMap "bar" startMap "size" 2 endMap "rule" startArray(2) startMap "name" "a" endMap startMap "name" "b" endMap endArray endMap"#
    );
}

#[test]
fn gives_each_key_its_line_by_its_dotted_path() {
    assert_eq!(
        lines("top = 1\n\n[bar]\nsize = 2\ninner.depth = 3\n"),
        [
            "bar.inner.depth:5",
            "bar.inner:5",
            "bar.size:4",
            "bar:3",
            "top:1"
        ]
    );
}

#[test]
fn tables_inside_arrays_get_no_lines() {
    assert_eq!(lines("[[rule]]\nname = \"a\"\n"), ["rule:1"]);
}

#[test]
fn a_syntax_error_has_its_line_and_clears_the_value() {
    let mut writer = TestValueWriter::default();
    let read = read_into("a = 1\nb = \n", &mut writer);
    assert!(!read.ok);
    assert_eq!(read.error_line, 2);
    assert!(!read.reason.is_empty());
    assert!(read.lines.is_empty());
    assert_eq!(writer.text(), "clear");
}

#[test]
fn a_repeated_key_has_the_line_of_the_repetition() {
    let read = read_into("a = 1\na = 2\n", &mut TestValueWriter::default());
    assert!(!read.ok);
    assert_eq!(read.error_line, 2);
}

#[test]
fn an_integer_out_of_range_has_its_line_and_clears_the_value() {
    let mut writer = TestValueWriter::default();
    let read = read_into("a = 1\nb = 0xffffffffffffffff\n", &mut writer);
    assert!(!read.ok);
    assert_eq!(read.error_line, 2);
    assert!(!read.reason.is_empty());
    assert!(read.lines.is_empty());
    assert_eq!(writer.text(), r#"startMap "a" 1 "b" clear"#);
}

#[test]
fn a_panic_while_writing_clears_the_value() {
    let mut writer = TestValueWriter {
        panic_at: Some(1),
        ..TestValueWriter::default()
    };
    let read = read_into("a = 1", &mut writer);
    assert!(!read.ok);
    assert_eq!(read.error_line, 0);
    assert_eq!(read.reason, "the test writer panics");
    assert!(read.lines.is_empty());
    assert_eq!(writer.text(), "startMap clear");
}
