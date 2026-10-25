//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING = gray
//@ pragma UseQApplication
// #TODO (popups): drop UseQApplication once the tray's menu is the shell's own
// popup; Qt's platform menus need it.
import QtQuick
import Quickshell
import qs.modules.drawers

ShellRoot {
    Drawers {}
}
