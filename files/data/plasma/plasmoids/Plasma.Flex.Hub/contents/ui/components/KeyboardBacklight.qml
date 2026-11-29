import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.private.brightnesscontrolplugin as Power
import "../lib" as Lib

Item {
    id: tile
    property bool mouseAreaActive: false
    Power.KeyboardBrightnessControl { id: light }
    readonly property string level: !light.isBrightnessAvailable ? i18n("Unavailable")
        : light.brightness === 0 ? i18n("Off")
        : light.brightness === light.brightnessMax ? i18n("High")
        : light.brightnessMax === 2 ? i18n("Low")
        : i18n("%1%", Math.round(100 * light.brightness / light.brightnessMax))

    Lib.Card { anchors.fill: parent }
    ToolButton {
        id: button
        anchors.fill: parent
        padding: 2
        enabled: tile.mouseAreaActive && light.isBrightnessAvailable && light.brightnessMax > 0
        Accessible.name: i18n("Keyboard backlight: %1", tile.level)
        ToolTip.text: i18n("Cycle keyboard backlight")
        ToolTip.visible: hovered
        background: Rectangle {
            radius: 3
            color: Kirigami.Theme.highlightColor
            opacity: button.visualFocus || button.down ? 0.16 : 0
        }
        contentItem: Item {
            Column {
                anchors.centerIn: parent
                spacing: 2
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Kirigami.Icon {
                        width: 24
                        height: width
                        source: Qt.resolvedUrl("../../images/keyboard-backlight.svg")
                        isMask: true
                        color: Kirigami.Theme.textColor
                        Kirigami.Icon {
                            anchors.fill: parent
                            source: Qt.resolvedUrl("../../images/keyboard-backlight-rays.svg")
                            isMask: true
                            color: Kirigami.Theme.highlightColor
                            opacity: light.brightnessMax > 0 ? light.brightness / light.brightnessMax : 0
                        }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: light.isBrightnessAvailable ? tile.level : "—"
                        font: Kirigami.Theme.smallFont
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Plasmoid.configuration.labelsToggles
                    text: i18n("Backlight")
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                }
            }
        }
        onClicked: light.brightness = (light.brightness + 1) % (light.brightnessMax + 1)
    }
}
