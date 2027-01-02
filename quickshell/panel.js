// Teclado, rodapé e textos do painel de controle.
// Carregado pelo QML e pelo node (tests/panel.test.js): sem dependências de nenhum dos dois.

// Itens com foco, linha a linha como aparecem no painel
var ROWS = [
    ["wifi", "bluetooth"],
    ["dnd", "mic"],
    ["night"],
    ["volume"],
    ["brightness"],
    ["output"],
    ["extend", "mirror", "external", "internal"],
    ["lock", "suspend", "reboot", "poweroff"]
]

var SLIDERS = ["volume", "brightness"]
var OPENABLE = ["wifi", "bluetooth", "output"]

var TOGGLE = "hjkl mover · Enter ligar"
var CLOSE = " · Esc fechar"
var ACTIONS = { lock: "bloquear", suspend: "suspender", reboot: "reiniciar", poweroff: "desligar" }

function rowOf(id) {
    return ROWS.findIndex(function (row) { return row.indexOf(id) >= 0 })
}

function usable(row, disabled) {
    return row.filter(function (id) { return disabled.indexOf(id) < 0 })
}

function first(disabled) {
    for (var i = 0; i < ROWS.length; i++) {
        var ids = usable(ROWS[i], disabled)
        if (ids.length) return ids[0]
    }
    return ""
}

// j e k: linha seguinte com algum item disponível, na coluna mais próxima
function vertical(id, step, disabled) {
    var start = rowOf(id)
    var column = ROWS[start].indexOf(id)
    for (var i = start + step; i >= 0 && i < ROWS.length; i += step) {
        var ids = usable(ROWS[i], disabled)
        if (!ids.length) continue
        return ids.reduce(function (best, other) {
            var gap = Math.abs(ROWS[i].indexOf(other) - column)
            return gap < Math.abs(ROWS[i].indexOf(best) - column) ? other : best
        })
    }
    return id
}

function horizontal(id, step, disabled) {
    var ids = usable(ROWS[rowOf(id)], disabled)
    return ids[ids.indexOf(id) + step] || id
}

// devolve o novo foco ou o ajuste do slider em foco
function press(id, key, disabled) {
    if (key === "j" || key === "k") return { focus: vertical(id, key === "j" ? 1 : -1, disabled) }
    if (key !== "h" && key !== "l") return null
    var step = key === "l" ? 1 : -1
    return SLIDERS.indexOf(id) >= 0 ? { adjust: step } : { focus: horizontal(id, step, disabled) }
}

function hint(id) {
    if (id === "volume") return "j k linha · h l ajustar · Enter mudo" + CLOSE
    if (id === "brightness") return "j k linha · h l ajustar" + CLOSE
    if (id === "output") return "j k linha · Enter abrir" + CLOSE
    if (ACTIONS[id]) return "hjkl mover · Enter " + ACTIONS[id] + CLOSE
    if (ROWS[rowOf(id)].indexOf("extend") >= 0) return "hjkl mover · Enter aplicar" + CLOSE
    return TOGGLE + (OPENABLE.indexOf(id) >= 0 ? " · o abrir" : "") + CLOSE
}

// passo de 5% que não passa de 100% nem derruba um volume já acima disso
function volumeStep(volume, direction) {
    return Math.max(0, Math.min(Math.max(1, volume), volume + direction * 0.05))
}

// glifo da bateria: carregando, ou em degraus de 10%
function batteryIcon(percent, charging) {
    var step = Math.floor(percent / 10)
    if (charging) return 0xF0084
    return step >= 10 ? 0xF0079 : step < 1 ? 0xF008E : 0xF0079 + step
}

// tempo restante de bateria; o UPower manda 0 enquanto não sabe
function duration(seconds) {
    var minutes = Math.round(seconds / 60)
    if (minutes <= 0) return ""
    var hours = Math.floor(minutes / 60)
    return hours ? hours + " h " + (minutes % 60) + " min" : minutes + " min"
}

if (typeof module !== "undefined") module.exports = { ROWS, first, press, hint, volumeStep, batteryIcon, duration }
