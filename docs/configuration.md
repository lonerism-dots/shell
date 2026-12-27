# Configuration

Your config lives in `$XDG_CONFIG_HOME/lonerism/`, which is `~/.config/lonerism/` unless you've set `XDG_CONFIG_HOME`:

```text
lonerism/
└── config.toml   - your settings
```

Since this wrapper won’t create the files for you, just make your own config.toml and drop in whatever settings you need, atomically:

```toml
[appearance]
theme = "gruvbox-dark"

[surface]
opacity = 0.65

[bar]
trayMonochrome = true
# It's my everyday settings btw.
```

## When Changes Apply

As soon as you save the file. No restart needed.

If a value is wrong for its key, you get a notification, and the key takes its default. A misspelled or unknown key gets you a notification too. If the file isn't valid TOML at all, the notification says why, and every key takes its default.

## Paths

A key that takes a path accepts any of these:

| Written as | Starts from |
|---|---|
| `/usr/share/pixmaps/logo.svg` | The root, as an absolute path |
| `~/logo.svg` | Your home directory |
| `$XDG_DATA_HOME/logo.svg` or `${XDG_DATA_HOME}/logo.svg` | The environment variable's value |
| `logo.svg` | The directory of `config.toml` |

`$HOME` and `$XDG_CACHE_HOME`, `$XDG_CONFIG_HOME`, `$XDG_DATA_HOME` and `$XDG_STATE_HOME` work even when they aren't set. A variable from `.bashrc` or your fish config may not reach Lonerism unless you start it from a terminal.

## Keys

The frame around the screen and the bar along one edge are a single shape, the surface, with an opening in the middle for your windows.

### Appearance

| Name | Description | Type | Default | Limits |
|---|---|---|---|---|
| scale | Scales every size in the shell except corner radii | float | `1.0` | [0.5 - 2] |
| theme | The theme, by its ID, see [Themes](themes.md) | string | `"flexoki-dark"` | |
| colorStyle | The color of active elements, like the current workspace: `neutral` for the text color, `accent` for the theme's accent | string | `"neutral"` | |
| font | The font for all text, or empty for Qt's default font | string | `"Google Sans Flex"` | |
| elementCorners | The corner radius of shapes like the workspace dots: `round`, `auto` or a radius in pixels, see below | string or float | `"round"` | [0 - ...] |

**elementCorners**

- `round` rounds the corners fully, so a square becomes a circle and a longer shape a pill.
- `auto` takes the window's corner radius as Hyprland draws it. When the element's size limits the radius, it reduces powers above 2 toward 2 to preserve the corner's diagonal cut.

### Extension

#### Theme

The `[extension.theme.<id>]` table customizes a theme's resources. Disabled paths match the declarations in its manifest. Added ones are written as in [Paths](#paths).

Use `[extension.theme."*"]` to set values for every theme. A setting for an individual theme replaces that key's wildcard value, including arrays.

| Name | Description | Type | Default |
|---|---|---|---|
| disabledScripts | Scripts to skip | string array | `[]` |
| addedScripts | Scripts to run after the theme's own scripts | string array | `[]` |
| disabledTemplates | Templates to skip | string array | `[]` |
| addedTemplates | Templates to add or replace by output filename | string array | `[]` |

### Locale

| Name | Description | Type | Default |
|---|---|---|---|
| hourFormat | The clock format: `12`, `24`, or `auto` to follow your locale | string | `"auto"` |

### Surface

| Name | Description | Type | Default | Limits |
|---|---|---|---|---|
| orientation | The screen edge the bar sits on: `top`, `right`, `bottom` or `left` | string | `"left"` | |
| opacity | How opaque the surface is: `theme` for the theme's own value, or a number | string or float | `"theme"` | [0 - 1] |
| blur | Blurs what's behind the surface | bool | `true` | |
| panelCorners | Also rounds the opening's corners at the ends of the bar when the frame is off | bool | `false` | |

### Frame

| Name | Description | Type | Default | Limits |
|---|---|---|---|---|
| enabled | Draws the frame around the screen | bool | `true` | |
| width | The frame's width in pixels, no thicker than the bar | int | `6` | [1 - 40] |

### Bar

| Name | Description | Type | Default | Limits |
|---|---|---|---|---|
| enabled | Draws the bar | bool | `true` | |
| clockDate | Shows the day of the month after the time | bool | `false` | |
| clockSeconds | Shows the seconds | bool | `false` | |
| logo | The logo at the start of the bar: `distro` for your system's, or the path of an image, see below | string | `"distro"` | |
| logoMonochrome | Draws your own logo image in a single theme color | bool | `false` | |
| trayMonochrome | Draws tray icons in a single theme color | bool | `false` | |
| workspacesStyle | How workspaces look: `dots` | string | `"dots"` | |
| workspacesShown | How many workspaces the bar shows at once, paging to the active one, or `0` to hide them | int | `5` | [0 - 20] |
| workspacesTotal | The highest workspace number the bar shows, or `0` for no limit, though an active workspace past it still shows | int | `10` | [0 - ...] |
| workspacesEmpty | Workspaces without windows: `show` them, `hide` them except the active one, or `dim` them | string | `"show"` | |
| workspacesDotsAnimation | How the active dot moves: `caterpillar` crawls to the new dot, `expand` stretches the active dot into a pill | string | `"caterpillar"` | |
| workspacesUrgentHighlight | Highlights workspaces with a window that asks for attention | bool | `true` | |

**logo**

- `distro` draws the logo of the system Lonerism runs on, found by the `ID` in its os-release, or Tux when Lonerism has no logo for that system.
- A path, written as in [Paths](#paths), draws your own image. Without a file there, the logo is Tux.

Lonerism's logos are drawn in a single theme color. Your own image keeps its colors and gets the corners of `elementCorners`; with `logoMonochrome`, it is drawn in the theme color instead, and only its shape shows.
