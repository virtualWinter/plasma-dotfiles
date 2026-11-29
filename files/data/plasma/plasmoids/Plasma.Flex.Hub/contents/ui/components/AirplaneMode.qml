import QtQuick
import QtQuick.Controls
import org.kde.plasma.networkmanagement as NM
import "../lib" as Lib

Item {
    property bool mouseAreaActive: false
    NM.Handler { id: handler }
    Lib.Card { anchors.fill: parent }
    SwitchDelegate {
        anchors.fill: parent
        leftPadding: 12
        rightPadding: 12
        text: i18n("Airplane mode")
        icon.name: checked ? "network-flightmode-on" : "network-flightmode-off"
        background: null
        enabled: parent.mouseAreaActive
        checked: NM.Configuration.airplaneModeEnabled
        onClicked: {
            handler.enableAirplaneMode(checked)
            NM.Configuration.airplaneModeEnabled = checked
        }
    }
}
