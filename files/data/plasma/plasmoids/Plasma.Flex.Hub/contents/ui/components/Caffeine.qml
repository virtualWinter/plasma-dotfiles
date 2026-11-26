import QtQuick
import "../lib" as Lib
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.batterymonitor

Item {
    id: root

    InhibitionControl {
        id: inhibitionControl
    }

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            title: i18n("Caffeine")
            checked: inhibitionControl.hasInhibition
            itemIcon: inhibitionControl.hasInhibition ? "caffeine-cup-full" : "caffeine-cup-empty"
            onIconClicked: function() {
                if (inhibitionControl.hasInhibition) {
                    inhibitionControl.uninhibit()
                } else {
                    inhibitionControl.inhibit(i18n("Caffeine enabled from the control centre"))
                }
            }
        }
    }
}
