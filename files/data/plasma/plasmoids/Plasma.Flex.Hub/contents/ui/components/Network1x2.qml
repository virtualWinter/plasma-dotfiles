import QtQuick
import QtQuick.Controls
import org.kde.plasma.networkmanagement as NM
import org.kde.kcmutils

ConnectivityCard {
    SourceNetwork { id: network }
    NM.WirelessStatus { id: wireless }
    title: i18n("Network")
    statusText: wireless.wifiSSID || (network.activeConnection ? i18n("Connected") :
                network.enabledConnections.wirelessEnabled ? i18n("Not connected") : i18n("Wi-Fi off"))
    iconName: network.icon
    headerSwitch: Switch {
        Accessible.name: i18n("Wi-Fi")
        enabled: network.availableDevices.wirelessDeviceAvailable && network.enabledConnections.wirelessHwEnabled
        checked: enabled && network.enabledConnections.wirelessEnabled
        onClicked: network.handler.enableWireless(checked)
    }
    details: Column {
        ListView {
            id: networks
            width: parent.width
            height: Math.min(contentHeight, 144)
            clip: true
            model: network.appletProxyModel
            ScrollBar.vertical: ScrollBar {}
            delegate: DeviceChoice {
                required property var model
                width: ListView.view.width
                text: model.Name
                icon.name: model.ConnectionIcon
                selectedDevice: model.ConnectionState === NM.Enums.Activated
                selectionText: i18n("Connected")
                enabled: selectedDevice || model.ConnectionState === NM.Enums.Deactivated
                onClicked: {
                    if (selectedDevice)
                        network.handler.deactivateConnection(model.ConnectionPath, model.DevicePath)
                    else if (model.Uuid)
                        network.handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                    else
                        network.handler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                }
            }
        }
        ToolButton {
            text: i18n("Settings…")
            icon.name: "configure"
            onClicked: KCMLauncher.openSystemSettings("kcm_networkmanagement")
        }
    }
}
