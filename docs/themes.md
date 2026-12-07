# Themes

`[appearance] theme` in your [config](configuration.md) picks a theme by its ID, the `id` in its manifest. Lonerism has these built in:

| ID | Scheme |
|---|---|
| `catppuccin-latte` | light |
| `catppuccin-mocha` | dark |
| `dracula` | dark |
| `everforest-dark` | dark |
| `everforest-light` | light |
| `flexoki-dark` | dark |
| `flexoki-light` | light |
| `gruvbox-dark` | dark |
| `gruvbox-light` | light |
| `kanagawa-lotus` | light |
| `kanagawa-wave` | dark |
| `nord` | dark |
| `one-dark` | dark |
| `rose-pine` | dark |
| `rose-pine-dawn` | light |
| `solarized-dark` | dark |
| `solarized-light` | light |
| `tokyo-night` | dark |
| `tokyo-night-day` | light |

That's 8 light themes and 11 dark ones in total. Of these, I like Gruvbox and Flexoki the most.

## How a Theme Gets to Apps

A theme doesn't color anything by itself. It gives colors to templates, and each template makes one file for one app. Lonerism is one of those apps: its colors come from `lonerism.toml.tpl` like any other app's come from its own template. Every file a template makes lands in `$XDG_STATE_HOME/lonerism/current/theme/`, which is `~/.local/state/lonerism/current/theme/` unless you've set `XDG_STATE_HOME`.

## Your Own Theme

Your own theme is a directory in `$XDG_CONFIG_HOME/lonerism/themes/`. Its `manifest.json` says what the theme is, and `colors.toml`, which a theme can do without, gives its colors. The `id` in the manifest is the theme's ID, and that's what you write in `[appearance] theme`, whatever the directory is called. A theme with `"id": "my-beautiful-theme"` is applied with:

```toml
[appearance]
theme = "my-beautiful-theme"
```

The examples below are complete files you can start from.

### The Manifest

```json
{
    "id": "my-beautiful-theme",
    "name": "My Beautiful Theme",
    "version": "1.0.0",
    "schemaVersion": 2,
    "scheme": "dark",
    "author": "Author",
    "description": "It's a beautiful theme"
}
```

| Field | Required | What it is |
|---|---|---|
| id | yes | The theme's ID: lowercase English letters and digits, with hyphens between words |
| name | yes | The theme's name |
| version | yes | Your theme's version |
| schemaVersion | yes | The theme format the file is written |
| scheme | yes | `light` or `dark` |
| author | no | Who made it |
| description | no | A line about the theme |

### The Colors

`[colors]` gives each color a name and the text that goes into a template, written the way the apps want it. A color the apps want in more than one form gets a table, one entry per form, under names you choose:

```toml
[colors]
background = { hex = "#000000", rgb = "0, 0, 0" }
foreground = "#ffffff"
foregroundDim = "#999999"

accent = "#ffffff"
accentForeground = "#000000"

error = "#ffffff"
errorForeground = "#000000"
```

This list isn't fixed. You can add or remove any color your own templates need.

## Templates

A template is the file an app reads, with `{{ name }}` wherever a color goes, named after that file with `.tpl` added: `kitty.conf.tpl` makes `kitty.conf`. Each `{{ name }}` becomes the color's text as written, and `{{ name.form }}` one form of a color with a table, like `{{ background.rgb }}`. Anything around it stays as it is, so `{{ background.hex }}cc` gives `#000000cc`.

For each template, the first place that has it wins:

1. the theme's own directories, yours before the built-in one
2. `$XDG_CONFIG_HOME/lonerism/themes/.templates/`, your templates for every theme
3. the templates Lonerism ships

Without a template, an app gets no theme. Lonerism takes the default theme's colors when its own file is missing, and when the file has an error, you also get a notification.

### Lonerism's Template

`lonerism.toml.tpl` gives every role Lonerism draws with. Each one is a color, or `{ color = "<color>", alpha = <0 to 1> }` for a translucent one:

```toml
[roles]
surface = { color = "{{ background }}", alpha = 0.95 }

contentPrimary = "{{ foreground }}"
contentSecondary = "{{ foregroundDim }}"
contentTertiary = { color = "{{ foreground }}", alpha = 0.5 }
contentQuaternary = { color = "{{ foreground }}", alpha = 0.25 }

backdropHover = { color = "{{ foreground }}", alpha = 0.08 }
backdropPress = { color = "{{ foreground }}", alpha = 0.1 }
backdropActive = { color = "{{ foreground }}", alpha = 0.16 }

accent = "{{ accent }}"
accentContent = "{{ accentForeground }}"

critical = "{{ error }}"
criticalContent = "{{ errorForeground }}"
```

It has to give every role:

| Role | What it colors |
|---|---|
| surface | The fill of the frame and the bar |
| contentPrimary | Text and icons, like the clock |
| contentSecondary | Less important text and icons, like the window title and the status icons |
| contentTertiary | Quiet marks, like inactive workspace dots |
| contentQuaternary | Marks quieter than `contentTertiary`, like empty workspace dots when `[bar] workspacesEmpty` is `dim` |
| backdropHover | The background of a hovered item |
| backdropPress | The background of a pressed item |
| backdropActive | The background of an active item |
| accent | Active elements, when `[appearance] colorStyle` is `accent` |
| accentContent | Text and icons on `accent` |
| critical | Errors and warnings |
| criticalContent | Text and icons on `critical` |

## Adding to a Theme

Directories whose manifests give the same ID make one theme. Each of your files replaces the built-in theme's file of the same name, the manifest included. Want Flexoki with a more transparent bar? Copy the manifest of `flexoki-dark` into a directory of yours, put your own `lonerism.toml.tpl` next to it, and the rest of Flexoki stays as it is.

> [!WARN] Warning
> If two of your directories with the same ID make no theme, and if it's the one you picked, you get a notification.

A directory without a `manifest.json` isn't a theme.

## Scripts

An app reads its file only where it looks for it, and often only when it starts. Scripts in `$XDG_CONFIG_HOME/lonerism/snippets/themes/` take care of that: they run each time the files are made, so a script can link a file where its app looks and tell the app to read it again.

`init.txt` in that directory names the scripts that run, one per line, in that order:

```text
first.sh
second.sh
```

Each script runs as a program, so it has to be executable and start with a shebang. If the files are made again while a script runs, that script finishes, and the list starts over from the top. A script that fails, can't start, or isn't there gets you a notification.
