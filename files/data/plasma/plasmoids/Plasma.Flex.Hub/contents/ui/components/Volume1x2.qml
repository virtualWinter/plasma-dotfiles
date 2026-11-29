import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../lib" as Lib

Item {
    id: volumeTile
    property bool devicesExpanded: false
    signal toggleDevices()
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
                    icon.name: volumeTile.devicesExpanded ? "arrow-up" : "arrow-down"
                    text: i18n("Audio devices and mute controls")
                    display: AbstractButton.IconOnly
                    ToolTip.text: text
                    ToolTip.visible: hovered
                    Accessible.expanded: volumeTile.devicesExpanded
                    onClicked: volumeTile.toggleDevices()
                }
            }
        }

    }

}
