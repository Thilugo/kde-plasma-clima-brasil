import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras

import "../code/weather_codes.js" as WeatherCodes
import "../code/weather_provider.js" as WeatherProvider

Item {
    id: root

    property var plasmoidItem

    readonly property var weatherData: plasmoidItem ? plasmoidItem.weatherData : null
    readonly property var metarData: plasmoidItem ? plasmoidItem.metarData : null
    readonly property var inmetForecast: plasmoidItem ? plasmoidItem.inmetForecast : null
    readonly property var inmetAlerts: plasmoidItem && plasmoidItem.inmetAlerts ? plasmoidItem.inmetAlerts : []
    readonly property var activeInmetPeriod: plasmoidItem ? plasmoidItem.activeInmetPeriod : null
    readonly property bool hasWeather: weatherData !== null && weatherData.current !== undefined
    readonly property bool hasMetar: plasmoidItem ? plasmoidItem.hasMetar : false
    readonly property bool hasAnyData: plasmoidItem ? plasmoidItem.hasAnyData : false
    readonly property bool isLoading: plasmoidItem ? (plasmoidItem.loading || plasmoidItem.inmetLoading || plasmoidItem.metarLoading) : false
    readonly property var currentData: hasWeather ? weatherData.current : null
    readonly property var hourlyList: WeatherProvider.calibrateHourlyWithMetar(
        hasWeather && weatherData.hourly ? weatherData.hourly : [],
        currentData,
        hasMetar ? metarData : null
    )
    readonly property var dailyList: WeatherProvider.mergeDailyForecast(
        hasWeather && weatherData.daily ? weatherData.daily : [],
        inmetForecast,
        WeatherCodes
    )

    readonly property double weekMinTemp: {
        var minVal = 999;
        for (var i = 0; i < dailyList.length; i++) {
            var v = dailyList[i].tempMin;
            if (v !== null && v !== undefined && v < minVal) {
                minVal = v;
            }
        }
        return minVal === 999 ? 0 : minVal;
    }

    readonly property double weekMaxTemp: {
        var maxVal = -999;
        for (var i = 0; i < dailyList.length; i++) {
            var v = dailyList[i].tempMax;
            if (v !== null && v !== undefined && v > maxVal) {
                maxVal = v;
            }
        }
        return maxVal === -999 ? 40 : maxVal;
    }

    function fmtTemp(val) {
        if (val === null || val === undefined || isNaN(val)) {
            return "--°";
        }
        return Math.round(val) + "°";
    }

    function cardBgColor() {
        return Qt.rgba(Kirigami.Theme.textColor.r,
                       Kirigami.Theme.textColor.g,
                       Kirigami.Theme.textColor.b, 0.06);
    }

    function cardBorderColor() {
        return Qt.rgba(Kirigami.Theme.textColor.r,
                       Kirigami.Theme.textColor.g,
                       Kirigami.Theme.textColor.b, 0.12);
    }

    function hexWithAlpha(hex, alpha) {
        if (!hex || typeof hex !== "string" || hex.length !== 7 || hex.charAt(0) !== "#") {
            return Qt.rgba(0.92, 0.70, 0.03, alpha);
        }
        var r = parseInt(hex.slice(1, 3), 16) / 255.0;
        var g = parseInt(hex.slice(3, 5), 16) / 255.0;
        var b = parseInt(hex.slice(5, 7), 16) / 255.0;
        return Qt.rgba(r, g, b, alpha);
    }

    // Loading state
    ColumnLayout {
        visible: root.isLoading && !root.hasAnyData
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing * 2

        PlasmaComponents3.BusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            running: visible
        }

        PlasmaComponents3.Label {
            Layout.alignment: Qt.AlignHCenter
            opacity: 0.8
            text: "Carregando previsão..."
        }
    }

    // Empty state
    PlasmaExtras.PlaceholderMessage {
        visible: !root.isLoading && !root.hasAnyData
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 2
        iconName: "weather-none-available"
        text: "Previsão indisponível"
        explanation: root.plasmoidItem && root.plasmoidItem.errorMessage.length > 0
            ? root.plasmoidItem.errorMessage
            : "Verifique sua conexão com a internet."
        helpfulAction: Kirigami.Action {
            icon.name: "view-refresh"
            text: "Atualizar"
            onTriggered: {
                if (root.plasmoidItem) {
                    root.plasmoidItem.refreshAll(true);
                }
            }
        }
    }

    // Scrollable forecast content
    PlasmaComponents3.ScrollView {
        visible: root.hasAnyData
        anchors.fill: parent
        contentWidth: availableWidth
        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

        ColumnLayout {
            width: parent.width
            spacing: Kirigami.Units.smallSpacing * 2

            // Official INMET severe weather alerts
            ColumnLayout {
                visible: root.inmetAlerts.length > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: root.inmetAlerts

                    delegate: Rectangle {
                        id: alertCard
                        property bool expanded: false
                        readonly property string accentHex: modelData.color || "#eab308"

                        Layout.fillWidth: true
                        implicitHeight: alertContentCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                        radius: Kirigami.Units.smallSpacing * 1.25
                        color: root.hexWithAlpha(accentHex, 0.15)
                        border.color: root.hexWithAlpha(accentHex, 0.55)
                        border.width: 1
                        clip: true

                        Rectangle {
                            width: 4
                            height: parent.height
                            color: alertCard.accentHex
                        }

                        ColumnLayout {
                            id: alertContentCol
                            anchors.fill: parent
                            anchors.leftMargin: Kirigami.Units.smallSpacing * 2 + 2
                            anchors.rightMargin: Kirigami.Units.smallSpacing * 1.5
                            anchors.topMargin: Kirigami.Units.smallSpacing * 1.25
                            anchors.bottomMargin: Kirigami.Units.smallSpacing * 1.25
                            spacing: Kirigami.Units.smallSpacing

                            // Clickable header to expand/collapse alert details
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: alertHeaderCol.implicitHeight

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: alertCard.expanded = !alertCard.expanded
                                }

                                ColumnLayout {
                                    id: alertHeaderCol
                                    width: parent.width
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Kirigami.Units.smallSpacing

                                        Rectangle {
                                            radius: 3
                                            color: alertCard.accentHex
                                            implicitHeight: sevLabel.implicitHeight + 4
                                            implicitWidth: sevLabel.implicitWidth + 10

                                            PlasmaComponents3.Label {
                                                id: sevLabel
                                                anchors.centerIn: parent
                                                text: String(modelData.severity || "Perigo").toUpperCase()
                                                color: modelData.severityRank >= 2 ? "#ffffff" : "#111827"
                                                font.bold: true
                                                font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                            }
                                        }

                                        Rectangle {
                                            radius: 3
                                            color: Qt.rgba(Kirigami.Theme.textColor.r,
                                                           Kirigami.Theme.textColor.g,
                                                           Kirigami.Theme.textColor.b, 0.14)
                                            implicitHeight: bucketLabel.implicitHeight + 4
                                            implicitWidth: bucketLabel.implicitWidth + 8

                                            PlasmaComponents3.Label {
                                                id: bucketLabel
                                                anchors.centerIn: parent
                                                text: modelData.isToday ? "Hoje" : "Previsto"
                                                font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                            }
                                        }

                                        Item { Layout.fillWidth: true }

                                        Kirigami.Icon {
                                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                            source: alertCard.expanded ? "go-up" : "go-down"
                                            opacity: 0.7
                                        }
                                    }

                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: modelData.title || "Aviso Meteorológico"
                                        font.bold: true
                                        wrapMode: Text.WordWrap
                                    }

                                    PlasmaComponents3.Label {
                                        visible: Boolean(modelData.start && modelData.end)
                                        Layout.fillWidth: true
                                        opacity: 0.78
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        text: (modelData.start && modelData.end)
                                            ? (modelData.start + " – " + modelData.end)
                                            : ""
                                    }
                                }
                            }

                            // Expandable risks, instructions and external link
                            ColumnLayout {
                                visible: alertCard.expanded
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 1
                                    color: root.hexWithAlpha(alertCard.accentHex, 0.35)
                                }

                                ColumnLayout {
                                    visible: modelData.risks && modelData.risks.length > 0
                                    Layout.fillWidth: true
                                    spacing: 2

                                    PlasmaComponents3.Label {
                                        text: "Riscos"
                                        font.bold: true
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    }

                                    Repeater {
                                        model: modelData.risks || []
                                        delegate: PlasmaComponents3.Label {
                                            Layout.fillWidth: true
                                            text: "• " + modelData
                                            wrapMode: Text.WordWrap
                                            opacity: 0.88
                                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        }
                                    }
                                }

                                ColumnLayout {
                                    visible: modelData.instructions && modelData.instructions.length > 0
                                    Layout.fillWidth: true
                                    spacing: 2

                                    PlasmaComponents3.Label {
                                        text: "Instruções"
                                        font.bold: true
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    }

                                    Repeater {
                                        model: modelData.instructions || []
                                        delegate: PlasmaComponents3.Label {
                                            Layout.fillWidth: true
                                            text: "• " + modelData
                                            wrapMode: Text.WordWrap
                                            opacity: 0.88
                                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                                        }
                                    }
                                }

                                PlasmaComponents3.Button {
                                    icon.name: "internet-services"
                                    text: "Abrir no INMET"
                                    onClicked: Qt.openUrlExternally(WeatherProvider.inmetAlertsUrl())
                                }
                            }
                        }
                    }
                }
            }

            // Hero current weather card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: heroLayout.implicitHeight + Kirigami.Units.smallSpacing * 4
                radius: Kirigami.Units.smallSpacing * 1.5
                color: Qt.rgba(Kirigami.Theme.highlightColor.r,
                               Kirigami.Theme.highlightColor.g,
                               Kirigami.Theme.highlightColor.b, 0.12)
                border.color: Qt.rgba(Kirigami.Theme.highlightColor.r,
                                      Kirigami.Theme.highlightColor.g,
                                      Kirigami.Theme.highlightColor.b, 0.25)
                border.width: 1

                RowLayout {
                    id: heroLayout
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing * 2
                    spacing: Kirigami.Units.largeSpacing

                    Kirigami.Icon {
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64
                        Layout.alignment: Qt.AlignVCenter
                        source: root.plasmoidItem
                            ? root.plasmoidItem.currentIconName
                            : "weather-few-clouds"
                        smooth: true
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            PlasmaComponents3.Label {
                                text: root.plasmoidItem ? root.plasmoidItem.currentTempText : "--°"
                                font.pixelSize: 38
                                font.bold: true
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: root.plasmoidItem
                                        ? root.plasmoidItem.currentConditionDesc
                                        : ""
                                    font.bold: true
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }

                                PlasmaComponents3.Label {
                                    visible: root.plasmoidItem !== null
                                        && root.plasmoidItem !== undefined
                                        && root.plasmoidItem.currentFeelsLike !== null
                                        && root.plasmoidItem.currentFeelsLike !== undefined
                                    opacity: 0.8
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    text: "Sensação " + root.fmtTemp(root.plasmoidItem ? root.plasmoidItem.currentFeelsLike : null)
                                }

                                PlasmaComponents3.Label {
                                    visible: root.dailyList.length > 0
                                    opacity: 0.75
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    text: root.dailyList.length > 0
                                        ? "Máx " + root.fmtTemp(root.dailyList[0].tempMax)
                                          + " · Mín " + root.fmtTemp(root.dailyList[0].tempMin)
                                        : ""
                                }

                                PlasmaComponents3.Label {
                                    visible: root.hasMetar
                                    Layout.fillWidth: true
                                    opacity: 0.72
                                    elide: Text.ElideRight
                                    font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                    text: root.hasMetar
                                        ? ("METAR " + root.metarData.icao + " · " + Math.round(root.metarData.distanceKm) + " km"
                                           + (root.metarData.observedAt ? " (" + root.metarData.observedAt + ")" : ""))
                                        : ""
                                }

                                PlasmaComponents3.Label {
                                    visible: root.inmetForecast !== null
                                        && ((root.inmetForecast.sunrise && root.inmetForecast.sunrise.length > 0)
                                            || (root.inmetForecast.sunset && root.inmetForecast.sunset.length > 0)
                                            || (root.inmetForecast.season && root.inmetForecast.season.length > 0))
                                    opacity: 0.65
                                    font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                    text: {
                                        if (!root.inmetForecast) {
                                            return "";
                                        }
                                        var parts = [];
                                        if (root.inmetForecast.sunrise) {
                                            parts.push("Nascer " + root.inmetForecast.sunrise);
                                        }
                                        if (root.inmetForecast.sunset) {
                                            parts.push("Ocaso " + root.inmetForecast.sunset);
                                        }
                                        if (root.inmetForecast.season) {
                                            parts.push(root.inmetForecast.season);
                                        }
                                        return parts.join(" · ");
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Extra details 2x2 grid
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Kirigami.Units.smallSpacing
                columnSpacing: Kirigami.Units.smallSpacing

                // Umidade
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: humCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                    radius: Kirigami.Units.smallSpacing
                    color: root.cardBgColor()
                    border.color: root.cardBorderColor()
                    border.width: 1

                    ColumnLayout {
                        id: humCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing * 1.25
                        spacing: 2

                        PlasmaComponents3.Label {
                            text: "Umidade"
                            opacity: 0.68
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }

                        PlasmaComponents3.Label {
                            text: {
                                if (root.hasMetar && root.metarData.humidity !== null && root.metarData.humidity !== undefined) {
                                    return Math.round(root.metarData.humidity) + "%";
                                }
                                if (root.currentData && root.currentData.humidity !== null && root.currentData.humidity !== undefined) {
                                    return Math.round(root.currentData.humidity) + "%";
                                }
                                if (root.activeInmetPeriod && root.activeInmetPeriod.humidityMin !== null && root.activeInmetPeriod.humidityMax !== null) {
                                    return Math.round(root.activeInmetPeriod.humidityMin) + "%–" + Math.round(root.activeInmetPeriod.humidityMax) + "%";
                                }
                                return "--";
                            }
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        }
                    }
                }

                // Vento
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: windCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                    radius: Kirigami.Units.smallSpacing
                    color: root.cardBgColor()
                    border.color: root.cardBorderColor()
                    border.width: 1

                    ColumnLayout {
                        id: windCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing * 1.25
                        spacing: 2

                        PlasmaComponents3.Label {
                            text: "Vento"
                            opacity: 0.68
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }

                        PlasmaComponents3.Label {
                            text: {
                                if (root.hasMetar && root.metarData.windSpeed !== null && root.metarData.windSpeed !== undefined) {
                                    var wDir = root.metarData.windDirection !== null
                                        ? " " + WeatherCodes.windDirectionToCardinal(root.metarData.windDirection)
                                        : (root.metarData.windVariable ? " VRB" : "");
                                    return Math.round(root.metarData.windSpeed) + " km/h" + wDir;
                                }
                                if (root.currentData && root.currentData.windSpeed !== null && root.currentData.windSpeed !== undefined) {
                                    return Math.round(root.currentData.windSpeed) + " km/h "
                                        + WeatherCodes.windDirectionToCardinal(root.currentData.windDirection);
                                }
                                if (root.activeInmetPeriod && root.activeInmetPeriod.windDir) {
                                    return root.activeInmetPeriod.windDir
                                        + (root.activeInmetPeriod.windInt ? " · " + root.activeInmetPeriod.windInt : "");
                                }
                                return "--";
                            }
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        }
                    }
                }

                // Precipitação
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: rainCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                    radius: Kirigami.Units.smallSpacing
                    color: root.cardBgColor()
                    border.color: root.cardBorderColor()
                    border.width: 1

                    ColumnLayout {
                        id: rainCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing * 1.25
                        spacing: 2

                        PlasmaComponents3.Label {
                            text: "Precipitação"
                            opacity: 0.68
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }

                        PlasmaComponents3.Label {
                            text: root.currentData && root.currentData.precipitation !== null && root.currentData.precipitation !== undefined
                                ? Number(root.currentData.precipitation).toFixed(1) + " mm"
                                : "0.0 mm"
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        }
                    }
                }

                // Pressão
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: pressCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                    radius: Kirigami.Units.smallSpacing
                    color: root.cardBgColor()
                    border.color: root.cardBorderColor()
                    border.width: 1

                    ColumnLayout {
                        id: pressCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing * 1.25
                        spacing: 2

                        PlasmaComponents3.Label {
                            text: "Pressão"
                            opacity: 0.68
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }

                        PlasmaComponents3.Label {
                            text: {
                                if (root.hasMetar && root.metarData.pressure !== null && root.metarData.pressure !== undefined) {
                                    return Math.round(root.metarData.pressure) + " hPa";
                                }
                                if (root.currentData && root.currentData.pressure !== null && root.currentData.pressure !== undefined) {
                                    return Math.round(root.currentData.pressure) + " hPa";
                                }
                                return "--";
                            }
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        }
                    }
                }
            }

            // Official INMET forecast by period (Today)
            Rectangle {
                visible: root.inmetForecast !== null
                    && root.inmetForecast.todayPeriods
                    && root.inmetForecast.todayPeriods.length > 0
                Layout.fillWidth: true
                implicitHeight: inmetCardCol.implicitHeight + Kirigami.Units.smallSpacing * 2.5
                radius: Kirigami.Units.smallSpacing * 1.5
                color: root.cardBgColor()
                border.color: root.cardBorderColor()
                border.width: 1

                ColumnLayout {
                    id: inmetCardCol
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing * 1.5
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents3.Label {
                            text: "INMET · Hoje"
                            font.bold: true
                            opacity: 0.88
                        }
                    }

                    Repeater {
                        model: root.inmetForecast && root.inmetForecast.todayPeriods ? root.inmetForecast.todayPeriods : []

                        delegate: ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Rectangle {
                                visible: index > 0
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: root.cardBorderColor()
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing

                                PlasmaComponents3.Label {
                                    Layout.preferredWidth: 52
                                    Layout.alignment: Qt.AlignTop
                                    text: modelData.label || ""
                                    font.bold: true
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: modelData.resumo || ""
                                        wrapMode: Text.WordWrap
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    }

                                    PlasmaComponents3.Label {
                                        visible: (modelData.windDir && modelData.windDir.length > 0)
                                            || (modelData.windInt && modelData.windInt.length > 0)
                                        opacity: 0.65
                                        font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                        text: "Vento: " + (modelData.windDir || "--")
                                            + (modelData.windInt ? " (" + modelData.windInt + ")" : "")
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Next 12 hours horizontal strip
            ColumnLayout {
                visible: root.hourlyList.length > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    text: "Próximas horas"
                    font.bold: true
                    opacity: 0.85
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    orientation: ListView.Horizontal
                    clip: true
                    spacing: Kirigami.Units.smallSpacing
                    model: root.hourlyList

                    delegate: Rectangle {
                        width: 58
                        height: 92
                        radius: Kirigami.Units.smallSpacing
                        color: root.cardBgColor()
                        border.color: root.cardBorderColor()
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Kirigami.Units.smallSpacing
                            spacing: 2

                            PlasmaComponents3.Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.label || ""
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.82
                            }

                            Kirigami.Icon {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                source: WeatherCodes.getWeatherIcon(modelData.weatherCode, modelData.isDay)
                                smooth: true
                            }

                            PlasmaComponents3.Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.fmtTemp(modelData.temperature)
                                font.bold: true
                            }

                            PlasmaComponents3.Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: (modelData.precipProb || 0) + "%"
                                font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                color: (modelData.precipProb || 0) >= 30
                                    ? Kirigami.Theme.highlightColor
                                    : Kirigami.Theme.textColor
                                opacity: (modelData.precipProb || 0) >= 30 ? 1.0 : 0.55
                            }
                        }
                    }
                }
            }

            // 7-day forecast
            ColumnLayout {
                visible: root.dailyList.length > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    text: "7 dias"
                    font.bold: true
                    opacity: 0.85
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: dailyCol.implicitHeight + Kirigami.Units.smallSpacing * 2
                    radius: Kirigami.Units.smallSpacing * 1.5
                    color: root.cardBgColor()
                    border.color: root.cardBorderColor()
                    border.width: 1

                    ColumnLayout {
                        id: dailyCol
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing
                        spacing: 0

                        Repeater {
                            model: root.dailyList

                            delegate: ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Item {
                                    Layout.fillWidth: true
                                    Layout.minimumHeight: 38
                                    implicitHeight: dailyRow.implicitHeight

                                    readonly property string daySummary: modelData.summary ? String(modelData.summary) : ""

                                    MouseArea {
                                        id: dailyHoverArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        QQC2.ToolTip.visible: containsMouse && parent.daySummary.length > 0
                                        QQC2.ToolTip.text: (modelData.isInmet ? "INMET: " : "") + parent.daySummary
                                    }

                                    RowLayout {
                                        id: dailyRow
                                        anchors.fill: parent
                                        anchors.leftMargin: Kirigami.Units.smallSpacing
                                        anchors.rightMargin: Kirigami.Units.smallSpacing
                                        spacing: Kirigami.Units.smallSpacing

                                        ColumnLayout {
                                            Layout.preferredWidth: 58
                                            spacing: 0

                                            PlasmaComponents3.Label {
                                                text: modelData.dayLabel || ""
                                                font.bold: index === 0
                                            }

                                            PlasmaComponents3.Label {
                                                text: modelData.dateShort || ""
                                                opacity: 0.55
                                                font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                            }
                                        }

                                        Kirigami.Icon {
                                            Layout.preferredWidth: 26
                                            Layout.preferredHeight: 26
                                            source: modelData.iconName || WeatherCodes.getWeatherIcon(modelData.weatherCode, true)
                                            smooth: true
                                        }

                                        ColumnLayout {
                                            visible: modelData.precipProb !== null && modelData.precipProb !== undefined
                                            Layout.preferredWidth: 46
                                            spacing: 0

                                            PlasmaComponents3.Label {
                                                text: (modelData.precipProb || 0) + "%"
                                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                                color: (modelData.precipProb || 0) >= 30
                                                    ? Kirigami.Theme.highlightColor
                                                    : Kirigami.Theme.textColor
                                                opacity: (modelData.precipProb || 0) >= 30 ? 1.0 : 0.6
                                            }

                                            PlasmaComponents3.Label {
                                                text: Number(modelData.precipSum || 0).toFixed(1) + "mm"
                                                opacity: 0.55
                                                font.pointSize: Math.max(7, Kirigami.Theme.smallFont.pointSize - 1)
                                            }
                                        }

                                        PlasmaComponents3.Label {
                                            Layout.preferredWidth: 30
                                            horizontalAlignment: Text.AlignRight
                                            opacity: 0.72
                                            text: root.fmtTemp(modelData.tempMin)
                                        }

                                        // Temperature range bar
                                        Item {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 6

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 3
                                                color: Qt.rgba(Kirigami.Theme.textColor.r,
                                                               Kirigami.Theme.textColor.g,
                                                               Kirigami.Theme.textColor.b, 0.14)
                                            }

                                            Rectangle {
                                                readonly property double span: Math.max(1, root.weekMaxTemp - root.weekMinTemp)
                                                readonly property double startFrac: Math.max(0, Math.min(1, ((modelData.tempMin !== null ? modelData.tempMin : root.weekMinTemp) - root.weekMinTemp) / span))
                                                readonly property double endFrac: Math.max(startFrac, Math.min(1, ((modelData.tempMax !== null ? modelData.tempMax : root.weekMaxTemp) - root.weekMinTemp) / span))
                                                x: parent.width * startFrac
                                                width: Math.max(6, parent.width * (endFrac - startFrac))
                                                height: parent.height
                                                radius: 3
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal
                                                    GradientStop { position: 0.0; color: "#3b82f6" }
                                                    GradientStop { position: 1.0; color: "#f59e0b" }
                                                }
                                            }
                                        }

                                        PlasmaComponents3.Label {
                                            Layout.preferredWidth: 30
                                            horizontalAlignment: Text.AlignLeft
                                            font.bold: true
                                            text: root.fmtTemp(modelData.tempMax)
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: index < root.dailyList.length - 1
                                    Layout.fillWidth: true
                                    Layout.leftMargin: Kirigami.Units.smallSpacing
                                    Layout.rightMargin: Kirigami.Units.smallSpacing
                                    Layout.preferredHeight: 1
                                    color: root.cardBorderColor()
                                }
                            }
                        }
                    }
                }
            }

            // Small bottom padding
            Item {
                Layout.preferredHeight: Kirigami.Units.smallSpacing
            }
        }
    }
}
