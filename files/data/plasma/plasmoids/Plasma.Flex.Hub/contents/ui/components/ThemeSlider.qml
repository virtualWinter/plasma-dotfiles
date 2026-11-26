import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Slider {
    id: themeSlider

    implicitHeight: 22
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0

    background: Rectangle {
        x: themeSlider.leftPadding
        y: (themeSlider.height - height) / 2
        width: themeSlider.availableWidth
        height: 4
        radius: height / 2
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                       Kirigami.Theme.textColor.b, 0.16)
        opacity: themeSlider.enabled ? 1 : 0.5

        Rectangle {
            width: themeSlider.visualPosition * parent.width
            height: parent.height
            radius: height / 2
            color: "#0097a7"
        }
    }

    handle: Rectangle {
        x: themeSlider.leftPadding + themeSlider.visualPosition * (themeSlider.availableWidth - width)
        y: (themeSlider.height - height) / 2
        width: 14
        height: 14
        radius: 7
        color: "#f0f0f0"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.35)
        opacity: themeSlider.enabled ? 1 : 0.5
    }
}
