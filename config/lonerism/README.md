# config.toml

`~/.config/lonerism/config.toml` holds only what you change. Every key you leave out keeps its default from `default/config.toml` in the shell, and the shell never writes this file.

The shell reads the file again whenever it changes. A key it does not know, or a value of the wrong type, is reported in the shell's log with its line and keeps the value it had before; a file that does not parse keeps every value it had before.

## Keys

### `[clock]`

- `time` — how the bar writes the time, in Qt's format: `HH:mm` gives `09:41`; `h:mm AP` gives `9:41 AM`.
- `date` — how the bar writes the date, in the same format: `ddd d MMM` gives `Tue 13 Oct`. Names of days and months follow the system's language.

The tokens are listed at https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method.

### `[font]`

- `family` — the family of the shell's text, as fontconfig names it, such as `Google Sans Flex`. A family that is not installed is reported in the log, and the text falls back to another.

### `[surface]`

- `opacity` — how opaque the shell's surface is: `"theme"` follows the theme, a number from 0 to 1 sets it. Below 1 the windows and the wallpaper show through it; a compositor that blurs the shell's layer blurs them.

### `[theme]`

- `name` — the id of the theme in force: the name of its directory in `~/.config/lonerism/themes/` or among the shell's own themes, `flexoki-dark` and `flexoki-light`. A theme of your own with the id of a shell's theme takes its place. A theme that is missing or invalid is reported in the log, and the theme in force stays.
