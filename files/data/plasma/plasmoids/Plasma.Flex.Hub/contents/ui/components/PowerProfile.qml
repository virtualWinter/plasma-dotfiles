import QtQuick
import org.kde.plasma.private.batterymonitor
import "../lib" as Lib

Item {
    id: root
    property bool mouseAreaActive: false

    PowerProfilesControl {
        id: powerProfiles
    }

    readonly property string active: powerProfiles.activeProfile
    readonly property bool supported: powerProfiles.isPowerProfileDaemonInstalled
    readonly property var profileOrder: ["power-saver", "balanced", "performance"]
    readonly property string profileLabel: active === "performance" ? i18n("Performance")
        : active === "power-saver" ? i18n("Power Saver")
        : active === "balanced" ? i18n("Balanced")
        : i18n("Power")

    function profileIcon(profile) {
        if (profile === "performance") {
            return Qt.resolvedUrl("../../images/power-performance.svg")
        } else if (profile === "power-saver") {
            return Qt.resolvedUrl("../../images/power-saver.svg")
        }
        return Qt.resolvedUrl("../../images/power-balanced.svg")
    }

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            title: root.profileLabel
            checked: root.supported && root.active === "performance"
            itemIcon: root.profileIcon(root.active)
            Accessible.name: i18n("Power profile, currently %1. Activate to switch to the next profile.", root.profileLabel)
            onIconClicked: function() {
                if (!root.supported) {
                    return
                }
                var order = root.profileOrder
                var index = order.indexOf(root.active)
                powerProfiles.setProfile(order[(index + 1) % order.length])
            }
        }
    }
}
