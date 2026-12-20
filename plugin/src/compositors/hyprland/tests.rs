use std::os::unix::net::UnixListener;
use std::sync::mpsc;

use super::*;
use crate::test_support::hyprland::{TestHyprland, devices, keyboard};

const WAIT: Duration = Duration::from_secs(5);

fn stopping(value: bool) -> Arc<AtomicBool> {
    Arc::new(AtomicBool::new(value))
}

#[test]
fn reads_an_int_option() {
    let answer = br#"{"option": "general:border_size", "int": 2, "set": true }"#;
    assert_eq!(parse_int(answer), 2);
}

#[test]
fn an_int_out_of_range_reads_as_unknown() {
    let answer = br#"{"option": "general:border_size", "int": 4294967296, "set": true }"#;
    assert_eq!(parse_int(answer), -1);
}

#[test]
fn reads_a_float_option() {
    let answer = br#"{"option": "decoration:rounding_power", "float": 2.500000, "set": true }"#;
    assert_eq!(parse_float(answer), 2.5);
}

#[test]
fn a_missing_option_reads_as_unknown() {
    assert_eq!(parse_int(b"no such option"), -1);
    assert_eq!(parse_float(b"no such option"), -1.0);
    assert_eq!(parse_gaps(b"no such option"), None);
}

#[test]
fn reads_the_gaps_in_css_order() {
    let gaps = |css: &str| {
        let answer = format!(r#"{{"option": "general:gaps_out", "css": "{css}", "set": true }}"#);
        parse_gaps(answer.as_bytes())
    };
    assert_eq!(gaps("5"), Some([5, 5, 5, 5]));
    assert_eq!(gaps("5 10"), Some([5, 10, 5, 10]));
    assert_eq!(gaps("5 10 15"), Some([5, 10, 15, 10]));
    assert_eq!(gaps("5 10 15 20"), Some([5, 10, 15, 20]));
    assert_eq!(gaps("1 2 3 4 5"), None);
    assert_eq!(gaps("wide"), None);
}

#[test]
fn reads_the_layouts_of_the_main_keyboard() {
    let layouts =
        parse_devices(devices(&[keyboard("de", 0, false), keyboard("us, il", 1, true)]).as_bytes());
    assert_eq!(layouts.codes, ["us", "il"]);
    assert_eq!(layouts.active_index, 1);
}

#[test]
fn without_a_main_keyboard_reads_the_first() {
    let layouts =
        parse_devices(devices(&[keyboard("de", 0, false), keyboard("us", 0, false)]).as_bytes());
    assert_eq!(layouts.codes, ["de"]);
    assert_eq!(layouts.active_index, 0);
}

#[test]
fn an_index_past_the_layouts_reads_as_unknown() {
    let layouts = parse_devices(devices(&[keyboard("us", 3, true)]).as_bytes());
    assert_eq!(layouts.codes, ["us"]);
    assert_eq!(layouts.active_index, -1);
}

#[test]
fn no_keyboard_reads_as_unknown() {
    let layouts = parse_devices(devices(&[]).as_bytes());
    assert!(layouts.codes.is_empty());
    assert_eq!(layouts.active_index, -1);
}

#[test]
fn a_layer_rule_is_named_for_its_namespace() {
    assert_eq!(
        layer_blur_request("lonerism-bar", true, 0.5).as_deref(),
        Some(
            r#"eval hl.layer_rule({ name = "lonerism-bar-blur", match = { namespace = "^lonerism-bar$" }, blur = true, ignore_alpha = 0.500 })"#
        )
    );
}

#[test]
fn a_layer_rule_refuses_what_could_break_out_of_it() {
    for namespace in ["", "bar\"", "bar }", "bar$", "bar✓"] {
        assert_eq!(
            layer_blur_request(namespace, true, 0.5),
            None,
            "{namespace:?}"
        );
    }
    for ignore_alpha in [-0.1, 1.1, f64::NAN] {
        assert_eq!(
            layer_blur_request("bar", true, ignore_alpha),
            None,
            "{ignore_alpha}"
        );
    }
}

#[test]
fn reads_the_options_hyprland_gives() {
    let test_hyprland = TestHyprland::start();
    test_hyprland.answer_option("decoration:rounding", r#""int": 10"#);
    test_hyprland.answer_option("decoration:rounding_power", r#""float": 2.000000"#);
    test_hyprland.answer_option("general:gaps_out", r#""css": "5 10 15 20""#);
    test_hyprland.answer_option("general:border_size", r#""int": 2"#);
    let options = Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {}).options();
    assert_eq!(options.radius, 10);
    assert_eq!(options.rounding_power, 2.0);
    assert_eq!(
        [
            options.gap_top,
            options.gap_right,
            options.gap_bottom,
            options.gap_left
        ],
        [5, 10, 15, 20]
    );
    assert_eq!(options.border_size, 2);
}

#[test]
fn reads_the_layouts_hyprland_gives() {
    let test_hyprland = TestHyprland::start();
    test_hyprland.answer_layouts("us,il", 1);
    let layouts =
        Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {}).keyboard_layouts();
    assert_eq!(layouts.codes, ["us", "il"]);
    assert_eq!(layouts.active_index, 1);
}

#[test]
fn switches_every_keyboard_to_a_layout() {
    let test_hyprland = TestHyprland::start();
    Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {}).set_keyboard_layout(1);
    assert_eq!(test_hyprland.requests(), ["switchxkblayout all 1"]);
}

#[test]
fn without_a_socket_the_answer_is_empty() {
    let directory = tempfile::tempdir().expect("a temporary directory");
    let directory = directory.path().to_str().expect("a UTF-8 path");
    let hyprland = Hyprland::connect(directory, stopping(false), |_| {});
    assert!(hyprland.request("j/devices").is_empty());
    assert_eq!(hyprland.options().radius, -1);
}

#[test]
fn a_silent_socket_gives_an_empty_answer_after_the_timeout() {
    let directory = tempfile::tempdir().expect("a temporary directory");
    let _silent = UnixListener::bind(directory.path().join(".socket.sock")).expect("bind");
    let directory = directory.path().to_str().expect("a UTF-8 path");
    let hyprland = Hyprland::connect(directory, stopping(false), |_| {});
    let started = Instant::now();
    assert!(hyprland.request("j/devices").is_empty());
    let waited = started.elapsed();
    assert!(
        waited >= REQUEST_TIMEOUT && waited < REQUEST_TIMEOUT * 4,
        "{waited:?}"
    );
}

#[test]
fn a_stopping_connection_sends_nothing() {
    let test_hyprland = TestHyprland::start();
    let hyprland = Hyprland::connect(test_hyprland.directory(), stopping(true), |_| {});
    assert!(hyprland.request("j/devices").is_empty());
    assert!(test_hyprland.requests().is_empty());
}

#[test]
fn a_layer_rule_is_sent_once_and_again_after_a_reload() {
    let test_hyprland = TestHyprland::start();
    let mut hyprland = Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {});
    let rule = layer_blur_request("lonerism-bar", true, 0.5).expect("a rule");
    hyprland.set_layer_blur("lonerism-bar", true, 0.5);
    hyprland.set_layer_blur("lonerism-bar", true, 0.5);
    assert_eq!(test_hyprland.requests(), [rule.as_str()]);
    let refresh = hyprland.handle(&Event {
        reloaded: true,
        layout_switched: false,
    });
    assert_eq!(test_hyprland.requests(), [rule.as_str(), rule.as_str()]);
    assert!(refresh.options);
    assert!(refresh.keyboard_layouts);
}

#[test]
fn a_changed_layer_rule_is_sent_again() {
    let test_hyprland = TestHyprland::start();
    let mut hyprland = Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {});
    hyprland.set_layer_blur("lonerism-bar", true, 0.5);
    hyprland.set_layer_blur("lonerism-bar", false, 0.5);
    assert_eq!(test_hyprland.requests().len(), 2);
}

