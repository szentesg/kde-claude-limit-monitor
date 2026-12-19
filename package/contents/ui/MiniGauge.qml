import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Kis panel-kijelző: "5ó 42%" felirat, alatta vékony színes sáv
ColumnLayout {
    id: gauge

    property string caption: ""
    property int percent: -1          // -1 = nincs adat
    property color barColor: Kirigami.Theme.positiveTextColor
    property bool showBar: true
    property bool critical: false     // kritikus szintnél a szám is piros

    spacing: 1

    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignHCenter
        text: gauge.caption + " " + (gauge.percent < 0 ? "–" : gauge.percent + "%")
        font: Kirigami.Theme.smallFont
        color: gauge.critical ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
    }

    Rectangle {
        visible: gauge.showBar
        Layout.fillWidth: true
        Layout.preferredHeight: 3
        radius: 1.5
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * Math.min(100, Math.max(0, gauge.percent)) / 100
            radius: parent.radius
            color: gauge.barColor
        }
    }
}
