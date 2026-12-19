# Installation

For now, Lonerism runs only from a clone of the repository.

## What You Need

- Hyprland 0.56.0 or newer
- Quickshell
- Qt 6.7 or newer, with Qt Declarative
- Rust 1.99 or newer, a C++20 compiler and pkg-config
- fontconfig
- the Material Symbols Rounded font, in its variable version
- git

The ones below are optional. Each adds one feature, and the shell works fine without it.

| Program | Gives |
|---|---|
| libnotify | Notifications when something's wrong, like a bad value in your config. Without it, problems only reach the log |
| NetworkManager | The network icon in the bar |
| BlueZ | The Bluetooth icon in the bar |
| power-profiles-daemon | The power profile icon in the bar. Without it, the icon always shows the balanced profile |

## Running It

1. Clone the repository and go into it:

    ```sh
    git clone https://github.com/lonerism-dots/lonerism
    cd lonerism
    ```

2. Copy Lonerism's default font, Google Sans Flex, into your fonts directory:

    ```sh
    mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
    cp assets/GoogleSansFlex/GoogleSansFlex.ttf "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/"
    ```

    Skip it, and the shell still runs, just in another font.

3. For the first setup, copy the supplied extensions into your data directory:

    ```sh
    mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/lonerism"
    cp -r local/share/lonerism/extensions "${XDG_DATA_HOME:-$HOME/.local/share}/lonerism/"
    ```

4. Start the shell:

    ```sh
    tools/run.sh
    ```

`tools/run.sh` builds what it needs and starts the shell in the background. If the shell is already running, it leaves it alone.

## Stopping and Updating

Run these from the clone. To stop the shell:

```sh
qs kill -p "$PWD/shell"
```

To update, pull the changes, stop the shell and start it again:

```sh
git pull
qs kill -p "$PWD/shell"
tools/run.sh
```

The shell's log, where problems end up without libnotify, is one command away:

```sh
qs log -p "$PWD/shell"
```