#[test]
fn a_refused_layer_rule_is_not_sent() {
    let test_hyprland = TestHyprland::start();
    let mut hyprland = Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {});
    hyprland.set_layer_blur("bar\"", true, 0.5);
    assert!(test_hyprland.requests().is_empty());
}

#[test]
fn a_layout_switch_refreshes_only_the_layouts() {
    let test_hyprland = TestHyprland::start();
    let hyprland = Hyprland::connect(test_hyprland.directory(), stopping(false), |_| {});
    let refresh = hyprland.handle(&Event {
        reloaded: false,
        layout_switched: true,
    });
    assert!(!refresh.options);
    assert!(refresh.keyboard_layouts);
    assert!(test_hyprland.requests().is_empty());
}

#[test]
fn a_passed_deadline_leaves_no_time() {
    assert_eq!(time_left(Instant::now()), None);
    assert!(time_left(Instant::now() + WAIT).is_some());
}

#[test]
fn an_event_split_across_reads_counts_once_whole() {
    let mut pending = b"activelayout>>keyboard,Eng".to_vec();
    assert!(!take_lines(&mut pending).layout_switched);
    pending.extend_from_slice(b"lish (US)\nconfigreloaded>>\nworkspace>>2\nopenwindow>>");
    let event = take_lines(&mut pending);
    assert!(event.layout_switched);
    assert!(event.reloaded);
    assert_eq!(pending, b"openwindow>>");
}

#[test]
fn passes_on_the_events_that_change_something() {
    let test_hyprland = TestHyprland::start();
    let (events, received) = mpsc::channel();
    let _hyprland = Hyprland::connect(test_hyprland.directory(), stopping(false), move |event| {
        let _ = events.send((event.reloaded, event.layout_switched));
    });
    test_hyprland.send_events("workspace>>2\nconfigreloaded>>\n");
    assert_eq!(received.recv_timeout(WAIT), Ok((true, false)));
    test_hyprland.send_events("activelayout>>keyboard,Hebrew\n");
    assert_eq!(received.recv_timeout(WAIT), Ok((false, true)));
}
