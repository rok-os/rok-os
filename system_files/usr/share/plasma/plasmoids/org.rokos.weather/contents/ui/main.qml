// ROK OS weather: temperature next to the clock, 5-day forecast on click.
// Data: BBC Weather (the same free service KDE's weather widget uses), refreshed every 30 minutes.
// The city (placeId = BBC location id) is set by "Welcome to ROK OS" or "Change city…" (rok-welcome --weather).
// Written because KDE's widget shows no temperature at exactly 0 °C and is configured in many steps.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string placeId: Plasmoid.configuration.placeId
    readonly property string placeName: Plasmoid.configuration.placeName
    readonly property bool fahrenheit: Plasmoid.configuration.fahrenheit
    // Now: the station's temperature, and the weather type from the station or, when the station
    // reports none (Bucharest reports only the temperature: "null" and a question mark before
    // 2026-12-16), from the forecast for the current hour.
    property var observed: null     // { tempC, type, text } from the station (type/text may be null)
    property var hourly: null       // { tempC, type, text } forecast for the current hour
    readonly property var current: {
        const o = observed, h = hourly;
        if (!o && !h) return null;
        const has = function (v) { return v !== null && v !== undefined; };
        return {
            tempC: o && has(o.tempC) ? o.tempC : (h ? h.tempC : null),
            type: o && has(o.type) ? o.type : (h ? h.type : null),
            text: o && has(o.text) && o.text !== "" ? o.text : (h && h.text ? h.text : "")
        };
    }
    property var days: []           // [{ day, type, text, maxC, minC }]
    property bool offline: false

    function tempText(c) {
        if (c === undefined || c === null || isNaN(c)) return "";
        const v = fahrenheit ? Math.round(c * 9 / 5 + 32) : Math.round(c);
        return v + (fahrenheit ? " °F" : " °C");
    }

    // BBC weather type codes -> Breeze weather icons.
    function iconFor(type) {
        const map = {
            0: "weather-clear-night", 1: "weather-clear", 2: "weather-few-clouds-night", 3: "weather-few-clouds",
            4: "weather-fog", 5: "weather-fog", 6: "weather-fog", 7: "weather-clouds", 8: "weather-overcast",
            9: "weather-showers-scattered-night", 10: "weather-showers-scattered-day", 11: "weather-showers-scattered",
            12: "weather-showers-scattered", 13: "weather-showers-night", 14: "weather-showers-day", 15: "weather-showers",
            16: "weather-freezing-rain", 17: "weather-freezing-rain", 18: "weather-freezing-rain",
            19: "weather-hail", 20: "weather-hail", 21: "weather-hail",
            22: "weather-snow-scattered-night", 23: "weather-snow-scattered-day", 24: "weather-snow-scattered",
            25: "weather-snow", 26: "weather-snow", 27: "weather-snow",
            28: "weather-storm-night", 29: "weather-storm-day", 30: "weather-storm", 31: "weather-storm", 32: "weather-fog"
        };
        return map[type] !== undefined ? map[type] : "weather-none-available";
    }

    function getJson(url, done) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status === 200) {
                try { done(JSON.parse(x.responseText)); root.offline = false; } catch (e) { root.offline = true; }
            } else {
                root.offline = true;
            }
        };
        x.open("GET", url);
        x.send();
    }

    function refresh() {
        if (!placeId) { observed = null; hourly = null; days = []; return; }
        const base = "https://weather-broker-cdn.api.bbci.co.uk/en/";
        getJson(base + "forecast/aggregated/" + placeId, function (d) {
            const list = [];
            (d.forecasts || []).slice(0, 5).forEach(function (f) {
                const r = f.summary && f.summary.report;
                if (!r) return;
                list.push({ day: r.localDate, type: r.weatherType, text: r.weatherTypeText,
                            maxC: r.maxTempC, minC: r.minTempC });
            });
            root.days = list;
            const first = d.forecasts && d.forecasts[0] && d.forecasts[0].detailed && d.forecasts[0].detailed.reports;
            if (first && first.length)
                root.hourly = { tempC: first[0].temperatureC, type: first[0].weatherType, text: first[0].weatherTypeText };
        });
        getJson(base + "observation/" + placeId, function (d) {
            const o = d.observations && d.observations[0];
            if (o && o.temperature && o.temperature.C !== null && o.temperature.C !== undefined)
                root.observed = { tempC: o.temperature.C, type: o.weatherType, text: o.weatherTypeText };
        });
    }

    function dayName(iso, index) {
        if (index === 0) return "Today";
        const d = new Date(iso + "T12:00:00");
        return isNaN(d) ? iso : d.toLocaleDateString(Qt.locale(), "dddd");
    }

    function chooseCity() {
        runner.connectSource("rok-welcome --weather");
    }

    onPlaceIdChanged: { observed = null; hourly = null; refresh(); }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (source) => disconnectSource(source)
    }

    Plasmoid.icon: current ? iconFor(current.type) : "weather-few-clouds"
    toolTipMainText: placeName ? placeName.split(",")[0] : "Weather"
    toolTipSubText: !placeId ? "Click to choose your city"
                  : current ? [current.text, tempText(current.tempC)].filter(function (t) { return t; }).join(", ")
                  : offline ? "No internet connection" : "Loading…"
    preferredRepresentation: compactRepresentation

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Change city…"
            icon.name: "find-location"
            onTriggered: root.chooseCity()
        }
    ]

    compactRepresentation: MouseArea {
        id: compact
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        onClicked: root.placeId ? (root.expanded = !root.expanded) : root.chooseCity()

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                source: root.current ? root.iconFor(root.current.type) : (root.placeId ? "weather-none-available" : "find-location")
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                active: compact.containsMouse
            }
            PlasmaComponents.Label {
                text: root.current ? root.tempText(root.current.tempC) : (root.placeId ? "" : "Weather")
                visible: text.length > 0
                font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.05
            }
        }
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumHeight: Kirigami.Units.gridUnit * 16
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            RowLayout {
                anchors.fill: parent
                Kirigami.Heading {
                    level: 3
                    text: root.placeName || "Weather"
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                PlasmaComponents.ToolButton {
                    icon.name: "find-location"
                    text: "Change city"
                    display: PlasmaComponents.AbstractButton.IconOnly
                    PlasmaComponents.ToolTip.text: text
                    PlasmaComponents.ToolTip.visible: hovered
                    onClicked: root.chooseCity()
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon {
                    source: root.current ? root.iconFor(root.current.type) : "weather-none-available"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                    Layout.preferredHeight: Kirigami.Units.iconSizes.huge
                }
                ColumnLayout {
                    spacing: 0
                    PlasmaComponents.Label {
                        text: root.current ? root.tempText(root.current.tempC) : (root.offline ? "No internet connection" : "Loading…")
                        font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 2.6
                        font.weight: Font.DemiBold
                    }
                    PlasmaComponents.Label {
                        text: root.current ? root.current.text : ""
                        opacity: 0.75
                    }
                }
            }

            Kirigami.Separator { Layout.fillWidth: true }

            Repeater {
                model: root.days
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    PlasmaComponents.Label {
                        text: root.dayName(modelData.day, index)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                        elide: Text.ElideRight
                    }
                    Kirigami.Icon {
                        source: root.iconFor(modelData.type)
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    }
                    Item { Layout.fillWidth: true }
                    PlasmaComponents.Label {
                        text: root.tempText(modelData.maxC)
                        font.weight: Font.DemiBold
                    }
                    PlasmaComponents.Label {
                        text: root.tempText(modelData.minC)
                        opacity: 0.6
                    }
                }
            }

            Item { Layout.fillHeight: true }

            PlasmaComponents.Label {
                text: "Data: BBC Weather"
                opacity: 0.5
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                Layout.alignment: Qt.AlignRight
            }
        }
    }
}
