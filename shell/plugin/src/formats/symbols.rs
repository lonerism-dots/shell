use std::collections::HashMap;
use std::ffi::CString;
use std::fmt::Write;
use std::fs;

use fontconfig::{FC_FAMILY, Fontconfig, Pattern};
use harfrust::font::glyph::outline::{DrawMemory, DrawOptions, PathSink};
use harfrust::{Buffer, Font, GlyphId, ShapeOptions, ShaperFont, Tag};

use crate::bridge::ffi::{SymbolsAxis, SymbolsOutline};
use crate::panics;

pub struct Symbols {
    fontconfig: Option<Fontconfig>,
    fonts: HashMap<String, Font>,
}

impl Symbols {
    pub fn create() -> Box<Symbols> {
        Box::new(Symbols {
            fontconfig: panics::catch(Fontconfig::new).ok().flatten(),
            fonts: HashMap::new(),
        })
    }

    pub fn outline(
        &mut self,
        family: &str,
        name: &str,
        axes: Vec<SymbolsAxis>,
        size: f64,
    ) -> SymbolsOutline {
        match panics::catch(|| self.draw(family, name, &axes, size)) {
            Ok(Ok(outline)) => outline,
            Ok(Err(reason)) => failed(reason),
            Err(reason) => {
                self.fonts.clear();
                failed(reason)
            }
        }
    }

    fn draw(
        &mut self,
        family: &str,
        name: &str,
        axes: &[SymbolsAxis],
        size: f64,
    ) -> Result<SymbolsOutline, String> {
        if name.is_empty() || size <= 0.0 {
            return Ok(drawn(String::new()));
        }
        let Some(font) = self.font(family)? else {
            return Ok(SymbolsOutline {
                ok: false,
                missing: true,
                path: String::new(),
                reason: String::new(),
            });
        };

        let mut variations = Vec::with_capacity(axes.len());
        for axis in axes {
            let tag =
                axis_tag(&axis.tag).ok_or_else(|| format!("{} is not an axis tag", axis.tag))?;
            variations.push((tag, axis.value as f32));
        }
        let instance = font.instance_builder().variations(variations).build();

        // #Hack(shaping) Qt's own shaping gives HarfBuzz no axes, so it misses
        // the glyphs a font's FeatureVariations swap in. Goes once Qt passes
        // them.
        let mut buffer = Buffer::new();
        buffer.push_str(name);
        buffer.guess_segment_properties();
        harfrust::shape(
            &ShaperFont::new(&instance),
            &mut buffer,
            ShapeOptions::new(),
        )
        .map_err(|error| error.to_string())?;
        // Glyph 0 is the font's missing glyph.
        let glyph = match buffer.glyph_infos() {
            [info] if info.glyph_id != 0 => GlyphId::new(info.glyph_id),
            _ => return Err(format!("it is not one glyph in {family}")),
        };

        let outline = instance
            .outline_glyphs()
            .get(glyph)
            .ok_or_else(|| format!("it has no outline in {family}"))?;
        let mut path = SvgPath {
            text: String::new(),
            scale: size / f64::from(instance.units_per_em()),
            size,
        };
        outline
            .draw(&DrawOptions::new(), DrawMemory::Scratch, &mut path)
            .map_err(|error| error.to_string())?;
        Ok(drawn(path.text))
    }

    fn font(&mut self, family: &str) -> Result<Option<&Font>, String> {
        if !self.fonts.contains_key(family) {
            let Some(font) = find(self.fontconfig.as_ref(), family)? else {
                return Ok(None);
            };
            self.fonts.insert(family.to_string(), font);
        }
        Ok(self.fonts.get(family))
    }
}

fn find(fontconfig: Option<&Fontconfig>, family: &str) -> Result<Option<Font>, String> {
    let fontconfig = fontconfig.ok_or("fontconfig did not start")?;
    let name = CString::new(family).map_err(|error| error.to_string())?;
    let mut pattern = Pattern::new(fontconfig).map_err(|error| error.to_string())?;
    pattern
        .add_string(FC_FAMILY, &name)
        .map_err(|error| error.to_string())?;
    let found = pattern.font_match().map_err(|error| error.to_string())?;
    // fontconfig matches another family when this one is missing.
    let same_family = found
        .get_string(FC_FAMILY)
        .is_ok_and(|found| found.to_lowercase() == family.to_lowercase());
    if !same_family {
        return Ok(None);
    }

    let path = found.filename().map_err(|error| error.to_string())?;
    // The upper 16 bits of FC_INDEX select a named instance, as in FreeType's
    // face_index.
    let index = found.face_index().unwrap_or(0) & 0xffff;
    let bytes = fs::read(path).map_err(|error| format!("{path}: {error}"))?;
    Font::new(bytes, index as u32)
        .map(Some)
        .ok_or_else(|| format!("{path} holds no font at index {index}"))
}

fn axis_tag(text: &str) -> Option<Tag> {
    (text.len() == 4)
        .then(|| Tag::new_checked(text.as_bytes()).ok())
        .flatten()
}

fn drawn(path: String) -> SymbolsOutline {
    SymbolsOutline {
        ok: true,
        missing: false,
        path,
        reason: String::new(),
    }
}

fn failed(reason: String) -> SymbolsOutline {
    SymbolsOutline {
        ok: false,
        missing: false,
        path: String::new(),
        reason,
    }
}

struct SvgPath {
    text: String,
    scale: f64,
    size: f64,
}

impl SvgPath {
    fn command(&mut self, letter: char, points: &[(f32, f32)]) {
        self.text.push(letter);
        for &(x, y) in points {
            let x = f64::from(x) * self.scale;
            let y = self.size - f64::from(y) * self.scale;
            let _ = write!(self.text, "{x:.2} {y:.2} ");
        }
    }
}

impl PathSink for SvgPath {
    fn move_to(&mut self, x: f32, y: f32) {
        self.command('M', &[(x, y)]);
    }

    fn line_to(&mut self, x: f32, y: f32) {
        self.command('L', &[(x, y)]);
    }

    fn quad_to(&mut self, cx0: f32, cy0: f32, x: f32, y: f32) {
        self.command('Q', &[(cx0, cy0), (x, y)]);
    }

    fn curve_to(&mut self, cx0: f32, cy0: f32, cx1: f32, cy1: f32, x: f32, y: f32) {
        self.command('C', &[(cx0, cy0), (cx1, cy1), (x, y)]);
    }

    fn close(&mut self) {
        self.text.push_str("Z ");
    }
}

#[cfg(test)]
mod tests;
