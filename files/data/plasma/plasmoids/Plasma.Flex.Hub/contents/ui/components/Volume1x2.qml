import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume as Audio
import "../lib" as Lib

Item {
    property bool mouseAreaActive:  false
    Lib.Card {
        width: parent.width
        height: parent.height

        SourceVolume {
            id: vol
        }
        Column {
            anchors.centerIn: parent
            width: parent.width - 24
            spacing: 5

            Item {
                width: parent.width
                height: name.implicitHeight

                Kirigami.Heading {
                    id: name
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: textConstants.volume
                    font.weight: Font.DemiBold
                    level: 5
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(slider.value) + "%"
                    color: Kirigami.Theme.textColor
                    opacity: 0.55
                    font: Kirigami.Theme.smallFont
                }
            }

            RowLayout {
                width: parent.width
                height: slider.implicitHeight
                spacing: Kirigami.Units.smallSpacing
                enabled: mouseAreaActive

                ThemeSlider {
                    id: slider
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    value: vol.sliderValue
                    enabled: vol.sinkAvailable
                    snapMode: Slider.SnapAlways
                    onMoved: vol.sink.volume = value * vol.normalVolume / 100
                }
                ToolButton {
                    Layout.preferredWidth: slider.implicitHeight
                    Layout.preferredHeight: slider.implicitHeight
                    padding: 2
                    icon.name: "arrow-down"
                    text: i18n("Audio devices and mute controls")
                    display: AbstractButton.IconOnly
                    ToolTip.text: text
                    ToolTip.visible: hovered
                    onClicked: devices.popup()
                    Menu {
                        id: devices
                        DeviceMenu {
                            title: i18n("Output device")
                            deviceModel: Audio.SinkModel {}
                        }
                        DeviceMenu {
                            title: i18n("Input device")
                            deviceModel: Audio.SourceModel {}
                        }
                        MenuSeparator {}
                        MenuItem {
                            text: i18n("Mute output")
                            checkable: true
                            enabled: vol.sinkAvailable
                            checked: enabled && vol.sink.muted
                            onTriggered: vol.sink.muted = checked
                        }
                        MenuItem {
                            text: i18n("Mute microphone")
                            checkable: true
                            enabled: !!Audio.PreferredDevice.source
                            checked: enabled && Audio.PreferredDevice.source.muted
                            onTriggered: Audio.PreferredDevice.source.muted = checked
                        }
                    }
                }
            }
        }

    }

    component DeviceMenu: Menu {
        id: deviceMenu
        required property var deviceModel
        enabled: entries.count > 0
        Instantiator {
            id: entries
            model: Audio.PulseObjectFilterModel {
                sourceModel: deviceMenu.deviceModel
                filterOutInactiveDevices: true
            }
            delegate: MenuItem {
                required property var model
                readonly property var device: model.PulseObject
                text: device.description || device.name
                checkable: true
                checked: device.default
                onTriggered: device.default = true
            }
            onObjectAdded: (index, object) => deviceMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => deviceMenu.removeItem(object)
        }
    }
}
