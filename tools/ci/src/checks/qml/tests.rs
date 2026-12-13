use super::*;

#[test]
fn maps_the_module_tree_back_to_shell() {
    let json = r#"{"files": [{"filename": "/tree/qs/services/Compositor.qml",
        "warnings": [{"line": 5, "column": 1, "message": "Failed to import", "id": "import", "type": "warning"},
            {"line": 6, "column": 1, "message": "Unused import", "id": "unused-imports", "type": "info"}]}]}"#;
    let problems = problems_in(json, Path::new("/tree/qs")).unwrap();
    assert_eq!(problems.len(), 1);
    assert_eq!(
        problems[0].path.as_deref(),
        Some("shell/services/Compositor.qml")
    );
    assert_eq!(problems[0].line, Some(5));
    assert_eq!(problems[0].column, Some(1));
    assert_eq!(problems[0].source, "qmllint import");
}
