import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume as Audio

ScrollView {
    id: shelf
    contentWidth: availableWidth
    implicitHeight: Math.min(groups.implicitHeight, Kirigami.Units.gridUnit * 12)
    clip: true

    ColumnLayout {
        id: groups
        width: shelf.availableWidth
        DeviceGroup {
            title: i18n("Output")
            muteLabel: i18n("Mute output")
            deviceModel: Audio.SinkModel {}
            currentDevice: Audio.PreferredDevice.sink
        }
        DeviceGroup {
            title: i18n("Microphone")
            muteLabel: i18n("Mute microphone")
            deviceModel: Audio.SourceModel {}
            currentDevice: Audio.PreferredDevice.source
        }
    }

    component DeviceGroup: ColumnLayout {
        id: group
        required property string title
        required property string muteLabel
        required property var deviceModel
        required property var currentDevice
        Layout.fillWidth: true
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: group.title
                font.bold: true
            }
            CheckBox {
                text: i18n("Mute")
                Accessible.name: group.muteLabel
                enabled: !!group.currentDevice && choices.count > 0
                checked: enabled && group.currentDevice.muted
                onClicked: group.currentDevice.muted = checked
            }
        }
        Repeater {
            id: choices
            model: Audio.PulseObjectFilterModel {
                sourceModel: group.deviceModel
                filterOutInactiveDevices: true
            }
            DeviceChoice {
                required property var model
                readonly property var device: model.PulseObject
                Layout.fillWidth: true
                text: device.description || device.name
                selectedDevice: device.default
                selectionText: i18n("Default")
                onClicked: device.default = true
            }
        }
        Label {
            visible: choices.count === 0
            text: i18n("No devices available")
            opacity: 0.7
        }
    }
}
