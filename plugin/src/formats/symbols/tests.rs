use super::*;

fn without_fontconfig() -> Symbols {
    Symbols {
        fontconfig: None,
        fonts: HashMap::new(),
    }
}

#[test]
fn an_axis_tag_is_four_ascii_letters() {
    assert!(axis_tag("wght").is_some());
    assert!(axis_tag("FILL").is_some());
    assert!(axis_tag("wgh").is_none());
    assert!(axis_tag("wghtx").is_none());
    assert!(axis_tag("").is_none());
    assert!(axis_tag("✓a").is_none());
}

#[test]
fn a_path_is_scaled_to_the_size_with_y_down() {
    let mut path = SvgPath {
        text: String::new(),
        scale: 0.5,
        size: 10.0,
    };
    path.move_to(2.0, 4.0);
    path.line_to(6.0, 0.0);
    path.quad_to(0.0, 20.0, 2.0, 4.0);
    path.curve_to(0.0, 0.0, 1.0, 1.0, 2.0, 2.0);
    path.close();
    assert_eq!(
        path.text,
        "M1.00 8.00 L3.00 10.00 Q0.00 0.00 1.00 8.00 C0.00 10.00 0.50 9.50 1.00 9.00 Z "
    );
}

#[test]
fn an_empty_name_or_size_draws_nothing() {
    let mut symbols = without_fontconfig();
    for (name, size) in [("", 24.0), ("home", 0.0), ("home", -1.0)] {
        let outline = symbols.outline("Material Symbols Rounded", name, Vec::new(), size);
        assert!(outline.ok, "{name:?} at {size}");
        assert!(outline.path.is_empty(), "{name:?} at {size}");
    }
}

#[test]
fn without_fontconfig_no_family_is_found() {
    let outline =
        without_fontconfig().outline("Material Symbols Rounded", "home", Vec::new(), 24.0);
    assert!(!outline.ok);
    assert!(!outline.missing);
    assert_eq!(outline.reason, "fontconfig did not start");
}
