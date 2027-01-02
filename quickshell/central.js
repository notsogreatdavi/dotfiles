// Árvore, teclado, busca e atalhos da central.
// Carregado pelo QML e pelo node (tests/central.test.js): sem dependências de nenhum dos dois.

var TITLES = { root: "Central", system: "Sistema", configure: "Configurar", keys: "Atalhos", energy: "Energia" }

var LOST = "As janelas abertas fecham sem salvar."

function edit(id, label, hint, file) {
    return { id: "edit-" + id, label: label, hint: hint, icon: 0xF09EE, file: file }
}

// os arquivos são relativos à home
var ENTRIES = {
    root: [
        { id: "system", label: "Sistema", icon: 0xF0493, branch: "system" },
        { id: "configure", label: "Configurar", icon: 0xF03EB, branch: "configure" },
        { id: "keys", label: "Atalhos", icon: 0xF030C, branch: "keys", hint: "Super+F1" },
        { id: "energy", label: "Energia", icon: 0xF0425, branch: "energy", hint: "Super+o" }
    ],
    system: [
        { id: "wifi", label: "Redes", icon: 0xF05A9, sub: true, menu: "wifi" },
        { id: "bluetooth", label: "Bluetooth", icon: 0xF00AF, sub: true, menu: "bluetooth" },
        { id: "audio", label: "Áudio", icon: 0xF057E, sub: true, menu: "mixer" },
        { id: "monitors", label: "Monitores", icon: 0xF0379, sub: true },
        { id: "calendar", label: "Calendário", icon: 0xF00ED, sub: true, menu: "calendar" }
    ],
    configure: [
        edit("i3", "i3", "i3/config", ".config/i3/config"),
        edit("picom", "picom", "picom.conf", ".config/picom/picom.conf"),
        edit("ghostty", "Ghostty", "ghostty/config", ".config/ghostty/config"),
        edit("zsh", "zsh", "zshrc", ".zshrc"),
        edit("tmux", "tmux", "tmux.conf", ".tmux.conf"),
        edit("nvim", "Neovim", "nvim/", ".config/nvim"),
        edit("zed", "Zed", "settings.json", ".config/zed/settings.json"),
        edit("local", "Itens locais", "fora do git", ".config/stratus/local.json"),
        { divider: true },
        { id: "reload", label: "Recarregar o i3", icon: 0xF0450, command: ["i3-msg", "reload"] }
    ],
    energy: [
        { id: "lock", label: "Bloquear", icon: 0xF033E, command: ["lock"] },
        {
            id: "suspend", label: "Suspender", icon: 0xF0904, command: ["systemctl", "suspend"],
            confirm: { title: "Suspender o computador?", text: "O sistema entra em suspensão." }
        },
        {
            id: "logout", label: "Sair do i3", icon: 0xF0343, command: ["i3-msg", "exit"],
            confirm: { title: "Sair do i3?", text: LOST }
        },
        {
            id: "reboot", label: "Reiniciar", icon: 0xF0709, command: ["systemctl", "reboot"],
            confirm: { title: "Reiniciar o computador?", text: LOST }
        },
        {
            id: "poweroff", label: "Desligar", icon: 0xF0425, command: ["systemctl", "poweroff"], danger: true,
            confirm: { title: "Desligar o computador?", text: LOST }
        }
    ]
}

// perfis do powerprofilesctl, na ordem do controle
var PROFILES = [
    { id: "power-saver", label: "Economia" },
    { id: "balanced", label: "Equilibrado" },
    { id: "performance", label: "Desempenho" }
]

function focusable(row) {
    return row.id !== undefined && !row.header
}

function find(rows, id) {
    return rows.find(function (row) { return focusable(row) && row.id === id }) || null
}

function first(rows) {
    var row = rows.find(focusable)
    return row ? row.id : ""
}

// j e k: não dá a volta nas pontas
function move(rows, id, step) {
    var ids = rows.filter(focusable).map(function (row) { return row.id })
    var at = ids.indexOf(id)
    if (at < 0) return ids[0] || ""
    return ids[Math.max(0, Math.min(ids.length - 1, at + step))]
}

var ACCENTED = "áàâãäéèêëíìîïóòôõöúùûüç"
var PLAIN = "aaaaaeeeeiiiiooooouuuuc"

