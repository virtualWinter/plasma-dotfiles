import QtQuick
import "../lib" as Lib
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    property bool mouseAreaActive: false
    property bool nightLight: Plasmoid.configuration.nightMode

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            title: i18n("Night Light")
            checked: nightLight
            itemIcon: nightLight ? "redshift-status-on" : "redshift-status-off"
            onIconClicked: function() {
                Plasmoid.configuration.nightMode = !nightLight
                if (control) {
                    control.nightMode()
                }
            }
        }
    }
}
