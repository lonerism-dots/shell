use std::pin::Pin;

use serde_json::Value;

use super::value_writer::ValueWriter;
use crate::bridge::ffi::{JsonRead, VariantWriter};
use crate::panics;

pub struct Json;

impl Json {
    pub fn read(text: &str, mut value: Pin<&mut VariantWriter>) -> JsonRead {
        read_into(text, &mut value)
    }
}

fn read_into(text: &str, writer: &mut impl ValueWriter) -> JsonRead {
    let read = panics::catch(|| match serde_json::from_str::<Value>(text) {
        Ok(document) => {
            write_value(writer, &document);
            JsonRead {
                ok: true,
                error_line: 0,
                reason: String::new(),
            }
        }
        Err(error) => JsonRead {
            ok: false,
            error_line: error.line(),
            reason: reason(&error),
        },
    });
    match read {
        Ok(read) => read,
        Err(reason) => {
            writer.clear();
            JsonRead {
                ok: false,
                error_line: 0,
                reason,
            }
        }
    }
}

fn write_value(writer: &mut impl ValueWriter, value: &Value) {
    match value {
        Value::Null => writer.append_null(),
        Value::Bool(value) => writer.append_bool(*value),
        Value::Number(number) => match number.as_i64() {
            Some(integer) => writer.append_i64(integer),
            None => writer.append_f64(
                number
                    .as_f64()
                    .expect("without arbitrary_precision every JSON number is an f64"),
            ),
        },
        Value::String(text) => writer.append_str(text),
        Value::Array(items) => {
            writer.start_array(items.len());
            for item in items {
                write_value(writer, item);
            }
            writer.end_array();
        }
        Value::Object(entries) => {
            writer.start_map();
            for (key, item) in entries {
                writer.append_str(key);
                write_value(writer, item);
            }
            writer.end_map();
        }
    }
}

// Without the position serde_json appends: errorLine carries it.
fn reason(error: &serde_json::Error) -> String {
    let text = error.to_string();
    let position = format!(" at line {} column {}", error.line(), error.column());
    text.strip_suffix(&position).unwrap_or(&text).to_string()
}

#[cfg(test)]
mod tests;
