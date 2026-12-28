.pragma library

var WEEKDAYS_PT = ["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"];
var DEFAULT_USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36";
var INMET_ALERTS_TTL_MS = 600000;
var _inmetAlertsCache = { fetchedAt: 0, raw: null };

function ddmmyyyyToIso(dateStr) {
    if (!dateStr || typeof dateStr !== "string") {
        return "";
    }
    var parts = dateStr.trim().split("/");
    if (parts.length !== 3) {
        return dateStr;
    }
    return parts[2] + "-" + pad2(parseInt(parts[1], 10)) + "-" + pad2(parseInt(parts[0], 10));
}

function formatInmetDateTime(str) {
    if (!str || typeof str !== "string") {
        return "";
    }
    var s = str.trim();
    if (s.length >= 16 && s.charAt(4) === "-") {
        return s.slice(8, 10) + "/" + s.slice(5, 7) + " " + s.slice(11, 16);
    }
    return s;
}

function parsePythonStringList(rawVal) {
    if (Array.isArray(rawVal)) {
        var arr = [];
        for (var a = 0; a < rawVal.length; a++) {
            var item = String(rawVal[a] || "").trim();
            if (item.length > 0) {
                arr.push(item);
            }
        }
        return arr;
    }
    if (!rawVal || typeof rawVal !== "string") {
        return [];
    }
    var s = rawVal.trim();
    if (s.length === 0) {
        return [];
    }
    var out = [];
    var re = /(['"])((?:\\.|(?!\1).)*)\1/g;
    var match;
    while ((match = re.exec(s)) !== null) {
        var cleaned = match[2]
            .replace(/\\'/g, "'")
            .replace(/\\"/g, "\"")
            .replace(/\\\\/g, "\\")
            .trim();
        if (cleaned.length > 0) {
            out.push(cleaned);
        }
    }
    if (out.length === 0) {
        var fallback = s.replace(/^\[|\]$/g, "").trim();
        if (fallback.length > 0) {
            out.push(fallback);
        }
    }
    return out;
}

function pad2(n) {
    return n < 10 ? "0" + n : String(n);
}

function formatCurrentTime(dateObj) {
    var d = dateObj || new Date();
    return pad2(d.getHours()) + ":" + pad2(d.getMinutes());
}

function parseIsoDateLocal(dateStr) {
    if (!dateStr || typeof dateStr !== "string") {
        return new Date();
    }
    var parts = dateStr.slice(0, 10).split("-");
    if (parts.length !== 3) {
        return new Date();
    }
    return new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
}

function getLocalTodayIso() {
    var now = new Date();
    return now.getFullYear() + "-" + pad2(now.getMonth() + 1) + "-" + pad2(now.getDate());
}

function getDayLabel(dateStr, fallbackIndex) {
    if (!dateStr || typeof dateStr !== "string") {
        if (fallbackIndex === 0) {
            return "Hoje";
        }
        if (fallbackIndex === 1) {
            return "Amanhã";
        }
        return "";
    }
    var target = parseIsoDateLocal(dateStr);
    var now = new Date();
    var todayMidnight = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    var diffDays = Math.round((target.getTime() - todayMidnight.getTime()) / 86400000);
    if (diffDays === 0) {
        return "Hoje";
    }
    if (diffDays === 1) {
        return "Amanhã";
    }
    return WEEKDAYS_PT[target.getDay()];
}

function buildOpenMeteoUrl(lat, lon) {
    return "https://api.open-meteo.com/v1/forecast"
        + "?latitude=" + encodeURIComponent(String(lat))
        + "&longitude=" + encodeURIComponent(String(lon))
        + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,wind_direction_10m,surface_pressure"
        + "&hourly=temperature_2m,precipitation_probability,precipitation,weather_code,is_day"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,wind_speed_10m_max"
        + "&timezone=auto"
        + "&forecast_days=7";
}

function parseOpenMeteoResponse(raw, sourceLabel) {
    if (!raw || !raw.current) {
        throw new Error("Resposta meteorológica inválida");
    }

    var c = raw.current;
    var current = {
        time: c.time || "",
        temperature: c.temperature_2m,
        feelsLike: c.apparent_temperature,
        humidity: c.relative_humidity_2m,
        precipitation: c.precipitation,
        weatherCode: c.weather_code,
        isDay: c.is_day !== undefined ? c.is_day : 1,
        windSpeed: c.wind_speed_10m,
        windDirection: c.wind_direction_10m,
        pressure: c.surface_pressure
    };

    var hourly = [];
    if (raw.hourly && Array.isArray(raw.hourly.time)) {
        var times = raw.hourly.time;
        var currentHourPrefix = (c.time || "").slice(0, 13);
        var startIdx = 0;
        if (currentHourPrefix.length === 13) {
            startIdx = times.length;
            for (var i = 0; i < times.length; i++) {
                if (times[i] && times[i].slice(0, 13) > currentHourPrefix) {
                    startIdx = i;
                    break;
                }
            }
        }
        var endIdx = Math.min(times.length, startIdx + 12);
        for (var h = startIdx; h < endIdx; h++) {
            var t = times[h] || "";
            var label = t.slice(11, 16);
            hourly.push({
                time: t,
                label: label,
                temperature: raw.hourly.temperature_2m ? raw.hourly.temperature_2m[h] : null,
                precipProb: raw.hourly.precipitation_probability ? raw.hourly.precipitation_probability[h] : 0,
                precipitation: raw.hourly.precipitation ? raw.hourly.precipitation[h] : 0,
                weatherCode: raw.hourly.weather_code ? raw.hourly.weather_code[h] : 0,
                isDay: raw.hourly.is_day ? raw.hourly.is_day[h] : 1
            });
        }
    }

    var daily = [];
    if (raw.daily && Array.isArray(raw.daily.time)) {
        var count = Math.min(7, raw.daily.time.length);
        for (var d = 0; d < count; d++) {
            var dateStr = raw.daily.time[d];
            var dt = parseIsoDateLocal(dateStr);
            daily.push({
                date: dateStr,
                dayLabel: getDayLabel(dateStr, d),
                dateShort: pad2(dt.getDate()) + "/" + pad2(dt.getMonth() + 1),
                weatherCode: raw.daily.weather_code ? raw.daily.weather_code[d] : 0,
                tempMax: raw.daily.temperature_2m_max ? raw.daily.temperature_2m_max[d] : null,
                tempMin: raw.daily.temperature_2m_min ? raw.daily.temperature_2m_min[d] : null,
                precipSum: raw.daily.precipitation_sum ? raw.daily.precipitation_sum[d] : 0,
                precipProb: raw.daily.precipitation_probability_max ? raw.daily.precipitation_probability_max[d] : 0,
                windMax: raw.daily.wind_speed_10m_max ? raw.daily.wind_speed_10m_max[d] : null
            });
        }
    }

    return {
        source: sourceLabel || "Open-Meteo",
        updatedAt: formatCurrentTime(new Date()),
        timezoneAbbreviation: raw.timezone_abbreviation || "",
        current: current,
        hourly: hourly,
        daily: daily
    };
}

function httpGetText(url, timeoutMs, onSuccess, onError) {
    var xhr = new XMLHttpRequest();
    var settled = false;
    function finishSuccess(text) {
        if (settled) {
            return;
        }
        settled = true;
        onSuccess(text);
    }
    function finishError(msg) {
        if (settled) {
            return;
        }
        settled = true;
        onError(msg);
    }
    xhr.timeout = timeoutMs || 12000;
    xhr.open("GET", url, true);
    xhr.setRequestHeader("User-Agent", DEFAULT_USER_AGENT);
    xhr.onreadystatechange = function() {
        if (xhr.readyState !== XMLHttpRequest.DONE) {
            return;
        }
        if (xhr.status >= 200 && xhr.status < 300 && xhr.responseText) {
            finishSuccess(xhr.responseText);
        } else {
            finishError("Falha na requisição (HTTP " + xhr.status + ")");
        }
    };
    xhr.ontimeout = function() {
        finishError("Tempo esgotado ao consultar o serviço.");
    };
    xhr.onerror = function() {
        finishError("Sem conexão com o serviço.");
    };
    xhr.send();
}

function httpGetJson(url, timeoutMs, onSuccess, onError) {
    var xhr = new XMLHttpRequest();
    var settled = false;
    function finishSuccess(data) {
        if (settled) {
            return;
        }
        settled = true;
        onSuccess(data);
    }
    function finishError(msg) {
        if (settled) {
            return;
        }
        settled = true;
        onError(msg);
    }
    xhr.timeout = timeoutMs || 15000;
    xhr.open("GET", url, true);
    xhr.setRequestHeader("User-Agent", DEFAULT_USER_AGENT);
    xhr.setRequestHeader("Accept", "application/json");
    xhr.onreadystatechange = function() {
        if (xhr.readyState !== XMLHttpRequest.DONE) {
            return;
        }
        if (xhr.status >= 200 && xhr.status < 300) {
            try {
                var parsed = JSON.parse(xhr.responseText);
                finishSuccess(parsed);
            } catch (e) {
                finishError("Erro ao interpretar resposta JSON: " + e.message);
            }
        } else {
            finishError("Falha na requisição (HTTP " + xhr.status + ")");
        }
    };
    xhr.ontimeout = function() {
        finishError("Tempo esgotado ao consultar o serviço.");
    };
    xhr.onerror = function() {
        finishError("Sem conexão com o serviço.");
    };
    xhr.send();
}

function fetchOpenMeteo(config, onSuccess, onError) {
    var url = buildOpenMeteoUrl(config.latitude, config.longitude);
    httpGetJson(url, 15000, function(raw) {
        try {
            var data = parseOpenMeteoResponse(raw, "Open-Meteo");
            onSuccess(data);
        } catch (e) {
            onError(e.message || "Erro ao processar dados do Open-Meteo.");
        }
    }, onError);
}

function fetchWeather(config, onSuccess, onError) {
    fetchOpenMeteo(config, onSuccess, onError);
}

function fetchRadar(onSuccess, onError) {
    var url = "https://api.rainviewer.com/public/weather-maps.json";
    httpGetJson(url, 15000, function(raw) {
        if (!raw || !raw.host || !raw.radar) {
            onError("Dados de radar indisponíveis.");
            return;
        }
        var past = Array.isArray(raw.radar.past) ? raw.radar.past : [];
        var nowcast = Array.isArray(raw.radar.nowcast) ? raw.radar.nowcast : [];
        var frames = [];
        for (var i = 0; i < past.length; i++) {
            frames.push({
                time: past[i].time,
                path: past[i].path,
                isNowcast: false
            });
        }
        for (var j = 0; j < nowcast.length; j++) {
            frames.push({
                time: nowcast[j].time,
                path: nowcast[j].path,
                isNowcast: true
            });
        }
        if (frames.length === 0) {
            onError("Nenhum quadro de radar disponível no momento.");
            return;
        }
        onSuccess({
            host: raw.host,
            generated: raw.generated || 0,
            frames: frames
        });
    }, onError);
}

function latLonToTile(lat, lon, zoom) {
    var n = Math.pow(2, zoom);
    var safeLat = Math.max(-85.05112878, Math.min(85.05112878, lat));
    var latRad = safeLat * Math.PI / 180.0;
    var x = ((lon + 180.0) / 360.0) * n;
    var y = ((1.0 - Math.log(Math.tan(latRad) + 1.0 / Math.cos(latRad)) / Math.PI) / 2.0) * n;
    var tileX = Math.floor(x);
    var tileY = Math.floor(y);
    return {
        tileX: tileX,
        tileY: tileY,
        fracX: x - tileX,
        fracY: y - tileY
    };
}

function officialForecastUrl(ibge) {
    var code = String(ibge || "").trim();
    if (code.length === 0) {
        return "https://previsao.inmet.gov.br/";
    }
    return "https://previsao.inmet.gov.br/" + encodeURIComponent(code);
}

function officialForecastLabel() {
    return "INMET";
}

function officialRadarUrl() {
    return "https://redemet.decea.mil.br";
}

function officialRadarLabel() {
    return "Radar REDEMET";
}

function inmetAlertsUrl() {
    return "https://alertas2.inmet.gov.br/";
}

function _extractInmetPeriod(obj, key, label) {
    if (!obj || typeof obj !== "object") {
        return null;
    }
    return {
        key: key,
        label: label,
        resumo: obj.resumo ? String(obj.resumo).trim() : "",
        tempMax: obj.temp_max !== undefined && obj.temp_max !== null ? Number(obj.temp_max) : null,
        tempMin: obj.temp_min !== undefined && obj.temp_min !== null ? Number(obj.temp_min) : null,
        humidityMax: obj.umidade_max !== undefined && obj.umidade_max !== null ? Number(obj.umidade_max) : null,
        humidityMin: obj.umidade_min !== undefined && obj.umidade_min !== null ? Number(obj.umidade_min) : null,
        windDir: obj.dir_vento ? String(obj.dir_vento).trim() : "",
        windInt: obj.int_vento ? String(obj.int_vento).trim() : ""
    };
}

function parseInmetForecast(raw, ibge) {
    var code = String(ibge || "").trim();
    if (!raw || typeof raw !== "object" || !raw[code] || typeof raw[code] !== "object") {
        throw new Error("Previsão INMET indisponível para o município.");
    }

    var cityObj = raw[code];
    var keys = Object.keys(cityObj);
    var entries = [];
    for (var i = 0; i < keys.length; i++) {
        var iso = ddmmyyyyToIso(keys[i]);
        if (iso.length > 0 && cityObj[keys[i]] && typeof cityObj[keys[i]] === "object") {
            entries.push({ origKey: keys[i], iso: iso, data: cityObj[keys[i]] });
        }
    }
    entries.sort(function(a, b) {
        return a.iso < b.iso ? -1 : (a.iso > b.iso ? 1 : 0);
    });

    if (entries.length === 0) {
        throw new Error("Nenhum dia encontrado na previsão do INMET.");
    }

    var todayPeriods = [];
    var sunrise = "";
    var sunset = "";
    var season = "";
    var byIsoDate = {};

    var periodDefs = [
        { key: "manha", label: "Manhã" },
        { key: "tarde", label: "Tarde" },
        { key: "noite", label: "Noite" }
    ];

    var todayIso = getLocalTodayIso();
    var todayIdx = -1;
    for (var ti = 0; ti < entries.length; ti++) {
        if (entries[ti].iso === todayIso) {
            todayIdx = ti;
            break;
        }
    }
    if (todayIdx === -1) {
        for (var tj = 0; tj < entries.length; tj++) {
            if (entries[tj].iso >= todayIso) {
                todayIdx = tj;
                break;
            }
        }
    }
    if (todayIdx === -1) {
        todayIdx = 0;
    }

    var firstDay = entries[todayIdx].data;
    var hasPeriods = Boolean(firstDay.manha || firstDay.tarde || firstDay.noite);
    if (hasPeriods) {
        for (var p = 0; p < periodDefs.length; p++) {
            var pd = periodDefs[p];
            var pObj = firstDay[pd.key];
            if (pObj && typeof pObj === "object") {
                var extracted = _extractInmetPeriod(pObj, pd.key, pd.label);
                if (extracted && extracted.resumo.length > 0) {
                    todayPeriods.push(extracted);
                }
                if (sunrise.length === 0 && pObj.nascer) {
                    sunrise = String(pObj.nascer).trim();
                }
                if (sunset.length === 0 && pObj.ocaso) {
                    sunset = String(pObj.ocaso).trim();
                }
                if (season.length === 0 && pObj.estacao) {
                    season = String(pObj.estacao).trim();
                }
            }
        }
    } else {
        var flatPeriod = _extractInmetPeriod(firstDay, "dia", "Dia");
        if (flatPeriod && flatPeriod.resumo.length > 0) {
            todayPeriods.push(flatPeriod);
        }
        if (firstDay.nascer) {
            sunrise = String(firstDay.nascer).trim();
        }
        if (firstDay.ocaso) {
            sunset = String(firstDay.ocaso).trim();
        }
        if (firstDay.estacao) {
            season = String(firstDay.estacao).trim();
        }
    }

    var dailyEntries = [];
    for (var d = todayIdx; d < entries.length; d++) {
        var dayData = entries[d].data;
        var chosen = dayData.tarde || dayData.manha || dayData.noite || dayData;
        var parsedDay = _extractInmetPeriod(chosen, "dia", "Dia");
        if (parsedDay && parsedDay.resumo.length > 0) {
            byIsoDate[entries[d].iso] = parsedDay;
            var dt = parseIsoDateLocal(entries[d].iso);
            dailyEntries.push({
                date: entries[d].iso,
                dayLabel: getDayLabel(entries[d].iso, d - todayIdx),
                dateShort: pad2(dt.getDate()) + "/" + pad2(dt.getMonth() + 1),
                resumo: parsedDay.resumo,
                tempMax: parsedDay.tempMax,
                tempMin: parsedDay.tempMin,
                humidityMax: parsedDay.humidityMax,
                humidityMin: parsedDay.humidityMin,
                windDir: parsedDay.windDir,
                windInt: parsedDay.windInt
            });
        }
    }

    return {
        updatedAt: formatCurrentTime(new Date()),
        sunrise: sunrise,
        sunset: sunset,
        season: season,
        todayPeriods: todayPeriods,
        byIsoDate: byIsoDate,
        dailyEntries: dailyEntries
    };
}

function getCurrentInmetPeriod(todayPeriods, hourOverride) {
    if (!Array.isArray(todayPeriods) || todayPeriods.length === 0) {
        return null;
    }
    var hour = (hourOverride !== undefined && hourOverride !== null && !isNaN(hourOverride))
        ? Number(hourOverride)
        : new Date().getHours();
    var targetKey = hour < 12 ? "manha" : (hour < 18 ? "tarde" : "noite");
    for (var i = 0; i < todayPeriods.length; i++) {
        if (todayPeriods[i] && todayPeriods[i].key === targetKey) {
            return todayPeriods[i];
        }
    }
    if (targetKey === "noite") {
        for (var j = 0; j < todayPeriods.length; j++) {
            if (todayPeriods[j] && todayPeriods[j].key === "tarde") {
                return todayPeriods[j];
            }
        }
    }
    return todayPeriods[0];
}

function mergeDailyForecast(openMeteoDaily, inmetForecast, weatherCodesModule) {
    var omList = Array.isArray(openMeteoDaily) ? openMeteoDaily : [];
    var byIso = (inmetForecast && inmetForecast.byIsoDate) ? inmetForecast.byIsoDate : null;
    var merged = [];

    if (omList.length > 0) {
        for (var i = 0; i < omList.length; i++) {
            var om = omList[i];
            var inmetDay = (byIso && om.date && byIso[om.date]) ? byIso[om.date] : null;
            var iconFromInmet = (inmetDay && weatherCodesModule)
                ? weatherCodesModule.getIconFromInmetSummary(inmetDay.resumo, true)
                : "";
            var fallbackIcon = weatherCodesModule
                ? weatherCodesModule.getWeatherIcon(om.weatherCode, true)
                : "weather-few-clouds";

            merged.push({
                date: om.date,
                dayLabel: om.dayLabel,
                dateShort: om.dateShort,
                weatherCode: om.weatherCode,
                iconName: iconFromInmet.length > 0 ? iconFromInmet : fallbackIcon,
                summary: inmetDay ? inmetDay.resumo : (weatherCodesModule ? weatherCodesModule.getWeatherDescription(om.weatherCode) : ""),
                isInmet: Boolean(inmetDay),
                tempMax: (inmetDay && inmetDay.tempMax !== null) ? inmetDay.tempMax : om.tempMax,
                tempMin: (inmetDay && inmetDay.tempMin !== null) ? inmetDay.tempMin : om.tempMin,
                precipSum: om.precipSum,
                precipProb: om.precipProb
            });
        }
        return merged;
    }

    if (inmetForecast && Array.isArray(inmetForecast.dailyEntries)) {
        for (var k = 0; k < inmetForecast.dailyEntries.length; k++) {
            var entry = inmetForecast.dailyEntries[k];
            var ic = weatherCodesModule
                ? weatherCodesModule.getIconFromInmetSummary(entry.resumo, true)
                : "";
            merged.push({
                date: entry.date,
                dayLabel: entry.dayLabel,
                dateShort: entry.dateShort,
                weatherCode: 0,
                iconName: ic.length > 0 ? ic : "weather-few-clouds",
                summary: entry.resumo,
                isInmet: true,
                tempMax: entry.tempMax,
                tempMin: entry.tempMin,
                precipSum: null,
                precipProb: null
            });
        }
    }

    return merged;
}

function fetchInmetForecast(ibge, onSuccess, onError) {
    var code = String(ibge || "").trim();
    if (code.length === 0) {
        onError("Código IBGE inválido.");
        return;
    }
    var url = "https://apiprevmet3.inmet.gov.br/previsao/" + encodeURIComponent(code);
    httpGetJson(url, 15000, function(raw) {
        try {
            var parsed = parseInmetForecast(raw, code);
            onSuccess(parsed);
        } catch (e) {
            onError(e.message || "Erro ao processar previsão do INMET.");
        }
    }, onError);
}

function _alertSeverityMeta(severityText) {
    var s = String(severityText || "").toLowerCase();
    if (s.indexOf("grande perigo") !== -1) {
        return { rank: 3, color: "#dc2626" };
    }
    if (s.indexOf("perigo") !== -1 && s.indexOf("potencial") === -1) {
        return { rank: 2, color: "#f97316" };
    }
    return { rank: 1, color: "#eab308" };
}

function filterInmetAlerts(raw, ibge) {
    var code = String(ibge || "").trim();
    if (!raw || typeof raw !== "object" || code.length === 0) {
        return [];
    }

    var seen = {};
    var results = [];
    var buckets = [
        { list: Array.isArray(raw.hoje) ? raw.hoje : [], isToday: true },
        { list: Array.isArray(raw.futuro) ? raw.futuro : [], isToday: false }
    ];

    for (var b = 0; b < buckets.length; b++) {
        var bucket = buckets[b];
        for (var i = 0; i < bucket.list.length; i++) {
            var item = bucket.list[i];
            if (!item || item.encerrado === true) {
                continue;
            }
            var geo = "," + String(item.geocodes || "").replace(/\s+/g, "") + ",";
            if (geo.indexOf("," + code + ",") === -1) {
                continue;
            }
            var alertId = String(item.id_aviso !== undefined && item.id_aviso !== null ? item.id_aviso : item.id);
            if (seen[alertId]) {
                continue;
            }
            seen[alertId] = true;

            var severity = item.severidade ? String(item.severidade).trim() : "Perigo Potencial";
            var meta = _alertSeverityMeta(severity);
            var startRaw = item.inicio ? String(item.inicio).trim() : "";
            var endRaw = item.fim ? String(item.fim).trim() : "";

            results.push({
                id: alertId,
                isToday: bucket.isToday,
                title: item.descricao ? String(item.descricao).trim() : "Aviso Meteorológico",
                severity: severity,
                severityRank: meta.rank,
                color: meta.color,
                startRaw: startRaw,
                start: formatInmetDateTime(startRaw),
                end: formatInmetDateTime(endRaw),
                risks: parsePythonStringList(item.riscos),
                instructions: parsePythonStringList(item.instrucoes)
            });
        }
    }

    results.sort(function(a, b) {
        if (a.isToday !== b.isToday) {
            return a.isToday ? -1 : 1;
        }
        if (a.severityRank !== b.severityRank) {
            return b.severityRank - a.severityRank;
        }
        return a.startRaw < b.startRaw ? -1 : (a.startRaw > b.startRaw ? 1 : 0);
    });

    return results;
}

function fetchInmetAlerts(ibge, forceRefresh, onSuccess, onError) {
    var now = Date.now();
    if (!forceRefresh && _inmetAlertsCache.raw !== null && (now - _inmetAlertsCache.fetchedAt) < INMET_ALERTS_TTL_MS) {
        onSuccess(filterInmetAlerts(_inmetAlertsCache.raw, ibge));
        return;
    }

    var url = "https://apiprevmet3.inmet.gov.br/avisos/ativos";
    httpGetJson(url, 18000, function(raw) {
        if (!raw || typeof raw !== "object") {
            onError("Resposta de alertas do INMET inválida.");
            return;
        }
        _inmetAlertsCache = { fetchedAt: Date.now(), raw: raw };
        onSuccess(filterInmetAlerts(raw, ibge));
    }, onError);
}

var METAR_MAX_AGE_MS = 3 * 3600 * 1000;
var HOURLY_BIAS_HORIZON_HOURS = 4.0;
var HOURLY_BIAS_MAX_ABS = 12.0;

function _parseIsoDateTimeAsUtcMs(isoStr) {
    if (!isoStr || typeof isoStr !== "string") {
        return null;
    }
    var m = isoStr.match(/^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/);
    if (!m) {
        return null;
    }
    return Date.UTC(
        parseInt(m[1], 10),
        parseInt(m[2], 10) - 1,
        parseInt(m[3], 10),
        parseInt(m[4], 10),
        parseInt(m[5], 10)
    );
}

function computeApparentTemperature(tempC, humidityPct, windKmh) {
    if (tempC === null || tempC === undefined || isNaN(tempC)) {
        return null;
    }
    var t = Number(tempC);
    var vKmh = (windKmh !== null && windKmh !== undefined && !isNaN(windKmh))
        ? Math.max(0, Number(windKmh))
        : 0;
    if (humidityPct !== null && humidityPct !== undefined && !isNaN(humidityPct)) {
        var rh = Math.max(0, Math.min(100, Number(humidityPct)));
        var e = (rh / 100.0) * 6.105 * Math.exp((17.27 * t) / (237.7 + t));
        var vMs = vKmh / 3.6;
        var at = t + 0.33 * e - 0.70 * vMs - 4.00;
        return Math.round(at * 10) / 10;
    }
    if (t <= 10 && vKmh > 4.8) {
        var wc = 13.12 + 0.6215 * t - 11.37 * Math.pow(vKmh, 0.16) + 0.3965 * t * Math.pow(vKmh, 0.16);
        return Math.round(wc * 10) / 10;
    }
    return Math.round(t * 10) / 10;
}

function calibrateHourlyWithMetar(hourlyList, openMeteoCurrent, metarData) {
    if (!Array.isArray(hourlyList) || hourlyList.length === 0) {
        return [];
    }
    if (!metarData || metarData.temperature === null || metarData.temperature === undefined
            || !openMeteoCurrent || openMeteoCurrent.temperature === null || openMeteoCurrent.temperature === undefined) {
        return hourlyList;
    }
    var rawBias = Number(metarData.temperature) - Number(openMeteoCurrent.temperature);
    if (isNaN(rawBias) || Math.abs(rawBias) < 0.05) {
        return hourlyList;
    }
    var bias = Math.max(-HOURLY_BIAS_MAX_ABS, Math.min(HOURLY_BIAS_MAX_ABS, rawBias));
    var baseMs = _parseIsoDateTimeAsUtcMs(openMeteoCurrent.time);
    var out = [];
    for (var i = 0; i < hourlyList.length; i++) {
        var item = hourlyList[i];
        var itemMs = item ? _parseIsoDateTimeAsUtcMs(item.time) : null;
        var deltaHours = (baseMs !== null && itemMs !== null)
            ? Math.max(0, (itemMs - baseMs) / 3600000.0)
            : (i + 1);
        var weight = deltaHours < HOURLY_BIAS_HORIZON_HOURS
            ? (1.0 - deltaHours / HOURLY_BIAS_HORIZON_HOURS)
            : 0;
        var calibratedTemp = item.temperature;
        if (item.temperature !== null && item.temperature !== undefined && !isNaN(item.temperature) && weight > 0) {
            calibratedTemp = Math.round((Number(item.temperature) + bias * weight) * 10) / 10;
        }
        out.push({
            time: item.time,
            label: item.label,
            temperature: calibratedTemp,
            precipProb: item.precipProb,
            precipitation: item.precipitation,
            weatherCode: item.weatherCode,
            isDay: item.isDay
        });
    }
    return out;
}

function _parseMetarNumber(tok) {
    if (!tok || typeof tok !== "string") {
        return null;
    }
    var neg = tok.charAt(0) === "M";
    var num = parseInt(neg ? tok.slice(1) : tok, 10);
    if (isNaN(num)) {
        return null;
    }
    return neg ? -num : num;
}

function _parseMetarTimestamp(rawText, metarLine) {
    var tgMatch = rawText.match(/^(\d{4})\/(\d{2})\/(\d{2})\s+(\d{2}):(\d{2})/);
    if (tgMatch) {
        var utcMs = Date.UTC(
            parseInt(tgMatch[1], 10),
            parseInt(tgMatch[2], 10) - 1,
            parseInt(tgMatch[3], 10),
            parseInt(tgMatch[4], 10),
            parseInt(tgMatch[5], 10)
        );
        var localDate = new Date(utcMs);
        return {
            timestampMs: utcMs,
            observedAt: pad2(localDate.getHours()) + ":" + pad2(localDate.getMinutes())
        };
    }

    var zMatch = metarLine.match(/(?:^|\s)(\d{2})(\d{2})(\d{2})Z(?=\s|$)/);
    if (zMatch) {
        var now = new Date();
        var day = parseInt(zMatch[1], 10);
        var hour = parseInt(zMatch[2], 10);
        var min = parseInt(zMatch[3], 10);
        var year = now.getUTCFullYear();
        var month = now.getUTCMonth();
        if (day > now.getUTCDate() + 1) {
            month -= 1;
            if (month < 0) {
                month = 11;
                year -= 1;
            }
        }
        var zMs = Date.UTC(year, month, day, hour, min);
        var ld = new Date(zMs);
        return {
            timestampMs: zMs,
            observedAt: pad2(ld.getHours()) + ":" + pad2(ld.getMinutes())
        };
    }

    return { timestampMs: 0, observedAt: "" };
}

function _parseMetarWeatherAndSky(metarLine) {
    var weatherTokens = [];
    var bestSky = "";
    var bestSkyRank = -1;
    if (!metarLine || typeof metarLine !== "string") {
        return { weatherTokens: weatherTokens, skyCover: bestSky };
    }

    var body = metarLine.trim().toUpperCase();
    var zMatch = body.match(/(?:^|\s)\d{6}Z(?=\s|$)/);
    if (zMatch) {
        body = body.slice(zMatch.index + zMatch[0].length);
    } else {
        body = body
            .replace(/^(METAR|SPECI)\s+/, "")
            .replace(/^COR\s+/, "")
            .replace(/^[A-Z]{4}\s+/, "");
    }

    var tokens = body.trim().split(/\s+/);
    var skyClearMap = { CAVOK: true, SKC: true, CLR: true, NSC: true, NCD: true };
    var skyLayerRank = { FEW: 1, SCT: 2, BKN: 3, OVC: 4, VV: 4 };
    var endMarkerMap = { TEMPO: true, BECMG: true, NOSIG: true, TREND: true, RMK: true, WS: true };
    var wxRe = /^(\+|-|VC)?(MI|PR|BC|DR|BL|SH|TS|FZ)?(DZ|RA|SN|SG|IC|PL|GR|GS|UP|BR|FG|FU|VA|DU|SA|HZ|PO|SQ|FC|SS|DS)+$/;
    var tsOnlyRe = /^(\+|-|VC)?TS$/;

    for (var i = 0; i < tokens.length; i++) {
        var tok = tokens[i];
        if (!tok) {
            continue;
        }
        if (/^M?\d{2}\/(M?\d{2}|\/\/)$/.test(tok)
                || /^[QA]\d{4}$/.test(tok)
                || endMarkerMap[tok]
                || /^RE[A-Z]{2,}$/.test(tok)) {
            break;
        }
        if (tok === "AUTO" || tok === "COR" || tok === "NDV" || tok === "NIL"
                || /^(\d{3}|VRB)\d{2,3}(G\d{2,3})?(KT|MPS)$/.test(tok)
                || /^\d{3}V\d{3}$/.test(tok)
                || /^\d{4}([NSEW]{1,2})?$/.test(tok)
                || /^M?\d+(\/\d+)?SM$/.test(tok)
                || /^\d+\/\d+SM$/.test(tok)
                || tok === "////"
                || /^R\d{2}[LCR]?\//.test(tok)) {
            continue;
        }

        if (skyClearMap[tok]) {
            if (bestSkyRank < 0) {
                bestSkyRank = 0;
                bestSky = tok;
            }
            continue;
        }

        var skyMatch = tok.match(/^(FEW|SCT|BKN|OVC|VV)(\d{3}|\/\/\/)(CB|TCU)?$/);
        if (skyMatch) {
            var code = skyMatch[1];
            var rank = skyLayerRank[code];
            if (rank > bestSkyRank) {
                bestSkyRank = rank;
                bestSky = code;
            }
            continue;
        }

        if (wxRe.test(tok) || tsOnlyRe.test(tok) || tok === "VCSH") {
            weatherTokens.push(tok);
        }
    }

    return {
        weatherTokens: weatherTokens,
        skyCover: bestSky
    };
}

function parseMetar(rawText, airport) {
    if (!rawText || typeof rawText !== "string") {
        return null;
    }
    var lines = rawText.trim().split(/\r?\n/);
    var metarLine = "";
    for (var i = lines.length - 1; i >= 0; i--) {
        var ln = lines[i].trim();
        if (ln.length > 0) {
            metarLine = ln;
            break;
        }
    }
    if (metarLine.length < 10) {
        return null;
    }

    var tempMatch = metarLine.match(/(?:^|\s)(M?\d{2})\/(M?\d{2})(?=\s|$)/);
    if (!tempMatch) {
        return null;
    }
    var temperature = _parseMetarNumber(tempMatch[1]);
    var dewpoint = _parseMetarNumber(tempMatch[2]);
    if (temperature === null) {
        return null;
    }

    var ts = _parseMetarTimestamp(rawText.trim(), metarLine);
    if (ts.timestampMs > 0) {
        var ageMs = Date.now() - ts.timestampMs;
        if (ageMs > METAR_MAX_AGE_MS || ageMs < -3600000) {
            return null;
        }
    }

    var humidity = null;
    if (dewpoint !== null) {
        var rh = 100.0 * Math.exp((17.625 * dewpoint) / (243.04 + dewpoint) - (17.625 * temperature) / (243.04 + temperature));
        humidity = Math.max(0, Math.min(100, Math.round(rh)));
    }

    var windSpeed = null;
    var windDirection = null;
    var windVariable = false;
    var windMatch = metarLine.match(/(?:^|\s)(\d{3}|VRB)(\d{2,3})(?:G(\d{2,3}))?(KT|MPS)(?=\s|$)/);
    if (windMatch) {
        var rawSpd = parseInt(windMatch[2], 10);
        if (!isNaN(rawSpd)) {
            windSpeed = windMatch[4] === "MPS" ? (rawSpd * 3.6) : (rawSpd * 1.852);
        }
        if (windMatch[1] === "VRB") {
            windVariable = true;
        } else {
            var dirNum = parseInt(windMatch[1], 10);
            if (!isNaN(dirNum)) {
                windDirection = dirNum;
            }
        }
    }

    var pressure = null;
    var qnhMatch = metarLine.match(/(?:^|\s)Q(\d{4})(?=\s|$)/);
    if (qnhMatch) {
        var qnhVal = parseInt(qnhMatch[1], 10);
        if (!isNaN(qnhVal)) {
            pressure = qnhVal;
        }
    }

    var feelsLike = computeApparentTemperature(temperature, humidity, windSpeed);
    var obs = _parseMetarWeatherAndSky(metarLine);

    return {
        icao: airport ? airport.icao : "",
        airportName: airport ? airport.name : "",
        distanceKm: airport ? airport.distanceKm : 0,
        temperature: temperature,
        feelsLike: feelsLike,
        dewpoint: dewpoint,
        humidity: humidity,
        windSpeed: windSpeed,
        windDirection: windDirection,
        windVariable: windVariable,
        pressure: pressure,
        weatherTokens: obs.weatherTokens,
        skyCover: obs.skyCover,
        observedTimestampMs: ts.timestampMs,
        observedAt: ts.observedAt,
        updatedAt: formatCurrentTime(new Date()),
        raw: metarLine
    };
}

function _fetchAirportMetar(airport, onSuccess, onFail) {
    var icao = encodeURIComponent(String(airport.icao || "").toUpperCase());
    var tgftpUrl = "https://tgftp.nws.noaa.gov/data/observations/metar/stations/" + icao + ".TXT";

    httpGetText(tgftpUrl, 10000, function(txt) {
        var parsed = parseMetar(txt, airport);
        if (parsed) {
            onSuccess(parsed);
        } else {
            onFail();
        }
    }, onFail);
}

function fetchNearestMetar(lat, lon, airportsModule, onSuccess, onNotFound) {
    if (!airportsModule || typeof airportsModule.findNearestAirports !== "function") {
        onNotFound();
        return;
    }
    var candidates = airportsModule.findNearestAirports(lat, lon, 50.0, 2);
    if (!candidates || candidates.length === 0) {
        onNotFound();
        return;
    }

    function tryIndex(idx) {
        if (idx >= candidates.length) {
            onNotFound();
            return;
        }
        _fetchAirportMetar(candidates[idx], onSuccess, function() {
            tryIndex(idx + 1);
        });
    }

    tryIndex(0);
}
