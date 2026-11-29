import QtQuick
import QtQuick.Controls
import org.kde.bluezqt as BluezQt
import org.kde.plasma.private.bluetooth as PlasmaBt
import org.kde.kcmutils
import "../js/funcs.js" as Funcs

ConnectivityCard {
    readonly property QtObject btManager: BluezQt.Manager
    title: i18n("Bluetooth")
    statusText: Funcs.getBtDevice()
    iconName: btManager.bluetoothOperational ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
    details: Column {
        Switch {
            text: i18n("Bluetooth")
            enabled: btManager.adapters.length > 0 || btManager.bluetoothBlocked
            checked: btManager.bluetoothOperational
            onClicked: {
                btManager.bluetoothBlocked = !checked
                for (const adapter of btManager.adapters) adapter.powered = checked
            }
        }
        ListView {
            width: parent.width
            height: Math.min(contentHeight, 144)
            clip: true
            model: PlasmaBt.DevicesProxyModel {
                hideBlockedDevices: true
                sourceModel: btManager.bluetoothOperational ? PlasmaBt.SharedDevicesStateProxyModel : null
            }
            ScrollBar.vertical: ScrollBar {}
            delegate: ItemDelegate {
                required property var model
                width: ListView.view.width
                text: model.DeviceFullName
                icon.name: model.Icon
                highlighted: model.Connected
                enabled: !model.Connecting
                ToolTip.visible: hovered
                ToolTip.text: text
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
