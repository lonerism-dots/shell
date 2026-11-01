# config.toml

`~/.config/lonerism/config.toml` holds only what you change. Every key you leave out keeps its default from `default/config.toml` in the shell, and the shell never writes this file.

The shell reads the file again whenever it changes, and also notices it appearing when the directory did not exist. It never creates the directory.

An error in the file is reported in the shell's log and in a notification, when `notify-send` is installed. A value of the wrong type or outside what its key allows affects only that key: it keeps its last valid value, or the default when there is none. A key the shell does not know is ignored. A file that cannot be parsed or read is not taken: every key keeps the value it had before.

## Keys

### `[appearance]`

- `scale` — how large the whole shell is beside everything else on the screen, from `0.5` to `2`: its panel, frame, text, icons and spacing grow and shrink together. Each screen's own scale in Hyprland applies on top of it.
- `theme` — the id of the theme in force: the name of its directory in `~/.config/lonerism/themes/` or among the shell's own themes, `flexoki-dark` and `flexoki-light`. A theme of your own with the id of a shell's theme takes its place. A theme whose files are invalid is reported in the log and in a notification, and the theme in force stays.
- `font` — the family of the shell's text, as fontconfig names it, such as `Google Sans Flex`. A family that is not installed is reported, and the text falls back to another.
- `elementCorners` — the corners of the elements inside the surface: `"auto"` follows the windows' corners, `"round"` rounds them fully, a number is a radius in pixels. The opening's own corners follow the windows.

### `[locale]`

- `twelveHour` — the hours from 1 to 12, with am or pm after the time.

### `[surface]`

- `orientation` — the side of the screen the shell is laid out from: `"left"`, `"right"`, `"top"` or `"bottom"`. The panel stands on it, and whatever else the shell shows at that side moves to the opposite one.
- `opacity` — how opaque the shell's surface is: `"theme"` follows the theme, a number from 0 to 1 sets it. Below 1 the windows and the wallpaper show through it; a compositor that blurs the shell's layer blurs them.
- `blur` — `true` has the compositor blur the windows and the wallpaper behind the surface, `false` leaves them sharp. The shell sets this for its own layer, together with the opacity it blurs from, so the compositor's configuration needs no rule for it.
- `panelCorners` — `true` rounds the opening's corners where a panel meets a bare edge, as the windows' corners are rounded; `false` leaves the panel straight there.

### `[frame]`

- `enabled` — whether there is a frame. Without it the edges without the panel are bare.
- `width` — how wide the frame is, in pixels, from 1 to the panel's width.

### `[bar]`

- `enabled` — whether there is a panel.

The clock in the panel writes the hours and the minutes, and after them what is turned on below. On the left or right edge each part takes a line of its own; on the top or bottom edge they stand in one line, the time as `12:34:56`.

- `clockDate` — the day of the month.
- `clockSeconds` — the seconds, after the minutes.

The tray:

- `trayMonochrome` — `true` draws the tray's icons in the color of the status icons, `false` in the applications' own colors.

The workspaces:

- `workspacesStyle` — how the panel shows the workspaces: `"dots"`.
- `workspacesShown` — how many workspaces the panel shows at a time: 1 to `workspacesShown`, then the next group of that size, and so on, whichever group holds the one in use. From 0, which hides them, to 20.
- `workspacesTotal` — how many workspaces there are, so the last group ends there; `0` for no limit. A workspace in use beyond it is still shown.
- `workspacesDotsAnimation` — how the mark of the workspace in use moves to another: `"caterpillar"` crawls from the old place to the new one, its leading end first, swallowing the places on its way and leaving them behind; `"expand"` shrinks the old place back to a dot while the new one grows.
