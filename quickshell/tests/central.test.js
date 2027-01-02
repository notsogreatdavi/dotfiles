const test = require("node:test")
const assert = require("node:assert")
const fs = require("fs")
const path = require("path")
const Central = require("../central.js")

const KEY = { escape: 0x01000000, backspace: 0x01000003, ret: 0x01000004, space: 0x20, j: 0x4A, k: 0x4B }
const typed = (text, extra) => Object.assign({ code: 0, text }, extra)
const normal = { searching: false, confirming: false, adjustable: false }
const ids = rows => rows.filter(row => row.id).map(row => row.id)

const CONFIG = [
    "set $mod Mod4",
    "set $ws1 \"1\"",
    "#: focar janela",
    "bindsym $mod+h focus left",
    "bindsym $mod+j focus down",
    "#: -",
    "bindsym $mod+Left focus left",
    "bindsym $mod+Down focus down",
    "",
    "bindsym --release $mod+x exec --no-startup-id algo --com flag",
    "#: tela cheia",
    "bindsym $mod+f fullscreen toggle",
    "mode \"resize\" {",
    "    bindsym h resize shrink width",
    "    bindsym Escape mode \"default\"",
    "}",
    "bindsym $mod+period exec comprido \\",
    "    continuado"
].join("\n")

test("atalhos do i3: anotados, escondidos, crus e sem os de dentro de um modo", () => {
    assert.deepStrictEqual(Central.binds(CONFIG).map(row => [row.hint, row.label]), [
        ["Super+h j", "focar janela"],
        ["Super+x", "algo --com flag"],
        ["Super+f", "tela cheia"],
        ["Super+.", "comprido continuado"]
    ])
})

test("teclas agrupadas", () => {
    const digits = ["1", "2", "3", "4", "5"].map(key => "Super+" + key)
    assert.strictEqual(Central.merge(digits), "Super+1..5")
    assert.strictEqual(Central.merge(["Super+h", "Super+l"]), "Super+h l")
    assert.strictEqual(Central.merge(["Super+b", "Alt+v"]), "Super+b / Alt+v")
    assert.strictEqual(Central.merge(["Vol+", "Vol-"]), "Vol+ Vol-")
})

test("cola: colunas pelo último vão, sem as linhas do i3", () => {
    const cola = "i3    Super+d        abrir\n"
        + "tmux  Ctrl+a |  e  Ctrl+a -    dividir painel (lado / embaixo)\n"
        + "vim   ci\" e Espaço             trocar o texto entre aspas\n\n"
    assert.deepStrictEqual(Central.sheet(cola), [
        { app: "tmux", label: "dividir painel (lado / embaixo)", hint: "Ctrl+a |  e  Ctrl+a -" },
        { app: "vim", label: "trocar o texto entre aspas", hint: "ci\" e Espaço" }
    ])
})

test("o i3/config do repo não tem atalho global sem descrição", () => {
    const root = path.join(__dirname, "../..")
    const config = fs.readFileSync(path.join(root, "i3/config"), "utf8")
    const found = Central.binds(config)
    // sem anotação, o rótulo é o próprio comando
    const commands = config.split("\n")
        .filter(line => line.startsWith("bindsym "))
        .map(line => line.replace(/^bindsym\s+(--\S+\s+)*\S+\s+(exec\s+(--no-startup-id\s+)?)?/, ""))
    assert.deepStrictEqual(found.filter(row => commands.includes(row.label)), [])
    assert.ok(found.length > 30)
    for (const hint of ["Super+m", "Super+o", "Super+F1"]) assert.ok(found.some(row => row.hint === hint), hint)
})

test("ramos: raiz com quatro entradas, energia com perfil só quando há", () => {
    assert.deepStrictEqual(ids(Central.rows("root", null, [], false)), ["system", "configure", "keys", "energy"])
    const energy = ["lock", "suspend", "logout", "reboot", "poweroff"]
    assert.deepStrictEqual(ids(Central.rows("energy", null, [], false)), energy)
    assert.deepStrictEqual(ids(Central.rows("energy", null, [], true)), energy.concat("profile"))
})

test("toda ação destrutiva pede confirmação", () => {
    const direct = Central.ENTRIES.energy.filter(entry => !entry.confirm).map(entry => entry.id)
    assert.deepStrictEqual(direct, ["lock"])
})

test("j e k param nas pontas e pulam divisor e cabeçalho", () => {
    const rows = Central.rows("configure", null, [], false)
    assert.strictEqual(Central.move(rows, "edit-i3", -1), "edit-i3")
    assert.strictEqual(Central.move(rows, "edit-local", 1), "reload")
    assert.strictEqual(Central.move(rows, "reload", 1), "reload")
    assert.strictEqual(Central.move(rows, "sumiu", 1), "edit-i3")
})

