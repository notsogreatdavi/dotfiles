// Regras dos avisos, da central e do OSD.
// Carregado pelo QML e pelo node (tests/notifications.test.js): sem dependências de nenhum dos dois.

var LOW = 0
var CRITICAL = 2

var HISTORY = 20
var ON_SCREEN = 5

// em milissegundos; 0 espera ser dispensada
function timeout(urgency, requested) {
    if (requested >= 0) return requested
    return urgency === CRITICAL ? 0 : urgency === LOW ? 8000 : 10000
}

var TAGS = /<\/?(a|b|big|br|font|i|img|p|s|small|span|sub|sup|tt|u)(\s[^<>]*)?\/?>/gi
var ENTITIES = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'" }

// nada de marcação na tela: um <img> no corpo faria o shell buscar o que o remetente quiser
function plain(text) {
    return (text || "")
        .replace(/<br\s*\/?>/gi, "\n")
        .replace(TAGS, "")
        .replace(/&(#x?[0-9a-f]+|[a-z]+);/gi, function (whole, name) {
            if (name[0] !== "#") return ENTITIES[name.toLowerCase()] || whole
            var code = name[1].toLowerCase() === "x" ? parseInt(name.slice(2), 16) : parseInt(name.slice(1), 10)
            return code <= 0x10FFFF ? String.fromCodePoint(code) : whole
        })
}

// nomes que os scripts deixam quando não se apresentam
function appName(name) {
    if (!name || name === "notify-send" || name === "dunstify") return "Sistema"
    return name[0].toUpperCase() + name.slice(1)
}

// os SVG do dunst têm caixa própria e somem em 16px: viram glifo
var GLYPHS = {
    "battery-critical": 0xF0083,
    "battery-low": 0xF007B,
    "brightness": 0xF00DF,
    "info": 0xF02FD,
    "music": 0xF075A,
    "screenshot": 0xF02E9,
    "update": 0xF06B0,
    "volume": 0xF057E,
    "volume-mute": 0xF0581,
    "warning": 0xF0026
}

function glyph(icon) {
    var match = /\/stratus-([a-z-]+)\.svg$/.exec(icon || "")
    return match && GLYPHS[match[1]] || 0
}

// a ação "default" é o clique no aviso: vira o botão Abrir. "Dispensar" tem id vazio
function buttons(actions) {
    if (!actions.length) return []
    var list = actions.map(function (action) {
        var main = action.identifier === "default"
        return { id: action.identifier, label: main ? "Abrir" : action.text || action.identifier }
    })
    list.sort(function (a, b) { return (b.id === "default") - (a.id === "default") })
    list.push({ id: "", label: "Dispensar" })
    return list
}

// o mais novo em cima. A mesma chave é o mesmo aviso atualizado; x-dunst-stack-tag substitui
// outro aviso do mesmo app, que sai de "list" em "dropped"
function add(list, entry) {
    var others = list.filter(function (other) { return other.key !== entry.key })
    var dropped = others.filter(function (other) {
        return entry.stack && other.stack === entry.stack && other.app === entry.app
    })
    var kept = [entry].concat(others.filter(function (other) { return dropped.indexOf(other) < 0 }))
    return { list: kept.slice(0, HISTORY), dropped: dropped.concat(kept.slice(HISTORY)) }
}

function newest(list) {
    return list.reduce(function (best, entry) { return !best || entry.time > best.time ? entry : best }, null)
}

// o que cabe na tela agora, na ordem de cima para baixo
function visible(list, dnd) {
    var pending = list.filter(function (entry) { return entry.toast && (!dnd || entry.urgency === CRITICAL) })
    var critical = pending.filter(function (entry) { return entry.urgency === CRITICAL })
    var others = pending.filter(function (entry) { return entry.urgency !== CRITICAL })
    return critical.concat(others).slice(0, ON_SCREEN)
}

function ago(then, now) {
    var minutes = Math.floor((now - then) / 60000)
    if (minutes < 1) return "agora"
    if (minutes < 60) return minutes + " min"
    var hours = Math.floor(minutes / 60)
    return hours < 24 ? hours + " h" : Math.floor(hours / 24) + " d"
}

// foco na central: item e botão (-1 é o item inteiro). items: [{ id, buttons }]
function move(items, focus, key) {
    var index = items.findIndex(function (item) { return item.id === focus.id })
    if (key === "j" || key === "k") {
        var next = items[index + (key === "j" ? 1 : -1)]
        return next ? { id: next.id, button: -1 } : focus
    }
    if (key !== "h" && key !== "l") return focus
    var button = focus.button + (key === "l" ? 1 : -1)
    var count = items[index] ? items[index].buttons : 0
    return button >= -1 && button < count ? { id: focus.id, button: button } : focus
}

// depois de dispensar ou de um aviso sair: fica quem ocupou a posição
function refocus(items, focus, position) {
    if (items.some(function (item) { return item.id === focus.id })) return focus
    var item = items[Math.max(0, Math.min(position, items.length - 1))]
    return item ? { id: item.id, button: -1 } : { id: "", button: -1 }
}

// rodapé da central conforme o item em foco
function hint(id, buttons) {
    if (id === "clear") return "j k mover · Enter limpar · Esc fechar"
    if (id === "dnd") return "j k mover · Enter ligar · Esc fechar"
    if (buttons > 1) return "j k mover · h l botão · d dispensar · Esc fechar"
    return "j k mover · " + (buttons ? "Enter abrir · " : "") + "d dispensar · Esc fechar"
}

// notificação do bin/osd: título "Volume" ou "Brilho", corpo "60%" ou "mudo", hint value
function level(title, text, value, icon) {
    var muted = text === "mudo"
    var brightness = title === "Brilho" || glyph(icon) === GLYPHS.brightness
    return {
        code: brightness ? GLYPHS.brightness : muted ? GLYPHS["volume-mute"] : GLYPHS.volume,
        filled: muted ? 0 : Math.max(0, Math.min(20, Math.round(value / 5))),
        label: text
    }
}

if (typeof module !== "undefined")
    module.exports = { timeout, plain, appName, glyph, buttons, add, newest, visible, ago, move, refocus, hint, level }
