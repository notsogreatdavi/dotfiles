const test = require("node:test")
const assert = require("node:assert")
const Logic = require("../notifications.js")

const note = (key, extra) => Object.assign({ key, app: "Sistema", urgency: 1, stack: "", actions: [], toast: true }, extra)
const keys = list => list.map(entry => entry.key)

test("o tempo pedido pelo app vale; sem pedido vale o da urgência", () => {
    assert.strictEqual(Logic.timeout(1, 5000), 5000)
    assert.strictEqual(Logic.timeout(0, -1), 8000)
    assert.strictEqual(Logic.timeout(1, -1), 10000)
    assert.strictEqual(Logic.timeout(2, -1), 0)
    assert.strictEqual(Logic.timeout(1, 0), 0)
})

test("o corpo vira texto puro sem engolir o que não é marcação", () => {
    assert.strictEqual(Logic.plain("<b>oi</b> &amp; tchau<br>fim"), "oi & tchau\nfim")
    assert.strictEqual(Logic.plain("<span font_desc='Mono 9'>~/a.png</span>"), "~/a.png")
    assert.strictEqual(Logic.plain("<img src='http://x/y.png' alt='z'/>texto"), "texto")
    assert.strictEqual(Logic.plain("se a < b e c > d"), "se a < b e c > d")
    assert.strictEqual(Logic.plain("&lt;b&gt; &#65;&#x42; &quot;x&apos; &nada;"), "<b> AB \"x' &nada;")
})

test("apps sem nome viram Sistema", () => {
    assert.strictEqual(Logic.appName(""), "Sistema")
    assert.strictEqual(Logic.appName("notify-send"), "Sistema")
    assert.strictEqual(Logic.appName("dunstify"), "Sistema")
    assert.strictEqual(Logic.appName("spotify"), "Spotify")
})

test("ícones Stratus dos scripts viram glifo, os demais ficam imagem", () => {
    assert.strictEqual(Logic.glyph("image://icon//home/x/.config/dunst/icons/stratus-music.svg"), 0xF075A)
    assert.strictEqual(Logic.glyph("/home/x/.config/dunst/icons/stratus-battery-critical.svg"), 0xF0083)
    assert.strictEqual(Logic.glyph("image://icon/telegram"), 0)
    assert.strictEqual(Logic.glyph(""), 0)
})

test("a ação default vira Abrir, vem primeiro, e só há Dispensar quando há botão", () => {
    const actions = [{ identifier: "settings", text: "Ajustes" }, { identifier: "default", text: "" }]
    assert.deepStrictEqual(Logic.buttons(actions), [
        { id: "default", label: "Abrir" }, { id: "settings", label: "Ajustes" }, { id: "", label: "Dispensar" }
    ])
    assert.deepStrictEqual(Logic.buttons([]), [])
})

test("o mais novo entra no topo e quem tem a mesma etiqueta é substituído", () => {
    const list = [note(2, { stack: "now", app: "Spotify" }), note(1)]
    const added = Logic.add(list, note(3, { stack: "now", app: "Spotify" }))
    assert.deepStrictEqual(keys(added.list), [3, 1])
    assert.deepStrictEqual(keys(added.dropped), [2])
    // a mesma etiqueta de outro app não substitui
    assert.deepStrictEqual(keys(Logic.add(list, note(4, { stack: "now" })).list), [4, 2, 1])
})

test("o aviso atualizado troca o antigo pela chave, sem contar como descartado", () => {
    const list = [note(2), note(1, { stack: "p" })]
    const added = Logic.add(list, note(1, { stack: "p" }))
    assert.deepStrictEqual(keys(added.list), [1, 2])
    assert.deepStrictEqual(keys(added.dropped), [])
})

test("o mais novo é o de chegada mais recente, não o de maior chave", () => {
    assert.strictEqual(Logic.newest([note(1, { time: 30 }), note(2, { time: 20 })]).key, 1)
    assert.strictEqual(Logic.newest([]), null)
})