test("busca: sem acento, sem caixa, na raiz alcança todos os ramos", () => {
    assert.deepStrictEqual(ids(Central.rows("root", "DESL", [], false)), ["poweroff"])
    assert.deepStrictEqual(ids(Central.rows("root", "audio", [], false)), ["audio"])
    assert.strictEqual(Central.rows("root", "audio", [], false)[0].hint, "Sistema")
    assert.deepStrictEqual(ids(Central.rows("energy", "rei", [], true)), ["reboot"])
    assert.deepStrictEqual(ids(Central.rows("system", "desl", [], false)), [])
    // busca aberta e ainda vazia: o ramo como estava, sem o controle de perfil
    assert.strictEqual(ids(Central.rows("energy", "", [], true)).length, 5)
})

test("atalhos: cabeçalho por programa, e na busca só quando mistura", () => {
    const shortcuts = Central.shortcuts(CONFIG, "vim   f / F    tela de letra\n")
    const headers = rows => rows.filter(row => row.header).map(row => row.header)
    assert.deepStrictEqual(headers(Central.rows("keys", null, shortcuts, false)), ["i3", "vim"])
    assert.deepStrictEqual(headers(Central.rows("keys", "focar", shortcuts, false)), [])
    assert.deepStrictEqual(headers(Central.rows("keys", "tela", shortcuts, false)), ["i3", "vim"])
    assert.deepStrictEqual(ids(Central.rows("keys", "super+f", shortcuts, false)), ["key-2"])
})

test("destaque escapa o texto e marca o trecho, com ou sem acento", () => {
    assert.strictEqual(Central.highlight("a <b> & c", "", "#000"), "a &lt;b&gt; &amp; c")
    assert.strictEqual(Central.highlight("Áudio", "aud", "#45C4C4"), "<b><font color=\"#45C4C4\">Áud</font></b>io")
})

test("teclas fora da busca", () => {
    const press = (key, state) => Central.press(state || normal, key)
    assert.deepStrictEqual(press(typed("j")), { name: "move", step: 1 })
    assert.deepStrictEqual(press(typed("k")), { name: "move", step: -1 })
    assert.deepStrictEqual(press(typed("l")), { name: "enter" })
    assert.deepStrictEqual(press(typed("h")), { name: "back" })
    assert.deepStrictEqual(press(typed("/")), { name: "search" })
    assert.deepStrictEqual(press({ code: KEY.ret, text: "\r" }), { name: "activate" })
    assert.deepStrictEqual(press({ code: KEY.escape, text: "\x1b" }), { name: "close" })
    assert.deepStrictEqual(press({ code: KEY.backspace, text: "\b" }), { name: "back" })
    assert.strictEqual(press(typed("x")), null)
    assert.strictEqual(press(typed("j", { ctrl: true })), null)
})

test("tecla segurada só anda e apaga", () => {
    const repeated = text => Central.press(normal, typed(text, { repeat: true }))
    assert.deepStrictEqual(repeated("j"), { name: "move", step: 1 })
    assert.strictEqual(repeated("l"), null)
    assert.strictEqual(repeated("h"), null)
    const searching = { searching: true, confirming: false, adjustable: false }
    assert.deepStrictEqual(Central.press(searching, { code: KEY.backspace, text: "\b", repeat: true }), { name: "erase" })
    assert.strictEqual(Central.press(searching, typed("a", { repeat: true })), null)
})

test("na linha de controle h l ajustam", () => {
    const state = { searching: false, confirming: false, adjustable: true }
    assert.deepStrictEqual(Central.press(state, typed("h")), { name: "adjust", step: -1 })
    assert.deepStrictEqual(Central.press(state, typed("l")), { name: "adjust", step: 1 })
})

test("na busca as letras viram texto e Ctrl+j k movem", () => {
    const state = { searching: true, confirming: false, adjustable: false }
    const press = key => Central.press(state, key)
    assert.deepStrictEqual(press(typed("j")), { name: "type", text: "j" })
    assert.deepStrictEqual(press(typed(" ", { code: KEY.space })), { name: "type", text: " " })
    assert.deepStrictEqual(press(typed("\n", { code: KEY.j, ctrl: true })), { name: "move", step: 1 })
    assert.deepStrictEqual(press(typed("\v", { code: KEY.k, ctrl: true })), { name: "move", step: -1 })
    assert.deepStrictEqual(press({ code: KEY.escape, text: "\x1b" }), { name: "leaveSearch" })
    assert.deepStrictEqual(press({ code: KEY.backspace, text: "\b" }), { name: "erase" })
    // Shift, setas e teclas mortas chegam sem texto; atalhos com modificador não digitam
    assert.strictEqual(press(typed("")), null)
    assert.strictEqual(press(typed("\t")), null)
    assert.strictEqual(press(typed("a", { meta: true })), null)
})

test("na confirmação h l escolhem e Enter responde", () => {
    const state = { searching: false, confirming: true, adjustable: false }
    assert.deepStrictEqual(Central.press(state, typed("l")), { name: "choose", step: 1 })
    assert.deepStrictEqual(Central.press(state, { code: KEY.ret, text: "\r" }), { name: "activate" })
    assert.deepStrictEqual(Central.press(state, { code: KEY.escape, text: "\x1b" }), { name: "close" })
    assert.strictEqual(Central.press(state, typed("j")), null)
})
