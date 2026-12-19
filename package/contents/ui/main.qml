import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // --- állapot -----------------------------------------------------------
    property var usage: null            // a végpont nyers JSON válasza
    property string errorText: ""
    property bool stale: false          // hiba volt, a cache-elt adat látszik
    property var fetchedAt: null        // Date
    property bool loading: false
    property real now: Date.now()       // a "visszaáll X múlva" szövegek frissítéséhez

    readonly property int warnLevel: Plasmoid.configuration.warnThreshold
    readonly property int critLevel: Plasmoid.configuration.criticalThreshold

    readonly property string scriptPath:
        decodeURIComponent(Qt.resolvedUrl("../code/fetch_usage.py").toString().replace(/^file:\/\//, ""))

    readonly property var labels: ({
        "five_hour": i18n("5-hour session"),
        "seven_day": i18n("Weekly – all models"),
        "seven_day_opus": i18n("Weekly – Opus"),
        "seven_day_sonnet": i18n("Weekly – Sonnet"),
        "seven_day_oauth_apps": i18n("Weekly – OAuth apps"),
        "seven_day_cowork": i18n("Weekly – Cowork")
    })

    // Minden {utilization, resets_at} alakú ablak a válaszból, ismert sorrendben
    readonly property var windowList: {
        const out = []
        if (!usage)
            return out
        const order = ["five_hour", "seven_day", "seven_day_opus", "seven_day_sonnet"]
        const rank = k => { const i = order.indexOf(k); return i < 0 ? 99 : i }
        const keys = Object.keys(usage).sort((a, b) => rank(a) - rank(b) || a.localeCompare(b))
        for (const k of keys) {
            const v = usage[k]
            if (k === "extra_usage" || !v || typeof v !== "object" || typeof v.utilization !== "number")
                continue
            out.push({ key: k, label: labels[k] || k, utilization: v.utilization, resetsAt: v.resets_at || "" })
        }
        return out
    }

    readonly property var extraUsage: usage && usage.extra_usage && usage.extra_usage.is_enabled ? usage.extra_usage : null

    // --- segédfüggvények ---------------------------------------------------
    function pct(key) {
        if (!usage || !usage[key] || typeof usage[key].utilization !== "number")
            return -1
        return Math.round(usage[key].utilization)
    }

    function levelColor(p) {
        if (p < 0) return Kirigami.Theme.disabledTextColor
        if (p >= critLevel) return Kirigami.Theme.negativeTextColor
        if (p >= warnLevel) return Kirigami.Theme.neutralTextColor
        return Kirigami.Theme.positiveTextColor
    }

    function relTime(iso, nowMs) {
        if (!iso) return ""
        const ms = new Date(iso).getTime() - nowMs
        if (isNaN(ms)) return ""
        let m = Math.round(ms / 60000)
        const d = Math.floor(m / 1440); m -= d * 1440
        const h = Math.floor(m / 60); m -= h * 60
        if (d > 0) return i18nc("duration: days, hours", "%1d %2h", d, h)
        if (h > 0) return i18nc("duration: hours, minutes", "%1h %2m", h, m)
        return i18nc("duration: minutes", "%1m", m)
    }

    function absTime(iso) {
        const dt = new Date(iso)
        if (isNaN(dt.getTime())) return ""
        return dt.toLocaleString(Qt.locale(), i18nc("Qt date format of the reset time", "ddd, MMM d, HH:mm"))
    }

    function resetLine(iso) {
        if (iso && new Date(iso).getTime() <= now)
            return i18n("Resets soon · %1", absTime(iso))
        const rel = relTime(iso, now)
        return rel ? i18nc("%1 is a duration, %2 is a date", "Resets in %1 · %2", rel, absTime(iso)) : ""
    }

    // --- lekérés -----------------------------------------------------------
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source)
            root.loading = false
            root.handleOutput(data["stdout"] || "", data["stderr"] || "")
        }
    }

    function refresh() {
        if (loading)
            return
        loading = true
        exec.connectSource("python3 '" + scriptPath.replace(/'/g, "'\\''") + "'")
    }

    function handleOutput(out, err) {
        let res
        try {
            res = JSON.parse(out)
        } catch (e) {
            errorText = i18n("Invalid output from the script: %1", (err || out || i18nc("no script output", "empty")).trim().slice(0, 200))
            stale = usage !== null
            return
        }
        if (res.data) {
            usage = res.data
            fetchedAt = res.fetched_at ? new Date(res.fetched_at * 1000) : new Date()
        }
        stale = !res.ok && !!res.data
        errorText = res.ok ? "" : (res.error || i18n("Unknown error"))
    }

    Timer {
        interval: Math.max(1, Plasmoid.configuration.refreshMinutes) * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    // --- plasmoid beállítások ----------------------------------------------
    Plasmoid.icon: "speedometer"
    Plasmoid.status: pct("five_hour") >= critLevel || pct("seven_day") >= critLevel
                     ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Now")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        },
        PlasmaCore.Action {
            text: i18n("Usage on claude.ai")
            icon.name: "internet-web-browser"
            onTriggered: Qt.openUrlExternally("https://claude.ai/settings/usage")
        }
    ]

    toolTipMainText: i18n("Claude Usage")
    toolTipTextFormat: Text.PlainText
    toolTipSubText: {
        if (!usage)
            return errorText || i18n("Loading…")
        let lines = []
        for (const w of windowList)
            lines.push(w.label + ": " + Math.round(w.utilization) + "%")
        if (errorText)
            lines.push("⚠ " + errorText)
        return lines.join("\n")
    }

    preferredRepresentation: compactRepresentation

    // --- panel nézet -------------------------------------------------------
    compactRepresentation: MouseArea {
        id: compact

        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

        Layout.minimumWidth: vertical ? -1 : grid.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: vertical ? grid.implicitHeight + Kirigami.Units.smallSpacing * 2 : -1
        Layout.preferredWidth: Layout.minimumWidth
        Layout.preferredHeight: Layout.minimumHeight

        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.refresh()
            else
                root.expanded = !root.expanded
        }

        GridLayout {
            id: grid
            anchors.centerIn: parent
            flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columns: compact.vertical ? 1 : -1
            rows: compact.vertical ? -1 : 1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                visible: root.usage === null
                source: root.errorText ? "dialog-warning" : "speedometer"
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }

            MiniGauge {
                visible: root.usage !== null
                caption: i18nc("short panel label: 5 hours", "5h")
                percent: root.pct("five_hour")
                barColor: root.levelColor(percent)
                critical: percent >= root.critLevel
                showBar: Plasmoid.configuration.showBars
                opacity: root.stale ? 0.6 : 1
            }

            MiniGauge {
                visible: root.usage !== null && Plasmoid.configuration.showWeekly
                caption: i18nc("short panel label: week", "wk")
                percent: root.pct("seven_day")
                barColor: root.levelColor(percent)
                critical: percent >= root.critLevel
                showBar: Plasmoid.configuration.showBars
                opacity: root.stale ? 0.6 : 1
            }
        }
    }

    // --- felugró részletes nézet ------------------------------------------
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: implicitHeight
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Heading {
            level: 3
            text: i18n("Claude usage limits")
            Layout.fillWidth: true
        }

        PlasmaComponents.Label {
            visible: root.usage === null && root.errorText === ""
            text: i18n("Loading…")
            opacity: 0.7
        }

        Repeater {
            model: root.windowList

            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    PlasmaComponents.Label {
                        text: modelData.label
                        textFormat: Text.PlainText
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    PlasmaComponents.Label {
                        text: Math.round(modelData.utilization) + "%"
                        font.bold: true
                        color: root.levelColor(Math.round(modelData.utilization))
                    }
                }

                PlasmaComponents.ProgressBar {
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    value: Math.min(100, Math.max(0, modelData.utilization))
                }

                PlasmaComponents.Label {
                    readonly property string line: root.resetLine(modelData.resetsAt)
                    visible: line !== ""
                    text: line
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }
        }

        PlasmaComponents.Label {
            visible: root.extraUsage !== null
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.extraUsage
                  ? (typeof root.extraUsage.utilization === "number"
                     ? i18n("Extra usage enabled: %1% used", Math.round(root.extraUsage.utilization))
                     : i18n("Extra usage enabled"))
                  : ""
            font: Kirigami.Theme.smallFont
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.errorText !== ""
            type: root.stale ? Kirigami.MessageType.Warning : Kirigami.MessageType.Error
            // Nincs textFormat tulajdonsága; "<" nélkül biztosan sima szövegként jelenik meg
            text: root.errorText.replace(/</g, "‹") + (root.stale ? "\n" + i18n("Showing the last successful data.") : "")
        }

        RowLayout {
            Layout.fillWidth: true

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: root.fetchedAt ? i18n("Updated: %1", root.fetchedAt.toLocaleTimeString(Qt.locale(), "HH:mm")) : ""
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }

            PlasmaComponents.ToolButton {
                icon.name: "internet-web-browser"
                text: "claude.ai"
                onClicked: Qt.openUrlExternally("https://claude.ai/settings/usage")
            }

            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                text: i18n("Refresh")
                enabled: !root.loading
                onClicked: root.refresh()
            }
        }
    }
}