test("o histórico guarda 20 e devolve os que caíram", () => {
    const list = Array.from({ length: 20 }, (_, i) => note(20 - i))
    const added = Logic.add(list, note(21))
    assert.strictEqual(added.list.length, 20)
    assert.deepStrictEqual(keys(added.dropped), [1])
})

test("na tela vão até 5, críticas primeiro e depois as mais novas", () => {
    const list = [note(7), note(6), note(5, { toast: false }), note(4), note(3, { urgency: 2 }), note(2), note(1)]
    assert.deepStrictEqual(keys(Logic.visible(list, false)), [3, 7, 6, 4, 2])
})

test("não perturbe deixa só a crítica na tela", () => {
    const list = [note(2), note(1, { urgency: 2 })]
    assert.deepStrictEqual(keys(Logic.visible(list, true)), [1])
})

test("tempo relativo", () => {
    assert.strictEqual(Logic.ago(0, 59000), "agora")
    assert.strictEqual(Logic.ago(0, 4 * 60000), "4 min")
    assert.strictEqual(Logic.ago(0, 3600000), "1 h")
    assert.strictEqual(Logic.ago(0, 2 * 86400000), "2 d")
})

// itens da central de cima para baixo, com o número de botões de cada um
const items = [{ id: "clear", buttons: 0 }, { id: "dnd", buttons: 0 }, { id: 9, buttons: 3 }, { id: 8, buttons: 0 }]

test("j k andam entre os itens e param nas pontas", () => {
    assert.deepStrictEqual(Logic.move(items, { id: "dnd", button: -1 }, "j"), { id: 9, button: -1 })
    assert.deepStrictEqual(Logic.move(items, { id: 9, button: 2 }, "j"), { id: 8, button: -1 })
    assert.deepStrictEqual(Logic.move(items, { id: 8, button: -1 }, "j"), { id: 8, button: -1 })
    assert.deepStrictEqual(Logic.move(items, { id: "clear", button: -1 }, "k"), { id: "clear", button: -1 })
})

test("h l andam entre o cartão e os botões dele", () => {
    assert.deepStrictEqual(Logic.move(items, { id: 9, button: -1 }, "l"), { id: 9, button: 0 })
    assert.deepStrictEqual(Logic.move(items, { id: 9, button: 2 }, "l"), { id: 9, button: 2 })
    assert.deepStrictEqual(Logic.move(items, { id: 9, button: 0 }, "h"), { id: 9, button: -1 })
    assert.deepStrictEqual(Logic.move(items, { id: 8, button: -1 }, "l"), { id: 8, button: -1 })
})

test("foco que sumiu vai para quem ficou no lugar", () => {
    assert.deepStrictEqual(Logic.refocus(items, { id: 7, button: 1 }, 2), { id: 9, button: -1 })
    assert.deepStrictEqual(Logic.refocus(items, { id: 7, button: 1 }, 9), { id: 8, button: -1 })
    assert.deepStrictEqual(Logic.refocus(items, { id: 9, button: 1 }, 0), { id: 9, button: 1 })
})

test("o rodapé mostra as teclas do item em foco", () => {
    assert.strictEqual(Logic.hint("dnd", 0), "j k mover · Enter ligar · Esc fechar")
    assert.strictEqual(Logic.hint(9, 3), "j k mover · h l botão · d dispensar · Esc fechar")
    assert.strictEqual(Logic.hint(8, 0), "j k mover · d dispensar · Esc fechar")
})

test("o volume e o brilho saem da notificação do bin/osd", () => {
    assert.deepStrictEqual(Logic.level("Volume", "60%", 60, ""), { code: 0xF057E, filled: 12, label: "60%" })
    assert.deepStrictEqual(Logic.level("Volume", "mudo", 60, ""), { code: 0xF0581, filled: 0, label: "mudo" })
    assert.deepStrictEqual(Logic.level("Brilho", "80%", 80, ""), { code: 0xF00DF, filled: 16, label: "80%" })
})
