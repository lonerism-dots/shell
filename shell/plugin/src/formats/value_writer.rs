use std::pin::Pin;

use crate::bridge::ffi::VariantWriter;

pub trait ValueWriter {
    fn append_bool(&mut self, value: bool);
    fn append_i64(&mut self, value: i64);
    fn append_f64(&mut self, value: f64);
    fn append_str(&mut self, value: &str);
    fn append_null(&mut self);
    fn start_array(&mut self, count: usize);
    fn end_array(&mut self);
    fn start_map(&mut self);
    fn end_map(&mut self);
    fn clear(&mut self);
}

impl ValueWriter for Pin<&mut VariantWriter> {
    fn append_bool(&mut self, value: bool) {
        VariantWriter::append_bool(self.as_mut(), value);
    }

    fn append_i64(&mut self, value: i64) {
        VariantWriter::append_i64(self.as_mut(), value);
    }

    fn append_f64(&mut self, value: f64) {
        VariantWriter::append_f64(self.as_mut(), value);
    }

    fn append_str(&mut self, value: &str) {
        VariantWriter::append_str(self.as_mut(), value);
    }

    fn append_null(&mut self) {
        VariantWriter::append_null(self.as_mut());
    }

    fn start_array(&mut self, count: usize) {
        VariantWriter::start_array(self.as_mut(), count);
    }

    fn end_array(&mut self) {
        VariantWriter::end_array(self.as_mut());
    }

    fn start_map(&mut self) {
        VariantWriter::start_map(self.as_mut());
    }

    fn end_map(&mut self) {
        VariantWriter::end_map(self.as_mut());
    }

    fn clear(&mut self) {
        VariantWriter::clear(self.as_mut());
    }
}
