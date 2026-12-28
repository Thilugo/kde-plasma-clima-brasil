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

function getMetarConditionInfo(weatherTokens, skyCover, isDay) {
    var dayFlag = (isDay === undefined || isDay === null) ? true : Boolean(isDay);
    var tokens = [];
    if (Array.isArray(weatherTokens)) {
        for (var i = 0; i < weatherTokens.length; i++) {
            var raw = String(weatherTokens[i] || "").trim().toUpperCase();
            if (raw.length > 0) {
                tokens.push(raw);
            }
        }
    }

    if (tokens.length > 0) {
        var hasTs = false;
        var hasHeavyTs = false;
        var hasTsPrecip = false;
        var hasVcTs = false;
        var hasHail = false;
        var hasSqFc = false;
        var hasFzRa = false;
        var hasFzDz = false;
        var hasSnow = false;
        var precipRank = 0;
        var precipIcon = "";
        var precipDesc = "";
        var obsRank = 0;
        var obsDesc = "";

        for (var j = 0; j < tokens.length; j++) {
            var t = tokens[j];
            var isHeavy = t.charAt(0) === "+";
            var isLight = t.charAt(0) === "-";
            var isVc = t.indexOf("VC") === 0;

            if (t.indexOf("GR") !== -1 || t.indexOf("GS") !== -1) {
                hasHail = true;
            }
            if (t.indexOf("TS") !== -1) {
                hasTs = true;
                if (isHeavy) {
                    hasHeavyTs = true;
                }
                if (t.indexOf("RA") !== -1 || t.indexOf("SH") !== -1 || t.indexOf("DZ") !== -1) {
                    hasTsPrecip = true;
                }
                if (t === "VCTS") {
                    hasVcTs = true;
                }
            }
            if (t.indexOf("SQ") !== -1 || t.indexOf("FC") !== -1) {
                hasSqFc = true;
            }

            if (t.indexOf("FZ") !== -1 && t.indexOf("RA") !== -1) {
                hasFzRa = true;
            } else if (t.indexOf("FZ") !== -1 && t.indexOf("DZ") !== -1) {
                hasFzDz = true;
            }

            if (t.indexOf("SN") !== -1 || t.indexOf("SG") !== -1 || t.indexOf("PL") !== -1 || t.indexOf("IC") !== -1) {
                hasSnow = true;
            }

            if (t.indexOf("RA") !== -1 || t.indexOf("SH") !== -1 || t.indexOf("DZ") !== -1 || t.indexOf("UP") !== -1) {
                var r = 0;
                var ic = "";
                var ds = "";
                var isSh = t.indexOf("SH") !== -1;
                var isRa = t.indexOf("RA") !== -1;
                var isDz = t.indexOf("DZ") !== -1;

                if (isHeavy && isSh && isRa) {
                    r = 9;
                    ic = dayFlag ? "weather-showers-day" : "weather-showers-night";
                    ds = "Pancadas de chuva fortes";
                } else if (isHeavy && isRa) {
                    r = 8;
                    ic = dayFlag ? "weather-showers-day" : "weather-showers-night";
                    ds = "Chuva forte";
                } else if (!isLight && !isVc && isSh && isRa) {
                    r = 7;
                    ic = dayFlag ? "weather-showers-day" : "weather-showers-night";
                    ds = "Pancadas de chuva";
                } else if (!isLight && !isVc && isRa) {
                    r = 6;
                    ic = dayFlag ? "weather-showers-day" : "weather-showers-night";
                    ds = "Chuva";
                } else if (isHeavy && isDz) {
                    r = 5;
                    ic = dayFlag ? "weather-showers-day" : "weather-showers-night";
                    ds = "Garoa intensa";
                } else if (isLight && isSh && isRa) {
                    r = 4;
                    ic = dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
                    ds = "Pancadas de chuva leves";
                } else if (t === "VCSH" || (isVc && isRa)) {
                    r = 3;
                    ic = dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
                    ds = "Pancadas nas proximidades";
                } else if (isLight && isRa) {
                    r = 3;
                    ic = dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
                    ds = "Chuva fraca";
                } else if (isDz) {
                    r = 2;
                    ic = dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
                    ds = isLight ? "Garoa leve" : "Garoa";
                } else if (t.indexOf("UP") !== -1) {
                    r = 1;
                    ic = dayFlag ? "weather-showers-scattered-day" : "weather-showers-scattered-night";
                    ds = "Precipitação";
                }

                if (r > precipRank) {
                    precipRank = r;
                    precipIcon = ic;
                    precipDesc = ds;
                }
            }

            if (t.indexOf("FG") !== -1 && obsRank < 6) {
                obsRank = 6;
                obsDesc = "Nevoeiro";
            } else if ((t.indexOf("DS") !== -1 || t.indexOf("SS") !== -1) && obsRank < 5) {
                obsRank = 5;
                obsDesc = "Tempestade de poeira";
            } else if (t.indexOf("BR") !== -1 && obsRank < 4) {
                obsRank = 4;
                obsDesc = "Névoa úmida";
            } else if (t.indexOf("HZ") !== -1 && obsRank < 3) {
                obsRank = 3;
                obsDesc = "Névoa seca";
            } else if (t.indexOf("FU") !== -1 && obsRank < 2) {
                obsRank = 2;
                obsDesc = "Fumaça";
            } else if ((t.indexOf("DU") !== -1 || t.indexOf("SA") !== -1 || t.indexOf("VA") !== -1 || t.indexOf("PO") !== -1) && obsRank < 1) {
                obsRank = 1;
                obsDesc = "Poeira em suspensão";
            }
        }

        if (hasTs || hasHail || hasSqFc) {
            var stormDesc = "Tempestade";
            if (hasHail) {
                stormDesc = hasTs ? "Tempestade com granizo" : "Granizo";
            } else if (hasHeavyTs) {
                stormDesc = "Tempestade forte";
            } else if (hasTsPrecip) {
                stormDesc = "Tempestade com chuva";
            } else if (hasVcTs) {
                stormDesc = "Trovoadas nas proximidades";
            } else if (hasTs) {
                stormDesc = "Trovoadas";
            }
            return {
                icon: dayFlag ? "weather-storm-day" : "weather-storm-night",
                desc: stormDesc
            };
        }

        if (hasFzRa || hasFzDz) {
            return {
                icon: dayFlag ? "weather-freezing-rain-day" : "weather-freezing-rain-night",
                desc: hasFzRa ? "Chuva congelante" : "Garoa congelante"
            };
        }

        if (hasSnow) {
            return {
                icon: dayFlag ? "weather-snow-day" : "weather-snow-night",
                desc: "Neve"
            };
        }

        if (precipRank > 0) {
            return {
                icon: precipIcon,
                desc: precipDesc
            };
        }

        if (obsRank > 0) {
            return {
                icon: "weather-fog",
                desc: obsDesc
            };
        }
    }

    var sky = String(skyCover || "").trim().toUpperCase();
    if (sky === "OVC" || sky === "VV") {
        return { icon: "weather-overcast", desc: "Encoberto" };
    }
    if (sky === "BKN") {
        return { icon: dayFlag ? "weather-clouds" : "weather-clouds-night", desc: "Muitas nuvens" };
    }
    if (sky === "SCT") {
        return { icon: dayFlag ? "weather-clouds" : "weather-clouds-night", desc: "Parcialmente nublado" };
    }
    if (sky === "FEW") {
        return { icon: dayFlag ? "weather-few-clouds" : "weather-few-clouds-night", desc: "Poucas nuvens" };
    }
    if (sky === "CAVOK" || sky === "SKC" || sky === "CLR" || sky === "NSC" || sky === "NCD") {
        return { icon: dayFlag ? "weather-clear" : "weather-clear-night", desc: "Céu limpo" };
    }

    return null;
}
