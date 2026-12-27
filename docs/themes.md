# Themes

`[appearance] theme` in your [config](configuration.md) picks a theme by its ID, the `id` in its manifest. The official themes are extensions from the [official-extensions](https://github.com/lonerism-dots/official-extensions) repository:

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

> [!WARNING]
> A theme can run code as you: its scripts run with your permissions, and its templates can put commands into the files your apps read. Enable only themes whose author you trust, and read their files first.

Extensions are registered in `$XDG_DATA_HOME/lonerism/extensions/extensions.toml`, normally `~/.local/share/lonerism/extensions/extensions.toml`. Each entry names an extension, its type and whether it's enabled. Put your theme's directory beside that file and register it:

```toml
[my-beautiful-theme]
type = "theme"
enabled = true
```

`enabled` is required: an extension runs only when you've said so.

The directory is named after its ID by default. To use a different directory, set `path` to a path relative to `extensions.toml`. For an extension distributed through Git, `source` records the repository URL and `revision` records the commit. A local extension needs neither.

Select the theme in `config.toml`:

```toml
[appearance]
theme = "my-beautiful-theme"
```

### The Manifest

The theme's `manifest.toml` describes the extension and lists its templates and scripts. Both lists use paths relative to the manifest's directory.

```toml
id = "my-beautiful-theme"
type = "theme"
name = "My Beautiful Theme"
author = "Author"
schemaVersion = 1
description = "It's a beautiful theme"

[theme]
templates = ["lonerism.toml.tpl"]
scripts = []
```

| Field | Required | What it is |
|---|---|---|
| id | yes | The extension ID from the registry |
| type | yes | `theme` |
| name | yes | The theme's name |
| author | yes | Who made it |
| schemaVersion | yes | The extension manifest format |
| description | no | A line about the extension |
| theme | yes | The theme's settings |
| templates | no | The theme's template files |
| scripts | no | The scripts to run after applying the theme |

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

Each theme declares the templates it supports. Added user templates win over declared templates with the same output filename. Placeholders without a matching string value remain as written.

Without a template, an app gets no theme. Lonerism uses its fallback colors when its own output is missing or invalid.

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

It has to give every role listed below. Additional keys are allowed and ignored by Lonerism.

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

## Customizing a Theme

Set the following keys in your config for the theme's ID. Disabled resources are named as they appear in its manifest. Added ones are paths, written as in [Paths](configuration.md#paths).

```toml
[extension.theme.my-beautiful-theme]
disabledTemplates = ["kitty.conf.tpl"]
addedTemplates = ["templates/kitty.conf.tpl"]
disabledScripts = ["reload-kitty.sh"]
addedScripts = ["scripts/reload-kitty.sh"]
```

Use `[extension.theme."*"]` to apply the same settings to every theme. An individual theme's setting takes precedence over that key's wildcard value.

## Scripts

An app reads its file only where it looks for it, and often only when it starts. Theme scripts run after the generated files are published, so a script can link a file where its app looks and tell the app to read it again.

Each script runs as a program and must be executable with a shebang. The enabled scripts in the manifest run in their declared order, followed by the added user scripts in their declared order. If the files are made again while a script runs, that script finishes, and the new list starts from the top. A script that fails, can't start, or isn't there gets you a notification.

If the selected theme is disabled or missing, the config uses its default theme. If that theme is unavailable or the selected theme's manifest is invalid, Lonerism clears the generated files and uses its fallback colors.
