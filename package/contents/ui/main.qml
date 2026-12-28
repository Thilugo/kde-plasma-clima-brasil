import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/brasil_airports.js" as BrasilAirports
import "../code/weather_codes.js" as WeatherCodes
import "../code/weather_provider.js" as WeatherProvider

PlasmoidItem {
    id: root

    property var weatherData: null
    property var radarData: null
    property var inmetForecast: null
    property var inmetAlerts: []
    property var metarData: null
    property bool loading: false
    property bool radarLoading: false
    property bool metarLoading: false
    property bool inmetForecastLoading: false
    property bool inmetAlertsLoading: false
    property bool inmetForecastOk: false
    property string openMeteoError: ""
    property string inmetError: ""
    property string radarError: ""
    property string lastUpdatedText: ""

    property double lastSuccessEpochMs: 0
    property string lastRefreshDateKey: ""
    property int currentHour: new Date().getHours()
    property int startupRetryStep: 0
    readonly property var startupRetryDelays: [5000, 15000, 35000, 60000]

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
    readonly property bool hasMetar: metarData !== null
        && metarData.temperature !== null
        && metarData.temperature !== undefined
    readonly property bool hasInmet: inmetForecast !== null
        && inmetForecast.todayPeriods !== undefined
        && inmetForecast.todayPeriods.length > 0
    readonly property bool hasAnyData: hasInmet || hasMetar || hasWeather
    readonly property var activeInmetPeriod: hasInmet
        ? WeatherProvider.getCurrentInmetPeriod(inmetForecast.todayPeriods, root.currentHour)
        : null
    readonly property var activeMetarCondition: hasMetar
        ? WeatherCodes.getMetarConditionInfo(metarData.weatherTokens, metarData.skyCover, isDayNow)
        : null
    readonly property bool isDayNow: hasWeather
        ? Boolean(weatherData.current.isDay)
        : (root.currentHour >= 6 && root.currentHour < 18)

    readonly property string errorMessage: (!hasAnyData && !loading && !inmetForecastLoading && !metarLoading)
        ? (inmetError.length > 0 ? inmetError : openMeteoError)
        : ""

    readonly property string currentIconName: {
        if (!hasCity) {
            return "weather-few-clouds";
        }
        if (activeMetarCondition && activeMetarCondition.icon) {
            return activeMetarCondition.icon;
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
        if (activeMetarCondition && activeMetarCondition.desc) {
            return activeMetarCondition.desc;
        }
        if (activeInmetPeriod && activeInmetPeriod.resumo && activeInmetPeriod.resumo.length > 0) {
            return activeInmetPeriod.resumo;
        }
        if (hasWeather) {
            return WeatherCodes.getWeatherDescription(weatherData.current.weatherCode);
        }
        if (hasMetar) {
            return "Observação METAR (" + metarData.icao + ")";
        }
        return "Carregando...";
    }

    // Current temperature priority: nearby airport METAR (REDEMET/DECEA <= 50 km) -> Open-Meteo -> INMET max
    readonly property string currentTempText: {
        if (hasMetar) {
            return Math.round(metarData.temperature) + "°";
        }
        if (hasWeather && weatherData.current.temperature !== null && weatherData.current.temperature !== undefined) {
            return Math.round(weatherData.current.temperature) + "°";
        }
        if (activeInmetPeriod && activeInmetPeriod.tempMax !== null && activeInmetPeriod.tempMax !== undefined) {
            return Math.round(activeInmetPeriod.tempMax) + "°";
        }
        return "--°";
    }

    readonly property var currentFeelsLike: {
        if (hasMetar && metarData.feelsLike !== null && metarData.feelsLike !== undefined) {
            return metarData.feelsLike;
        }
        if (hasWeather && weatherData.current.feelsLike !== null && weatherData.current.feelsLike !== undefined) {
            return weatherData.current.feelsLike;
        }
        return null;
    }

    readonly property string sourceLabel: {
        var parts = [];
        if (inmetForecastOk) {
            parts.push("INMET");
        }
        if (hasMetar) {
            parts.push("METAR " + metarData.icao);
        }
        if (hasWeather) {
            parts.push(parts.length === 0 ? "Open-Meteo (fallback)" : "Open-Meteo");
        }
        return parts.length > 0 ? parts.join(" · ") : "INMET · Open-Meteo";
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

        var c = hasWeather ? weatherData.current : null;
        var humVal = (hasMetar && metarData.humidity !== null)
            ? Math.round(metarData.humidity) + "%"
            : (c && c.humidity !== null && c.humidity !== undefined ? Math.round(c.humidity) + "%" : "--");
        var windVal = "--";
        if (hasMetar && metarData.windSpeed !== null) {
            windVal = Math.round(metarData.windSpeed) + " km/h"
                + (metarData.windDirection !== null ? " " + WeatherCodes.windDirectionToCardinal(metarData.windDirection) : (metarData.windVariable ? " VRB" : ""));
        } else if (c && c.windSpeed !== null && c.windSpeed !== undefined) {
            windVal = Math.round(c.windSpeed) + " km/h " + WeatherCodes.windDirectionToCardinal(c.windDirection);
        }

        var lines = [alertPrefix + currentConditionDesc];
        if (hasMetar) {
            var metarFeels = (currentFeelsLike !== null && currentFeelsLike !== undefined)
                ? " · Sensação: " + Math.round(currentFeelsLike) + "°C"
                : "";
            lines.push("Aeroporto " + metarData.icao + " (" + Math.round(metarData.distanceKm) + " km)" + metarFeels);
            lines.push("Umidade: " + humVal + " · Vento: " + windVal + (metarData.pressure !== null ? " · " + metarData.pressure + " hPa" : ""));
        } else if (c) {
            var feels = (c.feelsLike !== null && c.feelsLike !== undefined) ? Math.round(c.feelsLike) + "°C" : "--";
            var rain = (c.precipitation !== null && c.precipitation !== undefined) ? c.precipitation.toFixed(1) + " mm" : "0.0 mm";
            lines.push("Sensação: " + feels + " · Umidade: " + humVal);
            lines.push("Vento: " + windVal + " · Chuva: " + rain);
        } else if (activeInmetPeriod && activeInmetPeriod.tempMin !== null && activeInmetPeriod.tempMax !== null) {
            lines.push("Mín: " + Math.round(activeInmetPeriod.tempMin) + "°C · Máx: " + Math.round(activeInmetPeriod.tempMax) + "°C");
        }
        return lines.join("\n");
    }

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }

    function localDateKey() {
        return WeatherProvider.getLocalTodayIso();
    }

    function markRefreshSuccess(updatedAtText) {
        root.lastSuccessEpochMs = Date.now();
        root.lastRefreshDateKey = localDateKey();
        if (updatedAtText && updatedAtText.length > 0) {
            root.lastUpdatedText = updatedAtText;
        }
        if (root.hasWeather && root.inmetForecastOk && root.radarData !== null) {
            startupRetryTimer.stop();
        }
    }

    function scheduleStartupRetries() {
        if (!root.hasCity) {
            startupRetryTimer.stop();
            return;
        }
        root.startupRetryStep = 0;
        startupRetryTimer.interval = root.startupRetryDelays[0];
        startupRetryTimer.restart();
    }

    function clearData() {
        startupRetryTimer.stop();
        root.weatherData = null;
        root.radarData = null;
        root.inmetForecast = null;
        root.inmetAlerts = [];
        root.metarData = null;
        root.inmetForecastOk = false;
        root.loading = false;
        root.radarLoading = false;
        root.metarLoading = false;
        root.inmetForecastLoading = false;
        root.inmetAlertsLoading = false;
        root.openMeteoError = "";
        root.inmetError = "";
        root.radarError = "";
        root.lastUpdatedText = "";
        root.lastSuccessEpochMs = 0;
        root.lastRefreshDateKey = "";
        root.startupRetryStep = 0;
    }

    function refreshMetar() {
        if (!root.hasCity) {
            root.metarData = null;
            root.metarLoading = false;
            return;
        }
        var reqIbge = String(Plasmoid.configuration.cityIbge || "");
        root.metarLoading = true;

        WeatherProvider.fetchNearestMetar(
            Plasmoid.configuration.latitude,
            Plasmoid.configuration.longitude,
            BrasilAirports,
            function(data) {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.metarData = data;
                root.markRefreshSuccess(data.updatedAt);
                root.metarLoading = false;
            },
            function() {
                if (String(Plasmoid.configuration.cityIbge || "") !== reqIbge) {
                    return;
                }
                root.metarData = null;
                root.metarLoading = false;
            }
        );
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
                root.markRefreshSuccess(data.updatedAt);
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
                if (root.hasWeather && root.inmetForecastOk) {
                    startupRetryTimer.stop();
                }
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
                root.markRefreshSuccess(data.updatedAt);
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
        root.currentHour = new Date().getHours();
        refreshInmet(Boolean(forceAlerts));
        refreshMetar();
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

    onExpandedChanged: {
        if (!root.expanded || !root.hasCity) {
            return;
        }
        root.currentHour = new Date().getHours();
        var ageMs = root.lastSuccessEpochMs > 0 ? (Date.now() - root.lastSuccessEpochMs) : Infinity;
        var refreshIntervalMs = Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000;
        var missingCore = !root.hasWeather || !root.inmetForecastOk || root.radarData === null;
        if (root.lastSuccessEpochMs === 0
                || ageMs >= refreshIntervalMs
                || (ageMs >= 120000 && missingCore)
                || root.lastRefreshDateKey !== root.localDateKey()) {
            root.refreshAll(true);
        }
    }

    // Retries automatically right after boot/login so data refreshes once network/Wi-Fi connects
    Timer {
        id: startupRetryTimer
        interval: 5000
        repeat: false
        onTriggered: {
            if (!root.hasCity) {
                return;
            }
            if (root.hasWeather && root.inmetForecastOk && root.radarData !== null) {
                return;
            }
            root.currentHour = new Date().getHours();
            if (!root.inmetForecastOk && !root.inmetForecastLoading) {
                root.refreshInmet(true);
            }
            if (!root.hasMetar && !root.metarLoading) {
                root.refreshMetar();
            }
            if (!root.hasWeather && !root.loading) {
                root.refreshWeather();
            }
            if (root.radarData === null && !root.radarLoading) {
                root.refreshRadar();
            }
            var nextStep = root.startupRetryStep + 1;
            if (nextStep < root.startupRetryDelays.length) {
                root.startupRetryStep = nextStep;
                startupRetryTimer.interval = root.startupRetryDelays[nextStep];
                startupRetryTimer.restart();
            }
        }
    }

    // Detects suspend/hibernate wake-ups, midnight date rollovers, hour changes, and stale METAR readings
    Timer {
        id: watchdogTimer
        interval: 60000
        repeat: true
        running: root.hasCity
        onTriggered: {
            root.currentHour = new Date().getHours();
            if (root.hasMetar && root.metarData.observedTimestampMs > 0
                    && (Date.now() - root.metarData.observedTimestampMs) > WeatherProvider.METAR_MAX_AGE_MS) {
                root.metarData = null;
            }
            var refreshIntervalMs = Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000;
            var ageMs = root.lastSuccessEpochMs > 0 ? (Date.now() - root.lastSuccessEpochMs) : Infinity;
            if (root.lastSuccessEpochMs === 0
                    || ageMs >= refreshIntervalMs
                    || root.lastRefreshDateKey !== root.localDateKey()) {
                root.refreshAll(true);
            }
        }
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
        onTriggered: {
            root.refreshAll(false);
            root.scheduleStartupRetries();
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onCityIbgeChanged() {
            root.weatherData = null;
            root.inmetForecast = null;
            root.inmetForecastOk = false;
            root.inmetAlerts = [];
            root.metarData = null;
            root.lastSuccessEpochMs = 0;
            root.lastRefreshDateKey = "";
            root.startupRetryStep = 0;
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
        scheduleStartupRetries();
    }
}
