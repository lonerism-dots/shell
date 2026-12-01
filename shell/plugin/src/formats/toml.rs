use std::pin::Pin;

use toml::Spanned;
use toml::de::{DeTable, DeValue};

use crate::bridge::ffi::{TomlKeyLine, TomlRead, VariantWriter};
use crate::panics;

pub struct Toml;

impl Toml {
    pub fn read(text: &str, mut value: Pin<&mut VariantWriter>) -> TomlRead {
        match panics::catch(|| read_document(text, value.as_mut())) {
            Ok(Ok(lines)) => TomlRead {
                ok: true,
                error_line: 0,
                reason: String::new(),
                lines,
            },
            Ok(Err(error)) => {
                value.as_mut().clear();
                TomlRead {
                    ok: false,
                    error_line: error.line,
                    reason: error.reason,
                    lines: Vec::new(),
                }
            }
            Err(reason) => {
                value.as_mut().clear();
                TomlRead {
                    ok: false,
                    error_line: 0,
                    reason,
                    lines: Vec::new(),
                }
            }
        }
    }
}

struct Error {
    line: usize,
    reason: String,
}

fn read_document(text: &str, writer: Pin<&mut VariantWriter>) -> Result<Vec<TomlKeyLine>, Error> {
    let document = DeTable::parse(text).map_err(|error| Error {
        line: error.span().map_or(0, |span| line_at(text, span.start)),
        reason: error.message().to_string(),
    })?;
    write_table(writer, document.get_ref(), text)?;
    let mut lines = Vec::new();
    collect_lines(&mut lines, document.get_ref(), text, "");
    Ok(lines)
}

fn write_table(
    mut writer: Pin<&mut VariantWriter>,
    table: &DeTable,
    text: &str,
) -> Result<(), Error> {
    writer.as_mut().start_map();
    for (key, item) in table {
        writer.as_mut().append_str(key.get_ref());
        write_value(writer.as_mut(), item, text)?;
    }
    writer.end_map();
    Ok(())
}

// Dates and times are written as their TOML text.
fn write_value(
    mut writer: Pin<&mut VariantWriter>,
    value: &Spanned<DeValue>,
    text: &str,
) -> Result<(), Error> {
    let invalid = |reason: String| Error {
        line: line_at(text, value.span().start),
        reason,
    };
    match value.get_ref() {
        DeValue::String(string) => writer.append_str(string),
        DeValue::Integer(integer) => writer.append_i64(
            i64::from_str_radix(integer.as_str(), integer.radix())
                .map_err(|error| invalid(error.to_string()))?,
        ),
        DeValue::Float(float) => writer.append_f64(
            float
                .as_str()
                .parse::<f64>()
                .map_err(|error| invalid(error.to_string()))?,
        ),
        DeValue::Boolean(flag) => writer.append_bool(*flag),
        DeValue::Datetime(datetime) => writer.append_str(&datetime.to_string()),
        DeValue::Array(items) => {
            writer.as_mut().start_array(items.len());
            for item in items {
                write_value(writer.as_mut(), item, text)?;
            }
            writer.end_array();
        }
        DeValue::Table(table) => write_table(writer, table, text)?,
    }
    Ok(())
}

// Tables nested in arrays get no lines.
fn collect_lines(lines: &mut Vec<TomlKeyLine>, table: &DeTable, text: &str, path: &str) {
    for (key, item) in table {
        let key_path = if path.is_empty() {
            key.get_ref().to_string()
        } else {
            format!("{path}.{}", key.get_ref())
        };
        if let DeValue::Table(inner) = item.get_ref() {
            collect_lines(lines, inner, text, &key_path);
        }
        lines.push(TomlKeyLine {
            key: key_path,
            line: line_at(text, key.span().start),
        });
    }
}

// The line, from 1, of a byte offset into `text`.
fn line_at(text: &str, offset: usize) -> usize {
    let before = &text.as_bytes()[..offset.min(text.len())];
    before.iter().filter(|&&byte| byte == b'\n').count() + 1
}
