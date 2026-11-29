import QtQuick
import QtQuick.Controls
import org.kde.bluezqt as BluezQt
import org.kde.plasma.private.bluetooth as PlasmaBt
import org.kde.kcmutils

ConnectivityCard {
    readonly property QtObject btManager: BluezQt.Manager
    title: i18n("Bluetooth")
    statusText: btManager.bluetoothOperational
                ? (btManager.connectedDevices[0]?.name || i18n("On · No devices"))
                : btManager.bluetoothBlocked || btManager.adapters.length ? i18n("Off") : i18n("Unavailable")
    iconName: btManager.bluetoothOperational ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
    headerSwitch: Switch {
        Accessible.name: i18n("Bluetooth")
        enabled: btManager.adapters.length > 0 || btManager.bluetoothBlocked
        checked: btManager.bluetoothOperational
        onClicked: {
            btManager.bluetoothBlocked = !checked
            for (const adapter of btManager.adapters) adapter.powered = checked
        }
    }
    details: Column {
        ListView {
            width: parent.width
            height: Math.min(contentHeight, 144)
            clip: true
            model: PlasmaBt.DevicesProxyModel {
                hideBlockedDevices: true
                sourceModel: btManager.bluetoothOperational ? PlasmaBt.SharedDevicesStateProxyModel : null
            }
            ScrollBar.vertical: ScrollBar {}
            delegate: DeviceChoice {
                required property var model
                width: ListView.view.width
                text: model.DeviceFullName
                icon.name: model.Icon
                selectedDevice: model.Connected
                selectionText: i18n("Connected")
                enabled: !model.Connecting
                onClicked: {
                    const call = model.Connected ? model.Device.disconnectFromDevice() : model.Device.connectToDevice()
                    PlasmaBt.SharedDevicesStateProxyModel.registerPendingCallForDeviceUbi(call, model.Ubi)
                }
            }
        }
        ToolButton {
            text: i18n("Pair device…")
            icon.name: "list-add"
            enabled: btManager.bluetoothOperational
            onClicked: PlasmaBt.LaunchApp.launchWizard()
        }
        ToolButton {
            text: i18n("Settings…")
            icon.name: "configure"
            onClicked: KCMLauncher.openSystemSettings("kcm_bluetooth")
        }
    }
}
