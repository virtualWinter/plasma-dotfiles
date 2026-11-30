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
    property string connectionCommand: ""
    property string connectionError: ""
    property string profileError: ""
    readonly property string listCommand: "tailscale switch --list --json"

    function toggleConnection() {
        if (busy || (!online && status?.BackendState !== "Stopped")) return
        busy = true
        connectionError = ""
        connectionCommand = online ? "tailscale down" : "tailscale up --timeout=20s"
        profileCommands.connectSource(connectionCommand)
    }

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
            if (section.connectionCommand !== "") {
                const failed = data["exit code"] !== 0
                if (failed && !source.startsWith("pkexec ") &&
                    /access denied|permission denied|operation not permitted/i.test(data.stderr || "")) {
                    connectSource("pkexec " + section.connectionCommand)
                    return
                }
                if (failed && !(source.startsWith("pkexec ") && data["exit code"] === 126))
                    section.connectionError = (data.stderr || "").trim() || i18n("Could not change the Tailscale connection.")
                section.connectionCommand = ""
                section.busy = false
                query.execute()
                return
            }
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
                } else if (source.startsWith("pkexec ") && data["exit code"] === 126) {
                    // Cancelling the authorization dialog leaves the picker locked.
                    section.needsAuth = true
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
    onExpandedChanged: if (!expanded) profileError = ""
    implicitHeight: column.implicitHeight + (expanded ? 8 : 0)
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
        width: parent.width - 24
        spacing: 4
        ToolButton {
            Layout.fillWidth: true
            Accessible.name: i18n("Tailscale details")
            Accessible.expanded: section.expanded
            onClicked: section.expanded = !section.expanded
            background: null
            padding: 0
            implicitHeight: Kirigami.Units.gridUnit * 3
            contentItem: RowLayout {
                spacing: Kirigami.Units.smallSpacing
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: width / 2
                    color: section.online ? "#007681" : Kirigami.Theme.alternateBackgroundColor
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: Qt.resolvedUrl("../../images/tailscale.svg")
                        isMask: true
                        color: section.online ? "white" : Kirigami.Theme.textColor
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: i18n("Tailscale") }
                    Label {
                        Layout.fillWidth: true
                        text: section.online ? section.tailnet || i18n("Connected")
                              : section.status?.BackendState === "Stopped" ? i18n("Disconnected")
                              : section.status?.BackendState || i18n("Unavailable")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        opacity: 0.75
                        font: Kirigami.Theme.smallFont
                    }
                }
                Item {
                    implicitWidth: 24
                    implicitHeight: 24
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        source: section.expanded ? "arrow-up" : "arrow-down"
                    }
                }
            }
        }
        RowLayout {
            visible: section.expanded && (section.online || section.status?.BackendState === "Stopped" || section.connectionCommand !== "")
            Layout.fillWidth: true
            Label { text: i18n("Connection"); Layout.fillWidth: true }
            Button {
                enabled: !section.busy
                text: section.connectionCommand !== "" ? i18n("Working…")
                      : section.online ? i18n("Disconnect") : i18n("Connect")
                onClicked: section.toggleConnection()
            }
        }
        Label {
            visible: section.expanded && section.connectionError !== ""
            Layout.fillWidth: true
            text: section.connectionError
            textFormat: Text.PlainText
            wrapMode: Text.WrapAnywhere
        }
        RowLayout {
            visible: section.expanded && section.online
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
        RowLayout {
            visible: section.expanded
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: i18n("Account"); font: Kirigami.Theme.smallFont; opacity: 0.7 }
                Label {
                    Layout.fillWidth: true
                    text: section.account || i18n("Not signed in")
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                }
            }
            ToolButton {
                visible: !section.profiles.length
                enabled: !section.busy
                text: section.busy && !section.connectionCommand ? i18n("Loading…") : section.needsAuth ? i18n("Unlock…") : i18n("Switch…")
                Accessible.name: i18n("Switch Tailscale account")
                onClicked: section.loadProfiles(section.needsAuth)
            }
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
        Label {
            visible: section.expanded && section.profileError !== ""
            text: section.profileError
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
    }
}
