.pragma library

var WEATHER_CODES = {
    0:  { desc: "Céu limpo",                  day: "weather-clear",                  night: "weather-clear-night" },
    1:  { desc: "Predominantemente limpo",    day: "weather-few-clouds",             night: "weather-few-clouds-night" },
    2:  { desc: "Parcialmente nublado",       day: "weather-clouds",                 night: "weather-clouds-night" },
    3:  { desc: "Nublado",                    day: "weather-overcast",               night: "weather-overcast" },
    45: { desc: "Neblina",                    day: "weather-fog",                    night: "weather-fog" },
    48: { desc: "Nevoeiro com geada",         day: "weather-fog",                    night: "weather-fog" },
    51: { desc: "Garoa leve",                 day: "weather-showers-scattered-day",  night: "weather-showers-scattered-night" },
    53: { desc: "Garoa moderada",             day: "weather-showers-scattered-day",  night: "weather-showers-scattered-night" },
    55: { desc: "Garoa intensa",              day: "weather-showers-day",            night: "weather-showers-night" },
    56: { desc: "Garoa congelante leve",      day: "weather-freezing-rain-day",      night: "weather-freezing-rain-night" },
    57: { desc: "Garoa congelante intensa",   day: "weather-freezing-rain-day",      night: "weather-freezing-rain-night" },
    61: { desc: "Chuva fraca",                day: "weather-showers-scattered-day",  night: "weather-showers-scattered-night" },
    63: { desc: "Chuva moderada",             day: "weather-showers-day",            night: "weather-showers-night" },
    65: { desc: "Chuva forte",                day: "weather-showers-day",            night: "weather-showers-night" },
    66: { desc: "Chuva congelante leve",      day: "weather-freezing-rain-day",      night: "weather-freezing-rain-night" },
    67: { desc: "Chuva congelante forte",     day: "weather-freezing-rain-day",      night: "weather-freezing-rain-night" },
    71: { desc: "Neve fraca",                 day: "weather-snow-day",               night: "weather-snow-night" },
    73: { desc: "Neve moderada",              day: "weather-snow-day",               night: "weather-snow-night" },
    75: { desc: "Neve forte",                 day: "weather-snow-day",               night: "weather-snow-night" },
    77: { desc: "Grãos de neve",              day: "weather-snow-day",               night: "weather-snow-night" },
    80: { desc: "Pancadas de chuva leves",    day: "weather-showers-scattered-day",  night: "weather-showers-scattered-night" },
    81: { desc: "Pancadas de chuva",          day: "weather-showers-day",            night: "weather-showers-night" },
    82: { desc: "Pancadas de chuva fortes",   day: "weather-showers-day",            night: "weather-showers-night" },
    85: { desc: "Pancadas de neve leves",     day: "weather-snow-day",               night: "weather-snow-night" },
    86: { desc: "Pancadas de neve fortes",    day: "weather-snow-day",               night: "weather-snow-night" },
    95: { desc: "Tempestade",                 day: "weather-storm-day",              night: "weather-storm-night" },
    96: { desc: "Tempestade com granizo leve",  day: "weather-storm-day",            night: "weather-storm-night" },
    99: { desc: "Tempestade com granizo forte", day: "weather-storm-day",            night: "weather-storm-night" }
};

function getWeatherInfo(code, isDay) {
    var entry = WEATHER_CODES[code];
    if (!entry) {
        return {
            desc: "Condição indisponível",
            icon: "weather-none-available"
        };
    }
    var dayFlag = (isDay === undefined || isDay === null) ? true : Boolean(isDay);
    return {
        desc: entry.desc,
        icon: dayFlag ? entry.day : entry.night
    };
}

function getWeatherDescription(code) {
    return getWeatherInfo(code, true).desc;
}

function getWeatherIcon(code, isDay) {
    return getWeatherInfo(code, isDay).icon;
}

function windDirectionToCardinal(degrees) {
    if (degrees === undefined || degrees === null || isNaN(degrees)) {
        return "--";
    }
    var dirs = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"];
    var idx = Math.round(((degrees % 360) + 360) % 360 / 45) % 8;
    return dirs[idx];
}

function getIconFromInmetSummary(resumo, isDay) {
    if (!resumo || typeof resumo !== "string") {
        return "";
    }
    var s = resumo.toLowerCase()
        .replace(/[àáâãä]/g, "a")
        .replace(/[èéêë]/g, "e")
        .replace(/[ìíîï]/g, "i")
        .replace(/[òóôõö]/g, "o")
        .replace(/[ùúûü]/g, "u")
        .replace(/[ç]/g, "c");

    var dayFlag = (isDay === undefined || isDay === null) ? true : Boolean(isDay);

    if (s.indexOf("trovoada") !== -1 || s.indexOf("tempestade") !== -1 || s.indexOf("granizo") !== -1) {
        return dayFlag ? "weather-storm-day" : "weather-storm-night";
    }
    if (s.indexOf("neve") !== -1) {
        return dayFlag ? "weather-snow-day" : "weather-snow-night";
    }
    if (s.indexOf("nevoeiro") !== -1 || s.indexOf("nevoa") !== -1 || s.indexOf("neblina") !== -1 || s.indexOf("geada") !== -1) {
        return "weather-fog";
    }
    if (s.indexOf("isolada") !== -1 || s.indexOf("chuvisco") !== -1 || s.indexOf("garoa") !== -1) {
        return dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
    }
    if (s.indexOf("chuva") !== -1 || s.indexOf("pancadas") !== -1) {
        return dayFlag ? "weather-showers-day" : "weather-showers-night";
    }
    if (s.indexOf("encoberto") !== -1) {
        return "weather-overcast";
    }
    if (s.indexOf("muitas nuvens") !== -1 || s.indexOf("nublado") !== -1) {
        return dayFlag ? "weather-clouds" : "weather-clouds-night";
    }
    if (s.indexOf("poucas nuvens") !== -1) {
        return dayFlag ? "weather-few-clouds" : "weather-few-clouds-night";
    }
    if (s.indexOf("claro") !== -1 || s.indexOf("limpo") !== -1) {
        return dayFlag ? "weather-clear" : "weather-clear-night";
    }
    return "";
}
