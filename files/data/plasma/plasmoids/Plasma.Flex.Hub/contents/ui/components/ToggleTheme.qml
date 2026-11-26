import QtQuick
import "../lib" as Lib
import org.kde.plasma.plasmoid 2.0
import org.kde.kirigami as Kirigami

Item {

    property bool mouseAreaActive: false

    function isColorLight(color) {
        const luminance = 0.299 * color.r + 0.587 * color.g + 0.114 * color.b;
        return luminance < 0.3157; // 80.5 / 255
    }

    property bool isDark: isColorLight(Kirigami.Theme.backgroundColor)
    property string theme: !isDark ? Plasmoid.configuration.darkTheme : Plasmoid.configuration.lightTheme
    property string command: "plasma-apply-lookandfeel -a " + theme

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            bashExe: true
            cmd: command
            exeDual: true
            title: i18n("Theme")
            itemIcon: "edit-select-invert"
            onIconClicked: function() {
                isDark = !isDark
            }
        }
    }
}
