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
    property string openMeteoError: ""
    property string inmetError: ""
    property string radarError: ""
    property string lastUpdatedText: ""

    readonly property bool hasCity: String(Plasmoid.configuration.cityIbge || "").trim().length > 0
        && String(Plasmoid.configuration.cityName || "").trim().length > 0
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
    readonly property bool hasInmet: inmetForecast !== null
        && inmetForecast.todayPeriods !== undefined
        && inmetForecast.todayPeriods.length > 0
    readonly property bool hasAnyData: hasInmet || hasWeather
    readonly property var activeInmetPeriod: hasInmet
        ? WeatherProvider.getCurrentInmetPeriod(inmetForecast.todayPeriods)
        : null
    readonly property bool isDayNow: hasWeather
        ? Boolean(weatherData.current.isDay)
        : (new Date().getHours() >= 6 && new Date().getHours() < 18)

    readonly property string errorMessage: (!hasAnyData && !loading && !inmetForecastLoading)
        ? (inmetError.length > 0 ? inmetError : openMeteoError)
        : ""

    readonly property string currentIconName: {
        if (!hasCity) {
            return "weather-few-clouds";
        }
        if (activeInmetPeriod && activeInmetPeriod.resumo) {
            var inmetIcon = WeatherCodes.getIconFromInmetSummary(activeInmetPeriod.resumo, isDayNow);
            if (inmetIcon.length > 0) {
                return inmetIcon;
            }
        }
        if (hasWeather) {
            return WeatherCodes.getWeatherIcon(weatherData.current.weatherCode, isDayNow);
        }
        return "weather-few-clouds";
    }

    readonly property string currentConditionDesc: {
        if (activeInmetPeriod && activeInmetPeriod.resumo && activeInmetPeriod.resumo.length > 0) {
            return activeInmetPeriod.resumo;
        }
        if (hasWeather) {
            return WeatherCodes.getWeatherDescription(weatherData.current.weatherCode);
        }
        return "Carregando...";
    }

    readonly property string currentTempText: {
        if (hasWeather && weatherData.current.temperature !== null && weatherData.current.temperature !== undefined) {
            return Math.round(weatherData.current.temperature) + "°";
        }
        if (activeInmetPeriod && activeInmetPeriod.tempMax !== null && activeInmetPeriod.tempMax !== undefined) {
            return Math.round(activeInmetPeriod.tempMax) + "°";
        }
        return "--°";
    }

    readonly property string sourceLabel: {
        if (inmetForecastOk && hasWeather) {
            return "INMET · Open-Meteo";
        }
        if (inmetForecastOk) {
            return "INMET";
        }
        return "Open-Meteo (fallback)";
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

    toolTipMainText: hasCity
        ? (Plasmoid.configuration.cityName + " - " + Plasmoid.configuration.cityUf + " — " + currentTempText)
        : "Clima Brasil"
    toolTipSubText: {
        if (!hasCity) {
            return "Clique para escolher um município";
        }
        var alertPrefix = "";
        if (inmetAlerts.length > 0 && inmetAlerts[0]) {
            alertPrefix = "⚠ " + inmetAlerts[0].title + " (" + inmetAlerts[0].severity + ")\n";
        }
        if (!hasAnyData) {
            return alertPrefix + (errorMessage.length > 0 ? errorMessage : "Carregando...");
        }
        if (hasWeather) {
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
                + "\nVento: " + wind + " · Chuva: " + rain;
        }
        var p = activeInmetPeriod;
        var minMax = (p && p.tempMin !== null && p.tempMax !== null)
            ? "\nMín: " + Math.round(p.tempMin) + "°C · Máx: " + Math.round(p.tempMax) + "°C"
            : "";
        return alertPrefix + currentConditionDesc + minMax;
    }

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }

    function clearData() {
        root.weatherData = null;
        root.radarData = null;
        root.inmetForecast = null;
        root.inmetAlerts = [];
        root.inmetForecastOk = false;
        root.loading = false;
        root.radarLoading = false;
        root.inmetForecastLoading = false;
        root.inmetAlertsLoading = false;
        root.openMeteoError = "";
        root.inmetError = "";
        root.radarError = "";
        root.lastUpdatedText = "";
    }

    function refreshWeather() {
        if (!root.hasCity) {
            clearData();
            return;
        }
        var reqIbge = String(Plasmoid.configuration.cityIbge || "");
        root.loading = true;
        root.openMeteoError = "";

        var cfg = {
            cityIbge: reqIbge,
            cityName: Plasmoid.configuration.cityName,
            cityUf: Plasmoid.configuration.cityUf,
            latitude: Plasmoid.configuration.latitude,
            longitude: Plasmoid.configuration.longitude
        };

        WeatherProvider.fetchWeather(
            cfg,
            function(data) {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.weatherData = data;
                root.lastUpdatedText = data.updatedAt || root.lastUpdatedText;
                root.openMeteoError = "";
                root.loading = false;
            },
            function(errMsg) {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.openMeteoError = errMsg || "Não foi possível atualizar.";
                root.loading = false;
            }
        );
    }

    function refreshRadar() {
        if (!root.hasCity) {
            root.radarData = null;
            root.radarError = "";
            root.radarLoading = false;
            return;
        }
        root.radarLoading = true;
        root.radarError = "";

        WeatherProvider.fetchRadar(
            function(data) {
                root.radarData = data;
                root.radarError = "";
                root.radarLoading = false;
            },
            function(errMsg) {
                root.radarError = errMsg || "Radar indisponível.";
                root.radarLoading = false;
            }
        );
    }

    function refreshInmet(forceAlerts) {
        if (!root.hasCity) {
            root.inmetForecast = null;
            root.inmetForecastOk = false;
            root.inmetAlerts = [];
            root.inmetForecastLoading = false;
            root.inmetAlertsLoading = false;
            root.inmetError = "";
            return;
        }

        var reqIbge = String(Plasmoid.configuration.cityIbge || "");

        root.inmetForecastLoading = true;
        root.inmetError = "";
        WeatherProvider.fetchInmetForecast(
            reqIbge,
            function(data) {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.inmetForecast = data;
                root.inmetForecastOk = true;
                root.inmetError = "";
                root.lastUpdatedText = data.updatedAt || root.lastUpdatedText;
                root.inmetForecastLoading = false;
            },
            function(errMsg) {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.inmetForecastOk = false;
                root.inmetError = errMsg || "INMET indisponível.";
                root.inmetForecastLoading = false;
            }
        );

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
        if (!root.hasCity) {
            clearData();
            return;
        }
        refreshInmet(Boolean(forceAlerts));
        refreshWeather();
        refreshRadar();
    }

    function selectCity(cityObj) {
        if (!cityObj) {
            return;
        }
        Plasmoid.configuration.cityIbge = String(cityObj.ibge);
        Plasmoid.configuration.cityName = String(cityObj.name);
        Plasmoid.configuration.cityUf = String(cityObj.uf || "");
        Plasmoid.configuration.latitude = Number(cityObj.lat);
        Plasmoid.configuration.longitude = Number(cityObj.lon);
    }

    Timer {
        id: refreshTimer
        interval: Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000
        repeat: true
        running: root.hasCity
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
