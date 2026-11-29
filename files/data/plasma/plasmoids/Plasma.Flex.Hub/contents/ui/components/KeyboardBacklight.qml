import QtQuick
import QtQuick.Controls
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
    Lib.MiniButton {
        anchors.fill: parent
        enabled: tile.mouseAreaActive && light.isBrightnessAvailable && light.brightnessMax > 0
        title: i18n("Keyboard")
        itemIcon: "input-keyboard"
        checked: enabled && light.brightness > 0
        Accessible.name: i18n("Keyboard backlight: %1", tile.level)
        ToolTip.text: Accessible.name
        ToolTip.visible: hover.hovered
        HoverHandler { id: hover }
        onIconClicked: function() {
            light.brightness = (light.brightness + 1) % (light.brightnessMax + 1)
        }
    }
}
