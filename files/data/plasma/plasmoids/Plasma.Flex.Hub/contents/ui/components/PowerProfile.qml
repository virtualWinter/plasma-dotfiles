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
            Accessible.name: i18n("Performance mode, current profile: %1", root.profileLabel)
            onIconClicked: function() {
                if (!root.supported) {
                    return
                }
                powerProfiles.setProfile(root.active === "performance" ? "balanced" : "performance")
            }
        }
    }
}
