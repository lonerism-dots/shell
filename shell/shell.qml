//@ pragma DefaultEnv QSG_DISTANCEFIELD_ANTIALIASING = gray
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma Env QS_CRASHREPORT_URL=https://github.com/lonerism-dots/lonerism/issues/new?template=crash.yml
//@ pragma UseQApplication

// #TODO(popups): drop UseQApplication once the tray's menu is the shell's own
// popup; Qt's platform menus need it.
import QtQuick
import Quickshell
import qs.modules.core

ShellRoot {
    Core {}
}
