import QtQuick
import QtQuick.Effects
import qs.components
import qs.modules.bar
import qs.services

BarItem {
    id: root

    readonly property int size: root.available

    readonly property list<string> _shipped: ["arch", "artix", "fedora", "linux", "nixos", "void"]
    readonly property string _choice: Config.value("bar.logo") ?? "distro"

    // #TODO(monochrome) The description is in the comment with the same marker
    // in shell/modules/bar/end/TrayIcon.qml.
    readonly property bool _monochrome: Config.value("bar.logoMonochrome") ?? false
    readonly property string _path: root._choice.startsWith("/") ? root._choice : `${Paths.appConfig}/${root._choice}`
    readonly property bool _own: root._choice !== "distro" && Files.isFile(root._path)
    readonly property string _shippedId: root._choice === "distro" && root._shipped.includes(SysInfo.productType) ? SysInfo.productType : "linux"
    readonly property url _source: root._own ? `file://${root._path.split("/").map(encodeURIComponent).join("/")}` : Qt.resolvedUrl(`../../../assets/distro-logos/${root._shippedId}.svg`)
    readonly property bool _tinted: !root._own || root._monochrome

    implicitWidth: root.size
    implicitHeight: root.size

    Image {
        id: shape

        anchors.fill: parent
        source: root._source
        sourceSize: Qt.size(root.size, root.size)
        fillMode: root._tinted ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        visible: false
    }

    Rectangle {
        id: fill

        anchors.fill: parent
        color: Theme.content.primary
        visible: false
    }

    Box {
        id: corners

        anchors.fill: parent
        color: fill.color
        layer.enabled: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: root._tinted ? fill : shape
        maskEnabled: true
        maskSource: root._tinted ? shape : corners
        // Follows the mask's alpha, keeping its antialiased edge.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
