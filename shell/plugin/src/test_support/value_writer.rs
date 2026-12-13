use crate::formats::value_writer::ValueWriter;

#[derive(Default)]
pub struct TestValueWriter {
    pub calls: Vec<String>,
    pub panic_at: Option<usize>,
}

impl TestValueWriter {
    pub fn text(&self) -> String {
        self.calls.join(" ")
    }

    fn record(&mut self, call: String) {
        if self.panic_at == Some(self.calls.len()) {
            panic!("the test writer panics");
        }
        self.calls.push(call);
    }
}

impl ValueWriter for TestValueWriter {
    fn append_bool(&mut self, value: bool) {
        self.record(value.to_string());
    }

    fn append_i64(&mut self, value: i64) {
        self.record(value.to_string());
    }

    fn append_f64(&mut self, value: f64) {
        self.record(format!("{value:?}"));
    }

    fn append_str(&mut self, value: &str) {
        self.record(format!("{value:?}"));
    }

    fn append_null(&mut self) {
        self.record("null".to_string());
    }

    fn start_array(&mut self, count: usize) {
        self.record(format!("startArray({count})"));
    }

    fn end_array(&mut self) {
        self.record("endArray".to_string());
    }

    fn start_map(&mut self) {
        self.record("startMap".to_string());
    }

    fn end_map(&mut self) {
        self.record("endMap".to_string());
    }

    fn clear(&mut self) {
        self.calls.push("clear".to_string());
    }
}
