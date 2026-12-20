use std::sync::mpsc;
use std::time::{Duration, Instant};

use super::*;
use crate::test_support::hyprland::TestHyprland;

const WAIT: Duration = Duration::from_secs(5);

fn wait_for(condition: impl Fn() -> bool) -> bool {
    let deadline = Instant::now() + WAIT;
    loop {
        if condition() {
            return true;
        }
        if Instant::now() >= deadline {
            return false;
        }
        thread::sleep(Duration::from_millis(10));
    }
}

fn test_hyprland() -> TestHyprland {
    let test_hyprland = TestHyprland::start();
    test_hyprland.answer_option("decoration:rounding", r#""int": 10"#);
    test_hyprland.answer_option("decoration:rounding_power", r#""float": 2.000000"#);
    test_hyprland.answer_option("general:gaps_out", r#""css": "5 10 15 20""#);
    test_hyprland.answer_option("general:border_size", r#""int": 2"#);
    test_hyprland.answer_layouts("us,il", 0);
    test_hyprland
}

fn compositor_of(test_hyprland: &TestHyprland) -> Box<Compositor> {
    let compositor = Compositor::create(UniquePtr::null());
    compositor.set_hyprland_directory(test_hyprland.directory());
    assert!(wait_for(|| compositor.options().border_size == 2));
    assert!(wait_for(|| compositor.keyboard_layouts().active_index == 0));
    compositor
}

fn worker(state: &Arc<Mutex<State>>, hyprland: Option<Hyprland>, connection: u64) -> Worker {
    let (messages, _inbox) = mpsc::channel();
    Worker {
        state: Arc::clone(state),
        stopping: Arc::new(AtomicBool::new(false)),
        messages,
        sink: UniquePtr::null(),
        hyprland,
        connection,
    }
}

#[test]
fn knows_nothing_without_a_directory() {
    let compositor = Compositor::create(UniquePtr::null());
    assert_eq!(compositor.hyprland_directory(), "");
    assert_eq!(compositor.name(), "");
    assert_eq!(compositor.options().radius, -1);
    assert!(compositor.keyboard_layouts().codes.is_empty());
    assert_eq!(compositor.keyboard_layouts().active_index, -1);
}

#[test]
fn reads_the_hyprland_it_is_given() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    assert_eq!(compositor.hyprland_directory(), test_hyprland.directory());
    assert_eq!(compositor.name(), "Hyprland");
    let options = compositor.options();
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
    assert_eq!(compositor.keyboard_layouts().codes, ["us", "il"]);
}

#[test]
fn forgets_hyprland_once_its_directory_is_cleared() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    let sent = test_hyprland.requests().len();
    compositor.set_hyprland_directory("");
    assert_eq!(compositor.name(), "");
    assert_eq!(compositor.options().border_size, -1);
    assert!(compositor.keyboard_layouts().codes.is_empty());
    compositor.set_layer_blur("lonerism-bar", true, 0.5);
    // Handled in order, so the next Hyprland hears from it after the rule.
    let next = TestHyprland::start();
    compositor.set_hyprland_directory(next.directory());
    assert!(wait_for(|| !next.requests().is_empty()));
    assert_eq!(test_hyprland.requests().len(), sent);
}

#[test]
fn reads_the_next_hyprland_after_a_switch() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    let next = TestHyprland::start();
    next.answer_option("general:border_size", r#""int": 7"#);
    next.answer_layouts("de", 0);
    compositor.set_hyprland_directory(next.directory());
    assert_eq!(compositor.hyprland_directory(), next.directory());
    assert!(wait_for(|| compositor.options().border_size == 7));
    assert!(wait_for(|| compositor.keyboard_layouts().codes == ["de"]));
    assert_eq!(compositor.options().radius, -1);
}

#[test]
fn reads_the_options_again_after_a_reload() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    test_hyprland.answer_option("general:border_size", r#""int": 4"#);
    test_hyprland.send_events("configreloaded>>\n");
    assert!(wait_for(|| compositor.options().border_size == 4));
}

#[test]
fn reads_the_layouts_again_after_a_switch() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    test_hyprland.answer_layouts("us,il", 1);
    test_hyprland.send_events("activelayout>>keyboard,Hebrew\n");
    assert!(wait_for(|| compositor.keyboard_layouts().active_index == 1));
}

#[test]
fn switches_to_the_next_layout() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    compositor.next_keyboard_layout();
    assert!(wait_for(|| {
        test_hyprland
            .requests()
            .contains(&"switchxkblayout all 1".to_string())
    }));
}

#[test]
fn reads_the_layouts_again_after_switching_them() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    test_hyprland.answer_layouts("us,il", 1);
    compositor.next_keyboard_layout();
    assert!(wait_for(|| compositor.keyboard_layouts().active_index == 1));
}

#[test]
fn does_not_switch_a_single_layout() {
    let test_hyprland = test_hyprland();
    test_hyprland.answer_layouts("us", 0);
    let compositor = compositor_of(&test_hyprland);
    compositor.next_keyboard_layout();
    // Handled in order, so its request comes after any switch.
    compositor.set_layer_blur("lonerism-bar", true, 0.5);
    assert!(wait_for(|| {
        test_hyprland
            .requests()
            .iter()
            .any(|request| request.contains("lonerism-bar-blur"))
    }));
    assert!(
        !test_hyprland
            .requests()
            .iter()
            .any(|request| request.starts_with("switchxkblayout"))
    );
}

#[test]
fn an_answer_for_another_directory_leaves_the_state_alone() {
    let state = Arc::new(Mutex::new(State::unknown("/instance/a".to_string())));
    let worker = worker(&state, None, 0);
    let mut options = CompositorOptions::unknown();
    options.radius = 5;
    worker.store(
        "/instance/b",
        |state| &mut state.options,
        options.clone(),
        CompositorSink::options_changed,
    );
    assert_eq!(lock(&state).options.radius, -1);
    worker.store(
        "/instance/a",
        |state| &mut state.options,
        options,
        CompositorSink::options_changed,
    );
    assert_eq!(lock(&state).options.radius, 5);
}

#[test]
fn an_event_of_a_closed_connection_is_dropped() {
    let test_hyprland = test_hyprland();
    let (events, received) = mpsc::channel();
    let hyprland = Hyprland::connect(
        test_hyprland.directory(),
        Arc::new(AtomicBool::new(false)),
        move |event| {
            let _ = events.send(event);
        },
    );
    // One send per event: lines read together make one.
    let next_event = || {
        test_hyprland.send_events("configreloaded>>\n");
        received.recv_timeout(WAIT).expect("an event")
    };
    let state = Arc::new(Mutex::new(State::unknown(
        test_hyprland.directory().to_string(),
    )));
    let mut worker = worker(&state, Some(hyprland), 2);
    worker.handle(Work::Event {
        connection: 1,
        event: next_event(),
    });
    assert!(test_hyprland.requests().is_empty());
    worker.handle(Work::Event {
        connection: 2,
        event: next_event(),
    });
    assert!(!test_hyprland.requests().is_empty());
    assert_eq!(lock(&state).options.radius, 10);
}

#[test]
fn dropping_it_stops_its_threads() {
    let test_hyprland = test_hyprland();
    let compositor = compositor_of(&test_hyprland);
    let (done, finished) = mpsc::channel();
    thread::spawn(move || {
        drop(compositor);
        let _ = done.send(());
    });
    assert_eq!(finished.recv_timeout(WAIT), Ok(()));
}
