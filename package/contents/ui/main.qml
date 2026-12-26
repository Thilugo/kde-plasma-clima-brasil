import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/weather_codes.js" as WeatherCodes
import "../code/weather_provider.js" as WeatherProvider

PlasmoidItem {
    id: root

    property var weatherData: null
    property var radarData: null
    property var inmetForecast: null
    property var inmetAlerts: []
    property bool loading: false
    property bool radarLoading: false
    property bool inmetForecastLoading: false
    property bool inmetAlertsLoading: false
    property bool inmetForecastOk: false
    property string errorMessage: ""
    property string radarError: ""
    property string lastUpdatedText: ""
    property string fallbackNotice: ""

    readonly property bool inmetLoading: inmetForecastLoading || inmetAlertsLoading
    readonly property int activeTodayAlertCount: {
        var count = 0;
        for (var i = 0; i < inmetAlerts.length; i++) {
            if (inmetAlerts[i] && inmetAlerts[i].isToday) {
                count++;
            }
        }
        return count;
    }
    readonly property string highestAlertColor: {
        for (var i = 0; i < inmetAlerts.length; i++) {
            if (inmetAlerts[i] && inmetAlerts[i].isToday) {
                return inmetAlerts[i].color || "#eab308";
            }
        }
        return "";
    }

    readonly property bool hasWeather: weatherData !== null && weatherData.current !== undefined
    readonly property string currentIconName: hasWeather
        ? WeatherCodes.getWeatherIcon(weatherData.current.weatherCode, weatherData.current.isDay)
        : "weather-few-clouds"
    readonly property string currentConditionDesc: hasWeather
        ? WeatherCodes.getWeatherDescription(weatherData.current.weatherCode)
        : "Carregando..."
    readonly property string currentTempText: hasWeather && weatherData.current.temperature !== null && weatherData.current.temperature !== undefined
        ? Math.round(weatherData.current.temperature) + "°"
        : "--°"
    readonly property string sourceLabel: {
        var baseSource = hasWeather && weatherData.source ? weatherData.source : "Open-Meteo";
        if (baseSource !== "Open-Meteo") {
            return baseSource;
        }
        if (inmetForecastOk && Plasmoid.configuration.enableInmetForecast) {
            return "INMET + Open-Meteo";
        }
        return "Open-Meteo";
    }

    readonly property bool inPanel: [
        PlasmaCore.Types.TopEdge,
        PlasmaCore.Types.RightEdge,
        PlasmaCore.Types.BottomEdge,
        PlasmaCore.Types.LeftEdge
    ].includes(Plasmoid.location)

    switchWidth: Kirigami.Units.gridUnit * 18
    switchHeight: Kirigami.Units.gridUnit * 20

    Plasmoid.title: "Clima Brasil"
    Plasmoid.icon: currentIconName

    toolTipMainText: Plasmoid.configuration.cityName + " - " + Plasmoid.configuration.cityUf + " — " + currentTempText
    toolTipSubText: {
        var alertPrefix = "";
        if (inmetAlerts.length > 0 && inmetAlerts[0]) {
            alertPrefix = "⚠ Alerta INMET: " + inmetAlerts[0].title + " (" + inmetAlerts[0].severity + ")\n";
        }
        if (!hasWeather) {
            return alertPrefix + (errorMessage.length > 0 ? errorMessage : "Carregando dados meteorológicos...");
        }
        var c = weatherData.current;
        var feels = (c.feelsLike !== null && c.feelsLike !== undefined) ? Math.round(c.feelsLike) + "°C" : "--";
        var hum = (c.humidity !== null && c.humidity !== undefined) ? Math.round(c.humidity) + "%" : "--";
        var wind = (c.windSpeed !== null && c.windSpeed !== undefined)
            ? Math.round(c.windSpeed) + " km/h " + WeatherCodes.windDirectionToCardinal(c.windDirection)
            : "--";
        var rain = (c.precipitation !== null && c.precipitation !== undefined)
            ? c.precipitation.toFixed(1) + " mm"
            : "0.0 mm";
        return alertPrefix + currentConditionDesc
            + "\nSensação: " + feels + " · Umidade: " + hum
            + "\nVento: " + wind + " · Chuva: " + rain
            + "\nFonte: " + sourceLabel + (lastUpdatedText.length > 0 ? " (" + lastUpdatedText + ")" : "");
    }

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }

    function refreshWeather() {
        root.loading = true;
        root.errorMessage = "";

        var cfg = {
            cityIbge: Plasmoid.configuration.cityIbge,
            cityName: Plasmoid.configuration.cityName,
            cityUf: Plasmoid.configuration.cityUf,
            latitude: Plasmoid.configuration.latitude,
            longitude: Plasmoid.configuration.longitude,
            customEndpointUrl: Plasmoid.configuration.customEndpointUrl
        };

        WeatherProvider.fetchWeather(
            cfg,
            function(data) {
                root.weatherData = data;
                root.lastUpdatedText = data.updatedAt || "";
                root.fallbackNotice = data.fallbackNotice || "";
                root.errorMessage = "";
                root.loading = false;
            },
            function(errMsg) {
                root.errorMessage = errMsg || "Não foi possível atualizar a previsão.";
                root.loading = false;
            }
        );
    }

    function refreshRadar() {
        root.radarLoading = true;
        root.radarError = "";

        WeatherProvider.fetchRadar(
            function(data) {
                root.radarData = data;
                root.radarError = "";
                root.radarLoading = false;
            },
            function(errMsg) {
                root.radarError = errMsg || "Não foi possível carregar o radar.";
                root.radarLoading = false;
            }
        );
    }

    function refreshInmet(forceAlerts) {
        var reqIbge = String(Plasmoid.configuration.cityIbge || "");

        if (Plasmoid.configuration.enableInmetForecast) {
            root.inmetForecastLoading = true;
            WeatherProvider.fetchInmetForecast(
                reqIbge,
                function(data) {
                    if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                        return;
                    }
                    root.inmetForecast = data;
                    root.inmetForecastOk = true;
                    root.inmetForecastLoading = false;
                },
                function() {
                    if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                        return;
                    }
                    root.inmetForecastOk = false;
                    root.inmetForecastLoading = false;
                }
            );
        } else {
            root.inmetForecast = null;
            root.inmetForecastOk = false;
            root.inmetForecastLoading = false;
        }

        if (Plasmoid.configuration.enableInmetAlerts) {
            root.inmetAlertsLoading = true;
            WeatherProvider.fetchInmetAlerts(
                reqIbge,
                Boolean(forceAlerts),
                function(alerts) {
                    if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                        return;
                    }
                    root.inmetAlerts = alerts;
                    root.inmetAlertsLoading = false;
                },
                function() {
                    if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                        return;
                    }
                    root.inmetAlertsLoading = false;
                }
            );
        } else {
            root.inmetAlerts = [];
            root.inmetAlertsLoading = false;
        }
    }

    function refreshAll(forceAlerts) {
        refreshWeather();
        refreshRadar();
        refreshInmet(Boolean(forceAlerts));
    }

    function selectCity(cityObj) {
        if (!cityObj) {
            return;
        }
        Plasmoid.configuration.cityIbge = String(cityObj.ibge);
        Plasmoid.configuration.cityName = String(cityObj.name);
        Plasmoid.configuration.cityUf = String(cityObj.uf || "PR");
        Plasmoid.configuration.latitude = Number(cityObj.lat);
        Plasmoid.configuration.longitude = Number(cityObj.lon);
    }

    Timer {
        id: refreshTimer
        interval: Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000
        repeat: true
        running: true
        onTriggered: root.refreshAll(true)
    }

    Timer {
        id: configDebounceTimer
        interval: 120
        repeat: false
        onTriggered: root.refreshAll(false)
    }

    Connections {
        target: Plasmoid.configuration
        function onCityIbgeChanged() {
            root.inmetForecast = null;
            root.inmetForecastOk = false;
            root.inmetAlerts = [];
            configDebounceTimer.restart();
        }
        function onCityUfChanged() {
            configDebounceTimer.restart();
        }
        function onLatitudeChanged() {
            configDebounceTimer.restart();
        }
        function onLongitudeChanged() {
            configDebounceTimer.restart();
        }
        function onCustomEndpointUrlChanged() {
            configDebounceTimer.restart();
        }
        function onEnableInmetForecastChanged() {
            root.refreshInmet(false);
        }
        function onEnableInmetAlertsChanged() {
            root.refreshInmet(false);
        }
        function onRefreshMinutesChanged() {
            refreshTimer.restart();
        }
    }

    Component.onCompleted: {
        refreshAll(true);
    }
}
