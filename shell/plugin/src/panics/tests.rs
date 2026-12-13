use std::panic;

use super::*;

#[test]
fn gives_what_the_work_returns() {
    assert_eq!(catch(|| 7), Ok(7));
}

#[test]
fn gives_the_message_of_a_panic() {
    assert_eq!(
        catch(|| panic!("plain text")),
        Err::<(), _>("plain text".to_string())
    );
    let line = 12;
    assert_eq!(
        catch(|| panic!("line {line}")),
        Err::<(), _>("line 12".to_string())
    );
}

#[test]
fn names_a_panic_without_a_message() {
    assert_eq!(
        catch(|| panic::panic_any(5)),
        Err::<(), _>("a panic without a message".to_string())
    );
}
