import QtQuick
import QtQuick.Controls
import org.kde.plasma.networkmanagement as NM
import org.kde.kcmutils

ConnectivityCard {
    SourceNetwork { id: network }
    title: i18n("Network")
    statusText: network.activeConnection ? i18n("Connected") : i18n("Disconnected")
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
            delegate: ItemDelegate {
                required property var model
                width: ListView.view.width
                text: model.Name
                icon.name: model.ConnectionIcon
                highlighted: model.ConnectionState === NM.Enums.Activated
                enabled: highlighted || model.ConnectionState === NM.Enums.Deactivated
                ToolTip.visible: hovered
                ToolTip.text: text
                onClicked: {
                    if (highlighted)
                        network.handler.deactivateConnection(model.ConnectionPath, model.DevicePath)
                    else if (model.Uuid)
                        network.handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                    else
                        network.handler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                }
            }
        }
        ToolButton {
            text: i18n("Airplane mode")
            checkable: true
            checked: NM.Configuration.airplaneModeEnabled
            onClicked: {
                network.handler.enableAirplaneMode(checked)
                NM.Configuration.airplaneModeEnabled = checked
            }
        }
        ToolButton {
            text: i18n("Settings…")
            icon.name: "configure"
            onClicked: KCMLauncher.openSystemSettings("kcm_networkmanagement")
        }
    }
}
