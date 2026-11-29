import QtQuick
import org.kde.plasma.networkmanagement as NM
import "../lib" as Lib

Item {
    property bool mouseAreaActive: false
    NM.Handler { id: handler }
    Lib.Card { anchors.fill: parent }
    Lib.MiniButton {
        anchors.fill: parent
        title: i18n("Airplane")
        itemIcon: "network-flightmode-on"
        enabled: parent.mouseAreaActive
        checked: NM.Configuration.airplaneModeEnabled
        onIconClicked: function() {
            const next = !checked
            handler.enableAirplaneMode(next)
            NM.Configuration.airplaneModeEnabled = next
        }
    }
}
