import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQuickControlsAddons
import org.kde.plasma.plasma5support as Plasma5Support
import "../lib" as Lib

Item {
    id: section
    property bool monitor: false
    property bool expanded: false
    property var status: null
    readonly property bool online: status?.BackendState === "Running"
    readonly property var peers: Object.values(status?.Peer || {})
    readonly property string address: status?.TailscaleIPs?.[0] || ""
    readonly property string tailnet: status?.CurrentTailnet?.Name || ""
    readonly property string account: status?.User?.[status?.Self?.UserID]?.LoginName || ""
    property var profiles: []
    property bool needsAuth: false
    property bool busy: false
    property string profileError: ""
    readonly property string listCommand: "tailscale switch --list --json"

    function loadProfiles(authorize) {
        if (busy) return
        busy = true
        profileError = ""
        profileCommands.connectSource((authorize ? "pkexec " : "") + listCommand)
    }
    function switchProfile(profile) {
        if (busy || !profile || profile.selected || !/^[a-fA-F0-9]+$/.test(profile.id)) return
        busy = true
        profileError = ""
        profileCommands.connectSource((needsAuth ? "pkexec " : "") + "tailscale switch " + profile.id)
    }
    Plasma5Support.DataSource {
        id: profileCommands
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source)
            section.busy = false
            if (source.endsWith(section.listCommand)) {
                section.profiles = []
                if (data["exit code"] === 0) {
                    try {
                        const rows = JSON.parse(data.stdout)
                        section.profiles = rows.map(p => Object.assign({}, p, {
                            label: p.tailnet === p.account ? p.account : p.tailnet + " · " + p.account
                        }))
                    } catch (error) { section.profileError = i18n("Could not read saved accounts.") }
                } else if (/access denied|permission denied/i.test(data.stderr || "")) {
                    section.needsAuth = true
                } else {
                    section.profileError = i18n("Could not load saved accounts.")
                }
            } else {
                if (data["exit code"] === 0) {
                    section.profiles = section.profiles.map(p => Object.assign({}, p, {selected: source.endsWith(" " + p.id)}))
                } else {
                    section.profileError = i18n("Switch failed or was cancelled.")
                    section.profiles = section.profiles.slice()
                }
                query.execute()
            }
        }
    }
    onExpandedChanged: if (expanded) loadProfiles(false)
    implicitHeight: column.implicitHeight + 12
    height: implicitHeight

    Lib.Executor {
        id: query
        command: "tailscale status --json"
        onValueChanged: {
            try { section.status = JSON.parse(value) }
            catch (error) { section.status = null }
        }
    }
    Timer {
        running: section.monitor
        interval: 10000
        repeat: true
        triggeredOnStart: true
        onTriggered: query.execute()
    }
    onMonitorChanged: if (!monitor) expanded = false
    KQuickControlsAddons.Clipboard { id: clipboard }
    Lib.Card { anchors.fill: parent }
    ColumnLayout {
        id: column
        x: 12
        y: 6
        width: parent.width - 24
        spacing: 4
        ToolButton {
            Layout.fillWidth: true
            Accessible.name: i18n("Tailscale details")
            Accessible.expanded: section.expanded
            onClicked: section.expanded = !section.expanded
            background: null
            padding: 0
            implicitHeight: Math.max(32, contentItem.implicitHeight + 4)
            contentItem: RowLayout {
                Kirigami.Icon {
                    source: "network-vpn-symbolic"
                    implicitWidth: 18
                    implicitHeight: 18
                    isMask: true
                    color: section.online ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: i18n("Tailscale"); font.weight: Font.DemiBold }
                    Label {
                        visible: section.tailnet !== ""
                        Layout.fillWidth: true
                        text: section.tailnet
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        opacity: 0.75
                        font: Kirigami.Theme.smallFont
                    }
                }
                Label {
                    text: section.online ? i18n("Connected") : section.status?.BackendState === "Stopped"
                          ? i18n("Disconnected") : section.status?.BackendState || i18n("Unavailable")
                    font: Kirigami.Theme.smallFont
                    color: section.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.textColor
                }
                Kirigami.Icon { source: section.expanded ? "arrow-up" : "arrow-down"; implicitWidth: 16; implicitHeight: 16 }
            }
        }
        RowLayout {
            visible: section.online
            Layout.fillWidth: true
            ToolButton {
                visible: section.address !== ""
                text: section.address
                icon.name: "edit-copy"
                icon.width: 14
                icon.height: 14
                font: Kirigami.Theme.smallFont
                Accessible.name: i18n("Copy Tailscale address: %1", section.address)
                onClicked: clipboard.content = section.address
            }
            Item { Layout.fillWidth: true }
            Label {
                text: i18n("%1/%2 peers online", section.peers.filter(p => p.Online).length, section.peers.length)
                font: Kirigami.Theme.smallFont
                opacity: 0.8
            }
        }
        Label {
            visible: section.expanded && section.account !== ""
            Layout.fillWidth: true
            text: i18n("Account: %1", section.account)
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WrapAnywhere
            textFormat: Text.PlainText
        }
        ComboBox {
            Layout.fillWidth: true
            visible: section.expanded && section.profiles.length > 0
            enabled: !section.busy && section.profiles.length > 1
            Accessible.name: i18n("Switch saved Tailscale account")
            model: section.profiles
            textRole: "label"
            currentIndex: section.profiles.findIndex(p => p.selected)
            onActivated: index => section.switchProfile(section.profiles[index])
        }
        ToolButton {
            visible: section.expanded && section.needsAuth && !section.profiles.length
            enabled: !section.busy
            text: i18n("Unlock account switcher…")
            icon.name: "object-locked"
            onClicked: section.loadProfiles(true)
        }
        Label {
            visible: section.expanded && section.profileError !== ""
            text: section.profileError
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
    }
}