// minúsculas e sem acento, com o mesmo tamanho: as teclas mortas não compõem na busca
function fold(text) {
    return String(text).toLowerCase().replace(/[^\x00-\x7f]/g, function (letter) {
        var at = ACCENTED.indexOf(letter)
        return at < 0 ? letter : PLAIN.charAt(at)
    })
}

function matches(row, query) {
    var wanted = fold(query)
    return [row.label, row.hint || "", row.app || ""].some(function (text) { return fold(text).indexOf(wanted) >= 0 })
}

function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

// StyledText com o trecho achado em destaque
function highlight(text, query, color) {
    var at = query ? fold(text).indexOf(fold(query)) : -1
    if (at < 0) return escape(text)
    return escape(text.slice(0, at)) + "<b><font color=\"" + color + "\">" + escape(text.slice(at, at + query.length))
        + "</font></b>" + escape(text.slice(at + query.length))
}

// cabeçalho a cada troca de programa
function grouped(shortcuts, headers) {
    var rows = []
    var app = ""
    shortcuts.forEach(function (shortcut) {
        if (headers && shortcut.app !== app) rows.push({ header: shortcut.app })
        app = shortcut.app
        rows.push(shortcut)
    })
    return rows
}

// na raiz a busca alcança as ações de todos os ramos
function everything() {
    var rows = ENTRIES.root.slice()
    ;["system", "configure", "energy"].forEach(function (branch) {
        ENTRIES[branch].filter(focusable).forEach(function (entry) {
            rows.push(Object.assign({}, entry, { hint: entry.hint || TITLES[branch] }))
        })
    })
    return rows
}

// linhas à vista. query null: fora da busca
function rows(branch, query, shortcuts, profile) {
    var searching = query !== null && query !== ""
    if (branch === "keys") {
        var found = searching ? shortcuts.filter(function (row) { return matches(row, query) }) : shortcuts
        var several = found.some(function (row) { return row.app !== found[0].app })
        return grouped(found, !searching || several)
    }
    if (searching) {
        var pool = branch === "root" ? everything() : ENTRIES[branch].filter(focusable)
        return pool.filter(function (row) { return matches(row, query) })
    }
    var shown = ENTRIES[branch].slice()
    if (branch === "energy" && profile && query === null) shown.push({ divider: true }, { id: "profile", profile: true })
    return shown
}

var KEY = { escape: 0x01000000, backspace: 0x01000003, ret: 0x01000004, enter: 0x01000005, space: 0x20, j: 0x4A, k: 0x4B }

// o que a tecla pede. state: searching, confirming e adjustable (linha de controle em foco).
// Segurar só anda e apaga: um "l" preso entraria no ramo e abriria o primeiro item
function press(state, key) {
    var command = commandFor(state, key)
    return command && key.repeat && command.name !== "move" && command.name !== "erase" ? null : command
}

function commandFor(state, key) {
    var enter = key.code === KEY.ret || key.code === KEY.enter
    var plain = !key.ctrl && !key.alt && !key.meta
    var letter = plain ? key.text : ""
    var side = letter === "h" ? -1 : letter === "l" ? 1 : 0

    if (key.code === KEY.escape) return { name: state.searching ? "leaveSearch" : "close" }
    if (state.confirming) {
        if (enter || key.code === KEY.space) return { name: "activate" }
        if (side) return { name: "choose", step: side }
        return key.code === KEY.backspace ? { name: "back" } : null
    }
    if (enter) return { name: "activate" }
    if (state.searching) {
        if (key.ctrl && (key.code === KEY.j || key.code === KEY.k)) return { name: "move", step: key.code === KEY.j ? 1 : -1 }
        if (key.code === KEY.backspace) return { name: "erase" }
        return /^[^\x00-\x1f\x7f]+$/.test(letter) ? { name: "type", text: letter } : null
    }
    if (key.code === KEY.space) return { name: "activate" }
    if (key.code === KEY.backspace) return { name: "back" }
    if (letter === "j" || letter === "k") return { name: "move", step: letter === "j" ? 1 : -1 }
    if (side) return state.adjustable ? { name: "adjust", step: side } : { name: side < 0 ? "back" : "enter" }
    return letter === "/" ? { name: "search" } : null
}

