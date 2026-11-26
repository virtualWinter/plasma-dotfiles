import QtQuick
import "../js/funcs.js" as Funcs
import "../lib" as Lib
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

Item {
    id: root

    property bool dndActive: Funcs.checkInhibition()

    NotificationManager.Settings {
        id: notificationSettings
    }

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.Item {
            width: parent.width
            height: parent.height
            activeSub: true
            smallMode: false
            isMaskIcon: true
            checked: root.dndActive
            title: textConstants.fullDnd
            sub: root.dndActive ? i18n("On") : i18n("Off")
            itemIcon: root.dndActive ? "notifications-disabled" : "notifications"
            onIconClicked: function() {
                Funcs.toggleDnd()
            }
        }
    }
}
