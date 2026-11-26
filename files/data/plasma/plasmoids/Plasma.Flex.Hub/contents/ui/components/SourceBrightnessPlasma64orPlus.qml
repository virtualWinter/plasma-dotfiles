import QtQuick
import QtQuick.Layouts

import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.workspace.dbus as DBus

Item {
    id: root

    property int realValueSlider: 0
    property var mainScreen: displayModelConnections.screenBrightnessInfo[0]
    property var valueSlider: mainScreen && mainScreen.maxBrightness > 0
                              ? Math.round(mainScreen.brightness / mainScreen.maxBrightness * 100)
                              : 0
    property var maxSlider: 100
    readonly property int brightnessMin: 1

    property bool activeNightLight: nightLightControl.inhibited
    property bool runningNightToggle: nightLightControl.running

    signal nightMode

    ScreenBrightnessControl {
        id: screenBrightnessControl
    }

    Connections {
        id: displayModelConnections
        target: screenBrightnessControl.displays
        property var screenBrightnessInfo: []

        function update() {
            const [displayNameRole, labelRole, brightnessRole, maxBrightnessRole] =
                ["displayName", "label", "brightness", "maxBrightness"].map(
                    (roleName) => target.KItemModels.KRoleNames.role(roleName));

            screenBrightnessInfo = [...Array(target.rowCount()).keys()].map((i) => {
                const modelIndex = target.index(i, 0);
                return {
                    displayName: target.data(modelIndex, displayNameRole),
                    label: target.data(modelIndex, labelRole),
                    brightness: target.data(modelIndex, brightnessRole),
                    maxBrightness: target.data(modelIndex, maxBrightnessRole)
                };
            });
        }
        Component.onCompleted: update()
        function onDataChanged() { update(); }
        function onModelReset() { update(); }
        function onRowsInserted() { update(); }
        function onRowsMoved() { update(); }
        function onRowsRemoved() { update(); }
    }

    onRealValueSliderChanged: {
        if (!mainScreen) {
            return;
        }
        const raw = Math.round(realValueSlider * mainScreen.maxBrightness / 100);
        if (raw !== mainScreen.brightness) {
            screenBrightnessControl.setBrightness(mainScreen.displayName, raw);
        }
    }

    DBus.Properties {
        id: nightLightControl
        busType: DBus.BusType.Session
        service: "org.kde.KWin.NightLight"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"

        readonly property bool available: Boolean(properties.available)
        readonly property bool enabled: Boolean(properties.enabled)
        readonly property bool running: Boolean(properties.running)
        readonly property bool inhibited: Boolean(properties.inhibited)
        readonly property bool inhibitedFromApplet: NightLightInhibitor.inhibited
        readonly property bool transitioning: properties.currentTemperature != properties.targetTemperature
        readonly property bool hasSwitchingTimes: properties.mode != 3
        readonly property bool togglable: !inhibited || inhibitedFromApplet
    }

    onNightMode: {
        NightLightInhibitor.toggleInhibition()
    }
}