function hint(view) {
    if (view.confirming) return "h l escolher · Enter confirmar · Esc fechar"
    if (view.searching) return "Ctrl+j k mover · Esc sair da busca"
    if (view.adjustable) return "j k mover · h l ajustar · Backspace voltar · Esc"
    if (view.branch === "keys") return "j k mover · h voltar · / buscar · Esc"
    return "j k mover · l entrar · h voltar · / buscar · Esc"
}

var NAMES = {
    Return: "Enter", Escape: "Esc", space: "Space", minus: "-", period: ".",
    Control: "Ctrl", Mod1: "Alt", Mod4: "Super",
    XF86AudioRaiseVolume: "Vol+", XF86AudioLowerVolume: "Vol-", XF86AudioMute: "Mudo", XF86AudioMicMute: "Mic",
    XF86AudioPlay: "Play", XF86AudioNext: "Próxima", XF86AudioPrev: "Anterior",
    XF86MonBrightnessUp: "Brilho+", XF86MonBrightnessDown: "Brilho-"
}

function combo(keys) {
    return keys.split("+").map(function (key) { return NAMES[key] || key }).join("+")
}

// "Super+h" e "Super+j" viram "Super+h j"; os dez workspaces viram "Super+1..0"
function merge(combos) {
    var split = combos.map(function (keys) {
        var at = keys.lastIndexOf("+", keys.length - 2)
        return [keys.slice(0, at + 1), keys.slice(at + 1)]
    })
    var prefix = split[0][0]
    if (split.some(function (pair) { return pair[0] !== prefix })) return combos.join(" / ")
    var last = split.map(function (pair) { return pair[1] })
    var digits = last.length > 4 && last.every(function (key) { return /^\d$/.test(key) })
    return prefix + (digits ? last[0] + ".." + last[last.length - 1] : last.join(" "))
}

// Atalhos do i3/config. A descrição vem de um comentário "#: texto" acima das linhas
// bindsym; "#: -" esconde o grupo e o que não tem comentário aparece com o próprio comando.
// Os atalhos de dentro de um modo não são globais e ficam de fora
function binds(config) {
    var variables = []
    var found = []
    var depth = 0
    var note = null
    var group = null

    config.replace(/\s*\\\n\s*/g, " ").split("\n").forEach(function (line) {
        var text = line.trim()
        if (depth > 0 || /\{$/.test(text)) {
            if (/\{$/.test(text)) depth++
            else if (text === "}") depth--
            note = group = null
            return
        }
        var set = text.match(/^set\s+(\$\S+)\s+(.*)$/)
        var bind = text.match(/^bind(?:sym|code)\s+(?:--\S+\s+)*(\S+)\s+(.*)$/)
        if (set) {
            variables.push([set[1], set[2]])
            // $ws10 antes de $ws1
            variables.sort(function (a, b) { return b[0].length - a[0].length })
        } else if (text.indexOf("#:") === 0) {
            note = text.slice(2).trim()
            group = null
            return
        } else if (bind) {
            var keys = bind[1]
            variables.forEach(function (pair) { keys = keys.split(pair[0]).join(pair[1]) })
            if (note === "-") return
            if (note && group) {
                group.combos.push(combo(keys))
                return
            }
            var entry = { combos: [combo(keys)], label: note || bind[2].replace(/^exec\s+(--no-startup-id\s+)?/, "") }
            found.push(entry)
            if (note) group = entry
            return
        }
        note = group = null
    })
    return found.map(function (entry) { return { app: "i3", label: entry.label, hint: merge(entry.combos) } })
}

// o resto vem da cola: "programa  teclas  descrição". O i3 sai do config, não daqui
function sheet(text) {
    return text.split("\n").map(function (line) {
        var parts = line.trim().match(/^(\S+)\s+(.*\S)\s{2,}(\S.*)$/)
        return parts && parts[1] !== "i3" ? { app: parts[1], label: parts[3], hint: parts[2].trim() } : null
    }).filter(Boolean)
}

function shortcuts(config, cola) {
    return binds(config).concat(sheet(cola)).map(function (row, index) {
        return Object.assign({ id: "key-" + index }, row)
    })
}

if (typeof module !== "undefined")
    module.exports = { ENTRIES, TITLES, PROFILES, rows, find, first, move, fold, highlight, press, hint, binds, sheet, shortcuts, merge }
