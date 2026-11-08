pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Fusion
import Rigs

ApplicationWindow {
    id: root

    // After "--", tests/rig.sh passes the rig to open, empty for the first,
    // then the path of every rig.
    readonly property list<string> _arguments: Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
    readonly property list<string> rigs: root._arguments.slice(1)
    property string current: root._arguments[0] || root.rigs[0] || ""

    readonly property Component _scene: root.current ? Qt.createComponent(Qt.resolvedUrl(`${root.current}.qml`)) : null
    readonly property Rig _rig: sceneLoader.item instanceof Rig ? sceneLoader.item : null

    width: 1200
    height: 700
    visible: true
    title: "Lonerism rigs"

    ListModel {
        id: rigModel

        Component.onCompleted: {
            for (const path of root.rigs) {
                const slash = path.lastIndexOf("/");
                rigModel.append({
                    path: path,
                    group: slash < 0 ? "" : path.slice(0, slash),
                    name: path.slice(slash + 1)
                });
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        ListView {
            Layout.preferredWidth: 200
            Layout.fillHeight: true
            clip: true
            model: rigModel

            section.property: "group"
            section.delegate: Label {
                required property string section

                leftPadding: 8
                topPadding: 8
                bottomPadding: 4
                text: section
                font.bold: true
            }

            delegate: ItemDelegate {
                required property string path
                required property string name

                width: ListView.view.width
                leftPadding: 20
                text: name
                highlighted: path === root.current
                onClicked: root.current = path
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 8

                Label {
                    Layout.fillWidth: true
                    text: root.current || "no rigs"
                    font.bold: true
                }

                Button {
                    text: "Reset"
                    enabled: sceneLoader.item !== null
                    onClicked: {
                        sceneLoader.active = false;
                        sceneLoader.active = true;
                    }
                }
            }

            Flickable {
                id: view

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                // Drags go to the scene's own mouse areas.
                interactive: false
                contentWidth: Math.max(view.width, sceneLoader.width)
                contentHeight: Math.max(view.height, sceneLoader.height)

                // As needed, a bar shows only while the view moves, and this
                // one never does.
                ScrollBar.horizontal: ScrollBar {
                    policy: view.contentWidth > view.width ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }
                ScrollBar.vertical: ScrollBar {
                    policy: view.contentHeight > view.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }

                Loader {
                    id: sceneLoader

                    x: Math.max(0, (view.width - width) / 2)
                    y: Math.max(0, (view.height - height) / 2)
                    sourceComponent: root._scene
                }

                Label {
                    anchors.centerIn: parent
                    visible: root._scene !== null && root._scene.status === Component.Error
                    text: root._scene?.errorString() ?? ""
                }
            }
        }

        ScrollView {
            Layout.preferredWidth: 260
            Layout.fillHeight: true

            ColumnLayout {
                width: 244
                spacing: 8

                Label {
                    Layout.topMargin: 8
                    visible: root._rig === null || root._rig.controls.length === 0
                    text: "no controls"
                }

                Repeater {
                    model: root._rig?.controls ?? []

                    delegate: RowLayout {
                        id: row

                        required property Control modelData

                        Layout.fillWidth: true
                        Layout.topMargin: 8

                        Label {
                            Layout.preferredWidth: 100
                            visible: row.modelData.kind !== Control.Button
                            text: row.modelData.name
                            wrapMode: Text.Wrap
                        }

                        Button {
                            Layout.fillWidth: true
                            visible: row.modelData.kind === Control.Button
                            text: row.modelData.name
                            onClicked: row.modelData.activated(undefined)
                        }

                        Switch {
                            visible: row.modelData.kind === Control.Switch
                            checked: row.modelData.value === true
                            // Toggling assigns `checked`; the binding comes
                            // back so the scene stays its source.
                            onToggled: {
                                row.modelData.activated(checked);
                                checked = Qt.binding(() => row.modelData.value === true);
                            }
                        }

                        ComboBox {
                            Layout.fillWidth: true
                            visible: row.modelData.kind === Control.Choice
                            model: row.modelData.choices
                            currentIndex: row.modelData.kind === Control.Choice ? row.modelData.value : -1
                            onActivated: index => {
                                row.modelData.activated(index);
                                currentIndex = Qt.binding(() => row.modelData.value);
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            visible: row.modelData.kind === Control.Reading
                            text: row.modelData.kind === Control.Reading ? String(row.modelData.value) : ""
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }
}
