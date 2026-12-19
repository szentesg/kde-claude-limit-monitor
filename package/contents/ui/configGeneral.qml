import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_refreshMinutes: refreshSpin.value
    property alias cfg_showWeekly: showWeeklyBox.checked
    property alias cfg_showBars: showBarsBox.checked
    property alias cfg_warnThreshold: warnSpin.value
    property alias cfg_criticalThreshold: critSpin.value

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: refreshSpin
            Kirigami.FormData.label: i18n("Refresh interval (minutes):")
            from: 1
            to: 120
        }

        QQC2.CheckBox {
            id: showWeeklyBox
            Kirigami.FormData.label: i18n("On the panel:")
            text: i18n("Show the weekly limit")
        }

        QQC2.CheckBox {
            id: showBarsBox
            text: i18n("Mini bars below the numbers")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: warnSpin
            Kirigami.FormData.label: i18n("Yellow from (%):")
            from: 1
            to: 100
        }

        QQC2.SpinBox {
            id: critSpin
            Kirigami.FormData.label: i18n("Red from (%):")
            from: 1
            to: 100
        }
    }
}
