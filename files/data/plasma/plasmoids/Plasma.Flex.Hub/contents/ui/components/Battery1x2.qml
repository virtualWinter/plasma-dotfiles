import QtQuick
import org.kde.plasma.private.battery
import "../lib" as Lib

Item {
    property bool mouseAreaActive:  false

    property bool hasBattery: batteryControl.hasBatteries
    property bool batteryChargid: batteryControl.state === BatteryControlModel.Charging
    property int percent: !hasBattery ? 100: batteryControl.percent

    BatteryControlModel {
        id: batteryControl

        readonly property int remainingTime: batteryControl.smoothedRemainingMsec
        readonly property bool isSomehowFullyCharged: batteryControl.pluggedIn && batteryControl.state === BatteryControlModel.FullyCharged
    }

    function determineIcon(value) {
        var icon = "";
        if (value < 10) {
            icon = "battery-000-symbolic";
        } else if (value < 20) {
            icon = "battery-010-symbolic";
        } else if (value < 30) {
            icon = "battery-020-symbolic";
        } else if (value < 40) {
            icon = "battery-030-symbolic";
        } else if (value < 50) {
            icon = "battery-040-symbolic";
        } else if (value < 60) {
            icon = "battery-050-symbolic";
        } else if (value < 70) {
            icon = "battery-060-symbolic";
        } else if (value < 80) {
            icon = "battery-070-symbolic";
        } else if (value < 90) {
            icon = "battery-080-symbolic";
        } else if (value < 100) {
            icon = "battery-090-symbolic";
        } else {
            icon = "battery-100-symbolic";
        }

        if (batteryChargid) {
            return icon + "-charging-symbolic"
        } else {
            return icon + "-symbolic"
        }

    }

    Lib.Card {
        width: parent.width
        height: parent.height

        property bool mouseAreaActive:  parent.mouseAreaActive

        Lib.Item {
            id: item
            width: parent.width
            height: parent.height
            activeSub: true
            smallMode: false
            isMaskIcon: true
            checked: batteryChargid
            title: i18n("Battery")
            sub: percent + "%"
            bubble: false
            itemIcon:  determineIcon(percent)
        }
    }
}
