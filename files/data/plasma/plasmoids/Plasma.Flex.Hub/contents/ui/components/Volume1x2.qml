import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
//import org.kde.kcmutils // KCMLauncher
//import org.kde.plasma.components 3.0 as PlasmaComponents
import "../lib" as Lib

Item {
    property bool mouseAreaActive:  false
    Lib.Card {
        width: parent.width
        height: parent.height

        SourceVolume {
            id: vol
        }
        Column {
            anchors.centerIn: parent
            width: parent.width - 24
            spacing: 1

            Kirigami.Heading {
                id: name
                text: textConstants.volume
                font.weight: Font.DemiBold
                level: 5
            }

            Slider {
                id: slider
                width: parent.width
                height: 22
                from: 0
                value: vol.sliderValue
                to: 100
                snapMode: Slider.SnapAlways
                enabled: mouseAreaActive
                //stepSize: 5
                onMoved: {
                    vol.sink.volume = value * vol.normalVolume / 100
                }
            }
        }

    }

}
